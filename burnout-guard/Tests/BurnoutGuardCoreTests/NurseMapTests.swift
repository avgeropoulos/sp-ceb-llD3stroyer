import XCTest
@testable import BurnoutGuardCore

/// Replays evidence/golden/nurse_map_cases.json, written by tools/nurse_map_engine.py,
/// and requires the same answers to within 1e-9. The Android tests replay the same file.
final class NurseMapTests: XCTestCase {
    private let tol = 1e-9

    private var root: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    }

    private func golden() throws -> [String: Any] {
        let data = try Data(contentsOf: root.appendingPathComponent("evidence/golden/nurse_map_cases.json"))
        return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    private func num(_ x: Any?) -> Double { (x as! NSNumber).doubleValue }

    private func profile(_ o: [String: Any]) -> NurseProfile {
        let shift = o["shiftLength"] as! String
        return NurseProfile(sex: NurseSex(rawValue: o["sex"] as! String)!,
                            age: o["age"] as! Int, yearsInNursing: o["yearsInNursing"] as! Int,
                            hoursPerWeek: o["hoursPerWeek"] as! Int,
                            setting: NurseSetting(rawValue: o["setting"] as! String)!,
                            directCare: o["directCare"] as! Bool,
                            shiftLength: shift == "unknown" ? nil : ShiftLength(rawValue: shift)!,
                            breaks: BreakAccess(rawValue: o["breaks"] as! String)!,
                            patientsPerNurse: o["patientsPerNurse"] as? Int)
    }

    func testBundledModelMatchesEvidenceCopy() throws {
        let evidence = try NurseMapModel.decode(Data(contentsOf: root.appendingPathComponent("evidence/nurse-map/model.json")))
        XCTAssertEqual(NurseMapModel.bundled, evidence)
        XCTAssertEqual(evidence.survey.quantiles.count, 101)
        XCTAssertEqual(zip(evidence.survey.quantiles, evidence.survey.quantiles.dropFirst()).filter { $0 > $1 }.count, 0)
        for id in ["staffing", "shift12", "shift10", "breaksRarely", "breaksSometimes"] {
            XCTAssertNotNil(evidence.metaFactor(id), id)
        }
        XCTAssertFalse(evidence.interventions(forStep: "talk-to-someone").isEmpty)
        XCTAssertNotNil(evidence.intervention("schedule-choice"))
        XCTAssertEqual(evidence.comparisonShares().count, 5)
        XCTAssertEqual(evidence.comparisonShares().reduce(0, +), 1, accuracy: 1e-6)
    }

    func testGoldenCases() throws {
        let cases = try XCTUnwrap(golden()["cases"] as? [[String: Any]])
        XCTAssertGreaterThanOrEqual(cases.count, 12)
        for c in cases {
            let name = c["name"] as! String
            let e = c["expected"] as! [String: Any]
            let result = try NurseMap.evaluate(profile: profile(c["profile"] as! [String: Any]), answers: c["answers"] as! [Int])
            XCTAssertEqual(result.linearPredictor, num(e["linearPredictor"]), accuracy: tol, "\(name) lp")
            XCTAssertEqual(result.likelihood, num(e["likelihood"]), accuracy: tol, "\(name) p")
            XCTAssertEqual(result.percentile, num(e["percentile"]), accuracy: tol, "\(name) percentile")
            XCTAssertEqual(result.cbiScore, num(e["cbiScore"]), accuracy: tol, "\(name) score")
            XCTAssertEqual(result.level.rawValue, e["level"] as! Int, "\(name) level")
            XCTAssertEqual(result.plan.map(\.rawValue), e["plan"] as! [String], "\(name) plan")
            let factors = e["factors"] as! [[String: Any]]
            XCTAssertEqual(result.factors.map(\.id), factors.map { $0["id"] as! String }, "\(name) factor order")
            for (a, f) in zip(result.factors, factors) {
                XCTAssertEqual(a.term, num(f["term"]), accuracy: tol, "\(name) \(a.id) term")
                XCTAssertEqual(a.multiplier, num(f["multiplier"]), accuracy: tol, "\(name) \(a.id) multiplier")
            }
        }
    }

    func testPercentileCases() throws {
        let cases = try XCTUnwrap(golden()["percentileCases"] as? [[String: Any]])
        XCTAssertGreaterThanOrEqual(cases.count, 10)
        let q = NurseMapModel.bundled.survey.quantiles
        for c in cases {
            XCTAssertEqual(NurseMap.percentile(num(c["p"]), quantiles: q), num(c["expected"]), accuracy: tol, "p=\(num(c["p"]))")
        }
    }

    func testScoreReversesItemFourAndNeedsSevenAnswers() throws {
        XCTAssertEqual(try NurseMap.cbiScore([0, 0, 0, 4, 0, 0, 0]), 0)
        XCTAssertEqual(try NurseMap.cbiScore([4, 4, 4, 0, 4, 4, 4]), 100)
        XCTAssertEqual(try NurseMap.cbiScore([2, 2, 2, 2, 2, 2, 2]), 50)
        XCTAssertThrowsError(try NurseMap.cbiScore([1, 1, 1])) { XCTAssertEqual($0 as? NurseMapError, .answersNeeded) }
        XCTAssertThrowsError(try NurseMap.cbiScore([1, 1, 1, 5, 1, 1, 1])) { XCTAssertEqual($0 as? NurseMapError, .answerOutOfRange) }
        XCTAssertThrowsError(try NurseMap.cbiScore([1, 1, 1, -1, 1, 1, 1]))
        XCTAssertEqual(NurseMap.scoreBand(49.9), "low")
        XCTAssertEqual(NurseMap.scoreBand(50), "moderate")
        XCTAssertEqual(NurseMap.scoreBand(75), "high")
        XCTAssertEqual(NurseMap.scoreBand(100), "severe")
    }

    func testProfileValidation() {
        XCTAssertTrue(NurseProfile.typical.isValid)
        var p = NurseProfile.typical
        p.age = 17
        XCTAssertFalse(p.isValid)
        XCTAssertThrowsError(try NurseMap.evaluate(profile: p, answers: [2, 2, 2, 2, 2, 2, 2])) {
            XCTAssertEqual($0 as? NurseMapError, .profileOutOfRange)
        }
        p = .typical; p.age = 81; XCTAssertFalse(p.isValid)
        p = .typical; p.yearsInNursing = 51; XCTAssertFalse(p.isValid)
        p = .typical; p.hoursPerWeek = 101; XCTAssertFalse(p.isValid)
        p = .typical; p.patientsPerNurse = 0; XCTAssertFalse(p.isValid)
        p = .typical; p.patientsPerNurse = 13; XCTAssertFalse(p.isValid)
        p = .typical; p.patientsPerNurse = 12; XCTAssertTrue(p.isValid)
        p.setting = .outpatient
        XCTAssertNil(p.normalized.patientsPerNurse)
        p.setting = .otherInpatient
        XCTAssertEqual(p.normalized.patientsPerNurse, 12)
    }

    func testLevelsAndBump() {
        XCTAssertEqual(NurseMap.level(score: 34.9, percentile: 10), .steady)
        XCTAssertEqual(NurseMap.level(score: 35, percentile: 10), .watch)
        XCTAssertEqual(NurseMap.level(score: 50, percentile: 10), .strained)
        XCTAssertEqual(NurseMap.level(score: 75, percentile: 10), .heavy)
        XCTAssertEqual(NurseMap.level(score: 10, percentile: 75), .watch)
        XCTAssertEqual(NurseMap.level(score: 40, percentile: 75), .strained)
        XCTAssertEqual(NurseMap.level(score: 60, percentile: 99), .strained)
        XCTAssertEqual(NurseMap.level(score: 80, percentile: 99), .heavy)
    }

    func testPlanOrdering() {
        XCTAssertEqual(NurseMap.plan(.steady).map(\.rawValue), ["unwind", "breathing-1"])
        XCTAssertEqual(NurseMap.plan(.watch).map(\.rawValue), ["paced-breathing", "protect-breaks", "unwind", "breathing-1"])
        XCTAssertEqual(NurseMap.plan(.heavy).map(\.rawValue),
                       ["talk-to-someone", "muscle-relaxation", "body-scan", "plan-recovery",
                        "paced-breathing", "protect-breaks", "unwind", "breathing-1"])
        for step in NurseMapPlanStep.allCases {
            XCTAssertFalse(step.title.contains("\u{2014}"))
            XCTAssertFalse(step.line.contains("\u{2014}"))
        }
    }

    func testGuidedSessionTotals() {
        XCTAssertEqual(GuidedSession.pacedBreathing.totalSeconds, 240)
        XCTAssertEqual(GuidedSession.muscleRelaxation.totalSeconds, 480)
        XCTAssertEqual(GuidedSession.bodyScan.totalSeconds, 360)
        XCTAssertEqual(GuidedSession.pacedBreathing.steps.count, 52)
        XCTAssertEqual(GuidedSession.pacedBreathing.steps.last?.text, "Done")
        XCTAssertEqual(GuidedSession.muscleRelaxation.steps.count, 1 + 14 + 1 + 14 + 1)
        XCTAssertEqual(GuidedSession.muscleRelaxation.steps[1].text, "Tense your hands and forearms... hold.")
        XCTAssertEqual(GuidedSession.muscleRelaxation.note, "Skip any area that hurts.")
        XCTAssertEqual(GuidedSession.bodyScan.steps.count, 10)
        XCTAssertEqual(GuidedSession.bodyScan.steps[1].text,
                       "Top of your head. Notice the area. If it feels tight, let it soften.")
        let s = GuidedSession.pacedBreathing
        XCTAssertEqual(s.stepIndex(at: 0), 0)
        XCTAssertEqual(s.stepIndex(at: 4), 1)
        XCTAssertEqual(s.stepIndex(at: 239.9), 51)
        XCTAssertEqual(s.stepIndex(at: 500), 51)
        XCTAssertEqual(s.stepStarts.last, 238)
        XCTAssertEqual(NurseMapPlanStep.bodyScan.guidedSession?.id, "body-scan")
        XCTAssertNil(NurseMapPlanStep.unwind.guidedSession)
    }

    func testDisplayHelpers() throws {
        XCTAssertEqual(NurseMap.twoSignificant(1.4049), "1.4")
        XCTAssertEqual(NurseMap.twoSignificant(0.7249), "0.72")
        XCTAssertEqual(NurseMap.twoSignificant(0.70), "0.7")
        XCTAssertEqual(NurseMap.twoSignificant(1.999), "2")
        XCTAssertEqual(NurseMap.whole(68.5), 69)
        XCTAssertEqual(NurseMap.whole(-0.5), -1)
        let e = try NurseMap.evaluate(profile: .typical, answers: [2, 2, 2, 2, 2, 2, 2])
        XCTAssertEqual(NurseMap.accessibilitySummary(e),
                       "Your score is 50 of 100 and your work-pattern likelihood is 58%, higher than about 69% of US nurses. Level 3: Strained.")
        // Only the sex factor (1.053) clears the 5% line for a typical nurse.
        XCTAssertEqual(e.shownFactors.map(\.id), ["sex"])
        XCTAssertEqual(e.shownFactors.first?.phrase, "about 1.1 times the odds")
        let heavy = try NurseMap.evaluate(profile: NurseProfile(sex: .female, age: 24, yearsInNursing: 1, hoursPerWeek: 60,
                                                                setting: .hospital, directCare: true, shiftLength: .twelvePlus,
                                                                breaks: .rarelyNever, patientsPerNurse: 8),
                                          answers: [3, 3, 3, 3, 3, 3, 3])
        XCTAssertLessThanOrEqual(heavy.shownFactors.count, 5)
    }

    func testStaffingCurveStartsAtOne() {
        let curve = NurseMapModel.bundled.staffingCurve()
        XCTAssertEqual(curve.map(\.patients), Array(4...10))
        XCTAssertEqual(curve[0].odds, 1, accuracy: 1e-12)
        let f = NurseMapModel.bundled.metaFactor("staffing")!
        XCTAssertEqual(curve[1].odds, f.or, accuracy: 1e-9)
        for p in curve { XCTAssertLessThanOrEqual(p.low, p.odds); XCTAssertGreaterThanOrEqual(p.high, p.odds) }
    }

    func testResultsKeepNewest24AndRetakePrompt() throws {
        var results: [NurseMapResult] = []
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        for i in 0..<30 {
            results = NurseMap.appending(NurseMapResult(date: start.addingTimeInterval(Double(i) * 86_400), cbiScore: 50,
                                                        likelihood: 0.5, percentile: 40, level: .strained), to: results)
        }
        XCTAssertEqual(results.count, 24)
        XCTAssertEqual(results.first?.date, start.addingTimeInterval(6 * 86_400))
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        XCTAssertFalse(NurseMap.isRetakeDue(lastResult: nil, now: start, calendar: utc))
        XCTAssertFalse(NurseMap.isRetakeDue(lastResult: start, now: start.addingTimeInterval(13 * 86_400), calendar: utc))
        XCTAssertTrue(NurseMap.isRetakeDue(lastResult: start, now: start.addingTimeInterval(14 * 86_400), calendar: utc))
    }

    func testStoreSavesExportsAndDeletesTheMap() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("nurse-map-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let store = CheckInStore(fileURL: url)
        var profile = NurseProfile.typical
        profile.setting = .outpatient
        profile.patientsPerNurse = 5
        let e = try NurseMap.evaluate(profile: profile, answers: [1, 1, 1, 3, 1, 1, 1])
        try store.saveNurseMap(profile: profile, result: NurseMapResult(e, date: Date(timeIntervalSince1970: 1_800_000_000), comparison: 2))

        let reloaded = CheckInStore(fileURL: url)
        try reloaded.load()
        XCTAssertEqual(reloaded.data.nurseProfile?.setting, .outpatient)
        XCTAssertNil(reloaded.data.nurseProfile?.patientsPerNurse)
        XCTAssertEqual(reloaded.data.nurseMapResults.count, 1)
        XCTAssertEqual(reloaded.data.nurseMapResults.first?.comparison, 2)
        let exported = String(decoding: try reloaded.exportJSON(), as: UTF8.self)
        XCTAssertTrue(exported.contains("nurseMapResults"))
        XCTAssertTrue(exported.contains("nurseProfile"))

        try reloaded.deleteAll()
        XCTAssertNil(reloaded.data.nurseProfile)
        XCTAssertTrue(reloaded.data.nurseMapResults.isEmpty)
    }

    func testOldFilesWithoutTheMapStillLoad() throws {
        let json = #"{"version":1,"checkIns":[],"nudges":[]}"#
        let data = try JSONDecoder().decode(StoredData.self, from: Data(json.utf8))
        XCTAssertNil(data.nurseProfile)
        XCTAssertTrue(data.nurseMapResults.isEmpty)
    }
}
