import XCTest
@testable import BurnoutGuardCore

/// The same examples are in the Android WeekReviewTest.
final class WeekReviewTests: XCTestCase {
    let today = DayKey(year: 2026, month: 11, day: 29)

    func entry(_ daysAgo: Int, sleep: Int = 4, energy: Int = 4, mood: Int = 4, downtime: Bool = true, lunch: Bool? = nil) -> CheckIn {
        CheckIn(day: today.adding(days: -daysAgo), sleep: sleep, energy: energy, mood: mood, hadDowntime: downtime, tookLunchBreak: lunch)
    }

    func testEmptyWeek() {
        let r = WeekReview.make(checkIns: [entry(9)], today: today)
        XCTAssertEqual(r.headline, .noCheckIns)
        XCTAssertEqual(r.focus, .checkIn)
        XCTAssertEqual(r.checkIns, 0)
        XCTAssertNil(r.averageStrain)
        XCTAssertEqual(r.previousAverageStrain, entry(9).strain)
        XCTAssertEqual(r.firstDay, DayKey(year: 2026, month: 11, day: 23))
    }

    func testFirstWeekAndDayRange() {
        let r = WeekReview.make(checkIns: [entry(0), entry(6), entry(7, sleep: 1)].dropLast(), today: today)
        XCTAssertEqual(r.headline, .firstWeek)
        XCTAssertEqual(r.checkIns, 2)
        XCTAssertNil(r.lightestDay, "equal strain: no lightest or heaviest day")
    }

    func testHeavierWeekWithDowntimeFocus() {
        let last = (7...13).map { entry($0) }
        let this = (0...4).map { entry($0, sleep: 2, energy: 2, mood: 2, downtime: $0 == 0) }
        let r = WeekReview.make(checkIns: last + this, today: today)
        XCTAssertEqual(r.headline, .heavier)
        XCTAssertEqual(r.focus, .downtime)
        XCTAssertEqual(r.downtimeDays, 1)
        XCTAssertEqual(r.lightestDay, today, "today had downtime, so it is lighter")
        XCTAssertEqual(r.heaviestDay, today.adding(days: -4), "ties go to the earlier day")
    }

    func testLighterWeekSleepThenLunchFocus() {
        let last = (7...13).map { entry($0, sleep: 2, energy: 2, mood: 2, downtime: false) }
        let sleepy = (0...6).map { entry($0, sleep: 2, energy: 5, mood: 5) }
        let r1 = WeekReview.make(checkIns: last + sleepy, today: today)
        XCTAssertEqual(r1.headline, .lighter)
        XCTAssertEqual(r1.focus, .sleep)
        let lunches = (0...6).map { entry($0, lunch: $0 < 2) }
        let r2 = WeekReview.make(checkIns: lunches, today: today)
        XCTAssertEqual(r2.focus, .lunch)
        XCTAssertEqual(r2.lunchAnswered, 7)
        XCTAssertEqual(r2.lunchBreakDays, 2)
        let good = (0...6).map { entry($0, lunch: true) }
        XCTAssertEqual(WeekReview.make(checkIns: good + last, today: today).focus, .keepGoing)
    }

    func testSimilarWeekAndBreathing() {
        let both = (0...13).map { entry($0) }
        let breathing = [today, today, today.adding(days: -6), today.adding(days: -7), today.adding(days: 1)]
        let r = WeekReview.make(checkIns: both, breathingDays: breathing, today: today)
        XCTAssertEqual(r.headline, .similar)
        XCTAssertEqual(r.breathingSessions, 2)
        XCTAssertEqual(r.averageSleep, 4)
    }
}
