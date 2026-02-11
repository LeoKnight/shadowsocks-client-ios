import Foundation

enum ShareLinkParser {

    /// Parse a share link into a ServerConfig
    static func parse(_ link: String) -> ServerConfig? {
        let trimmed = link.trimmingCharacters(in: .whitespacesAndNewlines)

        if trimmed.hasPrefix("ss://") {
            return parseShadowsocks(trimmed)
        } else if trimmed.hasPrefix("vmess://") {
            return parseVMess(trimmed)
        } else if trimmed.hasPrefix("vless://") {
            return parseVLESS(trimmed)
        } else if trimmed.hasPrefix("trojan://") {
            return parseTrojan(trimmed)
        } else if trimmed.hasPrefix("hysteria2://") || trimmed.hasPrefix("hy2://") {
            return parseHysteria2(trimmed)
        }

        return nil
    }

    // MARK: - Shadowsocks

    /// ss://method:password@host:port#name
    /// ss://base64(method:password)@host:port#name
    private static func parseShadowsocks(_ link: String) -> ServerConfig? {
        var uri = link.replacingOccurrences(of: "ss://", with: "")

        // Extract fragment (name)
        var name = ""
        if let fragmentIndex = uri.lastIndex(of: "#") {
            name = String(uri[uri.index(after: fragmentIndex)...])
                .removingPercentEncoding ?? ""
            uri = String(uri[..<fragmentIndex])
        }

        // Try SIP002 format: base64(method:password)@host:port
        if let atIndex = uri.lastIndex(of: "@") {
            let userInfo = String(uri[..<atIndex])
            let hostPort = String(uri[uri.index(after: atIndex)...])

            guard let (host, port) = parseHostPort(hostPort) else { return nil }

            // Decode userinfo (could be base64 or plain)
            let decoded = base64Decode(userInfo) ?? userInfo
            let parts = decoded.split(separator: ":", maxSplits: 1)
            guard parts.count == 2 else { return nil }

            let method = String(parts[0])
            let password = String(parts[1])

            return ServerConfig(
                name: name.isEmpty ? "\(host):\(port)" : name,
                address: host,
                port: port,
                protocolType: .shadowsocks,
                password: password,
                method: method
            )
        }

        // Legacy format: base64(method:password@host:port)
        guard let decoded = base64Decode(uri) else { return nil }
        let parts = decoded.split(separator: "@", maxSplits: 1)
        guard parts.count == 2 else { return nil }

        let methodPassword = parts[0].split(separator: ":", maxSplits: 1)
        guard methodPassword.count == 2 else { return nil }

        guard let (host, port) = parseHostPort(String(parts[1])) else { return nil }

        return ServerConfig(
            name: name.isEmpty ? "\(host):\(port)" : name,
            address: host,
            port: port,
            protocolType: .shadowsocks,
            password: String(methodPassword[1]),
            method: String(methodPassword[0])
        )
    }

    // MARK: - VMess

    /// vmess://base64(json)
    private static func parseVMess(_ link: String) -> ServerConfig? {
        let encoded = link.replacingOccurrences(of: "vmess://", with: "")
        guard let decoded = base64Decode(encoded),
              let data = decoded.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }

        let host = json["add"] as? String ?? ""
        let port = (json["port"] as? Int) ?? Int(json["port"] as? String ?? "") ?? 443
        let uuid = json["id"] as? String ?? ""
        let alterId = (json["aid"] as? Int) ?? Int(json["aid"] as? String ?? "") ?? 0
        let security = json["scy"] as? String ?? "auto"
        let name = json["ps"] as? String ?? "\(host):\(port)"
        let net = json["net"] as? String ?? "tcp"
        let type = json["type"] as? String ?? "none"
        let tlsStr = json["tls"] as? String ?? ""
        let sni = json["sni"] as? String ?? json["host"] as? String ?? ""
        let path = json["path"] as? String ?? ""
        let wsHost = json["host"] as? String ?? ""

        let transport: TransportType = {
            switch net {
            case "ws": return .ws
            case "grpc": return .grpc
            case "h2", "http": return .http
            case "quic": return .quic
            default: return .tcp
            }
        }()

        return ServerConfig(
            name: name,
            address: host,
            port: port,
            protocolType: .vmess,
            uuid: uuid,
            alterId: alterId,
            security: security,
            transportType: transport,
            transportPath: path,
            transportHost: wsHost,
            serviceName: json["path"] as? String ?? "",
            tlsEnabled: tlsStr == "tls",
            sni: sni
        )
    }

    // MARK: - VLESS

    /// vless://uuid@host:port?params#name
    private static func parseVLESS(_ link: String) -> ServerConfig? {
        let uri = link.replacingOccurrences(of: "vless://", with: "")

        guard let components = URLComponents(string: "https://\(uri)") else { return nil }
        let params = queryParams(from: components)

        guard let host = components.host,
              let port = components.port else { return nil }
        let uuid = components.user ?? ""
        let name = components.fragment?.removingPercentEncoding ?? "\(host):\(port)"

        let transport: TransportType = {
            switch params["type"] ?? "tcp" {
            case "ws": return .ws
            case "grpc": return .grpc
            case "http", "h2": return .http
            case "quic": return .quic
            default: return .tcp
            }
        }()

        let tlsType = params["security"] ?? ""
        let isReality = tlsType == "reality"

        return ServerConfig(
            name: name,
            address: host,
            port: port,
            protocolType: .vless,
            uuid: uuid,
            flow: params["flow"] ?? "",
            transportType: transport,
            transportPath: params["path"] ?? "",
            transportHost: params["host"] ?? "",
            serviceName: params["serviceName"] ?? "",
            tlsEnabled: tlsType == "tls" || isReality,
            sni: params["sni"] ?? "",
            allowInsecure: params["allowInsecure"] == "1",
            alpn: params["alpn"] ?? "",
            fingerprint: params["fp"] ?? "",
            realityEnabled: isReality,
            realityPublicKey: params["pbk"] ?? "",
            realityShortId: params["sid"] ?? ""
        )
    }

    // MARK: - Trojan

    /// trojan://password@host:port?params#name
    private static func parseTrojan(_ link: String) -> ServerConfig? {
        let uri = link.replacingOccurrences(of: "trojan://", with: "")

        guard let components = URLComponents(string: "https://\(uri)") else { return nil }
        let params = queryParams(from: components)

        guard let host = components.host,
              let port = components.port else { return nil }
        let password = components.user?.removingPercentEncoding ?? ""
        let name = components.fragment?.removingPercentEncoding ?? "\(host):\(port)"

        let transport: TransportType = {
            switch params["type"] ?? "tcp" {
            case "ws": return .ws
            case "grpc": return .grpc
            default: return .tcp
            }
        }()

        return ServerConfig(
            name: name,
            address: host,
            port: port,
            protocolType: .trojan,
            password: password,
            transportType: transport,
            transportPath: params["path"] ?? "",
            transportHost: params["host"] ?? "",
            serviceName: params["serviceName"] ?? "",
            tlsEnabled: true,  // Trojan always uses TLS
            sni: params["sni"] ?? host,
            allowInsecure: params["allowInsecure"] == "1",
            alpn: params["alpn"] ?? "",
            fingerprint: params["fp"] ?? ""
        )
    }

    // MARK: - Hysteria2

    /// hysteria2://password@host:port?params#name
    /// hy2://password@host:port?params#name
    private static func parseHysteria2(_ link: String) -> ServerConfig? {
        var uri = link
        uri = uri.replacingOccurrences(of: "hysteria2://", with: "")
        uri = uri.replacingOccurrences(of: "hy2://", with: "")

        guard let components = URLComponents(string: "https://\(uri)") else { return nil }
        let params = queryParams(from: components)

        guard let host = components.host,
              let port = components.port else { return nil }
        let password = components.user?.removingPercentEncoding ?? ""
        let name = components.fragment?.removingPercentEncoding ?? "\(host):\(port)"

        return ServerConfig(
            name: name,
            address: host,
            port: port,
            protocolType: .hysteria2,
            password: password,
            tlsEnabled: true,
            sni: params["sni"] ?? host,
            allowInsecure: params["insecure"] == "1",
            upMbps: Int(params["up"] ?? "100") ?? 100,
            downMbps: Int(params["down"] ?? "100") ?? 100,
            obfsType: params["obfs"] ?? "",
            obfsPassword: params["obfs-password"] ?? ""
        )
    }

    // MARK: - Helpers

    private static func parseHostPort(_ str: String) -> (String, Int)? {
        let parts = str.split(separator: ":", maxSplits: 1)
        guard parts.count == 2,
              let port = Int(parts[1]) else { return nil }
        return (String(parts[0]), port)
    }

    private static func base64Decode(_ str: String) -> String? {
        var base64 = str
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")

        // Pad base64
        let remainder = base64.count % 4
        if remainder > 0 {
            base64 += String(repeating: "=", count: 4 - remainder)
        }

        guard let data = Data(base64Encoded: base64) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private static func queryParams(from components: URLComponents) -> [String: String] {
        var params: [String: String] = [:]
        components.queryItems?.forEach { item in
            params[item.name] = item.value
        }
        return params
    }

    // MARK: - Generate Share Link

    static func generateLink(for server: ServerConfig) -> String {
        switch server.protocolType {
        case .shadowsocks:
            return generateSSLink(server)
        case .vmess:
            return generateVMessLink(server)
        case .vless:
            return generateVLESSLink(server)
        case .trojan:
            return generateTrojanLink(server)
        case .hysteria2:
            return generateHysteria2Link(server)
        }
    }

    private static func generateSSLink(_ server: ServerConfig) -> String {
        let userInfo = "\(server.method):\(server.password)"
        let encoded = Data(userInfo.utf8).base64EncodedString()
            .replacingOccurrences(of: "=", with: "")
        let name = server.name.addingPercentEncoding(withAllowedCharacters: .urlFragmentAllowed) ?? ""
        return "ss://\(encoded)@\(server.address):\(server.port)#\(name)"
    }

    private static func generateVMessLink(_ server: ServerConfig) -> String {
        let json: [String: Any] = [
            "v": "2",
            "ps": server.name,
            "add": server.address,
            "port": server.port,
            "id": server.uuid,
            "aid": server.alterId,
            "scy": server.security,
            "net": server.transportType.singBoxType,
            "type": "none",
            "host": server.transportHost,
            "path": server.transportPath,
            "tls": server.tlsEnabled ? "tls" : "",
            "sni": server.sni
        ]

        guard let data = try? JSONSerialization.data(withJSONObject: json),
              let jsonStr = String(data: data, encoding: .utf8) else {
            return ""
        }
        return "vmess://\(Data(jsonStr.utf8).base64EncodedString())"
    }

    private static func generateVLESSLink(_ server: ServerConfig) -> String {
        var params = "type=\(server.transportType.singBoxType)"
        if server.tlsEnabled {
            params += "&security=\(server.realityEnabled ? "reality" : "tls")"
        }
        if !server.sni.isEmpty { params += "&sni=\(server.sni)" }
        if !server.flow.isEmpty { params += "&flow=\(server.flow)" }
        if !server.fingerprint.isEmpty { params += "&fp=\(server.fingerprint)" }
        if server.realityEnabled {
            params += "&pbk=\(server.realityPublicKey)&sid=\(server.realityShortId)"
        }
        let name = server.name.addingPercentEncoding(withAllowedCharacters: .urlFragmentAllowed) ?? ""
        return "vless://\(server.uuid)@\(server.address):\(server.port)?\(params)#\(name)"
    }

    private static func generateTrojanLink(_ server: ServerConfig) -> String {
        var params = "type=\(server.transportType.singBoxType)"
        if !server.sni.isEmpty { params += "&sni=\(server.sni)" }
        let name = server.name.addingPercentEncoding(withAllowedCharacters: .urlFragmentAllowed) ?? ""
        return "trojan://\(server.password)@\(server.address):\(server.port)?\(params)#\(name)"
    }

    private static func generateHysteria2Link(_ server: ServerConfig) -> String {
        var params = ""
        if !server.sni.isEmpty { params += "sni=\(server.sni)" }
        if !server.obfsType.isEmpty { params += "&obfs=\(server.obfsType)&obfs-password=\(server.obfsPassword)" }
        let name = server.name.addingPercentEncoding(withAllowedCharacters: .urlFragmentAllowed) ?? ""
        return "hy2://\(server.password)@\(server.address):\(server.port)?\(params)#\(name)"
    }
}
