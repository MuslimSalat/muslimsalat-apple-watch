import SwiftUI
import SalatCore

struct LocationView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Group {
            SwitchRow(name: "Automatic", sub: "Follows your watch", on: Binding(get: { model.settings.automaticLocation }, set: { setAutomatic($0) }))
            if model.settings.automaticLocation && model.locationDenied {
                Label2("Location is off for MuslimSalat. Turn it on in Settings › Privacy & Security › Location Services, or search a city.", 10.5, Theme.muted, center: true)
            }
            Pill(label: "Search city", kind: .grey, icon: "magnifyingglass", height: 31) { model.path.append(.search) }
            if !model.settings.savedPlaces.isEmpty {
                Label2("Saved places", 11, Theme.muted, .semibold).frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, Theme.n(4)).padding(.top, Theme.n(3))
                ForEach(model.settings.savedPlaces) { p in
                    let current = !model.settings.automaticLocation && model.settings.chosenPlace?.query == p.query
                    Item(name: p.city, sub: current ? [p.region, "current"].filter { !$0.isEmpty }.joined(separator: " · ") : p.region, trail: .none, selected: current) {
                        model.change { $0.use(p) }
                    }
                    .swipeActions { Button(role: .destructive) { model.change { s in s.savedPlaces.removeAll { $0.query == p.query } } } label: { Image(systemName: "trash") } }
                }
            }
        }
        .page("Location")
    }

    private func setAutomatic(_ on: Bool) {
        guard on else {
            // Off means: stay with the place the watch is showing now.
            if let place = model.timetable?.place {
                let query = model.settings.devicePlace ?? place.shortName
                model.change { $0.use(SavedPlace(query: query, city: place.shortName, region: place.region)) }
            } else {
                model.path.append(.search)
            }
            return
        }
        model.change { $0.automaticLocation = true }
        Task {
            if await model.followLocation(askIfNeeded: true) == false && model.settings.devicePlace == nil { model.path.append(.search) }
        }
    }
}

struct SearchView: View {
    @Environment(AppModel.self) private var model
    /// First run takes the answer itself; elsewhere the screen goes back.
    var onUse: (() -> Void)?

    private enum Phase: Equatable { case asking, looking, found(PlaceInfo), missing, offline, failed }
    @State private var phase: Phase = .asking
    @State private var text = ""

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.n(6)) {
                if case .found(let place) = phase {
                    Card(padding: 9) {
                        Text(place.shortName).font(Theme.serif(18)).foregroundStyle(Theme.ink)
                        Label2(place.region, 12, Theme.gold, .semibold)
                        Whose(mosque: place.methodName, size: 10.5, lines: nil, center: false)
                    }
                    Pill(label: "Use this place") { use(place) }
                    Pill(label: "Search again", kind: .grey, height: 29) { phase = .asking }
                } else {
                    TextField("City or town", text: $text)
                        .textInputAutocapitalization(.words)
                        .onSubmit { Task { await search() } }
                    switch phase {
                    case .asking:
                        Label2("Speak, scribble or type the name of a city.", 11.5, Theme.muted, center: true)
                        if model.locationDenied { Label2("Location is off, so search sets your place.", 10.5, Theme.dim, center: true) }
                    case .looking:
                        Spinner(text: "Looking…")
                    case .missing:
                        outcome("magnifyingglass", "No place found", "Try another spelling, or add the country.")
                    case .offline:
                        outcome("wifi.slash", "No connection", "Search needs the internet. Saved places still work.")
                        if onUse == nil { Pill(label: "Saved places", kind: .grey) { model.path.removeLast() } }
                    case .failed:
                        outcome("exclamationmark.triangle", "Something went wrong", "muslimsalat.com did not answer. Try again.")
                        Pill(label: "Try again") { Task { await search() } }
                    case .found:
                        EmptyView()
                    }
                }
            }
            .padding(.horizontal, Theme.n(6))
        }
        .navigationTitle(isFound ? "Is this it?" : "Search")
        .navyPage()
        #if DEBUG
        .task {
            if let q = DebugLaunch.query { text = q; await search() }
        }
        #endif
    }

    private var isFound: Bool { if case .found = phase { true } else { false } }

    private func outcome(_ icon: String, _ title: String, _ words: String) -> some View {
        VStack(spacing: Theme.n(4)) {
            Image(systemName: icon).font(Theme.ui(22)).foregroundStyle(Theme.gold)
            Text(title).font(Theme.serif(15)).foregroundStyle(Theme.ink)
            Label2(words, 11, Theme.muted, center: true)
        }
    }

    private func search() async {
        let wanted = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !wanted.isEmpty else { return }
        phase = .looking
        do {
            phase = .found(try await model.lookUp(wanted).place)
        } catch APIError.notFound {
            phase = .missing
        } catch is APIError {
            phase = .failed
        } catch {
            phase = .offline
        }
    }

    private func use(_ place: PlaceInfo) {
        let query = text.trimmingCharacters(in: .whitespacesAndNewlines)
        model.change { $0.use(SavedPlace(query: query, city: place.shortName, region: place.region)) }
        if let onUse { onUse() } else if !model.path.isEmpty { model.path.removeLast() }
    }
}
