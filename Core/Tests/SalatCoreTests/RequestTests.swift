import XCTest
@testable import SalatCore

final class RequestTests: XCTestCase {
    private func query(_ r: URLRequest) -> [String: String] {
        Dictionary(uniqueKeysWithValues: (URLComponents(url: r.url!, resolvingAgainstBaseURL: false)?.queryItems ?? []).map { ($0.name, $0.value ?? "") })
    }

    /// The local mosque: no method and no asr unless the user chose them.
    func testAutomaticSendsNoMethodAndNoAsr() {
        let s = settings()
        let r = APIClient().timesRequest(s.timesQuery!, month: LocalDay(2026, 12, 6))
        XCTAssertEqual(query(r), ["date": "2026-12-01", "ramadan": "1"])
        XCTAssertEqual(r.value(forHTTPHeaderField: "X-API-Key"), "ms_watchos_14027fa2161340448d17a5eb22f0dc30")
        XCTAssertEqual(r.url?.path, "/London/monthly.json")
    }

    func testChosenMethodAndAsrAreSent() {
        let s = settings { $0.method = "east-london"; $0.asr = .hanafi }
        let q = query(APIClient().timesRequest(s.timesQuery!, month: LocalDay(2026, 12, 6)))
        XCTAssertEqual(q["method"], "east-london"); XCTAssertEqual(q["asr"], "hanafi")
    }

    func testPositionIsSentToFourDecimals() {
        XCTAssertEqual(Geo.placeText(51.507412345, -0.1278999), "51.5074,-0.1279")
    }

    func testTypedPlaceStaysOnePathSegment() {
        let r = APIClient().lookUpRequest("a/b?c#d")
        XCTAssertEqual(r.url?.absoluteString, "https://muslimsalat.com/a%20b%3Fc%23d/daily.json")
        XCTAssertFalse(APIClient().lookUpRequest("..").url!.path.contains(".."))
    }

    func testAppsPageGetsNoKey() async {
        let server = FakeServer()
        server.answer = { _ in (200, Fixture.data("notfound"), [:]) }
        _ = try? await server.client.appsInfo(etag: nil)
        XCTAssertNil(server.requests.first?.value(forHTTPHeaderField: "X-API-Key"))
    }

    func testMovingFarOrIntoAnotherCity() {
        XCTAssertEqual(Geo.move(from: nil, to: "51.5074,-0.1278"), .adopt)
        XCTAssertEqual(Geo.move(from: "51.5074,-0.1278", to: "51.5076,-0.1280"), .stay)
        XCTAssertEqual(Geo.move(from: "51.5074,-0.1278", to: "51.5300,-0.1278"), .checkCity)
        XCTAssertEqual(Geo.move(from: "51.5074,-0.1278", to: "53.4808,-2.2426"), .adopt)
    }

    func testQiblaGeometry() {
        XCTAssertEqual(Geo.bearingToKaaba(51.5074, -0.1278), 118.99, accuracy: 0.3)
        XCTAssertEqual(Geo.distanceToKaabaKm(51.5074, -0.1278), 4794, accuracy: 10)
        XCTAssertEqual(Geo.turn(heading: 95, qibla: 119), 24, accuracy: 0.001)
        XCTAssertEqual(Geo.turn(heading: 350, qibla: 10), 20, accuracy: 0.001)
        XCTAssertEqual(Geo.turn(heading: 10, qibla: 350), -20, accuracy: 0.001)
    }
}

final class CacheTests: XCTestCase {
    private let q = TimesQuery(place: "London")

    private func store(_ server: FakeServer) -> TimesStore { TimesStore(client: server.client, cache: TimesCache(directory: temporaryDirectory())) }

    private static func serve(_ request: URLRequest) -> (Int, Data, [String: String]) {
        let month = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)!.queryItems!.first { $0.name == "date" }!.value!
        return month.hasPrefix("2027-02") ? (200, Fixture.data("london-2027-02"), [:]) : (200, Fixture.data("london-2026-12"), [:])
    }

    func testFetchesThenWorksOffline() async {
        let server = FakeServer()
        server.answer = { Self.serve($0) }
        var s = store(server)
        let now = at("2026-12-06 13:52", "Europe/London")
        let first = await s.refresh(q, dataVersion: "a", now: now, deviceZone: "Europe/London")
        XCTAssertTrue(first.changed)
        XCTAssertNotNil(first.timetable?.day(LocalDay(2026, 12, 6)))
        let asked = server.requests.count
        let again = await s.refresh(q, dataVersion: "a", now: now.addingTimeInterval(60), deviceZone: "Europe/London")
        XCTAssertFalse(again.changed)
        XCTAssertEqual(server.requests.count, asked, "fresh saved times are not fetched again")
        s.client = FakeServer().client
        s.client.transport = { _ in throw URLError(.notConnectedToInternet) }
        let offline = await s.refresh(q, dataVersion: "b", now: now, deviceZone: "Europe/London")
        XCTAssertTrue(offline.offline)
        XCTAssertNotNil(offline.timetable, "old times stay until new ones arrive")
        XCTAssertFalse(AlertPlan.make(offline.timetable!, settings(), now: now).alerts.isEmpty)
    }

    func testNewDataVersionFetchesAgain() async {
        let server = FakeServer()
        server.answer = { Self.serve($0) }
        let s = store(server)
        let now = at("2026-12-06 13:52", "Europe/London")
        _ = await s.refresh(q, dataVersion: "a", now: now, deviceZone: "Europe/London")
        let asked = server.requests.count
        let result = await s.refresh(q, dataVersion: "b", now: now, deviceZone: "Europe/London")
        XCTAssertTrue(result.changed, "which is what makes the app reschedule")
        XCTAssertGreaterThan(server.requests.count, asked)
    }

    func testTravelAndAgeFetchAgain() async {
        let now = at("2026-12-06 13:52", "Europe/London")
        let saved = CachedMonth(query: q, month: "2026-12", fetchedAt: now, dataVersion: "a", deviceZone: "Europe/London", body: Data())
        let today = LocalDay(2026, 12, 6)
        XCTAssertFalse(RefreshRule.isNeeded(saved, today: today, dataVersion: "a", deviceZone: "Europe/London", now: now, force: false))
        XCTAssertTrue(RefreshRule.isNeeded(saved, today: today, dataVersion: "a", deviceZone: "Asia/Dubai", now: now, force: false))
        XCTAssertTrue(RefreshRule.isNeeded(saved, today: today, dataVersion: "a", deviceZone: "Europe/London", now: now.addingTimeInterval(8 * 86400), force: false))
        XCTAssertEqual(RefreshRule.months(today: LocalDay(2026, 12, 20)), [LocalDay(2026, 12, 1), LocalDay(2027, 1, 1)])
    }

    func testDifferentChoicesAreSavedApart() async {
        let server = FakeServer()
        server.answer = { Self.serve($0) }
        let s = store(server)
        _ = await s.refresh(q, dataVersion: nil, now: at("2026-12-06 13:52", "Europe/London"))
        XCTAssertNil(s.cache.timetable(TimesQuery(place: "London", asr: "hanafi")))
    }

    func testNotFoundSavesNothing() async {
        let server = FakeServer()
        server.answer = { _ in (200, Fixture.data("notfound"), [:]) }
        let result = await store(server).refresh(q, dataVersion: nil, now: Date())
        XCTAssertNil(result.timetable)
        XCTAssertEqual(result.error, .notFound("nowhereville-zzz"))
    }
}
