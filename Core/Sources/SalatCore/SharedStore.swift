import Foundation

/// Settings and saved times live in the app group, so the complications read what the app saved.
public struct SharedStore: Sendable {
    public let directory: URL

    public init(directory: URL) { self.directory = directory }

    public static var standard: SharedStore {
        let base = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Config.appGroup)
            ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return SharedStore(directory: base.appendingPathComponent("MuslimSalat", isDirectory: true))
    }

    public var cache: TimesCache { TimesCache(directory: directory.appendingPathComponent("times", isDirectory: true)) }

    public func read<T: Decodable>(_ type: T.Type, _ name: String) -> T? {
        guard let data = try? Data(contentsOf: directory.appendingPathComponent(name)) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    public func write<T: Encodable>(_ value: T, _ name: String) {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? JSONEncoder().encode(value).write(to: directory.appendingPathComponent(name), options: .atomic)
    }

    public func remove(_ name: String) { try? FileManager.default.removeItem(at: directory.appendingPathComponent(name)) }

    public var settings: AppSettings {
        get { read(AppSettings.self, "settings.json") ?? AppSettings() }
        nonmutating set { write(newValue, "settings.json") }
    }

    public var updates: UpdateMemory {
        get { read(UpdateMemory.self, "updates.json") ?? UpdateMemory() }
        nonmutating set { write(newValue, "updates.json") }
    }

    /// The saved times for the current settings.
    public func timetable(_ s: AppSettings) -> Timetable? { s.timesQuery.flatMap { cache.timetable($0) } }
}
