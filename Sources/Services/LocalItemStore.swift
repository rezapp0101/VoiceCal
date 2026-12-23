import Foundation

final class LocalItemStore {
    private let itemsURL: URL
    private let settingsKey = "voicecal.settings.v1"
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let folder = appSupport.appendingPathComponent("VoiceCal", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        self.itemsURL = folder.appendingPathComponent("items.json")

        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        self.decoder = dec

        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        self.encoder = enc
    }

    func loadItems() -> [VoiceCalendarItem] {
        guard let data = try? Data(contentsOf: itemsURL),
              let items = try? decoder.decode([VoiceCalendarItem].self, from: data) else {
            return []
        }
        return items.sorted { $0.eventDate < $1.eventDate }
    }

    func saveItems(_ items: [VoiceCalendarItem]) {
        guard let data = try? encoder.encode(items) else { return }
        try? data.write(to: itemsURL, options: [.atomic])
    }

    func loadSettings() -> AppSettings {
        guard let data = UserDefaults.standard.data(forKey: settingsKey),
              let settings = try? decoder.decode(AppSettings.self, from: data) else {
            return AppSettings()
        }
        return settings
    }

    func saveSettings(_ settings: AppSettings) {
        guard let data = try? encoder.encode(settings) else { return }
        UserDefaults.standard.set(data, forKey: settingsKey)
    }
}
