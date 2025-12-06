//
//  EmergencyScreen.swift
//  Haptick
//
//  Fall detection emergency response screen
//

import SwiftUI
import CoreLocation

struct EmergencyScreen: View {
    @ObservedObject var emergencyService: EmergencyService
    @ObservedObject var hapticEngine: HapticEngine
    @State private var countdown: Int = 10
    @State private var timer: Timer?
    @Environment(\.dismiss) var dismiss

    var body: some View {
        ZStack {
            // Red emergency background
            Color.red
                .ignoresSafeArea()

            VStack(spacing: 40) {
                Spacer()

                // Warning icon with pulse animation
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 100))
                    .foregroundColor(.white)
                    .scaleEffect(countdown % 2 == 0 ? 1.0 : 1.2)
                    .animation(.easeInOut(duration: 0.5), value: countdown)

                // Fall detected message
                VStack(spacing: 16) {
                    Text("FALL DETECTED")
                        .font(.system(size: 36, weight: .bold))
                        .foregroundColor(.white)

                    Text("Are you OK?")
                        .font(.title)
                        .foregroundColor(.white.opacity(0.9))
                }

                // Countdown circle
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.3), lineWidth: 20)
                        .frame(width: 200, height: 200)

                    Circle()
                        .trim(from: 0, to: CGFloat(countdown) / 10.0)
                        .stroke(Color.white, style: StrokeStyle(lineWidth: 20, lineCap: .round))
                        .frame(width: 200, height: 200)
                        .rotationEffect(.degrees(-90))
                        .animation(.linear(duration: 1), value: countdown)

                    VStack(spacing: 8) {
                        Text("\(countdown)")
                            .font(.system(size: 60, weight: .bold))
                            .foregroundColor(.white)

                        Text("seconds")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.8))
                    }
                }

                // Instructions
                VStack(spacing: 12) {
                    Text("Tap anywhere if you're OK")
                        .font(.headline)
                        .foregroundColor(.white)

                    Text("Emergency services will be contacted automatically")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.8))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                Spacer()

                // Manual SOS button
                Button(action: {
                    hapticEngine.playWarning()
                    triggerEmergency()
                }) {
                    HStack {
                        Image(systemName: "phone.fill")
                        Text("CALL NOW")
                            .fontWeight(.bold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.white)
                    .foregroundColor(.red)
                    .cornerRadius(12)
                }
                .padding(.horizontal, 40)
                .padding(.bottom, 40)
            }
        }
        .onAppear {
            startCountdown()
            // Play urgent haptic pattern
            hapticEngine.playWarning()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                hapticEngine.playWarning()
            }
        }
        .onDisappear {
            timer?.invalidate()
        }
        .onTapGesture {
            // User is OK - cancel emergency
            hapticEngine.playConfirmation()
            cancelEmergency()
        }
    }

    private func startCountdown() {
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            if countdown > 0 {
                countdown -= 1
                hapticEngine.playConfirmation()
            } else {
                // Countdown finished - trigger emergency
                triggerEmergency()
            }
        }
    }

    private func triggerEmergency() {
        timer?.invalidate()
        emergencyService.triggerEmergency()
        // Don't dismiss - show emergency in progress
    }

    private func cancelEmergency() {
        timer?.invalidate()
        dismiss()
    }
}


#Preview {
    EmergencyScreen(
        emergencyService: EmergencyService(),
        hapticEngine: HapticEngine()
    )
}
