import Foundation
import Observation

/// Lokalny zapis danych (JSON w Application Support). Bez konta i bez serwera.
@MainActor
@Observable
final class BudzikStore {
    var budziki: [Budzik] = []
    var settings: AppSettings = AppSettings()

    private struct PersistedState: Codable {
        var budziki: [Budzik]
        var settings: AppSettings
    }

    private var fileURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return base.appendingPathComponent("budziki.json")
    }

    init() {
        load()
    }

    var upcoming: [Budzik] {
        budziki
            .filter { $0.isEnabled && $0.date > Date() }
            .sorted { $0.date < $1.date }
    }

    var inactive: [Budzik] {
        budziki
            .filter { !$0.isEnabled || $0.date <= Date() }
            .sorted { $0.date > $1.date }
    }

    func budziki(onDay day: Date) -> [Budzik] {
        budziki
            .filter { Calendar.current.isDate($0.date, inSameDayAs: day) }
            .sorted { $0.date < $1.date }
    }

    func add(_ budzik: Budzik) {
        budziki.append(budzik)
        save()
    }

    func update(_ budzik: Budzik) {
        guard let index = budziki.firstIndex(where: { $0.id == budzik.id }) else { return }
        budziki[index] = budzik
        save()
    }

    func remove(id: UUID) {
        budziki.removeAll { $0.id == id }
        save()
    }

    func saveSettings() {
        save()
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let state = try? JSONDecoder().decode(PersistedState.self, from: data) else {
            return
        }
        budziki = state.budziki
        settings = state.settings
    }

    private func save() {
        let state = PersistedState(budziki: budziki, settings: settings)
        guard let data = try? JSONEncoder().encode(state) else { return }
        let directory = fileURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? data.write(to: fileURL, options: .atomic)
    }
}
