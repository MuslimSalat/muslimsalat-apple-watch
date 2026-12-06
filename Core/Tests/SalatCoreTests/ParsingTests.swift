import XCTest
@testable import SalatCore

final class ParsingTests: XCTestCase {
    func testClockText() {
        XCTAssertEqual(TimetableParser.clock("6:05 am")?.hour, 6)
        XCTAssertEqual(TimetableParser.clock("12:10 pm")?.hour, 12)
        XCTAssertEqual(TimetableParser.clock("12:10 am")?.hour, 0)
        XCTAssertEqual(TimetableParser.clock("3:55 pm")?.hour, 15)
        XCTAssertEqual(TimetableParser.clock("17:05")?.hour, 17)
        XCTAssertNil(TimetableParser.clock(""))
        XCTAssertNil(TimetableParser.clock("noon"))
        XCTAssertNil(TimetableParser.clock("25:00"))
    }

    func testUnpaddedDates() {
        XCTAssertEqual(LocalDay("2026-12-6"), LocalDay(2026, 12, 6))
        XCTAssertEqual(LocalDay("2026-12-06")?.description, "2026-12-06")
        XCTAssertEqual(LocalDay(2026, 12, 31).adding(days: 1), LocalDay(2027, 1, 1))
        XCTAssertTrue(LocalDay(2026, 12, 11).isFriday)
    }

    func testTimesAreReadInThePlacesZoneNotTheWatchs() {
        let t = Fixture.london
        XCTAssertEqual(t.place.timeZoneID, "Europe/London")
        XCTAssertEqual(t.place.methodName, "Regent's Park Mosque (London Central Mosque)")
        let d = t.day(LocalDay(2026, 12, 6))!
        XCTAssertEqual(d[.maghrib], at("2026-12-06 15:55", "Europe/London"))
        XCTAssertEqual(clock(d[.maghrib], "America/New_York"), "2026-12-06 10:55")
        let kl = Fixture.kualaLumpur.day(LocalDay(2027, 2, 19))!
        XCTAssertEqual(kl[.maghrib], at("2027-02-19 19:30", "Asia/Kuala_Lumpur"))
        XCTAssertEqual(clock(kl[.maghrib], "Europe/London"), "2027-02-19 11:30")
    }

    func testLongPlaceNamesAreShortenedForTheWatch() {
        XCTAssertEqual(Fixture.kualaLumpur.place.city, "Wilayah Persekutuan Kuala Lumpur")
        XCTAssertEqual(Fixture.kualaLumpur.place.shortName, "Kuala Lumpur")
        XCTAssertEqual(Fixture.london.place.shortName, "London")
    }

    func testSummerTimeChangeKeepsWallClockTimes() {
        // 28 March 2027: London springs forward at 1 am.
        let day = LocalDay(2027, 3, 28)
        let zone = TimeZone(identifier: "Europe/London")!
        XCTAssertEqual(clock(day.date(hour: 5, minute: 30, in: zone), "UTC"), "2027-03-28 04:30")
        XCTAssertNotNil(day.date(hour: 1, minute: 30, in: zone))
    }

    func testNightTimesPastMidnight() {
        let oslo = Fixture.timetable("oslo-2027-06")
        let d = oslo.day(LocalDay(2027, 6, 21))!
        XCTAssertEqual(clock(d[.isha], "Europe/Oslo"), "2027-06-22 01:19")
        XCTAssertEqual(clock(d[.fajr], "Europe/Oslo"), "2027-06-21 01:19")
        XCTAssertEqual(d[.isha], oslo.day(LocalDay(2027, 6, 22))![.fajr])
    }

    func testMissingTimesInTheFarNorth() {
        let t = Fixture.timetable("tromso-2027-06")
        let d = t.day(LocalDay(2027, 6, 21))!
        XCTAssertNil(d[.fajr]); XCTAssertNil(d[.maghrib]); XCTAssertNil(d[.isha])
        XCTAssertNotNil(d[.dhuhr])
        let today = Today.make(t, settings(), now: at("2027-06-21 10:00", "Europe/Oslo"))!
        XCTAssertEqual(today.hero?.moment, .dhuhr)
        XCTAssertNil(today.rows.first { $0.moment == .fajr }?.date)
    }

    func testUnknownPlace() {
        XCTAssertThrowsError(try TimetableParser.parse(Fixture.data("notfound"))) { XCTAssertEqual($0 as? APIError, .notFound("nowhereville-zzz")) }
    }
}
