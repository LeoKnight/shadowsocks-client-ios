import SwiftUI

struct SettingsView: View {
    @State private var routingMode: AppConstants.RoutingMode = .rule
    @State private var bypassLAN = true
    @State private var ipv6Enabled = false
    @State private var showDNSSettings = false
    @State private var showOnDemandSettings = false
    @State private var showTrafficStats = false
    @State private var showAbout = false

    var body: some View {
        NavigationStack {
            List {
                // Connection section
                Section("Connection") {
                    Picker("Routing Mode", selection: $routingMode) {
                        ForEach(AppConstants.RoutingMode.allCases, id: \.self) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }

                    Toggle("Bypass LAN", isOn: $bypassLAN)

                    Toggle("IPv6", isOn: $ipv6Enabled)
                }

                // Network section
                Section("Network") {
                    NavigationLink {
                        DNSSettingsView()
                    } label: {
                        Label("DNS Settings", systemImage: "globe")
                    }

                    NavigationLink {
                        OnDemandSettingsView()
                    } label: {
                        Label("On Demand", systemImage: "wifi.exclamationmark")
                    }
                }

                // Statistics
                Section("Data") {
                    NavigationLink {
                        TrafficView()
                    } label: {
                        Label("Traffic Statistics", systemImage: "chart.bar.fill")
                    }

                    NavigationLink {
                        SpeedTestView()
                    } label: {
                        Label("Latency Test", systemImage: "speedometer")
                    }
                }

                // About section
                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0.0")
                            .foregroundStyle(.secondary)
                    }

                    HStack {
                        Text("sing-box Version")
                        Spacer()
                        Text("1.12.x")
                            .foregroundStyle(.secondary)
                    }

                    Link(destination: URL(string: "https://github.com")!) {
                        HStack {
                            Text("GitHub")
                            Spacer()
                            Image(systemName: "arrow.up.right.square")
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                // Danger zone
                Section {
                    Button("Reset All Settings", role: .destructive) {
                        resetSettings()
                    }
                }
            }
            .navigationTitle("Settings")
            .onChange(of: routingMode) { _, newValue in
                AppConstants.sharedDefaults.set(newValue.rawValue, forKey: AppConstants.Keys.globalMode)
            }
            .onChange(of: bypassLAN) { _, newValue in
                AppConstants.sharedDefaults.set(newValue, forKey: AppConstants.Keys.bypassLAN)
            }
            .onChange(of: ipv6Enabled) { _, newValue in
                AppConstants.sharedDefaults.set(newValue, forKey: AppConstants.Keys.ipv6Enabled)
            }
            .onAppear {
                loadSettings()
            }
        }
    }

    private func loadSettings() {
        let defaults = AppConstants.sharedDefaults
        if let modeString = defaults.string(forKey: AppConstants.Keys.globalMode),
           let mode = AppConstants.RoutingMode(rawValue: modeString) {
            routingMode = mode
        }
        bypassLAN = defaults.object(forKey: AppConstants.Keys.bypassLAN) as? Bool ?? true
        ipv6Enabled = defaults.bool(forKey: AppConstants.Keys.ipv6Enabled)
    }

    private func resetSettings() {
        let defaults = AppConstants.sharedDefaults
        defaults.removeObject(forKey: AppConstants.Keys.globalMode)
        defaults.removeObject(forKey: AppConstants.Keys.bypassLAN)
        defaults.removeObject(forKey: AppConstants.Keys.ipv6Enabled)
        defaults.removeObject(forKey: AppConstants.Keys.onDemandEnabled)
        loadSettings()
    }
}

#Preview {
    SettingsView()
}
