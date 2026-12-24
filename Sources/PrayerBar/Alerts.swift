import AppKit
import AVFoundation
import UserNotifications

/// Notifications and adhan audio. Alerts fire while the app is running.
final class Alerts: NSObject, UNUserNotificationCenterDelegate {
    static let shared = Alerts()
    private var player: AVAudioPlayer?

    func enable() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.requestAuthorization(options: [.alert]) { _, _ in }
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner]
    }

    func fire(_ title: String, _ body: String, sound: Bool) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
        if sound { play() }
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
