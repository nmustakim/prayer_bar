import SwiftUI
import UniformTypeIdentifiers

func pickJSON<T: Decodable>() -> T? {
    let panel = NSOpenPanel()
    panel.allowedContentTypes = [.json]
    guard panel.runModal() == .OK, let url = panel.url, let data = try? Data(contentsOf: url) else { return nil }
    return try? JSONDecoder().decode(T.self, from: data)
}

struct RamadanView: View {
    let model: AppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var prefs = Prefs.shared
        let today = Tracker.key(model.today)
        let hijri = model.hijriNow
        let inRamadan = hijri.month == 9
        let start = Tracker.key(model.shift(model.today, by: 1 - (hijri.day ?? 1)))
        let dhikr = prefs.counts.filter { $0.key.hasPrefix(today) }.values.reduce(0, +)
        VStack(alignment: .leading, spacing: 12) {
            Text(L.t("Ramadan")).font(.system(.largeTitle, design: .serif))
            RamadanBanner(model: model)
            ForEach(model.upcomingEvents.filter { $0.name == "Eid al-Fitr" || (!inRamadan && $0.name == "Ramadan begins") }) { e in
                let days = model.gregorian(model.zone).dateComponents([.day], from: model.now, to: e.date).day ?? 0
                Text("\(L.t(e.name)): \(L.t("in %d days", max(0, days)))")
            }
            TimesList(model: model, compact: true)
            if inRamadan {
                Toggle(L.t("Fasted today"), isOn: Binding(
                    get: { prefs.fasted.contains(today) },
                    set: { if $0 { prefs.fasted.insert(today) } else { prefs.fasted.remove(today) } }))
                Text(L.t("Fasts logged: %d", prefs.fasted.filter { $0 >= start && $0 <= today }.count))
            }
            ProgressView(value: Double(min(prefs.read[today, default: 0], prefs.goal)), total: Double(prefs.goal)) {
                Text(L.t("Ayahs today: %d / %d", prefs.read[today, default: 0], prefs.goal))
            }
            Stepper(L.t("Daily goal: %d ayahs", prefs.goal), value: $prefs.goal, in: 1...600)
            Text(L.t("Dhikr today: %d", dhikr))
            Button(L.t("Done")) { dismiss() }.keyboardShortcut(.defaultAction)
        }
        .padding(20)
        .frame(width: 380)
    }
}
