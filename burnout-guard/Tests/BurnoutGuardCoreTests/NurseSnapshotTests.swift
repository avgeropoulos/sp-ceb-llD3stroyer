import XCTest
@testable import BurnoutGuardCore

/// The free burnout snapshot and the personal paywall's wording (docs/NURSE-HOOK.md parts 1 and 2).
final class NurseSnapshotTests: XCTestCase {
    func testPercentileSentence() {
        XCTAssertEqual(NurseSnapshot.percentileSentence(62.4), "Your work load is heavier than 62 of 100 US nurses.")
        XCTAssertEqual(NurseSnapshot.percentileSentence(50), "Your work load is heavier than 50 of 100 US nurses.")
        XCTAssertEqual(NurseSnapshot.percentileSentence(30.2), "Your work load is lighter than 70 of 100 US nurses.")
        XCTAssertEqual(NurseSnapshot.percentileSentence(49.6), "Your work load is heavier than 50 of 100 US nurses.")
    }

    /// SB-02: the snapshot, the paywall and Where you could be project with one plan, the saved one or the
    /// standard plan (3 days a week, no changes).
    func testSnapshotProjectionUsesTheStandardPlan() throws {
        var profile = NurseProfile.typical
        profile.hoursPerWeek = 48
        profile.breaks = .rarelyNever
        let answers = [3, 3, 3, 3, 3, 3, 3]
        let score = try NurseMap.cbiScore(answers)
        let p = NurseSnapshot.projection(profile: profile, score: score)
        let reference = try NurseMap.project(profile: profile, answers: answers, daysPerWeek: 3, changes: [])
        XCTAssertEqual(p, reference)
        XCTAssertEqual(p.workPoints, 0)
        XCTAssertEqual(NurseSnapshot.paywallPlan(saved: nil), .standard)
        let saved = NurseMapPlanChoice(daysPerWeek: 2, changes: [.hours])
        XCTAssertEqual(NurseSnapshot.paywallPlan(saved: saved), saved)
    }

    func testPaywallAndWhereYouCouldBeShareOneProjection() throws {
        let profile = NurseProfile.typical
        let score = 58.0
        // No saved plan: point for point the same.
        let paywall = NurseMap.project(profile: profile, score: score, plan: NurseSnapshot.paywallPlan(saved: nil))
        let whereYouCouldBe = NurseMap.project(profile: profile, score: score, plan: NurseMap.activePlan(saved: nil))
        XCTAssertEqual(paywall, whereYouCouldBe)
        XCTAssertEqual(NurseSnapshot.projection(profile: profile, score: score), whereYouCouldBe)
        // A saved plan of 5 days: both use 5.
        let five = NurseMapPlanChoice(daysPerWeek: 5, changes: [])
        XCTAssertEqual(NurseSnapshot.paywallPlan(saved: five).daysPerWeek, 5)
        XCTAssertEqual(NurseMap.activePlan(saved: five).daysPerWeek, 5)
        XCTAssertEqual(NurseMap.project(profile: profile, score: score, plan: NurseSnapshot.paywallPlan(saved: five)),
                       NurseMap.project(profile: profile, score: score, plan: NurseMap.activePlan(saved: five)))
        XCTAssertEqual(NurseSnapshot.planToSave(hasSavedPlan: false, hasMapResult: true), .standard)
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
