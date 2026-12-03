import XCTest
@testable import BurnoutGuardCore

/// The same examples are in the Android NurseEditionTest.
final class NurseEditionTests: XCTestCase {
    let today = DayKey(year: 2026, month: 12, day: 3)

    func entry(_ daysAgo: Int, _ shift: ShiftType? = nil, _ length: ShiftLength? = nil,
               meal: Bool? = nil, late: Bool? = nil, sleep: Int = 4) -> CheckIn {
        CheckIn(day: today.adding(days: -daysAgo), sleep: sleep, energy: 4, mood: 4, hadDowntime: true,
                tookLunchBreak: meal, shift: shift, shiftLength: length, stayedLate: late)
    }

    private func has(_ patterns: [TrendPattern], _ match: (TrendPattern) -> Bool) -> Bool {
        patterns.contains(where: match)
    }

    override func tearDown() {
        Edition.current = .general
    }

    func testNightShiftRunNeedsTwoInARowEndingRecently() {
        XCTAssertEqual(TrendAnalyzer.report(checkIns: [entry(1, .night), entry(0, .night)], today: today).patterns.first,
                       .nightShiftRun(nights: 2))
        let isNight: (TrendPattern) -> Bool = { if case .nightShiftRun = $0 { return true }; return false }
        let broken = TrendAnalyzer.report(checkIns: [entry(2, .night), entry(1, .day), entry(0, .night)], today: today)
        XCTAssertFalse(has(broken.patterns, isNight))
        let old = TrendAnalyzer.report(checkIns: [entry(4, .night), entry(3, .night)], today: today)
        XCTAssertFalse(has(old.patterns, isNight))
    }

    func testMissedBreaksNeedTwoAndHalfOfAnsweredShifts() {
        let isMissed: (TrendPattern) -> Bool = { if case .missedBreaks = $0 { return true }; return false }
        let missed = (0...3).map { entry($0, .day, .twelvePlus, meal: $0 >= 2) }
        XCTAssertTrue(TrendAnalyzer.report(checkIns: missed, today: today).patterns.contains(.missedBreaks(missed: 2, shifts: 4)))
        let mostlyTaken = (0...4).map { entry($0, .day, meal: $0 != 0) }
        XCTAssertFalse(has(TrendAnalyzer.report(checkIns: mostlyTaken, today: today).patterns, isMissed))
        let daysOff = (0...3).map { entry($0, .off, meal: false) }
        XCTAssertFalse(has(TrendAnalyzer.report(checkIns: daysOff, today: today).patterns, isMissed))
    }

    func testLongShiftRunCountsTwelveHourShiftsThisWeek() {
        let week = [entry(6, .day, .twelvePlus), entry(4, .night, .twelvePlus), entry(2, .day, .twelvePlus),
                    entry(1, .day, .about10), entry(8, .day, .twelvePlus)]
        XCTAssertTrue(TrendAnalyzer.report(checkIns: week, today: today).patterns.contains(.longShiftRun(shifts: 3)))
    }

    func testPriorityPutsSleepAndMoodBeforeShiftPatterns() {
        let nights = (0...2).map { entry($0, .night, sleep: 1) }
        let patterns = TrendAnalyzer.report(checkIns: nights, today: today).patterns
        XCTAssertEqual(patterns[0], .poorSleepStreak(nights: 3))
        XCTAssertEqual(patterns[1], .nightShiftRun(nights: 3))
    }

    func testGeneralCheckInsNeverTriggerShiftPatterns() {
        let patterns = TrendAnalyzer.report(checkIns: (0...13).map { entry($0) }, today: today).patterns
        XCTAssertFalse(has(patterns) {
            switch $0 {
            case .nightShiftRun, .missedBreaks, .longShiftRun: return true
            default: return false
            }
        })
    }

    func testNurseWordingReplacesLunchWithMealBreaks() {
        let general = NudgeEngine.candidates(for: .steady, edition: .general)[0]
        XCTAssertEqual(general.id, "steady.lunch")
        XCTAssertEqual(general.action, .lunchReminder)
        let nurse = NudgeEngine.candidates(for: .steady, edition: .nurse)[0]
        XCTAssertEqual(nurse.title, "Keep your meal break")
        XCTAssertEqual(nurse.action, .breakReminder)
        let patterns: [TrendPattern] = [.poorSleepStreak(nights: 3), .lowMoodWeek(days: 4), .risingStrain(pointsPerDay: 4),
                                        .decliningRecovery(downtimeDays: 1, checkIns: 7), .strainAboveBaseline(points: 12),
                                        .lowEnergyStreak(days: 3), .nightShiftRun(nights: 2), .missedBreaks(missed: 2, shifts: 3),
                                        .longShiftRun(shifts: 3), .improving, .steady]
        let all = patterns.flatMap { NudgeEngine.candidates(for: $0, edition: .nurse) }
        XCTAssertEqual(Set(all.map(\.id)).count, all.count, "ids stay unique")
        let banned = ["diagnos", "disorder", "insomnia", "treat", "symptom", "\u{2014}"]
        for n in all {
            let text = "\(n.title) \(n.body) \(n.reason)".lowercased()
            XCTAssertFalse(text.contains("lunch"), "\(n.id) mentions lunch")
            XCTAssertNotEqual(n.action, .lunchReminder, n.id)
            for word in banned {
                XCTAssertFalse(text.contains(word), "\(n.id) contains \(word)")
            }
        }
    }

    func testNurseContentIsBuiltInAndSeparate() {
        Edition.current = .nurse
        let nurse = ContentLibrary.bundled
        XCTAssertEqual(nurse.edition, "nurse")
        XCTAssertTrue(nurse.isUsable)
        XCTAssertTrue(nurse.articles.items.contains { $0.id == "night-shifts" })
        XCTAssertTrue(nurse.evidence.entries.allSatisfy { $0.fields.contains("Nursing") || $0.fields.contains("all") })
        XCTAssertTrue(ContentConfig.url.absoluteString.contains("/content/nurse/v1/"))
        Edition.current = .general
        let general = ContentLibrary.bundled
        XCTAssertEqual(general.edition, "general")
        XCTAssertTrue(general.isUsable)
        Edition.current = .nurse
        XCTAssertFalse(general.isUsable, "a general pack is not usable in the nurse app")
    }

    func testWeekReviewCountsShifts() {
        let week = [entry(0, .night, .twelvePlus, late: true), entry(1, .night, .twelvePlus), entry(2, .off),
                    entry(3, .day, .upTo8, late: true)]
        let r = WeekReview.make(checkIns: week, today: today)
        XCTAssertEqual(r.shiftsWorked, 3)
        XCTAssertEqual(r.nightShifts, 2)
        XCTAssertEqual(r.longShifts, 2)
        XCTAssertEqual(r.stayedLateShifts, 2)
    }

    func testShiftAnswersAreStoredOnlyWhenGiven() throws {
        let data = try JSONEncoder().encode([entry(0, .night, .twelvePlus, meal: false, late: true), entry(1)])
        let text = try XCTUnwrap(String(data: data, encoding: .utf8))
        XCTAssertTrue(text.contains("\"shift\":\"night\""))
        XCTAssertTrue(text.contains("\"shiftLength\":\"twelvePlus\""))
        XCTAssertEqual(text.components(separatedBy: "\"shift\":").count - 1, 1)
        let back = try JSONDecoder().decode([CheckIn].self, from: data)
        XCTAssertEqual(back[0].shift, .night)
        XCTAssertNil(back[1].shift)
    }
}
