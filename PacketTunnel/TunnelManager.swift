import NetworkExtension
import os.log

/// Manages the sing-box service within the packet tunnel extension
class TunnelManager {

    private let logger = Logger(subsystem: "com.shadowclient.app.PacketTunnel", category: "TunnelManager")
    private weak var provider: NEPacketTunnelProvider?
    private var isRunning = false

    // In real implementation, these would be Libbox types:
    // private var boxService: LibboxBoxService?
    // private var commandServer: LibboxCommandServer?

    init(provider: NEPacketTunnelProvider) {
        self.provider = provider
    }

    // MARK: - Lifecycle

    func start(configJSON: String) async throws {
        guard !isRunning else {
            logger.warning("Tunnel already running")
            return
        }

        logger.info("Starting sing-box service...")

        // Validate config
        // try LibboxCheckConfig(configJSON)

        // Apply network settings to the tunnel
        try await applyNetworkSettings()

        // In real implementation:
        // let platform = SingBoxPlatform(provider: provider)
        // boxService = LibboxNewService(configJSON, platform)
        // try boxService?.start()

        isRunning = true
        logger.info("sing-box service started")
    }

    func stop() async {
        guard isRunning else { return }

        logger.info("Stopping sing-box service...")

        // In real implementation:
        // boxService?.close()
        // boxService = nil

        isRunning = false
        logger.info("sing-box service stopped")
    }

    func pause() {
        // In real implementation:
        // boxService?.pause()
        logger.info("sing-box paused")
    }

    func wake() {
        // In real implementation:
        // boxService?.wake()
        logger.info("sing-box woke up")
    }

    // MARK: - Network Settings

    private func applyNetworkSettings() async throws {
        guard let provider else { return }

        let settings = NEPacketTunnelNetworkSettings(tunnelRemoteAddress: "254.1.1.1")

        // IPv4
        let ipv4Settings = NEIPv4Settings(
            addresses: ["172.19.0.1"],
            subnetMasks: ["255.255.255.252"]
        )
        ipv4Settings.includedRoutes = [NEIPv4Route.default()]
        settings.ipv4Settings = ipv4Settings

        // IPv6
        let ipv6Settings = NEIPv6Settings(
            addresses: ["fdfe:dcba:9876::1"],
            networkPrefixLengths: [126]
        )
        ipv6Settings.includedRoutes = [NEIPv6Route.default()]
        settings.ipv6Settings = ipv6Settings

        // DNS
        let dnsSettings = NEDNSSettings(servers: ["198.18.0.1"])
        dnsSettings.matchDomains = [""]  // Match all domains
        settings.dnsSettings = dnsSettings

        // MTU
        settings.mtu = 9000

        // Apply settings
        try await provider.setTunnelNetworkSettings(settings)
    }
}
