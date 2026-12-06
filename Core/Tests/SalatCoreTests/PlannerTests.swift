import XCTest
@testable import SalatCore

final class PlannerTests: XCTestCase {
    private func plan(_ t: Timetable, _ s: AppSettings, _ time: String) -> AlertPlan { AlertPlan.make(t, s, now: at(time, t.place.timeZoneID)) }
    private func on(_ day: String, _ plan: AlertPlan) -> [PlannedAlert] { plan.alerts.filter { $0.id.hasPrefix("ms.\(day).") } }

    func testDefaultsVibrateAndSunriseOff() {
        let s = settings()
        XCTAssertEqual(s.mode(.fajr), .vibrate)
        XCTAssertEqual(s.mode(.sunrise), .off)
        let p = plan(Fixture.london, s, "2026-12-06 00:01")
        XCTAssertEqual(on("2026-12-06", p).map(\.id), ["fajr", "dhuhr", "asr", "maghrib", "isha"].map { "ms.2026-12-06.\($0)" })
        XCTAssertEqual(on("2026-12-06", p)[3].title, "Maghrib · 3:55")
        XCTAssertEqual(on("2026-12-06", p)[3].body, "Time for Maghrib in London.")
        XCTAssertEqual(on("2026-12-06", p)[3].category, .alert)
    }

    func testModes() {
        let s = settings { $0.setAll(.adhan); $0.setMode(.silent, for: .isha); $0.setMode(.off, for: .asr); $0.setMode(.adhan, for: .sunrise) }
        XCTAssertEqual(s.mode(.sunrise), .off, "sunrise never takes an adhan")
        let day = on("2026-12-06", plan(Fixture.london, s, "2026-12-06 00:01"))
        XCTAssertEqual(day.map(\.moment), [.fajr, .dhuhr, .maghrib, .isha])
        XCTAssertEqual(day[0].category, .adhan)
        XCTAssertFalse(day[3].sound)
    }

    func testOnlyFutureAlertsAndUnderTheSystemLimit() {
        let p = plan(Fixture.london, settings(), "2026-12-06 13:52")
        XCTAssertEqual(p.alerts.first?.id, "ms.2026-12-06.maghrib")
        XCTAssertEqual(p.alerts.filter { $0.category != .runOut }.count, AlertPlan.limit)
        XCTAssertLessThanOrEqual(p.alerts.count, 63)
        XCTAssertEqual(Set(p.alerts.map(\.id)).count, p.alerts.count)
        XCTAssertEqual(p.until, LocalDay(2026, 12, 18))
    }

    func testRunningOutWarningTheEveningBefore() {
        let p = plan(Fixture.london, settings(), "2026-12-06 13:52")
        let warning = p.alerts.first { $0.id == AlertPlan.runOutID }!
        XCTAssertEqual(warning.date, at("2026-12-17 19:00", "Europe/London"))
        XCTAssertEqual(warning.category, .runOut)
    }

    func testRemindersBeforePrayers() {
        let s = settings { $0.preReminderMinutes = 15 }
        let day = on("2026-12-06", plan(Fixture.london, s, "2026-12-06 00:01"))
        let reminder = day.first { $0.id == "ms.2026-12-06.isha.pre" }!
        XCTAssertEqual(reminder.date, at("2026-12-06 17:18", "Europe/London"))
        XCTAssertEqual(reminder.title, "Isha in 15 min")
        XCTAssertEqual(reminder.body, "Isha is at 5:33 pm.")
        XCTAssertEqual(reminder.category, .reminder)
    }

    func testIftarIsTheMaghribAlertAndFiresOnce() {
        let p = plan(Fixture.londonRamadan, settings { $0.setAll(.adhan) }, "2027-02-19 00:01")
        let maghrib = at("2027-02-19 17:25", "Europe/London")
        let atIftar = p.alerts.filter { abs($0.date.timeIntervalSince(maghrib)) < 60 }
        XCTAssertEqual(atIftar.count, 1)
        XCTAssertEqual(atIftar[0].title, "Iftar — Maghrib")
        XCTAssertEqual(atIftar[0].body, "5:25 · time to break the fast.")
        XCTAssertEqual(atIftar[0].category, .adhan)
        XCTAssertEqual(on("2027-02-19", p).filter { $0.title.contains("Iftar") }.count, 1)
    }

    func testSuhoorAndImsakNeverCallTheAdhan() {
        let p = plan(Fixture.kualaLumpur, settings { $0.setAll(.adhan) }, "2027-02-19 00:01")
        let day = on("2027-02-19", p)
        let suhoor = day.first { $0.moment == .suhoor }!, imsak = day.first { $0.moment == .imsak }!
        XCTAssertEqual(suhoor.date, at("2027-02-19 05:38", "Asia/Kuala_Lumpur"))
        XCTAssertEqual(suhoor.category, .reminder)
        XCTAssertEqual(suhoor.body, "30 minutes until Imsak (6:08). Fajr is 6:18.")
        XCTAssertEqual(imsak.category, .reminder)
        XCTAssertEqual(imsak.body, "Stop eating soon. Fajr (6:18) ends suhoor.")
    }

    func testWhereImsakIsFajrThereIsOneAlert() {
        let p = plan(Fixture.londonRamadan, settings { $0.preReminderMinutes = 30 }, "2027-02-19 00:01")
        let day = on("2027-02-19", p)
        XCTAssertNil(day.first { $0.moment == .imsak })
        let fajr = at("2027-02-19 05:27", "Europe/London")
        XCTAssertEqual(day.filter { $0.date == fajr }.count, 1)
        XCTAssertEqual(day.first { $0.date == fajr }?.body, "Time for Fajr in London. Suhoor ends.")
        // The Suhoor reminder and the "before Fajr" reminder fall together: only Suhoor stays.
        XCTAssertEqual(day.filter { $0.date == fajr.addingTimeInterval(-1800) }.map(\.moment), [.suhoor])
        XCTAssertEqual(day.first { $0.moment == .suhoor }?.body, "30 minutes until Fajr (5:27), when suhoor ends.")
    }

    func testSuhoorCanBeSwitchedOff() {
        let p = plan(Fixture.kualaLumpur, settings { $0.suhoorMinutes = 0; $0.imsakAlert = false }, "2027-02-19 00:01")
        XCTAssertNil(p.alerts.first { $0.moment == .suhoor || $0.moment == .imsak })
    }

    func testIshaOnTopOfTheNextFajrIsOneAlert() {
        let t = Fixture.timetable("oslo-2027-06")
        let p = plan(t, settings(), "2027-06-21 02:00")
        let when = at("2027-06-22 01:19", "Europe/Oslo")
        XCTAssertEqual(p.alerts.filter { $0.date == when }.map(\.id), ["ms.2027-06-22.fajr"])
    }

    func testAlertsOffOnTheWatch() {
        XCTAssertTrue(plan(Fixture.london, settings { $0.alertsOnWatch = false }, "2026-12-06 00:01").alerts.isEmpty)
        let none = settings { $0.setAll(.off) }
        XCTAssertTrue(plan(Fixture.london, none, "2026-12-06 00:01").alerts.isEmpty)
    }
}
