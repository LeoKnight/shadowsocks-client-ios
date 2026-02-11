import SwiftUI
import SwiftData

struct TrafficView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \TrafficRecord.date, order: .reverse) private var records: [TrafficRecord]
    @State private var traffic = RealtimeTraffic()
    @State private var selectedTimeRange: TimeRange = .today

    enum TimeRange: String, CaseIterable {
        case today = "Today"
        case week = "This Week"
        case month = "This Month"
        case all = "All"
    }

    var body: some View {
        List {
            // Real-time section
            Section("Real-time Traffic") {
                HStack(spacing: 24) {
                    VStack(spacing: 4) {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.green)
                        Text(traffic.uploadSpeedFormatted)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .monospacedDigit()
                        Text("Upload")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)

                    Divider()
                        .frame(height: 60)

                    VStack(spacing: 4) {
                        Image(systemName: "arrow.down.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.blue)
                        Text(traffic.downloadSpeedFormatted)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .monospacedDigit()
                        Text("Download")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(.vertical, 8)
            }

            // Total section
            Section("Total Traffic") {
                Picker("Time Range", selection: $selectedTimeRange) {
                    ForEach(TimeRange.allCases, id: \.self) { range in
                        Text(range.rawValue).tag(range)
                    }
                }
                .pickerStyle(.segmented)

                let filtered = filteredRecords
                let totalUp = filtered.reduce(Int64(0)) { $0 + $1.uploadBytes }
                let totalDown = filtered.reduce(Int64(0)) { $0 + $1.downloadBytes }

                HStack {
                    Text("Total Upload")
                    Spacer()
                    Text(totalUp.formattedBytes)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }

                HStack {
                    Text("Total Download")
                    Spacer()
                    Text(totalDown.formattedBytes)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }

                HStack {
                    Text("Total")
                    Spacer()
                    Text((totalUp + totalDown).formattedBytes)
                        .monospacedDigit()
                        .fontWeight(.medium)
                }
            }

            // History
            Section("History") {
                if filteredRecords.isEmpty {
                    Text("No records")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(filteredRecords) { record in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(record.date.formatted(date: .abbreviated, time: .shortened))
                                    .font(.subheadline)
                                Text("Duration: \(formatDuration(record.duration))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            VStack(alignment: .trailing, spacing: 2) {
                                HStack(spacing: 4) {
                                    Image(systemName: "arrow.up")
                                        .font(.caption2)
                                        .foregroundStyle(.green)
                                    Text(record.uploadBytes.formattedBytes)
                                        .font(.caption)
                                        .monospacedDigit()
                                }
                                HStack(spacing: 4) {
                                    Image(systemName: "arrow.down")
                                        .font(.caption2)
                                        .foregroundStyle(.blue)
                                    Text(record.downloadBytes.formattedBytes)
                                        .font(.caption)
                                        .monospacedDigit()
                                }
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Traffic Statistics")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Clear") {
                    clearRecords()
                }
            }
        }
    }

    private var filteredRecords: [TrafficRecord] {
        let calendar = Calendar.current
        let now = Date()

        return records.filter { record in
            switch selectedTimeRange {
            case .today:
                return calendar.isDateInToday(record.date)
            case .week:
                return calendar.isDate(record.date, equalTo: now, toGranularity: .weekOfYear)
            case .month:
                return calendar.isDate(record.date, equalTo: now, toGranularity: .month)
            case .all:
                return true
            }
        }
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let hours = Int(seconds) / 3600
        let minutes = (Int(seconds) % 3600) / 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes)m"
    }

    private func clearRecords() {
        for record in records {
            modelContext.delete(record)
        }
        try? modelContext.save()
    }
}

#Preview {
    NavigationStack {
        TrafficView()
    }
    .modelContainer(for: TrafficRecord.self, inMemory: true)
}
