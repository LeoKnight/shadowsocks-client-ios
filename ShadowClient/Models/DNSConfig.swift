import Foundation
import SwiftData

@Model
final class DNSProfile {
    @Attribute(.unique) var id: UUID
    var name: String
    var servers: [String]    // DNS server addresses
    var chinaServers: [String]  // DNS for China domains
    var isActive: Bool

    init(
        name: String = "Default",
        servers: [String] = ["https://dns.google/dns-query", "https://cloudflare-dns.com/dns-query"],
        chinaServers: [String] = ["https://dns.alidns.com/dns-query", "223.5.5.5"],
        isActive: Bool = true
    ) {
        self.id = UUID()
        self.name = name
        self.servers = servers
        self.chinaServers = chinaServers
        self.isActive = isActive
    }
}

// MARK: - Preset DNS Servers

struct PresetDNS {
    let name: String
    let address: String
    let type: DNSType

    enum DNSType: String {
        case doh = "DoH"
        case dot = "DoT"
        case plain = "Plain"
    }

    static let global: [PresetDNS] = [
        PresetDNS(name: "Google DoH", address: "https://dns.google/dns-query", type: .doh),
        PresetDNS(name: "Cloudflare DoH", address: "https://cloudflare-dns.com/dns-query", type: .doh),
        PresetDNS(name: "Google DNS", address: "8.8.8.8", type: .plain),
        PresetDNS(name: "Cloudflare DNS", address: "1.1.1.1", type: .plain),
        PresetDNS(name: "Quad9 DoH", address: "https://dns.quad9.net/dns-query", type: .doh),
    ]

    static let china: [PresetDNS] = [
        PresetDNS(name: "Alibaba DoH", address: "https://dns.alidns.com/dns-query", type: .doh),
        PresetDNS(name: "Tencent DoH", address: "https://doh.pub/dns-query", type: .doh),
        PresetDNS(name: "Alibaba DNS", address: "223.5.5.5", type: .plain),
        PresetDNS(name: "Tencent DNS", address: "119.29.29.29", type: .plain),
    ]
}
