import Foundation

/// What one set of cached times was asked for. Method and Asr are only here when the user picked them.
public struct TimesQuery: Hashable, Codable, Sendable {
    public var place: String
    public var method: String?
    public var asr: String?
    public init(place: String, method: String? = nil, asr: String? = nil) { self.place = place; self.method = method; self.asr = asr }
}

public struct CalculationMethod: Codable, Equatable, Hashable, Sendable, Identifiable {
    public let id: String
    public let name: String
    public let verified: Bool?
    public init(id: String, name: String, verified: Bool?) { self.id = id; self.name = name; self.verified = verified }
}

public struct APIClient: Sendable {
    public typealias Transport = @Sendable (URLRequest) async throws -> (Data, HTTPURLResponse)

    public var base: URL
    public var apiKey: String
    public var transport: Transport

    public init(base: URL = Config.apiBase, apiKey: String = Config.apiKey, transport: Transport? = nil) {
        self.base = base
        self.apiKey = apiKey
        self.transport = transport ?? { request in
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else { throw APIError.badResponse }
            return (data, http)
        }
    }

    /// `{place}/monthly.json` from the first of the month: the whole month, with Imsak and Iftar on every day.
    public func timesRequest(_ q: TimesQuery, month: LocalDay) -> URLRequest {
        var items = [URLQueryItem(name: "date", value: month.firstOfMonth.description), URLQueryItem(name: "ramadan", value: "1")]
        if let m = q.method { items.append(URLQueryItem(name: "method", value: m)) }
        if let a = q.asr { items.append(URLQueryItem(name: "asr", value: a)) }
        return request(path: [q.place, "monthly.json"], query: items, keyed: true)
    }

    /// One day, to look a typed city up or to ask which city a position is in. No method: the answer names the local mosque.
    public func lookUpRequest(_ place: String) -> URLRequest { request(path: [place, "daily.json"], keyed: true) }

    public func request(path: [String], query: [URLQueryItem] = [], keyed: Bool) -> URLRequest {
        var allowed = CharacterSet.urlPathAllowed
        allowed.remove(charactersIn: "/;?#%")
        // A typed place must stay one path segment, and "." or ".." must not walk the path.
        let encoded = path.map { part -> String in
            let flat = part.replacingOccurrences(of: "/", with: " ")
            if flat == "." || flat == ".." { return "%20" }
            return flat.addingPercentEncoding(withAllowedCharacters: allowed) ?? ""
        }
        var parts = URLComponents(url: base, resolvingAgainstBaseURL: false)!
        parts.percentEncodedPath = "/" + encoded.joined(separator: "/")
        parts.queryItems = query.isEmpty ? nil : query
        var r = URLRequest(url: parts.url!)
        r.timeoutInterval = 20
        r.cachePolicy = .reloadIgnoringLocalCacheData
        if keyed && !apiKey.isEmpty { r.setValue(apiKey, forHTTPHeaderField: "X-API-Key") }
        return r
    }

    func data(_ request: URLRequest) async throws -> Data {
        let (data, response) = try await transport(request)
        guard (200..<300).contains(response.statusCode) else { throw APIError.http(response.statusCode) }
        return data
    }

    /// The raw body (it is what gets cached) and what it parses to.
    public func month(_ q: TimesQuery, month: LocalDay) async throws -> (Data, Timetable) {
        let body = try await data(timesRequest(q, month: month))
        return (body, try TimetableParser.parse(body))
    }

    public func lookUp(_ place: String) async throws -> Timetable {
        try TimetableParser.parse(try await data(lookUpRequest(place)))
    }

    public func methods() async throws -> (Data, [CalculationMethod]) {
        let body = try await data(request(path: ["api", "methods.json"], keyed: true))
        return (body, try JSONDecoder().decode([CalculationMethod].self, from: body))
    }

    /// nil when nothing changed since `etag`. No key is sent.
    public func appsInfo(etag: String?) async throws -> (AppsInfo, String?)? {
        var r = request(path: ["api", "apps.json"], keyed: false)
        if let etag { r.setValue(etag, forHTTPHeaderField: "If-None-Match") }
        let (body, response) = try await transport(r)
        if response.statusCode == 304 { return nil }
        guard response.statusCode == 200 else { throw APIError.http(response.statusCode) }
        // A server without the page yet answers "place not found" here, which does not decode.
        guard let info = try? JSONDecoder().decode(AppsInfo.self, from: body) else { throw APIError.badResponse }
        return (info, response.value(forHTTPHeaderField: "ETag"))
    }
}
