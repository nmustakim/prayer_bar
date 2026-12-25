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
    var saved: [Place] = load("saved", []) { didSet { store("saved", saved) } }
}
