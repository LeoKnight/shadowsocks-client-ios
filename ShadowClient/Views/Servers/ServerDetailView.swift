import SwiftUI
import SwiftData

struct ServerDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let server: ServerConfig?
    @State private var name: String = "New Server"
    @State private var address: String = ""
    @State private var port: String = "443"
    @State private var protocolType: ProxyProtocol = .shadowsocks
    @State private var password: String = ""
    @State private var method: String = "aes-256-gcm"
    @State private var uuid: String = ""
    @State private var alterId: String = "0"
    @State private var security: String = "auto"
    @State private var flow: String = ""

    // Transport
    @State private var transportType: TransportType = .tcp
    @State private var transportPath: String = ""
    @State private var transportHost: String = ""
    @State private var serviceName: String = ""

    // TLS
    @State private var tlsEnabled: Bool = false
    @State private var sni: String = ""
    @State private var allowInsecure: Bool = false
    @State private var alpn: String = ""
    @State private var fingerprint: String = ""

    // Reality
    @State private var realityEnabled: Bool = false
    @State private var realityPublicKey: String = ""
    @State private var realityShortId: String = ""

    // Hysteria2
    @State private var upMbps: String = "100"
    @State private var downMbps: String = "100"
    @State private var obfsType: String = ""
    @State private var obfsPassword: String = ""

    private var isEditing: Bool { server != nil }

    var body: some View {
        Form {
            // Basic info
            Section("Basic Info") {
                TextField("Name", text: $name)
                TextField("Address", text: $address)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                TextField("Port", text: $port)
                    .keyboardType(.numberPad)
                Picker("Protocol", selection: $protocolType) {
                    ForEach(ProxyProtocol.allCases) { proto in
                        Text(proto.rawValue).tag(proto)
                    }
                }
            }

            // Protocol-specific settings
            switch protocolType {
            case .shadowsocks:
                shadowsocksSection
            case .vmess:
                vmessSection
            case .vless:
                vlessSection
            case .trojan:
                trojanSection
            case .hysteria2:
                hysteria2Section
            }

            // Transport (for VMess/VLESS/Trojan)
            if [.vmess, .vless, .trojan].contains(protocolType) {
                transportSection
            }

            // TLS (for VMess/VLESS/Trojan)
            if [.vmess, .vless, .trojan].contains(protocolType) {
                tlsSection
            }

            // Reality (for VLESS)
            if protocolType == .vless {
                realitySection
            }
        }
        .navigationTitle(isEditing ? "Edit Server" : "Add Server")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
                    .disabled(address.isEmpty)
            }
        }
        .onAppear { loadServerData() }
        .onChange(of: protocolType) { _, newValue in
            port = String(newValue.defaultPort)
        }
    }

    // MARK: - Protocol Sections

    private var shadowsocksSection: some View {
        Section("Shadowsocks") {
            Picker("Encryption", selection: $method) {
                ForEach(ShadowsocksMethod.allCases, id: \.rawValue) { m in
                    Text(m.rawValue).tag(m.rawValue)
                }
            }
            SecureField("Password", text: $password)
                .textInputAutocapitalization(.never)
        }
    }

    private var vmessSection: some View {
        Section("VMess") {
            TextField("UUID", text: $uuid)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            TextField("Alter ID", text: $alterId)
                .keyboardType(.numberPad)
            Picker("Encryption", selection: $security) {
                ForEach(["auto", "aes-128-gcm", "chacha20-poly1305", "none", "zero"], id: \.self) { s in
                    Text(s).tag(s)
                }
            }
        }
    }

    private var vlessSection: some View {
        Section("VLESS") {
            TextField("UUID", text: $uuid)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            Picker("Flow", selection: $flow) {
                Text("None").tag("")
                Text("xtls-rprx-vision").tag("xtls-rprx-vision")
            }
        }
    }

    private var trojanSection: some View {
        Section("Trojan") {
            SecureField("Password", text: $password)
                .textInputAutocapitalization(.never)
        }
    }

    private var hysteria2Section: some View {
        Section("Hysteria2") {
            SecureField("Password", text: $password)
                .textInputAutocapitalization(.never)
            TextField("Upload Bandwidth (Mbps)", text: $upMbps)
                .keyboardType(.numberPad)
            TextField("Download Bandwidth (Mbps)", text: $downMbps)
                .keyboardType(.numberPad)

            Picker("Obfuscation Type", selection: $obfsType) {
                Text("None").tag("")
                Text("salamander").tag("salamander")
            }
            if !obfsType.isEmpty {
                SecureField("Obfuscation Password", text: $obfsPassword)
                    .textInputAutocapitalization(.never)
            }

            Toggle("TLS", isOn: $tlsEnabled)
            if tlsEnabled {
                TextField("SNI", text: $sni)
                    .textInputAutocapitalization(.never)
                Toggle("Allow Insecure", isOn: $allowInsecure)
            }
        }
    }

    // MARK: - Transport Section

    private var transportSection: some View {
        Section("Transport") {
            Picker("Transport Type", selection: $transportType) {
                ForEach(TransportType.allCases) { t in
                    Text(t.rawValue).tag(t)
                }
            }

            switch transportType {
            case .ws:
                TextField("Path", text: $transportPath)
                    .textInputAutocapitalization(.never)
                TextField("Host", text: $transportHost)
                    .textInputAutocapitalization(.never)
            case .grpc:
                TextField("Service Name", text: $serviceName)
                    .textInputAutocapitalization(.never)
            case .http:
                TextField("Path", text: $transportPath)
                    .textInputAutocapitalization(.never)
                TextField("Host", text: $transportHost)
                    .textInputAutocapitalization(.never)
            default:
                EmptyView()
            }
        }
    }

    // MARK: - TLS Section

    private var tlsSection: some View {
        Section("TLS") {
            Toggle("Enable TLS", isOn: $tlsEnabled)
            if tlsEnabled {
                TextField("SNI (Server Name)", text: $sni)
                    .textInputAutocapitalization(.never)
                TextField("ALPN (comma separated)", text: $alpn)
                    .textInputAutocapitalization(.never)
                TextField("Fingerprint", text: $fingerprint)
                    .textInputAutocapitalization(.never)
                Toggle("Allow Insecure Certificate", isOn: $allowInsecure)
            }
        }
    }

    // MARK: - Reality Section

    private var realitySection: some View {
        Section("Reality") {
            Toggle("Enable Reality", isOn: $realityEnabled)
            if realityEnabled {
                TextField("Public Key", text: $realityPublicKey)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                TextField("Short ID", text: $realityShortId)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
        }
    }

    // MARK: - Data Loading / Saving

    private func loadServerData() {
        guard let server else { return }
        name = server.name
        address = server.address
        port = String(server.port)
        protocolType = server.protocolType
        password = server.password
        method = server.method
        uuid = server.uuid
        alterId = String(server.alterId)
        security = server.security
        flow = server.flow
        transportType = server.transportType
        transportPath = server.transportPath
        transportHost = server.transportHost
        serviceName = server.serviceName
        tlsEnabled = server.tlsEnabled
        sni = server.sni
        allowInsecure = server.allowInsecure
        alpn = server.alpn
        fingerprint = server.fingerprint
        realityEnabled = server.realityEnabled
        realityPublicKey = server.realityPublicKey
        realityShortId = server.realityShortId
        upMbps = String(server.upMbps)
        downMbps = String(server.downMbps)
        obfsType = server.obfsType
        obfsPassword = server.obfsPassword
    }

    private func save() {
        let target = server ?? ServerConfig()

        target.name = name
        target.address = address
        target.port = Int(port) ?? 443
        target.protocolType = protocolType
        target.password = password
        target.method = method
        target.uuid = uuid
        target.alterId = Int(alterId) ?? 0
        target.security = security
        target.flow = flow
        target.transportType = transportType
        target.transportPath = transportPath
        target.transportHost = transportHost
        target.serviceName = serviceName
        target.tlsEnabled = tlsEnabled
        target.sni = sni
        target.allowInsecure = allowInsecure
        target.alpn = alpn
        target.fingerprint = fingerprint
        target.realityEnabled = realityEnabled
        target.realityPublicKey = realityPublicKey
        target.realityShortId = realityShortId
        target.upMbps = Int(upMbps) ?? 100
        target.downMbps = Int(downMbps) ?? 100
        target.obfsType = obfsType
        target.obfsPassword = obfsPassword
        target.updatedAt = Date()

        if server == nil {
            modelContext.insert(target)
        }

        try? modelContext.save()
        dismiss()
    }
}

#Preview {
    NavigationStack {
        ServerDetailView(server: nil)
    }
    .modelContainer(for: ServerConfig.self, inMemory: true)
}
