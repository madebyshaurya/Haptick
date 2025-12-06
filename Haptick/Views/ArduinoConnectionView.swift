//
//  ArduinoConnectionView.swift
//  Haptick
//
//  USB connection setup screen
//

import SwiftUI

struct ArduinoConnectionView: View {
    @ObservedObject var arduinoManager: ArduinoSerialManager
    @ObservedObject var hapticEngine: HapticEngine
    @State private var ipAddress: String = ""
    @State private var useDemoMode: Bool = false

    var body: some View {
        ZStack {
            // White background
            Color.white
                .ignoresSafeArea()
                .onTapGesture {
                    hideKeyboard()
                }
                .preferredColorScheme(.light)

            VStack(spacing: 30) {
                Spacer()

                // Logo/Title
                VStack(spacing: 16) {
                    Image(systemName: "waveform.path.ecg")
                        .font(.system(size: 80))
                        .foregroundColor(.black)

                    Text("Haptick")
                        .font(.system(size: 48, weight: .bold))
                        .foregroundColor(.black)

                    Text("Haptic Notification System")
                        .font(.headline)
                        .foregroundColor(.black.opacity(0.7))
                }

                Spacer()

                // Connection instructions
                VStack(spacing: 20) {
                    VStack(alignment: .leading, spacing: 12) {
                        InstructionRow(
                            number: "1",
                            text: "Run bridge on Mac"
                        )
                        InstructionRow(
                            number: "2",
                            text: "Connect Arduino to Mac"
                        )
                        InstructionRow(
                            number: "3",
                            text: "Enter Mac's IP address"
                        )
                    }
                    .padding()
                    .background(Color.black.opacity(0.05))
                    .cornerRadius(16)

                    // IP Address input
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Mac IP Address")
                            .font(.caption)
                            .foregroundColor(.black.opacity(0.6))

                        TextField("192.168.1.x", text: $ipAddress)
                            .textFieldStyle(PlainTextFieldStyle())
                            .padding()
                            .background(Color.black.opacity(0.05))
                            .cornerRadius(10)
                            .keyboardType(.decimalPad)
                            .autocapitalization(.none)
                            .disableAutocorrection(true)
                            .foregroundColor(.black)

                        Text("Port: 8888 (automatic)")
                            .font(.caption2)
                            .foregroundColor(.black.opacity(0.5))
                    }

                    // Demo mode toggle
                    Toggle(isOn: $useDemoMode) {
                        Text("Demo Mode (no hardware)")
                            .foregroundColor(.black)
                            .font(.subheadline)
                    }
                    .toggleStyle(SwitchToggleStyle(tint: .black))
                    .padding()
                    .background(Color.black.opacity(0.05))
                    .cornerRadius(10)

                    // Status
                    Text(arduinoManager.connectionStatus)
                        .font(.subheadline)
                        .foregroundColor(.black.opacity(0.6))

                    // Connect button
                    Button(action: {
                        hideKeyboard()
                        hapticEngine.playConfirmation()
                        if useDemoMode {
                            arduinoManager.connect()
                        } else {
                            arduinoManager.connect(to: ipAddress)
                        }
                    }) {
                        HStack {
                            Image(systemName: useDemoMode ? "play.circle.fill" : "wifi.circle.fill")
                            Text(useDemoMode ? "Start Demo Mode" : "Connect via WiFi")
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.black)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                    }
                }
                .padding(.horizontal, 32)

                Spacer()

                // Help text
                Text("See WIFI_SETUP.md for bridge instructions")
                    .font(.caption)
                    .foregroundColor(.black.opacity(0.5))
                    .padding(.bottom, 20)
            }
        }
    }

    private func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

struct InstructionRow: View {
    let number: String
    let text: String

    var body: some View {
        HStack(spacing: 16) {
            Text(number)
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.white)
                .frame(width: 36, height: 36)
                .background(Color.black)
                .clipShape(Circle())

            Text(text)
                .font(.body)
                .foregroundColor(.black)

            Spacer()
        }
    }
}

#Preview {
    ArduinoConnectionView(
        arduinoManager: ArduinoSerialManager(),
        hapticEngine: HapticEngine()
    )
}
