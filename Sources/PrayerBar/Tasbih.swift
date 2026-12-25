import SwiftUI

struct Dhikr: Codable, Hashable {
    var text: String
    var group: String
    var transliteration: String?
    var translation: String?
    var count: Int?
    var source: String?
}

struct TasbihView: View {
    let model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var phrase = "سبحان الله"
    @AppStorage("target") private var target = 33

    @State private var group = "General"
    @State private var draft = ""

    private var key: String { "\(Tracker.key(model.today))|\(group)|\(phrase)" }
    private var phrases: [String] {
        (group == "General" ? ["سبحان الله", "الحمد لله", "الله أكبر"] : [])
            + Prefs.shared.dhikr.filter { $0.group == group }.map(\.text)
    }

    var body: some View {
        let count = Prefs.shared.counts[key, default: 0]
        VStack(spacing: 16) {
            Picker(L.t("Tasbih"), selection: $group) {
                ForEach(["Morning", "Evening", "General"], id: \.self) { Text(L.t($0)).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .onChange(of: group) { phrase = phrases.first ?? "" }
            Picker(L.t("Tasbih"), selection: $phrase) {
                ForEach(phrases, id: \.self) { Text($0).tag($0) }
            }
            .labelsHidden()
            if let item = Prefs.shared.dhikr.first(where: { $0.text == phrase && $0.group == group }) {
                ForEach([item.transliteration, item.translation, item.source].compactMap { $0 }, id: \.self) {
                    Text($0).font(.caption).multilineTextAlignment(.center)
                }
            }
            Button(L.t("Import Adhkar…")) {
                if let items: [Dhikr] = pickJSON() {
                    Prefs.shared.dhikr += items.filter { !Prefs.shared.dhikr.contains($0) }
                }
            }
            HStack {
                TextField(L.t("Your own dhikr"), text: $draft)
                Button(L.t("Add")) {
                    let item = Dhikr(text: draft, group: group)
                    if !phrases.contains(draft) { Prefs.shared.dhikr.append(item) }
                    phrase = draft
                    draft = ""
                }
                .disabled(draft.isEmpty)
                Button(L.t("Delete")) {
                    Prefs.shared.dhikr.removeAll { $0.text == phrase && $0.group == group }
                    phrase = phrases.first ?? ""
                }
                .disabled(!Prefs.shared.dhikr.contains { $0.text == phrase && $0.group == group })
            }
            .onChange(of: phrase) {
                if let n = Prefs.shared.dhikr.first(where: { $0.text == phrase && $0.group == group })?.count, n > 0 { target = n }
            }
            Button {
                Prefs.shared.counts[key, default: 0] += 1
                let done = (count + 1) % target == 0
                NSHapticFeedbackManager.defaultPerformer.perform(done ? .levelChange : .generic, performanceTime: .now)
            } label: {
                ZStack {
                    Circle().stroke(Color.primary.opacity(0.1), lineWidth: 10)
                    Circle().trim(from: 0, to: count > 0 && count % target == 0 ? 1 : Double(count % target) / Double(target))
                        .stroke(Color(hex: 0xC9A227), style: StrokeStyle(lineWidth: 10, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text(L.digits("\(count)"))
                        .font(.system(size: 52, weight: .light, design: .rounded))
                        .contentTransition(.numericText())
                }
                .frame(width: 180, height: 180)
                .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .disabled(phrase.isEmpty)
            .keyboardShortcut(.space, modifiers: [])
            .accessibilityLabel("\(L.t("Count")): \(count)")
            Stepper(L.t("Target: %d", target), value: $target, in: 1...1000)
            HStack {
                Button(L.t("Undo")) { Prefs.shared.counts[key] = max(0, count - 1) }
                Button(L.t("Reset")) { Prefs.shared.counts[key] = 0 }
                Spacer()
                Button(L.t("Done")) { dismiss() }.keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 340)
    }
}
