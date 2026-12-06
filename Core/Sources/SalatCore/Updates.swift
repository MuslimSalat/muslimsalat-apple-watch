import Foundation

/// `/api/apps.json` (SPEC §7).
public struct AppsInfo: Codable, Equatable, Sendable {
    public struct Notice: Codable, Equatable, Sendable {
        public let id: String
        public let text: String
        public let url: String?
        public init(id: String, text: String, url: String?) { self.id = id; self.text = text; self.url = url }
    }
    public struct Platform: Codable, Equatable, Sendable {
        public let latest: String?
        public let minimum: String?
        public let store_url: String?
        public let message: String?
    }
    public let data_version: String?
    public let notice: Notice?
    public let platforms: [String: Platform]
}

public enum Version {
    /// Numeric, part by part: 1.10.0 is newer than 1.9.0, and 1.0 equals 1.0.0.
    public static func isOlder(_ a: String, than b: String) -> Bool {
        let x = a.split(separator: ".").map { Int($0) ?? 0 }, y = b.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(x.count, y.count) {
            let (p, q) = (i < x.count ? x[i] : 0, i < y.count ? y[i] : 0)
            if p != q { return p < q }
        }
        return false
    }
}

/// What the app remembers about updates between launches.
public struct UpdateMemory: Codable, Equatable, Sendable {
    public var info: AppsInfo?
    public var etag: String?
    public var checkedAt: Date?
    public var dismissedVersion: String?
    public var seenNotices: [String] = []
    public init() {}

    /// The server asks for an hour between checks.
    public func shouldCheck(now: Date) -> Bool { checkedAt.map { now.timeIntervalSince($0) >= 3600 || now < $0 } ?? true }
    public var dataVersion: String? { info?.data_version }
}

/// Nothing here ever holds back a prayer time or an alert: it only decides which words to show.
public struct UpdateState: Equatable, Sendable {
    public struct Offer: Equatable, Sendable { public let version: String; public let message: String; public let url: String }
    /// Below the minimum: said on every launch.
    public var mustUpdate: Offer?
    /// A newer version, until dismissed.
    public var available: Offer?
    /// A newer version, dismissed or not: the About row.
    public var newer: Offer?
    public var notice: AppsInfo.Notice?

    public static func current(_ memory: UpdateMemory, installed: String, platform: String = Config.platform) -> UpdateState {
        var out = UpdateState()
        guard let info = memory.info else { return out }
        if let n = info.notice, !memory.seenNotices.contains(n.id) { out.notice = n }
        guard let p = info.platforms[platform] else { return out }
        func offer(_ version: String) -> Offer { Offer(version: version, message: p.message ?? "", url: p.store_url ?? "") }
        if let min = p.minimum, Version.isOlder(installed, than: min) {
            out.mustUpdate = offer(p.latest ?? min)
            out.newer = out.mustUpdate
        } else if let latest = p.latest, Version.isOlder(installed, than: latest) {
            out.newer = offer(latest)
            if memory.dismissedVersion != latest { out.available = out.newer }
        }
        return out
    }
}

public struct UpdateChecker: Sendable {
    public var client: APIClient
    public init(client: APIClient) { self.client = client }

    /// `dataChanged`: saved times and the methods list are out of date, so fetch them again and reschedule.
    /// A failed check changes nothing.
    public func check(_ memory: UpdateMemory, now: Date) async -> (memory: UpdateMemory, dataChanged: Bool) {
        var out = memory
        guard memory.shouldCheck(now: now) else { return (out, false) }
        do {
            let answer = try await client.appsInfo(etag: memory.info == nil ? nil : memory.etag)
            out.checkedAt = now
            guard let (info, etag) = answer else { return (out, false) }
            let changed = info.data_version != nil && info.data_version != memory.info?.data_version
            out.info = info
            out.etag = etag
            return (out, changed)
        } catch {
            return (memory, false)
        }
    }
}
