//
//  LogsView.swift
//  Haptick
//
//  Raw communication logs between iPhone and Arduino
//

import SwiftUI

struct LogsView: View {
    @ObservedObject var arduinoManager: ArduinoSerialManager
    @State private var autoScroll = true

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Controls bar
                HStack {
                    Toggle("Auto-scroll", isOn: $autoScroll)
                        .toggleStyle(SwitchToggleStyle(tint: .black))

                    Spacer()

                    Button(action: {
                        arduinoManager.clearLogs()
                    }) {
                        HStack {
                            Image(systemName: "trash")
                            Text("Clear")
                        }
                        .foregroundColor(.red)
                    }
                }
                .padding()
                .background(Color.black.opacity(0.05))

                // Logs list
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 4) {
                            ForEach(arduinoManager.logs) { log in
                                LogRow(log: log)
                                    .id(log.id)
                            }
                        }
                        .padding()
                    }
                    .onChange(of: arduinoManager.logs.count) { _, _ in
                        if autoScroll, let lastLog = arduinoManager.logs.last {
                            withAnimation {
                                proxy.scrollTo(lastLog.id, anchor: .bottom)
                            }
                        }
                    }
                }

                // Stats bar
                HStack {
                    StatBadge(
                        icon: "arrow.down.circle.fill",
                        label: "Received",
                        value: "\(arduinoManager.logs.filter { $0.direction == .received }.count)",
                        color: .green
                    )

                    StatBadge(
                        icon: "arrow.up.circle.fill",
                        label: "Sent",
                        value: "\(arduinoManager.logs.filter { $0.direction == .sent }.count)",
                        color: .blue
                    )

                    StatBadge(
                        icon: "exclamationmark.triangle.fill",
                        label: "Errors",
                        value: "\(arduinoManager.logs.filter { $0.isError }.count)",
                        color: .red
                    )
                }
                .padding()
                .background(Color.black.opacity(0.05))
            }
            .background(Color.white)
            .navigationTitle("Communication Logs")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

struct LogRow: View {
    let log: CommLog

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Direction icon
            Image(systemName: log.direction == .sent ? "arrow.up.circle.fill" : "arrow.down.circle.fill")
                .foregroundColor(log.direction == .sent ? .blue : .green)
                .font(.title3)

            VStack(alignment: .leading, spacing: 4) {
                // Message
                Text(log.message)
                    .font(.system(.body, design: .monospaced))
                    .foregroundColor(log.isError ? .red : .black)
                    .textSelection(.enabled)

                // Timestamp
                Text(log.timestamp, style: .time)
                    .font(.caption)
                    .foregroundColor(.black.opacity(0.5))
            }

            Spacer()
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(
            log.isError
                ? Color.red.opacity(0.1)
                : (log.direction == .sent ? Color.blue.opacity(0.05) : Color.green.opacity(0.05))
        )
        .cornerRadius(8)
    }
}

struct StatBadge: View {
    let icon: String
    let label: String
    let value: String
    let color: Color

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundColor(color)

            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.headline)
                    .foregroundColor(.black)

                Text(label)
                    .font(.caption)
                    .foregroundColor(.black.opacity(0.6))
            }
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Communication Log Model
struct CommLog: Identifiable {
    let id = UUID()
    let timestamp: Date
    let direction: LogDirection
    let message: String
    let isError: Bool

    enum LogDirection {
        case sent, received
    }
}

#Preview {
    LogsView(arduinoManager: ArduinoSerialManager())
}
