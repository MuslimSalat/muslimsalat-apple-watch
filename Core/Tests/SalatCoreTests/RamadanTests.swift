import XCTest
@testable import SalatCore

final class RamadanTests: XCTestCase {
    func testDetectedFromTheHijriMonth() {
        let t = Fixture.londonRamadan
        XCTAssertFalse(t.isRamadan(LocalDay(2027, 2, 7), adjust: 0))
        XCTAssertTrue(t.isRamadan(LocalDay(2027, 2, 8), adjust: 0))
        XCTAssertEqual(t.hijri(on: LocalDay(2027, 2, 19), adjust: 0), HijriDate(1448, 9, 12))
    }

    func testHijriAdjustmentMovesTheStart() {
        let t = Fixture.londonRamadan
        XCTAssertTrue(t.isRamadan(LocalDay(2027, 2, 7), adjust: 1))
        XCTAssertFalse(t.isRamadan(LocalDay(2027, 2, 8), adjust: -1))
        XCTAssertTrue(t.isRamadan(LocalDay(2027, 2, 10), adjust: -2))
        XCTAssertEqual(t.hijri(on: LocalDay(2027, 2, 19), adjust: -2)?.day, 10)
        // Past the saved days it counts on instead of switching off.
        XCTAssertNotNil(t.hijri(on: LocalDay(2027, 2, 28), adjust: 2))
    }

    func testImsakSeparateOnlyWhereEarlier() {
        let kl = Fixture.kualaLumpur.day(LocalDay(2027, 2, 19))!
        XCTAssertEqual(kl.separateImsak, at("2027-02-19 06:08", "Asia/Kuala_Lumpur"))
        let london = Fixture.londonRamadan.day(LocalDay(2027, 2, 19))!
        XCTAssertNil(london.separateImsak)
        XCTAssertEqual(london.suhoorMark, london[.fajr])
    }

    func testRamadanRowsWhereImsakIsEarlier() {
        let today = Today.make(Fixture.kualaLumpur, settings(), now: at("2027-02-19 05:20", "Asia/Kuala_Lumpur"))!
        XCTAssertTrue(today.ramadan)
        XCTAssertEqual(today.rows.map(\.moment), [.suhoor, .imsak, .fajr, .sunrise, .dhuhr, .asr, .maghrib, .isha])
        XCTAssertEqual(today.hero?.moment, .imsak)
        XCTAssertEqual(today.foot, .stopEatingSoon(fajr: at("2027-02-19 06:18", "Asia/Kuala_Lumpur")))
        let after = Today.make(Fixture.kualaLumpur, settings(), now: at("2027-02-19 06:11", "Asia/Kuala_Lumpur"))!
        XCTAssertEqual(after.hero?.moment, .fajr)
        XCTAssertEqual(after.foot, .fajrEndsSuhoor)
    }

    func testOneRowWhereImsakIsFajr() {
        let today = Today.make(Fixture.londonRamadan, settings(), now: at("2027-02-19 04:30", "Europe/London"))!
        XCTAssertEqual(today.rows.map(\.moment), [.suhoor, .fajr, .sunrise, .dhuhr, .asr, .maghrib, .isha])
        XCTAssertEqual(today.hero?.moment, .fajr)
        XCTAssertEqual(today.foot, .suhoorEndsAtFajr)
        XCTAssertEqual(today.rows[0].date, at("2027-02-19 04:57", "Europe/London"))
    }

    func testIftarIsTheHeroAfterAsr() {
        let today = Today.make(Fixture.kualaLumpur, settings(), now: at("2027-02-19 17:48", "Asia/Kuala_Lumpur"))!
        XCTAssertEqual(today.hero?.moment, .maghrib)
        XCTAssertEqual(today.hero?.iftar, true)
        XCTAssertEqual(today.rows.filter(\.iftar).count, 1)
    }

    func testNoRamadanOutsideIt() {
        let today = Today.make(Fixture.london, settings(), now: at("2026-12-06 13:52", "Europe/London"))!
        XCTAssertFalse(today.ramadan)
        XCTAssertEqual(today.rows.map(\.moment), [.fajr, .sunrise, .dhuhr, .asr, .maghrib, .isha])
    }
}
