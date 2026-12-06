#if DEBUG
import Foundation
import SalatCore

/// Launch arguments that put the app in a state, for checking screens in the simulator and taking store pictures.
///   -ms.reset 1                forget everything
///   -ms.place "London"         set up with this chosen city        -ms.auto "51.5074,-0.1278"  set up as automatic there
///   -ms.now 2027-02-19T05:20:00+08:00                              pretend it is this moment
///   -ms.route settings,alerts  open these screens                  -ms.page 1                  Today's list
///   -ms.mode adhan             set all prayers to this mode        -ms.play maghrib            open the adhan screen
///   -ms.manifest {json}        pretend /api/apps.json said this    -ms.state offline|server|noNotif|locOff|runout|stopped|updated|newplace
///   -ms.step location          open first run at this step         -ms.heading 95              pretend compass
enum DebugLaunch {
    static var defaults: UserDefaults { .standard }
    /// Read from the arguments themselves: UserDefaults would turn a value such as {json} into a dictionary.
    static func string(_ key: String) -> String? {
        let args = CommandLine.arguments
        if let i = args.firstIndex(of: "-ms.\(key)"), i + 1 < args.count { return args[i + 1] }
        return defaults.string(forKey: "ms.\(key)")
    }

    static var clockOffset: TimeInterval {
        guard let text = string("now"), let date = ISO8601DateFormatter().date(from: text) else { return 0 }
        return date.timeIntervalSinceNow
    }
    static var fixedPlace: Bool { string("auto") != nil || string("place") != nil }

    static func prepare(_ store: SharedStore) {
        if defaults.bool(forKey: "ms.reset") { try? FileManager.default.removeItem(at: store.directory) }
        var s = store.settings
        if let place = string("place") {
            s.use(SavedPlace(query: place, city: place, region: ""))
            s.setUp = true
        }
        if let auto = string("auto") {
            s.automaticLocation = true
            s.devicePlace = auto
            s.setUp = true
        }
        if let mode = string("mode").flatMap(AlertMode.init) { s.setAll(mode) }
        if let method = string("method") { s.method = method; s.methodName = string("methodName") ?? method }
        store.settings = s
        if let json = string("manifest"), let info = try? JSONDecoder().decode(AppsInfo.self, from: Data(json.utf8)) {
            var m = store.updates
            m.info = info
            m.checkedAt = Date()
            store.updates = m
        }
    }

    static var route: [Route]? {
        guard let text = string("route") else { return nil }
        return text.split(separator: ",").compactMap { name -> Route? in
            switch name {
            case "qibla": return .qibla
            case "settings": return .settings
            case "location": return .location
            case "search": return .search
            case "method": return .method
            case "asr": return .asr
            case "alerts": return .alerts
            case "modeFajr": return .alertMode(.fajr)
            case "reminder": return .reminder
            case "ramadan": return .ramadan
            case "display": return .display
            case "iphone": return .iphone
            case "about": return .about
            default: return nil
            }
        }
    }

    static var page: Int { defaults.integer(forKey: "ms.page") }
    static var heading: Double? { string("heading").flatMap(Double.init) }
    static var step: String? { string("step") }
    static var state: String? { string("state") }
    static var query: String? { string("query") }

    @MainActor static func after(_ model: AppModel) async {
        if let play = string("play").flatMap(Moment.init) {
            await model.refresh()
            model.playAdhan(play, at: model.now())
        }
        switch state {
        case "stopped": model.flash = .adhanStopped
        case "updated": model.flash = .timesUpdated
        case "newplace": model.flash = .newPlace
        default: break
        }
    }
}
#endif
