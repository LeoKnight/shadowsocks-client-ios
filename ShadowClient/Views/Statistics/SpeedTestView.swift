import SwiftUI
import SwiftData

struct SpeedTestView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ServerConfig.sortOrder) private var servers: [ServerConfig]
    @State private var isTesting = false
    @State private var testProgress: Double = 0
    @State private var currentTestServer: String?

    var body: some View {
        List {
            Section {
                Button {
                    Task { await testAll() }
                } label: {
                    HStack {
                        Label("Test All", systemImage: "speedometer")
                        Spacer()
                        if isTesting {
                            ProgressView()
                        }
                    }
                }
                .disabled(isTesting || servers.isEmpty)

                if isTesting {
                    VStack(spacing: 8) {
                        ProgressView(value: testProgress)
                        if let name = currentTestServer {
                            Text("Testing: \(name)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }

            Section("Results") {
                if servers.isEmpty {
                    Text("No servers")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(sortedServers) { server in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(server.name)
                                    .font(.subheadline)
                                Text("\(server.address):\(server.port)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            latencyBadge(server.latency)
                        }
                    }
                }
            }
        }
        .navigationTitle("Latency Test")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var sortedServers: [ServerConfig] {
        servers.sorted { s1, s2 in
            if s1.latency < 0 && s2.latency < 0 { return false }
            if s1.latency < 0 { return false }
            if s2.latency < 0 { return true }
            if s1.latency == 0 { return false }
            if s2.latency == 0 { return true }
            return s1.latency < s2.latency
        }
    }

    private func latencyBadge(_ ms: Int) -> some View {
        Group {
            if ms > 0 {
                Text("\(ms) ms")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .monospacedDigit()
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(latencyColor(ms).opacity(0.15), in: Capsule())
                    .foregroundStyle(latencyColor(ms))
            } else if ms == 0 {
                Text("Timeout")
                    .font(.caption)
                    .fontWeight(.medium)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.red.opacity(0.15), in: Capsule())
                    .foregroundStyle(.red)
            } else {
                Text("Untested")
                    .font(.caption)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.gray.opacity(0.15), in: Capsule())
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func latencyColor(_ ms: Int) -> Color {
        if ms < 100 { return .green }
        if ms < 300 { return .orange }
        return .red
    }

    private func testAll() async {
        isTesting = true
        testProgress = 0

        let total = Double(servers.count)
        for (index, server) in servers.enumerated() {
            currentTestServer = server.name
            let latency = await SpeedTestService.testLatency(
                host: server.address,
                port: server.port
            )
            server.latency = latency
            testProgress = Double(index + 1) / total
        }

        try? modelContext.save()
        currentTestServer = nil
        isTesting = false
    }
}

#Preview {
    NavigationStack {
        SpeedTestView()
    }
    .modelContainer(for: ServerConfig.self, inMemory: true)
}
