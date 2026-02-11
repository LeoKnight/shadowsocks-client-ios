import SwiftUI
import SwiftData

struct ServerListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ServerConfig.sortOrder) private var servers: [ServerConfig]
    @State private var showingAddServer = false
    @State private var showingAddOptions = false
    @State private var showingSubscriptions = false
    @State private var searchText = ""
    @State private var selectedServer: ServerConfig?
    @State private var showImportSheet = false
    @State private var importText = ""
    @State private var showQRScanner = false

    private var filteredServers: [ServerConfig] {
        if searchText.isEmpty { return servers }
        return servers.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.address.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if filteredServers.isEmpty {
                    ContentUnavailableView(
                        "No Servers",
                        systemImage: "server.rack",
                        description: Text("Tap + to add a server")
                    )
                } else {
                    ForEach(filteredServers) { server in
                        ServerRowView(server: server)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                selectServer(server)
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    deleteServer(server)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }

                                Button {
                                    selectedServer = server
                                } label: {
                                    Label("Edit", systemImage: "pencil")
                                }
                                .tint(.blue)
                            }
                            .swipeActions(edge: .leading) {
                                Button {
                                    testLatency(server)
                                } label: {
                                    Label("Test", systemImage: "wifi")
                                }
                                .tint(.orange)
                            }
                    }
                    .onMove(perform: moveServers)
                }
            }
            .searchable(text: $searchText, prompt: "Search servers")
            .navigationTitle("Servers")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showingSubscriptions = true
                    } label: {
                        Image(systemName: "link.badge.plus")
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            showingAddServer = true
                        } label: {
                            Label("Add Manually", systemImage: "plus")
                        }

                        Button {
                            showImportSheet = true
                        } label: {
                            Label("Import from Link", systemImage: "doc.on.clipboard")
                        }

                        Button {
                            showQRScanner = true
                        } label: {
                            Label("Scan QR Code", systemImage: "qrcode.viewfinder")
                        }

                        Divider()

                        Button {
                            testAllLatencies()
                        } label: {
                            Label("Test All", systemImage: "speedometer")
                        }
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddServer) {
                NavigationStack {
                    ServerDetailView(server: nil)
                }
            }
            .sheet(item: $selectedServer) { server in
                NavigationStack {
                    ServerDetailView(server: server)
                }
            }
            .sheet(isPresented: $showingSubscriptions) {
                NavigationStack {
                    SubscriptionListView()
                }
            }
            .sheet(isPresented: $showQRScanner) {
                NavigationStack {
                    QRCodeScannerView { scannedCode in
                        if let server = ShareLinkParser.parse(scannedCode) {
                            modelContext.insert(server)
                            try? modelContext.save()
                        }
                    }
                }
            }
            .alert("Import from Link", isPresented: $showImportSheet) {
                TextField("ss://... or vmess://...", text: $importText)
                Button("Import") {
                    importFromLink()
                }
                Button("Cancel", role: .cancel) {
                    importText = ""
                }
            } message: {
                Text("Paste a server share link")
            }
        }
    }

    // MARK: - Actions

    private func selectServer(_ server: ServerConfig) {
        // Deselect all servers
        for s in servers {
            s.isActive = false
        }
        server.isActive = true
        try? modelContext.save()
    }

    private func deleteServer(_ server: ServerConfig) {
        modelContext.delete(server)
        try? modelContext.save()
    }

    private func moveServers(from source: IndexSet, to destination: Int) {
        var mutableServers = filteredServers
        mutableServers.move(fromOffsets: source, toOffset: destination)
        for (index, server) in mutableServers.enumerated() {
            server.sortOrder = index
        }
        try? modelContext.save()
    }

    private func testLatency(_ server: ServerConfig) {
        Task {
            let latency = await SpeedTestService.testLatency(
                host: server.address,
                port: server.port
            )
            server.latency = latency
            try? modelContext.save()
        }
    }

    private func testAllLatencies() {
        Task {
            for server in servers {
                let latency = await SpeedTestService.testLatency(
                    host: server.address,
                    port: server.port
                )
                server.latency = latency
            }
            try? modelContext.save()
        }
    }

    private func importFromLink() {
        guard !importText.isEmpty else { return }
        if let server = ShareLinkParser.parse(importText) {
            modelContext.insert(server)
            try? modelContext.save()
        }
        importText = ""
    }
}

// MARK: - Server Row

struct ServerRowView: View {
    let server: ServerConfig

    var body: some View {
        HStack(spacing: 12) {
            // Protocol icon
            protocolIcon

            // Server info
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(server.name)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .lineLimit(1)

                    if server.isActive {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.green)
                    }
                }

                Text("\(server.address):\(server.port)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            // Latency
            VStack(alignment: .trailing, spacing: 2) {
                Text(server.protocolType.rawValue)
                    .font(.caption2)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(protocolColor.opacity(0.15), in: Capsule())
                    .foregroundStyle(protocolColor)

                if server.latency > 0 {
                    Text("\(server.latency) ms")
                        .font(.caption)
                        .fontWeight(.medium)
                        .monospacedDigit()
                        .foregroundStyle(latencyColor)
                } else if server.latency == 0 {
                    Text("Timeout")
                        .font(.caption)
                        .foregroundStyle(.red)
                } else {
                    Text("Untested")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private var protocolIcon: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(protocolColor.opacity(0.15))
                .frame(width: 36, height: 36)

            Text(protocolAbbrev)
                .font(.caption2)
                .fontWeight(.bold)
                .foregroundStyle(protocolColor)
        }
    }

    private var protocolColor: Color {
        switch server.protocolType {
        case .shadowsocks: return .blue
        case .vmess: return .purple
        case .vless: return .indigo
        case .trojan: return .red
        case .hysteria2: return .orange
        }
    }

    private var protocolAbbrev: String {
        switch server.protocolType {
        case .shadowsocks: return "SS"
        case .vmess: return "VM"
        case .vless: return "VL"
        case .trojan: return "TR"
        case .hysteria2: return "HY"
        }
    }

    private var latencyColor: Color {
        if server.latency < 100 { return .green }
        if server.latency < 300 { return .orange }
        return .red
    }
}

#Preview {
    ServerListView()
        .modelContainer(for: [ServerConfig.self, Subscription.self], inMemory: true)
}
