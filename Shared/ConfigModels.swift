import Foundation

// MARK: - sing-box Configuration JSON Models

/// Top-level sing-box configuration
struct SingBoxConfig: Codable {
    var log: LogConfig?
    var dns: DNSSingBoxConfig?
    var inbounds: [InboundConfig]
    var outbounds: [OutboundConfig]
    var route: RouteConfig?
    var experimental: ExperimentalConfig?
}

// MARK: - Log

struct LogConfig: Codable {
    var level: String = "info"
    var timestamp: Bool = true
}

// MARK: - DNS

struct DNSSingBoxConfig: Codable {
    var servers: [DNSServerConfig]?
    var rules: [DNSRuleConfig]?
    var strategy: String?
}

struct DNSServerConfig: Codable {
    var tag: String
    var address: String
    var detour: String?
    var strategy: String?
}

struct DNSRuleConfig: Codable {
    var geosite: [String]?
    var server: String?
    var domain: [String]?
    var domain_suffix: [String]?
    var disable_cache: Bool?
}

// MARK: - Inbound

struct InboundConfig: Codable {
    var type: String
    var tag: String
    var interface_name: String?
    var inet4_address: String?
    var inet6_address: String?
    var mtu: Int?
    var auto_route: Bool?
    var strict_route: Bool?
    var stack: String?
    var sniff: Bool?
    var sniff_override_destination: Bool?
}

// MARK: - Outbound

struct OutboundConfig: Codable {
    var type: String
    var tag: String

    // Common
    var server: String?
    var server_port: Int?

    // Shadowsocks
    var method: String?
    var password: String?

    // VMess / VLESS
    var uuid: String?
    var alter_id: Int?
    var security: String?

    // Transport
    var transport: TransportConfig?

    // TLS
    var tls: TLSConfig?

    // Trojan
    // uses password + tls

    // Hysteria2
    var up_mbps: Int?
    var down_mbps: Int?
    var obfs: ObfsConfig?

    // Selector/URLTest
    var outbounds: [String]?
    var url: String?
    var interval: String?
    var tolerance: Int?

    // VLESS specific
    var flow: String?

    enum CodingKeys: String, CodingKey {
        case type, tag, server, method, password, uuid, security, transport, tls
        case server_port, alter_id, up_mbps, down_mbps, obfs, outbounds, url, interval, tolerance, flow
    }
}

struct TransportConfig: Codable {
    var type: String
    var path: String?
    var host: String?
    var service_name: String?
    var headers: [String: String]?
}

struct TLSConfig: Codable {
    var enabled: Bool
    var server_name: String?
    var insecure: Bool?
    var alpn: [String]?
    var reality: RealityConfig?
}

struct RealityConfig: Codable {
    var enabled: Bool
    var public_key: String?
    var short_id: String?
}

struct ObfsConfig: Codable {
    var type: String
    var password: String?
}

// MARK: - Route

struct RouteConfig: Codable {
    var rules: [RouteRuleConfig]?
    var auto_detect_interface: Bool?
    var final: String?

    enum CodingKeys: String, CodingKey {
        case rules, auto_detect_interface
        case `final` = "final"
    }
}

struct RouteRuleConfig: Codable {
    var geosite: [String]?
    var geoip: [String]?
    var domain: [String]?
    var domain_suffix: [String]?
    var domain_keyword: [String]?
    var ip_cidr: [String]?
    var port: [Int]?
    var protocol_field: [String]?
    var outbound: String

    enum CodingKeys: String, CodingKey {
        case geosite, geoip, domain, domain_suffix, domain_keyword, ip_cidr, port, outbound
        case protocol_field = "protocol"
    }
}

// MARK: - Experimental

struct ExperimentalConfig: Codable {
    var clash_api: ClashAPIConfig?
}

struct ClashAPIConfig: Codable {
    var external_controller: String?
    var store_selected: Bool?
}
