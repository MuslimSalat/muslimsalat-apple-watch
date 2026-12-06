import Foundation

public struct SavedPlace: Codable, Equatable, Hashable, Sendable, Identifiable {
    /// What is sent to the server: the words that found the place.
    public var query: String
    public var city: String
    public var region: String
    public var id: String { query }
    public init(query: String, city: String, region: String) { self.query = query; self.city = city; self.region = region }
}

public enum ClockStyle: String, Codable, CaseIterable, Sendable { case system, h12, h24 }
public enum AdhanLength: String, Codable, CaseIterable, Sendable { case full, opening }

public struct AppSettings: Codable, Equatable, Sendable {
    public var automaticLocation = true
    /// The last position the watch reported, "lat,lng" to 4 decimals.
    public var devicePlace: String?
    public var chosenPlace: SavedPlace?
    public var savedPlaces: [SavedPlace] = []
    /// nil: automatic, the local mosque. Only ever set when the user picked one.
    public var method: String?
    /// The picked method's name, for the Settings row.
    public var methodName: String?
    public var asr: AsrChoice = .mosque
    public var modes: [String: AlertMode] = [:]
    public var preReminderMinutes = 0
    public var alertsOnWatch = true
    public var breakThroughFocus = false
    public var adhanLength: AdhanLength = .full
    public var adhanVolume = 0.7
    public var suhoorMinutes = 30
    public var imsakAlert = true
    public var hijriAdjust = 0
    public var clock: ClockStyle = .system
    public var usePhoneSettings = true
    public var setUp = false

    public static let preReminderChoices = [0, 5, 10, 15, 20, 30]
    public static let suhoorChoices = [0, 15, 30, 45, 60]
    public static let hijriRange = -2...2

    public init() {}

    /// Settings saved by an older or newer version keep what they can.
    public init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func read<T: Decodable>(_ key: CodingKeys, into value: inout T) { if let v = try? c.decodeIfPresent(T.self, forKey: key) { value = v } }
        read(.automaticLocation, into: &automaticLocation)
        read(.devicePlace, into: &devicePlace)
        read(.chosenPlace, into: &chosenPlace)
        read(.savedPlaces, into: &savedPlaces)
        read(.method, into: &method)
        read(.methodName, into: &methodName)
        read(.asr, into: &asr)
        read(.modes, into: &modes)
        read(.preReminderMinutes, into: &preReminderMinutes)
        read(.alertsOnWatch, into: &alertsOnWatch)
        read(.breakThroughFocus, into: &breakThroughFocus)
        read(.adhanLength, into: &adhanLength)
        read(.adhanVolume, into: &adhanVolume)
        read(.suhoorMinutes, into: &suhoorMinutes)
        read(.imsakAlert, into: &imsakAlert)
        read(.hijriAdjust, into: &hijriAdjust)
        read(.clock, into: &clock)
        read(.usePhoneSettings, into: &usePhoneSettings)
        read(.setUp, into: &setUp)
        hijriAdjust = min(2, max(-2, hijriAdjust))
    }

    /// The watch's default is Vibrate; Sunrise is off.
    public func mode(_ m: Moment) -> AlertMode {
        let chosen = modes[m.rawValue] ?? (m == .sunrise ? .off : .vibrate)
        return AlertMode.allowed(for: m).contains(chosen) ? chosen : .silent
    }

    public mutating func setMode(_ mode: AlertMode, for m: Moment) {
        if AlertMode.allowed(for: m).contains(mode) { modes[m.rawValue] = mode }
    }

    /// "Set all": the five prayers. Sunrise keeps its own setting.
    public mutating func setAll(_ mode: AlertMode) { for m in Moment.prayers { setMode(mode, for: m) } }

    /// The mode all five prayers share, if they do.
    public var commonMode: AlertMode? {
        let all = Set(Moment.prayers.map { mode($0) })
        return all.count == 1 ? all.first : nil
    }

    /// What to ask the server for, or nil while there is no place yet. Method and Asr go only when the user chose them.
    public var timesQuery: TimesQuery? {
        guard let place = automaticLocation ? devicePlace : chosenPlace?.query, !place.isEmpty else { return nil }
        return TimesQuery(place: place, method: method, asr: asr.query)
    }

    public mutating func use(_ place: SavedPlace) {
        remember(place)
        chosenPlace = place
        automaticLocation = false
    }

    public mutating func remember(_ place: SavedPlace) {
        if let i = savedPlaces.firstIndex(where: { $0.query.lowercased() == place.query.lowercased() }) { savedPlaces[i] = place }
        else { savedPlaces.insert(place, at: 0) }
        if savedPlaces.count > 8 { savedPlaces.removeLast(savedPlaces.count - 8) }
    }
}

/// What the iPhone app sends over WatchConnectivity (application context). Anything it leaves out is left as it is,
/// except `method` and `asr`: left out means automatic, the local mosque.
public struct PhoneSettings: Codable, Equatable, Sendable {
    public struct Place: Codable, Equatable, Sendable {
        public var query: String
        public var city: String
        public var region: String?
    }
    public var version: Int
    /// Absent: the phone follows its own location, so the watch follows the watch's.
    public var place: Place?
    public var method: String?
    public var methodName: String?
    public var asr: String?
    public var modes: [String: String]?
    public var preReminderMinutes: Int?
    public var suhoorMinutes: Int?
    public var imsakAlert: Bool?
    public var hijriAdjust: Int?
    public var clock: String?
    public var sentAt: Double?

    public static let contextKey = "muslimsalat.settings"

    public static func decode(_ context: [String: Any]) -> PhoneSettings? {
        guard let data = context[contextKey] as? Data else { return nil }
        return try? JSONDecoder().decode(PhoneSettings.self, from: data)
    }

    public func apply(to s: inout AppSettings) {
        if let place {
            s.use(SavedPlace(query: place.query, city: place.city, region: place.region ?? ""))
        } else {
            s.automaticLocation = true
        }
        s.method = (method?.isEmpty ?? true) ? nil : method
        s.methodName = s.method == nil ? nil : methodName
        s.asr = asr.flatMap(AsrChoice.init) ?? .mosque
        for (name, mode) in modes ?? [:] {
            if let m = Moment(rawValue: name), let a = AlertMode(rawValue: mode) { s.setMode(a, for: m) }
        }
        if let v = preReminderMinutes, AppSettings.preReminderChoices.contains(v) { s.preReminderMinutes = v }
        if let v = suhoorMinutes, AppSettings.suhoorChoices.contains(v) { s.suhoorMinutes = v }
        if let v = imsakAlert { s.imsakAlert = v }
        if let v = hijriAdjust { s.hijriAdjust = min(2, max(-2, v)) }
        if let v = clock.flatMap(ClockStyle.init) { s.clock = v }
    }
}
