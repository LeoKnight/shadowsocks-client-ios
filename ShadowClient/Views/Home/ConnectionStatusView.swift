import SwiftUI
import NetworkExtension

struct ConnectionStatusView: View {
    let status: NEVPNStatus
    let serverName: String
    let protocolName: String

    var body: some View {
        HStack(spacing: 16) {
            // Status indicator
            ZStack {
                Circle()
                    .fill(statusColor.opacity(0.2))
                    .frame(width: 44, height: 44)

                Circle()
                    .fill(statusColor)
                    .frame(width: 12, height: 12)

                if isAnimating {
                    Circle()
                        .stroke(statusColor, lineWidth: 2)
                        .frame(width: 30, height: 30)
                        .opacity(0.5)
                        .scaleEffect(isAnimating ? 1.5 : 1.0)
                        .animation(
                            .easeInOut(duration: 1.0).repeatForever(autoreverses: true),
                            value: isAnimating
                        )
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(statusText)
                    .font(.headline)
                    .foregroundStyle(statusColor)

                if !serverName.isEmpty {
                    HStack(spacing: 4) {
                        Text(serverName)
                            .font(.caption)
                        if !protocolName.isEmpty {
                            Text("·")
                                .font(.caption)
                            Text(protocolName)
                                .font(.caption)
                        }
                    }
                    .foregroundStyle(.secondary)
                }
            }

            Spacer()
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private var statusText: String {
        switch status {
        case .connected: return "Connected"
        case .connecting: return "Connecting..."
        case .disconnecting: return "Disconnecting..."
        case .disconnected: return "Disconnected"
        case .reasserting: return "Reconnecting..."
        case .invalid: return "Not Configured"
        @unknown default: return "Unknown"
        }
    }

    private var statusColor: Color {
        switch status {
        case .connected: return .green
        case .connecting, .reasserting: return .orange
        case .disconnecting: return .yellow
        default: return .gray
        }
    }

    private var isAnimating: Bool {
        status == .connecting || status == .reasserting || status == .disconnecting
    }
}

#Preview {
    VStack(spacing: 12) {
        ConnectionStatusView(status: .connected, serverName: "Tokyo #1", protocolName: "VMess")
        ConnectionStatusView(status: .connecting, serverName: "Singapore", protocolName: "Trojan")
        ConnectionStatusView(status: .disconnected, serverName: "", protocolName: "")
    }
    .padding()
}
