import SwiftUI
import WatchKit
import WidgetKit
import SalatCore

enum Route: Hashable {
    case qibla, settings, location, search, method, asr, alerts
    case alertMode(Moment?)
    case reminder, ramadan, display, iphone, about
}

/// A short-lived line on Today.
enum Flash: Equatable { case adhanStopped, timesUpdated, newPlace }

struct PlayingAdhan: Equatable, Identifiable {
    let moment: Moment
    let name: String
    let at: Date
    var id: Date { at }
}

@MainActor @Observable
final class AppModel {
    static let shared = AppModel()
    nonisolated static let refreshTaskID = "com.muslimsalat.refresh"

    let store: SharedStore
    let client: APIClient

    private(set) var settings: AppSettings
    private(set) var timetable: Timetable?
    private(set) var loading = false
    /// The last attempt found no network.
    private(set) var offline = false
    private(set) var serverError = false
    private(set) var locationDenied = false
    private(set) var notificationsDenied = false
    private(set) var updates: UpdateMemory
    private(set) var plan = AlertPlan(alerts: [], until: nil)
    private(set) var methods: [CalculationMethod] = []
    private(set) var phoneReceivedAt: Date?
    var flash: Flash?
    var playing: PlayingAdhan?
    var path: [Route] = []

    /// Added to the real time; only ever set by the debug launch arguments.
    private(set) var clockOffset: TimeInterval = 0
    func now(_ real: Date = Date()) -> Date { real.addingTimeInterval(clockOffset) }

    let player = AdhanPlayer()
    let location = LocationService()

    private var refreshing = false
    private var refreshAgain = false

    init(store: SharedStore = .standard, client: APIClient = APIClient()) {
        self.store = store
        self.client = client
        #if DEBUG
        DebugLaunch.prepare(store)
        clockOffset = DebugLaunch.clockOffset
        #endif
        let s = store.settings
        settings = s
        updates = store.updates
        timetable = store.timetable(s)
        methods = store.read([CalculationMethod].self, "methods.json") ?? []
        phoneReceivedAt = store.read(PhoneSettings.self, "phone.json").flatMap { $0.sentAt }.map { Date(timeIntervalSince1970: $0) }
        #if DEBUG
        if let route = DebugLaunch.route { path = route }
        #endif
    }

    var installedVersion: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0" }
    var updateState: UpdateState { UpdateState.current(updates, installed: installedVersion) }

    func today(at date: Date) -> Today? { timetable.flatMap { Today.make($0, settings, now: date) } }

    // MARK: - Life

    func start() async {
        NotificationCenter.default.addObserver(forName: .NSSystemTimeZoneDidChange, object: nil, queue: .main) { _ in
            Task { @MainActor in await AppModel.shared.timeZoneChanged() }
        }
        #if DEBUG
        await DebugLaunch.after(self)
        #endif
        await becameActive()
    }

    func becameActive() async {
        await checkNotificationStatus()
        guard settings.setUp else { return }
        await checkForUpdates()
        await followLocation()
        await refresh()
        scheduleBackgroundRefresh()
    }

    func backgroundRefresh() async {
        scheduleBackgroundRefresh()
        await checkForUpdates()
        await refresh()
    }

    func scheduleBackgroundRefresh() {
        WKApplication.shared().scheduleBackgroundRefresh(withPreferredDate: Date().addingTimeInterval(4 * 3600),
                                                         userInfo: Self.refreshTaskID as NSString) { _ in }
    }

    func timeZoneChanged() async {
        NSTimeZone.resetSystemTimeZone()
        await followLocation()
        let before = timetable?.place.timeZoneID
        await refresh()
        if before != nil { flash = .timesUpdated }
    }

    // MARK: - Times

    /// Shows what is saved at once, fetches what is missing or old, then sets the alerts again.
    func refresh(force: Bool = false) async {
        guard settings.timesQuery != nil else { timetable = nil; await reschedule(); return }
        if refreshing { refreshAgain = true; return }
        refreshing = true
        defer { refreshing = false }
        var forced = force
        repeat {
            refreshAgain = false
            guard let q = settings.timesQuery else { break }
            timetable = store.cache.timetable(q)
            loading = timetable == nil
            let result = await TimesStore(client: client, cache: store.cache).refresh(q, dataVersion: updates.dataVersion, now: now(), force: forced)
            forced = false
            // The settings may have moved on while we waited.
            if q != settings.timesQuery { refreshAgain = true; continue }
            timetable = result.timetable
            offline = result.offline
            serverError = result.error != nil && !result.offline
            loading = false
            await reschedule()
        } while refreshAgain
    }

    func reschedule() async {
        if let t = timetable, settings.setUp {
            plan = AlertPlan.make(t, settings, now: now())
        } else {
            plan = AlertPlan(alerts: [], until: nil)
        }
        // With a pretend clock the planned instants mean nothing to the system.
        if clockOffset == 0 { await NotificationService.shared.replace(with: plan, breakThroughFocus: settings.breakThroughFocus) }
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: - Settings

    /// Every change made on the watch goes through here.
    func change(fromPhone: Bool = false, _ edit: (inout AppSettings) -> Void) {
        var s = settings
        edit(&s)
        guard s != settings else { return }
        if !fromPhone && phoneReceivedAt != nil && s.usePhoneSettings == settings.usePhoneSettings && sharedWithPhone(s) != sharedWithPhone(settings) {
            s.usePhoneSettings = false
        }
        let refetch = s.timesQuery != settings.timesQuery
        settings = s
        store.settings = s
        if refetch {
            timetable = store.timetable(s)
            Task { await refresh() }
        } else {
            Task { await reschedule() }
        }
    }

    private func sharedWithPhone(_ s: AppSettings) -> [String] {
        [s.automaticLocation ? "auto" : (s.chosenPlace?.query ?? ""), s.method ?? "", s.asr.rawValue,
         Moment.settable.map { s.mode($0).rawValue }.joined(), "\(s.preReminderMinutes) \(s.suhoorMinutes) \(s.imsakAlert) \(s.hijriAdjust) \(s.clock.rawValue)"]
    }

    func receive(_ phone: PhoneSettings) {
        store.write(phone, "phone.json")
        phoneReceivedAt = phone.sentAt.map { Date(timeIntervalSince1970: $0) } ?? Date()
        guard settings.usePhoneSettings else { return }
        change(fromPhone: true) { phone.apply(to: &$0) }
    }

    func usePhoneSettings(_ on: Bool) {
        change(fromPhone: true) { s in
            s.usePhoneSettings = on
            if on, let phone = store.read(PhoneSettings.self, "phone.json") { phone.apply(to: &s) }
        }
        if on && settings.automaticLocation { Task { await followLocation() } }
    }

    // MARK: - Location

    /// With automatic location: take a new position when it has moved far enough, or into another city.
    @discardableResult
    func followLocation(askIfNeeded: Bool = false) async -> Bool {
        guard settings.automaticLocation else { return false }
        #if DEBUG
        if DebugLaunch.fixedPlace { return true }
        #endif
        guard location.isAuthorized || (askIfNeeded && !location.isDenied) else {
            locationDenied = location.isDenied
            return false
        }
        guard let here = await location.current() else {
            locationDenied = location.isDenied
            return false
        }
        locationDenied = false
        let text = Geo.placeText(here.latitude, here.longitude)
        var adopt = false
        switch Geo.move(from: settings.devicePlace, to: text) {
        case .adopt: adopt = true
        case .checkCity:
            if let known = timetable?.place, let there = try? await client.lookUp(text).place {
                adopt = there.city != known.city || there.methodID != known.methodID
            }
        case .stay: break
        }
        guard adopt else { return true }
        let before = timetable?.place.city
        var s = settings
        s.devicePlace = text
        settings = s
        store.settings = s
        await refresh()
        if let before, let after = timetable?.place.city, before != after { flash = .newPlace }
        return true
    }

    func lookUp(_ text: String) async throws -> Timetable { try await client.lookUp(text) }

    // MARK: - Methods and updates

    func loadMethods() async {
        guard methods.isEmpty, let (_, list) = try? await client.methods() else { return }
        methods = list
        store.write(list, "methods.json")
    }

    func checkForUpdates() async {
        let (memory, dataChanged) = await UpdateChecker(client: client).check(updates, now: Date())
        updates = memory
        store.updates = memory
        if dataChanged {
            // New methods or timetables: the saved list goes now; saved times are replaced as the new ones arrive.
            methods = []
            store.remove("methods.json")
            await refresh()
        }
    }

    func dismissUpdate() {
        guard let v = updateState.available?.version else { return }
        updates.dismissedVersion = v
        store.updates = updates
    }

    func sawNotice(_ id: String) {
        updates.seenNotices = Array((updates.seenNotices + [id]).suffix(20))
        store.updates = updates
    }

    // MARK: - Alerts

    func checkNotificationStatus() async { notificationsDenied = await NotificationService.shared.isDenied() }

    func requestNotifications() async -> Bool {
        let ok = await NotificationService.shared.request()
        notificationsDenied = !ok
        if ok { await reschedule() }
        return ok
    }

    func playAdhan(_ moment: Moment, at date: Date) {
        let friday = timetable.map { LocalDay(date, in: $0.place.timeZone).isFriday } ?? false
        let ramadan = timetable.map { $0.isRamadan(LocalDay(date, in: $0.place.timeZone), adjust: settings.hijriAdjust) } ?? false
        playing = PlayingAdhan(moment: moment, name: AlertWording.name(moment, friday: friday, ramadan: ramadan), at: date)
        player.start(moment, length: settings.adhanLength, volume: settings.adhanVolume) { [weak self] in self?.playing = nil }
    }

    func stopAdhan() {
        let was = playing != nil
        player.stop()
        playing = nil
        if was { flash = .adhanStopped }
    }

    func setVolume(_ v: Double) {
        player.setVolume(v)
        var s = settings
        s.adhanVolume = v
        settings = s
        store.settings = s
    }
}
