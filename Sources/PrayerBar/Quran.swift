import SwiftUI

struct Surah: Codable, Identifiable {
    struct Verse: Codable, Identifiable {
        let id: Int
        let text: String
    }

    let id: Int
    let name: String
    let transliteration: String
    let verses: [Verse]

    static let all: [Surah] = {
        #if SWIFT_PACKAGE
        let bundle = Bundle.module
        #else
        let bundle = Bundle.main
        #endif
        return bundle.url(forResource: "quran", withExtension: "json")
            .flatMap { try? Data(contentsOf: $0) }
            .flatMap { try? JSONDecoder().decode([Surah].self, from: $0) } ?? []
    }()
}

struct QuranView: View {
    let model: AppModel
    @Environment(\.dismiss) private var dismiss
    @AppStorage("lastAyah") private var last = "1:1"
    @AppStorage("quranSize") private var size = 28.0
    @State private var selected: Int?
    @State private var query = ""
    @State private var marked = false

    private var found: [Surah] {
        Surah.all.filter {
            query.isEmpty
                || $0.transliteration.localizedCaseInsensitiveContains(query)
                || $0.name.contains(query)
                || String($0.id) == query
        }
    }

    private var lastParts: [Int] { last.split(separator: ":").compactMap { Int($0) } }
    private var current: Int { selected ?? lastParts.first ?? 1 }

    private var verses: [Surah.Verse] {
        let all = Surah.all.first { $0.id == current }?.verses ?? []
        return marked ? all.filter { Prefs.shared.bookmarks.contains("\(current):\($0.id)") } : all
    }

    var body: some View {
        VStack(spacing: 8) {
            HSplitView {
                surahList
                ayahList
            }
            toolbar
        }
        .padding(12)
        .frame(width: 760, height: 620)
    }

    private var surahList: some View {
        VStack {
            TextField(L.t("Search surah"), text: $query)
            List(found, selection: $selected) { s in
                Text("\(L.digits(String(s.id))). \(s.transliteration)  \(s.name)").tag(s.id)
            }
        }
        .frame(minWidth: 210, maxWidth: 260)
    }

    private var ayahList: some View {
        ScrollViewReader { proxy in
            List {
                ForEach(verses) { verse in
                    row(verse)
                }
            }
            .id(current)
            .onAppear {
                if lastParts.count == 2, lastParts[0] == current {
                    proxy.scrollTo(lastParts[1], anchor: .top)
                }
            }
        }
        .frame(minWidth: 450)
    }

    private func row(_ v: Surah.Verse) -> some View {
        let key = "\(current):\(v.id)"
        let bookmarked = Prefs.shared.bookmarks.contains(key)
        let translation = Prefs.shared.translation[key]

        return HStack(alignment: .top) {
            Button {
                Prefs.shared.bookmarks.formSymmetricDifference([key])
            } label: {
                Image(systemName: bookmarked ? "bookmark.fill" : "bookmark")
            }
            .buttonStyle(.borderless)

            VStack(spacing: 6) {
                Text("\(v.text) ﴿\(v.id)﴾")
                    .font(.system(size: size))
                    .lineSpacing(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .environment(\.layoutDirection, .rightToLeft)
                if let translation {
                    Text(translation).frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture { mark(v.id) }
        }
        .id(v.id)
        .listRowBackground(key == last ? Color.accentColor.opacity(0.12) : Color.clear)
    }

    /// Saves the reading position and counts the ayahs read towards today's goal.
    private func mark(_ ayah: Int) {
        let parts = lastParts
        let forward = parts.count == 2 && parts[0] == current && ayah >= parts[1]
        Prefs.shared.read[Tracker.key(model.today), default: 0] += forward ? ayah - parts[1] : 1
        last = "\(current):\(ayah)"
    }

    private var toolbar: some View {
        HStack {
            Text(L.t("Last read: %@", last))
            Toggle(L.t("Bookmarks"), isOn: $marked)
            Spacer()
            Button(L.t("Import translation…")) {
                if let t: [String: String] = pickJSON() {
                    Prefs.shared.translation = t
                }
            }
            Text(L.t("Text size"))
            Slider(value: $size, in: 20...48).frame(width: 140)
            Button(L.t("Done")) { dismiss() }
                .keyboardShortcut(.cancelAction)
        }
    }
}
