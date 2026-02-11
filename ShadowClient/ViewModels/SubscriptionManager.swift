import Foundation
import SwiftData
import Observation

@Observable
final class SubscriptionManager {
    var isUpdating = false
    var lastError: String?

    func updateAll(subscriptions: [Subscription], context: ModelContext) async {
        isUpdating = true
        defer { isUpdating = false }

        for sub in subscriptions where sub.isEnabled {
            await update(subscription: sub, context: context)
        }
    }

    func update(subscription: Subscription, context: ModelContext) async {
        do {
            let servers = try await SubscriptionFetcher.fetch(
                url: subscription.url,
                subscriptionId: subscription.id
            )

            // Delete old servers from this subscription
            let subId = subscription.id
            let descriptor = FetchDescriptor<ServerConfig>(
                predicate: #Predicate<ServerConfig> { server in
                    server.subscriptionId == subId
                }
            )

            if let oldServers = try? context.fetch(descriptor) {
                for server in oldServers {
                    context.delete(server)
                }
            }

            // Insert new servers
            for server in servers {
                context.insert(server)
            }

            subscription.serverCount = servers.count
            subscription.lastUpdated = Date()

            try? context.save()
        } catch {
            lastError = error.localizedDescription
            print("[SubscriptionManager] Update failed: \(error)")
        }
    }
}
