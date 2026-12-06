import Foundation

public struct AlertEvent: Equatable, Sendable, Identifiable {
    public enum Kind: Equatable, Sendable {
        case prayer(Moment)
        case sunrise
        case suhoor(minutes: Int)
        case imsak
        case reminder(Moment, minutes: Int)
    }
    /// "ms.2026-12-06.maghrib", "ms.2026-12-06.maghrib.pre": the same in the iPhone app, so one alert shows once.
    public let id: String
    public let kind: Kind
    public let day: LocalDay
    public let date: Date
    public let mode: AlertMode
    public let ramadan: Bool
    /// The time the text talks about: the prayer for a reminder, Imsak or Fajr for Suhoor.
    public let about: Date
    public let fajr: Date?
    /// Imsak is a separate, earlier moment on this day.
    public let hasImsak: Bool

    public var isIftar: Bool { ramadan && kind == .prayer(.maghrib) }
    public var isJumuah: Bool {
        switch kind { case .prayer(.dhuhr), .reminder(.dhuhr, _): return day.isFriday; default: return false }
    }
    public var playsAdhan: Bool { if case .prayer = kind { return mode == .adhan } else { return false } }
    public var moment: Moment {
        switch kind {
        case .prayer(let m), .reminder(let m, _): return m
        case .sunrise: return .sunrise
        case .suhoor: return .suhoor
        case .imsak: return .imsak
        }
    }
}

public enum Planner {
    public static func id(_ day: LocalDay, _ name: String) -> String { "ms.\(day).\(name)" }

    /// Every alert of the saved days from `from` to `to`, in time order. Anything switched off is left out.
    public static func events(_ t: Timetable, _ s: AppSettings, from: Date, to: Date) -> [AlertEvent] {
        var out: [AlertEvent] = []
        let zone = t.place.timeZone
        let first = LocalDay(from, in: zone).adding(days: -2), last = LocalDay(to, in: zone).adding(days: 2)
        for d in t.days where d.day >= first && d.day <= last {
            let ramadan = t.isRamadan(d.day, adjust: s.hijriAdjust)
            func add(_ name: String, _ kind: AlertEvent.Kind, _ date: Date, _ mode: AlertMode, about: Date? = nil) {
                guard mode != .off else { return }
                out.append(AlertEvent(id: id(d.day, name), kind: kind, day: d.day, date: date, mode: mode, ramadan: ramadan,
                                      about: about ?? date, fajr: d[.fajr], hasImsak: d.separateImsak != nil))
            }
            for m in Moment.prayers {
                // Iftar is the Maghrib alert, renamed: there is never a second one.
                guard let at = d[m] else { continue }
                add(m.rawValue, .prayer(m), at, s.mode(m))
                if s.preReminderMinutes > 0 && s.mode(m) != .off {
                    add("\(m.rawValue).pre", .reminder(m, minutes: s.preReminderMinutes), at.addingTimeInterval(-60 * Double(s.preReminderMinutes)), .chime, about: at)
                }
            }
            if let at = d[.sunrise] { add("sunrise", .sunrise, at, s.mode(.sunrise)) }
            if ramadan {
                // Suhoor and Imsak only remind: never an adhan.
                if s.suhoorMinutes > 0, let mark = d.suhoorMark { add("suhoor", .suhoor(minutes: s.suhoorMinutes), mark.addingTimeInterval(-60 * Double(s.suhoorMinutes)), .chime, about: mark) }
                if s.imsakAlert, let at = d.separateImsak { add("imsak", .imsak, at, .chime) }
            }
        }
        out.sort { ($0.date, $0.id) < ($1.date, $1.id) }
        return deduplicated(out).filter { $0.date >= from && $0.date <= to }
    }

    /// Two alerts in the same minute are one too many.
    static func deduplicated(_ events: [AlertEvent]) -> [AlertEvent] {
        var drop = Set<String>()
        for (i, a) in events.enumerated() {
            for b in events[(i + 1)...] {
                if b.date.timeIntervalSince(a.date) >= 60 { break }
                guard !drop.contains(a.id), !drop.contains(b.id) else { continue }
                switch (a.kind, b.kind) {
                // Far north, Isha can land on the next day's Fajr: Fajr is the one that matters.
                case (.prayer(.isha), .prayer(.fajr)): drop.insert(a.id)
                case (.prayer(.fajr), .prayer(.isha)): drop.insert(b.id)
                // A "before prayer" reminder at the Suhoor reminder's minute, or on top of a prayer, adds nothing.
                case (.reminder, .suhoor), (.reminder, .prayer), (.reminder, .imsak): drop.insert(a.id)
                case (.suhoor, .reminder), (.prayer, .reminder), (.imsak, .reminder): drop.insert(b.id)
                default: break
                }
            }
        }
        return events.filter { !drop.contains($0.id) }
    }
}

/// One alert as the system will show it.
public struct AlertText: Equatable, Sendable {
    public var title: String
    public var body: String
}

public enum AlertWording {
    public static func name(_ m: Moment, friday: Bool = false, ramadan: Bool = false) -> String {
        switch m {
        case .suhoor: return String(localized: "Suhoor")
        case .imsak: return String(localized: "Imsak")
        case .fajr: return String(localized: "Fajr")
        case .sunrise: return String(localized: "Sunrise")
        case .dhuhr: return friday ? String(localized: "Jumu’ah") : String(localized: "Dhuhr")
        case .asr: return String(localized: "Asr")
        case .maghrib: return ramadan ? String(localized: "Iftar — Maghrib") : String(localized: "Maghrib")
        case .isha: return String(localized: "Isha")
        }
    }

    public static func text(_ e: AlertEvent, place: PlaceInfo, style: ClockStyle) -> AlertText {
        let zone = place.timeZone
        let short = Format.short(e.date, zone: zone, style: style)
        func long(_ d: Date) -> String { Format.time(d, zone: zone, style: style) }
        func plain(_ d: Date) -> String { Format.short(d, zone: zone, style: style) }
        switch e.kind {
        case .prayer(let m):
            let name = name(m, friday: e.day.isFriday, ramadan: e.ramadan)
            if e.isIftar { return AlertText(title: name, body: String(localized: "\(short) · time to break the fast.")) }
            if e.isJumuah { return AlertText(title: "\(name) · \(short)", body: String(localized: "Time for the Friday prayer in \(place.shortName).")) }
            var body = String(localized: "Time for \(name) in \(place.shortName).")
            if e.ramadan && m == .fajr { body += " " + (e.hasImsak ? String(localized: "Fajr ends suhoor.") : String(localized: "Suhoor ends.")) }
            return AlertText(title: "\(name) · \(short)", body: body)
        case .sunrise:
            return AlertText(title: "\(name(.sunrise)) · \(short)", body: String(localized: "The time for Fajr has ended."))
        case .suhoor(let minutes):
            if e.hasImsak, let fajr = e.fajr {
                return AlertText(title: String(localized: "Suhoor reminder"), body: String(localized: "\(minutes) minutes until Imsak (\(plain(e.about))). Fajr is \(plain(fajr))."))
            }
            return AlertText(title: String(localized: "Suhoor reminder"), body: String(localized: "\(minutes) minutes until Fajr (\(plain(e.about))), when suhoor ends."))
        case .imsak:
            let fajr = e.fajr.map(plain) ?? ""
            return AlertText(title: "\(name(.imsak)) · \(short)", body: String(localized: "Stop eating soon. Fajr (\(fajr)) ends suhoor."))
        case .reminder(let m, let minutes):
            let name = name(m, friday: e.day.isFriday, ramadan: e.ramadan)
            return AlertText(title: String(localized: "\(name) in \(minutes) min"), body: String(localized: "\(name) is at \(long(e.about))."))
        }
    }
}

/// What is handed to the notification centre.
public struct PlannedAlert: Equatable, Sendable, Identifiable {
    public enum Category: String, Sendable { case adhan = "ADHAN", alert = "ALERT", reminder = "REMINDER", runOut = "RUNOUT" }
    public var id: String
    public var date: Date
    public var title: String
    public var body: String
    public var category: Category
    public var mode: AlertMode
    public var moment: Moment?
    public var sound: Bool { mode != .silent }

    public init(id: String, date: Date, title: String, body: String, category: Category, mode: AlertMode, moment: Moment?) {
        self.id = id; self.date = date; self.title = title; self.body = body; self.category = category; self.mode = mode; self.moment = moment
    }
}

public struct AlertPlan: Equatable, Sendable {
    public var alerts: [PlannedAlert]
    /// The last day with alerts set: "Set until Wed 16 Dec".
    public var until: LocalDay?

    public init(alerts: [PlannedAlert], until: LocalDay?) { self.alerts = alerts; self.until = until }

    /// The system keeps at most 64 waiting notifications; one is the "running out" warning and one is left for the test alert.
    public static let limit = 62
    public static let runOutID = "ms.runout"
    static let lookAhead: TimeInterval = 45 * 86400

    public static func make(_ t: Timetable, _ s: AppSettings, now: Date) -> AlertPlan {
        guard s.alertsOnWatch else { return AlertPlan(alerts: [], until: nil) }
        let all = Planner.events(t, s, from: now.addingTimeInterval(1), to: now.addingTimeInterval(lookAhead))
        let kept = Array(all.prefix(limit))
        var alerts = kept.map { e -> PlannedAlert in
            let text = AlertWording.text(e, place: t.place, style: s.clock)
            let category: PlannedAlert.Category
            switch e.kind {
            case .prayer: category = e.mode == .adhan ? .adhan : .alert
            default: category = .reminder
            }
            return PlannedAlert(id: e.id, date: e.date, title: text.title, body: text.body, category: category, mode: e.mode, moment: e.moment)
        }
        guard let last = kept.last else { return AlertPlan(alerts: [], until: nil) }
        // Warn on the evening before the last day that has alerts.
        let zone = t.place.timeZone
        let lastDay = LocalDay(last.date, in: zone)
        if let warn = lastDay.adding(days: -1).date(hour: 19, minute: 0, in: zone), warn > now {
            alerts.append(PlannedAlert(id: runOutID, date: warn, title: String(localized: "Keep your alerts"),
                                       body: String(localized: "Open MuslimSalat once. Alerts are set only until tomorrow."), category: .runOut, mode: .vibrate, moment: nil))
        }
        return AlertPlan(alerts: alerts.sorted { $0.date < $1.date }, until: lastDay)
    }
}
