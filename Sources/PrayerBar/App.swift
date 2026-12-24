import Adhan
import ServiceManagement
import SwiftUI

@main
struct PrayerBarApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var model = AppModel()

    var body: some Scene {
        Window("PrayerBar", id: "main") { MainView(model: model) }
            .windowStyle(.hiddenTitleBar)
            .windowResizability(.contentSize)

        MenuBarExtra {
            MenuPanel(model: model)
        } label: {
            Image(systemName: "moon.stars.fill")
            Text(model.menuTitle)
        }
        .menuBarExtraStyle(.window)

        Settings { SettingsView(model: model) }
    }
}

/// Keeps the menu bar countdown alive after the window is closed.
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}

struct TimesList: View {
    let model: AppModel
    var compact = false

    var body: some View {
        let current = model.pickedDay == nil ? model.countdown?.current.name : nil
        let tint = Theme.sky(current)[1]
        VStack(spacing: 2) {
            ForEach(model.timeline.filter { !compact || Theme.prayers.contains($0.name) }) { row in
                let main = Theme.prayers.contains(row.name)
                let active = row.name == current
                HStack(spacing: 10) {
                    Image(systemName: Theme.icon[row.name] ?? "clock")
                        .frame(width: 22)
                        .foregroundStyle(active ? tint : .secondary)
                    Text(row.name).font(main ? .body.weight(.semibold) : .callout)
                    if let arabic = Theme.arabic[row.name] { Text(arabic).foregroundStyle(.secondary) }
                    if Theme.noPrayer.contains(row.name) {
                        Text("no prayer").font(.caption2)
                            .padding(.horizontal, 6).padding(.vertical, 1)
                            .background(Color.orange.opacity(0.18), in: Capsule())
                    }
                    Spacer()
                    Text(model.time(row.date))
                        .font(.system(main ? .body : .callout, design: .rounded).monospacedDigit())
                }
                .foregroundStyle(main || active ? .primary : .secondary)
                .padding(.horizontal, 10)
                .padding(.vertical, main ? 6 : 3)
                .background(active ? tint.opacity(0.22) : .clear, in: RoundedRectangle(cornerRadius: 9))
                .accessibilityElement(children: .combine)
            }
        }
    }
}

struct MainView: View {
    @Bindable var model: AppModel
    @State private var showQibla = false
    @State private var showMonth = false
    @State private var showEvents = false

    var body: some View {
        VStack(spacing: 0) {
            SkyHero(model: model, height: 250, top: 30)
            VStack(spacing: 12) {
                TimesList(model: model)
                RamadanBanner(model: model)
                HStack(spacing: 8) {
                    ForEach(model.extras) { item in
                        VStack(spacing: 3) {
                            Image(systemName: Theme.icon[item.name] ?? "clock").foregroundStyle(.secondary)
                            Text(item.name).font(.caption).foregroundStyle(.secondary)
                            Text(model.time(item.date)).font(.system(.body, design: .rounded).weight(.semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
                    }
                }
                HStack {
                    Button { step(-1) } label: { Image(systemName: "chevron.left") }
                        .accessibilityLabel("Previous day")
                    DatePicker("Date", selection: $model.selectedDate, displayedComponents: .date).labelsHidden()
                    Button { step(1) } label: { Image(systemName: "chevron.right") }
                        .accessibilityLabel("Next day")
                    if model.pickedDay != nil { Button("Today") { model.pickedDay = nil } }
                    Spacer()
                    Button { showQibla = true } label: { Image(systemName: "location.north.line") }
                        .popover(isPresented: $showQibla) { QiblaView(model: model) }
                        .accessibilityLabel("Qibla")
                    Button { showMonth = true } label: { Image(systemName: "calendar") }
                        .sheet(isPresented: $showMonth) { TimetableView(model: model) }
                        .accessibilityLabel("Monthly timetable")
                    Button { showEvents = true } label: { Image(systemName: "moon.stars") }
                        .popover(isPresented: $showEvents) { EventsView(model: model) }
                        .accessibilityLabel("Islamic dates")
                    SettingsLink { Image(systemName: "gearshape") }.accessibilityLabel("Settings")
                }
                .buttonStyle(.borderless)
                if let status = model.status {
                    Text(status).font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding(14)
        }
        .frame(width: 380)
        .ignoresSafeArea(edges: .top)
    }

    private func step(_ days: Int) {
        let calendar = Calendar(identifier: .gregorian)
        model.selectedDate = calendar.date(byAdding: .day, value: days, to: model.selectedDate)!
    }
}

struct MenuPanel: View {
    let model: AppModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(spacing: 0) {
            SkyHero(model: model, height: 215, top: 12)
            VStack(spacing: 8) {
                TimesList(model: model, compact: true)
                Divider()
                HStack {
                    Button("Open PrayerBar") {
                        openWindow(id: "main")
                        NSApp.activate()
                    }
                    Spacer()
                    Button("Quit") { NSApp.terminate(nil) }
                }
                .buttonStyle(.borderless)
            }
            .padding(10)
        }
        .frame(width: 300)
        .onAppear { model.pickedDay = nil }
    }
}
