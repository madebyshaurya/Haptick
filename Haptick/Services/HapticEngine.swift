//
//  HapticEngine.swift
//  Haptick
//
//  Generates haptic feedback patterns based on obstacle proximity
//

import Foundation
import CoreHaptics
import UIKit
import Combine

class HapticEngine: ObservableObject {
    // MARK: - Properties
    @Published var isEnabled = true
    @Published var intensity: Float = 1.0 // 0.0 to 1.0
    @Published var engineStatus = "Initializing..."

    private var engine: CHHapticEngine?
    private var currentProximity: ObstacleProximity = .clear
    private var feedbackTimer: Timer?

    // MARK: - Initialization
    init() {
        setupHapticEngine()
    }

    // MARK: - Setup
    private func setupHapticEngine() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
            print("⚠️ Device doesn't support haptics")
            DispatchQueue.main.async {
                self.engineStatus = "Not supported"
            }
            return
        }

        do {
            engine = try CHHapticEngine()
            try engine?.start()
            print("✅ Haptic engine started successfully")
            DispatchQueue.main.async {
                self.engineStatus = "Running"
            }

            // Handle engine reset
            engine?.resetHandler = { [weak self] in
                print("🔄 Haptic engine reset")
                DispatchQueue.main.async {
                    self?.engineStatus = "Resetting..."
                }
                do {
                    try self?.engine?.start()
                    print("✅ Haptic engine restarted")
                    DispatchQueue.main.async {
                        self?.engineStatus = "Running"
                    }
                } catch {
                    print("❌ Failed to restart haptic engine: \(error)")
                    DispatchQueue.main.async {
                        self?.engineStatus = "Error: \(error.localizedDescription)"
                    }
                }
            }

            // Handle engine stopped
            engine?.stoppedHandler = { [weak self] reason in
                print("⚠️ Haptic engine stopped: \(reason)")
                DispatchQueue.main.async {
                    self?.engineStatus = "Stopped: \(reason)"
                    do {
                        try self?.engine?.start()
                        print("✅ Haptic engine restarted after stop")
                        self?.engineStatus = "Running"
                    } catch {
                        print("❌ Failed to restart haptic engine: \(error)")
                        self?.engineStatus = "Error: \(error.localizedDescription)"
                    }
                }
            }
        } catch {
            print("❌ Failed to create haptic engine: \(error)")
            DispatchQueue.main.async {
                self.engineStatus = "Error: \(error.localizedDescription)"
            }
        }
    }

    // MARK: - Public Methods

    /// Update haptic feedback based on obstacle distance
    func updateForObstacle(proximity: ObstacleProximity) {
        guard isEnabled else { return }

        // Only update if proximity changed
        guard proximity != currentProximity else { return }
        currentProximity = proximity

        // Cancel existing timer
        feedbackTimer?.invalidate()

        // Generate appropriate feedback pattern
        switch proximity {
        case .clear:
            // No haptic feedback
            break

        case .far:
            // Gentle pulse every 3 seconds
            startRepeatingPattern(interval: 3.0, intensity: 0.3 * intensity)

        case .medium:
            // Moderate pulse every 1.5 seconds
            startRepeatingPattern(interval: 1.5, intensity: 0.6 * intensity)

        case .close:
            // Strong pulse every 0.8 seconds
            startRepeatingPattern(interval: 0.8, intensity: 0.85 * intensity)

        case .veryClose:
            // Rapid strong pulses
            playUrgentPattern()
        }
    }

    /// Play a single confirmation haptic (for button presses, etc.)
    func playConfirmation() {
        guard isEnabled else { return }

        let intensity = CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.7)
        let sharpness = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5)

        let event = CHHapticEvent(eventType: .hapticTransient, parameters: [intensity, sharpness], relativeTime: 0)

        playPattern(events: [event])
    }

    /// Play success pattern (for successful connection, etc.)
    func playSuccess() {
        guard isEnabled else { return }

        let events = [
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.6),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.3)
            ], relativeTime: 0),
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.8),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5)
            ], relativeTime: 0.15)
        ]

        playPattern(events: events)
    }

    /// Play error/warning pattern
    func playWarning() {
        guard isEnabled else { return }

        let events = [
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 1.0)
            ], relativeTime: 0),
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 1.0)
            ], relativeTime: 0.2)
        ]

        playPattern(events: events)
    }

    /// Stop all haptic feedback
    func stopFeedback() {
        feedbackTimer?.invalidate()
        feedbackTimer = nil
        currentProximity = .clear
    }

    // MARK: - Private Methods

    private func startRepeatingPattern(interval: TimeInterval, intensity: Float) {
        // Play immediately
        playSinglePulse(intensity: intensity)

        // Setup timer for repeating
        feedbackTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            self?.playSinglePulse(intensity: intensity)
        }
    }

    private func playSinglePulse(intensity: Float) {
        let event = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5)
            ],
            relativeTime: 0
        )

        playPattern(events: [event])
    }

    private func playUrgentPattern() {
        // Cancel timer for urgent pattern
        feedbackTimer?.invalidate()

        // Create rapid pulse sequence
        let pulseCount = 5
        var events: [CHHapticEvent] = []

        for i in 0..<pulseCount {
            let event = CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 1.0)
                ],
                relativeTime: TimeInterval(i) * 0.15
            )
            events.append(event)
        }

        playPattern(events: events)

        // Repeat urgent pattern every 1 second
        feedbackTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.playUrgentPattern()
        }
    }

    private func playPattern(events: [CHHapticEvent]) {
        guard let engine = engine else {
            print("⚠️ Haptic engine not available, using fallback")
            playFallbackHaptic()
            return
        }

        do {
            // Try to start engine if needed
            try? engine.start()

            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: 0)
        } catch {
            print("❌ Failed to play haptic pattern: \(error)")
            playFallbackHaptic()
        }
    }

    /// Fallback to UIKit haptics if CoreHaptics fails
    private func playFallbackHaptic() {
        let generator = UIImpactFeedbackGenerator(style: .heavy)
        generator.prepare()
        generator.impactOccurred()
    }
}
