import SwiftUI

struct Weather: Decodable {
    struct Current: Decodable {
        let temperature_2m, apparent_temperature, relative_humidity_2m, wind_speed_10m: Double
        let weather_code, is_day: Int
    }
    struct Hourly: Decodable {
        let time: [TimeInterval]
        let temperature_2m: [Double?]
        let weather_code, is_day, precipitation_probability: [Int?]
    }
    struct Daily: Decodable { let temperature_2m_max, temperature_2m_min: [Double?] }

    let current: Current
    let hourly: Hourly
    let daily: Daily

    static func fetch(lat: Double, lon: Double) async throws -> Weather {
        // Coordinates are rounded to about 1 km before leaving the Mac.
        let url = String(format: "https://api.open-meteo.com/v1/forecast?latitude=%.2f&longitude=%.2f", lat, lon)
            + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,weather_code,is_day"
            + "&hourly=temperature_2m,weather_code,is_day,precipitation_probability"
            + "&daily=temperature_2m_max,temperature_2m_min&forecast_days=2&timezone=auto&timeformat=unixtime"
        let (data, response) = try await URLSession.shared.data(from: URL(string: url)!)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try JSONDecoder().decode(Weather.self, from: data)
    }
}

private func word(_ en: String, _ bn: String, _ ar: String) -> String {
    switch L.lang {
    case .en: en
    case .bn: bn
    case .ar: ar
    }
}

private func degrees(_ value: Double) -> String { L.digits("\(Int(value.rounded()))°") }

private func look(_ code: Int, day: Bool) -> (icon: String, text: String, colors: [Color]) {
    let grey = [Color(hex: 0x3E4C63), Color(hex: 0x6F7F95)]
    let rain = [Color(hex: 0x1D3557), Color(hex: 0x457B9D)]
    let clear = day ? [Color(hex: 0x1565C0), Color(hex: 0x4FA3E3)] : [Color(hex: 0x0B1630), Color(hex: 0x33215F)]
    switch code {
    case 0, 1: return (day ? "sun.max.fill" : "moon.stars.fill", word("Clear", "পরিষ্কার", "صافٍ"), clear)
    case 2: return (day ? "cloud.sun.fill" : "cloud.moon.fill", word("Partly cloudy", "আংশিক মেঘলা", "غائم جزئياً"), clear)
    case 3: return ("cloud.fill", word("Cloudy", "মেঘলা", "غائم"), grey)
    case 45, 48: return ("cloud.fog.fill", word("Fog", "কুয়াশা", "ضباب"), grey)
    case 51...67, 80...82: return ("cloud.rain.fill", word("Rain", "বৃষ্টি", "مطر"), rain)
    case 71...77, 85, 86: return ("cloud.snow.fill", word("Snow", "তুষার", "ثلج"), grey)
    case 95...99: return ("cloud.bolt.rain.fill", word("Thunderstorm", "বজ্রঝড়", "عاصفة رعدية"), rain)
    default: return ("cloud.fill", word("Cloudy", "মেঘলা", "غائم"), grey)
    }
}

struct WeatherCard: View {
    let model: AppModel
    @AppStorage("weather") private var enabled = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var weather: Weather?
    @State private var failed = false
    @State private var attempt = 0

    var body: some View {
        Group {
            if !enabled {
                VStack(spacing: 6) {
                    Button(word("Show local weather", "স্থানীয় আবহাওয়া দেখান", "عرض الطقس المحلي")) { enabled = true }
                    Text(word("Sends your approximate location to Open-Meteo.",
                              "আপনার আনুমানিক অবস্থান Open-Meteo-তে পাঠানো হয়।",
                              "يُرسل موقعك التقريبي إلى Open-Meteo."))
                        .font(.caption).foregroundStyle(.secondary)
                }
            } else if let weather {
                card(weather)
            } else if failed {
                Button(word("Weather unavailable. Try again", "আবহাওয়া পাওয়া যায়নি। আবার চেষ্টা করুন", "تعذر جلب الطقس. حاول مجدداً")) {
                    attempt += 1
                }
            } else {
                ProgressView().controlSize(.small)
            }
        }
        .frame(maxWidth: .infinity)
        // Restarts when the place changes; refreshes every 30 minutes while visible.
        .task(id: "\(enabled)|\(model.place.lat)|\(model.place.lon)|\(attempt)") {
            weather = nil
            failed = false
            while enabled && !Task.isCancelled {
                do {
                    weather = try await Weather.fetch(lat: model.place.lat, lon: model.place.lon)
                    failed = false
                } catch {
                    // Old readings are dropped rather than shown as current.
                    if !Task.isCancelled { weather = nil; failed = true }
                }
                try? await Task.sleep(for: .seconds(1800))
            }
        }
    }

    private func card(_ w: Weather) -> some View {
        let now = look(w.current.weather_code, day: w.current.is_day == 1)
        let first = w.hourly.time.firstIndex { $0 > model.now.timeIntervalSince1970 } ?? 0
        let hours = first..<min(first + 6, w.hourly.time.count)

        return VStack(spacing: 12) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(degrees(w.current.temperature_2m))
                        .font(.system(size: 52, weight: .thin, design: .rounded))
                        .contentTransition(.numericText())
                    Text(now.text).font(.title3.weight(.semibold))
                    if let high = w.daily.temperature_2m_max.first ?? nil, let low = w.daily.temperature_2m_min.first ?? nil {
                        Text("↑ \(degrees(high))  ↓ \(degrees(low))").font(.callout).opacity(0.85)
                    }
                }
                Spacer()
                Image(systemName: now.icon)
                    .symbolRenderingMode(.multicolor)
                    .font(.system(size: 64))
                    .symbolEffect(.pulse, options: .repeating, isActive: !reduceMotion)
                    .shadow(color: .white.opacity(0.35), radius: 18)
                    .accessibilityHidden(true)
            }
            HStack(spacing: 8) {
                pill("thermometer.medium", degrees(w.current.apparent_temperature),
                     word("Feels like", "অনুভূত", "المحسوسة"))
                pill("humidity.fill", L.digits("\(Int(w.current.relative_humidity_2m))%"),
                     word("Humidity", "আর্দ্রতা", "الرطوبة"))
                pill("wind", L.digits("\(Int(w.current.wind_speed_10m))"),
                     word("km/h", "কিমি/ঘ", "كم/س"))
            }
            HStack(spacing: 4) {
                ForEach(hours, id: \.self) { i in
                    VStack(spacing: 4) {
                        Text(model.time(Date(timeIntervalSince1970: w.hourly.time[i]))).font(.caption2).opacity(0.85)
                        Image(systemName: look(w.hourly.weather_code[i] ?? 3, day: w.hourly.is_day[i] == 1).icon)
                            .symbolRenderingMode(.multicolor)
                            .font(.title3)
                            .frame(height: 22)
                        Text(w.hourly.temperature_2m[i].map(degrees) ?? "-").font(.callout.weight(.semibold))
                        Label(L.digits("\(w.hourly.precipitation_probability[i] ?? 0)%"), systemImage: "drop.fill")
                            .font(.caption2).opacity(0.75)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(.white.opacity(0.1), in: Capsule())
                }
            }
            HStack {
                Link("Weather data by Open-Meteo.com", destination: URL(string: "https://open-meteo.com/")!)
                Spacer()
                Button(word("Turn off", "বন্ধ করুন", "إيقاف")) { enabled = false }.buttonStyle(.plain)
            }
            .font(.caption2).opacity(0.8)
        }
        .foregroundStyle(.white)
        .tint(.white)
        .padding(16)
        .background {
            ZStack {
                LinearGradient(colors: now.colors, startPoint: .topLeading, endPoint: .bottomTrailing)
                RadialGradient(colors: [.white.opacity(0.25), .clear], center: .topTrailing, startRadius: 0, endRadius: 220)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .shadow(color: now.colors[0].opacity(0.4), radius: 12, y: 6)
    }

    private func pill(_ icon: String, _ value: String, _ label: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
            VStack(alignment: .leading, spacing: 0) {
                Text(value).font(.callout.weight(.semibold))
                Text(label).font(.caption2).opacity(0.75)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .combine)
    }
}
