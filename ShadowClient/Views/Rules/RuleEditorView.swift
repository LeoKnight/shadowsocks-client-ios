import SwiftUI
import SwiftData

struct RuleEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let rule: RoutingRule?

    @State private var name = ""
    @State private var ruleType: RuleType = .domain
    @State private var matchPattern = ""
    @State private var outbound: RuleOutbound = .proxy
    @State private var isEnabled = true

    private var isEditing: Bool { rule != nil }

    var body: some View {
        Form {
            Section("Rule Info") {
                TextField("Name (optional)", text: $name)

                Picker("Match Type", selection: $ruleType) {
                    ForEach(RuleType.allCases) { type in
                        Text(type.rawValue).tag(type)
                    }
                }

                TextField(ruleType.placeholder, text: $matchPattern)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }

            Section("Outbound Policy") {
                Picker("Outbound", selection: $outbound) {
                    ForEach(RuleOutbound.allCases) { out in
                        Label(out.rawValue, systemImage: out.iconName).tag(out)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section {
                Toggle("Enable Rule", isOn: $isEnabled)
            }
        }
        .navigationTitle(isEditing ? "Edit Rule" : "Add Rule")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
                    .disabled(matchPattern.isEmpty)
            }
        }
        .onAppear { loadData() }
    }

    private func loadData() {
        guard let rule else { return }
        name = rule.name
        ruleType = rule.ruleType
        matchPattern = rule.matchPattern
        outbound = rule.outbound
        isEnabled = rule.isEnabled
    }

    private func save() {
        let target = rule ?? RoutingRule()
        target.name = name
        target.ruleType = ruleType
        target.matchPattern = matchPattern
        target.outbound = outbound
        target.isEnabled = isEnabled

        if rule == nil {
            modelContext.insert(target)
        }
        try? modelContext.save()
        dismiss()
    }
}

#Preview {
    NavigationStack {
        RuleEditorView(rule: nil)
    }
    .modelContainer(for: RoutingRule.self, inMemory: true)
}
