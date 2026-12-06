import Foundation

/// The moments of a day the watch shows. Suhoor is the reminder before Imsak (or before Fajr where they are the same).
public enum Moment: String, Codable, CaseIterable, Sendable {
    case suhoor, imsak, fajr, sunrise, dhuhr, asr, maghrib, isha

    public static let prayers: [Moment] = [.fajr, .dhuhr, .asr, .maghrib, .isha]
    /// The rows that have an alert setting.
    public static let settable: [Moment] = [.fajr, .sunrise, .dhuhr, .asr, .maghrib, .isha]
    public var isPrayer: Bool { Self.prayers.contains(self) }
}

public enum AlertMode: String, Codable, CaseIterable, Sendable {
    case adhan, chime, vibrate, silent, off

    /// Sunrise is never an adhan: it is off, or a silent notice.
    public static func allowed(for moment: Moment) -> [AlertMode] { moment == .sunrise ? [.off, .silent] : allCases }
}

public enum AsrChoice: String, Codable, CaseIterable, Sendable {
    case mosque, shafi, hanafi
    /// What to send as `asr=`; nothing keeps the local mosque's own Asr.
    public var query: String? { self == .mosque ? nil : rawValue }
}

public struct DayTimes: Equatable, Sendable {
    public let day: LocalDay
    public let hijri: HijriDate?
    /// A moment is missing where the sun does not rise or set (far north).
    public let times: [Moment: Date]

    public init(day: LocalDay, hijri: HijriDate?, times: [Moment: Date]) {
        self.day = day; self.hijri = hijri; self.times = times
    }

    public subscript(_ m: Moment) -> Date? { times[m] }

    /// Imsak only counts as its own moment when it is before Fajr. Where the server gives the same time, "Suhoor ends at Fajr".
    public var separateImsak: Date? {
        guard let i = times[.imsak], let f = times[.fajr], f.timeIntervalSince(i) >= 60 else { return nil }
        return i
    }
    /// What the Suhoor reminder counts back from.
    public var suhoorMark: Date? { separateImsak ?? times[.fajr] }
}

public struct PlaceInfo: Equatable, Codable, Sendable {
    public var city: String, state: String, country: String, countryCode: String
    public var latitude: Double, longitude: Double
    public var qibla: Double
    public var timeZoneID: String
    /// The server's answer: shown, never stored as a setting or sent back.
    public var methodID: String, methodName: String

    public init(city: String, state: String, country: String, countryCode: String, latitude: Double, longitude: Double, qibla: Double, timeZoneID: String, methodID: String, methodName: String) {
        self.city = city; self.state = state; self.country = country; self.countryCode = countryCode
        self.latitude = latitude; self.longitude = longitude; self.qibla = qibla; self.timeZoneID = timeZoneID
        self.methodID = methodID; self.methodName = methodName
    }

    public var timeZone: TimeZone { TimeZone(identifier: timeZoneID) ?? .current }
    /// "state, country" without the parts that repeat the city.
    public var region: String {
        var out: [String] = []
        for p in [state, country] where !p.isEmpty && p != city && !out.contains(p) { out.append(p) }
        return out.joined(separator: ", ")
    }
    /// The name for a small screen: the city, without a leading "Wilayah Persekutuan" (Malaysian federal territory) that the API puts in front.
    public var shortName: String {
        guard !city.isEmpty else { return region.isEmpty ? "Your place" : region }
        let prefix = "Wilayah Persekutuan "
        return city.hasPrefix(prefix) && city.count > prefix.count ? String(city.dropFirst(prefix.count)) : city
    }
}

public struct Timetable: Equatable, Sendable {
    public var place: PlaceInfo
    /// Sorted by day, no repeats.
    public var days: [DayTimes]

    public init(place: PlaceInfo, days: [DayTimes]) { self.place = place; self.days = days.sorted { $0.day < $1.day } }

    public func day(_ d: LocalDay) -> DayTimes? { days.first { $0.day == d } }
    public var lastDay: LocalDay? { days.last?.day }

    /// The Hijri date shown and used for Ramadan, moved by the user's moon-sighting adjustment (+1 = the Hijri calendar runs a day ahead).
    public func hijri(on d: LocalDay, adjust: Int) -> HijriDate? {
        if let h = day(d.adding(days: adjust))?.hijri { return h }
        guard let base = day(d)?.hijri ?? days.last(where: { $0.day <= d })?.hijri else { return nil }
        // Past the edge of the saved days: count on, treating the month as 30 days.
        var (y, m, n) = (base.year, base.month, base.day + adjust)
        if n < 1 { n += 30; m -= 1; if m < 1 { m = 12; y -= 1 } }
        if n > 30 { n -= 30; m += 1; if m > 12 { m = 1; y += 1 } }
        return HijriDate(y, m, n)
    }

    public func isRamadan(_ d: LocalDay, adjust: Int) -> Bool { hijri(on: d, adjust: adjust)?.isRamadan ?? false }
}
