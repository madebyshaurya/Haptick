//
//  EnhancedSensorsView.swift
//  Haptick
//
//  Enhanced sensor visualizations with gauges and animations
//

import SwiftUI
import CoreMotion

struct EnhancedSensorsView: View {
    @ObservedObject var arduinoManager: ArduinoSerialManager
    @ObservedObject var motionManager: MotionManager
    @ObservedObject var hapticEngine: HapticEngine

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Gyroscope Section
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Image(systemName: "gyroscope")
                                .font(.title2)
                            Text("Gyroscope")
                                .font(.title2.bold())
                        }
                        .foregroundColor(.black)

                        // 3D rotation visual
                        RotationVisualizer(
                            roll: motionManager.attitude.roll,
                            pitch: motionManager.attitude.pitch,
                            yaw: motionManager.attitude.yaw
                        )
                        .frame(height: 200)

                        // Individual gauges
                        VStack(spacing: 12) {
                            GyroGauge(
                                label: "Roll",
                                value: motionManager.attitude.roll * 180 / .pi,
                                color: .blue
                            )
                            GyroGauge(
                                label: "Pitch",
                                value: motionManager.attitude.pitch * 180 / .pi,
                                color: .green
                            )
                            GyroGauge(
                                label: "Yaw",
                                value: motionManager.attitude.yaw * 180 / .pi,
                                color: .orange
                            )
                        }
                    }
                    .padding()
                    .background(Color.black.opacity(0.03))
                    .cornerRadius(16)

                    // Accelerometer Section
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Image(systemName: "speedometer")
                                .font(.title2)
                            Text("Accelerometer")
                                .font(.title2.bold())
                        }
                        .foregroundColor(.black)

                        // 3D acceleration arrows
                        AccelerationVisualizer(
                            x: motionManager.accel.x,
                            y: motionManager.accel.y,
                            z: motionManager.accel.z
                        )
                        .frame(height: 200)

                        // Magnitude gauge
                        let magnitude = sqrt(
                            pow(motionManager.accel.x, 2) +
                            pow(motionManager.accel.y, 2) +
                            pow(motionManager.accel.z, 2)
                        )

                        CircularGauge(
                            value: magnitude,
                            maxValue: 3.0,
                            label: "Total Acceleration",
                            unit: "g",
                            color: .red
                        )
                        .frame(height: 150)

                        // Individual axes
                        VStack(spacing: 12) {
                            AccelBar(label: "X", value: motionManager.accel.x, color: .red)
                            AccelBar(label: "Y", value: motionManager.accel.y, color: .green)
                            AccelBar(label: "Z", value: motionManager.accel.z, color: .blue)
                        }
                    }
                    .padding()
                    .background(Color.black.opacity(0.03))
                    .cornerRadius(16)

                    // Rotation Rate Section
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Image(systemName: "arrow.clockwise.circle")
                                .font(.title2)
                            Text("Rotation Rate")
                                .font(.title2.bold())
                        }
                        .foregroundColor(.black)

                        VStack(spacing: 12) {
                            RotationBar(label: "X", value: motionManager.gyro.x, color: .purple)
                            RotationBar(label: "Y", value: motionManager.gyro.y, color: .pink)
                            RotationBar(label: "Z", value: motionManager.gyro.z, color: .indigo)
                        }
                    }
                    .padding()
                    .background(Color.black.opacity(0.03))
                    .cornerRadius(16)

                    // Arduino Status
                    if let status = arduinoManager.arduinoStatus {
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                Image(systemName: "cpu")
                                    .font(.title2)
                                Text("Arduino Status")
                                    .font(.title2.bold())
                            }
                            .foregroundColor(.black)

                            HStack(spacing: 20) {
                                StatusBadge(
                                    icon: "power",
                                    label: "Mode",
                                    value: status.mode.rawValue,
                                    color: .green
                                )

                                StatusBadge(
                                    icon: "angle",
                                    label: "Servo",
                                    value: "\(status.currentAngle)°",
                                    color: .blue
                                )

                                StatusBadge(
                                    icon: status.hasObstacle ? "exclamationmark.triangle.fill" : "checkmark.circle.fill",
                                    label: "Status",
                                    value: status.hasObstacle ? "Alert" : "Clear",
                                    color: status.hasObstacle ? .red : .green
                                )
                            }
                        }
                        .padding()
                        .background(Color.black.opacity(0.03))
                        .cornerRadius(16)
                    }
                }
                .padding()
            }
            .background(Color.white)
            .navigationTitle("Sensors")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// MARK: - Rotation Visualizer (3D Phone)
struct RotationVisualizer: View {
    let roll: Double
    let pitch: Double
    let yaw: Double

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Phone outline
                RoundedRectangle(cornerRadius: 30)
                    .stroke(Color.black, lineWidth: 3)
                    .frame(width: 100, height: 180)
                    .rotation3DEffect(
                        .degrees(pitch * 180 / .pi),
                        axis: (x: 1, y: 0, z: 0)
                    )
                    .rotation3DEffect(
                        .degrees(roll * 180 / .pi),
                        axis: (x: 0, y: 0, z: 1)
                    )
                    .rotation3DEffect(
                        .degrees(yaw * 180 / .pi),
                        axis: (x: 0, y: 1, z: 0)
                    )

                // Camera notch
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.black)
                    .frame(width: 50, height: 20)
                    .offset(y: -80)
                    .rotation3DEffect(
                        .degrees(pitch * 180 / .pi),
                        axis: (x: 1, y: 0, z: 0)
                    )
                    .rotation3DEffect(
                        .degrees(roll * 180 / .pi),
                        axis: (x: 0, y: 0, z: 1)
                    )
                    .rotation3DEffect(
                        .degrees(yaw * 180 / .pi),
                        axis: (x: 0, y: 1, z: 0)
                    )
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
    }
}

// MARK: - Acceleration Visualizer (3D Arrows)
struct AccelerationVisualizer: View {
    let x: Double
    let y: Double
    let z: Double

    var body: some View {
        ZStack {
            // X axis (red)
            Arrow(direction: .horizontal, magnitude: x, color: .red)

            // Y axis (green)
            Arrow(direction: .vertical, magnitude: y, color: .green)

            // Z axis indicator (blue circle)
            Circle()
                .fill(Color.blue.opacity(abs(z) * 0.5))
                .frame(width: abs(z) * 100, height: abs(z) * 100)

            Text("Z")
                .font(.caption)
                .foregroundColor(.blue)
        }
    }
}

struct Arrow: View {
    enum Direction {
        case horizontal, vertical
    }

    let direction: Direction
    let magnitude: Double
    let color: Color

    var body: some View {
        GeometryReader { geometry in
            let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
            let length = min(abs(magnitude) * 80, 100)

            Path { path in
                switch direction {
                case .horizontal:
                    let startX = magnitude > 0 ? center.x : center.x + CGFloat(length)
                    let endX = magnitude > 0 ? center.x + CGFloat(length) : center.x
                    path.move(to: CGPoint(x: startX, y: center.y))
                    path.addLine(to: CGPoint(x: endX, y: center.y))

                    // Arrowhead
                    let tipX = endX
                    path.addLine(to: CGPoint(x: tipX - 10, y: center.y - 10))
                    path.move(to: CGPoint(x: tipX, y: center.y))
                    path.addLine(to: CGPoint(x: tipX - 10, y: center.y + 10))

                case .vertical:
                    let startY = magnitude > 0 ? center.y : center.y + CGFloat(length)
                    let endY = magnitude > 0 ? center.y + CGFloat(length) : center.y
                    path.move(to: CGPoint(x: center.x, y: startY))
                    path.addLine(to: CGPoint(x: center.x, y: endY))

                    // Arrowhead
                    let tipY = endY
                    path.addLine(to: CGPoint(x: center.x - 10, y: tipY - 10))
                    path.move(to: CGPoint(x: center.x, y: tipY))
                    path.addLine(to: CGPoint(x: center.x + 10, y: tipY - 10))
                }
            }
            .stroke(color, lineWidth: 4)
        }
    }
}

// MARK: - Gauges
struct GyroGauge: View {
    let label: String
    let value: Double
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(label)
                    .font(.subheadline.bold())
                Spacer()
                Text(String(format: "%.1f°", value))
                    .font(.system(.body, design: .monospaced))
            }
            .foregroundColor(.black)

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Background
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.black.opacity(0.1))

                    // Fill based on value (-180 to 180)
                    let normalized = (value + 180) / 360
                    RoundedRectangle(cornerRadius: 4)
                        .fill(color)
                        .frame(width: geometry.size.width * CGFloat(normalized))
                }
            }
            .frame(height: 8)
        }
    }
}

struct AccelBar: View {
    let label: String
    let value: Double
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(label)
                    .font(.subheadline.bold())
                Spacer()
                Text(String(format: "%.2f g", value))
                    .font(.system(.body, design: .monospaced))
            }
            .foregroundColor(.black)

            GeometryReader { geometry in
                ZStack {
                    // Background
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.black.opacity(0.1))

                    // Center line
                    Rectangle()
                        .fill(Color.black.opacity(0.3))
                        .frame(width: 2)
                        .position(x: geometry.size.width / 2, y: geometry.size.height / 2)

                    // Value bar
                    let offset = geometry.size.width / 2
                    let barWidth = abs(value) * (geometry.size.width / 6) // ±3g range

                    if value >= 0 {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(color)
                            .frame(width: barWidth)
                            .position(x: offset + barWidth / 2, y: geometry.size.height / 2)
                    } else {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(color)
                            .frame(width: barWidth)
                            .position(x: offset - barWidth / 2, y: geometry.size.height / 2)
                    }
                }
            }
            .frame(height: 8)
        }
    }
}

struct RotationBar: View {
    let label: String
    let value: Double
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(label)
                    .font(.subheadline.bold())
                Spacer()
                Text(String(format: "%.2f rad/s", value))
                    .font(.system(.body, design: .monospaced))
            }
            .foregroundColor(.black)

            GeometryReader { geometry in
                ZStack {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.black.opacity(0.1))

                    Rectangle()
                        .fill(Color.black.opacity(0.3))
                        .frame(width: 2)
                        .position(x: geometry.size.width / 2, y: geometry.size.height / 2)

                    let offset = geometry.size.width / 2
                    let barWidth = min(abs(value) * 50, geometry.size.width / 2)

                    if value >= 0 {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(color)
                            .frame(width: barWidth)
                            .position(x: offset + barWidth / 2, y: geometry.size.height / 2)
                    } else {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(color)
                            .frame(width: barWidth)
                            .position(x: offset - barWidth / 2, y: geometry.size.height / 2)
                    }
                }
            }
            .frame(height: 8)
        }
    }
}

struct CircularGauge: View {
    let value: Double
    let maxValue: Double
    let label: String
    let unit: String
    let color: Color

    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .stroke(Color.black.opacity(0.1), lineWidth: 20)

                Circle()
                    .trim(from: 0, to: min(value / maxValue, 1.0))
                    .stroke(color, style: StrokeStyle(lineWidth: 20, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut(duration: 0.3), value: value)

                VStack(spacing: 4) {
                    Text(String(format: "%.2f", value))
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                    Text(unit)
                        .font(.caption)
                        .foregroundColor(.black.opacity(0.6))
                }
            }
            .frame(width: 120, height: 120)

            Text(label)
                .font(.caption)
                .foregroundColor(.black.opacity(0.6))
        }
    }
}

struct StatusBadge: View {
    let icon: String
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)

            Text(value)
                .font(.headline)
                .foregroundColor(.black)

            Text(label)
                .font(.caption)
                .foregroundColor(.black.opacity(0.6))
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(color.opacity(0.1))
        .cornerRadius(12)
    }
}

#Preview {
    EnhancedSensorsView(
        arduinoManager: ArduinoSerialManager(),
        motionManager: MotionManager(),
        hapticEngine: HapticEngine()
    )
}
