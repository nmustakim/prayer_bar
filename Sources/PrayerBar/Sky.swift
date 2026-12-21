import SwiftUI

extension Color {
    init(hex: UInt) {
        self.init(red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

enum Theme {
    static let prayers: Set = ["Fajr", "Dhuhr", "Asr", "Maghrib", "Isha"]
    static let noPrayer: Set = ["Sunrise", "Overhead Sun", "Sunset"]
    static let arabic = ["Fajr": "الفجر", "Dhuhr": "الظهر", "Asr": "العصر", "Maghrib": "المغرب", "Isha": "العشاء"]
    static let icon = [
        "Fajr": "sun.horizon", "Sunrise": "sunrise", "Dhuha": "sun.min", "Overhead Sun": "sun.max",
        "Dhuhr": "sun.max.fill", "Asr": "sun.haze.fill", "Sunset": "sunset", "Maghrib": "sunset.fill",
        "Isha": "moon.stars.fill", "Tahajjud": "sparkles", "Suhur": "fork.knife", "Iftar": "cup.and.saucer.fill"
    ]

    static func sky(_ period: String?) -> [Color] {
        let hex: (UInt, UInt) = switch period {
        case "Fajr": (0x1F2461, 0x8A4F8F)
        case "Sunrise", "Dhuha": (0x2B5C9E, 0xD9825B)
        case "Overhead Sun", "Dhuhr": (0x124C8E, 0x3A89C9)
        case "Asr": (0x24558F, 0xC27A2C)
        case "Sunset", "Maghrib": (0x33215F, 0xC24A3B)
        default: (0x090E2A, 0x2B2F6B)
        }
        return [Color(hex: hex.0), Color(hex: hex.1)]
    }
}

/// A sky that follows the current period, with the sun (or moon) travelling its arc.
struct SkyHero: View {
    let model: AppModel
    let height: CGFloat
    let top: CGFloat

    private var live: Bool { model.pickedDay == nil }

    private func date(_ name: String) -> Date? { model.timeline.first { $0.name == name }?.date }

    private var orbit: (day: Bool, progress: Double)? {
        guard live, let rise = date("Sunrise"), let set = date("Maghrib") else { return nil }
        let now = model.now
        if now >= rise && now < set { return (true, now.timeIntervalSince(rise) / set.timeIntervalSince(rise)) }
        let start = now < rise ? set - 86_400 : set
        return (false, now.timeIntervalSince(start) / (86_400 - set.timeIntervalSince(rise)))
    }

    var body: some View {
        let colors = Theme.sky(live ? model.countdown?.current.name : "Dhuhr")
        ZStack {
            LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
            GeometryReader { geo in
                let base = Double(height) - 112
                let rise = base - Double(top) - 40
                let width = Double(geo.size.width)
                let point = { (f: Double) -> CGPoint in
                    CGPoint(x: 28 + (width - 56) * f, y: base - rise * sin(.pi * min(max(f, 0), 1)))
                }
                if let orbit {
                    if !orbit.day {
                        ForEach(0..<22, id: \.self) { i in
                            Circle().fill(.white.opacity(i % 3 == 0 ? 0.8 : 0.4))
                                .frame(width: 2, height: 2)
                                .position(x: width * (Double(i) * 0.618).truncatingRemainder(dividingBy: 1),
                                          y: base * (Double(i) * 0.377).truncatingRemainder(dividingBy: 1))
                        }
                    }
                    Path { path in
                        path.move(to: point(0))
                        for step in 1...60 { path.addLine(to: point(Double(step) / 60)) }
                    }
                    .stroke(.white.opacity(0.35), style: StrokeStyle(lineWidth: 1.5, dash: [3, 5]))

                    if orbit.day, let sunrise = date("Sunrise"), let sunset = date("Maghrib") {
                        ForEach(["Dhuhr", "Asr"], id: \.self) { name in
                            if let time = date(name) {
                                Circle().fill(.white).frame(width: 6, height: 6)
                                    .position(point(time.timeIntervalSince(sunrise) / sunset.timeIntervalSince(sunrise)))
                            }
                        }
                    }
                    Image(systemName: orbit.day ? "sun.max.fill" : "moon.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(orbit.day ? Color(hex: 0xFFD66B) : Color(hex: 0xF2F0DC))
                        .shadow(color: orbit.day ? .yellow : .white.opacity(0.7), radius: 10)
                        .position(point(orbit.progress))
                }
            }
            .accessibilityHidden(true)

            VStack(spacing: 2) {
                Text(model.place.name).font(.headline).lineLimit(1)
                Text(model.hijri).font(.caption).opacity(0.85)
                Spacer()
                if live, let c = model.countdown {
                    HStack(spacing: 8) {
                        Text(c.current.name)
                        if let arabic = Theme.arabic[c.current.name] { Text(arabic) }
                    }
                    .font(.system(.title2, design: .serif))
                    Text(model.remaining(until: c.next.date))
                        .font(.system(size: 42, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText(countsDown: true))
                    Text("until \(c.next.name) at \(model.time(c.next.date))").font(.callout).opacity(0.9)
                } else {
                    Text(model.selectedDate.formatted(date: .complete, time: .omitted))
                        .font(.system(.title3, design: .serif))
                }
            }
            .padding(.top, top)
            .padding([.horizontal, .bottom], 14)
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.3), radius: 3, y: 1)
        }
        .frame(height: height)
        .clipped()
        .animation(.easeInOut(duration: 1.2), value: colors)
    }
}
