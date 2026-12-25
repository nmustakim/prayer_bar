import Adhan
import CoreLocation
import Observation

struct Place: Codable {
    var name: String
    var lat: Double
    var lon: Double
    var zone: String
}

struct Row: Identifiable {
    let name: String
    let date: Date
    var id: String { name }
}

@Observable
final class AppModel: NSObject, CLLocationManagerDelegate {
    var now = Date()
    var pickedDay: DateComponents?
    var status: String?

    var place: Place = Place(name: "Tangail, Bangladesh", lat: 24.25, lon: 89.92, zone: "Asia/Dhaka") { didSet { defaults.set(try? JSONEncoder().encode(place), forKey: "place") } }
    var auto: Bool = true { didSet { defaults.set(auto, forKey: "auto") } }
    var method: CalculationMethod = CalculationMethod.karachi { didSet { defaults.set(method.rawValue, forKey: "method") } }
    var madhab: Madhab = Madhab.hanafi { didSet { defaults.set(madhab.rawValue, forKey: "madhab") } }
    var hijriOffset: Int = 0 { didSet { defaults.set(hijriOffset, forKey: "hijriOffset") } }

    @ObservationIgnored private let defaults = UserDefaults.standard
    @ObservationIgnored private let manager = CLLocationManager()
    @ObservationIgnored private let geocoder = CLGeocoder()

    override init() {
        super.init()
        let d = UserDefaults.standard
        if let data = d.data(forKey: "place"), let saved = try? JSONDecoder().decode(Place.self, from: data) { place = saved }
        auto = d.object(forKey: "auto") as? Bool ?? true
        method = d.string(forKey: "method").flatMap(CalculationMethod.init(rawValue:)) ?? method
        madhab = Madhab(rawValue: d.integer(forKey: "madhab")) ?? madhab
        hijriOffset = d.integer(forKey: "hijriOffset")

        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        if auto { detect() }
        if Prefs.shared.notify { Alerts.shared.enable() }

        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(timer, forMode: .common)
    }

    @ObservationIgnored private var last = Date()

    private func tick() {
        let previous = last
        now = Date()
        last = now
        Alerts.shared.sync(self)
        // Banners are scheduled with macOS; only custom adhan audio needs the app running.
        let prefs = Prefs.shared
        guard prefs.notify, !prefs.adhanPath.isEmpty, now > previous,
              now.timeIntervalSince(previous) < 120, let times = prayers(today) else { return }
        if rows(times).contains(where: { Theme.prayers.contains($0.name) && $0.date > previous && $0.date <= now }) {
            Alerts.shared.play()
        }
    }

    // MARK: - Dates

    var zone: TimeZone { TimeZone(identifier: place.zone) ?? .current }

    func gregorian(_ zone: TimeZone) -> Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = zone
        return c
    }

    /// Today in the selected place, not on this Mac.
    var today: DateComponents { gregorian(zone).dateComponents([.year, .month, .day], from: now) }
    var selected: DateComponents { pickedDay ?? today }

    var selectedDate: Date {
        get { gregorian(.current).date(from: selected) ?? now }
        set {
            let c = gregorian(.current).dateComponents([.year, .month, .day], from: newValue)
            let t = today
            pickedDay = (c.year, c.month, c.day) == (t.year, t.month, t.day) ? nil : c
        }
    }

    func shift(_ day: DateComponents, by n: Int) -> DateComponents {
        let c = gregorian(.gmt)
        let date = c.date(byAdding: .day, value: n, to: c.date(from: day)!)!
        return c.dateComponents([.year, .month, .day], from: date)
    }

    // MARK: - Prayer times

    func prayers(_ day: DateComponents) -> PrayerTimes? {
        var params = method.params
        params.madhab = madhab
        let prefs = Prefs.shared
        if prefs.custom { params.fajrAngle = prefs.fajrAngle; params.ishaAngle = prefs.ishaAngle }
        params.adjustments.fajr = prefs.adjust["Fajr", default: 0]
        params.adjustments.sunrise = prefs.adjust["Sunrise", default: 0]
        params.adjustments.dhuhr = prefs.adjust["Dhuhr", default: 0]
        params.adjustments.asr = prefs.adjust["Asr", default: 0]
        params.adjustments.maghrib = prefs.adjust["Maghrib", default: 0]
        params.adjustments.isha = prefs.adjust["Isha", default: 0]
        return PrayerTimes(coordinates: Coordinates(latitude: place.lat, longitude: place.lon),
                           date: day, calculationParameters: params)
    }

    func rows(_ t: PrayerTimes) -> [Row] {
        [Row(name: "Fajr", date: t.fajr),
         Row(name: "Sunrise", date: t.sunrise),
         Row(name: "Dhuha", date: t.sunrise + Double(Prefs.shared.dhuha * 60)),
         Row(name: "Overhead Sun", date: t.dhuhr - Double(Prefs.shared.overhead * 60)),
         Row(name: "Dhuhr", date: t.dhuhr),
         Row(name: "Asr", date: t.asr),
         Row(name: "Sunset", date: t.maghrib - Double(Prefs.shared.sunset * 60)),
         Row(name: "Maghrib", date: t.maghrib),
         Row(name: "Isha", date: t.isha)]
    }

    var timeline: [Row] {
        guard let t = prayers(selected) else { return [] }
        var list = rows(t)
        // Display only, so the countdown and no-prayer periods stay unchanged.
        let sun = PrayerTimes(coordinates: Coordinates(latitude: place.lat, longitude: place.lon),
                              date: selected,
                              calculationParameters: CalculationMethod.muslimWorldLeague.params)
        if let sun, let i = list.firstIndex(where: { $0.name == "Maghrib" }) {
            list.insert(Row(name: "Exact sunset", date: sun.maghrib), at: i)
        }
        return list
    }

    var extras: [Row] {
        guard let t = prayers(selected) else { return [] }
        // Last third of the night that ends at this day's Fajr.
        let night = prayers(shift(selected, by: -1)).flatMap { SunnahTimes(from: $0) }
        return (night.map { [Row(name: "Tahajjud", date: $0.lastThirdOfTheNight)] } ?? [])
            + [Row(name: "Suhur", date: t.fajr - 60), Row(name: "Iftar", date: t.maghrib)]
    }

    /// The period we are in and the one that ends it.
    var countdown: (current: Row, next: Row)? {
        let t = today
        guard let y = prayers(shift(t, by: -1)), let d = prayers(t), let n = prayers(shift(t, by: 1)) else { return nil }
        let all = [Row(name: "Isha", date: y.isha)] + rows(d) + [Row(name: "Fajr", date: n.fajr)]
        guard let i = all.lastIndex(where: { $0.date <= now }), i + 1 < all.count else { return nil }
        return (all[i], all[i + 1])
    }

    func remaining(until date: Date) -> String {
        let s = max(0, Int(date.timeIntervalSince(now)))
        return L.digits(String(format: "%02d:%02d:%02d", s / 3600, s / 60 % 60, s % 60))
    }

    var menuTitle: String {
        guard let next = countdown?.next else { return "PrayerBar" }
        if Prefs.shared.barStyle == 2 { return "" }
        if Prefs.shared.barStyle == 1 { return "\(L.t(next.name)) \(time(next.date))" }
        let m = max(0, Int(next.date.timeIntervalSince(now)) / 60)
        return L.t("%@ in %@", L.t(next.name), String(format: "%d:%02d", m / 60, m % 60))
    }

    func time(_ date: Date) -> String {
        let f = DateFormatter()
        f.timeZone = zone
        f.locale = L.lang.locale
        f.timeStyle = .short
        return L.digits(f.string(from: date))
    }

    /// Umm al-Qura date; rolls over at Maghrib, with a manual offset for local moon sighting.
    var hijri: String {
        var noon = selected
        noon.hour = 12
        var date = gregorian(zone).date(from: noon) ?? now
        if pickedDay == nil, let maghrib = prayers(today)?.maghrib, now >= maghrib { date += 86_400 }
        date += Double(hijriOffset) * 86_400
        let f = DateFormatter()
        f.locale = L.lang.locale
        f.calendar = Calendar(identifier: .islamicUmmAlQura)
        f.timeZone = zone
        // A fixed format leaves out the era label.
        f.dateFormat = "d MMMM, y"
        return L.digits(f.string(from: date))
    }

    // MARK: - Location

    func detect() {
        auto = true
        status = L.t("Finding your location…")
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else {
            manager.requestLocation()
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        guard auto else { return }
        switch manager.authorizationStatus {
        case .notDetermined: break
        case .denied, .restricted:
            status = L.t("Location is off. Allow it in System Settings, or search for a city.")
        default: manager.requestLocation()
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard auto, let location = locations.last else { return }
        Task { @MainActor in
            let mark = try? await geocoder.reverseGeocodeLocation(location).first
            guard auto else { return }
            apply(location, mark, fallback: "Current location")
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        status = L.t("Couldn't detect your location. Search for a city instead.")
    }

    func search(_ query: String) {
        Task { @MainActor in
            guard let mark = try? await geocoder.geocodeAddressString(query).first,
                  let location = mark.location else {
                status = L.t("City not found. Check the spelling and your connection.")
                return
            }
            auto = false
            apply(location, mark, fallback: query)
        }
    }

    private func apply(_ location: CLLocation, _ mark: CLPlacemark?, fallback: String) {
        let name = [mark?.locality ?? mark?.name, mark?.country].compactMap { $0 }.joined(separator: ", ")
        place = Place(name: name.isEmpty ? fallback : name,
                      lat: location.coordinate.latitude,
                      lon: location.coordinate.longitude,
                      zone: mark?.timeZone?.identifier ?? TimeZone.current.identifier)
        status = nil
    }
}
