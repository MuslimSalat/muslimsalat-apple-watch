import XCTest
@testable import SalatCore

final class UpdatesTests: XCTestCase {
    private func manifest(version: String = "a", latest: String = "1.0.0", minimum: String = "1.0.0", notice: String = "null") -> Data {
        Data("""
        {"data_revision":1,"data_version":"\(version)","notice":\(notice),
         "platforms":{"watchos":{"latest":"\(latest)","minimum":"\(minimum)","store_url":"","message":"Fixes a fault."},"ios":{"latest":"9.0.0","minimum":"9.0.0","store_url":"","message":""}}}
        """.utf8)
    }
    private func memory(_ data: Data) -> UpdateMemory {
        var m = UpdateMemory()
        m.info = try! JSONDecoder().decode(AppsInfo.self, from: data)
        return m
    }

    func testVersionsCompareAsNumbers() {
        XCTAssertTrue(Version.isOlder("1.9.0", than: "1.10.0"))
        XCTAssertFalse(Version.isOlder("1.10.0", than: "1.9.0"))
        XCTAssertFalse(Version.isOlder("1.0", than: "1.0.0"))
        XCTAssertTrue(Version.isOlder("1.0.0", than: "1.0.1"))
    }

    func testBannerOncePerVersion() {
        var m = memory(manifest(latest: "1.1.0"))
        XCTAssertEqual(UpdateState.current(m, installed: "1.0.0").available?.version, "1.1.0")
        m.dismissedVersion = "1.1.0"
        XCTAssertNil(UpdateState.current(m, installed: "1.0.0").available)
        XCTAssertEqual(UpdateState.current(m, installed: "1.0.0").newer?.version, "1.1.0", "About keeps offering it")
        m.info = memory(manifest(latest: "1.2.0")).info
        XCTAssertEqual(UpdateState.current(m, installed: "1.0.0").available?.version, "1.2.0")
        XCTAssertNil(UpdateState.current(m, installed: "1.2.0").newer)
    }

    func testMinimumAsksEveryTimeAndNeverBlocksTimesOrAlerts() {
        var m = memory(manifest(latest: "2.0.0", minimum: "1.5.0"))
        m.dismissedVersion = "2.0.0"
        XCTAssertEqual(UpdateState.current(m, installed: "1.0.0").mustUpdate?.message, "Fixes a fault.")
        let now = at("2026-12-06 13:52", "Europe/London")
        XCTAssertNotNil(Today.make(Fixture.london, settings(), now: now)?.hero)
        XCTAssertFalse(AlertPlan.make(Fixture.london, settings(), now: now).alerts.isEmpty)
    }

    func testNoticeOncePerID() {
        var m = memory(manifest(notice: #"{"id":"n1","text":"Hello","url":""}"#))
        XCTAssertEqual(UpdateState.current(m, installed: "1.0.0").notice?.id, "n1")
        m.seenNotices = ["n1"]
        XCTAssertNil(UpdateState.current(m, installed: "1.0.0").notice)
    }

    func testChangedDataVersionIsReportedOnceAndHourlyAtMost() async {
        let server = FakeServer()
        let body = manifest(version: "b")
        server.answer = { r in r.value(forHTTPHeaderField: "If-None-Match") == "\"tag\"" ? (304, Data(), [:]) : (200, body, ["ETag": "\"tag\""]) }
        let checker = UpdateChecker(client: server.client)
        var m = memory(manifest(version: "a"))
        let now = Date()
        let first = await checker.check(m, now: now)
        XCTAssertTrue(first.dataChanged)
        XCTAssertEqual(first.memory.dataVersion, "b")
        let soon = await checker.check(first.memory, now: now.addingTimeInterval(600))
        XCTAssertFalse(soon.dataChanged)
        XCTAssertEqual(server.requests.count, 1)
        m = first.memory
        let later = await checker.check(m, now: now.addingTimeInterval(7200))
        XCTAssertFalse(later.dataChanged)
        XCTAssertEqual(server.requests.last?.value(forHTTPHeaderField: "If-None-Match"), "\"tag\"")
    }

    func testAFailedCheckChangesNothing() async {
        let server = FakeServer()
        server.answer = { _ in (200, Fixture.data("notfound"), [:]) }   // what the live server says before apps.json is deployed
        let m = memory(manifest(version: "a"))
        let result = await UpdateChecker(client: server.client).check(m, now: Date())
        XCTAssertFalse(result.dataChanged)
        XCTAssertEqual(result.memory, m)
    }
}

final class SettingsTests: XCTestCase {
    func testPhoneSettingsLeaveMethodAutomaticUnlessPicked() throws {
        var s = settings { $0.method = "mwl"; $0.asr = .hanafi }
        let json = #"{"version":1,"place":{"query":"Manchester","city":"Manchester","region":"England"},"modes":{"fajr":"adhan"},"suhoorMinutes":45,"hijriAdjust":9}"#
        let phone = try XCTUnwrap(PhoneSettings.decode([PhoneSettings.contextKey: Data(json.utf8)]))
        phone.apply(to: &s)
        XCTAssertNil(s.method); XCTAssertEqual(s.asr, .mosque)
        XCTAssertEqual(s.timesQuery, TimesQuery(place: "Manchester"))
        XCTAssertEqual(s.mode(.fajr), .adhan)
        XCTAssertEqual(s.suhoorMinutes, 45)
        XCTAssertEqual(s.hijriAdjust, 2)
    }

    func testOldSavedSettingsStillOpen() throws {
        let s = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"setUp":true,"unknown":5,"clock":"h24"}"#.utf8))
        XCTAssertTrue(s.setUp); XCTAssertEqual(s.clock, .h24); XCTAssertEqual(s.suhoorMinutes, 30)
    }
}
