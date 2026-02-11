import Foundation
import SwiftData

@Model
final class ServerConfig {
    @Attribute(.unique) var id: UUID
    var name: String
    var address: String
    var port: Int
    var protocolType: ProxyProtocol
    var password: String
    var method: String  // encryption method for SS
    var uuid: String    // for VMess/VLESS
    var alterId: Int
    var security: String
    var flow: String    // for VLESS

    // Transport
    var transportType: TransportType
    var transportPath: String
    var transportHost: String
    var serviceName: String // for gRPC

    // TLS
    var tlsEnabled: Bool
    var sni: String
    var allowInsecure: Bool
    var alpn: String   // comma separated
    var fingerprint: String

    // Reality (VLESS)
    var realityEnabled: Bool
    var realityPublicKey: String
    var realityShortId: String

    // Hysteria2
    var upMbps: Int
    var downMbps: Int
    var obfsType: String
    var obfsPassword: String

    // Metadata
    var subscriptionId: UUID?
    var latency: Int  // ms, -1 = untested
    var isActive: Bool
    var sortOrder: Int
    var createdAt: Date
    var updatedAt: Date

    init(
        name: String = "New Server",
        address: String = "",
        port: Int = 443,
        protocolType: ProxyProtocol = .shadowsocks,
        password: String = "",
        method: String = "aes-256-gcm",
        uuid: String = "",
        alterId: Int = 0,
        security: String = "auto",
        flow: String = "",
        transportType: TransportType = .tcp,
        transportPath: String = "",
        transportHost: String = "",
        serviceName: String = "",
        tlsEnabled: Bool = false,
        sni: String = "",
        allowInsecure: Bool = false,
        alpn: String = "",
        fingerprint: String = "",
        realityEnabled: Bool = false,
        realityPublicKey: String = "",
        realityShortId: String = "",
        upMbps: Int = 100,
        downMbps: Int = 100,
        obfsType: String = "",
        obfsPassword: String = "",
        subscriptionId: UUID? = nil
    ) {
        self.id = UUID()
        self.name = name
        self.address = address
        self.port = port
        self.protocolType = protocolType
        self.password = password
        self.method = method
        self.uuid = uuid
        self.alterId = alterId
        self.security = security
        self.flow = flow
        self.transportType = transportType
        self.transportPath = transportPath
        self.transportHost = transportHost
        self.serviceName = serviceName
        self.tlsEnabled = tlsEnabled
        self.sni = sni
        self.allowInsecure = allowInsecure
        self.alpn = alpn
        self.fingerprint = fingerprint
        self.realityEnabled = realityEnabled
        self.realityPublicKey = realityPublicKey
        self.realityShortId = realityShortId
        self.upMbps = upMbps
        self.downMbps = downMbps
        self.obfsType = obfsType
        self.obfsPassword = obfsPassword
        self.subscriptionId = subscriptionId
        self.latency = -1
        self.isActive = false
        self.sortOrder = 0
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}

// MARK: - Enums

enum ProxyProtocol: String, Codable, CaseIterable, Identifiable {
    case shadowsocks = "Shadowsocks"
    case vmess = "VMess"
    case vless = "VLESS"
    case trojan = "Trojan"
    case hysteria2 = "Hysteria2"

    var id: String { rawValue }

    var defaultPort: Int {
        switch self {
        case .shadowsocks: return 8388
        case .vmess: return 443
        case .vless: return 443
        case .trojan: return 443
        case .hysteria2: return 443
        }
    }

    var singBoxType: String {
        switch self {
        case .shadowsocks: return "shadowsocks"
        case .vmess: return "vmess"
        case .vless: return "vless"
        case .trojan: return "trojan"
        case .hysteria2: return "hysteria2"
        }
    }
}

enum TransportType: String, Codable, CaseIterable, Identifiable {
    case tcp = "TCP"
    case ws = "WebSocket"
    case grpc = "gRPC"
    case http = "HTTP"
    case quic = "QUIC"

    var id: String { rawValue }

    var singBoxType: String {
        switch self {
        case .tcp: return "tcp"
        case .ws: return "ws"
        case .grpc: return "grpc"
        case .http: return "http"
        case .quic: return "quic"
        }
    }
}

// MARK: - Encryption Methods

enum ShadowsocksMethod: String, CaseIterable {
    case aes128gcm = "aes-128-gcm"
    case aes256gcm = "aes-256-gcm"
    case chacha20poly1305 = "chacha20-ietf-poly1305"
    case xchacha20poly1305 = "xchacha20-ietf-poly1305"
    case twoChacha20poly1305 = "2022-blake3-aes-128-gcm"
    case twoChacha256 = "2022-blake3-aes-256-gcm"
    case twoChacha20 = "2022-blake3-chacha20-poly1305"
}
