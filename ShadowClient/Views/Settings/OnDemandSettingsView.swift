import SwiftUI
import NetworkExtension

struct OnDemandSettingsView: View {
    @State private var vpnManager = VPNManager.shared
    @State private var onDemandEnabled = false
    @State private var connectOnWiFi = true
    @State private var connectOnCellular = true
    @State private var disconnectOnWiFi = false
    @State private var trustedWiFiNetworks: [String] = []
    @State private var newNetwork = ""
    @State private var showAddNetwork = false

    var body: some View {
        List {
            Section {
                Toggle("Enable On Demand", isOn: $onDemandEnabled)
            } footer: {
                Text("When enabled, VPN will auto-connect or disconnect based on the following rules")
            }

            if onDemandEnabled {
                Section("Auto Connect") {
                    Toggle("Wi-Fi Network", isOn: $connectOnWiFi)
                    Toggle("Cellular Data", isOn: $connectOnCellular)
                }

                Section("Trusted Wi-Fi Networks") {
                    Text("VPN will auto-disconnect on these Wi-Fi networks")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    ForEach(trustedWiFiNetworks, id: \.self) { network in
                        HStack {
                            Image(systemName: "wifi")
                                .foregroundStyle(.blue)
                            Text(network)
                            Spacer()
                        }
                    }
                    .onDelete { indices in
                        trustedWiFiNetworks.remove(atOffsets: indices)
                    }

                    Button {
                        showAddNetwork = true
                    } label: {
                        Label("Add Network", systemImage: "plus.circle")
                    }
                }
            }
        }
        .navigationTitle("On Demand")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Add Trusted Network", isPresented: $showAddNetwork) {
            TextField("Wi-Fi Name (SSID)", text: $newNetwork)
            Button("Add") {
                if !newNetwork.isEmpty {
                    trustedWiFiNetworks.append(newNetwork)
                    newNetwork = ""
                }
            }
            Button("Cancel", role: .cancel) {
                newNetwork = ""
            }
        }
        .onChange(of: onDemandEnabled) { _, newValue in
            AppConstants.sharedDefaults.set(newValue, forKey: AppConstants.Keys.onDemandEnabled)
            vpnManager.configureOnDemand(
                enabled: newValue,
                connectOnWiFi: connectOnWiFi,
                connectOnCellular: connectOnCellular
            )
        }
        .onChange(of: connectOnWiFi) { _, _ in
            vpnManager.configureOnDemand(
                enabled: onDemandEnabled,
                connectOnWiFi: connectOnWiFi,
                connectOnCellular: connectOnCellular
            )
        }
        .onChange(of: connectOnCellular) { _, _ in
            vpnManager.configureOnDemand(
                enabled: onDemandEnabled,
                connectOnWiFi: connectOnWiFi,
                connectOnCellular: connectOnCellular
            )
        }
        .onAppear {
            onDemandEnabled = AppConstants.sharedDefaults.bool(forKey: AppConstants.Keys.onDemandEnabled)
        }
    }
}

#Preview {
    NavigationStack {
        OnDemandSettingsView()
    }
}
