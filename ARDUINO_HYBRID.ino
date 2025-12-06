/*
 * Haptick Hybrid - Arduino Code
 *
 * Combines:
 * - YOUR proven ultrasonic logic (debounce, servo control, beeping)
 * - Bidirectional iPhone communication
 * - Buzzer directional alerts
 *
 * Sends to iPhone: Distance readings, obstacle alerts
 * Receives from iPhone: Mode switching, manual commands
 */

#include <Servo.h>

// =====================================================
// Pin Definitions (Your Hardware)
// =====================================================
#define TRIG 8
#define ECHO 9
#define SERVO_PIN 10
#define BUZZER_PIN 7
#define BUTTON_PIN 6   // Optional: toggle sound

// =====================================================
// Hardware Objects
// =====================================================
Servo scanner;

// =====================================================
// Mode Control
// =====================================================
enum Mode {
  MODE_SCANNING,    // Active radar scanning (default)
  MODE_HAPTIC,      // Haptic notification mode
  MODE_STANDBY      // Low power standby
};

Mode currentMode = MODE_SCANNING;

// =====================================================
// YOUR Scanning Variables (from your working code)
// =====================================================
int currentAngle = 90;
int servoDirection = 1;   // +1 or -1
bool soundEnabled = true;

// Debounce tracking (YOUR logic - works!)
int stableHits = 0;         // how many times we detected obstacle in a row
const int requiredHits = 5; // how many confirmations needed

// =====================================================
// Communication Variables
// =====================================================
String inputCommand = "";
unsigned long lastDataSend = 0;
const int DATA_SEND_INTERVAL = 200; // Send data to iPhone every 200ms

// =====================================================
// Setup
// =====================================================
void setup() {
  Serial.begin(9600);

  // Initialize pins
  pinMode(TRIG, OUTPUT);
  pinMode(ECHO, INPUT);
  pinMode(BUZZER_PIN, OUTPUT);
  pinMode(BUTTON_PIN, INPUT_PULLUP);
  pinMode(LED_BUILTIN, OUTPUT);

  // Attach servo and center it
  scanner.attach(SERVO_PIN);
  scanner.write(currentAngle);

  // Flash LED to indicate ready
  for (int i = 0; i < 3; i++) {
    digitalWrite(LED_BUILTIN, HIGH);
    delay(100);
    digitalWrite(LED_BUILTIN, LOW);
    delay(100);
  }

  // Notify iPhone that Arduino is ready
  Serial.println("READY");
}

// =====================================================
// Main Loop
// =====================================================
void loop() {
  // Always check for commands from iPhone
  readCommands();

  // Check button (YOUR toggle logic)
  checkButton();

  // Execute based on current mode
  switch (currentMode) {
    case MODE_SCANNING:
      doScanning();
      break;

    case MODE_HAPTIC:
      doHaptic();
      break;

    case MODE_STANDBY:
      delay(100);
      break;
  }
}

// =====================================================
// Command Processing (iPhone Communication)
// =====================================================
void readCommands() {
  while (Serial.available() > 0) {
    char c = Serial.read();

    if (c == '\n' || c == '\r') {
      if (inputCommand.length() > 0) {
        processCommand(inputCommand);
        inputCommand = "";
      }
    } else {
      inputCommand += c;
    }
  }
}

void processCommand(String cmd) {
  cmd.trim();

  // Connection test
  if (cmd == "PING") {
    Serial.println("PONG");
  }

  // Mode switching
  else if (cmd == "MODE_SCAN") {
    currentMode = MODE_SCANNING;
    Serial.println("OK:MODE_SCANNING");
  }
  else if (cmd == "MODE_HAPTIC") {
    currentMode = MODE_HAPTIC;
    scanner.write(90); // Center servo
    noTone(BUZZER_PIN);
    Serial.println("OK:MODE_HAPTIC");
  }
  else if (cmd == "MODE_STANDBY") {
    currentMode = MODE_STANDBY;
    noTone(BUZZER_PIN);
    scanner.write(90);
    Serial.println("OK:MODE_STANDBY");
  }

  // Haptic commands (vibration using servo)
  else if (cmd == "V1") {
    vibrateServo(15, 300);
    Serial.println("OK:V1");
  }
  else if (cmd == "V2") {
    vibrateServo(30, 500);
    Serial.println("OK:V2");
  }
  else if (cmd == "V3") {
    vibrateServo(45, 800);
    Serial.println("OK:V3");
  }

  // Buzzer control
  else if (cmd.startsWith("BUZZ:")) {
    int freq = cmd.substring(5).toInt();
    tone(BUZZER_PIN, freq, 200);
    Serial.println("OK:BUZZ");
  }
  else if (cmd == "BUZZ_OFF") {
    noTone(BUZZER_PIN);
    Serial.println("OK:BUZZ_OFF");
  }

  // Servo control
  else if (cmd.startsWith("SERVO:")) {
    int angle = cmd.substring(6).toInt();
    if (angle >= 0 && angle <= 180) {
      scanner.write(angle);
      Serial.println("OK:SERVO");
    }
  }

  // Get status
  else if (cmd == "STATUS") {
    sendStatus();
  }

  else {
    Serial.println("ERROR:UNKNOWN_COMMAND");
  }
}

// =====================================================
// Scanning Mode (YOUR LOGIC + iPhone integration)
// =====================================================
void doScanning() {
  unsigned long currentTime = millis();

  // Read distance at current angle
  long dist = readDistance();

  // Send periodic data to iPhone (for radar visualization)
  if (currentTime - lastDataSend >= DATA_SEND_INTERVAL) {
    lastDataSend = currentTime;
    sendScanData(currentAngle, dist);
  }

  // ----------- Check for obstacle (YOUR debounce logic) -----------
  if (dist > 0 && dist < 80) {    // threshold (change if needed)
    stableHits++;                 // count consecutive detections

    if (stableHits >= requiredHits) {
      // OBSTACLE CONFIRMED - STOP the servo here
      scanner.write(currentAngle);

      // Play warning beeps (YOUR logic)
      playWarningTone(currentAngle, dist);

      // Send alert to iPhone
      Serial.print("ALERT:OBSTACLE,A:");
      Serial.print(currentAngle);
      Serial.print(",D:");
      Serial.println(dist);

      delay(50);
      return;  // skip sweep movement, but loop continues
    }

  } else {
    // No obstacle → reset debounce
    stableHits = 0;
  }

  // ----------- No obstacle confirmed → Sweep as normal (YOUR logic) -----------
  currentAngle += servoDirection;
  scanner.write(currentAngle);

  if (currentAngle >= 150 || currentAngle <= 60) {
    servoDirection = -servoDirection;
  }

  delay(20);
}

// =====================================================
// YOUR Warning Tone Logic (angle-based pitch)
// =====================================================
void playWarningTone(int angle, long distance) {
  if (!soundEnabled) return;

  int pitch;

  // Left side → low pitch
  if (angle < 90) pitch = 600;
  // Right side → high pitch
  else pitch = 1200;

  // Closer → faster beep
  int beepDelay;
  if (distance < 20) beepDelay = 60;
  else if (distance < 40) beepDelay = 120;
  else beepDelay = 200;

  tone(BUZZER_PIN, pitch);
  delay(beepDelay);
  noTone(BUZZER_PIN);
}

// =====================================================
// YOUR Toggle Button Logic
// =====================================================
void checkButton() {
  static bool lastButton = HIGH;
  bool currentButton = digitalRead(BUTTON_PIN);

  if (lastButton == HIGH && currentButton == LOW) {
    soundEnabled = !soundEnabled;
    delay(200); // debounce
  }

  lastButton = currentButton;
}

// =====================================================
// YOUR Distance Reading Logic
// =====================================================
long readDistance() {
  digitalWrite(TRIG, LOW);
  delayMicroseconds(2);
  digitalWrite(TRIG, HIGH);
  delayMicroseconds(10);
  digitalWrite(TRIG, LOW);

  long duration = pulseIn(ECHO, HIGH, 20000); // timeout safety
  long distance = duration * 0.034 / 2;
  return distance;
}

// =====================================================
// Haptic Mode
// =====================================================
void doHaptic() {
  // In haptic mode, servo is controlled by iPhone commands
  // Just wait for V1, V2, V3 commands
  delay(10);
}

// =====================================================
// Vibration Function (for iPhone haptic commands)
// =====================================================
void vibrateServo(int angle, int duration) {
  unsigned long startTime = millis();
  int centerPos = 90;

  while (millis() - startTime < duration) {
    scanner.write(centerPos + angle);
    delay(50);
    scanner.write(centerPos - angle);
    delay(50);
  }

  scanner.write(centerPos);
}

// =====================================================
// Data Transmission to iPhone
// =====================================================
void sendScanData(int angle, long distance) {
  // Format: "SCAN:A:75,D:120"
  Serial.print("SCAN:A:");
  Serial.print(angle);
  Serial.print(",D:");
  Serial.println(distance);
}

void sendStatus() {
  Serial.print("STATUS:");

  switch (currentMode) {
    case MODE_SCANNING:
      Serial.print("SCANNING");
      break;
    case MODE_HAPTIC:
      Serial.print("HAPTIC");
      break;
    case MODE_STANDBY:
      Serial.print("STANDBY");
      break;
  }

  Serial.print(",A:");
  Serial.print(currentAngle);
  Serial.print(",M:");
  Serial.println(stableHits >= requiredHits ? "OBSTACLE" : "CLEAR");
}

// =====================================================
// Command Reference for iPhone
// =====================================================
/*
 * COMMANDS TO SEND TO ARDUINO:
 *
 * Connection:
 *   PING              - Test connection (responds PONG)
 *   STATUS            - Get current status
 *
 * Mode Control:
 *   MODE_SCAN         - Switch to scanning mode (default)
 *   MODE_HAPTIC       - Switch to haptic mode
 *   MODE_STANDBY      - Switch to standby mode
 *
 * Haptic (in haptic mode):
 *   V1                - Light vibration
 *   V2                - Medium vibration
 *   V3                - Strong vibration
 *
 * Buzzer:
 *   BUZZ:1000         - Beep at 1000Hz
 *   BUZZ_OFF          - Stop buzzer
 *
 * Servo:
 *   SERVO:90          - Move servo to 90°
 *
 *
 * DATA FROM ARDUINO:
 *
 * Startup:
 *   READY             - Arduino initialized
 *
 * Scanning data:
 *   SCAN:A:75,D:120   - Angle 75°, Distance 120cm
 *   ALERT:OBSTACLE,A:45,D:30  - Obstacle at 45°, 30cm away
 *
 * Responses:
 *   PONG              - Response to PING
 *   OK:MODE_SCANNING  - Mode changed
 *   OK:V1             - Haptic executed
 *   OK:BUZZ           - Buzzer activated
 *   STATUS:SCANNING,A:75,M:CLEAR  - Current status
 *   ERROR:UNKNOWN_COMMAND  - Invalid command
 */
