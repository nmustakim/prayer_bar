import SwiftUI

struct IslamicEvent: Identifiable {
    let name: String
    let date: Date
    var id: String { name }
}

extension AppModel {
    /// Current Hijri month and day. Rolls over at Maghrib and honours the manual offset.
    var hijriNow: DateComponents {
        var date = now
        if let maghrib = prayers(today)?.maghrib, now >= maghrib { date += 86_400 }
        date += Double(hijriOffset) * 86_400
        var calendar = Calendar(identifier: .islamicUmmAlQura)
        calendar.timeZone = zone
        return calendar.dateComponents([.month, .day], from: date)
    }

    var upcomingEvents: [IslamicEvent] {
        let targets: [(String, Int, Int)] = [
            ("Ramadan begins", 9, 1), ("Laylat al-Qadr", 9, 27), ("Eid al-Fitr", 10, 1),
            ("Day of Arafah", 12, 9), ("Eid al-Adha", 12, 10), ("Islamic New Year", 1, 1), ("Ashura", 1, 10)
        ]
        var hijri = Calendar(identifier: .islamicUmmAlQura)
        hijri.timeZone = zone
        let civil = gregorian(zone)
        let start = civil.startOfDay(for: now)
        var found: [IslamicEvent] = []
        for offset in 0..<400 {
            guard let day = civil.date(byAdding: .day, value: offset, to: start) else { continue }
            let c = hijri.dateComponents([.month, .day], from: day.addingTimeInterval(Double(hijriOffset) * 86_400))
            for (name, month, dayOfMonth) in targets
            where c.month == month && c.day == dayOfMonth && !found.contains(where: { $0.name == name }) {
                found.append(IslamicEvent(name: name, date: day.addingTimeInterval(43_200)))
            }
        }
        return found.sorted { $0.date < $1.date }
    }
}

struct EventsView: View {
    let model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L.t("Upcoming")).font(.headline)
            ForEach(model.upcomingEvents) { event in
                HStack {
                    VStack(alignment: .leading) {
                        Text(L.t(event.name))
                        Text(event.date.formatted(Date.FormatStyle(locale: L.lang.locale).weekday(.wide).day().month(.wide).year()))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(days(to: event.date)).font(.system(.callout, design: .rounded)).foregroundStyle(.secondary)
                }
            }
        }
        .padding(16)
        .frame(width: 320)
    }

    private func days(to date: Date) -> String {
        let calendar = Calendar(identifier: .gregorian)
        let n = calendar.dateComponents([.day], from: calendar.startOfDay(for: model.now), to: date).day ?? 0
        return n <= 0 ? L.t("Today") : L.t("in %d days", n)
    }
}

struct RamadanBanner: View {
    let model: AppModel

    var body: some View {
        let hijri = model.hijriNow
        if hijri.month == 9, let t = model.prayers(model.today),
           let next = model.prayers(model.shift(model.today, by: 1)) {
            let suhur = t.fajr - 60
            let target: (String, Date) = model.now < suhur ? ("Suhur ends in", suhur)
                : model.now < t.maghrib ? ("Iftar in", t.maghrib) : ("Suhur ends in", next.fajr - 60)
            HStack {
                Image(systemName: "moon.stars.fill")
                Text(L.t("Ramadan day %d", hijri.day ?? 0))
                Spacer()
                Text("\(L.t(target.0)) \(model.remaining(until: target.1))").monospacedDigit()
            }
            .font(.callout.weight(.medium))
            .padding(10)
            .background(Color(hex: 0x33215F).opacity(0.18), in: RoundedRectangle(cornerRadius: 12))
        }
    }
}
