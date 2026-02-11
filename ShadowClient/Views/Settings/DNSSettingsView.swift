import SwiftUI
import SwiftData

struct DNSSettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [DNSProfile]

    @State private var remoteServer = "https://dns.google/dns-query"
    @State private var localServer = "https://dns.alidns.com/dns-query"
    @State private var showPresets = false

    private var activeProfile: DNSProfile? {
        profiles.first { $0.isActive }
    }

    var body: some View {
        List {
            // Current DNS
            Section("Remote DNS") {
                TextField("DNS Server Address", text: $remoteServer)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                ForEach(PresetDNS.global, id: \.address) { dns in
                    Button {
                        remoteServer = dns.address
                    } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(dns.name)
                                    .font(.subheadline)
                                Text(dns.address)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if remoteServer == dns.address {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(.blue)
                            }
                        }
                    }
                    .tint(.primary)
                }
            }

            Section("Local DNS (Domestic)") {
                TextField("DNS Server Address", text: $localServer)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                ForEach(PresetDNS.china, id: \.address) { dns in
                    Button {
                        localServer = dns.address
                    } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(dns.name)
                                    .font(.subheadline)
                                Text(dns.address)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if localServer == dns.address {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(.blue)
                            }
                        }
                    }
                    .tint(.primary)
                }
            }

            Section {
                Button("Save Settings") {
                    saveSettings()
                }
            }
        }
        .navigationTitle("DNS Settings")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if let profile = activeProfile {
                remoteServer = profile.servers.first ?? ""
                localServer = profile.chinaServers.first ?? ""
            }
        }
    }

    private func saveSettings() {
        if let profile = activeProfile {
            profile.servers = [remoteServer]
            profile.chinaServers = [localServer]
        } else {
            let profile = DNSProfile(
                servers: [remoteServer],
                chinaServers: [localServer]
            )
            modelContext.insert(profile)
        }
        try? modelContext.save()
    }
}

#Preview {
    NavigationStack {
        DNSSettingsView()
    }
    .modelContainer(for: DNSProfile.self, inMemory: true)
}
