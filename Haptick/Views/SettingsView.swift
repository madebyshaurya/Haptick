//
//  SettingsView.swift
//  Haptick
//
//  Settings screen with accessibility controls
//

import SwiftUI

struct SettingsView: View {
    @ObservedObject var hapticEngine: HapticEngine
    @ObservedObject var fallDetection: FallDetectionService
    @ObservedObject var emergencyService: EmergencyService

    @Environment(\.dismiss) var dismiss
    @State private var showAddContact = false
    @State private var audioAlertsEnabled = true

    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 30) {
                        // Header
                        HStack {
                            Text("Settings")
                                .font(.system(size: 42, weight: .bold))
                                .foregroundColor(.white)
                            Spacer()
                            Button(action: {
                                hapticEngine.playConfirmation()
                                dismiss()
                            }) {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 32))
                                    .foregroundColor(.white)
                            }
                            .accessibilityLabel("Close settings")
                        }
                        .padding()

                        // Haptic Settings
                        VStack(alignment: .leading, spacing: 20) {
                            Text("Haptic Feedback")
                                .font(.system(size: 32, weight: .semibold))
                                .foregroundColor(.white)

                            VStack(spacing: 16) {
                                // Haptic toggle
                                HStack {
                                    Text("Enable Haptics")
                                        .font(.system(size: 24, weight: .medium))
                                        .foregroundColor(.white)
                                    Spacer()
                                    Toggle("", isOn: $hapticEngine.isEnabled)
                                        .labelsHidden()
                                        .scaleEffect(1.5)
                                        .onChange(of: hapticEngine.isEnabled) { oldValue, newValue in
                                            if newValue {
                                                hapticEngine.playConfirmation()
                                            }
                                        }
                                }
                                .padding()
                                .background(Color.white.opacity(0.1))
                                .cornerRadius(12)
                                .accessibilityElement(children: .combine)
                                .accessibilityLabel("Enable haptic feedback, \(hapticEngine.isEnabled ? "on" : "off")")

                                // Intensity slider
                                VStack(alignment: .leading, spacing: 12) {
                                    Text("Haptic Intensity: \(Int(hapticEngine.intensity * 100))%")
                                        .font(.system(size: 24, weight: .medium))
                                        .foregroundColor(.white)

                                    Slider(value: $hapticEngine.intensity, in: 0...1, step: 0.1)
                                        .accentColor(.blue)
                                        .onChange(of: hapticEngine.intensity) { oldValue, newValue in
                                            hapticEngine.playConfirmation()
                                        }
                                }
                                .padding()
                                .background(Color.white.opacity(0.1))
                                .cornerRadius(12)
                                .accessibilityElement(children: .combine)
                                .accessibilityLabel("Haptic intensity: \(Int(hapticEngine.intensity * 100)) percent")
                                .accessibilityHint("Swipe up or down to adjust")

                                // Test button
                                Button(action: {
                                    hapticEngine.playSuccess()
                                }) {
                                    Text("Test Haptic")
                                        .font(.system(size: 24, weight: .semibold))
                                        .foregroundColor(.black)
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 60)
                                        .background(Color.white)
                                        .cornerRadius(12)
                                }
                                .accessibilityLabel("Test haptic feedback")
                                .accessibilityHint("Double tap to feel a sample haptic pattern")
                            }
                        }
                        .padding(.horizontal)

                        // Fall Detection Settings
                        VStack(alignment: .leading, spacing: 20) {
                            Text("Fall Detection")
                                .font(.system(size: 32, weight: .semibold))
                                .foregroundColor(.white)

                            VStack(alignment: .leading, spacing: 12) {
                                Text("Sensitivity: \(Int(fallDetection.sensitivity * 100))%")
                                    .font(.system(size: 24, weight: .medium))
                                    .foregroundColor(.white)

                                Text("Higher sensitivity may result in false positives")
                                    .font(.system(size: 18))
                                    .foregroundColor(.white.opacity(0.7))

                                Slider(value: $fallDetection.sensitivity, in: 0...1, step: 0.1)
                                    .accentColor(.orange)
                            }
                            .padding()
                            .background(Color.white.opacity(0.1))
                            .cornerRadius(12)
                            .accessibilityElement(children: .combine)
                            .accessibilityLabel("Fall detection sensitivity: \(Int(fallDetection.sensitivity * 100)) percent")
                            .accessibilityHint("Swipe up or down to adjust. Higher values may cause false alarms")
                        }
                        .padding(.horizontal)

                        // Audio Settings
                        VStack(alignment: .leading, spacing: 20) {
                            Text("Audio Alerts")
                                .font(.system(size: 32, weight: .semibold))
                                .foregroundColor(.white)

                            HStack {
                                Text("Enable Audio Beeps")
                                    .font(.system(size: 24, weight: .medium))
                                    .foregroundColor(.white)
                                Spacer()
                                Toggle("", isOn: $audioAlertsEnabled)
                                    .labelsHidden()
                                    .scaleEffect(1.5)
                            }
                            .padding()
                            .background(Color.white.opacity(0.1))
                            .cornerRadius(12)
                            .accessibilityElement(children: .combine)
                            .accessibilityLabel("Enable audio beeps, \(audioAlertsEnabled ? "on" : "off")")
                        }
                        .padding(.horizontal)

                        // Emergency Contacts
                        VStack(alignment: .leading, spacing: 20) {
                            HStack {
                                Text("Emergency Contacts")
                                    .font(.system(size: 32, weight: .semibold))
                                    .foregroundColor(.white)
                                Spacer()
                                Button(action: {
                                    hapticEngine.playConfirmation()
                                    showAddContact = true
                                }) {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.system(size: 32))
                                        .foregroundColor(.green)
                                }
                                .accessibilityLabel("Add emergency contact")
                            }

                            if emergencyService.emergencyContacts.isEmpty {
                                Text("No emergency contacts added")
                                    .font(.system(size: 22))
                                    .foregroundColor(.white.opacity(0.6))
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .padding()
                                    .accessibilityLabel("No emergency contacts added yet")
                            } else {
                                ForEach(emergencyService.emergencyContacts) { contact in
                                    EmergencyContactRow(
                                        contact: contact,
                                        hapticEngine: hapticEngine,
                                        onDelete: {
                                            emergencyService.removeContact(contact)
                                        }
                                    )
                                }
                            }
                        }
                        .padding(.horizontal)

                        Spacer(minLength: 40)
                    }
                }
            }
            .sheet(isPresented: $showAddContact) {
                AddContactView(
                    hapticEngine: hapticEngine,
                    emergencyService: emergencyService
                )
            }
            .preferredColorScheme(.dark)
        }
    }
}

// MARK: - Emergency Contact Row
struct EmergencyContactRow: View {
    let contact: EmergencyContact
    @ObservedObject var hapticEngine: HapticEngine
    let onDelete: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(contact.name)
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundColor(.white)
                    if contact.isPrimary {
                        Text("PRIMARY")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.black)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.green)
                            .cornerRadius(6)
                    }
                }
                Text(contact.phoneNumber)
                    .font(.system(size: 20))
                    .foregroundColor(.white.opacity(0.8))
            }

            Spacer()

            Button(action: {
                hapticEngine.playWarning()
                onDelete()
            }) {
                Image(systemName: "trash.fill")
                    .font(.system(size: 24))
                    .foregroundColor(.red)
            }
            .accessibilityLabel("Delete \(contact.name)")
        }
        .padding()
        .background(Color.white.opacity(0.1))
        .cornerRadius(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(contact.name), \(contact.phoneNumber)\(contact.isPrimary ? ", primary contact" : "")")
    }
}

// MARK: - Add Contact View
struct AddContactView: View {
    @ObservedObject var hapticEngine: HapticEngine
    @ObservedObject var emergencyService: EmergencyService

    @Environment(\.dismiss) var dismiss

    @State private var name = ""
    @State private var phoneNumber = ""
    @State private var isPrimary = false

    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()

                VStack(spacing: 30) {
                    Text("Add Emergency Contact")
                        .font(.system(size: 36, weight: .bold))
                        .foregroundColor(.white)
                        .padding()

                    VStack(spacing: 20) {
                        // Name field
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Name")
                                .font(.system(size: 24, weight: .semibold))
                                .foregroundColor(.white)
                            TextField("Contact name", text: $name)
                                .font(.system(size: 22))
                                .padding()
                                .background(Color.white.opacity(0.9))
                                .cornerRadius(12)
                                .accessibilityLabel("Contact name")
                        }

                        // Phone field
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Phone Number")
                                .font(.system(size: 24, weight: .semibold))
                                .foregroundColor(.white)
                            TextField("Phone number", text: $phoneNumber)
                                .font(.system(size: 22))
                                .keyboardType(.phonePad)
                                .padding()
                                .background(Color.white.opacity(0.9))
                                .cornerRadius(12)
                                .accessibilityLabel("Phone number")
                        }

                        // Primary toggle
                        HStack {
                            Text("Set as Primary")
                                .font(.system(size: 24, weight: .medium))
                                .foregroundColor(.white)
                            Spacer()
                            Toggle("", isOn: $isPrimary)
                                .labelsHidden()
                                .scaleEffect(1.5)
                        }
                        .padding()
                        .background(Color.white.opacity(0.1))
                        .cornerRadius(12)
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel("Set as primary contact, \(isPrimary ? "on" : "off")")
                    }
                    .padding(.horizontal)

                    // Save button
                    Button(action: {
                        hapticEngine.playSuccess()
                        emergencyService.addContact(
                            name: name,
                            phoneNumber: phoneNumber,
                            isPrimary: isPrimary
                        )
                        dismiss()
                    }) {
                        Text("Save Contact")
                            .font(.system(size: 28, weight: .semibold))
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .frame(height: 70)
                            .background(Color.green)
                            .cornerRadius(16)
                    }
                    .disabled(name.isEmpty || phoneNumber.isEmpty)
                    .opacity(name.isEmpty || phoneNumber.isEmpty ? 0.5 : 1.0)
                    .padding(.horizontal)
                    .accessibilityLabel("Save contact")
                    .accessibilityHint("Double tap to save this emergency contact")

                    // Cancel button
                    Button(action: {
                        hapticEngine.playConfirmation()
                        dismiss()
                    }) {
                        Text("Cancel")
                            .font(.system(size: 24, weight: .medium))
                            .foregroundColor(.white)
                    }
                    .accessibilityLabel("Cancel")

                    Spacer()
                }
            }
            .preferredColorScheme(.dark)
        }
    }
}

#Preview {
    SettingsView(
        hapticEngine: HapticEngine(),
        fallDetection: FallDetectionService(),
        emergencyService: EmergencyService()
    )
}
