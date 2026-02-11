import Foundation

enum AppConstants {
    static let appGroupID = "group.com.shadowclient.app"
    static let tunnelBundleID = "com.shadowclient.app.PacketTunnel"
    static let appBundleID = "com.shadowclient.app"

    // App Group shared file paths
    static var sharedContainerURL: URL {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID)!
    }

    static var configFileURL: URL {
        sharedContainerURL.appendingPathComponent("config.json")
    }

    static var activeServerFileURL: URL {
        sharedContainerURL.appendingPathComponent("active_server.json")
    }

    static var trafficDataFileURL: URL {
        sharedContainerURL.appendingPathComponent("traffic_data.json")
    }

    // UserDefaults shared suite
    static var sharedDefaults: UserDefaults {
        UserDefaults(suiteName: appGroupID)!
    }

    // UserDefaults keys
    enum Keys {
        static let selectedServerID = "selected_server_id"
        static let globalMode = "global_mode"
        static let dnsServers = "dns_servers"
        static let onDemandEnabled = "on_demand_enabled"
        static let bypassLAN = "bypass_lan"
        static let ipv6Enabled = "ipv6_enabled"
    }

    // Routing modes
    enum RoutingMode: String, CaseIterable, Codable {
        case global = "Global Proxy"
        case rule = "Rule Mode"
        case direct = "Direct Mode"
    }
}
