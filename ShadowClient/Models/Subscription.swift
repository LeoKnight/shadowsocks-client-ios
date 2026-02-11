import Foundation
import SwiftData

@Model
final class Subscription {
    @Attribute(.unique) var id: UUID
    var name: String
    var url: String
    var lastUpdated: Date?
    var serverCount: Int
    var isEnabled: Bool
    var autoUpdate: Bool
    var updateInterval: Int  // hours
    var userInfo: String     // subscription-userinfo header
    var createdAt: Date

    init(
        name: String = "",
        url: String = "",
        isEnabled: Bool = true,
        autoUpdate: Bool = true,
        updateInterval: Int = 24
    ) {
        self.id = UUID()
        self.name = name
        self.url = url
        self.lastUpdated = nil
        self.serverCount = 0
        self.isEnabled = isEnabled
        self.autoUpdate = autoUpdate
        self.updateInterval = updateInterval
        self.userInfo = ""
        self.createdAt = Date()
    }
}

// MARK: - Subscription User Info

struct SubscriptionUserInfo {
    var upload: Int64 = 0
    var download: Int64 = 0
    var total: Int64 = 0
    var expire: Date?

    static func parse(from header: String) -> SubscriptionUserInfo {
        var info = SubscriptionUserInfo()
        let pairs = header.split(separator: ";").map { $0.trimmingCharacters(in: .whitespaces) }
        for pair in pairs {
            let kv = pair.split(separator: "=", maxSplits: 1)
            guard kv.count == 2 else { continue }
            let key = kv[0].trimmingCharacters(in: .whitespaces)
            let value = kv[1].trimmingCharacters(in: .whitespaces)
            switch key {
            case "upload": info.upload = Int64(value) ?? 0
            case "download": info.download = Int64(value) ?? 0
            case "total": info.total = Int64(value) ?? 0
            case "expire":
                if let ts = TimeInterval(value) {
                    info.expire = Date(timeIntervalSince1970: ts)
                }
            default: break
            }
        }
        return info
    }

    var usedBytes: Int64 { upload + download }

    var usedPercentage: Double {
        guard total > 0 else { return 0 }
        return Double(usedBytes) / Double(total)
    }

    var isExpired: Bool {
        guard let expire else { return false }
        return expire < Date()
    }
}
