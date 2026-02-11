import NetworkExtension
import os.log

/// Implements the sing-box PlatformInterface protocol for iOS
/// In real implementation, this would conform to LibboxPlatformInterface
class SingBoxPlatform: NSObject {

    private let logger = Logger(subsystem: "com.shadowclient.app.PacketTunnel", category: "Platform")
    private weak var provider: NEPacketTunnelProvider?

    init(provider: NEPacketTunnelProvider?) {
        self.provider = provider
        super.init()
    }

    // MARK: - PlatformInterface Methods (to be implemented with Libbox)

    /// Returns whether we're running under a Network Extension
    func underNetworkExtension() -> Bool {
        return true
    }

    /// Creates the TUN interface
    /// In real implementation: func openTun(_ options: LibboxTunOptions?) throws -> Int32
    func openTun() throws -> Int32 {
        // This would return the file descriptor of the TUN interface
        // created by NEPacketTunnelProvider
        //
        // Real implementation:
        // 1. Extract addresses, routes, DNS from TunOptions
        // 2. Create NEPacketTunnelNetworkSettings
        // 3. Apply via provider.setTunnelNetworkSettings()
        // 4. Create utun socket and return its fd

        logger.info("OpenTun called")

        // Placeholder - real implementation creates a TUN fd
        return -1
    }

    /// Auto-detect interface control for socket binding
    func autoDetectInterfaceControl(fd: Int32) throws {
        // In real implementation, this binds the socket to the default interface
        // to bypass the VPN tunnel for outgoing proxy connections
        logger.debug("AutoDetectInterfaceControl fd=\(fd)")
    }

    /// Whether to use platform-level auto-detect
    func usePlatformAutoDetectInterfaceControl() -> Bool {
        return true
    }

    /// Start monitoring default interface changes
    func startDefaultInterfaceMonitor() throws {
        logger.info("StartDefaultInterfaceMonitor")
    }

    /// Stop monitoring
    func closeDefaultInterfaceMonitor() {
        logger.info("CloseDefaultInterfaceMonitor")
    }

    /// Whether include all networks (including cellular, wifi, etc.)
    func includeAllNetworks() -> Bool {
        return false
    }

    /// Read WiFi state (SSID, BSSID)
    func readWIFIState() -> (ssid: String, bssid: String)? {
        // Requires NEHotspotHelper or CNCopyCurrentNetworkInfo
        return nil
    }

    /// System certificates
    func systemCertificates() -> [String] {
        return []
    }

    /// Clear DNS cache
    func clearDNSCache() {
        logger.debug("ClearDNSCache")
    }

    /// Send notification to user
    func sendNotification(title: String, message: String) {
        logger.info("Notification: \(title) - \(message)")
    }
}
