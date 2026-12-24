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
                Section("Location") {
                    LabeledContent("Current", value: model.place.name)
                    TextField("Search city", text: $city, prompt: Text("Type, then press Return"))
                        .onSubmit { model.search(city) }
                    HStack {
                        Button("Use my location") { model.detect() }
                        Button("Save this place") {
                            if !prefs.saved.contains(where: { $0.name == model.place.name }) {
                                prefs.saved.append(model.place)
                            }
                        }
                    }
                    if let status = model.status { Text(status).foregroundStyle(.secondary) }
                }
                if !prefs.saved.isEmpty {
                    Section("Saved places") {
                        ForEach(prefs.saved, id: \.name) { place in
                            HStack {
                                Button(place.name) { model.use(place) }.buttonStyle(.link)
                                Spacer()
                                Button { prefs.saved.removeAll { $0.name == place.name } } label: {
                                    Image(systemName: "trash")
                                }
                                .buttonStyle(.borderless)
                                .accessibilityLabel("Remove \(place.name)")
                            }
                        }
                    }
                }
                Section("General") {
                    Toggle("Open at login", isOn: $atLogin)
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
            .tabItem { Label("General", systemImage: "gearshape") }

            Form {
                Section("Method") {
                    Picker("Method", selection: $model.method) {
                        ForEach(CalculationMethod.allCases.filter { $0 != .other }, id: \.self) {
                            Text(title($0)).tag($0)
                        }
                    }
                    Picker("Asr", selection: $model.madhab) {
                        Text("Hanafi").tag(Madhab.hanafi)
                        Text("Shafi, Maliki, Hanbali").tag(Madhab.shafi)
                    }
                    Toggle("Custom angles", isOn: $prefs.custom)
                    if prefs.custom {
                        Stepper("Fajr angle: \(prefs.fajrAngle, specifier: "%.1f")°",
                                value: $prefs.fajrAngle, in: 10...25, step: 0.5)
                        Stepper("Isha angle: \(prefs.ishaAngle, specifier: "%.1f")°",
                                value: $prefs.ishaAngle, in: 10...25, step: 0.5)
                    }
                }
                Section("Adjust minutes") {
                    ForEach(["Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"], id: \.self) { name in
                        Stepper("\(name): \(prefs.adjust[name, default: 0]) min",
                                value: Binding(get: { prefs.adjust[name, default: 0] },
                                               set: { prefs.adjust[name] = $0 }),
                                in: -30...30)
                    }
                }
                Section("Hijri date") {
                    Stepper("Offset: \(model.hijriOffset) days", value: $model.hijriOffset, in: -2...2)
                }
            }
            .formStyle(.grouped)
            .tabItem { Label("Prayer", systemImage: "clock") }

            Form {
                Section("Notifications") {
                    Toggle("Notify at prayer time", isOn: $prefs.notify)
                        .onChange(of: prefs.notify) { _, on in if on { Alerts.shared.enable() } }
                    Picker("Remind me before", selection: $prefs.reminder) {
                        Text("Off").tag(0)
                        ForEach([5, 10, 15, 30], id: \.self) { Text("\($0) minutes").tag($0) }
                    }
                }
                Section("Adhan audio") {
                    LabeledContent("File", value: prefs.adhanPath.isEmpty
                                   ? "System sound" : URL(fileURLWithPath: prefs.adhanPath).lastPathComponent)
                    HStack {
                        Button("Choose audio…") { chooseAudio() }
                        Button("Play") { Alerts.shared.play() }
                        Button("Stop") { Alerts.shared.stop() }
                        if !prefs.adhanPath.isEmpty { Button("Reset") { prefs.adhanPath = "" } }
                    }
                }
                Text("Alerts fire while PrayerBar is running, so turn on Open at login in General.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .formStyle(.grouped)
            .tabItem { Label("Alerts", systemImage: "bell") }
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
