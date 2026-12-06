import SwiftUI
import WidgetKit
import AppIntents
import SalatCore

@main
struct SalatWidgets: WidgetBundle {
    init() { FontLoader.register() }
    var body: some Widget { NextPrayerWidget() }
}

enum CircleShows: String, AppEnum {
    case time, countdown
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Circle shows"
    static var caseDisplayRepresentations: [CircleShows: DisplayRepresentation] = [.time: "Prayer time", .countdown: "Countdown"]
}

struct NextPrayerIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Next prayer"
    static var description = IntentDescription("The next prayer, from the times saved on the watch.")
    @Parameter(title: "Circle shows", default: .time) var shows: CircleShows
    init() {}
    init(shows: CircleShows) { self.shows = shows }
}

struct PrayerEntry: TimelineEntry {
    struct Cell: Hashable { let name: String; let time: String; let hot: Bool }
    var date: Date
    var name = ""
    var time = ""
    var longTime = ""
    var heading = ""
    var inline = "MuslimSalat"
    var since: Date?
    var target: Date?
    var cells: [Cell] = []
    var shows: CircleShows = .time
    var relevance: TimelineEntryRelevance?

    var interval: ClosedRange<Date>? {
        guard let target else { return nil }
        let from = since ?? date
        return from < target ? from...target : nil
    }

    static func make(_ t: Timetable, _ s: AppSettings, at date: Date, shows: CircleShows) -> PrayerEntry? {
        guard let today = Today.make(t, s, now: date), let hero = today.hero else { return nil }
        let zone = t.place.timeZone
        let name = AlertWording.name(hero.moment, friday: hero.jumuah, ramadan: hero.iftar)
        let short = Format.short(hero.date, zone: zone, style: s.clock)
        let long = Format.time(hero.date, zone: zone, style: s.clock)
        var e = PrayerEntry(date: date)
        e.shows = shows
        e.name = hero.iftar ? "Iftar" : name
        e.time = short
        e.since = hero.since
        e.target = hero.date
        e.inline = hero.iftar ? "\(name) \(short)" : "\(name) \(long)"
        if today.ramadan, let h = today.hijri {
            e.heading = hero.iftar ? "Ramadan \(h.day) · Iftar" : hero.moment == .imsak ? "Imsak \(short)" : "Ramadan \(h.day)"
        } else {
            e.heading = "Next prayer"
        }
        if hero.moment == .imsak, let fajr = t.day(hero.day)?[.fajr] {
            e.longTime = "Fajr ends \(Format.short(fajr, zone: zone, style: s.clock))"
        } else {
            e.longTime = "\(hero.iftar ? "Maghrib" : name) \(long)"
        }
        e.cells = today.rows.filter { [.fajr, .dhuhr, .asr, .maghrib, .isha].contains($0.moment) }.map { row in
            let label = row.iftar ? "Iftar" : row.moment == .maghrib ? "Magh" : AlertWording.name(row.moment, friday: row.jumuah).replacingOccurrences(of: "Jumu’ah", with: "Jum")
            return Cell(name: label, time: row.date.map { Format.short($0, zone: zone, style: s.clock) } ?? "—", hot: row.moment == hero.moment && hero.day == today.day)
        }
        // The Smart Stack lifts the card for the half hour before the moment.
        let left = hero.date.timeIntervalSince(date)
        e.relevance = left <= 30 * 60 ? TimelineEntryRelevance(score: 100, duration: left) : TimelineEntryRelevance(score: 10)
        return e
    }

    static var sample: PrayerEntry {
        let now = Date()
        return PrayerEntry(date: now, name: "Maghrib", time: "3:55", longTime: "Maghrib 3:55 pm", heading: "Next prayer", inline: "Maghrib 3:55 pm",
                           since: now.addingTimeInterval(-1800), target: now.addingTimeInterval(7392),
                           cells: [Cell(name: "Fajr", time: "6:05", hot: false), Cell(name: "Dhuhr", time: "11:57", hot: false), Cell(name: "Asr", time: "1:37", hot: false),
                                   Cell(name: "Magh", time: "3:55", hot: true), Cell(name: "Isha", time: "5:33", hot: false)])
    }
}

struct Provider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> PrayerEntry { .sample }

    func snapshot(for configuration: NextPrayerIntent, in context: Context) async -> PrayerEntry {
        entries(configuration.shows, count: 1).first ?? .sample
    }

    func timeline(for configuration: NextPrayerIntent, in context: Context) async -> Timeline<PrayerEntry> {
        let list = entries(configuration.shows, count: 40)
        guard !list.isEmpty else {
            return Timeline(entries: [PrayerEntry(date: Date(), shows: configuration.shows)], policy: .after(Date().addingTimeInterval(3600)))
        }
        return Timeline(entries: list, policy: .atEnd)
    }

    /// One entry now, one at every change, and one half an hour before each, all from saved times.
    private func entries(_ shows: CircleShows, count: Int) -> [PrayerEntry] {
        let store = SharedStore.standard
        let s = store.settings
        guard let t = store.timetable(s) else { return [] }
        let now = Date()
        let changes = Today.changes(t, s, from: now, count: count)
        var marks = [now] + changes
        marks += changes.map { $0.addingTimeInterval(-30 * 60) }.filter { $0 > now }
        return Array(Set(marks)).sorted().prefix(count).compactMap { PrayerEntry.make(t, s, at: $0.addingTimeInterval(0.5), shows: shows) }
    }

    func recommendations() -> [AppIntentRecommendation<NextPrayerIntent>] {
        [AppIntentRecommendation(intent: NextPrayerIntent(shows: .time), description: "Next prayer"),
         AppIntentRecommendation(intent: NextPrayerIntent(shows: .countdown), description: "Countdown")]
    }
}

struct NextPrayerWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "com.muslimsalat.next", intent: NextPrayerIntent.self, provider: Provider()) { entry in
            NextPrayerView(entry: entry)
        }
        .configurationDisplayName("Next prayer")
        .description("Next prayer, its time and the countdown.")
        .supportedFamilies([.accessoryCircular, .accessoryCorner, .accessoryRectangular, .accessoryInline])
    }
}

struct NextPrayerView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.showsWidgetContainerBackground) private var inStack
    @Environment(\.widgetRenderingMode) private var rendering
    let entry: PrayerEntry

    private var gold: Color { rendering == .fullColor ? Theme.gold : .primary }

    var body: some View {
        Group {
            if entry.target == nil {
                empty
            } else {
                switch family {
                case .accessoryCircular: circular
                case .accessoryCorner: corner
                case .accessoryInline: Text(entry.inline)
                default: if inStack { stack } else { face }
                }
            }
        }
        .containerBackground(for: .widget) { Theme.card }
    }

    @ViewBuilder private var empty: some View {
        switch family {
        case .accessoryInline: Text("Open MuslimSalat")
        case .accessoryRectangular: Text("Open MuslimSalat to set your place.").font(.system(size: 13))
        default: Image(systemName: "moon.fill").foregroundStyle(gold).widgetAccentable()
        }
    }

    @ViewBuilder private var circular: some View {
        let inner = VStack(spacing: -1) {
            Text(entry.name).font(.system(size: 10, weight: .bold)).foregroundStyle(gold).widgetAccentable().lineLimit(1).minimumScaleFactor(0.6)
            Group {
                if entry.shows == .countdown, let target = entry.target { Text(timerInterval: entry.date...max(entry.date, target), countsDown: true) }
                else { Text(entry.time) }
            }
            .font(.system(size: 13, weight: .bold)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.55).multilineTextAlignment(.center)
        }
        .padding(.horizontal, 5)
        if let range = entry.interval {
            ProgressView(timerInterval: range, countsDown: false, label: { EmptyView() }, currentValueLabel: { inner })
                .progressViewStyle(.circular).tint(gold)
        } else {
            ZStack { AccessoryWidgetBackground(); inner }
        }
    }

    private var corner: some View {
        Text(entry.time)
            .font(.system(size: 17, weight: .bold)).minimumScaleFactor(0.6)
            .widgetCurvesContent(false)
            .widgetLabel {
                if let range = entry.interval {
                    ProgressView(timerInterval: range, countsDown: false, label: { Text(entry.name) }, currentValueLabel: { Text(entry.name) })
                        .tint(gold)
                } else {
                    Text(entry.name)
                }
            }
    }

    private var face: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(entry.heading.uppercased()).font(.system(size: 12, weight: .bold)).foregroundStyle(gold).widgetAccentable().lineLimit(1).minimumScaleFactor(0.7)
            Text(entry.longTime).font(.system(size: 16, weight: .bold)).lineLimit(1).minimumScaleFactor(0.6)
            if let target = entry.target {
                Text("in \(Text(timerInterval: entry.date...max(entry.date, target), countsDown: true))").font(.system(size: 12)).monospacedDigit().foregroundStyle(.secondary)
            }
            if let range = entry.interval {
                ProgressView(timerInterval: range, countsDown: false, label: { EmptyView() }, currentValueLabel: { EmptyView() }).tint(gold)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var stack: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(entry.heading.uppercased()).font(.system(size: 11, weight: .bold)).foregroundStyle(gold).widgetAccentable().lineLimit(1)
                Spacer(minLength: 2)
                if let target = entry.target {
                    Text(timerInterval: entry.date...max(entry.date, target), countsDown: true)
                        .font(.system(size: 11, weight: .medium)).monospacedDigit().foregroundStyle(Theme.muted).multilineTextAlignment(.trailing).frame(maxWidth: 62, alignment: .trailing)
                }
            }
            Text(entry.longTime).font(Theme.serif(16)).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.7)
            if let range = entry.interval {
                ProgressView(timerInterval: range, countsDown: false, label: { EmptyView() }, currentValueLabel: { EmptyView() }).tint(gold)
            }
            HStack(spacing: 0) {
                ForEach(entry.cells, id: \.self) { c in
                    VStack(spacing: 0) {
                        Text(c.name).font(.system(size: 9, weight: .bold)).foregroundStyle(c.hot ? gold : Theme.muted)
                        Text(c.time).font(.system(size: 10, weight: .bold)).foregroundStyle(c.hot ? gold : Theme.ink)
                    }
                    .lineLimit(1).minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }
}
