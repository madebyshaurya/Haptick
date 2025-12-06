#!/usr/bin/env python3
"""
Haptick WiFi Bridge
Bridges iPhone app to Arduino via WiFi

Your Mac acts as a bridge:
iPhone (WiFi) <-> Mac (this script) <-> Arduino (USB)

Usage:
    python3 arduino_bridge.py

Then connect your iPhone app to your Mac's IP address.
"""

import socket
import serial
import serial.tools.list_ports
import threading
import time
import sys

# Configuration
WIFI_PORT = 8888
BAUD_RATE = 9600
BUFFER_SIZE = 1024

class ArduinoBridge:
    def __init__(self):
        self.arduino = None
        self.server_socket = None
        self.client_socket = None
        self.running = False

    def find_arduino(self):
        """Auto-detect Arduino USB port"""
        print("🔍 Searching for Arduino...")
        ports = serial.tools.list_ports.comports()

        for port in ports:
            # Arduino Uno typically shows up with these identifiers
            if 'usbmodem' in port.device.lower() or 'usbserial' in port.device.lower() or 'arduino' in port.description.lower():
                print(f"✅ Found Arduino on {port.device}")
                print(f"   Description: {port.description}")
                return port.device

        # If not found, show all available ports
        print("\n⚠️  Arduino not found automatically. Available ports:")
        for port in ports:
            print(f"   - {port.device}: {port.description}")

        return None

    def connect_arduino(self, port=None):
        """Connect to Arduino via USB serial"""
        if port is None:
            port = self.find_arduino()

        if port is None:
            print("\n❌ No Arduino detected.")
            print("Please check:")
            print("  1. Arduino is plugged into USB")
            print("  2. Arduino drivers are installed")
            print("  3. Arduino IDE can see the port")
            sys.exit(1)

        try:
            self.arduino = serial.Serial(port, BAUD_RATE, timeout=1)
            time.sleep(2)  # Wait for Arduino to reset

            # Clear any startup messages
            self.arduino.reset_input_buffer()

            print(f"✅ Connected to Arduino on {port} at {BAUD_RATE} baud")

            # Test connection
            self.arduino.write(b"PING\n")
            time.sleep(0.1)
            response = self.arduino.readline().decode('utf-8').strip()
            if response == "PONG":
                print("✅ Arduino responding correctly!")
            else:
                print(f"⚠️  Arduino response: {response}")

            return True

        except serial.SerialException as e:
            print(f"❌ Failed to connect to Arduino: {e}")
            sys.exit(1)

    def get_local_ip(self):
        """Get Mac's local IP address"""
        try:
            # Create a socket to find local IP
            s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            s.connect(("8.8.8.8", 80))
            local_ip = s.getsockname()[0]
            s.close()
            return local_ip
        except:
            return "Unable to detect"

    def start_server(self):
        """Start WiFi server for iPhone connection"""
        self.server_socket = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        self.server_socket.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)

        try:
            self.server_socket.bind(('0.0.0.0', WIFI_PORT))
            self.server_socket.listen(1)

            local_ip = self.get_local_ip()
            print(f"\n📡 WiFi Server started!")
            print(f"   IP Address: {local_ip}")
            print(f"   Port: {WIFI_PORT}")
            print(f"\n📱 In your iPhone app, connect to: {local_ip}:{WIFI_PORT}")
            print("\n⏳ Waiting for iPhone connection...\n")

            self.running = True

            while self.running:
                try:
                    self.server_socket.settimeout(1.0)
                    self.client_socket, addr = self.server_socket.accept()
                    print(f"✅ iPhone connected from {addr[0]}:{addr[1]}")

                    # Start bidirectional communication
                    self.handle_client()

                except socket.timeout:
                    continue
                except Exception as e:
                    if self.running:
                        print(f"⚠️  Connection error: {e}")

        except Exception as e:
            print(f"❌ Server error: {e}")
        finally:
            if self.server_socket:
                self.server_socket.close()

    def handle_client(self):
        """Handle iPhone <-> Arduino communication"""
        print("🔄 Bridge active: iPhone ↔ Mac ↔ Arduino\n")

        # Start thread to read from Arduino and send to iPhone
        arduino_thread = threading.Thread(target=self.arduino_to_iphone, daemon=True)
        arduino_thread.start()

        # Main thread reads from iPhone and sends to Arduino
        try:
            while self.running:
                data = self.client_socket.recv(BUFFER_SIZE)

                if not data:
                    print("📱 iPhone disconnected")
                    break

                # Decode and send to Arduino
                command = data.decode('utf-8').strip()
                print(f"📱→🤖 iPhone sent: {command}")

                self.arduino.write((command + '\n').encode('utf-8'))

        except Exception as e:
            print(f"⚠️  Client error: {e}")
        finally:
            if self.client_socket:
                self.client_socket.close()
                self.client_socket = None
            print("⏳ Waiting for new connection...\n")

    def arduino_to_iphone(self):
        """Read from Arduino and forward to iPhone"""
        while self.running and self.client_socket:
            try:
                if self.arduino.in_waiting > 0:
                    response = self.arduino.readline().decode('utf-8').strip()
                    if response:
                        print(f"🤖→📱 Arduino sent: {response}")
                        self.client_socket.send((response + '\n').encode('utf-8'))
                else:
                    time.sleep(0.01)
            except Exception as e:
                if self.running:
                    print(f"⚠️  Arduino read error: {e}")
                break

    def stop(self):
        """Clean shutdown"""
        print("\n🛑 Shutting down bridge...")
        self.running = False

        if self.client_socket:
            self.client_socket.close()
        if self.server_socket:
            self.server_socket.close()
        if self.arduino:
            self.arduino.close()

        print("✅ Bridge stopped")

def main():
    print("=" * 60)
    print("🌉 Haptick WiFi Bridge")
    print("=" * 60)

    bridge = ArduinoBridge()

    try:
        # Connect to Arduino
        bridge.connect_arduino()

        # Start WiFi server
        bridge.start_server()

    except KeyboardInterrupt:
        print("\n\n⚠️  Interrupted by user")
    finally:
        bridge.stop()

if __name__ == "__main__":
    # Check for pyserial
    try:
        import serial
    except ImportError:
        print("❌ Missing required package: pyserial")
        print("\nInstall it with:")
        print("  pip3 install pyserial")
        sys.exit(1)

    main()
