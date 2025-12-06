//
//  BluetoothManager.swift
//  Haptick
//
//  Manages Bluetooth connection to Arduino walking stick
//

import Foundation
import CoreBluetooth
import Combine

class BluetoothManager: NSObject, ObservableObject {
    // MARK: - Published Properties
    @Published var isConnected = false
    @Published var isScanning = false
    @Published var discoveredDevices: [CBPeripheral] = []
    @Published var connectionStatus = "Disconnected"
    @Published var latestData: DeviceData?

    // MARK: - Private Properties
    private var centralManager: CBCentralManager?
    private var connectedPeripheral: CBPeripheral?
    private var dataCharacteristic: CBCharacteristic?

    // UUIDs - Update these based on your Arduino BLE configuration
    // These are generic UUIDs - replace with your specific service/characteristic UUIDs
    private let serviceUUID = CBUUID(string: "FFE0")
    private let characteristicUUID = CBUUID(string: "FFE1")

    // MARK: - Initialization
    override init() {
        super.init()
        centralManager = CBCentralManager(delegate: self, queue: nil)
    }

    // MARK: - Public Methods

    /// Start scanning for Haptick devices
    func startScanning() {
        guard centralManager?.state == .poweredOn else {
            connectionStatus = "Bluetooth not ready"
            return
        }

        discoveredDevices.removeAll()
        isScanning = true
        connectionStatus = "Scanning..."

        // Scan for devices with our service UUID, or all devices if testing
        centralManager?.scanForPeripherals(withServices: nil, options: nil)

        // Auto-stop scanning after 10 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 10) { [weak self] in
            self?.stopScanning()
        }
    }

    /// Stop scanning for devices
    func stopScanning() {
        centralManager?.stopScan()
        isScanning = false
        if !isConnected {
            connectionStatus = "Scan complete"
        }
    }

    /// Connect to a discovered peripheral
    func connect(to peripheral: CBPeripheral) {
        stopScanning()
        connectedPeripheral = peripheral
        connectedPeripheral?.delegate = self
        connectionStatus = "Connecting..."
        centralManager?.connect(peripheral, options: nil)
    }

    /// Disconnect from current device
    func disconnect() {
        guard let peripheral = connectedPeripheral else { return }
        centralManager?.cancelPeripheralConnection(peripheral)
        connectionStatus = "Disconnecting..."
    }

    // MARK: - Private Methods

    private func parseData(_ data: Data) {
        // Expected format from Arduino: "D:123,B:85" or similar
        // D = Distance in cm, B = Battery percentage
        guard let dataString = String(data: data, encoding: .utf8) else { return }

        let components = dataString.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: ",")
        var distance: Double = 0
        var battery: Int = 0

        for component in components {
            let parts = component.split(separator: ":")
            guard parts.count == 2 else { continue }

            let key = String(parts[0]).trimmingCharacters(in: .whitespaces)
            let valueStr = String(parts[1]).trimmingCharacters(in: .whitespaces)

            if key == "D", let value = Double(valueStr) {
                distance = value
            } else if key == "B", let value = Int(valueStr) {
                battery = value
            }
        }

        DispatchQueue.main.async {
            self.latestData = DeviceData(obstacleDistance: distance, batteryLevel: battery)
        }
    }
}

// MARK: - CBCentralManagerDelegate
extension BluetoothManager: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            connectionStatus = "Ready to scan"
        case .poweredOff:
            connectionStatus = "Bluetooth is off"
        case .unauthorized:
            connectionStatus = "Bluetooth not authorized"
        case .unsupported:
            connectionStatus = "Bluetooth not supported"
        default:
            connectionStatus = "Bluetooth unavailable"
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String : Any], rssi RSSI: NSNumber) {
        // Filter for Haptick devices or devices with recognizable names
        // For hackathon: accept all devices for easier testing
        if !discoveredDevices.contains(where: { $0.identifier == peripheral.identifier }) {
            discoveredDevices.append(peripheral)
        }
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        isConnected = true
        connectionStatus = "Connected"
        peripheral.discoverServices([serviceUUID])
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        isConnected = false
        connectionStatus = "Disconnected"
        connectedPeripheral = nil
        dataCharacteristic = nil
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        isConnected = false
        connectionStatus = "Connection failed"
        connectedPeripheral = nil
    }
}

// MARK: - CBPeripheralDelegate
extension BluetoothManager: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard let services = peripheral.services else { return }

        for service in services {
            peripheral.discoverCharacteristics([characteristicUUID], for: service)
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard let characteristics = service.characteristics else { return }

        for characteristic in characteristics {
            if characteristic.uuid == characteristicUUID {
                dataCharacteristic = characteristic
                peripheral.setNotifyValue(true, for: characteristic)
                DispatchQueue.main.async {
                    self.connectionStatus = "Receiving data"
                }
            }
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard let data = characteristic.value else { return }
        parseData(data)
    }
}
