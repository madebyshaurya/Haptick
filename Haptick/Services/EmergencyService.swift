//
//  EmergencyService.swift
//  Haptick
//
//  Handles emergency SOS functionality
//

import Foundation
import CoreLocation
import UserNotifications
import UIKit
import Combine

class EmergencyService: NSObject, ObservableObject {
    // MARK: - Published Properties
    @Published var emergencyContacts: [EmergencyContact] = []
    @Published var isEmergencyActive = false
    @Published var currentLocation: CLLocation?

    // MARK: - Private Properties
    private let locationManager = CLLocationManager()
    private let userDefaults = UserDefaults.standard
    private let contactsKey = "EmergencyContacts"

    // MARK: - Initialization
    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        loadContacts()
    }

    // MARK: - Public Methods

    /// Trigger emergency SOS
    func triggerEmergency() {
        isEmergencyActive = true

        // Request location
        requestLocation()

        // Call primary contact after 3 seconds (gives time to cancel)
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            guard let self = self, self.isEmergencyActive else { return }
            self.callPrimaryContact()
            self.sendEmergencySMS()
            self.triggerAlarm()
        }
    }

    /// Cancel emergency SOS
    func cancelEmergency() {
        isEmergencyActive = false
    }

    /// Add emergency contact
    func addContact(name: String, phoneNumber: String, isPrimary: Bool = false) {
        // If setting as primary, remove primary from others
        if isPrimary {
            emergencyContacts = emergencyContacts.map { contact in
                var updated = contact
                updated.isPrimary = false
                return updated
            }
        }

        let contact = EmergencyContact(name: name, phoneNumber: phoneNumber, isPrimary: isPrimary)
        emergencyContacts.append(contact)
        saveContacts()
    }

    /// Remove emergency contact
    func removeContact(_ contact: EmergencyContact) {
        emergencyContacts.removeAll { $0.id == contact.id }
        saveContacts()
    }

    /// Update contact
    func updateContact(_ contact: EmergencyContact) {
        if let index = emergencyContacts.firstIndex(where: { $0.id == contact.id }) {
            emergencyContacts[index] = contact
            saveContacts()
        }
    }

    /// Request location permissions
    func requestLocationPermission() {
        locationManager.requestWhenInUseAuthorization()
    }

    // MARK: - Private Methods

    private func requestLocation() {
        switch locationManager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            locationManager.requestLocation()
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
        default:
            print("Location access denied")
        }
    }

    private func callPrimaryContact() {
        guard let primary = emergencyContacts.first(where: { $0.isPrimary }) else {
            // If no primary, use first contact
            guard let contact = emergencyContacts.first else { return }
            makeCall(to: contact.phoneNumber)
            return
        }

        makeCall(to: primary.phoneNumber)
    }

    private func makeCall(to phoneNumber: String) {
        let cleanNumber = phoneNumber.replacingOccurrences(of: "[^0-9+]", with: "", options: .regularExpression)
        guard let url = URL(string: "tel://\(cleanNumber)") else { return }

        if UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url)
        }
    }

    private func sendEmergencySMS() {
        guard let location = currentLocation else { return }

        let message = """
        EMERGENCY ALERT from Haptick!
        User may need assistance.
        Location: https://maps.apple.com/?q=\(location.coordinate.latitude),\(location.coordinate.longitude)
        """

        for contact in emergencyContacts {
            sendSMS(to: contact.phoneNumber, message: message)
        }
    }

    private func sendSMS(to phoneNumber: String, message: String) {
        let cleanNumber = phoneNumber.replacingOccurrences(of: "[^0-9+]", with: "", options: .regularExpression)
        let encodedMessage = message.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        guard let url = URL(string: "sms:\(cleanNumber)&body=\(encodedMessage)") else { return }

        if UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url)
        }
    }

    private func triggerAlarm() {
        // Play loud alarm sound (requires audio file in project)
        // For now, trigger haptic and notification
        scheduleEmergencyNotification()
    }

    private func scheduleEmergencyNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Emergency Alert"
        content.body = "Emergency SOS activated. Emergency contacts have been notified."
        content.sound = .defaultCritical

        let request = UNNotificationRequest(identifier: "emergency", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }

    // MARK: - Persistence

    private func saveContacts() {
        if let encoded = try? JSONEncoder().encode(emergencyContacts) {
            userDefaults.set(encoded, forKey: contactsKey)
        }
    }

    private func loadContacts() {
        guard let data = userDefaults.data(forKey: contactsKey),
              let contacts = try? JSONDecoder().decode([EmergencyContact].self, from: data) else {
            return
        }
        emergencyContacts = contacts
    }
}

// MARK: - CLLocationManagerDelegate
extension EmergencyService: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        currentLocation = locations.last
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("Location error: \(error.localizedDescription)")
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        if manager.authorizationStatus == .authorizedWhenInUse || manager.authorizationStatus == .authorizedAlways {
            requestLocation()
        }
    }
}
