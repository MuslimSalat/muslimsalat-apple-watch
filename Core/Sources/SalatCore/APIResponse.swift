import Foundation

public enum APIError: Error, Equatable {
    case notFound(String)
    case badResponse
    case http(Int)
}

/// A v3-compatible answer: almost everything is a string, a few values change type between answers.
struct APIResponse: Decodable {
    struct Item: Decodable {
        let date_for: String
        let fajr: String?, shurooq: String?, dhuhr: String?, asr: String?, maghrib: String?, isha: String?
        let imsak: String?, hijri_date: String?
    }
    struct StatusError: Decodable { let invalid_query: String? }
    let status_valid: Loose?
    let status_error: StatusError?
    let items: [Item]?
    let city: String?, state: String?, country: String?, country_code: String?, query: String?
    let latitude: Loose?, longitude: Loose?, qibla_direction: Loose?
    let timezone_name: String?, prayer_method_id: String?, prayer_method_name: String?
}

/// A JSON value that may be a number, a string or a boolean.
struct Loose: Decodable {
    let text: String
    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if let s = try? c.decode(String.self) { text = s }
        else if let i = try? c.decode(Int.self) { text = String(i) }
        else if let d = try? c.decode(Double.self) { text = String(d) }
        else if let b = try? c.decode(Bool.self) { text = b ? "1" : "0" }
        else { text = "" }
    }
    var double: Double? { Double(text) }
}

public enum TimetableParser {
    /// "6:05 am", "12:10 pm" or "17:05"; nil for an empty or unreadable value.
    public static func clock(_ text: String?) -> (hour: Int, minute: Int)? {
        guard let text else { return nil }
        let words = text.lowercased().split(separator: " ")
        guard let first = words.first else { return nil }
        let hm = first.split(separator: ":")
        guard hm.count == 2, var h = Int(hm[0]), let m = Int(hm[1]), (0..<60).contains(m) else { return nil }
        if words.count > 1 {
            guard (0...12).contains(h) else { return nil }
            if words[1] == "pm" { h = h % 12 + 12 } else if words[1] == "am" { h = h % 12 } else { return nil }
        }
        guard (0..<24).contains(h) else { return nil }
        return (h, m)
    }

    public static func parse(_ data: Data) throws -> Timetable {
        guard let r = try? JSONDecoder().decode(APIResponse.self, from: data) else { throw APIError.badResponse }
        if let v = r.status_valid, v.text == "0" { throw APIError.notFound(r.query ?? "") }
        guard let items = r.items, let zoneID = r.timezone_name, let zone = TimeZone(identifier: zoneID),
              let lat = r.latitude?.double, let lon = r.longitude?.double else { throw APIError.badResponse }
        let place = PlaceInfo(city: r.city ?? "", state: r.state ?? "", country: r.country ?? "", countryCode: r.country_code ?? "",
                              latitude: lat, longitude: lon, qibla: r.qibla_direction?.double ?? Geo.bearingToKaaba(lat, lon),
                              timeZoneID: zoneID, methodID: r.prayer_method_id ?? "", methodName: r.prayer_method_name ?? "")
        let days = items.compactMap { day($0, zone: zone) }
        guard !days.isEmpty else { throw APIError.badResponse }
        return Timetable(place: place, days: days)
    }

    static func day(_ item: APIResponse.Item, zone: TimeZone) -> DayTimes? {
        guard let d = LocalDay(item.date_for) else { return nil }
        let raw: [(Moment, String?)] = [(.imsak, item.imsak), (.fajr, item.fajr), (.sunrise, item.shurooq), (.dhuhr, item.dhuhr),
                                        (.asr, item.asr), (.maghrib, item.maghrib), (.isha, item.isha)]
        var times: [Moment: Date] = [:]
        for (m, text) in raw {
            guard let c = clock(text) else { continue }
            var on = d
            // Far north in summer the night's times fall the other side of midnight.
            if (m == .isha || m == .maghrib) && c.hour < 12 { on = d.adding(days: 1) }
            if (m == .fajr || m == .imsak) && c.hour >= 12 { on = d.adding(days: -1) }
            times[m] = on.date(hour: c.hour, minute: c.minute, in: zone)
        }
        return DayTimes(day: d, hijri: item.hijri_date.flatMap(HijriDate.init), times: times)
    }
}
