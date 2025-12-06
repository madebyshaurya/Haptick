//
//  ContentView.swift
//  Haptick
//
//  Main app coordinator view
//

import SwiftUI

struct ContentView: View {
    // Shared services
    @StateObject private var arduinoManager = ArduinoSerialManager()
    @StateObject private var hapticEngine = HapticEngine()
    @StateObject private var fallDetection = FallDetectionService()
    @StateObject private var emergencyService = EmergencyService()

    var body: some View {
        ZStack {
            if arduinoManager.isConnected {
                // Show hybrid dashboard when connected
                HybridDashboardView(
                    arduinoManager: arduinoManager,
                    hapticEngine: hapticEngine
                )
            } else {
                // Show connection screen when not connected
                ArduinoConnectionView(
                    arduinoManager: arduinoManager,
                    hapticEngine: hapticEngine
                )
            }
        }
        .onAppear {
            // Request location permission on launch
            emergencyService.requestLocationPermission()
        }
    }
}

#Preview {
    ContentView()
}
