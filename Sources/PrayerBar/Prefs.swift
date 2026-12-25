import Observation
import SwiftUI

private func load<T: Codable>(_ key: String, _ fallback: T) -> T {
    UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode(T.self, from: $0) } ?? fallback
}

private func store<T: Codable>(_ key: String, _ value: T) {
    UserDefaults.standard.set(try? JSONEncoder().encode(value), forKey: key)
}

/// Settings beyond the core location and method, persisted in UserDefaults.
@Observable
final class Prefs {
    static let shared = Prefs()

    var notify: Bool = load("notify", false) { didSet { store("notify", notify) } }
    var lang: Lang = load("lang", Lang.en) { didSet { store("lang", lang) } }
    var reminder: Int = load("reminder", 0) { didSet { store("reminder", reminder) } }
    var adhanPath: String = load("adhanPath", "") { didSet { store("adhanPath", adhanPath) } }
    var adjust: [String: Int] = load("adjust", [:]) { didSet { store("adjust", adjust) } }
    var custom: Bool = load("custom", false) { didSet { store("custom", custom) } }
    var fajrAngle: Double = load("fajrAngle", 18) { didSet { store("fajrAngle", fajrAngle) } }
    var ishaAngle: Double = load("ishaAngle", 18) { didSet { store("ishaAngle", ishaAngle) } }
    var excused: Bool = load("excused", false) { didSet { store("excused", excused) } }
    var streak: Bool = load("streak", false) { didSet { store("streak", streak) } }
    var dhuha: Int = load("dhuha", 20) { didSet { store("dhuha", dhuha) } }
    var overhead: Int = load("overhead", 9) { didSet { store("overhead", overhead) } }
    var sunset: Int = load("sunset", 15) { didSet { store("sunset", sunset) } }
    var fasted: Set<String> = load("fasted", []) { didSet { store("fasted", fasted) } }
    var counts: [String: Int] = load("counts", [:]) { didSet { store("counts", counts) } }
    var bookmarks: Set<String> = load("bookmarks", []) { didSet { store("bookmarks", bookmarks) } }
    var dhikr: [Dhikr] = load("dhikr", []) { didSet { store("dhikr", dhikr) } }
    var appearance: Int = load("appearance", 0) { didSet { store("appearance", appearance) } }
    var accent: Int = load("accent", 0xC9A227) { didSet { store("accent", accent) } }
    var barStyle: Int = load("barStyle", 0) { didSet { store("barStyle", barStyle) } }
    var goal: Int = load("goal", 20) { didSet { store("goal", goal) } }
    var read: [String: Int] = load("read", [:]) { didSet { store("read", read) } }
    var translation: [String: String] = load("translation", [:]) { didSet { store("translation", translation) } }
    var saved: [Place] = load("saved", []) { didSet { store("saved", saved) } }
}
