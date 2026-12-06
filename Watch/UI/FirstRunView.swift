import SwiftUI
import SalatCore

/// Welcome, place, alerts. Method and Asr stay automatic and are offered as "Change" on the summary.
struct FirstRunView: View {
    @Environment(AppModel.self) private var model

    enum Step: String { case welcome, phone, location, finding, search, found, alerts, refused, summary }
    @State private var step: Step = .welcome
    @State private var mode: AlertMode = .vibrate

    var body: some View {
        NavigationStack {
            content.navyPage()
        }
        .onAppear {
            #if DEBUG
            if let s = DebugLaunch.step.flatMap(Step.init) { step = s }
            #endif
        }
        #if DEBUG
        .task {
            if [.found, .summary].contains(DebugLaunch.step.flatMap(Step.init) ?? .welcome) {
                model.change(fromPhone: true) { $0.automaticLocation = true; $0.devicePlace = "51.5074,-0.1278" }
                await model.refresh()
            }
        }
        #endif
    }

    @ViewBuilder private var content: some View {
        switch step {
        case .welcome:
            screen {
                Image("logo").resizable().scaledToFit().frame(width: Theme.n(50), height: Theme.n(50)).accessibilityHidden(true)
                Text("MuslimSalat").font(Theme.serif(21)).foregroundStyle(Theme.ink)
                Label2("Prayer times and the call to prayer, on your wrist.", 12, Theme.muted, center: true)
                Pill(label: "Get started") { step = model.phoneReceivedAt != nil ? .phone : .location }
            }
        case .phone:
            screen {
                Image(systemName: "iphone").font(Theme.ui(20)).foregroundStyle(Theme.gold)
                Text("Set up on your iPhone").font(Theme.serif(15)).foregroundStyle(Theme.ink).multilineTextAlignment(.center)
                Label2("Your place, method and alerts", 11.5, Theme.muted, center: true)
                Pill(label: "Use iPhone settings", height: 31) {
                    model.usePhoneSettings(true)
                    Task { _ = await model.requestNotifications(); finish(change: false) }
                }
                Pill(label: "Set up here", kind: .grey, height: 28) { model.usePhoneSettings(false); step = .location }
            }
        case .location:
            screen {
                Dots(at: 1)
                Text("Where are you?").font(Theme.serif(17)).foregroundStyle(Theme.ink)
                Label2("Your place gives accurate prayer times.", 11.5, Theme.muted, center: true)
                Pill(label: "Use my location", icon: "location.fill") { Task { await useLocation() } }
                Pill(label: "Search a city", kind: .grey, icon: "magnifyingglass") { step = .search }
            }
        case .finding:
            Spinner(text: "Finding you…")
        case .search:
            SearchView { step = .found; Task { await model.refresh() } }
        case .found:
            screen {
                Dots(at: 1)
                if let place = model.timetable?.place {
                    Image(systemName: "checkmark").font(Theme.ui(18, .bold)).foregroundStyle(Theme.green)
                    Text(place.shortName).font(Theme.serif(21)).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.7)
                    Label2(place.region, 11, Theme.muted, center: true)
                    Whose(mosque: place.methodName, color: Theme.gold, lines: 3)
                    Pill(label: "Continue") { step = .alerts }
                    Pill(label: "Not here? Search", kind: .plain, height: 24) { step = .search }
                } else if model.loading {
                    Spinner(text: "Getting times…")
                } else {
                    Image(systemName: "wifi.slash").font(Theme.ui(22)).foregroundStyle(Theme.gold)
                    Text("Can’t get times").font(Theme.serif(15)).foregroundStyle(Theme.ink)
                    Label2("Connect once so the watch can download them.", 11, Theme.muted, center: true)
                    Pill(label: "Try again") { Task { await model.refresh() } }
                    Pill(label: "Continue", kind: .grey) { step = .alerts }
                }
            }
        case .alerts:
            ScrollView {
                VStack(spacing: Theme.n(4)) {
                    Dots(at: 2)
                    Label2("How should it call you?", 13, Theme.ink, .semibold, center: true)
                    choice(.vibrate, "Vibrate", "Tap on the wrist")
                    choice(.adhan, "Adhan", "Tap, then listen")
                    choice(.chime, "Chime", "Tap and watch tone")
                    Pill(label: "Continue") {
                        model.change { $0.setAll(mode) }
                        Task { step = await model.requestNotifications() ? .summary : .refused }
                    }
                }
                .padding(.horizontal, Theme.n(6))
            }
            .navigationTitle("Alerts")
        case .refused:
            Message(icon: "bell.slash", color: Theme.red, title: "Alerts are off", words: "Turn them on in Settings › Notifications › MuslimSalat.") {
                Pill(label: "Continue without", kind: .grey) { step = .summary }
            }
        case .summary:
            ScrollView {
                VStack(spacing: Theme.n(3)) {
                    Card(padding: 5, spacing: 1) {
                        line("Place", model.timetable?.place.shortName ?? model.settings.chosenPlace?.city ?? "—")
                        line("Method", "Local mosque")
                        line("Asr", "Local mosque")
                        line("Alerts", model.settings.commonMode?.title ?? "Mixed")
                    }
                    Whose(mosque: model.timetable?.place.methodName ?? "", color: Theme.gold, lines: 3)
                    Pill(label: "Done", height: 29) { finish(change: false) }
                    Pill(label: "Change", kind: .grey, height: 26) { finish(change: true) }
                }
                .padding(.horizontal, Theme.n(6))
            }
            .navigationTitle("All set")
        }
    }

    private func screen(@ViewBuilder _ inner: () -> some View) -> some View {
        ScrollView { VStack(spacing: Theme.n(5)) { inner() }.padding(.horizontal, Theme.n(8)) }
    }

    private func choice(_ m: AlertMode, _ name: String, _ sub: String) -> some View {
        Item(name: name, sub: sub, icon: m.icon, trail: .none, selected: mode == m) { mode = m }
    }

    private func line(_ key: String, _ value: String) -> some View {
        HStack(spacing: Theme.n(4)) {
            Text(key).font(Theme.ui(11)).foregroundStyle(Theme.muted)
            Spacer(minLength: 0)
            Text(value).font(Theme.ui(11.5, .semibold)).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(minHeight: Theme.n(16))
    }

    private func useLocation() async {
        step = .finding
        model.change { $0.automaticLocation = true }
        // Refused or unavailable: straight to search, never blocked.
        if await model.followLocation(askIfNeeded: true), model.settings.devicePlace != nil { step = .found }
        else { step = .search }
    }

    private func finish(change: Bool) {
        model.change(fromPhone: true) { $0.setUp = true }
        if change { model.path = [.settings] }
        Task { await model.becameActive() }
    }
}

private struct Dots: View {
    let at: Int
    var body: some View {
        HStack(spacing: Theme.n(4)) {
            ForEach(0..<3, id: \.self) { i in Capsule().fill(i == at ? Theme.gold : Theme.hex(0x56608C)).frame(width: Theme.n(i == at ? 14 : 5), height: Theme.n(5)) }
        }
        .accessibilityLabel("Step \(at + 1) of 3")
    }
}
