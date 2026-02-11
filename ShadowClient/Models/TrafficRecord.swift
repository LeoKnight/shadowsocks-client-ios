import Foundation
import SwiftData

@Model
final class TrafficRecord {
    @Attribute(.unique) var id: UUID
    var date: Date
    var uploadBytes: Int64
    var downloadBytes: Int64
    var connectionCount: Int
    var duration: TimeInterval  // seconds

    init(
        date: Date = Date(),
        uploadBytes: Int64 = 0,
        downloadBytes: Int64 = 0,
        connectionCount: Int = 0,
        duration: TimeInterval = 0
    ) {
        self.id = UUID()
        self.date = date
        self.uploadBytes = uploadBytes
        self.downloadBytes = downloadBytes
        self.connectionCount = connectionCount
        self.duration = duration
    }
}

// MARK: - Traffic Formatting

extension Int64 {
    var formattedBytes: String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .binary
        return formatter.string(fromByteCount: self)
    }
}

// MARK: - Real-time Traffic Data (not persisted)

struct RealtimeTraffic {
    var uploadSpeed: Int64 = 0    // bytes/s
    var downloadSpeed: Int64 = 0  // bytes/s
    var totalUpload: Int64 = 0
    var totalDownload: Int64 = 0
    var connectionCount: Int = 0
    var connectedSince: Date?

    var uploadSpeedFormatted: String {
        "\(uploadSpeed.formattedBytes)/s"
    }

    var downloadSpeedFormatted: String {
        "\(downloadSpeed.formattedBytes)/s"
    }

    var durationFormatted: String {
        guard let since = connectedSince else { return "--:--:--" }
        let interval = Date().timeIntervalSince(since)
        let hours = Int(interval) / 3600
        let minutes = (Int(interval) % 3600) / 60
        let seconds = Int(interval) % 60
        return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
    }
}
