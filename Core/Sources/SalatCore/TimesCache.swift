import Foundation

public struct CachedMonth: Codable, Sendable {
    public var query: TimesQuery
    public var month: String
    public var fetchedAt: Date
    public var dataVersion: String?
    /// The watch's own zone when this was fetched: a change means travel, so fetch again.
    public var deviceZone: String?
    public var body: Data

    public init(query: TimesQuery, month: String, fetchedAt: Date, dataVersion: String?, deviceZone: String?, body: Data) {
        self.query = query; self.month = month; self.fetchedAt = fetchedAt; self.dataVersion = dataVersion; self.deviceZone = deviceZone; self.body = body
    }
}

/// Saved answers, one file per place-and-choice and month. Alerts are planned from here, never from the network.
public struct TimesCache: Sendable {
    public let directory: URL
    public init(directory: URL) { self.directory = directory }

    static func stem(_ q: TimesQuery) -> String {
        var hash: UInt64 = 0xcbf29ce484222325
        for byte in "\(q.place)\u{1}\(q.method ?? "")\u{1}\(q.asr ?? "")".utf8 { hash = (hash ^ UInt64(byte)) &* 0x100000001b3 }
        return String(format: "times-%016llx", hash)
    }

    func url(_ q: TimesQuery, month: String) -> URL { directory.appendingPathComponent("\(Self.stem(q))-\(month).json") }

    public func save(_ m: CachedMonth) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try JSONEncoder().encode(m).write(to: url(m.query, month: m.month), options: .atomic)
    }

    public func months(_ q: TimesQuery) -> [CachedMonth] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? []
        return names.filter { $0.hasPrefix(Self.stem(q)) }.compactMap { name in
            guard let data = try? Data(contentsOf: directory.appendingPathComponent(name)),
                  let m = try? JSONDecoder().decode(CachedMonth.self, from: data), m.query == q else { return nil }
            return m
        }.sorted { $0.month < $1.month }
    }

    /// Every saved day for this query. The place and method names come from the newest answer.
    public func timetable(_ q: TimesQuery) -> Timetable? {
        var days: [LocalDay: DayTimes] = [:]
        var place: PlaceInfo?
        for m in months(q).sorted(by: { $0.fetchedAt < $1.fetchedAt }) {
            guard let t = try? TimetableParser.parse(m.body) else { continue }
            place = t.place
            for d in t.days { days[d.day] = d }
        }
        guard let place, !days.isEmpty else { return nil }
        return Timetable(place: place, days: Array(days.values))
    }

    /// Drops months that ended long ago, and other places' files not touched for two months.
    public func prune(keeping q: TimesQuery, today: LocalDay, now: Date) {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? []
        let oldest = today.adding(days: -40).monthKey
        for name in names where name.hasPrefix("times-") {
            let file = directory.appendingPathComponent(name)
            guard let data = try? Data(contentsOf: file), let m = try? JSONDecoder().decode(CachedMonth.self, from: data) else {
                try? FileManager.default.removeItem(at: file); continue
            }
            if m.month < oldest || (m.query != q && now.timeIntervalSince(m.fetchedAt) > 60 * 86400) { try? FileManager.default.removeItem(at: file) }
        }
    }
}

public enum RefreshRule {
    /// The months alerts can need: a few days back (after-midnight Isha, Hijri adjustment) to three weeks ahead (so the next month arrives early).
    public static func months(today: LocalDay) -> [LocalDay] {
        var out: [LocalDay] = []
        for d in [today.adding(days: -3), today, today.adding(days: 21)] where !out.contains(d.firstOfMonth) { out.append(d.firstOfMonth) }
        return out
    }

    public static func isNeeded(_ saved: CachedMonth?, today: LocalDay, dataVersion: String?, deviceZone: String, now: Date, force: Bool) -> Bool {
        guard let saved else { return true }
        if force { return true }
        // The server changed a method or a timetable.
        if let dataVersion, saved.dataVersion != dataVersion { return true }
        // The watch travelled to another time zone.
        if let zone = saved.deviceZone, zone != deviceZone { return true }
        // A new month: fetch the current one again.
        if saved.month == today.monthKey, LocalDay(saved.fetchedAt, in: .current).monthKey < today.monthKey { return true }
        return now.timeIntervalSince(saved.fetchedAt) > 7 * 86400
    }
}

/// Fetches what is missing or out of date for a query. Old times are only replaced by new ones that arrived, so alerts never gap.
public struct TimesStore: Sendable {
    public var client: APIClient
    public var cache: TimesCache

    public init(client: APIClient, cache: TimesCache) { self.client = client; self.cache = cache }

    public struct Result: Sendable {
        public var timetable: Timetable?
        /// New answers were saved: reschedule.
        public var changed = false
        public var error: APIError?
        public var offline = false
    }

    public func refresh(_ q: TimesQuery, dataVersion: String?, now: Date, deviceZone: String = TimeZone.current.identifier, force: Bool = false) async -> Result {
        var out = Result()
        let zone = cache.timetable(q)?.place.timeZone ?? .current
        let today = LocalDay(now, in: zone)
        let saved = cache.months(q)
        for month in RefreshRule.months(today: today) {
            let old = saved.first { $0.month == month.monthKey }
            guard RefreshRule.isNeeded(old, today: today, dataVersion: dataVersion, deviceZone: deviceZone, now: now, force: force) else { continue }
            do {
                let (body, _) = try await client.month(q, month: month)
                try cache.save(CachedMonth(query: q, month: month.monthKey, fetchedAt: now, dataVersion: dataVersion, deviceZone: deviceZone, body: body))
                out.changed = true
            } catch let e as APIError {
                out.error = e
                break
            } catch {
                out.offline = true
                break
            }
        }
        cache.prune(keeping: q, today: today, now: now)
        out.timetable = cache.timetable(q)
        return out
    }
}
