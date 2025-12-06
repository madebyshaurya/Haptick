//
//  DeviceData.swift
//  Haptick
//
//  Data models for Arduino sensor readings
//

import Foundation

/// Represents data received from the Arduino walking stick
struct DeviceData {
    /// Distance to nearest obstacle in centimeters (from ultrasonic sensor)
    var obstacleDistance: Double

    /// Battery percentage (0-100)
    var batteryLevel: Int

    /// Timestamp when data was received
    var timestamp: Date

    /// Optional gyroscope data from Arduino (if available)
    var gyroData: GyroData?

    init(obstacleDistance: Double, batteryLevel: Int, gyroData: GyroData? = nil) {
        self.obstacleDistance = obstacleDistance
        self.batteryLevel = batteryLevel
        self.timestamp = Date()
        self.gyroData = gyroData
    }
}

/// Gyroscope data from Arduino (optional)
struct GyroData {
    var x: Double
    var y: Double
    var z: Double
}

/// Represents obstacle proximity levels
enum ObstacleProximity {
    case clear          // > 200cm
    case far            // 100-200cm
    case medium         // 50-100cm
    case close          // 25-50cm
    case veryClose      // < 25cm

    init(distance: Double) {
        switch distance {
        case 0..<25:
            self = .veryClose
        case 25..<50:
            self = .close
        case 50..<100:
            self = .medium
        case 100..<200:
            self = .far
        default:
            self = .clear
        }
    }

    var description: String {
        switch self {
        case .clear:
            return "Clear path"
        case .far:
            return "Obstacle far away"
        case .medium:
            return "Obstacle approaching"
        case .close:
            return "Obstacle close"
        case .veryClose:
            return "Obstacle very close, stop!"
        }
    }

    var distanceText: String {
        switch self {
        case .clear:
            return "Clear"
        case .far:
            return "Far"
        case .medium:
            return "Medium"
        case .close:
            return "Close"
        case .veryClose:
            return "Very Close!"
        }
    }
}

/// Emergency contact model
struct EmergencyContact: Identifiable, Codable {
    var id = UUID()
    var name: String
    var phoneNumber: String
    var isPrimary: Bool
}
