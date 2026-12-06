import SwiftUI
import WatchKit
import SalatCore

struct Dial: View {
    let heading: Double
    let qibla: Double
    var size: CGFloat = 122
    var body: some View {
        ZStack {
            ZStack {
                layer("qibla-throne"); layer("qibla-body"); layer("qibla-kaaba").rotationEffect(.degrees(qibla))
            }
            .rotationEffect(.degrees(-heading))
            layer("qibla-rete").rotationEffect(.degrees(40 - heading))
            layer("qibla-needle").rotationEffect(.degrees(qibla - heading))
            layer("qibla-hub")
        }
        .frame(width: Theme.n(size), height: Theme.n(size))
        .accessibilityHidden(true)
    }
    private func layer(_ name: String) -> some View { Image(name).resizable().scaledToFit() }
}

struct QiblaView: View {
    @Environment(AppModel.self) private var model
    @State private var compass = CompassService()
    @State private var showBearing = false
    @State private var wasFacing = false
    /// Keeps the dial turning the short way round past north.
    @State private var shown = 0.0

    var body: some View {
        Group {
            if let place = model.timetable?.place {
                if compass.available && compass.unsure && !showBearing {
                    Message(icon: "exclamationmark.triangle", title: "Compass unsure", words: "Move away from metal and magnets, then turn your wrist in a figure eight.") {
                        Pill(label: "Show the bearing", kind: .grey) { showBearing = true }
                    }
                } else {
                    dialPage(place)
                }
            } else {
                Message(icon: "location.north.circle", title: "Choose a place", words: "The Qibla direction depends on where you are.") {
                    Pill(label: "Search a city", icon: "magnifyingglass") { model.path.append(.search) }
                }
            }
        }
        .navigationTitle("Qibla")
        .navyPage()
        .onAppear { compass.start() }
        .onDisappear { compass.stop() }
    }

    private func dialPage(_ place: PlaceInfo) -> some View {
        let bearing = Int(place.qibla.rounded())
        let km = Geo.distanceToKaabaKm(place.latitude, place.longitude)
        let distance = Int(km.rounded()).formatted() + " km"
        let heading = showBearing || !compass.available ? nil : compass.heading
        let turn = heading.map { Geo.turn(heading: $0, qibla: place.qibla) }
        let facing = turn.map { abs($0) <= Geo.facingDegrees } ?? false
        return GeometryReader { g in
            ScrollView {
                VStack(spacing: Theme.n(2)) {
                    Spacer(minLength: 0)
                    Dial(heading: heading == nil ? 0 : shown, qibla: place.qibla, size: min(122, (g.size.height - Theme.n(51)) / Theme.k))
                        .background { if facing { Circle().fill(Theme.green.opacity(0.35)).blur(radius: Theme.n(11)).scaleEffect(1.08) } }
                    Spacer(minLength: 0)
                    if let turn {
                        Text(facing ? "Facing the Qibla" : "Turn \(turn > 0 ? "right" : "left") \(Int(abs(turn).rounded()))°")
                            .font(Theme.serif(15)).foregroundStyle(facing ? Theme.green : Theme.gold)
                        Label2(facing ? "A tap confirms it" : "\(bearing)° from north", 10.5, Theme.muted, center: true)
                    } else {
                        Text("\(bearing)° from north").font(Theme.serif(15)).foregroundStyle(Theme.ink)
                        Label2(compass.available ? "\(distance) to Makkah" : "\(distance) to Makkah · no compass", 10.5, Theme.muted, center: true)
                    }
                }
                .padding(.bottom, Theme.n(7))
                .frame(height: g.size.height)
                VStack(spacing: Theme.n(4)) {
                    ItemRow(name: "\(bearing)° from north", sub: "Clockwise, true north", icon: "location.north.circle", trail: .none)
                    ItemRow(name: distance, sub: "To the Kaaba, Makkah", icon: "location.fill", trail: .none)
                    ItemRow(name: "From \(place.shortName)", sub: model.settings.automaticLocation ? "Where you are" : "Your chosen place", trail: .none)
                    Label2("Hold the watch flat for a steady needle.", 10.5, Theme.muted, center: true)
                }
                .padding(.horizontal, Theme.n(6))
            }
        }
        // The dial page reaches the foot of the screen, so the details start out of sight.
        .ignoresSafeArea(edges: .bottom)
        .onChange(of: compass.heading, initial: true) { _, new in
            guard let new else { return }
            let step = Geo.turn(heading: shown, qibla: new)
            withAnimation(.easeOut(duration: 0.2)) { shown += step }
        }
        .onChange(of: facing) { _, now in
            if now && !wasFacing { WKInterfaceDevice.current().play(.success) }
            wasFacing = now
        }
        .accessibilityElement(children: .contain)
    }
}
