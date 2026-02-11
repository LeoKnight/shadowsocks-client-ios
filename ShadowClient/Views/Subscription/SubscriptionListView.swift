import SwiftUI
import SwiftData

struct SubscriptionListView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Subscription.createdAt) private var subscriptions: [Subscription]
    @State private var showAddSubscription = false
    @State private var newSubName = ""
    @State private var newSubURL = ""
    @State private var isUpdating = false

    var body: some View {
        List {
            if subscriptions.isEmpty {
                ContentUnavailableView(
                    "No Subscriptions",
                    systemImage: "link.badge.plus",
                    description: Text("Add a subscription URL to import servers")
                )
            } else {
                ForEach(subscriptions) { sub in
                    subscriptionRow(sub)
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                deleteSub(sub)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                        .swipeActions(edge: .leading) {
                            Button {
                                Task { await updateSubscription(sub) }
                            } label: {
                                Label("Update", systemImage: "arrow.clockwise")
                            }
                            .tint(.blue)
                        }
                }
            }
        }
        .navigationTitle("Subscriptions")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showAddSubscription = true
                } label: {
                    Image(systemName: "plus")
                }
            }
            ToolbarItem(placement: .topBarLeading) {
                Button("Done") { dismiss() }
            }
        }
        .alert("Add Subscription", isPresented: $showAddSubscription) {
            TextField("Name", text: $newSubName)
            TextField("Subscription URL", text: $newSubURL)
                .textInputAutocapitalization(.never)
            Button("Add") { addSubscription() }
            Button("Cancel", role: .cancel) {
                newSubName = ""
                newSubURL = ""
            }
        } message: {
            Text("Enter subscription URL")
        }
        .overlay {
            if isUpdating {
                ProgressView("Updating...")
                    .padding()
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    private func subscriptionRow(_ sub: Subscription) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(sub.name.isEmpty ? "Unnamed Subscription" : sub.name)
                    .font(.subheadline)
                    .fontWeight(.medium)

                Spacer()

                Text("\(sub.serverCount) servers")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Text(sub.url)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)

            if let lastUpdated = sub.lastUpdated {
                Text("Last updated: \(lastUpdated.formatted(.relative(presentation: .named)))")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }

            // Usage info
            if !sub.userInfo.isEmpty {
                let info = SubscriptionUserInfo.parse(from: sub.userInfo)
                if info.total > 0 {
                    VStack(alignment: .leading, spacing: 4) {
                        ProgressView(value: info.usedPercentage)
                            .tint(info.usedPercentage > 0.8 ? .red : .blue)

                        HStack {
                            Text("Used: \(info.usedBytes.formattedBytes)")
                            Spacer()
                            Text("Total: \(info.total.formattedBytes)")
                        }
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func addSubscription() {
        guard !newSubURL.isEmpty else { return }
        let sub = Subscription(
            name: newSubName.isEmpty ? "Subscription" : newSubName,
            url: newSubURL
        )
        modelContext.insert(sub)
        try? modelContext.save()

        Task {
            await updateSubscription(sub)
        }

        newSubName = ""
        newSubURL = ""
    }

    private func deleteSub(_ sub: Subscription) {
        // Delete associated servers
        modelContext.delete(sub)
        try? modelContext.save()
    }

    private func updateSubscription(_ sub: Subscription) async {
        isUpdating = true
        defer { isUpdating = false }

        do {
            let servers = try await SubscriptionFetcher.fetch(url: sub.url, subscriptionId: sub.id)
            sub.serverCount = servers.count
            sub.lastUpdated = Date()

            for server in servers {
                modelContext.insert(server)
            }
            try? modelContext.save()
        } catch {
            print("Failed to update subscription: \(error)")
        }
    }
}

#Preview {
    NavigationStack {
        SubscriptionListView()
    }
    .modelContainer(for: [Subscription.self, ServerConfig.self], inMemory: true)
}
