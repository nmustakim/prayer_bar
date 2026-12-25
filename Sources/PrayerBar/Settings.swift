import Adhan
import ServiceManagement
import SwiftUI
import UniformTypeIdentifiers

extension AppModel {
    func use(_ place: Place) {
        auto = false
        self.place = place
    }
}

struct SettingsView: View {
    @Bindable var model: AppModel
    @State private var city = ""
    @State private var atLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        @Bindable var prefs = Prefs.shared
        TabView {
            Form {
                Section(L.t("Location")) {
                    LabeledContent(L.t("Current"), value: model.place.name)
                    TextField(L.t("Search city"), text: $city, prompt: Text(L.t("Type, then press Return")))
                        .onSubmit { model.search(city) }
                    HStack {
                        Button(L.t("Use my location")) { model.detect() }
                        Button(L.t("Save this place")) {
                            if !prefs.saved.contains(where: { $0.name == model.place.name }) {
                                prefs.saved.append(model.place)
                            }
                        }
                    }
                    if let status = model.status { Text(status).foregroundStyle(.secondary) }
                }
                if !prefs.saved.isEmpty {
                    Section(L.t("Saved places")) {
                        ForEach(prefs.saved, id: \.name) { place in
                            HStack {
                                Button(place.name) { model.use(place) }.buttonStyle(.link)
                                Spacer()
                                Button { prefs.saved.removeAll { $0.name == place.name } } label: {
                                    Image(systemName: "trash")
                                }
                                .buttonStyle(.borderless)
                                .accessibilityLabel(L.t("Remove %@", place.name))
                            }
                        }
                    }
                }
                Section(L.t("Appearance")) {
                    Picker(L.t("Theme"), selection: $prefs.appearance) {
                        Text(L.t("System")).tag(0); Text(L.t("Light")).tag(1); Text(L.t("Dark")).tag(2)
                    }
                    Picker(L.t("Accent"), selection: $prefs.accent) {
                        Text(L.t("Blue")).tag(0x3A89C9); Text(L.t("Gold")).tag(0xC9A227); Text(L.t("Green")).tag(0x2E8B6D)
                    }
                    Picker(L.t("Menu bar"), selection: $prefs.barStyle) {
                        Text(L.t("Countdown")).tag(0); Text(L.t("Prayer time")).tag(1); Text(L.t("Icon only")).tag(2)
                    }
                }
                Section(L.t("General")) {
                    Picker(L.t("Language"), selection: $prefs.lang) {
                        ForEach(Lang.allCases) { Text($0.native).tag($0) }
                    }
                    Toggle(L.t("Open at login"), isOn: $atLogin)
                        .onChange(of: atLogin) { _, enabled in
                            do {
                                if enabled { try SMAppService.mainApp.register() }
                                else { try SMAppService.mainApp.unregister() }
                            } catch {
                                atLogin = SMAppService.mainApp.status == .enabled
                            }
                        }
                }
            }
            .formStyle(.grouped)
            .tabItem { Label(L.t("General"), systemImage: "gearshape") }

            Form {
                Section(L.t("Method")) {
                    Picker(L.t("Method"), selection: $model.method) {
                        ForEach(CalculationMethod.allCases.filter { $0 != .other }, id: \.self) {
                            Text(title($0)).tag($0)
                        }
                    }
                    Picker(L.t("Asr"), selection: $model.madhab) {
                        Text(L.t("Hanafi")).tag(Madhab.hanafi)
                        Text(L.t("Shafi, Maliki, Hanbali")).tag(Madhab.shafi)
                    }
                    Toggle(L.t("Custom angles"), isOn: $prefs.custom)
                    if prefs.custom {
                        Stepper(L.t("Fajr angle: %.1f°", prefs.fajrAngle),
                                value: $prefs.fajrAngle, in: 10...25, step: 0.5)
                        Stepper(L.t("Isha angle: %.1f°", prefs.ishaAngle),
                                value: $prefs.ishaAngle, in: 10...25, step: 0.5)
                    }
                }
                Section(L.t("Adjust minutes")) {
                    ForEach(["Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"], id: \.self) { name in
                        Stepper(L.t("%@: %d min", L.t(name), prefs.adjust[name, default: 0]),
                                value: Binding(get: { prefs.adjust[name, default: 0] },
                                               set: { prefs.adjust[name] = $0 }),
                                in: -30...30)
                    }
                }
                Section(L.t("Prayer windows (minutes)")) {
                    Stepper("\(L.t("Dhuha")): \(L.digits(String(prefs.dhuha)))", value: $prefs.dhuha, in: 10...45)
                    Stepper("\(L.t("Overhead Sun")): \(L.digits(String(prefs.overhead)))", value: $prefs.overhead, in: 1...30)
                    Stepper("\(L.t("Sunset")): \(L.digits(String(prefs.sunset)))", value: $prefs.sunset, in: 1...30)
                }
                Section(L.t("Hijri date")) {
                    Stepper(L.t("Offset: %d days", model.hijriOffset), value: $model.hijriOffset, in: -2...2)
                }
            }
            .formStyle(.grouped)
            .tabItem { Label(L.t("Prayer"), systemImage: "clock") }

            Form {
                Section(L.t("Notifications")) {
                    Toggle(L.t("Notify at prayer time"), isOn: $prefs.notify)
                        .onChange(of: prefs.notify) { _, on in if on { Alerts.shared.enable() } }
                    Picker(L.t("Remind me before"), selection: $prefs.reminder) {
                        Text(L.t("Off")).tag(0)
                        ForEach([5, 10, 15, 30], id: \.self) { Text(L.t("%d minutes", $0)).tag($0) }
                    }
                }
                Section(L.t("Adhan audio")) {
                    LabeledContent(L.t("File"), value: prefs.adhanPath.isEmpty
                                   ? L.t("System sound") : URL(fileURLWithPath: prefs.adhanPath).lastPathComponent)
                    HStack {
                        Button(L.t("Choose audio…")) { chooseAudio() }
                        Button(L.t("Play")) { Alerts.shared.play() }
                        Button(L.t("Stop")) { Alerts.shared.stop() }
                        if !prefs.adhanPath.isEmpty { Button(L.t("Reset")) { prefs.adhanPath = "" } }
                    }
                }
                Text(L.t("Banners are scheduled at least 6 days ahead. Custom audio plays only while PrayerBar is running."))
                    .font(.caption).foregroundStyle(.secondary)
            }
            .formStyle(.grouped)
            .tabItem { Label(L.t("Alerts"), systemImage: "bell") }
        }
        .frame(width: 480, height: 520)
    }

    private func chooseAudio() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.audio]
        if panel.runModal() == .OK, let url = panel.url { Prefs.shared.adhanPath = url.path }
    }

    private func title(_ method: CalculationMethod) -> String {
        method.rawValue
            .replacingOccurrences(of: "([A-Z])", with: " $1", options: .regularExpression)
            .capitalized
    }
}
