import Adhan
import ServiceManagement
import SwiftUI

@main
struct PrayerBarApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var model = AppModel()

    var body: some Scene {
        Window("PrayerBar", id: "main") { MainView(model: model).localized() }
            .windowStyle(.hiddenTitleBar)
            .windowResizability(.contentSize)

        MenuBarExtra {
            MenuPanel(model: model).localized()
        } label: {
            Image(systemName: "moon.stars.fill")
            Text(model.menuTitle)
        }
        .menuBarExtraStyle(.window)

        Settings { SettingsView(model: model).localized() }
    }
}

/// Keeps the menu bar countdown alive after the window is closed.
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}

struct GlowRow: View {
    let tint: Color

    var body: some View {
        RoundedRectangle(cornerRadius: 9)
            .fill(tint.opacity(0.22))
            .phaseAnimator([0.0, 1.0]) { shape, phase in
                shape.overlay(RoundedRectangle(cornerRadius: 9).stroke(tint.opacity(0.2 + 0.5 * phase), lineWidth: 1.5))
            } animation: { _ in .easeInOut(duration: 1.4) }
    }
}

struct TimesList: View {
    let model: AppModel
    var compact = false
    @State private var appeared = false

    var body: some View {
        let current = model.pickedDay == nil ? model.countdown?.current.name : nil
        let tint = Theme.sky(current)[1]
        let rows = model.timeline.filter { !compact || Theme.prayers.contains($0.name) }
        VStack(spacing: 2) {
            ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                let main = Theme.prayers.contains(row.name)
                let active = row.name == current
                HStack(spacing: 10) {
                    Image(systemName: Theme.icon[row.name] ?? "clock")
                        .frame(width: 22)
                        .foregroundStyle(active ? tint : .secondary)
                    Text(L.t(row.name == "Sunset" ? "Before sunset" : row.name)).font(main ? .body.weight(.semibold) : .callout)
                    if L.lang != .ar, let arabic = Theme.arabic[row.name] { Text(arabic).foregroundStyle(.secondary) }
                    if Theme.noPrayer.contains(row.name) {
                        Text(L.t("no prayer")).font(.caption2)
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
                .background { if active { GlowRow(tint: tint) } }
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 14)
                .animation(.spring(response: 0.5, dampingFraction: 0.8).delay(Double(index) * 0.045), value: appeared)
                .accessibilityElement(children: .combine)
            }
        }
        .onAppear { appeared = true }
    }
}

struct MainView: View {
    @Bindable var model: AppModel
    @State private var showQibla = false
    @State private var showMonth = false
    @State private var showEvents = false
    @State private var showTracker = false
    @State private var showCalendar = false
    @State private var showTasbih = false
    @State private var showQuran = false
    @State private var showRamadan = false
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            // Left: the sky and the weather.
            VStack(spacing: 0) {
                SkyHero(model: model, height: 340, top: 30)
                WeatherCard(model: model)
                    .padding(14)
            }
            .frame(width: 380)
            // Right: prayer times and tools.
            VStack(spacing: 12) {
                TimesList(model: model)
                RamadanBanner(model: model)
                HStack(spacing: 8) {
                    ForEach(model.extras) { item in
                        VStack(spacing: 3) {
                            Image(systemName: Theme.icon[item.name] ?? "clock").foregroundStyle(.secondary)
                            Text(L.t(item.name)).font(.caption).foregroundStyle(.secondary)
                            Text(model.time(item.date)).font(.system(.body, design: .rounded).weight(.semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
                    }
                }
                HStack {
                    Button { step(-1) } label: { Image(systemName: "chevron.left") }
                        .accessibilityLabel(L.t("Previous day"))
                    DatePicker("Date", selection: $model.selectedDate, displayedComponents: .date).labelsHidden()
                    Button { step(1) } label: { Image(systemName: "chevron.right") }
                        .accessibilityLabel(L.t("Next day"))
                    if model.pickedDay != nil { Button(L.t("Today")) { model.pickedDay = nil } }
                    Spacer()
                    Button { showTracker = true } label: { Image(systemName: "checkmark.circle") }
                        .sheet(isPresented: $showTracker) { TrackerView(model: model).localized() }
                        .keyboardShortcut("t")
                        .accessibilityLabel(L.t("Prayer tracker"))
                    Button { showQibla = true } label: { Image(systemName: "location.north.line") }
                        .popover(isPresented: $showQibla) { QiblaView(model: model) }
                        .accessibilityLabel(L.t("Qibla"))
                    Button { showMonth = true } label: { Image(systemName: "calendar") }
                        .sheet(isPresented: $showMonth) { TimetableView(model: model) }
                        .accessibilityLabel(L.t("Monthly timetable"))
                    Button { showEvents = true } label: { Image(systemName: "moon.stars") }
                        .popover(isPresented: $showEvents) { EventsView(model: model) }
                        .accessibilityLabel(L.t("Islamic dates"))
                    Menu {
                        ForEach(Lang.allCases) { lang in
                            Button(lang.native) { Prefs.shared.lang = lang }
                        }
                    } label: { Image(systemName: "globe") }
                        .menuStyle(.borderlessButton)
                        .fixedSize()
                        .accessibilityLabel(L.t("Language"))
                    SettingsLink { Image(systemName: "gearshape") }.accessibilityLabel(L.t("Settings"))
                }
                .buttonStyle(.borderless)
                HStack {
                    Button(L.t("Hijri calendar")) { showCalendar = true }
                        .sheet(isPresented: $showCalendar) { HijriCalendarView(model: model).localized() }
                    Button(L.t("Ramadan")) { showRamadan = true }
                        .sheet(isPresented: $showRamadan) { RamadanView(model: model).localized() }
                    Button(L.t("Quran")) { showQuran = true }
                        .sheet(isPresented: $showQuran) { QuranView(model: model).localized() }
                    Button(L.t("Tasbih")) { showTasbih = true }
                        .sheet(isPresented: $showTasbih) { TasbihView(model: model).localized() }
                }
                if let status = model.status {
                    Text(status).font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding(14)
            .padding(.top, 24)
            .frame(width: 420)
        }
        .background(scheme == .dark ? Color(hex: 0x0B1630) : Color.clear)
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
            SkyHero(model: model, height: 310, top: 14)
            VStack(spacing: 8) {
                TimesList(model: model, compact: true)
                Divider()
                HStack {
                    Button(L.t("Open PrayerBar")) {
                        openWindow(id: "main")
                        NSApp.activate()
                    }
                    Spacer()
                    Button(L.t("Quit")) { NSApp.terminate(nil) }
                }
                .buttonStyle(.borderless)
            }
            .padding(10)
        }
        .frame(width: 320)
        .onAppear { model.pickedDay = nil }
    }
}
