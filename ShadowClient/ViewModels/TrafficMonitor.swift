import Foundation
import Observation

@Observable
final class TrafficMonitor {
    var currentTraffic = RealtimeTraffic()
    var isMonitoring = false

    private var timer: Timer?
    private var lastUpload: Int64 = 0
    private var lastDownload: Int64 = 0

    func startMonitoring() {
        guard !isMonitoring else { return }
        isMonitoring = true
        currentTraffic.connectedSince = Date()

        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.updateTraffic()
        }
    }

    func stopMonitoring() {
        isMonitoring = false
        timer?.invalidate()
        timer = nil

        // Reset speeds
        currentTraffic.uploadSpeed = 0
        currentTraffic.downloadSpeed = 0
    }

    func reset() {
        stopMonitoring()
        currentTraffic = RealtimeTraffic()
        lastUpload = 0
        lastDownload = 0
    }

    private func updateTraffic() {
        // Query the extension via IPC for real-time traffic data
        Task {
            if let response = await IPCService.send(.getTraffic) {
                if case .trafficResponse(let data) = response {
                    await MainActor.run {
                        // Calculate speed (bytes per second)
                        currentTraffic.uploadSpeed = data.uploadBytes - lastUpload
                        currentTraffic.downloadSpeed = data.downloadBytes - lastDownload
                        currentTraffic.totalUpload = data.uploadBytes
                        currentTraffic.totalDownload = data.downloadBytes
                        currentTraffic.connectionCount = data.connectionCount

                        lastUpload = data.uploadBytes
                        lastDownload = data.downloadBytes
                    }
                }
            } else {
                // Fallback: read from shared defaults (updated by extension)
                let defaults = AppConstants.sharedDefaults
                let currentUpload = Int64(defaults.integer(forKey: "traffic_upload"))
                let currentDownload = Int64(defaults.integer(forKey: "traffic_download"))
                let connections = defaults.integer(forKey: "traffic_connections")

                await MainActor.run {
                    currentTraffic.uploadSpeed = currentUpload - lastUpload
                    currentTraffic.downloadSpeed = currentDownload - lastDownload
                    currentTraffic.totalUpload = currentUpload
                    currentTraffic.totalDownload = currentDownload
                    currentTraffic.connectionCount = connections

                    lastUpload = currentUpload
                    lastDownload = currentDownload
                }
            }
        }
    }
}
