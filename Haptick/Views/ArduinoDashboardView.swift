//
//  ArduinoDashboardView.swift
//  Haptick
//
//  Main control dashboard for Arduino haptics
//

import SwiftUI

struct ArduinoDashboardView: View {
    @ObservedObject var arduinoManager: ArduinoSerialManager
    @ObservedObject var hapticEngine: HapticEngine

    @State private var selectedIntensity: Int = 2

    var body: some View {
        NavigationView {
            ZStack {
                // Background
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {
                        // Connection status card
                        StatusCard(
                            icon: "checkmark.circle.fill",
                            title: "Arduino Connected",
                            subtitle: arduinoManager.connectionStatus,
                            color: .green
                        )

                        // Quick test section
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Test Vibration")
                                .font(.headline)
                                .padding(.horizontal)

                            VStack(spacing: 12) {
                                TestButton(
                                    title: "Light Vibration",
                                    icon: "circle.fill",
                                    color: .blue
                                ) {
                                    hapticEngine.playConfirmation()
                                    arduinoManager.sendVibration(intensity: 1)
                                }

                                TestButton(
                                    title: "Medium Vibration",
                                    icon: "circle.circle.fill",
                                    color: .orange
                                ) {
                                    hapticEngine.playConfirmation()
                                    arduinoManager.sendVibration(intensity: 2)
                                }

                                TestButton(
                                    title: "Strong Vibration",
                                    icon: "exclamationmark.circle.fill",
                                    color: .red
                                ) {
                                    hapticEngine.playConfirmation()
                                    arduinoManager.sendVibration(intensity: 3)
                                }
                            }
                            .padding(.horizontal)
                        }

                        // Notification simulation
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Simulate Notifications")
                                .font(.headline)
                                .padding(.horizontal)

                            VStack(spacing: 12) {
                                NotificationButton(
                                    app: "Messages",
                                    icon: "message.fill",
                                    color: .green
                                ) {
                                    simulateNotification(type: "message")
                                }

                                NotificationButton(
                                    app: "Phone Call",
                                    icon: "phone.fill",
                                    color: .blue
                                ) {
                                    simulateNotification(type: "call")
                                }

                                NotificationButton(
                                    app: "Alert",
                                    icon: "exclamationmark.triangle.fill",
                                    color: .orange
                                ) {
                                    simulateNotification(type: "alert")
                                }
                            }
                            .padding(.horizontal)
                        }

                        // Arduino response log
                        if !arduinoManager.lastResponse.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Arduino Response")
                                    .font(.headline)

                                Text(arduinoManager.lastResponse)
                                    .font(.system(.body, design: .monospaced))
                                    .padding()
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(Color(.systemGray6))
                                    .cornerRadius(8)
                            }
                            .padding(.horizontal)
                        }

                        // Connection test
                        Button(action: {
                            arduinoManager.ping()
                        }) {
                            HStack {
                                Image(systemName: "antenna.radiowaves.left.and.right")
                                Text("Test Connection")
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color(.systemGray5))
                            .cornerRadius(12)
                        }
                        .padding(.horizontal)

                        // Disconnect button
                        Button(action: {
                            arduinoManager.disconnect()
                        }) {
                            Text("Disconnect")
                                .foregroundColor(.red)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color(.systemGray6))
                                .cornerRadius(12)
                        }
                        .padding(.horizontal)
                    }
                    .padding(.vertical)
                }
            }
            .navigationTitle("Haptick Control")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Helper Functions

    private func simulateNotification(type: String) {
        hapticEngine.playConfirmation()

        switch type {
        case "message":
            arduinoManager.sendVibration(intensity: 1)
        case "call":
            arduinoManager.sendVibration(intensity: 3)
        case "alert":
            arduinoManager.sendVibration(intensity: 2)
        default:
            arduinoManager.sendVibration(intensity: 1)
        }
    }
}

// MARK: - Supporting Views

struct StatusCard: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 32))
                .foregroundColor(color)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            Spacer()
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
        .padding(.horizontal)
    }
}

struct TestButton: View {
    let title: String
    let icon: String
    let color: Color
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
            .background(Color(.systemBackground))
            .cornerRadius(12)
        }
    }
}

struct NotificationButton: View {
    let app: String
    let icon: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(.white)
                    .frame(width: 32, height: 32)
                    .background(color)
                    .cornerRadius(8)

                Text(app)
                    .foregroundColor(.primary)

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding()
            .background(Color(.systemBackground))
            .cornerRadius(12)
        }
    }
}

#Preview {
    ArduinoDashboardView(
        arduinoManager: ArduinoSerialManager(),
        hapticEngine: HapticEngine()
    )
}
