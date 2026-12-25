import SwiftUI

struct HijriCalendarView: View {
    let model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var offset = 0

    private let events = ["1-1": "Islamic New Year", "1-10": "Ashura", "9-1": "Ramadan begins",
                          "9-27": "Laylat al-Qadr", "10-1": "Eid al-Fitr", "12-9": "Day of Arafah", "12-10": "Eid al-Adha"]

    var body: some View {
        var hijri = Calendar(identifier: .islamicUmmAlQura)
        hijri.timeZone = model.zone
        let civil = model.gregorian(model.zone)
        let shift = Double(model.hijriOffset) * 86_400
        let anchor = hijri.date(byAdding: .month, value: offset, to: model.now + shift) ?? model.now
        let month = hijri.dateInterval(of: .month, for: anchor)!
        let count = hijri.range(of: .day, in: .month, for: anchor)!.count
        let days = (0..<count).map { civil.date(byAdding: .day, value: $0, to: month.start)! + 43_200 - shift }
        let blanks = civil.component(.weekday, from: days[0]) - 1
        let number = hijri.component(.month, from: anchor)
        let title = Date.FormatStyle(locale: L.lang.locale, calendar: hijri, timeZone: model.zone).month(.wide).year()
        let short = Date.FormatStyle(locale: L.lang.locale, timeZone: model.zone).day().month(.abbreviated)

        return VStack(spacing: 12) {
            HStack {
                Button { offset -= 1 } label: { Image(systemName: "chevron.backward") }
                Spacer()
                Text(anchor.formatted(title)).font(.system(.title2, design: .serif))
                Spacer()
                Button { offset += 1 } label: { Image(systemName: "chevron.forward") }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 6) {
                ForEach(0..<7, id: \.self) { i in
                    Text(weekdays[i]).font(.caption).foregroundStyle(.secondary)
                }
                ForEach(0..<(blanks + count), id: \.self) { cell in
                    if cell < blanks {
                        Color.clear.frame(height: 44)
                    } else {
                        let day = cell - blanks + 1
                        let date = days[day - 1]
                        let parts = civil.dateComponents([.year, .month, .day], from: date)
                        let key = Tracker.key(parts)
                        let event = events["\(number)-\(day)"]
                        Button {
                            guard number == 9, date <= model.now + 43_200 else { return }
                            Prefs.shared.fasted.formSymmetricDifference([key])
                        } label: {
                            VStack(spacing: 1) {
                                Text(L.digits("\(day)")).font(.headline)
                                Text(date.formatted(short)).font(.caption2).foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(Color(hex: 0x3A89C9).opacity(Prefs.shared.fasted.contains(key) ? 0.45 : 0.08),
                                        in: RoundedRectangle(cornerRadius: 8))
                            .overlay {
                                if event != nil || civil.isDate(date, inSameDayAs: model.now) {
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(event != nil ? Color(hex: 0xC9A227) : Color.primary, lineWidth: 1.5)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .help(event.map { L.t($0) } ?? "")
                    }
                }
            }
            ForEach(1...max(1, count), id: \.self) { day in
                if let event = events["\(number)-\(day)"] {
                    Text("\(L.digits(String(day))): \(L.t(event))").font(.callout)
                }
            }
            Text(L.t("In Ramadan, click a day to log a fast.")).font(.caption)
            Text(L.t("Calculated (Umm al-Qura). Confirm dates with your local moon sighting."))
                .font(.caption).foregroundStyle(.secondary)
            Button(L.t("Done")) { dismiss() }.keyboardShortcut(.defaultAction)
        }
        .padding(20)
        .frame(width: 440)
    }

    private var weekdays: [String] {
        var c = Calendar(identifier: .gregorian)
        c.locale = L.lang.locale
        return c.veryShortStandaloneWeekdaySymbols
    }
}
