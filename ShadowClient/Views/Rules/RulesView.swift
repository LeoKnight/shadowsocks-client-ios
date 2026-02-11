import SwiftUI
import SwiftData

struct RulesView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \RoutingRule.sortOrder) private var rules: [RoutingRule]
    @State private var showingAddRule = false
    @State private var selectedRule: RoutingRule?
    @State private var routingMode: AppConstants.RoutingMode = .rule

    var body: some View {
        NavigationStack {
            List {
                // Routing mode section
                Section("Routing Mode") {
                    Picker("Mode", selection: $routingMode) {
                        ForEach(AppConstants.RoutingMode.allCases, id: \.self) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: routingMode) { _, newValue in
                        AppConstants.sharedDefaults.set(newValue.rawValue, forKey: AppConstants.Keys.globalMode)
                    }
                }

                // Default rules
                Section("Default Rules") {
                    defaultRuleRow(name: "LAN Direct", type: "IP CIDR", pattern: "Private", outbound: .direct)
                    defaultRuleRow(name: "China Domains Direct", type: "GeoSite", pattern: "cn", outbound: .direct)
                    defaultRuleRow(name: "China IP Direct", type: "GeoIP", pattern: "cn", outbound: .direct)
                    defaultRuleRow(name: "Ad Blocking", type: "GeoSite", pattern: "category-ads-all", outbound: .block)
                }

                // User rules
                Section("Custom Rules") {
                    if rules.isEmpty {
                        Text("No custom rules")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(rules) { rule in
                            ruleRow(rule)
                                .swipeActions(edge: .trailing) {
                                    Button(role: .destructive) {
                                        modelContext.delete(rule)
                                        try? modelContext.save()
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }

                                    Button {
                                        selectedRule = rule
                                    } label: {
                                        Label("Edit", systemImage: "pencil")
                                    }
                                    .tint(.blue)
                                }
                        }
                        .onMove(perform: moveRules)
                    }
                }

                // Final outbound
                Section {
                    HStack {
                        Label("Final Outbound", systemImage: "arrow.right.circle")
                        Spacer()
                        Text("Proxy")
                            .foregroundStyle(.secondary)
                    }
                } footer: {
                    Text("Unmatched traffic will use the final outbound")
                }
            }
            .navigationTitle("Routing Rules")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAddRule = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddRule) {
                NavigationStack {
                    RuleEditorView(rule: nil)
                }
            }
            .sheet(item: $selectedRule) { rule in
                NavigationStack {
                    RuleEditorView(rule: rule)
                }
            }
        }
    }

    private func defaultRuleRow(name: String, type: String, pattern: String, outbound: RuleOutbound) -> some View {
        HStack {
            Image(systemName: outbound.iconName)
                .foregroundStyle(outboundColor(outbound))
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(.subheadline)
                Text("\(type): \(pattern)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(outbound.rawValue)
                .font(.caption)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(outboundColor(outbound).opacity(0.15), in: Capsule())
                .foregroundStyle(outboundColor(outbound))
        }
    }

    private func ruleRow(_ rule: RoutingRule) -> some View {
        HStack {
            Image(systemName: rule.outbound.iconName)
                .foregroundStyle(outboundColor(rule.outbound))
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(rule.name.isEmpty ? rule.matchPattern : rule.name)
                        .font(.subheadline)
                    if !rule.isEnabled {
                        Text("Disabled")
                            .font(.caption2)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(.quaternary, in: Capsule())
                    }
                }
                Text("\(rule.ruleType.rawValue): \(rule.matchPattern)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(rule.outbound.rawValue)
                .font(.caption)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(outboundColor(rule.outbound).opacity(0.15), in: Capsule())
                .foregroundStyle(outboundColor(rule.outbound))
        }
    }

    private func outboundColor(_ outbound: RuleOutbound) -> Color {
        switch outbound {
        case .proxy: return .blue
        case .direct: return .green
        case .block: return .red
        }
    }

    private func moveRules(from source: IndexSet, to destination: Int) {
        var mutableRules = rules
        mutableRules.move(fromOffsets: source, toOffset: destination)
        for (index, rule) in mutableRules.enumerated() {
            rule.sortOrder = index
        }
        try? modelContext.save()
    }
}

#Preview {
    RulesView()
        .modelContainer(for: RoutingRule.self, inMemory: true)
}
