import Foundation
import SwiftData

@Model
final class RoutingRule {
    @Attribute(.unique) var id: UUID
    var name: String
    var ruleType: RuleType
    var matchPattern: String   // domain, IP CIDR, geosite tag, etc.
    var outbound: RuleOutbound
    var isEnabled: Bool
    var sortOrder: Int

    init(
        name: String = "",
        ruleType: RuleType = .domain,
        matchPattern: String = "",
        outbound: RuleOutbound = .proxy,
        isEnabled: Bool = true,
        sortOrder: Int = 0
    ) {
        self.id = UUID()
        self.name = name
        self.ruleType = ruleType
        self.matchPattern = matchPattern
        self.outbound = outbound
        self.isEnabled = isEnabled
        self.sortOrder = sortOrder
    }
}

enum RuleType: String, Codable, CaseIterable, Identifiable {
    case domain = "Domain"
    case domainSuffix = "Domain Suffix"
    case domainKeyword = "Domain Keyword"
    case ipCidr = "IP CIDR"
    case geosite = "GeoSite"
    case geoip = "GeoIP"
    case port = "Port"

    var id: String { rawValue }

    var placeholder: String {
        switch self {
        case .domain: return "example.com"
        case .domainSuffix: return ".google.com"
        case .domainKeyword: return "google"
        case .ipCidr: return "192.168.0.0/16"
        case .geosite: return "cn"
        case .geoip: return "cn"
        case .port: return "80,443"
        }
    }
}

enum RuleOutbound: String, Codable, CaseIterable, Identifiable {
    case proxy = "Proxy"
    case direct = "Direct"
    case block = "Block"

    var id: String { rawValue }

    var singBoxTag: String {
        switch self {
        case .proxy: return "proxy"
        case .direct: return "direct"
        case .block: return "block"
        }
    }

    var iconName: String {
        switch self {
        case .proxy: return "arrow.triangle.branch"
        case .direct: return "arrow.right"
        case .block: return "xmark.shield"
        }
    }
}
