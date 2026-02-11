import SwiftUI

struct ContentView: View {
    @State private var selectedTab: Tab = .home

    enum Tab: String, CaseIterable {
        case home = "Home"
        case servers = "Servers"
        case rules = "Rules"
        case settings = "Settings"

        var icon: String {
            switch self {
            case .home: return "bolt.shield.fill"
            case .servers: return "server.rack"
            case .rules: return "arrow.triangle.branch"
            case .settings: return "gearshape.fill"
            }
        }
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView()
                .tabItem {
                    Label(Tab.home.rawValue, systemImage: Tab.home.icon)
                }
                .tag(Tab.home)

            ServerListView()
                .tabItem {
                    Label(Tab.servers.rawValue, systemImage: Tab.servers.icon)
                }
                .tag(Tab.servers)

            RulesView()
                .tabItem {
                    Label(Tab.rules.rawValue, systemImage: Tab.rules.icon)
                }
                .tag(Tab.rules)

            SettingsView()
                .tabItem {
                    Label(Tab.settings.rawValue, systemImage: Tab.settings.icon)
                }
                .tag(Tab.settings)
        }
        .tint(.blue)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [
            ServerConfig.self,
            Subscription.self,
            RoutingRule.self,
            DNSProfile.self,
            TrafficRecord.self
        ], inMemory: true)
}
