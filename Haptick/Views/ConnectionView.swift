//
//  ConnectionView.swift
//  Haptick
//
//  Bluetooth device connection screen with high accessibility
//

import SwiftUI
import CoreBluetooth

struct ConnectionView: View {
    @ObservedObject var bluetoothManager: BluetoothManager
    @ObservedObject var hapticEngine: HapticEngine

    var body: some View {
        ZStack {
            // High contrast background
            Color.black.ignoresSafeArea()

            VStack(spacing: 40) {
                // Title
                Text("Haptick")
                    .font(.system(size: 48, weight: .bold))
                    .foregroundColor(.white)
                    .accessibilityAddTraits(.isHeader)

                // Connection status indicator
                VStack(spacing: 20) {
                    Image(systemName: bluetoothManager.isConnected ? "checkmark.circle.fill" : "antenna.radiowaves.left.and.right")
                        .font(.system(size: 80))
                        .foregroundColor(bluetoothManager.isConnected ? .green : .white)
                        .accessibilityHidden(true)

                    Text(bluetoothManager.connectionStatus)
                        .font(.system(size: 32, weight: .medium))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.5)
                        .accessibilityLabel("Connection status: \(bluetoothManager.connectionStatus)")
                }
                .padding()

                // Action buttons
                VStack(spacing: 20) {
                    if !bluetoothManager.isConnected {
                        // Scan button
                        Button(action: {
                            hapticEngine.playConfirmation()
                            bluetoothManager.startScanning()
                        }) {
                            Text(bluetoothManager.isScanning ? "Scanning..." : "Scan for Device")
                                .font(.system(size: 28, weight: .semibold))
                                .foregroundColor(.black)
                                .frame(maxWidth: .infinity)
                                .frame(height: 80)
                                .background(Color.white)
                                .cornerRadius(16)
                        }
                        .disabled(bluetoothManager.isScanning)
                        .accessibilityLabel(bluetoothManager.isScanning ? "Scanning for devices" : "Scan for Haptick device")
                        .accessibilityHint("Double tap to start scanning for nearby Haptick walking sticks")

                        // Device list
                        if !bluetoothManager.discoveredDevices.isEmpty {
                            VStack(spacing: 12) {
                                Text("Found Devices")
                                    .font(.system(size: 24, weight: .medium))
                                    .foregroundColor(.white)

                                ForEach(bluetoothManager.discoveredDevices, id: \.identifier) { device in
                                    Button(action: {
                                        hapticEngine.playConfirmation()
                                        bluetoothManager.connect(to: device)
                                    }) {
                                        HStack {
                                            Image(systemName: "antenna.radiowaves.left.and.right")
                                                .font(.system(size: 24))
                                            Text(device.name ?? "Unknown Device")
                                                .font(.system(size: 24, weight: .medium))
                                            Spacer()
                                            Image(systemName: "chevron.right")
                                        }
                                        .foregroundColor(.black)
                                        .padding()
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 70)
                                        .background(Color.white.opacity(0.9))
                                        .cornerRadius(12)
                                    }
                                    .accessibilityLabel("Connect to \(device.name ?? "unknown device")")
                                    .accessibilityHint("Double tap to connect to this device")
                                }
                            }
                            .padding(.top, 20)
                        }
                    } else {
                        // Disconnect button
                        Button(action: {
                            hapticEngine.playConfirmation()
                            bluetoothManager.disconnect()
                        }) {
                            Text("Disconnect")
                                .font(.system(size: 28, weight: .semibold))
                                .foregroundColor(.black)
                                .frame(maxWidth: .infinity)
                                .frame(height: 80)
                                .background(Color.red.opacity(0.8))
                                .cornerRadius(16)
                        }
                        .accessibilityLabel("Disconnect from device")
                        .accessibilityHint("Double tap to disconnect from current device")
                    }
                }
                .padding(.horizontal)

                Spacer()
            }
            .padding()
        }
        .preferredColorScheme(.dark)
    }
}

#Preview {
    ConnectionView(bluetoothManager: BluetoothManager(), hapticEngine: HapticEngine())
}
