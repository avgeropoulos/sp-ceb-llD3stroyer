import XCTest
@testable import BurnoutGuardCore

final class MonthRecapTests: XCTestCase {
    let today = DayKey(year: 2026, month: 12, day: 24)
    let utc: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    func day(_ d: Int, month: Int = 12, year: Int = 2026) -> DayKey { DayKey(year: year, month: month, day: d) }

    func entry(_ day: DayKey, sleep: Int = 4, shift: ShiftType? = nil, length: ShiftLength? = nil,
               meal: Bool? = nil) -> CheckIn {
        CheckIn(day: day, sleep: sleep, energy: 4, mood: 4, hadDowntime: true,
                tookLunchBreak: meal, shift: shift, shiftLength: length)
    }

    func days(_ range: ClosedRange<Int>, month: Int = 12, sleep: Int = 4) -> [CheckIn] {
        range.map { entry(day($0, month: month), sleep: sleep) }
    }

    func map(_ score: Double, _ d: DayKey) -> NurseMapResult {
        NurseMapResult(date: d.date(in: utc), cbiScore: score, likelihood: 0.3, percentile: 50, level: .watch)
    }

    func recap(_ checkIns: [CheckIn], goodThings: [GoodThingsEntry] = [], sessions: [DayKey] = [],
               maps: [NurseMapResult] = [], today: DayKey? = nil) -> MonthRecap {
        MonthRecap.make(today: today ?? self.today, checkIns: checkIns, goodThings: goodThings,
                        sessions: sessions, mapResults: maps, calendar: utc)
    }

    func good(_ d: DayKey, _ n: Int) -> GoodThingsEntry {
        GoodThingsEntry(date: d, items: (0..<n).map { GoodThing(what: "Thing \($0)") })
    }

    func value(_ r: MonthRecap, _ label: String) -> String? { r.rows.first { $0.label == label }?.value }

    // MARK: - Empty and early

    func testEmptyMonth() {
        let r = recap([], today: day(5))
        XCTAssertEqual(r.monthName, "December")
        XCTAssertTrue(r.isEarly)
        XCTAssertEqual(r.rows, [MonthRecap.Row("Check-ins", "0 of 5 days")])
        XCTAssertEqual(r.headline, "Check in a few more days to see your month take shape.")
        XCTAssertEqual(r.accessibilitySummary,
                       "Your month, December. Check-ins: 0 of 5 days. Check in a few more days to see your month take shape.")
    }

    func testFirstOfMonthSaysOneDay() {
        let r = recap([entry(day(1))], today: day(1))
        XCTAssertEqual(r.rows, [MonthRecap.Row("Check-ins", "1 of 1 day")])
    }

    func testFewerThanThreeShowsOnlyCheckInsEvenWithOtherData() {
        let checkIns = [entry(day(2), shift: .night, length: .twelvePlus, meal: false), entry(day(3))]
        let r = recap(checkIns, goodThings: [good(day(2), 3)], sessions: [day(2)],
                      maps: [map(60, day(2)), map(40, day(3))])
        XCTAssertTrue(r.isEarly)
        XCTAssertEqual(r.rows.map(\.label), ["Check-ins"])
        XCTAssertEqual(r.rows[0].value, "2 of 24 days")
    }

    func testWindowIsThisCalendarMonthUpToToday() {
        // November, a future December day, and last year's December do not count.
        let checkIns = days(1...3) + [entry(day(30, month: 11)), entry(day(25)), entry(day(10, year: 2025))]
        let r = recap(checkIns)
        XCTAssertEqual(value(r, "Check-ins"), "3 of 24 days")
    }

    // MARK: - Strain

    func testStrainUsesTrendsScoreWithoutLastMonth() {
        let checkIns = [entry(day(1), sleep: 1), entry(day(2), sleep: 3), entry(day(3), sleep: 5)]
        let r = recap(checkIns)
        let expected = NurseMap.whole(checkIns.map(\.strain).reduce(0, +) / 3)
        XCTAssertEqual(value(r, "Average day strain"), "\(expected)")
    }

    func testStrainDeltaWording() {
        XCTAssertEqual(MonthRecap.strainValue(40, change: 1), "40, about the same as last month")
        XCTAssertEqual(MonthRecap.strainValue(40, change: -1), "40, about the same as last month")
        XCTAssertEqual(MonthRecap.strainValue(40, change: 2), "40, up 2 from last month (tougher)")
        XCTAssertEqual(MonthRecap.strainValue(40, change: -2), "40, down 2 from last month (lighter)")
        XCTAssertEqual(MonthRecap.strainValue(40, change: 1.4), "40, about the same as last month")
        XCTAssertEqual(MonthRecap.strainValue(40, change: -1.6), "40, down 2 from last month (lighter)")
        XCTAssertEqual(MonthRecap.strainValue(40.4, change: nil), "40")
    }

    func testStrainAgainstLastMonth() {
        let same = recap(days(20...30, month: 11) + days(1...3))
        XCTAssertEqual(value(same, "Average day strain"), "\(NurseMap.whole(entry(day(1)).strain)), about the same as last month")

        let heavier = recap(days(20...30, month: 11, sleep: 5) + days(1...3, sleep: 1))
        let diff = NurseMap.whole(entry(day(1), sleep: 1).strain - entry(day(1), sleep: 5).strain)
        XCTAssertEqual(value(heavier, "Average day strain"), "\(NurseMap.whole(entry(day(1), sleep: 1).strain)), up \(diff) from last month (tougher)")
        XCTAssertEqual(heavier.headline, "Here's your month so far.")
    }

    func testLastMonthIsTheWholePreviousCalendarMonth() {
        // January compares with December of the year before; October does not count.
        let jan = day(10, month: 1, year: 2027)
        let checkIns = [entry(day(5, month: 10), sleep: 1)] + days(1...31, month: 12, sleep: 1)
            + (1...3).map { entry(day($0, month: 1, year: 2027), sleep: 5) }
        let r = recap(checkIns, today: jan)
        XCTAssertEqual(r.monthName, "January")
        XCTAssertTrue(value(r, "Average day strain")?.contains("down") ?? false)
        XCTAssertEqual(r.headline, "A lighter month than the last one.")
    }

    // MARK: - Headlines, in order

    func testHeadlineMapScoreFell() {
        let maps = [map(54.4, day(2)), map(50, day(10)), map(46.4, day(20)), map(80, day(28, month: 11))]
        // Also lighter, 20+ days and 10+ good things: the map wins.
        let r = recap(days(1...30, month: 11, sleep: 1) + days(1...22, sleep: 5),
                      goodThings: [good(day(3), 3), good(day(4), 3), good(day(5), 3), good(day(6), 3)], maps: maps)
        XCTAssertEqual(r.headline, "Your map score came down 8 points this month.")
        XCTAssertEqual(value(r, "Burnout map score"), "54 to 46")
    }

    func testMapFallOfFourIsNotTheHeadline() {
        let r = recap(days(1...3), maps: [map(50, day(1)), map(46, day(2))])
        XCTAssertEqual(r.headline, "Here's your month so far.")
        XCTAssertEqual(value(r, "Burnout map score"), "50 to 46")
    }

    func testHeadlineLighterMonth() {
        let r = recap(days(1...30, month: 11, sleep: 2) + days(1...21, sleep: 4),
                      maps: [map(50, day(1)), map(48, day(2))])
        XCTAssertEqual(r.headline, "A lighter month than the last one.")
    }

    func testHeadlineStrongHabit() {
        let r = recap(days(1...30, month: 11) + days(1...20), goodThings: [good(day(1), 3), good(day(2), 3), good(day(3), 3), good(day(4), 1)])
        XCTAssertEqual(r.headline, "You checked in on 20 days this month. That's a strong habit.")
    }

    func testHeadlineGoodThings() {
        let r = recap(days(1...19), goodThings: [good(day(1), 3), good(day(2), 3), good(day(3), 3), good(day(4), 1)])
        XCTAssertEqual(r.headline, "10 good things noted this month.")
        XCTAssertEqual(value(r, "Three good things"), "10 noted")
    }

    func testHeadlineOtherwise() {
        let r = recap(days(1...19), goodThings: [good(day(1), 3), good(day(2), 3), good(day(3), 3)])
        XCTAssertEqual(r.headline, "Here's your month so far.")
    }

    // MARK: - Rows

    func testRowHiding() {
        let r = recap(days(1...3))
        XCTAssertFalse(r.isEarly)
        XCTAssertEqual(r.rows.map(\.label), ["Check-ins", "Average day strain"])
    }

    func testAllRowsInOrder() {
        let checkIns = [
            entry(day(1), shift: .night, length: .twelvePlus, meal: false),
            entry(day(2), shift: .night, length: .about10, meal: true),
            entry(day(3), shift: .day, length: .twelvePlus),
            entry(day(4), shift: .off),
            entry(day(30, month: 11), shift: .night, length: .twelvePlus, meal: true)
        ]
        let r = recap(checkIns,
                      goodThings: [good(day(2), 2), good(day(29, month: 11), 3)],
                      sessions: [day(1), day(3), day(3), day(30, month: 11), day(25)],
                      maps: [map(60, day(1)), map(57, day(4)), map(70, day(30, month: 11))])
        XCTAssertEqual(r.rows.map(\.label), ["Check-ins", "Average day strain", "Shifts", "Meal breaks",
                                             "Three good things", "Recovery sessions", "Burnout map score"])
        XCTAssertLessThanOrEqual(r.rows.count, 7)
        XCTAssertEqual(value(r, "Check-ins"), "4 of 24 days")
        XCTAssertEqual(value(r, "Shifts"), "3 shifts: 2 nights, 2 of them 12 hours or longer")
        XCTAssertEqual(value(r, "Meal breaks"), "1 of 2 shifts")
        XCTAssertEqual(value(r, "Three good things"), "2 noted")
        XCTAssertEqual(value(r, "Recovery sessions"), "2")
        XCTAssertEqual(value(r, "Burnout map score"), "60 to 57")
        XCTAssertEqual(r.accessibilitySummary.hasPrefix("Your month, December. Here's your month so far. Check-ins: 4 of 24 days."), true)
    }

    func testSingularShiftWording() {
        let checkIns = [entry(day(1), shift: .night, meal: true)] + days(2...3)
        let r = recap(checkIns)
        XCTAssertEqual(value(r, "Shifts"), "1 shift: 1 night, 0 of them 12 hours or longer")
        XCTAssertEqual(value(r, "Meal breaks"), "1 of 1 shift")
    }

    func testOneMapResultHidesMapRow() {
        let r = recap(days(1...3), maps: [map(60, day(1))])
        XCTAssertNil(value(r, "Burnout map score"))
    }

    func testNoEmDashes() {
        let r = recap(days(1...30, month: 11) + days(1...3), goodThings: [good(day(1), 1)], sessions: [day(1)])
        XCTAssertFalse(([r.headline, r.accessibilitySummary] + r.rows.flatMap { [$0.label, $0.value] }).joined().contains("\u{2014}"))
        XCTAssertFalse(MonthRecap.earlyLine.contains("\u{2014}"))
    }

    // MARK: - Hard shifts (docs/NURSE-TOOLS.md part 3)

    func testHardShiftsRowAfterGoodThingsOnlyWhenOneOrMore() {
        let none = MonthRecap.make(today: today, checkIns: days(1...3), goodThings: [good(day(2), 1)], sessions: [],
                                   mapResults: [], hardShifts: [day(30, month: 11)], calendar: utc)
        XCTAssertNil(value(none, "Hard shifts"))
        let r = MonthRecap.make(today: today, checkIns: days(1...3), goodThings: [good(day(2), 1)], sessions: [day(2)],
                                mapResults: [], hardShifts: [day(3), day(10), day(25), day(30, month: 11)], calendar: utc)
        XCTAssertEqual(r.rows.map(\.label), ["Check-ins", "Average day strain", "Three good things", "Hard shifts",
                                             "Recovery sessions"])
        XCTAssertEqual(value(r, "Hard shifts"), "2")
        XCTAssertTrue(r.accessibilitySummary.contains("Hard shifts: 2."))
        // Still at most 7 rows.
        let checkIns = [entry(day(1), shift: .night, length: .twelvePlus, meal: false)] + days(2...4)
        let full = MonthRecap.make(today: today, checkIns: checkIns, goodThings: [good(day(2), 2)], sessions: [day(1)],
                                   mapResults: [map(60, day(1)), map(57, day(4))], hardShifts: [day(1)], calendar: utc)
        XCTAssertEqual(full.rows.map(\.label), ["Check-ins", "Average day strain", "Shifts", "Meal breaks",
                                                "Three good things", "Hard shifts", "Recovery sessions"])
    }

    func testEarlyMonthHidesHardShifts() {
        let r = MonthRecap.make(today: today, checkIns: days(1...2), goodThings: [], sessions: [], mapResults: [],
                                hardShifts: [day(1)], calendar: utc)
        XCTAssertTrue(r.isEarly)
        XCTAssertEqual(r.rows.map(\.label), ["Check-ins"])
    }
}
