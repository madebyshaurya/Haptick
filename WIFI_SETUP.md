# WiFi Bridge Setup - Complete Guide

## Overview

Your Mac acts as a WiFi bridge between iPhone and Arduino:

```
📱 iPhone App → 📡 WiFi → 💻 Mac Bridge → 🔌 USB → 🤖 Arduino → ⚡ Servo
```

**Total setup time: ~10 minutes**

---

## Prerequisites

✅ Mac computer
✅ Arduino Uno with uploaded code
✅ iPhone with Haptick app
✅ All devices on same WiFi network
✅ Python 3 installed on Mac

---

## Step 1: Install Python Dependencies (2 minutes)

### Check if Python 3 is installed:
```bash
python3 --version
```

Should show: `Python 3.x.x`

### Install pyserial library:
```bash
pip3 install pyserial
```

If `pip3` not found, try:
```bash
python3 -m pip install pyserial
```

---

## Step 2: Connect Arduino to Mac (1 minute)

1. **Plug Arduino** into Mac via USB cable
2. **Upload the code** using Arduino IDE (if not done already)
3. **Verify it works**:
   - Open Arduino IDE → Tools → Serial Monitor
   - Set to 9600 baud
   - Type `PING` and press Enter
   - Should see `PONG` response
   - Close Serial Monitor before continuing!

---

## Step 3: Start the Bridge (2 minutes)

### Option A: Run from Haptick folder
```bash
cd /Users/shauryagupta/Downloads/Haptick
python3 arduino_bridge.py
```

### Option B: Run from anywhere
```bash
python3 /Users/shauryagupta/Downloads/Haptick/arduino_bridge.py
```

### What you'll see:
```
============================================================
🌉 Haptick WiFi Bridge
============================================================
🔍 Searching for Arduino...
✅ Found Arduino on /dev/cu.usbmodem14101
   Description: Arduino Uno
✅ Connected to Arduino on /dev/cu.usbmodem14101 at 9600 baud
✅ Arduino responding correctly!

📡 WiFi Server started!
   IP Address: 192.168.1.123
   Port: 8888

📱 In your iPhone app, connect to: 192.168.1.123:8888

⏳ Waiting for iPhone connection...
```

**IMPORTANT:** Note the IP address (e.g., `192.168.1.123`) - you'll need it!

---

## Step 4: Connect iPhone App (3 minutes)

1. **Open Haptick app** on iPhone
2. **Enter Mac's IP address** in the text field (e.g., `192.168.1.123`)
3. **Make sure "Demo Mode" toggle is OFF**
4. **Tap "Connect via WiFi"**

### What happens:
```
iPhone side:
  "Connecting to 192.168.1.123..."
  "Connected via WiFi" ✅

Mac bridge side:
  ✅ iPhone connected from 192.168.1.45:54321
  🔄 Bridge active: iPhone ↔ Mac ↔ Arduino
```

---

## Step 5: Test It! (2 minutes)

In the iPhone app:

1. **Tap "Light Vibration"**
   - Bridge shows: `📱→🤖 iPhone sent: V1`
   - Arduino vibrates!
   - Bridge shows: `🤖→📱 Arduino sent: OK:V1`
   - iPhone shows: `OK:V1`

2. **Tap "Medium Vibration"**
   - Should vibrate stronger

3. **Tap "Test Connection"**
   - Sends PING
   - Should receive PONG

**If all working: 🎉 You're done!**

---

## Troubleshooting

### Bridge can't find Arduino

**Symptom:**
```
⚠️  Arduino not found automatically. Available ports:
   - /dev/cu.Bluetooth-Incoming-Port: n/a
```

**Solutions:**
1. Check USB cable is connected
2. Make sure Arduino IDE isn't using the port (close Serial Monitor)
3. Try a different USB port
4. Manually specify port:
   ```python
   # Edit arduino_bridge.py line ~120
   bridge.connect_arduino('/dev/cu.usbmodem14101')
   ```

### iPhone can't connect

**Symptom:** iPhone shows "Connection error"

**Solutions:**

1. **Check WiFi network:**
   ```bash
   # On Mac, check IP:
   ifconfig | grep "inet "
   ```
   Make sure iPhone is on same network

2. **Check firewall:**
   - System Settings → Network → Firewall
   - Allow incoming connections for Python

3. **Try different port:**
   ```python
   # Edit arduino_bridge.py
   WIFI_PORT = 9999  # Change from 8888
   ```

4. **Restart bridge:**
   - Press Ctrl+C to stop
   - Run again: `python3 arduino_bridge.py`

### Bridge connects but no vibration

**Symptom:** Commands sent but servo doesn't move

**Solutions:**

1. **Check servo wiring:**
   - Orange → Pin 9
   - Red → 5V
   - Brown → GND

2. **Test Arduino directly:**
   ```bash
   # Stop bridge (Ctrl+C)
   # Open Arduino Serial Monitor
   # Type: V2
   # Servo should vibrate
   ```

3. **Check power:**
   - Use external 9V battery for more power
   - Or USB power bank

### Commands work but responses don't show

**Symptom:** Servo vibrates but iPhone doesn't get responses

**Check Arduino code:**
- Make sure `Serial.println()` statements are present
- Verify baud rate is 9600
- Look at bridge terminal for Arduino responses

---

## Advanced Tips

### Auto-start bridge on login

Create launch script:
```bash
#!/bin/bash
cd /Users/shauryagupta/Downloads/Haptick
python3 arduino_bridge.py
```

Save as `start_bridge.sh`, then:
```bash
chmod +x start_bridge.sh
./start_bridge.sh
```

### Run bridge in background

```bash
python3 arduino_bridge.py &
```

To stop:
```bash
# Find process
ps aux | grep arduino_bridge

# Kill it
kill <process_id>
```

### Monitor traffic

The bridge shows all communication:
```
📱→🤖 iPhone sent: V2
🤖→📱 Arduino sent: OK:V2
📱→🤖 iPhone sent: PING
🤖→📱 Arduino sent: PONG
```

Perfect for debugging!

### Use static IP for Mac

System Settings → Network → WiFi → Details → TCP/IP:
- Configure IPv4: Manually
- IP Address: 192.168.1.100 (or similar)
- Subnet Mask: 255.255.255.0
- Router: 192.168.1.1

Then you always know Mac's IP!

---

## Multiple Devices

### Connect multiple iPhones

The bridge currently supports one iPhone at a time. When one disconnects, another can connect.

For multiple simultaneous connections, modify `arduino_bridge.py`:
```python
# Change to threaded server (advanced)
```

### Use on different networks

**Home WiFi:**
- Note home IP: `192.168.1.123`

**School WiFi:**
- Note school IP: `10.0.1.45`

Update iPhone app each time, or:
- Use mDNS/Bonjour for auto-discovery (advanced)
- Create QR code with IP for quick entry

---

## Demo Day Tips

### Before Demo:
- [ ] Upload Arduino code
- [ ] Test Arduino with Serial Monitor
- [ ] Start bridge on Mac
- [ ] Note Mac's IP address
- [ ] Connect iPhone once to test
- [ ] Charge all devices fully

### During Demo:
1. Show bridge running on Mac (impressive!)
2. Show IP address on screen
3. Enter IP in iPhone app
4. Connect and demonstrate vibrations
5. Show real-time bridge logs

### If Something Breaks:
- **Fallback to demo mode** (toggle it on)
- Show recorded video of it working
- Explain the concept with slides

### Talking Points:
- "Your Mac bridges WiFi to USB serial"
- "This proves wireless control works"
- "Production version would use Bluetooth"
- "Easy to scale to multiple devices"

---

## Network Details

### Protocol
- **Transport**: TCP
- **Port**: 8888
- **Format**: Plain text, newline-terminated
- **Encoding**: UTF-8

### Commands (iPhone → Arduino)
```
PING\n
V1\n
V2\n
V3\n
STOP\n
STATUS\n
```

### Responses (Arduino → iPhone)
```
READY\n
PONG\n
OK:V1\n
OK:V2\n
OK:V3\n
OK:STOP\n
STATUS:IDLE\n
STATUS:VIBRATING\n
```

### Latency
- WiFi: ~5-20ms
- USB serial: ~10ms
- Total: ~15-30ms (excellent!)

---

## Security Notes

### Current Setup (Hackathon)
- ⚠️ No encryption
- ⚠️ No authentication
- ⚠️ Anyone on network can connect

**Fine for demo, don't use in production!**

### For Production:
- Add password authentication
- Use TLS/SSL encryption
- Whitelist iPhone MAC addresses
- Use VPN or local-only network

---

## Alternative: Bluetooth

Don't want to run the bridge? Get a **HC-05 Bluetooth module** ($5):

### Hardware:
```
HC-05 Module → Arduino
VCC  → 5V
GND  → GND
TXD  → Pin 0 (RX)
RXD  → Pin 1 (TX)
```

### Software:
Use existing `BluetoothManager.swift` in app:
```swift
// Already written, just switch managers!
@StateObject private var bluetoothManager = BluetoothManager()
```

### Pros:
- ✅ No Mac needed
- ✅ True wireless wearable
- ✅ No IP addresses to manage

### Cons:
- ⏱️ Need to buy/ship module
- 🔧 Extra wiring
- 📝 Different pairing process

---

## Files Reference

### Bridge Script
`arduino_bridge.py` - Python WiFi bridge

### iOS App
`ArduinoSerialManager.swift` - Network client
`ArduinoConnectionView.swift` - UI with IP input
`ArduinoDashboardView.swift` - Control panel

### Arduino
`ARDUINO_USB_SERVO.ino` - Servo control code

---

## FAQ

**Q: Why can't iPhone connect directly to Arduino USB?**
A: iOS restricts USB serial access. Requires MFi certification (~$99/year + approval).

**Q: Does this work with Android?**
A: Yes! Android has USB OTG support, can connect directly without bridge.

**Q: Can I use this over Internet?**
A: Yes with port forwarding, but not recommended (security). Use VPN.

**Q: What's the range?**
A: Same as your WiFi router. Typically 30-100ft indoors.

**Q: Can I control multiple Arduinos?**
A: Yes! Run multiple bridge scripts on different ports.

**Q: Does Mac need to stay on?**
A: Yes, while using. For standalone, use Bluetooth module.

---

## Success Checklist

- [ ] Python installed with pyserial
- [ ] Arduino connected to Mac via USB
- [ ] Arduino code uploaded and tested
- [ ] Bridge script running showing IP address
- [ ] iPhone on same WiFi network
- [ ] iPhone app connected via WiFi
- [ ] Vibration commands working
- [ ] Arduino responses showing in app

**All checked? You're ready to demo! 🚀**

---

## Next Steps

1. **Test everything thoroughly**
2. **Prepare demo script**
3. **Have backup plan (demo mode)**
4. **Consider Bluetooth for final version**
5. **Document your experience**

Good luck with your hackathon! 🎉
