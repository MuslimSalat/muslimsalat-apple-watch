import XCTest
@testable import SalatCore

final class TodayTests: XCTestCase {
    private func make(_ time: String) -> Today { Today.make(Fixture.london, settings(), now: at(time, "Europe/London"))! }

    func testNextPrayerAndCurrent() {
        let today = make("2026-12-06 13:52")
        XCTAssertEqual(today.hero?.moment, .maghrib)
        XCTAssertEqual(today.current, .asr)
        XCTAssertEqual(today.foot, .current(.asr, since: at("2026-12-06 13:37", "Europe/London"), friday: false))
        XCTAssertEqual(today.rows.first { $0.moment == .maghrib }?.state, .next)
        XCTAssertEqual(today.rows.first { $0.moment == .fajr }?.state, .past)
        XCTAssertGreaterThan(today.hero!.progress(at("2026-12-06 13:52", "Europe/London")), 0.05)
    }

    func testAfterIshaCountsToTomorrowsFajr() {
        let today = make("2026-12-06 21:40")
        XCTAssertEqual(today.hero?.moment, .fajr)
        XCTAssertEqual(today.hero?.date, at("2026-12-07 06:06", "Europe/London"))
        XCTAssertEqual(today.foot, .ishaThenTomorrow)
    }

    func testBeforeDawnIshaIsStillCurrent() {
        XCTAssertEqual(make("2026-12-06 02:00").current, .isha)
    }

    func testSunriseEndsFajrAndFridayIsJumuah() {
        let today = make("2026-12-11 10:30")
        XCTAssertNil(today.current)
        XCTAssertEqual(today.hero?.jumuah, true)
        XCTAssertEqual(today.foot, .friday(fajr: at("2026-12-11 06:11", "Europe/London")))
        XCTAssertEqual(AlertWording.name(.dhuhr, friday: true), "Jumu’ah")
    }

    func testCountdownText() {
        XCTAssertEqual(Format.countdown(7392), "2:03:12")
        XCTAssertEqual(Format.countdown(2760), "0:46:00")
        XCTAssertEqual(Format.countdown(299), "4:59")
        XCTAssertEqual(Format.roughly(7392), "in 2 h 3 min")
    }

    func testTimeStyles() {
        let d = at("2026-12-06 15:55", "Europe/London"), zone = TimeZone(identifier: "Europe/London")!
        XCTAssertEqual(Format.time(d, zone: zone, style: .h12), "3:55 pm")
        XCTAssertEqual(Format.time(d, zone: zone, style: .h24), "15:55")
        XCTAssertEqual(Format.short(d, zone: zone, style: .h12), "3:55")
    }

    func testTimelineChangesAreInOrderAndAhead() {
        let from = at("2026-12-06 13:52", "Europe/London")
        let changes = Today.changes(Fixture.london, settings(), from: from, count: 10)
        XCTAssertEqual(changes.first, at("2026-12-06 15:55", "Europe/London"))
        XCTAssertEqual(changes, changes.sorted())
        XCTAssertEqual(changes.count, 10)
    }
}
