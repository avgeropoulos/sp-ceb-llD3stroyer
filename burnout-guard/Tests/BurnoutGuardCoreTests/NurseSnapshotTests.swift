import XCTest
@testable import BurnoutGuardCore

/// The free burnout snapshot and the personal paywall's wording (docs/NURSE-HOOK.md parts 1 and 2).
final class NurseSnapshotTests: XCTestCase {
    func testPercentileSentence() {
        XCTAssertEqual(NurseSnapshot.percentileSentence(62.4), "Your work pattern is heavier than about 62% of US nurses'.")
        XCTAssertEqual(NurseSnapshot.percentileSentence(50), "Your work pattern is heavier than about 50% of US nurses'.")
        XCTAssertEqual(NurseSnapshot.percentileSentence(30.2), "Your work pattern is lighter than about 70% of US nurses'.")
        XCTAssertEqual(NurseSnapshot.percentileSentence(49.6), "Your work pattern is heavier than about 50% of US nurses'.")
    }

    func testSnapshotProjectionUsesFiveDaysAndNoChanges() throws {
        var profile = NurseProfile.typical
        profile.hoursPerWeek = 48
        profile.breaks = .rarelyNever
        let answers = [3, 3, 3, 3, 3, 3, 3]
        let score = try NurseMap.cbiScore(answers)
        let p = NurseSnapshot.projection(profile: profile, score: score)
        let reference = try NurseMap.project(profile: profile, answers: answers, daysPerWeek: 5, changes: [])
        XCTAssertEqual(p, reference)
        XCTAssertEqual(p.workPoints, 0)
        XCTAssertEqual(NurseSnapshot.paywallPlan(saved: nil), NurseSnapshot.plan)
        let saved = NurseMapPlanChoice(daysPerWeek: 2, changes: [.hours])
        XCTAssertEqual(NurseSnapshot.paywallPlan(saved: saved), saved)
    }

    func testProjectionAndPaywallLines() throws {
        let answers = [3, 3, 3, 3, 3, 3, 3]
        let p = NurseSnapshot.projection(profile: .typical, score: try NurseMap.cbiScore(answers))
        let s0 = NurseMap.whole(p.startScore)
        let plan12 = NurseMap.whole(try XCTUnwrap(p.scenario(.plan)).endScore)
        XCTAssertEqual(NurseSnapshot.projectionLine(p, date: "Feb 27"),
                       "If nothing changes: about \(s0). Practicing 5 days a week: about \(plan12) by Feb 27.")

        let summary = NurseSnapshot.paywallSummary(p, date: "Feb 27")
        let start = p.startLevel.rawValue
        let end = try XCTUnwrap(p.scenario(.plan)).endLevel.rawValue
        if start == end {
            XCTAssertEqual(summary, "Level \(start) now. With your plan, about \(plan12) of 100 by Feb 27, down from \(s0).")
        } else {
            XCTAssertEqual(summary, "Level \(start) now. With your plan, about Level \(end) by Feb 27.")
        }

        // A plan with no practice keeps the level, so the score sentence is used.
        let none = NurseMap.project(profile: .typical, score: 60, plan: NurseMapPlanChoice(daysPerWeek: 0, changes: []))
        XCTAssertEqual(NurseSnapshot.paywallSummary(none, date: "Mar 1"),
                       "Level \(none.startLevel.rawValue) now. Add practice days to your plan to see where it could take you.")
        // Strained (52) moving into Watch.
        let moving = NurseMap.project(profile: .typical, score: 52, plan: NurseMapPlanChoice(daysPerWeek: 7, changes: []))
        XCTAssertEqual(NurseSnapshot.paywallSummary(moving, date: "Mar 1"), "Level 3 now. With your plan, about Level 2 by Mar 1.")
    }

    func testEndDateAndSteps() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "America/New_York"))
        let now = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 5, hour: 9)))
        let end = NurseSnapshot.endDate(from: now, calendar: calendar)
        XCTAssertEqual(calendar.dateComponents([.month, .day], from: end), DateComponents(month: 2, day: 27))
        XCTAssertEqual(NurseSnapshot.firstSteps(.heavy), [.talkToSomeone, .muscleRelaxation, .bodyScan])
        XCTAssertEqual(NurseSnapshot.firstSteps(.steady), [.unwind, .breathing1])
    }

    func testWordingHasNoEmDashes() {
        let strings = [NurseSnapshot.introTitle, NurseSnapshot.introBody, NurseSnapshot.title, NurseSnapshot.projectionTitle,
                       NurseSnapshot.whatHelpsTitle, NurseSnapshot.startPlan, NurseSnapshot.notNow, NurseSnapshot.paywallTitle,
                       NurseSnapshot.planBenefit, NurseSnapshot.sleepBenefit, NurseSnapshot.payBenefit,
                       NurseSnapshot.credentialsBenefit]
        for s in strings {
            XCTAssertFalse(s.contains("\u{2014}"), s)
        }
    }
}
