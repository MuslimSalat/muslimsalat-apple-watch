import Foundation

public enum Format {
    private static func formatter(_ zone: TimeZone, _ locale: Locale) -> DateFormatter {
        let f = DateFormatter()
        f.locale = locale
        f.timeZone = zone
        return f
    }

    public static func uses24Hour(_ style: ClockStyle, locale: Locale = .current) -> Bool {
        switch style {
        case .h12: return false
        case .h24: return true
        case .system: return !(DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: locale) ?? "").contains("a")
        }
    }

    /// "3:55 pm" or "15:55", as read at the place.
    public static func time(_ date: Date, zone: TimeZone, style: ClockStyle, locale: Locale = .current) -> String {
        if uses24Hour(style, locale: locale) { return short(date, zone: zone, style: .h24, locale: locale) }
        let f = formatter(zone, locale)
        f.dateFormat = "h:mm a"
        f.amSymbol = "am"; f.pmSymbol = "pm"
        return f.string(from: date)
    }

    /// "3:55" or "15:55": for rows and titles where am and pm would crowd.
    public static func short(_ date: Date, zone: TimeZone, style: ClockStyle, locale: Locale = .current) -> String {
        let f = formatter(zone, Locale(identifier: "en_US_POSIX"))
        f.dateFormat = uses24Hour(style, locale: locale) ? "HH:mm" : "h:mm"
        return f.string(from: date)
    }

    /// "2:03:12"; under ten minutes "4:59".
    public static func countdown(_ seconds: TimeInterval) -> String {
        let s = max(0, Int(seconds.rounded(.up)))
        if s < 600 { return String(format: "%d:%02d", s / 60, s % 60) }
        return String(format: "%d:%02d:%02d", s / 3600, s / 60 % 60, s % 60)
    }

    /// "in 2 h 3 min": for lists and the always-on screen, where seconds do not tick.
    public static func roughly(_ seconds: TimeInterval) -> String {
        let m = max(1, Int(seconds / 60))
        if m < 60 { return "in \(m) min" }
        return m % 60 == 0 ? "in \(m / 60) h" : "in \(m / 60) h \(m % 60) min"
    }

    /// "Sunday 6 December".
    public static func day(_ d: LocalDay, locale: Locale = .current) -> String {
        let f = formatter(TimeZone(secondsFromGMT: 0)!, locale)
        f.setLocalizedDateFormatFromTemplate("EEEEdMMMM")
        return f.string(from: d.noonUTC)
    }

    /// "Wed 16 Dec".
    public static func shortDay(_ d: LocalDay, locale: Locale = .current) -> String {
        let f = formatter(TimeZone(secondsFromGMT: 0)!, locale)
        f.setLocalizedDateFormatFromTemplate("EEEdMMM")
        return f.string(from: d.noonUTC)
    }

    public static func hijri(_ h: HijriDate) -> String { "\(h.day) \(h.monthName) \(h.year)" }
}
