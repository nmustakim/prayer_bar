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
        "Isha": "moon.stars.fill", "Tahajjud": "sparkles", "Suhur": "fork.knife", "Iftar": "cup.and.saucer.fill",
        "Exact sunset": "sunset",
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

/// A living sky: live clock, the sun or moon on its arc, drifting clouds or twinkling stars, and the countdown.
struct SkyHero: View {
    let model: AppModel
    let height: CGFloat
    let top: CGFloat

    private var live: Bool { model.pickedDay == nil }

    private func date(_ name: String) -> Date? { model.timeline.first { $0.name == name }?.date }

    private var orbit: (day: Bool, progress: Double, marks: [Double])? {
        guard live, let dawn = date("Sunrise"), let dusk = date("Maghrib") else { return nil }
        let now = model.now
        let span = dusk.timeIntervalSince(dawn)
        if now >= dawn && now < dusk {
            let marks = ["Dhuhr", "Asr"].compactMap { date($0) }.map { $0.timeIntervalSince(dawn) / span }
            return (true, now.timeIntervalSince(dawn) / span, marks)
        }
        let start = now < dawn ? dusk - 86_400 : dusk
        return (false, now.timeIntervalSince(start) / (86_400 - span), [])
    }

    private var clock: String {
        model.now.formatted(Date.FormatStyle(locale: L.lang.locale, timeZone: model.zone).hour().minute().second())
    }

    private var dateLine: String {
        model.now.formatted(Date.FormatStyle(locale: L.lang.locale, timeZone: model.zone).weekday(.wide).day().month(.wide))
    }

    var body: some View {
        let colors = Theme.sky(live ? model.countdown?.current.name : "Dhuhr")
        ZStack {
            LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
            if let orbit {
                Atmosphere(day: orbit.day, progress: orbit.progress, marks: orbit.marks,
                           base: Double(height) - 118, rise: 44)
            }
            VStack(spacing: 2) {
                Text(model.place.name).font(.headline).lineLimit(1)
                Text(model.hijri).font(.caption).opacity(0.85)
                Text(L.digits(clock))
                    .font(.system(size: 42, weight: .light, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .animation(.snappy, value: clock)
                    .padding(.top, 6)
                Text(dateLine).font(.caption).opacity(0.85)
                Spacer(minLength: 0)
                if live, let c = model.countdown { card(c) } else { plate }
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

    @ViewBuilder
    private func card(_ c: (current: Row, next: Row)) -> some View {
        let span = max(1, c.next.date.timeIntervalSince(c.current.date))
        let progress = min(max(model.now.timeIntervalSince(c.current.date) / span, 0), 1)
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: Theme.icon[c.current.name] ?? "clock")
                Text(L.t(c.current.name)).font(.system(.title3, design: .serif).weight(.semibold))
                if L.lang != .ar, let arabic = Theme.arabic[c.current.name] { Text(arabic).opacity(0.8) }
                Spacer()
                if Theme.noPrayer.contains(c.current.name) {
                    Text(L.t("no prayer")).font(.caption2.weight(.semibold))
                        .padding(.horizontal, 7).padding(.vertical, 2)
                        .background(Color.orange.opacity(0.35), in: Capsule())
                }
            }
            HStack(alignment: .firstTextBaseline) {
                Text(model.remaining(until: c.next.date))
                    .font(.system(size: 34, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText(countsDown: true))
                Spacer()
                Text(L.t("until %@ at %@", L.t(c.next.name), model.time(c.next.date)))
                    .font(.caption).opacity(0.85).multilineTextAlignment(.trailing)
            }
            Capsule().fill(Color.white.opacity(0.2)).frame(height: 4)
                .overlay(alignment: .leading) {
                    GeometryReader { g in
                        Capsule().fill(Color.white).frame(width: g.size.width * progress)
                            .animation(.linear(duration: 1), value: progress)
                    }
                }
        }
        .padding(12)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18))
        .environment(\.colorScheme, .dark)
    }

    private var plate: some View {
        Text(model.selectedDate.formatted(Date.FormatStyle(locale: L.lang.locale).weekday(.wide).day().month(.wide).year()))
            .font(.system(.title3, design: .serif))
            .padding(12)
            .frame(maxWidth: .infinity)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18))
            .environment(\.colorScheme, .dark)
    }
}

/// Animated backdrop: clouds by day, twinkling stars by night, a pulsing sun halo, and the orbit arc.
struct Atmosphere: View {
    let day: Bool
    let progress: Double
    let marks: [Double]
    let base: Double
    let rise: Double

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20, paused: reduceMotion)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            GeometryReader { geo in
                let width = Double(geo.size.width)
                let point = { (f: Double) -> CGPoint in
                    CGPoint(x: 28 + (width - 56) * f, y: base - rise * sin(.pi * min(max(f, 0), 1)))
                }
                if day {
                    ForEach(0..<4, id: \.self) { i in
                        let drift = (t * (0.004 + Double(i) * 0.0015) + Double(i) * 0.27).truncatingRemainder(dividingBy: 1)
                        Capsule().fill(Color.white.opacity(0.16))
                            .frame(width: 90 + Double(i) * 25, height: 22 + Double(i % 2) * 8)
                            .blur(radius: 6)
                            .position(x: (width + 200) * drift - 100, y: 80 + Double(i) * 26)
                    }
                } else {
                    ForEach(0..<30, id: \.self) { i in
                        let size = i % 4 == 0 ? 3.0 : 2.0
                        let twinkle = 0.5 + 0.5 * sin(t * (0.8 + Double(i % 5) * 0.3) + Double(i) * 1.7)
                        Circle().fill(Color.white).frame(width: size, height: size)
                            .opacity(0.3 + 0.7 * twinkle)
                            .position(x: width * (Double(i) * 0.618).truncatingRemainder(dividingBy: 1),
                                      y: base * 0.9 * (Double(i) * 0.377).truncatingRemainder(dividingBy: 1))
                    }
                }
                Path { path in
                    path.move(to: point(0))
                    for step in 1...60 { path.addLine(to: point(Double(step) / 60)) }
                }
                .stroke(Color.white.opacity(0.35), style: StrokeStyle(lineWidth: 1.5, dash: [3, 5]))
                ForEach(marks, id: \.self) { m in
                    Circle().fill(Color.white).frame(width: 6, height: 6).position(point(m))
                }
                let p = point(progress)
                if day {
                    Circle()
                        .fill(RadialGradient(colors: [Color(hex: 0xFFD66B).opacity(0.6), .clear],
                                             center: .center, startRadius: 2, endRadius: 40))
                        .frame(width: 80, height: 80)
                        .scaleEffect(1 + 0.08 * sin(t * 1.6))
                        .position(p)
                }
                Image(systemName: day ? "sun.max.fill" : "moon.fill")
                    .font(.system(size: 22))
                    .foregroundStyle(day ? Color(hex: 0xFFD66B) : Color(hex: 0xF2F0DC))
                    .shadow(color: day ? .yellow : Color.white.opacity(0.7), radius: 10)
                    .position(p)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
