import XCTest
@testable import BurnoutGuardCore

/// What VoiceOver reads for the Trends chart, the Outlook days and Your progress's week.
final class SpokenSummariesTests: XCTestCase {
    /// A Monday.
    private let today = DayKey(year: 2026, month: 12, day: 7)

    // MARK: - Trends

    func testTrendSummaryWithSeveralCheckIns() {
        let text = TrendSpoken.summary(measure: "Day strain", values: [40.4, 32, 61.6, 45], windowDays: 7, outOf: 100)
        XCTAssertEqual(text, "Day strain, last 7 days: 4 check-ins. Lowest 32, highest 62, most recent 45, out of 100.")
    }

    func testTrendSummaryWithOneCheckIn() {
        let text = TrendSpoken.summary(measure: "Sleep", values: [3], windowDays: 30, outOf: 5)
        XCTAssertEqual(text, "Sleep, last 30 days: 1 check-in, 3 out of 5.")
    }

    func testTrendSummaryWithNoCheckIns() {
        XCTAssertEqual(TrendSpoken.summary(measure: "Mood", values: [], windowDays: 7, outOf: 5),
                       "Mood, last 7 days: no check-ins yet.")
    }

    func testTrendPointValueIsAWholeNumber() {
        XCTAssertEqual(TrendSpoken.value(44.6, outOf: 100), "45 out of 100")
        XCTAssertEqual(TrendSpoken.value(4, outOf: 5), "4 out of 5")
    }

    // MARK: - Outlook

    private func outlookDay(expected: Double, low: Double, high: Double, tag: DayTag) -> OutlookDay {
        OutlookDay(day: today, horizon: 1, expected: expected, low: low, high: high, pHeavier: 0.2, tag: tag)
    }

    func testOutlookDayOrdinary() {
        let day = outlookDay(expected: 44.6, low: 38.2, high: 51.5, tag: .none)
        XCTAssertNil(day.tagSpoken(nurse: false))
        XCTAssertEqual(day.spoken(weekday: "Monday", nurse: false), "Monday: about 45, likely between 38 and 52.")
    }

    func testOutlookDayTagsAreSpoken() {
        let likely = outlookDay(expected: 70, low: 60, high: 80, tag: .likelyHeavier)
        XCTAssertEqual(likely.spoken(weekday: "Friday", nurse: false),
                       "Friday: about 70, likely between 60 and 80. Likely heavier than usual.")
        let possibly = outlookDay(expected: 55, low: 45, high: 65, tag: .possiblyHeavier)
        XCTAssertEqual(possibly.tagSpoken(nurse: false), "Could be heavier than usual")
    }

    /// Shiftbloom never says "likely" about the user's own numbers (docs/SHIFTBLOOM-TRUST.md SB-02b).
    func testOutlookDayInShiftbloomSaysNoLikely() {
        let likely = outlookDay(expected: 70, low: 60, high: 80, tag: .likelyHeavier)
        XCTAssertEqual(likely.spoken(weekday: "Friday", nurse: true),
                       "Friday: about 70, between 60 and 80. Probably heavier than usual.")
        let possibly = outlookDay(expected: 55, low: 45, high: 65, tag: .possiblyHeavier)
        XCTAssertEqual(possibly.spoken(weekday: "Monday", nurse: true),
                       "Monday: about 55, between 45 and 65. Could be heavier than usual.")
        let ordinary = outlookDay(expected: 98, low: 100, high: 96, tag: .none)
        XCTAssertEqual(ordinary.spoken(weekday: "Sunday", nurse: true), "Sunday: about 98, between 96 and 100.")
    }

    func testOutlookDayRangeIsInOrder() {
        // A clamped interval can come out reversed; the spoken range always runs low to high.
        let day = outlookDay(expected: 98, low: 100, high: 96, tag: .none)
        XCTAssertEqual(day.spoken(weekday: "Sunday", nurse: false), "Sunday: about 98, likely between 96 and 100.")
    }

    // MARK: - Your progress: this week

    func testWeekSummaryCountsGoalDaysAndNamesEachDay() {
        var p = CareProgress.empty(goal: 20)
        p.week = [0, 25, 10, 20, 30, 0, 5]
        let text = NurseProgress.weekAccessibility(p, today: today)
        XCTAssertEqual(text, "Daily goal of 20 points met on 3 of 7 days. Tuesday: 0 points. Wednesday: 25 points. "
                       + "Thursday: 10 points. Friday: 20 points. Saturday: 30 points. Sunday: 0 points. Monday: 5 points.")
    }

    func testWeekSummaryWithAShortWeekPadsWithZero() {
        var p = CareProgress.empty(goal: 10)
        p.week = [10]
        let text = NurseProgress.weekAccessibility(p, today: today)
        XCTAssertTrue(text.hasPrefix("Daily goal of 10 points met on 1 of 7 days. Tuesday: 10 points."), text)
        XCTAssertTrue(text.hasSuffix("Monday: 0 points."), text)
    }

    func testSpokenTextHasNoEmDashes() {
        var p = CareProgress.empty()
        p.week = Array(repeating: 0, count: 7)
        let samples = [
            TrendSpoken.summary(measure: "Energy", values: [2, 3], windowDays: 7, outOf: 5),
            outlookDay(expected: 50, low: 40, high: 60, tag: .likelyHeavier).spoken(weekday: "Monday"),
            NurseProgress.weekAccessibility(p, today: today)
        ]
        for text in samples {
            XCTAssertFalse(text.contains("\u{2014}"), text)
        }
    }
}
