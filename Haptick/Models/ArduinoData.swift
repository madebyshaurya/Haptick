//
//  ArduinoData.swift
//  Haptick
//
//  Data models for Arduino communication
//

import Foundation

/// Modes the Arduino can operate in
enum ArduinoMode: String {
    case scanning = "SCANNING"
    case haptic = "HAPTIC"
    case standby = "STANDBY"
}

/// Scan data from ultrasonic sensor
struct ScanData: Identifiable {
    let id = UUID()
    let angle: Int
    let distance: Int
    let timestamp: Date

    var isObstacle: Bool {
        distance > 0 && distance < 50
    }
}

/// Obstacle alert from Arduino
struct ObstacleAlert: Identifiable {
    let id = UUID()
    let angle: Int
    let distance: Int
    let timestamp: Date
}

/// Arduino status information
struct ArduinoStatus {
    var mode: ArduinoMode
    var currentAngle: Int
    var hasObstacle: Bool
}
