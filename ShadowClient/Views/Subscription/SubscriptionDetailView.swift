import SwiftUI
import SwiftData

struct SubscriptionDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let subscription: Subscription?

    @State private var name = ""
    @State private var url = ""
    @State private var autoUpdate = true
    @State private var updateInterval = 24
    @State private var isUpdating = false
    @State private var errorMessage: String?

    private var isEditing: Bool { subscription != nil }

    var body: some View {
        Form {
            Section("Subscription Info") {
                TextField("Name", text: $name)
                TextField("Subscription URL", text: $url)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
            }

            Section("Auto Update") {
                Toggle("Auto Update", isOn: $autoUpdate)

                if autoUpdate {
                    Picker("Update Interval", selection: $updateInterval) {
                        Text("1 Hour").tag(1)
                        Text("6 Hours").tag(6)
                        Text("12 Hours").tag(12)
                        Text("24 Hours").tag(24)
                        Text("48 Hours").tag(48)
                        Text("72 Hours").tag(72)
                    }
                }
            }

            if let sub = subscription {
                Section("Info") {
                    HStack {
                        Text("Server Count")
                        Spacer()
                        Text("\(sub.serverCount)")
                            .foregroundStyle(.secondary)
                    }

                    if let lastUpdated = sub.lastUpdated {
                        HStack {
                            Text("Last Updated")
                            Spacer()
                            Text(lastUpdated.formatted())
                                .foregroundStyle(.secondary)
                        }
                    }

                    // Usage info
                    if !sub.userInfo.isEmpty {
                        let info = SubscriptionUserInfo.parse(from: sub.userInfo)
                        if info.total > 0 {
                            HStack {
                                Text("Used Traffic")
                                Spacer()
                                Text("\(info.usedBytes.formattedBytes) / \(info.total.formattedBytes)")
                                    .foregroundStyle(.secondary)
                            }

                            ProgressView(value: info.usedPercentage)
                                .tint(info.usedPercentage > 0.8 ? .red : .blue)

                            if let expire = info.expire {
                                HStack {
                                    Text("Expiry Date")
                                    Spacer()
                                    Text(expire.formatted(date: .long, time: .omitted))
                                        .foregroundStyle(info.isExpired ? .red : .secondary)
                                }
                            }
                        }
                    }
                }

                Section {
                    Button {
                        Task { await updateNow() }
                    } label: {
                        HStack {
                            Text("Update Now")
                            Spacer()
                            if isUpdating {
                                ProgressView()
                            }
                        }
                    }
                    .disabled(isUpdating)
                }
            }

            if let error = errorMessage {
                Section {
                    Text(error)
                        .foregroundStyle(.red)
                        .font(.caption)
                }
            }
        }
        .navigationTitle(isEditing ? "Edit Subscription" : "Add Subscription")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
                    .disabled(url.isEmpty)
            }
        }
        .onAppear { loadData() }
    }

    private func loadData() {
        guard let sub = subscription else { return }
        name = sub.name
        url = sub.url
        autoUpdate = sub.autoUpdate
        updateInterval = sub.updateInterval
    }

    private func save() {
        let target = subscription ?? Subscription()
        target.name = name.isEmpty ? "Subscription" : name
        target.url = url
        target.autoUpdate = autoUpdate
        target.updateInterval = updateInterval

        if subscription == nil {
            modelContext.insert(target)
        }
        try? modelContext.save()

        // Auto-update on first save
        if subscription == nil {
            Task { await updateSubscription(target) }
        }

        dismiss()
    }

    private func updateNow() async {
        guard let sub = subscription else { return }
        await updateSubscription(sub)
    }

    private func updateSubscription(_ sub: Subscription) async {
        isUpdating = true
        errorMessage = nil
        defer { isUpdating = false }

        do {
            let servers = try await SubscriptionFetcher.fetch(url: sub.url, subscriptionId: sub.id)

            // Delete old servers from this subscription
            let subId = sub.id
            let descriptor = FetchDescriptor<ServerConfig>(
                predicate: #Predicate<ServerConfig> { server in
                    server.subscriptionId == subId
                }
            )
            if let oldServers = try? modelContext.fetch(descriptor) {
                for server in oldServers {
                    modelContext.delete(server)
                }
            }

            for server in servers {
                modelContext.insert(server)
            }

            sub.serverCount = servers.count
            sub.lastUpdated = Date()
            try? modelContext.save()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    NavigationStack {
        SubscriptionDetailView(subscription: nil)
    }
    .modelContainer(for: [Subscription.self, ServerConfig.self], inMemory: true)
}
