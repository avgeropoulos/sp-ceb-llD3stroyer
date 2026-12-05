import XCTest
@testable import BurnoutGuardCore

/// The nurse app's layout wording (docs/NURSE-NAV.md).
final class NurseLayoutTests: XCTestCase {
    func testGreetingByHour() {
        XCTAssertEqual(NurseLayout.greeting(hour: 0), "Good evening")
        XCTAssertEqual(NurseLayout.greeting(hour: 4), "Good evening")
        XCTAssertEqual(NurseLayout.greeting(hour: 5), "Good morning")
        XCTAssertEqual(NurseLayout.greeting(hour: 11), "Good morning")
        XCTAssertEqual(NurseLayout.greeting(hour: 12), "Good afternoon")
        XCTAssertEqual(NurseLayout.greeting(hour: 16), "Good afternoon")
        XCTAssertEqual(NurseLayout.greeting(hour: 17), "Good evening")
        XCTAssertEqual(NurseLayout.greeting(hour: 23), "Good evening")
    }

    func testFeelSegmentsAndShares() {
        XCTAssertEqual(NurseLayout.feelSegment(score: 0), .steady)
        XCTAssertEqual(NurseLayout.feelSegment(score: 34.9), .steady)
        XCTAssertEqual(NurseLayout.feelSegment(score: 35), .watch)
        XCTAssertEqual(NurseLayout.feelSegment(score: 50), .strained)
        XCTAssertEqual(NurseLayout.feelSegment(score: 74.9), .strained)
        XCTAssertEqual(NurseLayout.feelSegment(score: 75), .heavy)
        XCTAssertEqual(NurseLayout.feelSegment(score: 100), .heavy)
        let shares = NurseMapLevel.allCases.map(NurseLayout.segmentShare)
        XCTAssertEqual(shares, [0.35, 0.15, 0.25, 0.25])
        XCTAssertEqual(NurseLayout.scoreLabel(62.5), "63 of 100")
        XCTAssertEqual(NurseLayout.meterFraction(-3), 0)
        XCTAssertEqual(NurseLayout.meterFraction(40), 0.4)
        XCTAssertEqual(NurseLayout.meterFraction(130), 1)
    }

    func testWorkLoadText() {
        XCTAssertEqual(NurseLayout.workLoadText(percentile: 62.4), "Heavier than 62 of 100 US nurses")
        XCTAssertEqual(NurseLayout.workLoadText(percentile: 50), "Heavier than 50 of 100 US nurses")
        XCTAssertEqual(NurseLayout.workLoadText(percentile: 49.5), "Heavier than 50 of 100 US nurses")
        XCTAssertEqual(NurseLayout.workLoadText(percentile: 49.4), "Lighter than 51 of 100 US nurses")
        XCTAssertEqual(NurseLayout.workLoadText(percentile: 0), "Lighter than 100 of 100 US nurses")
        XCTAssertEqual(NurseLayout.workLoadText(percentile: 100), "Heavier than 100 of 100 US nurses")
    }

    func testTakeaway() {
        XCTAssertEqual(NurseLayout.takeaway(level: .steady, percentile: 30),
                       "Lighter load, and you're coping well. Keep your small habits.")
        XCTAssertEqual(NurseLayout.takeaway(level: .watch, percentile: 49.6),
                       "Heavy load, but you're coping for now. Protect your recovery.")
        XCTAssertEqual(NurseLayout.takeaway(level: .strained, percentile: 20),
                       "You're feeling it, even with a lighter load. Recovery comes first.")
        XCTAssertEqual(NurseLayout.takeaway(level: .heavy, percentile: 80),
                       "Heavy load, and you're feeling it. Your plan starts with the biggest wins.")
    }

    func testSummaryAndChip() {
        XCTAssertEqual(NurseLayout.whereYouAreSummary(score: 57.1, level: .strained, percentile: 62.4),
                       "How you feel: 57 of 100, Strained. Your work load: Heavier than 62 of 100 US nurses. Heavy load, and you're feeling it. Your plan starts with the biggest wins.")
        // The segment follows the score; the level can be one higher from the work pattern.
        XCTAssertEqual(NurseLayout.whereYouAreSummary(score: 40, level: .strained, percentile: 80),
                       "How you feel: 40 of 100, Watch. Your work load: Heavier than 80 of 100 US nurses. Heavy load, and you're feeling it. Your plan starts with the biggest wins.")
        XCTAssertEqual(NurseLayout.levelChip(.strained), "Level 3: Strained")
    }

    func testWhereYouCouldBeLine() throws {
        let p = NurseMap.project(profile: .typical, score: 62, plan: .standard)
        let plan12 = NurseMap.whole(try XCTUnwrap(p.scenario(.plan)).endScore)
        XCTAssertEqual(NurseLayout.whereYouCouldBeLine(p, date: "Feb 27"),
                       "If nothing changes: about 62. With your plan: about \(plan12) by Feb 27.")
    }

    func testQuadrantsAndSide() {
        XCTAssertEqual(NurseLayout.Quadrant.allCases.map(\.label), [
            "Lighter load, feeling it", "Heavier load, feeling it",
            "Lighter load, feeling OK", "Heavier load, feeling OK"
        ])
        XCTAssertTrue(NurseLayout.Quadrant.topRight.isTop)
        XCTAssertTrue(NurseLayout.Quadrant.topRight.isRight)
        XCTAssertFalse(NurseLayout.Quadrant.bottomLeft.isTop)
        XCTAssertFalse(NurseLayout.Quadrant.bottomLeft.isRight)
        XCTAssertEqual(NurseLayout.mapSide(availableWidth: 343), 343)
        XCTAssertEqual(NurseLayout.mapSide(availableWidth: 900), 420)
        XCTAssertEqual(NurseLayout.mapAcrossSubtitle,
                       "Out of 100 US nurses, how many have a lighter work load than yours")
        XCTAssertEqual(NurseLayout.mapMedianX, 50)
        XCTAssertEqual(NurseLayout.mapTopQuarterX, 75)
        XCTAssertEqual(NurseLayout.mapAcrossTicks, [0, 25, 50, 75, 100])
    }

    func testShiftsLately() {
        let today = DayKey(year: 2026, month: 12, day: 5)
        func day(_ ago: Int, shift: ShiftType?, length: ShiftLength? = nil, lunch: Bool? = nil) -> CheckIn {
            CheckIn(day: today.adding(days: -ago), sleep: 3, energy: 3, mood: 3, bodySignals: [],
                    hadDowntime: true, tookLunchBreak: lunch, shift: shift, shiftLength: length)
        }
        XCTAssertNil(NurseLayout.shiftsLately(checkIns: [], today: today))
        // Shift answers only older than 7 days: no card.
        XCTAssertNil(NurseLayout.shiftsLately(checkIns: [day(0, shift: nil), day(7, shift: .night)], today: today))

        let checkIns = [
            day(8, shift: .night, length: .twelvePlus, lunch: false),
            day(5, shift: .night, length: .twelvePlus, lunch: false),
            day(3, shift: .day, length: .upTo8, lunch: true),
            day(2, shift: .off),
            day(0, shift: .evening, length: .twelvePlus, lunch: true)
        ]
        let lately = NurseLayout.shiftsLately(checkIns: checkIns, today: today)
        XCTAssertEqual(lately, NurseLayout.ShiftsLately(shiftsWorked: 3, nightShifts: 1, longShifts: 2,
                                                        mealBreaks: 2, mealAnswered: 3))
        XCTAssertEqual(lately?.rows, ["Shifts worked: 3", "Night shifts: 1", "12 hours or more: 2",
                                      "Meal breaks: 2 of 3 shifts"])

        let offOnly = NurseLayout.shiftsLately(checkIns: [day(1, shift: .off)], today: today)
        XCTAssertEqual(offOnly?.rows, ["Shifts worked: 0", "Night shifts: 0", "12 hours or more: 0"])
    }
}
