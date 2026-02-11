import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(filter: #Predicate<ServerConfig> { $0.isActive }) private var activeServers: [ServerConfig]
    @State private var vpnManager = VPNManager.shared
    @State private var trafficMonitor = TrafficMonitor()
    @State private var routingMode: AppConstants.RoutingMode = .rule
    @State private var timer: Timer?

    private var activeServer: ServerConfig? {
        activeServers.first
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Connection button
                    connectionButton

                    // Status card
                    statusCard

                    // Traffic card
                    trafficCard

                    // Quick info
                    quickInfoCard
                }
                .padding()
            }
            .navigationTitle("ShadowClient")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    routingModePicker
                }
            }
            .background(Color(.systemGroupedBackground))
            .onChange(of: vpnManager.status) { _, newStatus in
                if newStatus == .connected {
                    trafficMonitor.startMonitoring()
                } else if newStatus == .disconnected || newStatus == .invalid {
                    trafficMonitor.stopMonitoring()
                }
            }
        }
    }

    private var traffic: RealtimeTraffic {
        trafficMonitor.currentTraffic
    }

    // MARK: - Connection Button

    private var connectionButton: some View {
        Button {
            toggleConnection()
        } label: {
            ZStack {
                Circle()
                    .fill(connectionGradient)
                    .frame(width: 160, height: 160)
                    .shadow(color: connectionColor.opacity(0.4), radius: 20, x: 0, y: 10)

                Circle()
                    .fill(.ultraThinMaterial)
                    .frame(width: 140, height: 140)

                VStack(spacing: 8) {
                    Image(systemName: connectionIcon)
                        .font(.system(size: 40, weight: .medium))
                        .foregroundStyle(connectionColor)

                    Text(connectionStatusText)
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .buttonStyle(.plain)
        .padding(.top, 20)
    }

    // MARK: - Status Card

    private var statusCard: some View {
        VStack(spacing: 12) {
            HStack {
                Label("Status", systemImage: "info.circle")
                    .font(.headline)
                Spacer()
            }

            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Current Server")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(activeServer?.name ?? "Not Selected")
                        .font(.subheadline)
                        .fontWeight(.medium)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text("Protocol")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(activeServer?.protocolType.rawValue ?? "--")
                        .font(.subheadline)
                        .fontWeight(.medium)
                }
            }

            Divider()

            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Duration")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(traffic.durationFormatted)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .monospacedDigit()
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text("Connections")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("\(traffic.connectionCount)")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .monospacedDigit()
                }
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Traffic Card

    private var trafficCard: some View {
        VStack(spacing: 12) {
            HStack {
                Label("Real-time Traffic", systemImage: "chart.line.uptrend.xyaxis")
                    .font(.headline)
                Spacer()
            }

            HStack(spacing: 16) {
                trafficItem(
                    title: "Upload",
                    speed: traffic.uploadSpeedFormatted,
                    total: traffic.totalUpload.formattedBytes,
                    icon: "arrow.up.circle.fill",
                    color: .green
                )

                Divider()
                    .frame(height: 50)

                trafficItem(
                    title: "Download",
                    speed: traffic.downloadSpeedFormatted,
                    total: traffic.totalDownload.formattedBytes,
                    icon: "arrow.down.circle.fill",
                    color: .blue
                )
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private func trafficItem(title: String, speed: String, total: String, icon: String, color: Color) -> some View {
        HStack {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(speed)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .monospacedDigit()
                Text(total)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            Spacer()
        }
    }

    // MARK: - Quick Info

    private var quickInfoCard: some View {
        VStack(spacing: 12) {
            HStack {
                Label("Quick Info", systemImage: "rectangle.grid.2x2")
                    .font(.headline)
                Spacer()
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                quickInfoItem(title: "Mode", value: routingMode.rawValue, icon: "arrow.triangle.branch")
                quickInfoItem(title: "Latency", value: latencyText, icon: "wifi")
                quickInfoItem(title: "Address", value: activeServer?.address ?? "--", icon: "globe")
                quickInfoItem(title: "Port", value: activeServer.map { "\($0.port)" } ?? "--", icon: "number")
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private func quickInfoItem(title: String, value: String, icon: String) -> some View {
        HStack {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                Text(value)
                    .font(.caption)
                    .fontWeight(.medium)
                    .lineLimit(1)
            }
            Spacer()
        }
        .padding(10)
        .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10))
    }

    // MARK: - Routing Mode Picker

    private var routingModePicker: some View {
        Menu {
            ForEach(AppConstants.RoutingMode.allCases, id: \.self) { mode in
                Button {
                    routingMode = mode
                } label: {
                    if mode == routingMode {
                        Label(mode.rawValue, systemImage: "checkmark")
                    } else {
                        Text(mode.rawValue)
                    }
                }
            }
        } label: {
            Image(systemName: "slider.horizontal.3")
        }
    }

    // MARK: - Computed Properties

    private var connectionColor: Color {
        switch vpnManager.status {
        case .connected: return .green
        case .connecting, .reasserting: return .orange
        case .disconnecting: return .yellow
        default: return .gray
        }
    }

    private var connectionGradient: LinearGradient {
        LinearGradient(
            colors: [connectionColor.opacity(0.3), connectionColor.opacity(0.1)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var connectionIcon: String {
        switch vpnManager.status {
        case .connected: return "power"
        case .connecting, .reasserting: return "ellipsis"
        case .disconnecting: return "ellipsis"
        default: return "power"
        }
    }

    private var connectionStatusText: String {
        switch vpnManager.status {
        case .connected: return "Connected"
        case .connecting: return "Connecting..."
        case .disconnecting: return "Disconnecting..."
        case .reasserting: return "Reconnecting..."
        case .invalid: return "Not Configured"
        default: return "Disconnected"
        }
    }

    private var latencyText: String {
        guard let server = activeServer, server.latency > 0 else { return "--" }
        return "\(server.latency) ms"
    }

    // MARK: - Actions

    private func toggleConnection() {
        Task {
            if vpnManager.isConnected {
                vpnManager.disconnect()
            } else {
                guard let server = activeServer else { return }
                await vpnManager.connect(server: server)
            }
        }
    }
}

#Preview {
    HomeView()
        .modelContainer(for: [ServerConfig.self], inMemory: true)
}
