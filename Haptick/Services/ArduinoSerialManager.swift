//
//  ArduinoSerialManager.swift
//  Haptick
//
//  Manages WiFi connection to Arduino via Mac bridge
//

import Foundation
import Combine

/// Manages WiFi communication with Arduino through Mac bridge
class ArduinoSerialManager: NSObject, ObservableObject {
    // MARK: - Published Properties
    @Published var isConnected = false
    @Published var connectionStatus = "Disconnected"
    @Published var lastResponse = ""
    @Published var macIPAddress = "" // User enters Mac's IP

    // Arduino data
    @Published var currentMode: ArduinoMode = .standby
    @Published var scanData: [ScanData] = []
    @Published var latestObstacle: ObstacleAlert?
    @Published var arduinoStatus: ArduinoStatus?

    // Communication logs
    @Published var logs: [CommLog] = []
    private let maxLogs = 500

    // Keep last 360 scan points for visualization
    private let maxScanPoints = 360

    // MARK: - Private Properties
    private var inputStream: InputStream?
    private var outputStream: OutputStream?
    private var readTimer: Timer?
    private let bridgePort: UInt32 = 8888

    // MARK: - Public Methods

    /// Connect to Arduino via WiFi bridge on Mac
    func connect(to ipAddress: String) {
        guard !ipAddress.isEmpty else {
            connectionStatus = "Please enter Mac IP address"
            return
        }

        connectionStatus = "Connecting to \(ipAddress)..."
        macIPAddress = ipAddress

        // Create network streams
        var readStream: Unmanaged<CFReadStream>?
        var writeStream: Unmanaged<CFWriteStream>?

        CFStreamCreatePairWithSocketToHost(
            kCFAllocatorDefault,
            ipAddress as CFString,
            bridgePort,
            &readStream,
            &writeStream
        )

        guard let readStream = readStream?.takeRetainedValue(),
              let writeStream = writeStream?.takeRetainedValue() else {
            connectionStatus = "Failed to create streams"
            return
        }

        inputStream = readStream as InputStream
        outputStream = writeStream as OutputStream

        inputStream?.delegate = self
        outputStream?.delegate = self

        inputStream?.schedule(in: .main, forMode: .default)
        outputStream?.schedule(in: .main, forMode: .default)

        inputStream?.open()
        outputStream?.open()

        // Start reading timer
        readTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.readFromArduino()
        }
    }

    /// Connect with demo mode fallback
    func connect() {
        if !macIPAddress.isEmpty {
            connect(to: macIPAddress)
        } else {
            // Demo mode
            connectionStatus = "Attempting connection..."
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
                self?.isConnected = true
                self?.connectionStatus = "Connected (Demo Mode)"
                self?.simulateArduinoResponse()
            }
        }
    }

    /// Disconnect from Arduino
    func disconnect() {
        closeConnection()
        isConnected = false
        connectionStatus = "Disconnected"
    }

    // MARK: - Mode Control

    /// Switch Arduino mode
    func setMode(_ mode: ArduinoMode) {
        guard isConnected else { return }

        let command: String
        switch mode {
        case .scanning:
            command = "MODE_SCAN"
        case .haptic:
            command = "MODE_HAPTIC"
        case .standby:
            command = "MODE_STANDBY"
        }

        sendCommand(command)
    }

    // MARK: - Haptic Control

    /// Send vibration command to Arduino
    func sendVibration(intensity: Int) {
        guard isConnected else {
            print("Not connected to Arduino")
            return
        }

        let command: String
        switch intensity {
        case 1:
            command = "V1"
        case 2:
            command = "V2"
        case 3:
            command = "V3"
        default:
            command = "V1"
        }

        sendCommand(command)
    }

    // MARK: - Buzzer Control

    /// Activate buzzer at frequency
    func buzzer(frequency: Int) {
        guard isConnected else { return }
        sendCommand("BUZZ:\(frequency)")
    }

    /// Stop buzzer
    func buzzerOff() {
        guard isConnected else { return }
        sendCommand("BUZZ_OFF")
    }

    // MARK: - MP3 Control

    /// Play MP3 track
    func playTrack(_ trackNumber: Int) {
        guard isConnected else { return }
        sendCommand("PLAY:\(trackNumber)")
    }

    /// Pause MP3
    func pauseAudio() {
        guard isConnected else { return }
        sendCommand("PAUSE")
    }

    /// Set MP3 volume (0-30)
    func setVolume(_ volume: Int) {
        guard isConnected else { return }
        let clampedVolume = min(max(volume, 0), 30)
        sendCommand("VOL:\(clampedVolume)")
    }

    // MARK: - Servo Control

    /// Move servo to angle
    func setServoAngle(_ angle: Int) {
        guard isConnected else { return }
        let clampedAngle = min(max(angle, 0), 180)
        sendCommand("SERVO:\(clampedAngle)")
    }

    // MARK: - Status

    /// Request status from Arduino
    func requestStatus() {
        guard isConnected else { return }
        sendCommand("STATUS")
    }

    /// Test connection with ping
    func ping() {
        guard isConnected else { return }
        sendCommand("PING")
    }

    /// Clear all logs
    func clearLogs() {
        logs.removeAll()
    }

    // MARK: - Private Methods

    private func sendCommand(_ command: String) {
        // Log sent message
        addLog(direction: .sent, message: command)

        // In demo mode, simulate response
        if connectionStatus.contains("Demo") {
            simulateCommandResponse(command)
            return
        }

        // Send to Arduino via network stream
        guard let outputStream = outputStream,
              outputStream.hasSpaceAvailable else {
            print("⚠️ Output stream not available")
            addLog(direction: .sent, message: "ERROR: Stream not available", isError: true)
            return
        }

        let data = (command + "\n").data(using: .utf8)!
        let bytes = [UInt8](data)
        let written = outputStream.write(bytes, maxLength: bytes.count)

        if written > 0 {
            print("📱→🤖 Sent to Arduino: \(command)")
        } else {
            print("⚠️ Failed to send command")
            addLog(direction: .sent, message: "ERROR: Failed to send", isError: true)
        }
    }

    private func readFromArduino() {
        guard let inputStream = inputStream,
              inputStream.hasBytesAvailable else {
            return
        }

        var buffer = [UInt8](repeating: 0, count: 1024)
        let bytesRead = inputStream.read(&buffer, maxLength: buffer.count)

        if bytesRead > 0 {
            if let response = String(bytes: buffer[..<bytesRead], encoding: .utf8) {
                let lines = response.components(separatedBy: .newlines)
                for line in lines {
                    let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !trimmed.isEmpty {
                        print("🤖→📱 Received: \(trimmed)")
                        parseArduinoData(trimmed)
                    }
                }
            }
        }
    }

    private func parseArduinoData(_ data: String) {
        // Log received message
        addLog(direction: .received, message: data)

        DispatchQueue.main.async {
            self.lastResponse = data

            // Parse different data formats
            if data.hasPrefix("SCAN:") {
                self.parseScanData(data)
            } else if data.hasPrefix("ALERT:") {
                self.parseObstacleAlert(data)
            } else if data.hasPrefix("STATUS:") {
                self.parseStatus(data)
            } else if data.hasPrefix("OK:MODE_") {
                self.parseModeChange(data)
            } else if data.hasPrefix("ERROR:") {
                self.addLog(direction: .received, message: data, isError: true)
            }
        }
    }

    private func addLog(direction: CommLog.LogDirection, message: String, isError: Bool = false) {
        DispatchQueue.main.async {
            let log = CommLog(
                timestamp: Date(),
                direction: direction,
                message: message,
                isError: isError
            )

            self.logs.append(log)

            // Keep only last maxLogs entries
            if self.logs.count > self.maxLogs {
                self.logs.removeFirst(self.logs.count - self.maxLogs)
            }
        }
    }

    private func parseScanData(_ data: String) {
        // Format: "SCAN:A:75,D:120"
        let parts = data.components(separatedBy: ",")
        var angle: Int?
        var distance: Int?

        for part in parts {
            if part.contains("A:") {
                angle = Int(part.components(separatedBy: ":")[1])
            } else if part.contains("D:") {
                distance = Int(part.components(separatedBy: ":")[1])
            }
        }

        if let angle = angle, let distance = distance {
            let scan = ScanData(angle: angle, distance: distance, timestamp: Date())

            scanData.append(scan)

            // Keep only last maxScanPoints
            if scanData.count > maxScanPoints {
                scanData.removeFirst()
            }
        }
    }

    private func parseObstacleAlert(_ data: String) {
        // Format: "ALERT:OBSTACLE,A:45,D:30"
        let parts = data.components(separatedBy: ",")
        var angle: Int?
        var distance: Int?

        for part in parts {
            if part.contains("A:") {
                angle = Int(part.components(separatedBy: ":").last ?? "")
            } else if part.contains("D:") {
                distance = Int(part.components(separatedBy: ":").last ?? "")
            }
        }

        if let angle = angle, let distance = distance {
            latestObstacle = ObstacleAlert(
                angle: angle,
                distance: distance,
                timestamp: Date()
            )
        }
    }

    private func parseStatus(_ data: String) {
        // Format: "STATUS:SCANNING,A:75,M:CLEAR"
        let parts = data.components(separatedBy: ",")

        var mode: ArduinoMode = .standby
        var angle: Int = 0
        var hasObstacle = false

        for part in parts {
            if part.contains("STATUS:") {
                let modeStr = part.components(separatedBy: ":")[1]
                mode = ArduinoMode(rawValue: modeStr) ?? .standby
            } else if part.contains("A:") {
                angle = Int(part.components(separatedBy: ":")[1]) ?? 0
            } else if part.contains("M:") {
                let obstacleStr = part.components(separatedBy: ":")[1]
                hasObstacle = (obstacleStr == "OBSTACLE")
            }
        }

        arduinoStatus = ArduinoStatus(
            mode: mode,
            currentAngle: angle,
            hasObstacle: hasObstacle
        )
    }

    private func parseModeChange(_ data: String) {
        // Format: "OK:MODE_SCANNING"
        if data.contains("SCANNING") {
            currentMode = .scanning
        } else if data.contains("HAPTIC") {
            currentMode = .haptic
        } else if data.contains("STANDBY") {
            currentMode = .standby
        }
    }

    private func simulateCommandResponse(_ command: String) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            if command.contains("PING") {
                self?.lastResponse = "PONG"
            } else if command.contains("V") {
                self?.lastResponse = "OK:\(command.trimmingCharacters(in: .whitespacesAndNewlines))"
            } else if command.contains("STOP") {
                self?.lastResponse = "OK:STOP"
            }
        }
    }

    private func simulateArduinoResponse() {
        // Send initial READY message
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.lastResponse = "READY"
        }
    }

    private func closeConnection() {
        readTimer?.invalidate()
        readTimer = nil
        inputStream?.close()
        outputStream?.close()
        inputStream = nil
        outputStream = nil
    }
}

// MARK: - Real USB Serial Implementation Notes
/*
 For a production Haptick app with real USB serial, you would need:

 1. MFi License from Apple (for External Accessory Framework)
    - Apply at developer.apple.com
    - Costs $0-99/year depending on program

 2. Info.plist Configuration:
    <key>UISupportedExternalAccessoryProtocols</key>
    <array>
        <string>com.arduino.haptick</string>
    </array>

 3. Use ExternalAccessory Framework:
    import ExternalAccessory

    func connectToAccessory() {
        let manager = EAAccessoryManager.shared()
        guard let accessory = manager.connectedAccessories.first else { return }

        let session = EASession(accessory: accessory, forProtocol: "com.arduino.haptick")
        inputStream = session?.inputStream
        outputStream = session?.outputStream

        inputStream?.delegate = self
        outputStream?.delegate = self

        inputStream?.schedule(in: .main, forMode: .default)
        outputStream?.schedule(in: .main, forMode: .default)

        inputStream?.open()
        outputStream?.open()
    }

 4. Alternative: Network Serial Bridge
    - Run a Mac/PC app that bridges USB serial to network
    - iPhone connects via WiFi
    - Much easier for hackathons!

 5. Third Option: Bluetooth Module
    - Add HC-05 module ($5)
    - Use standard CoreBluetooth (no MFi needed)
    - Wire: Arduino TX->HC-05 RX, Arduino RX->HC-05 TX
 */

// MARK: - Stream Delegate
extension ArduinoSerialManager: StreamDelegate {
    func stream(_ aStream: Stream, handle eventCode: Stream.Event) {
        switch eventCode {
        case .openCompleted:
            if aStream == outputStream {
                DispatchQueue.main.async {
                    self.isConnected = true
                    self.connectionStatus = "Connected via WiFi"
                }
                print("✅ Connected to Mac bridge")

                // Send test ping
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                    self?.ping()
                }
            }

        case .hasSpaceAvailable:
            break

        case .hasBytesAvailable:
            readFromArduino()

        case .errorOccurred:
            DispatchQueue.main.async {
                self.connectionStatus = "Connection error"
                self.isConnected = false
            }
            print("❌ Stream error occurred")

        case .endEncountered:
            DispatchQueue.main.async {
                self.connectionStatus = "Disconnected"
                self.isConnected = false
            }
            print("📡 Stream ended")
            closeConnection()

        default:
            break
        }
    }
}

