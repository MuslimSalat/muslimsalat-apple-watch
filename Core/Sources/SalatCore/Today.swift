import Foundation

public struct DayRow: Equatable, Sendable, Identifiable {
    public enum State: Equatable, Sendable { case past, current, next, upcoming }
    public let moment: Moment
    public let date: Date?
    public var state: State
    public let mode: AlertMode
    public let iftar: Bool
    public let jumuah: Bool
    public var id: String { moment.rawValue }
}

public struct Hero: Equatable, Sendable {
    public let moment: Moment
    public let day: LocalDay
    public let date: Date
    public let iftar: Bool
    public let jumuah: Bool
    /// Where the progress bar started: the moment before this one.
    public let since: Date?

    public func progress(_ now: Date) -> Double {
        guard let p = since, date > p else { return 0 }
        return min(1, max(0, now.timeIntervalSince(p) / date.timeIntervalSince(p)))
    }
}

/// The one line under the countdown.
public enum Foot: Equatable, Sendable {
    case almostTime
    /// In Ramadan, before an Imsak that is earlier than Fajr.
    case stopEatingSoon(fajr: Date)
    case suhoorEndsAtFajr
    case fajrEndsSuhoor
    case friday(fajr: Date)
    case ishaThenTomorrow
    case current(Moment, since: Date, friday: Bool)
    /// Between sunrise and Dhuhr.
    case fajrWas(Date)
    case none
}

/// Everything the Today screen and the complications show about "now".
public struct Today: Equatable, Sendable {
    public let day: LocalDay
    public let hijri: HijriDate?
    public let ramadan: Bool
    public let rows: [DayRow]
    public let hero: Hero?
    public let current: Moment?
    public let foot: Foot

    /// What can be counted down to: the five prayers, and Imsak in Ramadan where it is its own time.
    public static func targets(_ t: Timetable, _ s: AppSettings, day: LocalDay) -> [(Moment, Date, LocalDay)] {
        guard let x = t.day(day) else { return [] }
        var m: [(Moment, Date, LocalDay)] = Moment.prayers.compactMap { p in x[p].map { (p, $0, day) } }
        if t.isRamadan(day, adjust: s.hijriAdjust), let i = x.separateImsak { m.append((.imsak, i, day)) }
        return m
    }

    public static func make(_ t: Timetable, _ s: AppSettings, now: Date) -> Today? {
        let zone = t.place.timeZone
        let date = LocalDay(now, in: zone)
        guard let d = t.day(date) else { return nil }
        let ramadan = t.isRamadan(date, adjust: s.hijriAdjust)

        let around = (-1...3).map { date.adding(days: $0) }
        let all = around.flatMap { targets(t, s, day: $0) }.sorted { $0.1 < $1.1 }
        // The boundaries the progress bar can start from also include sunrise.
        var bounds = all
        for day in around { if let x = t.day(day)?[.sunrise] { bounds.append((.sunrise, x, day)) } }
        bounds.sort { $0.1 < $1.1 }

        var hero: Hero?
        if let next = all.first(where: { $0.1 > now }) {
            let isRamadanDay = t.isRamadan(next.2, adjust: s.hijriAdjust)
            hero = Hero(moment: next.0, day: next.2, date: next.1, iftar: isRamadanDay && next.0 == .maghrib,
                        jumuah: next.0 == .dhuhr && next.2.isFriday, since: bounds.last { $0.1 <= now }?.1)
        }

        // The prayer whose time it is. Fajr's time ends at sunrise.
        let passed = bounds.last { $0.1 <= now && $0.0 != .imsak }
        let current: (Moment, Date, LocalDay)? = passed.flatMap { $0.0 == .sunrise ? nil : $0 }

        func row(_ m: Moment, _ at: Date?) -> DayRow {
            var state: DayRow.State = .upcoming
            if let hero, hero.day == date, hero.moment == m { state = .next }
            else if let current, current.2 == date, current.0 == m { state = .current }
            else if let at, at <= now { state = .past }
            let mode: AlertMode
            switch m {
            case .suhoor: mode = .chime
            case .imsak: mode = s.imsakAlert ? .chime : .off
            default: mode = s.mode(m)
            }
            return DayRow(moment: m, date: at, state: state, mode: mode, iftar: ramadan && m == .maghrib, jumuah: m == .dhuhr && date.isFriday)
        }
        var rows: [DayRow] = []
        if ramadan {
            if s.suhoorMinutes > 0, let mark = d.suhoorMark { rows.append(row(.suhoor, mark.addingTimeInterval(-60 * Double(s.suhoorMinutes)))) }
            if let i = d.separateImsak { rows.append(row(.imsak, i)) }
        }
        for m in [Moment.fajr, .sunrise, .dhuhr, .asr, .maghrib, .isha] { rows.append(row(m, d[m])) }

        var foot: Foot = .none
        if let hero {
            let heroDay = t.day(hero.day)
            let heroRamadan = t.isRamadan(hero.day, adjust: s.hijriAdjust)
            if hero.moment == .imsak, let f = heroDay?[.fajr] { foot = .stopEatingSoon(fajr: f) }
            else if hero.moment == .fajr, heroRamadan, heroDay?.separateImsak.map({ $0 <= now }) == true { foot = .fajrEndsSuhoor }
            else if hero.moment == .fajr, heroRamadan, heroDay?.separateImsak == nil, hero.date.timeIntervalSince(now) < 4 * 3600 { foot = .suhoorEndsAtFajr }
            else if hero.date.timeIntervalSince(now) <= 300 { foot = .almostTime }
            else if hero.jumuah, current == nil, let f = d[.fajr] { foot = .friday(fajr: f) }
            else if let c = current, c.0 == .isha, hero.moment == .fajr { foot = .ishaThenTomorrow }
            else if let c = current { foot = .current(c.0, since: c.1, friday: c.0 == .dhuhr && c.2.isFriday) }
            else if let f = d[.fajr], f <= now { foot = .fajrWas(f) }
        }
        return Today(day: date, hijri: t.hijri(on: date, adjust: s.hijriAdjust), ramadan: ramadan, rows: rows, hero: hero, current: current?.0, foot: foot)
    }

    /// The moments at which the screen's words change: what a complication timeline is built from.
    public static func changes(_ t: Timetable, _ s: AppSettings, from: Date, count: Int) -> [Date] {
        let zone = t.place.timeZone
        let first = LocalDay(from, in: zone)
        var marks: [Date] = []
        for i in -1...6 {
            let day = first.adding(days: i)
            marks += targets(t, s, day: day).map(\.1)
            if let r = t.day(day)?[.sunrise] { marks.append(r) }
            if let midnight = day.date(hour: 0, minute: 0, in: zone) { marks.append(midnight) }
        }
        return Array(Set(marks.filter { $0 > from })).sorted().prefix(count).map { $0 }
    }
}
