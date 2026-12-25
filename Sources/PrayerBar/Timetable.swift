import SwiftUI
import UniformTypeIdentifiers

struct TimetableRow: Identifiable {
    let day: Int
    let cells: [String]
    var id: Int { day }
}

struct TimetableView: View {
    let model: AppModel
    @Environment(\.dismiss) private var dismiss
    private let names = ["Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"]
    private let calendar = Calendar(identifier: .gregorian)

    private var month: DateComponents { calendar.dateComponents([.year, .month], from: model.selectedDate) }

    private var rows: [TimetableRow] {
        let count = calendar.range(of: .day, in: .month, for: model.selectedDate)?.count ?? 30
        return (1...count).map { day in
            var c = month
            c.day = day
            guard let t = model.prayers(c) else { return TimetableRow(day: day, cells: Array(repeating: "-", count: 6)) }
            return TimetableRow(day: day, cells: [t.fajr, t.sunrise, t.dhuhr, t.asr, t.maghrib, t.isha].map { model.time($0) })
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            Text(model.selectedDate.formatted(Date.FormatStyle(locale: L.lang.locale).month(.wide).year()))
                .font(.system(.title2, design: .serif))
            Text(model.place.name).foregroundStyle(.secondary)
            Table(rows) {
                TableColumn(L.t("Day")) { Text(L.digits("\($0.day)")).monospacedDigit() }.width(40)
                TableColumn(L.t("Fajr")) { Text($0.cells[0]).monospacedDigit() }
                TableColumn(L.t("Sunrise")) { Text($0.cells[1]).monospacedDigit() }
                TableColumn(L.t("Dhuhr")) { Text($0.cells[2]).monospacedDigit() }
                TableColumn(L.t("Asr")) { Text($0.cells[3]).monospacedDigit() }
                TableColumn(L.t("Maghrib")) { Text($0.cells[4]).monospacedDigit() }
                TableColumn(L.t("Isha")) { Text($0.cells[5]).monospacedDigit() }
            }
            HStack {
                Button(L.t("Export CSV…")) { export() }
                Spacer()
                Button(L.t("Done")) { dismiss() }.keyboardShortcut(.defaultAction)
            }
        }
        .padding(16)
        .frame(width: 580, height: 580)
    }

    private func export() {
        let (year, mon) = (month.year ?? 0, month.month ?? 0)
        let panel = NSSavePanel()
        panel.nameFieldStringValue = String(format: "prayer-times-%04d-%02d.csv", year, mon)
        panel.allowedContentTypes = [.commaSeparatedText]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let lines = rows.map { String(format: "%04d-%02d-%02d,", year, mon, $0.day) + $0.cells.joined(separator: ",") }
        let csv = (["Date," + names.joined(separator: ",")] + lines).joined(separator: "\n") + "\n"
        try? csv.write(to: url, atomically: true, encoding: .utf8)
    }
}
