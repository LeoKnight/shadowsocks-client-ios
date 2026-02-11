import NetworkExtension
import os.log

class PacketTunnelProvider: NEPacketTunnelProvider {

    private let logger = Logger(subsystem: "com.shadowclient.app.PacketTunnel", category: "Tunnel")
    private var tunnelManager: TunnelManager?
    private var startTime: Date?

    // MARK: - Tunnel Lifecycle

    override func startTunnel(options: [String: NSObject]? = nil) async throws {
        logger.info("Starting tunnel...")

        // Read configuration from App Group
        guard let configData = try? Data(contentsOf: AppConstants.configFileURL),
              let configJSON = String(data: configData, encoding: .utf8) else {
            logger.error("Failed to read config from App Group")
            throw NSError(
                domain: "PacketTunnel",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "Configuration file not found"]
            )
        }

        // Initialize tunnel manager with sing-box
        tunnelManager = TunnelManager(provider: self)

        do {
            try await tunnelManager?.start(configJSON: configJSON)
            startTime = Date()
            logger.info("Tunnel started successfully")
        } catch {
            logger.error("Failed to start tunnel: \(error.localizedDescription)")
            throw error
        }
    }

    override func stopTunnel(with reason: NEProviderStopReason) async {
        logger.info("Stopping tunnel, reason: \(String(describing: reason))")

        // Save traffic data before stopping
        saveTrafficData()

        await tunnelManager?.stop()
        tunnelManager = nil
        startTime = nil

        logger.info("Tunnel stopped")
    }

    // MARK: - App Message Handling (IPC)

    override func handleAppMessage(_ messageData: Data) async -> Data? {
        guard let message = IPCService.decode(messageData) else {
            return IPCService.encode(.error("Invalid message"))
        }

        switch message {
        case .getStatus:
            let status = IPCStatus(
                isRunning: tunnelManager != nil,
                uptimeSeconds: uptimeSeconds,
                serverAddress: "", // TODO: Extract from config
                protocolType: ""
            )
            return IPCService.encode(.statusResponse(status))

        case .getTraffic:
            let traffic = IPCTraffic(
                uploadBytes: 0,   // TODO: Get from sing-box
                downloadBytes: 0,
                uploadSpeed: 0,
                downloadSpeed: 0,
                connectionCount: 0
            )
            return IPCService.encode(.trafficResponse(traffic))

        case .reloadConfig:
            // Re-read config and restart sing-box
            do {
                if let configData = try? Data(contentsOf: AppConstants.configFileURL),
                   let configJSON = String(data: configData, encoding: .utf8) {
                    await tunnelManager?.stop()
                    try await tunnelManager?.start(configJSON: configJSON)
                    return IPCService.encode(.ack)
                }
            } catch {
                return IPCService.encode(.error(error.localizedDescription))
            }
            return IPCService.encode(.error("Failed to reload config"))

        case .stopTunnel:
            cancelTunnelWithError(nil)
            return IPCService.encode(.ack)

        default:
            return IPCService.encode(.error("Unknown message type"))
        }
    }

    // MARK: - Network Change Handling

    override func sleep() async {
        logger.info("Tunnel going to sleep")
        tunnelManager?.pause()
    }

    override func wake() {
        logger.info("Tunnel waking up")
        tunnelManager?.wake()
    }

    // MARK: - Helpers

    private var uptimeSeconds: Int {
        guard let start = startTime else { return 0 }
        return Int(Date().timeIntervalSince(start))
    }

    private func saveTrafficData() {
        // Save final traffic stats to App Group for the main app to read
        let defaults = AppConstants.sharedDefaults
        // TODO: Get actual values from sing-box
        defaults.set(0, forKey: "traffic_upload")
        defaults.set(0, forKey: "traffic_download")
    }
}
