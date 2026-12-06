import Foundation

/// A calendar day at the chosen place (no time, no zone).
public struct LocalDay: Hashable, Comparable, Codable, Sendable, CustomStringConvertible {
    public let year: Int, month: Int, day: Int

    public init(_ year: Int, _ month: Int, _ day: Int) { self.year = year; self.month = month; self.day = day }

    /// "2026-12-6" (the API does not pad) or "2026-12-06".
    public init?(_ text: String) {
        let parts = text.split(separator: "-").map { Int($0) }
        guard parts.count == 3, let y = parts[0], let m = parts[1], let d = parts[2], (1...12).contains(m), (1...31).contains(d) else { return nil }
        self.init(y, m, d)
    }

    public init(_ date: Date, in zone: TimeZone) {
        let c = Self.calendar(zone).dateComponents([.year, .month, .day], from: date)
        self.init(c.year!, c.month!, c.day!)
    }

    public static func calendar(_ zone: TimeZone) -> Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = zone
        return c
    }

    private static let utc = TimeZone(secondsFromGMT: 0)!

    /// The wall-clock time on this day at the place. A time skipped by a clock change rolls forward.
    public func date(hour: Int, minute: Int, in zone: TimeZone) -> Date? {
        Self.calendar(zone).date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))
    }

    public func adding(days: Int) -> LocalDay {
        LocalDay(Self.calendar(Self.utc).date(byAdding: .day, value: days, to: noonUTC)!, in: Self.utc)
    }

    /// Noon UTC, for date formatting that must not shift the day.
    public var noonUTC: Date { date(hour: 12, minute: 0, in: Self.utc)! }
    public var firstOfMonth: LocalDay { LocalDay(year, month, 1) }
    public var monthKey: String { String(format: "%04d-%02d", year, month) }
    public var description: String { String(format: "%04d-%02d-%02d", year, month, day) }
    public var isFriday: Bool { Self.calendar(Self.utc).component(.weekday, from: noonUTC) == 6 }

    public static func < (a: LocalDay, b: LocalDay) -> Bool { (a.year, a.month, a.day) < (b.year, b.month, b.day) }
}

public struct HijriDate: Hashable, Codable, Sendable {
    public let year: Int, month: Int, day: Int
    public init(_ year: Int, _ month: Int, _ day: Int) { self.year = year; self.month = month; self.day = day }
    public init?(_ text: String) {
        guard let d = LocalDay(text) else { return nil }
        self.init(d.year, d.month, d.day)
    }
    public var isRamadan: Bool { month == 9 }
    public static let monthNames = ["Muharram", "Safar", "Rabi al-Awwal", "Rabi al-Thani", "Jumada al-Ula", "Jumada al-Akhirah",
                                    "Rajab", "Shaban", "Ramadan", "Shawwal", "Dhu al-Qadah", "Dhu al-Hijjah"]
    /// The month's name in the watch's language where the website has it, English otherwise.
    public var monthName: String {
        switch month {
        case 1: String(localized: "Muharram")
        case 2: String(localized: "Safar")
        case 3: String(localized: "Rabi al-Awwal")
        case 4: String(localized: "Rabi al-Thani")
        case 5: String(localized: "Jumada al-Ula")
        case 6: String(localized: "Jumada al-Akhirah")
        case 7: String(localized: "Rajab")
        case 8: String(localized: "Shaban")
        case 9: String(localized: "Ramadan")
        case 10: String(localized: "Shawwal")
        case 11: String(localized: "Dhu al-Qadah")
        case 12: String(localized: "Dhu al-Hijjah")
        default: ""
        }
    }
}
