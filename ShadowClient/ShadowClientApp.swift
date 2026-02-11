import SwiftUI
import SwiftData

@main
struct ShadowClientApp: App {
    let modelContainer: ModelContainer

    init() {
        do {
            let schema = Schema([
                ServerConfig.self,
                Subscription.self,
                RoutingRule.self,
                DNSProfile.self,
                TrafficRecord.self
            ])
            let modelConfiguration = ModelConfiguration(
                schema: schema,
                isStoredInMemoryOnly: false
            )
            modelContainer = try ModelContainer(
                for: schema,
                configurations: [modelConfiguration]
            )
        } catch {
            fatalError("Could not initialize ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(modelContainer)
    }
}
