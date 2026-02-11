import Foundation
import NetworkExtension
import Observation

@Observable
final class VPNManager {
    static let shared = VPNManager()

    var status: NEVPNStatus = .invalid
    var isConnected: Bool { status == .connected }
    var isProcessing: Bool { status == .connecting || status == .disconnecting || status == .reasserting }

    private var manager: NETunnelProviderManager?
    private var statusObserver: Any?

    private init() {
        Task { await loadManager() }
    }

    deinit {
        if let observer = statusObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    // MARK: - Manager Loading

    @MainActor
    func loadManager() async {
        do {
            let managers = try await NETunnelProviderManager.loadAllFromPreferences()
            if let existing = managers.first {
                manager = existing
            } else {
                manager = createManager()
            }
            observeStatus()
            updateStatus()
        } catch {
            print("[VPNManager] Failed to load managers: \(error)")
        }
    }

    private func createManager() -> NETunnelProviderManager {
        let manager = NETunnelProviderManager()
        manager.localizedDescription = "ShadowClient"

        let proto = NETunnelProviderProtocol()
        proto.providerBundleIdentifier = AppConstants.tunnelBundleID
        proto.serverAddress = "ShadowClient"
        proto.providerConfiguration = [:]

        manager.protocolConfiguration = proto
        manager.isEnabled = true

        return manager
    }

    private func observeStatus() {
        if let observer = statusObserver {
            NotificationCenter.default.removeObserver(observer)
        }

        statusObserver = NotificationCenter.default.addObserver(
            forName: .NEVPNStatusDidChange,
            object: manager?.connection,
            queue: .main
        ) { [weak self] _ in
            self?.updateStatus()
        }
    }

    private func updateStatus() {
        status = manager?.connection.status ?? .invalid
    }

    // MARK: - Connection Control

    @MainActor
    func connect(server: ServerConfig? = nil, rules: [RoutingRule] = []) async {
        guard let manager else {
            print("[VPNManager] No manager available")
            return
        }

        do {
            // Generate and save sing-box config if server is provided
            if let server {
                try saveActiveConfig(server: server, rules: rules)
            }

            // Update protocol configuration
            if let proto = manager.protocolConfiguration as? NETunnelProviderProtocol {
                proto.providerConfiguration = [
                    "configPath": AppConstants.configFileURL.path
                ]
            }

            // Save manager configuration
            try await manager.saveToPreferences()
            try await manager.loadFromPreferences()

            // Start VPN tunnel
            try manager.connection.startVPNTunnel(options: nil)
        } catch {
            print("[VPNManager] Failed to connect: \(error)")
        }
    }

    func disconnect() {
        manager?.connection.stopVPNTunnel()
    }

    // MARK: - Configuration

    private func saveActiveConfig(server: ServerConfig, rules: [RoutingRule]) throws {
        // Read settings from shared defaults
        let defaults = AppConstants.sharedDefaults
        let modeString = defaults.string(forKey: AppConstants.Keys.globalMode) ?? AppConstants.RoutingMode.rule.rawValue
        let routingMode = AppConstants.RoutingMode(rawValue: modeString) ?? .rule
        let bypassLAN = defaults.object(forKey: AppConstants.Keys.bypassLAN) as? Bool ?? true
        let ipv6 = defaults.bool(forKey: AppConstants.Keys.ipv6Enabled)

        // Generate sing-box config
        let config = ConfigGenerator.generate(
            for: server,
            routingMode: routingMode,
            bypassLAN: bypassLAN,
            ipv6: ipv6,
            rules: rules
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(config)
        try data.write(to: AppConstants.configFileURL, options: .atomic)

        // Save selected server ID
        defaults.set(server.id.uuidString, forKey: AppConstants.Keys.selectedServerID)

        print("[VPNManager] Config saved to: \(AppConstants.configFileURL.path)")
    }

    // MARK: - On Demand

    func configureOnDemand(enabled: Bool, connectOnWiFi: Bool = true, connectOnCellular: Bool = true) {
        guard let manager else { return }

        if enabled {
            var rules: [NEOnDemandRule] = []

            if connectOnWiFi {
                let wifiRule = NEOnDemandRuleConnect()
                wifiRule.interfaceTypeMatch = .wiFi
                rules.append(wifiRule)
            }

            if connectOnCellular {
                let cellularRule = NEOnDemandRuleConnect()
                cellularRule.interfaceTypeMatch = .cellular
                rules.append(cellularRule)
            }

            // Default disconnect rule
            let defaultRule = NEOnDemandRuleDisconnect()
            rules.append(defaultRule)

            manager.onDemandRules = rules
            manager.isOnDemandEnabled = true
        } else {
            manager.isOnDemandEnabled = false
            manager.onDemandRules = []
        }

        Task {
            try? await manager.saveToPreferences()
        }
    }

    // MARK: - IPC (App <-> Extension)

    func sendMessage(_ data: Data) async throws -> Data? {
        guard let session = manager?.connection as? NETunnelProviderSession else {
            throw VPNError.noSession
        }

        return try await withCheckedThrowingContinuation { continuation in
            do {
                try session.sendProviderMessage(data) { response in
                    continuation.resume(returning: response)
                }
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
}

// MARK: - Errors

enum VPNError: LocalizedError {
    case noSession
    case configurationFailed
    case connectionFailed(String)

    var errorDescription: String? {
        switch self {
        case .noSession:
            return "VPN session unavailable"
        case .configurationFailed:
            return "VPN configuration failed"
        case .connectionFailed(let reason):
            return "Connection failed: \(reason)"
        }
    }
}
