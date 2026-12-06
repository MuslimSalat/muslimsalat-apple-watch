import SwiftUI
import SalatCore

struct TodayView: View {
    @Environment(AppModel.self) private var model
    @State private var page = 0

    var body: some View {
        Group {
            if model.timetable == nil {
                NoTimesView()
            } else {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let now = model.now(context.date)
                    if let t = model.timetable, let today = model.today(at: now) {
                        TabView(selection: $page) {
                            HeroPage(timetable: t, today: today, now: now).tag(0)
                            ListPage(timetable: t, today: today, now: now).tag(1)
                        }
                        .tabViewStyle(.verticalPage)
                    } else {
                        // Saved times that do not reach today.
                        NoTimesView()
                    }
                }
            }
        }
        .navyPage()
        .onAppear {
            #if DEBUG
            page = DebugLaunch.page
            #endif
        }
    }
}

private struct NoTimesView: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        if model.settings.timesQuery == nil {
            Message(icon: "location.slash", title: "Choose a place", words: "Search a city, or let the watch use its location.") {
                Pill(label: "Search a city", icon: "magnifyingglass") { model.path.append(.search) }
                Pill(label: "Location", kind: .grey) { model.path.append(.location) }
            }
        } else if model.loading {
            Spinner(text: "Getting times…", sub: model.settings.chosenPlace?.city ?? "")
        } else if model.serverError && !debugOffline {
            Message(icon: "exclamationmark.triangle", color: Theme.red, title: "Something went wrong", words: "muslimsalat.com did not answer. Saved times are kept.") {
                Pill(label: "Try again") { Task { await model.refresh() } }
                Pill(label: "Change place", kind: .plain, height: 24) { model.path.append(.location) }
            }
        } else {
            Message(icon: "wifi.slash", title: "Can’t get times", words: "Connect once so the watch can download them.") {
                Pill(label: "Try again") { Task { await model.refresh() } }
                Pill(label: "Change place", kind: .plain, height: 24) { model.path.append(.location) }
            }
        }
    }
    private var debugOffline: Bool {
        #if DEBUG
        return DebugLaunch.state == "offline"
        #else
        return false
        #endif
    }
}

/// The one thing said above the countdown. Warnings about alerts outrank news about the app.
private enum Notice1 {
    case alertsOff, endsSoon, savedTo(LocalDay), lastPlace, timesUpdated, newPlace, adhanStopped, mustUpdate, available
}

private struct HeroPage: View {
    @Environment(AppModel.self) private var model
    @Environment(\.isLuminanceReduced) private var dimmed
    let timetable: Timetable
    let today: Today
    let now: Date
    @State private var details: UpdateSheet?

    private var zone: TimeZone { timetable.place.timeZone }
    private var style: ClockStyle { model.settings.clock }

    private var notice: Notice1? {
        #if DEBUG
        switch DebugLaunch.state {
        case "noNotif": return .alertsOff
        case "runout": return .endsSoon
        case "offline": return timetable.lastDay.map { .savedTo($0) }
        case "locOff": return .lastPlace
        default: break
        }
        #endif
        if model.notificationsDenied && model.settings.alertsOnWatch { return .alertsOff }
        if model.settings.alertsOnWatch, let until = model.plan.until, until <= today.day.adding(days: 1), model.offline || model.serverError { return .endsSoon }
        if model.offline, let last = timetable.lastDay { return .savedTo(last) }
        if model.locationDenied && model.settings.automaticLocation { return .lastPlace }
        switch model.flash {
        case .adhanStopped: return .adhanStopped
        case .timesUpdated: return .timesUpdated
        case .newPlace: return .newPlace
        case nil: break
        }
        if model.updateState.mustUpdate != nil { return .mustUpdate }
        if model.updateState.available != nil { return .available }
        return nil
    }

    var body: some View {
        if dimmed { alwaysOn } else { lit }
    }

    private var heroName: String {
        guard let h = today.hero else { return "" }
        return AlertWording.name(h.moment, friday: h.jumuah, ramadan: h.iftar)
    }

    private var lit: some View {
        let notice = notice
        let banners = (today.ramadan ? 1 : 0) + (notice == nil ? 0 : 1)
        return VStack(spacing: Theme.n(2)) {
            HStack(spacing: Theme.n(3)) {
                if model.settings.automaticLocation && !model.locationDenied { Image(systemName: "location.fill").font(Theme.ui(8)) }
                Text(timetable.place.shortName).font(Theme.ui(11, .semibold)).lineLimit(1)
            }
            .foregroundStyle(Theme.muted)
            if let notice { banner(notice) }
            if today.ramadan, let h = today.hijri { Chip(text: "Ramadan \(h.day)", icon: "moon.fill") }
            Spacer(minLength: 0)
            if let hero = today.hero {
                if banners == 0 { Label2("Next prayer", 11, Theme.muted, .medium) }
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: Theme.n(6)) { name(hero); time(hero) }
                    VStack(spacing: 0) { name(hero); if banners < 2 { time(hero) } }
                }
                Text(Format.countdown(hero.date.timeIntervalSince(now)))
                    .font(Theme.serif(banners == 0 ? 35 : banners == 1 ? 30 : 27)).monospacedDigit()
                    .foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.7)
                    .accessibilityLabel(Format.roughly(hero.date.timeIntervalSince(now)))
                ProgressLine(fraction: hero.progress(now)).padding(.horizontal, Theme.n(12))
                Label2(footText, 11, Theme.muted, .medium, center: true).lineLimit(1).minimumScaleFactor(0.7)
            }
            Spacer(minLength: 0)
            Whose(mosque: timetable.place.methodName, lines: banners > 1 ? 1 : 2).padding(.horizontal, Theme.n(14))
        }
        .padding(.horizontal, Theme.n(8))
        .padding(.bottom, Theme.n(7))
        .ignoresSafeArea(edges: .bottom)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                // The bar paints a button with its tint, so a dark tint keeps the gold compass visible.
                Button { model.path.append(.qibla) } label: { Image(systemName: "location.north.circle").foregroundStyle(Theme.gold) }
                    .tint(Theme.card2)
                    .accessibilityLabel("Qibla")
            }
        }
        .sheet(item: $details) { UpdateSheetView(sheet: $0).environment(model) }
        .task(id: model.flash) {
            guard model.flash != nil else { return }
            try? await Task.sleep(for: .seconds(30))
            if !Task.isCancelled { model.flash = nil }
        }
    }

    private func name(_ h: Hero) -> some View {
        Text(heroName).font(Theme.serif(h.iftar ? 16 : 21)).foregroundStyle(Theme.gold).lineLimit(1).minimumScaleFactor(0.7)
    }
    private func time(_ h: Hero) -> some View {
        Text(Format.time(h.date, zone: zone, style: style)).font(Theme.ui(14, .semibold)).foregroundStyle(Theme.ink).lineLimit(1)
    }

    private var footText: String {
        func t(_ d: Date) -> String { Format.short(d, zone: zone, style: style) }
        if zone.secondsFromGMT(for: now) != TimeZone.current.secondsFromGMT(for: now) && !model.settings.automaticLocation {
            return "\(timetable.place.shortName) time is \(Format.time(now, zone: zone, style: style))"
        }
        switch today.foot {
        case .almostTime: return "Almost time"
        case .stopEatingSoon(let f): return "Stop eating soon · Fajr \(t(f))"
        case .suhoorEndsAtFajr: return "Suhoor ends at Fajr"
        case .fajrEndsSuhoor: return "Fajr ends suhoor"
        case .friday(let f): return "Friday · Fajr was \(t(f))"
        case .ishaThenTomorrow: return "Isha now · tomorrow’s Fajr"
        case .current(let m, let since, let friday):
            let n = AlertWording.name(m, friday: friday)
            return today.ramadan ? "\(n) now" : "\(n) now · since \(t(since))"
        case .fajrWas(let f): return "Fajr was \(t(f))"
        case .none: return ""
        }
    }

    @ViewBuilder private func banner(_ n: Notice1) -> some View {
        switch n {
        case .alertsOff: tap(Chip(text: "Alerts are off", icon: "bell.slash.fill", color: Theme.red, back: Theme.redSoft)) { model.path.append(.alerts) }
        case .endsSoon: tap(Chip(text: "Alerts end tomorrow", icon: "exclamationmark.triangle")) { Task { await model.refresh() } }
        case .savedTo(let d): tap(Chip(text: "Saved to \(Format.shortDay(d))", icon: "wifi.slash", color: Theme.ink, back: Theme.card2)) { Task { await model.refresh() } }
        case .lastPlace: tap(Chip(text: "Using last place", icon: "location", color: Theme.ink, back: Theme.card2)) { model.path.append(.location) }
        case .timesUpdated: Chip(text: "Times updated", icon: "checkmark", color: Theme.green, back: Theme.greenSoft)
        case .newPlace: Chip(text: "New place · updated", icon: "checkmark", color: Theme.green, back: Theme.greenSoft)
        case .adhanStopped: Chip(text: "Adhan stopped", icon: "checkmark", color: Theme.green, back: Theme.greenSoft)
        case .mustUpdate: tap(Chip(text: "Please update", icon: "exclamationmark.triangle", color: Theme.onGold, back: Theme.gold)) { details = .must }
        case .available:
            HStack(spacing: Theme.n(3)) {
                tap(Chip(text: "Update available", icon: "arrow.down.to.line", color: Theme.ink, back: Theme.card2)) { details = .available }
                Button { model.dismissUpdate() } label: {
                    Image(systemName: "xmark").font(Theme.ui(9, .bold)).foregroundStyle(Theme.ink).padding(Theme.n(5)).background(Theme.card2, in: Circle())
                }
                .buttonStyle(.plain).accessibilityLabel("Dismiss")
            }
        }
    }

    private func tap(_ chip: Chip, _ action: @escaping () -> Void) -> some View { Button(action: action) { chip }.buttonStyle(.plain) }

    /// Wrist down: dim, no seconds.
    private var alwaysOn: some View {
        VStack(spacing: Theme.n(3)) {
            if today.ramadan, let h = today.hijri { Label2("Ramadan \(h.day)", 11, Theme.hex(0xC99F36), .semibold) }
            if let hero = today.hero {
                Text(heroName).font(Theme.serif(hero.iftar ? 17 : 22)).foregroundStyle(Theme.hex(0xC99F36)).lineLimit(1).minimumScaleFactor(0.7)
                Text(Format.time(hero.date, zone: zone, style: style)).font(Theme.serif(30)).foregroundStyle(Theme.hex(0xD9D7D0))
                Label2(Format.roughly(hero.date.timeIntervalSince(now)), 12, Theme.dim, .medium)
                ProgressLine(fraction: hero.progress(now), color: Theme.hex(0x7A6428), track: Theme.hex(0x20233A), height: 3).padding(.horizontal, Theme.n(24)).padding(.top, Theme.n(6))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())
    }
}

struct PrayerRow: View {
    let name: String
    let time: String
    let state: DayRow.State
    var mode: AlertMode?
    var sub: String = ""
    var body: some View {
        let color: Color = state == .past ? Theme.dim : state == .current ? Theme.gold : Theme.ink
        let back: Color = state == .past ? .clear : state == .current ? Theme.goldSoft : state == .next ? Theme.card2 : Theme.card
        HStack(spacing: Theme.n(6)) {
            VStack(alignment: .leading, spacing: 0) {
                Text(name).font(Theme.ui(name.count > 12 ? 12.5 : 13.5, state == .current || state == .next ? .semibold : .medium)).foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.8)
                if !sub.isEmpty { Text(sub).font(Theme.ui(10.5)).foregroundStyle(state == .past ? Theme.dim : Theme.muted).lineLimit(1) }
            }
            Spacer(minLength: 0)
            if let mode { Image(systemName: mode == .off ? "bell.slash" : mode.icon).font(Theme.ui(9)).foregroundStyle(Theme.dim).accessibilityLabel(mode.title) }
            Text(time).font(Theme.ui(13.5, .semibold)).monospacedDigit().foregroundStyle(color).lineLimit(1)
        }
        .padding(.vertical, Theme.n(4.5)).padding(.horizontal, Theme.n(9))
        .frame(minHeight: Theme.n(27))
        .background(back, in: RoundedRectangle(cornerRadius: Theme.n(11), style: .continuous))
        .overlay { if state == .next { RoundedRectangle(cornerRadius: Theme.n(11), style: .continuous).strokeBorder(Theme.gold, lineWidth: 1.4) } }
        .accessibilityElement(children: .combine)
    }
}

private struct ListPage: View {
    @Environment(AppModel.self) private var model
    let timetable: Timetable
    let today: Today
    let now: Date

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: Theme.n(3)) {
                    ForEach(today.rows) { row in
                        PrayerRow(name: AlertWording.name(row.moment, friday: row.jumuah, ramadan: row.iftar),
                                  time: row.date.map { Format.short($0, zone: timetable.place.timeZone, style: model.settings.clock) } ?? "—",
                                  state: row.state, mode: row.moment == .suhoor || row.iftar ? (row.moment == .suhoor ? .chime : nil) : row.mode, sub: sub(row))
                            .id(row.moment)
                    }
                    VStack(spacing: Theme.n(2)) {
                        Label2(Format.day(today.day), 11.5, Theme.ink, .semibold, center: true)
                        if let h = today.hijri { Label2(Format.hijri(h), 11, Theme.muted, center: true) }
                        Whose(mosque: timetable.place.methodName, lines: nil)
                    }
                    .padding(.vertical, Theme.n(3))
                    .id("foot")
                    Pill(label: "Qibla \(Int(timetable.place.qibla.rounded()))°", kind: .grey, icon: "location.north.circle", height: 30) { model.path.append(.qibla) }
                    Pill(label: "Settings", kind: .grey, icon: "gearshape", height: 30) { model.path.append(.settings) }
                }
                .padding(.horizontal, Theme.n(6))
            }
            .onAppear {
                #if DEBUG
                if DebugLaunch.state == "listEnd" { proxy.scrollTo("foot", anchor: .center); return }
                #endif
                if let at = today.rows.firstIndex(where: { $0.state == .next || $0.state == .current }), at > 1 { proxy.scrollTo(today.rows[at - 1].moment, anchor: .top) }
            }
        }
        .navigationTitle(today.ramadan ? "Ramadan \(today.hijri?.day ?? 1)" : "Today")
    }

    private func sub(_ row: DayRow) -> String {
        guard today.ramadan else {
            if row.state == .next, let d = row.date { return Format.roughly(d.timeIntervalSince(now)) }
            return row.state == .current ? "Now" : ""
        }
        let imsak = today.rows.contains { $0.moment == .imsak }
        switch row.moment {
        case .suhoor: return "\(model.settings.suhoorMinutes) min to \(imsak ? "Imsak" : "Fajr")"
        case .imsak: return "Stop eating soon"
        case .fajr: return imsak ? "Ends suhoor" : "Suhoor ends at Fajr"
        case .maghrib: return "One alert"
        default:
            if row.state == .next, let d = row.date { return Format.roughly(d.timeIntervalSince(now)) }
            return row.state == .current ? "Now" : ""
        }
    }
}
