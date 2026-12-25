import AppKit
import AVFoundation
import UserNotifications
import WidgetKit

/// Notifications and adhan audio. Banners are scheduled ahead; custom audio needs the app running.
final class Alerts: NSObject, UNUserNotificationCenterDelegate {
    static let shared = Alerts()
    private var player: AVAudioPlayer?

    func enable() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    private var signature = ""

    /// Schedules upcoming banners with macOS, so they arrive even after PrayerBar quits.
    func sync(_ model: AppModel) {
        let p = Prefs.shared
        let new = "\(p.notify)|\(p.reminder)|\(p.lang)|\(p.adhanPath.isEmpty)|\(p.custom)|\(p.fajrAngle)|\(p.ishaAngle)|\(p.adjust.sorted { $0.key < $1.key })|\(model.place)|\(model.method)|\(model.madhab)|\(model.today)"
        guard new != signature else { return }
        signature = new
        let upcoming = (0..<7).compactMap { model.prayers(model.shift(model.today, by: $0)) }
            .flatMap { model.rows($0) }.filter { Theme.prayers.contains($0.name) }
        let shared = UserDefaults(suiteName: "group.com.example.prayerbar")
        shared?.set(upcoming.map(\.name), forKey: "names")
        shared?.set(upcoming.map(\.date), forKey: "dates")
        WidgetCenter.shared.reloadAllTimelines()

        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard p.notify else { return }

        var count = 0
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        func add(_ id: String, _ date: Date, _ title: String, _ body: String, sound: Bool) {
            // Kept to 60 pending requests; refreshed daily while the app runs.
            guard date > Date(), count < 60 else { return }
            count += 1
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            if sound { content.sound = .default }
            var parts = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
            parts.timeZone = .gmt
            center.add(UNNotificationRequest(identifier: id, content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)))
        }
        for offset in 0..<14 {
            guard let times = model.prayers(model.shift(model.today, by: offset)) else { continue }
            for row in model.rows(times) where Theme.prayers.contains(row.name) {
                if p.reminder > 0 {
                    add("early-\(offset)-\(row.name)", row.date - Double(p.reminder) * 60, L.t(row.name),
                        L.t("In %d minutes, %@", p.reminder, model.place.name), sound: false)
                }
                add("time-\(offset)-\(row.name)", row.date, L.t(row.name),
                    L.t("It's time, %@", model.place.name), sound: p.adhanPath.isEmpty)
            }
        }
    }

    func play() {
        let path = Prefs.shared.adhanPath
        if !path.isEmpty, let audio = try? AVAudioPlayer(contentsOf: URL(fileURLWithPath: path)) {
            player = audio
            audio.play()
        } else {
            NSSound(named: "Glass")?.play()
        }
    }

    func stop() { player?.stop() }
}
