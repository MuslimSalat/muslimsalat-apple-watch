import SwiftUI
import SalatCore

struct SettingsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let s = model.settings
        Group {
            if let name = model.timetable?.place.methodName, !name.isEmpty {
                Card(back: Theme.goldSoft, padding: 6, alignment: .center) { Whose(mosque: name, color: Theme.gold, size: 10.5, lines: nil) }
            }
            link(.location, "Location", location, "location.fill")
            link(.method, "Method", s.method == nil ? "My local mosque" : (s.methodName ?? "Chosen by you"), "location.north.circle")
            link(.asr, "Asr", s.asr == .mosque ? "My local mosque" : s.asr == .hanafi ? "Hanafi" : "Standard", "sun.horizon")
            link(.alerts, "Alerts", !s.alertsOnWatch ? "iPhone only" : s.commonMode?.title ?? "Mixed", (s.commonMode ?? .vibrate).icon)
            link(.ramadan, "Ramadan", s.suhoorMinutes == 0 ? "Suhoor reminder off" : "Suhoor \(s.suhoorMinutes) min", "moon.fill")
            link(.display, "Display", s.clock == .system ? "Time: like watch" : s.clock == .h12 ? "Time: 12-hour" : "Time: 24-hour", "gearshape")
            link(.iphone, "iPhone", phone, "iphone")
            link(.about, "About", model.updateState.newer == nil ? "Version \(model.installedVersion) · privacy" : "Update available", "info.circle")
        }
        .page("Settings")
    }

    private var location: String {
        let name = model.timetable?.place.shortName ?? model.settings.chosenPlace?.city ?? ""
        if model.settings.automaticLocation { return name.isEmpty ? "Automatic" : "\(name) · automatic" }
        return name.isEmpty ? "Choose a place" : name
    }

    private var phone: String {
        guard let at = model.phoneReceivedAt else { return "Not synced" }
        return model.settings.usePhoneSettings ? "Synced \(Format.time(at, zone: .current, style: model.settings.clock))" : "Not using"
    }

    private func link(_ r: Route, _ name: String, _ sub: String, _ icon: String) -> some View {
        Item(name: name, sub: sub, icon: icon) { model.path.append(r) }
    }
}

struct MethodView: View {
    @Environment(AppModel.self) private var model
    @State private var asking: CalculationMethod?

    var body: some View {
        let chosen = model.settings.method
        Group {
            Item(name: "Automatic", sub: "My local mosque", trail: .none, selected: chosen == nil) {
                model.change { $0.method = nil; $0.methodName = nil }
            }
            if chosen == nil, let name = model.timetable?.place.methodName { Whose(mosque: name, lines: nil) }
            if let chosen {
                Item(name: model.settings.methodName ?? chosen, sub: "Chosen by you", trail: .none, selected: true) {}
                Label2("Replaces your local mosque’s timetable.", 10.5, Theme.gold, .medium, center: true)
            }
            if model.methods.isEmpty {
                Label2("Connect once to see the other methods.", 10.5, Theme.muted, center: true)
            }
            LazyVStack(spacing: Theme.n(4)) {
                ForEach(model.methods.filter { $0.id != chosen }) { m in
                    Item(name: m.name, sub: m.verified == true ? "Verified" : "", trail: .none) { asking = m }
                }
            }
        }
        .page("Method")
        .task { await model.loadMethods() }
        .sheet(item: $asking) { m in
            ScrollView {
                VStack(spacing: Theme.n(5)) {
                    Text("Use \(m.name)?").font(Theme.serif(14)).foregroundStyle(Theme.ink).multilineTextAlignment(.center)
                    Label2("It replaces your local mosque’s timetable.", 11, Theme.muted, center: true)
                    Pill(label: "Keep Automatic", height: 31) { asking = nil }
                    Pill(label: "Use it", kind: .grey, height: 29) {
                        model.change { $0.method = m.id; $0.methodName = m.name }
                        asking = nil
                    }
                }
                .padding(.horizontal, Theme.n(8))
            }
            .containerBackground(Theme.navy, for: .navigation)
        }
    }
}

struct AsrView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let asr = model.settings.asr
        Group {
            option(.mosque, "Automatic", "As my local mosque")
            if asr == .shafi { Label2("Replaces your local mosque’s Asr.", 10.5, Theme.gold, .medium, center: true) }
            option(.shafi, "Standard", "Shafi’i, Maliki, Hanbali")
            option(.hanafi, "Hanafi", "Later Asr")
            if asr == .hanafi { Label2("Replaces your local mosque’s Asr.", 10.5, Theme.gold, .medium, center: true) }
            if asr == .mosque, let t = model.timetable, let at = t.day(LocalDay(model.now(), in: t.place.timeZone))?[.asr] {
                Label2("Today at your mosque: \(Format.short(at, zone: t.place.timeZone, style: model.settings.clock))", 10.5, Theme.muted, center: true)
            }
        }
        .page("Asr")
    }

    private func option(_ a: AsrChoice, _ name: String, _ sub: String) -> some View {
        Item(name: name, sub: model.settings.asr == a && a != .mosque ? "Chosen by you" : sub, trail: .none, selected: model.settings.asr == a) {
            model.change { $0.asr = a }
        }
    }
}

struct AlertsView: View {
    @Environment(AppModel.self) private var model
    @State private var testing = false

    var body: some View {
        let s = model.settings
        Group {
            if model.notificationsDenied {
                Card(back: Theme.redSoft) { Label2("Alerts are off. Turn them on in Settings › Notifications › MuslimSalat.", 10.5, Theme.red, .semibold) }
            }
            Item(name: "Set all prayers", icon: "checkmark") { model.path.append(.alertMode(nil)) }
            ForEach(Moment.settable, id: \.self) { m in
                Item(name: AlertWording.name(m), value: s.mode(m).title, icon: s.mode(m).icon) { model.path.append(.alertMode(m)) }
            }
            Item(name: "Remind before", value: s.preReminderMinutes == 0 ? "Off" : "\(s.preReminderMinutes) min") { model.path.append(.reminder) }
            SwitchRow(name: "Alerts on watch", sub: "Off = iPhone only", on: bind(\.alertsOnWatch))
            SwitchRow(name: "Break through Focus", sub: "Time Sensitive", on: bind(\.breakThroughFocus))
            Item(name: "Adhan length", value: s.adhanLength == .full ? "Full" : "Opening", sub: "", trail: .none) {
                model.change { $0.adhanLength = $0.adhanLength == .full ? .opening : .full }
            }
            Pill(label: testing ? "Wait 5 seconds…" : "Test alert", kind: .grey, icon: "bell", height: 30) { Task { await test() } }
            if s.alertsOnWatch, let until = model.plan.until {
                Card(back: Theme.greenSoft) {
                    Label2("Set until \(Format.shortDay(until))", 12, Theme.green, .semibold)
                    Label2("Topped up in the background. Works offline.", 10.5, Theme.muted)
                }
            }
            Card { Label2("A watch alert cannot play the adhan by itself. Tap it to listen. Silent Mode keeps taps quiet.", 10.5, Theme.muted) }
        }
        .page("Alerts")
        .task { await model.checkNotificationStatus() }
    }

    private func bind(_ key: WritableKeyPath<AppSettings, Bool>) -> Binding<Bool> {
        Binding(get: { model.settings[keyPath: key] }, set: { v in model.change { $0[keyPath: key] = v } })
    }

    private func test() async {
        guard await model.requestNotifications() else { return }
        testing = true
        await NotificationService.shared.test(mode: model.settings.commonMode ?? model.settings.mode(.fajr), breakThroughFocus: model.settings.breakThroughFocus)
        try? await Task.sleep(for: .seconds(6))
        testing = false
    }
}

struct AlertModeView: View {
    @Environment(AppModel.self) private var model
    /// nil: all five prayers.
    let moment: Moment?

    var body: some View {
        let current = moment.map { model.settings.mode($0) } ?? model.settings.commonMode
        Group {
            ForEach(AlertMode.allowed(for: moment ?? .fajr), id: \.self) { mode in
                Item(name: mode == .vibrate ? "Vibrate only" : mode == .silent ? "Silent notification" : mode.title, sub: sub(mode), icon: mode.icon, trail: .none, selected: current == mode) {
                    model.change { s in if let moment { s.setMode(mode, for: moment) } else { s.setAll(mode) } }
                    if !model.path.isEmpty { model.path.removeLast() }
                }
            }
            if moment == .sunrise { Label2("Sunrise ends the time for Fajr. It never calls the adhan.", 10.5, Theme.muted, center: true) }
        }
        .page(moment.map { AlertWording.name($0) } ?? "All prayers")
    }

    private func sub(_ m: AlertMode) -> String {
        switch m {
        case .adhan: "Tap, then listen"
        case .chime: "Tap and watch tone"
        case .vibrate: "Tap"
        case .silent: "No tap, no sound"
        case .off: ""
        }
    }
}

struct ReminderView: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        Group {
            ForEach(AppSettings.preReminderChoices, id: \.self) { minutes in
                Item(name: minutes == 0 ? "Off" : "\(minutes) minutes", trail: .none, selected: model.settings.preReminderMinutes == minutes) {
                    model.change { $0.preReminderMinutes = minutes }
                    if !model.path.isEmpty { model.path.removeLast() }
                }
            }
        }
        .page("Reminder")
    }
}

struct StepperCard: View {
    let label: String
    let value: String
    var note: String = ""
    let less: (() -> Void)?
    let more: (() -> Void)?
    var body: some View {
        Card(padding: 7, spacing: 4, alignment: .center) {
            Label2(label, 11.5, Theme.muted, .semibold, center: true)
            HStack(spacing: Theme.n(6)) {
                round("minus", "Less", less)
                Text(value).font(Theme.serif(17)).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity)
                round("plus", "More", more)
            }
            if !note.isEmpty { Label2(note, 10, Theme.muted, center: true) }
        }
        .accessibilityElement(children: .contain)
    }
    private func round(_ icon: String, _ name: String, _ action: (() -> Void)?) -> some View {
        Button { action?() } label: {
            Image(systemName: icon).font(Theme.ui(14, .bold)).foregroundStyle(action == nil ? Theme.dim : Theme.gold)
                .frame(width: Theme.n(32), height: Theme.n(32)).background(Theme.card2, in: Circle())
        }
        .buttonStyle(.plain).disabled(action == nil).accessibilityLabel("\(name): \(label)")
    }
}

struct RamadanView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let s = model.settings
        let choices = AppSettings.suhoorChoices
        let i = choices.firstIndex(of: s.suhoorMinutes) ?? 2
        Group {
            StepperCard(label: "Suhoor reminder", value: s.suhoorMinutes == 0 ? "Off" : "\(s.suhoorMinutes) min", note: "before \(hasImsak ? "Imsak" : "Fajr")",
                        less: i > 0 ? { model.change { $0.suhoorMinutes = choices[i - 1] } } : nil,
                        more: i < choices.count - 1 ? { model.change { $0.suhoorMinutes = choices[i + 1] } } : nil)
            if hasImsak {
                SwitchRow(name: "Imsak alert", on: Binding(get: { model.settings.imsakAlert }, set: { v in model.change { $0.imsakAlert = v } }))
            } else {
                Card { Label2("Here Imsak is Fajr: suhoor ends at Fajr, so there is no separate Imsak alert.", 10.5, Theme.muted) }
            }
            StepperCard(label: "Hijri adjustment", value: adjustment(s.hijriAdjust), note: today,
                        less: s.hijriAdjust > -2 ? { model.change { $0.hijriAdjust -= 1 } } : nil,
                        more: s.hijriAdjust < 2 ? { model.change { $0.hijriAdjust += 1 } } : nil)
            Label2("Ramadan starts by local moon sighting, which can differ by a day or two.", 10.5, Theme.muted, center: true)
        }
        .page("Ramadan")
    }

    private var hasImsak: Bool {
        guard let t = model.timetable else { return true }
        let now = LocalDay(model.now(), in: t.place.timeZone)
        return t.days.first { $0.day >= now }?.separateImsak != nil
    }
    private var today: String {
        guard let t = model.timetable, let h = t.hijri(on: LocalDay(model.now(), in: t.place.timeZone), adjust: model.settings.hijriAdjust) else { return "" }
        return "Today: \(h.day) \(h.monthName)"
    }
    private func adjustment(_ v: Int) -> String {
        if v == 0 { return "0 days" }
        return "\(v > 0 ? "+" : "−")\(abs(v)) day\(abs(v) == 1 ? "" : "s")"
    }
}

struct DisplayView: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        Group {
            Label2("Time format", 11, Theme.muted, .semibold).frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, Theme.n(4))
            option(.system, "Like the watch", "")
            option(.h12, "12-hour", "3:55 pm")
            option(.h24, "24-hour", "15:55")
        }
        .page("Display")
    }
    private func option(_ c: ClockStyle, _ name: String, _ sub: String) -> some View {
        Item(name: name, sub: sub, trail: .none, selected: model.settings.clock == c) { model.change { $0.clock = c } }
    }
}

struct PhoneView: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        Group {
            SwitchRow(name: "Use iPhone settings", sub: "Place, method, Asr, alerts", on: Binding(get: { model.settings.usePhoneSettings }, set: { model.usePhoneSettings($0) }))
            if let at = model.phoneReceivedAt {
                Card(back: Theme.greenSoft) {
                    Label2("Received \(Format.time(at, zone: .current, style: model.settings.clock))", 12, Theme.green, .semibold)
                    Label2("Changing a setting here switches this off.", 10.5, Theme.muted)
                }
            } else {
                Card { Label2("Nothing received yet. Open MuslimSalat on your iPhone to send its settings.", 10.5, Theme.muted) }
            }
            Label2("The watch works on its own too, without the iPhone.", 10.5, Theme.muted, center: true)
        }
        .page("iPhone")
    }
}

struct AboutView: View {
    @Environment(AppModel.self) private var model
    @State private var details: UpdateSheet?
    var body: some View {
        Group {
            Image("logo").resizable().scaledToFit().frame(width: Theme.n(38), height: Theme.n(38)).accessibilityHidden(true)
            Label2("MuslimSalat \(model.installedVersion)", 13, Theme.ink, .semibold, center: true)
            if let offer = model.updateState.newer {
                Item(name: "Update", sub: "\(offer.version) is available", icon: "arrow.down.to.line") { details = model.updateState.mustUpdate != nil ? .must : .available }
            }
            Card { Label2("Your place or location is sent to muslimsalat.com to get times. No account, no ads, no tracking.", 10.5, Theme.muted) }
            Label2(Config.privacyAddress, 10.5, Theme.gold, .semibold, center: true)
            Label2("Times and Qibla by muslimsalat.com. Fraunces and Amiri fonts, SIL Open Font License.", 9.5, Theme.dim, center: true)
        }
        .page("About")
        .sheet(item: $details) { UpdateSheetView(sheet: $0).environment(model) }
    }
}
