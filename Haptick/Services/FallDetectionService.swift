//
//  FallDetectionService.swift
//  Haptick
//
//  Detects falls using iPhone accelerometer/gyroscope
//

import Foundation
import CoreMotion
import Combine

class FallDetectionService: ObservableObject {
    // MARK: - Published Properties
    @Published var isMonitoring = false
    @Published var fallDetected = false
    @Published var sensitivity: Double = 0.7 // 0.0 (low) to 1.0 (high)

    // MARK: - Private Properties
    private let motionManager = CMMotionManager()
    private var onFallDetected: (() -> Void)?

    // Fall detection thresholds
    private let accelerationThresholdLow: Double = 2.0  // Low sensitivity
    private let accelerationThresholdHigh: Double = 1.5 // High sensitivity
    private let gyroThreshold: Double = 2.5

    // MARK: - Initialization
    init() {
        setupMotionManager()
    }

    // MARK: - Setup
    private func setupMotionManager() {
        guard motionManager.isDeviceMotionAvailable else {
            print("Device motion not available")
            return
        }

        motionManager.deviceMotionUpdateInterval = 0.1 // 10 Hz
    }

    // MARK: - Public Methods

    /// Start monitoring for falls
    func startMonitoring(onFallDetected: @escaping () -> Void) {
        self.onFallDetected = onFallDetected

        guard motionManager.isDeviceMotionAvailable else {
            print("Cannot start monitoring - device motion unavailable")
            return
        }

        isMonitoring = true
        fallDetected = false

        motionManager.startDeviceMotionUpdates(to: .main) { [weak self] motion, error in
            guard let self = self, let motion = motion else { return }
            self.processMotionData(motion)
        }
    }

    /// Stop monitoring for falls
    func stopMonitoring() {
        motionManager.stopDeviceMotionUpdates()
        isMonitoring = false
    }

    /// Reset fall detection state
    func resetFallState() {
        fallDetected = false
    }

    // MARK: - Private Methods

    private func processMotionData(_ motion: CMDeviceMotion) {
        // Calculate total acceleration magnitude
        let acceleration = motion.userAcceleration
        let totalAcceleration = sqrt(
            pow(acceleration.x, 2) +
            pow(acceleration.y, 2) +
            pow(acceleration.z, 2)
        )

        // Calculate rotation rate magnitude
        let rotation = motion.rotationRate
        let totalRotation = sqrt(
            pow(rotation.x, 2) +
            pow(rotation.y, 2) +
            pow(rotation.z, 2)
        )

        // Adjust threshold based on sensitivity
        let threshold = accelerationThresholdLow - (sensitivity * (accelerationThresholdLow - accelerationThresholdHigh))

        // Detect fall: sudden acceleration spike + significant rotation
        if totalAcceleration > threshold && totalRotation > gyroThreshold {
            detectFall()
        }
    }

    private func detectFall() {
        guard !fallDetected else { return }

        fallDetected = true
        onFallDetected?()

        // Auto-reset after 5 seconds if not manually reset
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
            self?.resetFallState()
        }
    }
}
