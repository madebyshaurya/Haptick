//
//  DashboardView.swift
//  Haptick
//
//  Main dashboard with large, accessible controls
//

import SwiftUI

struct DashboardView: View {
    @ObservedObject var bluetoothManager: BluetoothManager
    @ObservedObject var hapticEngine: HapticEngine
    @ObservedObject var fallDetection: FallDetectionService
    @ObservedObject var emergencyService: EmergencyService

    @State private var showEmergencyAlert = false
    @State private var showSettings = false

    var body: some View {
        NavigationView {
            ZStack {
                // High contrast background
                Color.black.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 30) {
                        // Header
                        HStack {
                            Text("Haptick")
                                .font(.system(size: 42, weight: .bold))
                                .foregroundColor(.white)
                            Spacer()
                            Button(action: {
                                hapticEngine.playConfirmation()
                                showSettings = true
                            }) {
                                Image(systemName: "gearshape.fill")
                                    .font(.system(size: 32))
                                    .foregroundColor(.white)
                            }
                            .accessibilityLabel("Settings")
                        }
                        .padding(.horizontal)
                        .padding(.top)

                        // Connection status banner
                        if !bluetoothManager.isConnected {
                            Text("Device Not Connected")
                                .font(.system(size: 24, weight: .semibold))
                                .foregroundColor(.black)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.yellow)
                                .cornerRadius(12)
                                .padding(.horizontal)
                                .accessibilityLabel("Warning: Device not connected")
                        }

                        // Main control grid
                        VStack(spacing: 20) {
                            // Row 1: Battery and Obstacle Status
                            HStack(spacing: 20) {
                                BatteryCard(batteryLevel: bluetoothManager.latestData?.batteryLevel ?? 0)
                                LegacyObstacleCard(
                                    distance: bluetoothManager.latestData?.obstacleDistance ?? 999,
                                    hapticEngine: hapticEngine
                                )
                            }

                            // Row 2: Fall Detection and Emergency
                            HStack(spacing: 20) {
                                FallDetectionCard(
                                    fallDetection: fallDetection,
                                    hapticEngine: hapticEngine,
                                    emergencyService: emergencyService
                                )
                                EmergencyCard(
                                    hapticEngine: hapticEngine,
                                    onTrigger: {
                                        showEmergencyAlert = true
                                    }
                                )
                            }
                        }
                        .padding(.horizontal)

                        Spacer(minLength: 40)
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView(
                    hapticEngine: hapticEngine,
                    fallDetection: fallDetection,
                    emergencyService: emergencyService
                )
            }
            .alert("Emergency SOS", isPresented: $showEmergencyAlert) {
                Button("Cancel", role: .cancel) {
                    emergencyService.cancelEmergency()
                }
                Button("Confirm Emergency", role: .destructive) {
                    hapticEngine.playWarning()
                    emergencyService.triggerEmergency()
                }
            } message: {
                Text("This will call your emergency contact and share your location. Are you sure?")
            }
            .preferredColorScheme(.dark)
        }
    }
}

// MARK: - Battery Card
struct BatteryCard: View {
    let batteryLevel: Int

    var batteryColor: Color {
        if batteryLevel > 50 { return .green }
        if batteryLevel > 20 { return .yellow }
        return .red
    }

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "battery.100")
                .font(.system(size: 50))
                .foregroundColor(batteryColor)
                .accessibilityHidden(true)

            Text("\(batteryLevel)%")
                .font(.system(size: 48, weight: .bold))
                .foregroundColor(.white)

            Text("Battery")
                .font(.system(size: 20, weight: .medium))
                .foregroundColor(.white.opacity(0.8))
        }
        .frame(maxWidth: .infinity)
        .frame(height: 180)
        .background(Color.white.opacity(0.1))
        .cornerRadius(20)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Battery level: \(batteryLevel) percent")
    }
}

// MARK: - Obstacle Card (Legacy)
struct LegacyObstacleCard: View {
    let distance: Double
    @ObservedObject var hapticEngine: HapticEngine

    var proximity: ObstacleProximity {
        ObstacleProximity(distance: distance)
    }

    var proximityColor: Color {
        switch proximity {
        case .clear: return .green
        case .far: return .blue
        case .medium: return .yellow
        case .close: return .orange
        case .veryClose: return .red
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "sensor.fill")
                .font(.system(size: 50))
                .foregroundColor(proximityColor)
                .accessibilityHidden(true)

            Text(proximity.distanceText)
                .font(.system(size: 32, weight: .bold))
                .foregroundColor(.white)
                .minimumScaleFactor(0.5)

            Text("Obstacle")
                .font(.system(size: 20, weight: .medium))
                .foregroundColor(.white.opacity(0.8))
        }
        .frame(maxWidth: .infinity)
        .frame(height: 180)
        .background(proximityColor.opacity(0.2))
        .cornerRadius(20)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Obstacle status: \(proximity.description)")
        .onChange(of: proximity) { oldValue, newValue in
            hapticEngine.updateForObstacle(proximity: newValue)
        }
    }
}

// MARK: - Fall Detection Card
struct FallDetectionCard: View {
    @ObservedObject var fallDetection: FallDetectionService
    @ObservedObject var hapticEngine: HapticEngine
    @ObservedObject var emergencyService: EmergencyService

    var body: some View {
        Button(action: {
            hapticEngine.playConfirmation()
            if fallDetection.isMonitoring {
                fallDetection.stopMonitoring()
            } else {
                fallDetection.startMonitoring {
                    // On fall detected
                    hapticEngine.playWarning()
                    emergencyService.triggerEmergency()
                }
            }
        }) {
            VStack(spacing: 12) {
                Image(systemName: fallDetection.isMonitoring ? "figure.fall.circle.fill" : "figure.fall.circle")
                    .font(.system(size: 50))
                    .foregroundColor(fallDetection.isMonitoring ? .green : .white)
                    .accessibilityHidden(true)

                Text(fallDetection.isMonitoring ? "Active" : "Inactive")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundColor(.white)

                Text("Fall Detection")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(.white.opacity(0.8))
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 180)
        .background(fallDetection.isMonitoring ? Color.green.opacity(0.2) : Color.white.opacity(0.1))
        .cornerRadius(20)
        .accessibilityLabel("Fall detection: \(fallDetection.isMonitoring ? "Active" : "Inactive")")
        .accessibilityHint("Double tap to \(fallDetection.isMonitoring ? "disable" : "enable") fall detection")
    }
}

// MARK: - Emergency Card
struct EmergencyCard: View {
    @ObservedObject var hapticEngine: HapticEngine
    let onTrigger: () -> Void

    var body: some View {
        Button(action: {
            hapticEngine.playWarning()
            onTrigger()
        }) {
            VStack(spacing: 12) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 50))
                    .foregroundColor(.white)
                    .accessibilityHidden(true)

                Text("SOS")
                    .font(.system(size: 48, weight: .bold))
                    .foregroundColor(.white)

                Text("Emergency")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(.white.opacity(0.9))
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 180)
        .background(Color.red.opacity(0.8))
        .cornerRadius(20)
        .accessibilityLabel("Emergency SOS")
        .accessibilityHint("Double tap to trigger emergency alert and call contacts")
    }
}

#Preview {
    DashboardView(
        bluetoothManager: BluetoothManager(),
        hapticEngine: HapticEngine(),
        fallDetection: FallDetectionService(),
        emergencyService: EmergencyService()
    )
}
