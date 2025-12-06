//
//  HybridDashboardView.swift
//  Haptick
//
//  Full-featured dashboard with:
//  - Radar visualization
//  - Mode switching
//  - Hardware control (buzzer, MP3, servo)
//  - iPhone haptics
//  - Gyroscope data
//

import SwiftUI
import CoreMotion
import Combine

struct HybridDashboardView: View {
    @ObservedObject var arduinoManager: ArduinoSerialManager
    @ObservedObject var hapticEngine: HapticEngine
    @StateObject private var motionManager = MotionManager()

    @State private var selectedTab = 0

    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()
                .preferredColorScheme(.light)

            TabView(selection: $selectedTab) {
            // Tab 1: Radar Scanning
            RadarView(arduinoManager: arduinoManager, hapticEngine: hapticEngine)
                .tabItem {
                    Label("Radar", systemImage: "radar")
                }
                .tag(0)

            // Tab 2: Haptic Control
            HapticControlView(arduinoManager: arduinoManager, hapticEngine: hapticEngine)
                .tabItem {
                    Label("Haptic", systemImage: "waveform.path.ecg")
                }
                .tag(1)

            // Tab 3: Sensors
            EnhancedSensorsView(arduinoManager: arduinoManager, motionManager: motionManager, hapticEngine: hapticEngine)
                .tabItem {
                    Label("Sensors", systemImage: "gyroscope")
                }
                .tag(2)

            // Tab 4: Controls
            ControlsView(arduinoManager: arduinoManager)
                .tabItem {
                    Label("Controls", systemImage: "slider.horizontal.3")
                }
                .tag(3)

            // Tab 5: Logs
            LogsView(arduinoManager: arduinoManager)
                .tabItem {
                    Label("Logs", systemImage: "doc.text.fill")
                }
                .tag(4)
            }
        }
        .onAppear {
            motionManager.startUpdates()
        }
        .onDisappear {
            motionManager.stopUpdates()
        }
    }
}

// MARK: - Radar Visualization
struct RadarView: View {
    @ObservedObject var arduinoManager: ArduinoSerialManager
    @ObservedObject var hapticEngine: HapticEngine

    var body: some View {
        NavigationView {
            ZStack {
                Color.white
                    .ignoresSafeArea()

                VStack(spacing: 20) {
                    // Mode indicator
                    HStack {
                        Circle()
                            .fill(arduinoManager.currentMode == .scanning ? Color.green : Color.gray)
                            .frame(width: 12, height: 12)
                        Text("Scanning Mode")
                            .font(.headline)
                        Spacer()
                        Button(arduinoManager.currentMode == .scanning ? "Stop" : "Start") {
                            hapticEngine.playConfirmation()
                            if arduinoManager.currentMode == .scanning {
                                arduinoManager.setMode(.standby)
                            } else {
                                arduinoManager.setMode(.scanning)
                            }
                        }
                        .buttonStyle(.bordered)
                    }
                    .padding()

                    // Radar display
                    RadarCanvas(scanData: arduinoManager.scanData)
                        .frame(height: 300)
                        .padding()

                    // Latest obstacle alert
                    if let obstacle = arduinoManager.latestObstacle {
                        ObstacleCard(obstacle: obstacle)
                            .padding(.horizontal)
                            .transition(.move(edge: .top).combined(with: .opacity))
                            .animation(.spring(), value: arduinoManager.latestObstacle?.id)
                            .onAppear {
                                hapticEngine.playWarning()
                                // Play again after delay for persistence
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                    hapticEngine.playWarning()
                                }
                            }
                    }

                    // Scan data list
                    ScrollView {
                        LazyVStack(spacing: 8) {
                            ForEach(arduinoManager.scanData.suffix(10)) { scan in
                                ScanDataRow(scan: scan)
                            }
                        }
                        .padding(.horizontal)
                    }

                    Spacer()
                }
            }
            .navigationTitle("Radar Scanner")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// MARK: - Radar Canvas
struct RadarCanvas: View {
    let scanData: [ScanData]

    var body: some View {
        GeometryReader { geometry in
            let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height)
            let radius = min(geometry.size.width, geometry.size.height) / 2

            ZStack {
                // Background circles
                ForEach([0.25, 0.5, 0.75, 1.0], id: \.self) { scale in
                    Circle()
                        .stroke(Color.green.opacity(0.2), lineWidth: 1)
                        .frame(width: radius * 2 * scale, height: radius * 2 * scale)
                        .position(center)
                }

                // Center line
                Path { path in
                    path.move(to: center)
                    path.addLine(to: CGPoint(x: center.x, y: 0))
                }
                .stroke(Color.green.opacity(0.3), lineWidth: 1)

                // Scan points
                ForEach(scanData) { scan in
                    let angleRad = Double(scan.angle) * .pi / 180
                    let distanceScale = min(Double(scan.distance) / 100.0, 1.0)
                    let x = center.x + CGFloat(sin(angleRad)) * radius * CGFloat(distanceScale)
                    let y = center.y - CGFloat(cos(angleRad)) * radius * CGFloat(distanceScale)

                    Circle()
                        .fill(scan.isObstacle ? Color.red : Color.green)
                        .frame(width: scan.isObstacle ? 8 : 4, height: scan.isObstacle ? 8 : 4)
                        .position(CGPoint(x: x, y: y))
                }
            }
            .background(Color.black.opacity(0.8))
            .cornerRadius(12)
        }
    }
}

// MARK: - Haptic Control View
struct HapticControlView: View {
    @ObservedObject var arduinoManager: ArduinoSerialManager
    @ObservedObject var hapticEngine: HapticEngine

    var body: some View {
        NavigationView {
            ZStack {
                Color.white
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {
                        // Mode switcher
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Mode")
                                .font(.headline)

                            Button(action: {
                                hapticEngine.playConfirmation()
                                arduinoManager.setMode(.haptic)
                            }) {
                                HStack {
                                    Image(systemName: "waveform.circle.fill")
                                    Text("Haptic Mode")
                                    Spacer()
                                    if arduinoManager.currentMode == .haptic {
                                        Image(systemName: "checkmark")
                                            .foregroundColor(.green)
                                    }
                                }
                                .padding()
                                .background(Color.white)
                                .cornerRadius(12)
                            }
                        }
                        .padding(.horizontal)

                        // Arduino vibration
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Arduino Servo Vibration")
                                .font(.headline)
                                .padding(.horizontal)

                            VStack(spacing: 12) {
                                IntensityButton(title: "Light", icon: "circle", color: .blue, intensity: 1) {
                                    hapticEngine.playConfirmation()
                                    arduinoManager.sendVibration(intensity: 1)
                                }

                                IntensityButton(title: "Medium", icon: "circle.circle", color: .orange, intensity: 2) {
                                    hapticEngine.playConfirmation()
                                    arduinoManager.sendVibration(intensity: 2)
                                }

                                IntensityButton(title: "Strong", icon: "exclamationmark.circle", color: .red, intensity: 3) {
                                    hapticEngine.playConfirmation()
                                    arduinoManager.sendVibration(intensity: 3)
                                }
                            }
                            .padding(.horizontal)
                        }

                        // iPhone haptics
                        VStack(alignment: .leading, spacing: 16) {
                            Text("iPhone CoreHaptics")
                                .font(.headline)
                                .padding(.horizontal)

                            VStack(spacing: 12) {
                                Button(action: {
                                    hapticEngine.playConfirmation()
                                }) {
                                    HStack {
                                        Image(systemName: "hand.tap")
                                        Text("Confirmation")
                                        Spacer()
                                    }
                                    .padding()
                                    .background(Color.white)
                                    .cornerRadius(12)
                                }

                                Button(action: {
                                    hapticEngine.playSuccess()
                                }) {
                                    HStack {
                                        Image(systemName: "checkmark.circle")
                                        Text("Success")
                                        Spacer()
                                    }
                                    .padding()
                                    .background(Color.white)
                                    .cornerRadius(12)
                                }

                                Button(action: {
                                    hapticEngine.playWarning()
                                }) {
                                    HStack {
                                        Image(systemName: "exclamationmark.triangle")
                                        Text("Warning")
                                        Spacer()
                                    }
                                    .padding()
                                    .background(Color.white)
                                    .cornerRadius(12)
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                    .padding(.vertical)
                }
            }
            .navigationTitle("Haptic Control")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// MARK: - Sensors View
struct SensorsView: View {
    @ObservedObject var arduinoManager: ArduinoSerialManager
    @ObservedObject var motionManager: MotionManager

    var body: some View {
        NavigationView {
            ZStack {
                Color.white
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        // Gyroscope
                        SensorCard(
                            title: "Gyroscope",
                            icon: "gyroscope",
                            values: [
                                ("X", String(format: "%.2f°/s", motionManager.gyro.x)),
                                ("Y", String(format: "%.2f°/s", motionManager.gyro.y)),
                                ("Z", String(format: "%.2f°/s", motionManager.gyro.z))
                            ]
                        )

                        // Accelerometer
                        SensorCard(
                            title: "Accelerometer",
                            icon: "speedometer",
                            values: [
                                ("X", String(format: "%.2f g", motionManager.accel.x)),
                                ("Y", String(format: "%.2f g", motionManager.accel.y)),
                                ("Z", String(format: "%.2f g", motionManager.accel.z))
                            ]
                        )

                        // Attitude
                        SensorCard(
                            title: "Attitude",
                            icon: "globe",
                            values: [
                                ("Roll", String(format: "%.1f°", motionManager.attitude.roll * 180 / .pi)),
                                ("Pitch", String(format: "%.1f°", motionManager.attitude.pitch * 180 / .pi)),
                                ("Yaw", String(format: "%.1f°", motionManager.attitude.yaw * 180 / .pi))
                            ]
                        )

                        // Arduino status
                        if let status = arduinoManager.arduinoStatus {
                            SensorCard(
                                title: "Arduino Status",
                                icon: "cpu",
                                values: [
                                    ("Mode", status.mode.rawValue),
                                    ("Angle", "\(status.currentAngle)°"),
                                    ("Obstacle", status.hasObstacle ? "Yes" : "No")
                                ]
                            )
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("Sensors")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// MARK: - Controls View
struct ControlsView: View {
    @ObservedObject var arduinoManager: ArduinoSerialManager
    @StateObject private var hapticEngine = HapticEngine()
    @State private var buzzerFrequency: Double = 1000
    @State private var mp3Volume: Double = 15
    @State private var servoAngle: Double = 90

    var body: some View {
        NavigationView {
            Form {
                Section("Buzzer") {
                    HStack {
                        Text("Frequency")
                        Spacer()
                        Text("\(Int(buzzerFrequency)) Hz")
                            .foregroundColor(.secondary)
                    }

                    Slider(value: $buzzerFrequency, in: 200...5000, step: 100)

                    HStack {
                        Button("Beep") {
                            hapticEngine.playConfirmation()
                            arduinoManager.buzzer(frequency: Int(buzzerFrequency))
                        }
                        .buttonStyle(.bordered)

                        Button("Stop") {
                            hapticEngine.playConfirmation()
                            arduinoManager.buzzerOff()
                        }
                        .buttonStyle(.bordered)
                    }
                }

                Section("MP3 Player") {
                    HStack {
                        Text("Volume")
                        Spacer()
                        Text("\(Int(mp3Volume))")
                            .foregroundColor(.secondary)
                    }

                    Slider(value: $mp3Volume, in: 0...30, step: 1)
                        .onChange(of: mp3Volume) { _, newValue in
                            arduinoManager.setVolume(Int(newValue))
                        }

                    HStack {
                        ForEach(1...3, id: \.self) { track in
                            Button("Track \(track)") {
                                hapticEngine.playConfirmation()
                                arduinoManager.playTrack(track)
                            }
                            .buttonStyle(.bordered)
                        }
                    }

                    Button("Pause") {
                        hapticEngine.playConfirmation()
                        arduinoManager.pauseAudio()
                    }
                    .buttonStyle(.bordered)
                }

                Section("Servo Control") {
                    HStack {
                        Text("Angle")
                        Spacer()
                        Text("\(Int(servoAngle))°")
                            .foregroundColor(.secondary)
                    }

                    Slider(value: $servoAngle, in: 0...180, step: 1)
                        .onChange(of: servoAngle) { _, newValue in
                            arduinoManager.setServoAngle(Int(newValue))
                        }
                }

                Section("Connection") {
                    Button("Disconnect") {
                        hapticEngine.playWarning()
                        arduinoManager.disconnect()
                    }
                    .foregroundColor(.red)
                }
            }
            .navigationTitle("Controls")
        }
    }
}

// MARK: - Supporting Views

struct ObstacleCard: View {
    let obstacle: ObstacleAlert

    var body: some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.largeTitle)
                .foregroundColor(.red)

            VStack(alignment: .leading, spacing: 4) {
                Text("Obstacle Detected!")
                    .font(.headline)
                Text("Angle: \(obstacle.angle)° | Distance: \(obstacle.distance)cm")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            Spacer()
        }
        .padding()
        .background(Color.red.opacity(0.1))
        .cornerRadius(12)
    }
}

struct ScanDataRow: View {
    let scan: ScanData

    var body: some View {
        HStack {
            Circle()
                .fill(scan.isObstacle ? Color.red : Color.green)
                .frame(width: 8, height: 8)

            Text("\(scan.angle)°")
                .font(.system(.body, design: .monospaced))
                .frame(width: 50, alignment: .leading)

            Text("\(scan.distance) cm")
                .font(.system(.body, design: .monospaced))
                .foregroundColor(.secondary)

            Spacer()
        }
        .padding(.vertical, 4)
        .padding(.horizontal)
        .background(Color(.systemBackground))
        .cornerRadius(8)
    }
}

struct IntensityButton: View {
    let title: String
    let icon: String
    let color: Color
    let intensity: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(color)
                Text(title)
                    .foregroundColor(.primary)
                Spacer()
                Image(systemName: "play.fill")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding()
            .background(Color.black.opacity(0.03))
            .cornerRadius(12)
        }
    }
}

struct SensorCard: View {
    let title: String
    let icon: String
    let values: [(String, String)]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(.blue)
                Text(title)
                    .font(.headline)
            }

            VStack(spacing: 8) {
                ForEach(values, id: \.0) { label, value in
                    HStack {
                        Text(label)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text(value)
                            .font(.system(.body, design: .monospaced))
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
    }
}

// MARK: - Motion Manager
class MotionManager: ObservableObject {
    private let motion = CMMotionManager()

    @Published var gyro = (x: 0.0, y: 0.0, z: 0.0)
    @Published var accel = (x: 0.0, y: 0.0, z: 0.0)
    @Published var attitude = (roll: 0.0, pitch: 0.0, yaw: 0.0)

    func startUpdates() {
        if motion.isDeviceMotionAvailable {
            motion.deviceMotionUpdateInterval = 0.1
            motion.startDeviceMotionUpdates(to: .main) { [weak self] data, error in
                guard let data = data else { return }

                self?.gyro = (
                    x: data.rotationRate.x,
                    y: data.rotationRate.y,
                    z: data.rotationRate.z
                )

                self?.accel = (
                    x: data.userAcceleration.x,
                    y: data.userAcceleration.y,
                    z: data.userAcceleration.z
                )

                self?.attitude = (
                    roll: data.attitude.roll,
                    pitch: data.attitude.pitch,
                    yaw: data.attitude.yaw
                )
            }
        }
    }

    func stopUpdates() {
        motion.stopDeviceMotionUpdates()
    }
}

#Preview {
    HybridDashboardView(
        arduinoManager: ArduinoSerialManager(),
        hapticEngine: HapticEngine()
    )
}
