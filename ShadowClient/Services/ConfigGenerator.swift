import Foundation

enum ConfigGenerator {

    /// Generate a complete sing-box configuration for the given server
    static func generate(
        for server: ServerConfig,
        routingMode: AppConstants.RoutingMode = .rule,
        dnsServers: [String] = ["https://dns.google/dns-query"],
        chinaDnsServers: [String] = ["https://dns.alidns.com/dns-query"],
        bypassLAN: Bool = true,
        ipv6: Bool = false,
        rules: [RoutingRule] = []
    ) -> SingBoxConfig {
        var config = SingBoxConfig(
            log: LogConfig(level: "info", timestamp: true),
            inbounds: [tunInbound(ipv6: ipv6)],
            outbounds: buildOutbounds(server: server, routingMode: routingMode)
        )

        // DNS
        config.dns = buildDNS(
            remote: dnsServers,
            local: chinaDnsServers,
            routingMode: routingMode
        )

        // Route
        config.route = buildRoute(
            routingMode: routingMode,
            bypassLAN: bypassLAN,
            customRules: rules
        )

        // Experimental - Clash API for traffic monitoring
        config.experimental = ExperimentalConfig(
            clash_api: ClashAPIConfig(
                external_controller: "127.0.0.1:9090",
                store_selected: true
            )
        )

        return config
    }

    // MARK: - TUN Inbound

    private static func tunInbound(ipv6: Bool) -> InboundConfig {
        var inbound = InboundConfig(type: "tun", tag: "tun-in")
        inbound.interface_name = "utun0"
        inbound.inet4_address = "172.19.0.1/30"
        if ipv6 {
            inbound.inet6_address = "fdfe:dcba:9876::1/126"
        }
        inbound.mtu = 9000
        inbound.auto_route = true
        inbound.strict_route = true
        inbound.stack = "system"
        inbound.sniff = true
        inbound.sniff_override_destination = true
        return inbound
    }

    // MARK: - Outbounds

    private static func buildOutbounds(server: ServerConfig, routingMode: AppConstants.RoutingMode) -> [OutboundConfig] {
        var outbounds: [OutboundConfig] = []

        // Proxy outbound
        let proxyOutbound = buildProxyOutbound(server: server)
        outbounds.append(proxyOutbound)

        // Direct outbound
        outbounds.append(OutboundConfig(type: "direct", tag: "direct"))

        // Block outbound
        outbounds.append(OutboundConfig(type: "block", tag: "block"))

        // DNS outbound
        outbounds.append(OutboundConfig(type: "dns", tag: "dns-out"))

        return outbounds
    }

    private static func buildProxyOutbound(server: ServerConfig) -> OutboundConfig {
        var outbound = OutboundConfig(
            type: server.protocolType.singBoxType,
            tag: "proxy"
        )

        outbound.server = server.address
        outbound.server_port = server.port

        switch server.protocolType {
        case .shadowsocks:
            outbound.method = server.method
            outbound.password = server.password

        case .vmess:
            outbound.uuid = server.uuid
            outbound.alter_id = server.alterId
            outbound.security = server.security

        case .vless:
            outbound.uuid = server.uuid
            if !server.flow.isEmpty {
                outbound.flow = server.flow
            }

        case .trojan:
            outbound.password = server.password

        case .hysteria2:
            outbound.password = server.password
            outbound.up_mbps = server.upMbps
            outbound.down_mbps = server.downMbps
            if !server.obfsType.isEmpty {
                outbound.obfs = ObfsConfig(
                    type: server.obfsType,
                    password: server.obfsPassword
                )
            }
        }

        // Transport
        if server.transportType != .tcp {
            var transport = TransportConfig(type: server.transportType.singBoxType)
            if !server.transportPath.isEmpty {
                transport.path = server.transportPath
            }
            if !server.transportHost.isEmpty {
                transport.host = server.transportHost
            }
            if !server.serviceName.isEmpty {
                transport.service_name = server.serviceName
            }
            outbound.transport = transport
        }

        // TLS
        if server.tlsEnabled {
            var tls = TLSConfig(enabled: true)
            if !server.sni.isEmpty {
                tls.server_name = server.sni
            }
            tls.insecure = server.allowInsecure
            if !server.alpn.isEmpty {
                tls.alpn = server.alpn.split(separator: ",").map(String.init)
            }

            // Reality
            if server.realityEnabled {
                tls.reality = RealityConfig(
                    enabled: true,
                    public_key: server.realityPublicKey,
                    short_id: server.realityShortId
                )
            }

            outbound.tls = tls
        }

        return outbound
    }

    // MARK: - DNS

    private static func buildDNS(
        remote: [String],
        local: [String],
        routingMode: AppConstants.RoutingMode
    ) -> DNSSingBoxConfig {
        var dns = DNSSingBoxConfig()

        var servers: [DNSServerConfig] = []

        // Remote DNS (via proxy)
        for (index, addr) in remote.enumerated() {
            servers.append(DNSServerConfig(
                tag: index == 0 ? "remote" : "remote-\(index)",
                address: addr,
                detour: "proxy"
            ))
        }

        // Local DNS (direct)
        for (index, addr) in local.enumerated() {
            servers.append(DNSServerConfig(
                tag: index == 0 ? "local" : "local-\(index)",
                address: addr,
                detour: "direct"
            ))
        }

        // Block DNS
        servers.append(DNSServerConfig(tag: "block", address: "rcode://success"))

        dns.servers = servers

        // DNS rules (only in rule mode)
        if routingMode == .rule {
            dns.rules = [
                DNSRuleConfig(geosite: ["cn"], server: "local"),
                DNSRuleConfig(geosite: ["category-ads-all"], server: "block", disable_cache: true)
            ]
        }

        dns.strategy = "prefer_ipv4"

        return dns
    }

    // MARK: - Route

    private static func buildRoute(
        routingMode: AppConstants.RoutingMode,
        bypassLAN: Bool,
        customRules: [RoutingRule]
    ) -> RouteConfig {
        var route = RouteConfig()
        route.auto_detect_interface = true

        var rules: [RouteRuleConfig] = []

        // DNS hijack
        rules.append(RouteRuleConfig(
            port: [53],
            outbound: "dns-out"
        ))

        switch routingMode {
        case .global:
            // Everything goes through proxy
            route.final = "proxy"

        case .direct:
            // Everything goes direct
            route.final = "direct"

        case .rule:
            // LAN bypass
            if bypassLAN {
                rules.append(RouteRuleConfig(
                    geoip: ["private"],
                    outbound: "direct"
                ))
            }

            // Ad blocking
            rules.append(RouteRuleConfig(
                geosite: ["category-ads-all"],
                outbound: "block"
            ))

            // China direct
            rules.append(RouteRuleConfig(
                geosite: ["cn"],
                outbound: "direct"
            ))
            rules.append(RouteRuleConfig(
                geoip: ["cn"],
                outbound: "direct"
            ))

            // Custom rules
            for customRule in customRules where customRule.isEnabled {
                let routeRule = convertToRouteRule(customRule)
                rules.append(routeRule)
            }

            route.final = "proxy"
        }

        route.rules = rules
        return route
    }

    private static func convertToRouteRule(_ rule: RoutingRule) -> RouteRuleConfig {
        var routeRule = RouteRuleConfig(outbound: rule.outbound.singBoxTag)

        let patterns = rule.matchPattern.split(separator: ",").map {
            $0.trimmingCharacters(in: .whitespaces)
        }

        switch rule.ruleType {
        case .domain:
            routeRule.domain = patterns
        case .domainSuffix:
            routeRule.domain_suffix = patterns
        case .domainKeyword:
            routeRule.domain_keyword = patterns
        case .ipCidr:
            routeRule.ip_cidr = patterns
        case .geosite:
            routeRule.geosite = patterns
        case .geoip:
            routeRule.geoip = patterns
        case .port:
            routeRule.port = patterns.compactMap { Int($0) }
        }

        return routeRule
    }

    // MARK: - Serialization

    static func generateJSON(for server: ServerConfig, rules: [RoutingRule] = []) throws -> String {
        let config = generate(for: server, rules: rules)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(config)
        return String(data: data, encoding: .utf8) ?? "{}"
    }

    static func saveConfig(for server: ServerConfig, rules: [RoutingRule] = []) throws {
        let json = try generateJSON(for: server, rules: rules)
        try json.write(to: AppConstants.configFileURL, atomically: true, encoding: .utf8)
    }
}
