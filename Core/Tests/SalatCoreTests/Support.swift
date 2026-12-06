import XCTest
@testable import SalatCore

enum Fixture {
    static func data(_ name: String) -> Data {
        try! Data(contentsOf: Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Fixtures")!)
    }
    static func timetable(_ name: String) -> Timetable { try! TimetableParser.parse(data(name)) }
    static var london: Timetable { timetable("london-2026-12") }
    static var londonRamadan: Timetable { timetable("london-2027-02") }
    static var kualaLumpur: Timetable { timetable("kualalumpur-2027-02") }
}

/// "2026-12-06 13:52" on a wall clock in the zone.
func at(_ text: String, _ zone: String) -> Date {
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_US_POSIX")
    f.timeZone = TimeZone(identifier: zone)!
    f.dateFormat = text.count > 16 ? "yyyy-MM-dd HH:mm:ss" : "yyyy-MM-dd HH:mm"
    return f.date(from: text)!
}

func clock(_ d: Date?, _ zone: String) -> String {
    guard let d else { return "-" }
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_US_POSIX")
    f.timeZone = TimeZone(identifier: zone)!
    f.dateFormat = "yyyy-MM-dd HH:mm"
    return f.string(from: d)
}

func settings(_ edit: (inout AppSettings) -> Void = { _ in }) -> AppSettings {
    var s = AppSettings()
    s.clock = .h12
    s.setUp = true
    s.chosenPlace = SavedPlace(query: "London", city: "London", region: "United Kingdom")
    s.automaticLocation = false
    edit(&s)
    return s
}

/// Answers requests from a table and remembers what was asked.
final class FakeServer: @unchecked Sendable {
    private let lock = NSLock()
    private(set) var requests: [URLRequest] = []
    var answer: @Sendable (URLRequest) throws -> (Int, Data, [String: String]) = { _ in (404, Data(), [:]) }

    var client: APIClient {
        APIClient(base: URL(string: "https://muslimsalat.com")!, apiKey: "test-key") { [self] request in
            lock.withLock { requests.append(request) }
            let (status, body, headers) = try answer(request)
            return (body, HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: headers)!)
        }
    }
}

func temporaryDirectory() -> URL {
    let d = FileManager.default.temporaryDirectory.appendingPathComponent("salat-tests-\(UUID().uuidString)")
    try! FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
    return d
}
