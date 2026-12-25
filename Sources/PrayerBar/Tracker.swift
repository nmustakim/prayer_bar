import SwiftUI

enum Mark: String, Codable, CaseIterable {
    case prayed = "Prayed", missed = "Missed", excused = "Excused"
}

/// The user's own record. Nothing is ever marked automatically.
@Observable
final class Tracker {
    static let shared = Tracker()
    static let names = ["Fajr", "Dhuhr", "Asr", "Maghrib", "Isha"]

    var log: [String: [String: Mark]] = UserDefaults.standard.data(forKey: "tracker")
        .flatMap { try? JSONDecoder().decode([String: [String: Mark]].self, from: $0) } ?? [:] {
        didSet { UserDefaults.standard.set(try? JSONEncoder().encode(log), forKey: "tracker") }
    }

    static func key(_ d: DateComponents) -> String {
        String(format: "%04d-%02d-%02d", d.year ?? 0, d.month ?? 0, d.day ?? 0)
    }

    /// Share of non-excused prayers marked as prayed.
    func score(_ key: String) -> Double {
        let marks = log[key] ?? [:]
        let due = Self.names.count - marks.values.filter { $0 == .excused }.count
        return due == 0 ? 1 : Double(marks.values.filter { $0 == .prayed }.count) / Double(due)
    }
}

struct TrackerView: View {
    let model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var back = 0

    private func key(_ daysAgo: Int) -> String { Tracker.key(model.shift(model.today, by: -daysAgo)) }

    /// Average over the period, counting only days since the first record.
    private func average(_ days: Int) -> Int {
        let tracker = Tracker.shared
        guard let first = tracker.log.filter({ !$0.value.isEmpty }).keys.min() else { return 0 }
        let keys = (0..<days).map(key).filter { $0 >= first }
        return keys.isEmpty ? 0 : Int((keys.map(tracker.score).reduce(0, +) / Double(keys.count) * 100).rounded())
    }

    /// Consecutive complete days. An unfinished today does not break it.
    private var streak: Int {
        var day = Tracker.shared.score(key(0)) == 1 ? 0 : 1
        var count = 0
        while Tracker.shared.score(key(day)) == 1 { count += 1; day += 1 }
        return count
    }

    var body: some View {
        @Bindable var prefs = Prefs.shared
        let tracker = Tracker.shared
        let selected = key(back)
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(L.t("Prayer tracker")).font(.system(.title2, design: .serif))
                Spacer()
                Text(L.digits("\(selected)  \(Int((tracker.score(selected) * 100).rounded()))%")).monospacedDigit()
            }
            ForEach(Tracker.names, id: \.self) { name in
                HStack {
                    Text(L.t(name))
                    Spacer()
                    Picker(L.t(name), selection: Binding(
                        get: { tracker.log[selected]?[name] },
                        set: { tracker.log[selected, default: [:]][name] = $0 })) {
                        Text(L.t("Clear")).tag(Mark?.none)
                        ForEach(Mark.allCases.filter { $0 != .excused || prefs.excused || tracker.log[selected]?[name] == .excused }, id: \.self) {
                            Text(L.t($0.rawValue)).tag(Mark?.some($0))
                        }
                    }
                    .labelsHidden()
                    .frame(width: 150)
                }
            }
            // Last five weeks, oldest first. Click a day to edit it.
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 6) {
                ForEach((0..<35).reversed(), id: \.self) { ago in
                    Button { back = ago } label: {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color(hex: 0x3A89C9).opacity(0.12 + 0.88 * tracker.score(key(ago))))
                            .frame(height: 24)
                            .overlay { if ago == back { RoundedRectangle(cornerRadius: 6).stroke(Color(hex: 0xC9A227), lineWidth: 2) } }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(key(ago)), \(Int(tracker.score(key(ago)) * 100))%")
                }
            }
            HStack {
                Text(L.t("Last %d days: %d%%", 7, average(7)))
                Spacer()
                Text(L.t("Last %d days: %d%%", 30, average(30)))
            }
            if prefs.streak { Text(L.t("Streak: %d days", streak)) }
            Toggle(L.t("Show Excused"), isOn: $prefs.excused)
            Toggle(L.t("Show streak"), isOn: $prefs.streak)
            Button(L.t("Done")) { dismiss() }.keyboardShortcut(.defaultAction)
        }
        .padding(20)
        .frame(width: 380)
    }
}
