import XCTest
@testable import BurnoutGuardCore

/// Replays `whatHelpsCases` and `perHundredCases` in evidence/golden/nurse_map_cases.json
/// (tools/nurse_map_engine.py `what_helps()` and `per_hundred()`) to within 1e-9, plus the
/// wording rules of docs/NURSE-MAP.md §10 and §11.
final class NurseMapWhatHelpsTests: XCTestCase {
    private let tol = 1e-9

    private var root: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    }

    private func golden() throws -> [String: Any] {
        let data = try Data(contentsOf: root.appendingPathComponent("evidence/golden/nurse_map_cases.json"))
        return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    private func num(_ x: Any?) -> Double { (x as! NSNumber).doubleValue }

    private func profile(_ x: Any?) -> NurseProfile? {
        guard let o = x as? [String: Any] else { return nil }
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

    func testGoldenWhatHelpsCases() throws {
        let cases = try XCTUnwrap(golden()["whatHelpsCases"] as? [[String: Any]])
        XCTAssertGreaterThanOrEqual(cases.count, 11)
        var sawNoMap = false, sawStaffing = false
        for c in cases {
            let name = c["name"] as! String
            let expected = c["expected"] as! [[String: Any]]
            let prof = profile(c["profile"])
            if prof == nil { sawNoMap = true }
            let items = NurseMap.whatHelps(profile: prof)
            XCTAssertEqual(items.map(\.id), expected.map { $0["id"] as! String }, "\(name) ids in order")
            for (item, e) in zip(items, expected) {
                let tag = "\(name) \(item.id)"
                XCTAssertEqual(item.points, num(e["points"]), accuracy: tol, "\(tag) points")
                XCTAssertEqual(item.low, num(e["low"]), accuracy: tol, "\(tag) low")
                XCTAssertEqual(item.high, num(e["high"]), accuracy: tol, "\(tag) high")
                XCTAssertEqual(item.evidence.rawValue, e["evidence"] as! String, "\(tag) evidence")
                XCTAssertEqual(item.workChange?.rawValue, e["inPlanChange"] as? String, "\(tag) work change")
                XCTAssertEqual(item.fewerPatients, e["fewerPatients"] as? Int, "\(tag) fewer patients")
                if item.kind == .staffing { sawStaffing = true }
            }
        }
        XCTAssertTrue(sawNoMap)
        XCTAssertTrue(sawStaffing)
    }

    func testGoldenPerHundredCases() throws {
        let cases = try XCTUnwrap(golden()["perHundredCases"] as? [[String: Any]])
        XCTAssertGreaterThanOrEqual(cases.count, 6)
        for c in cases {
            let r = num(c["oddsRatio"])
            XCTAssertEqual(NurseMap.perHundred(r), num(c["expected"]), accuracy: tol, "OR \(r)")
        }
    }

    func testNoMapGivesOnlyTheProgram() {
        let items = NurseMap.whatHelps(profile: nil)
        XCTAssertEqual(items.map(\.kind), [.program])
        XCTAssertEqual(items[0].pointsLine, "about 16 points lower")
        XCTAssertEqual(items[0].rangeLine, "about 3 to 28 points in trials")
        XCTAssertEqual(items[0].evidence.label, "Trials, pooled")
        XCTAssertNil(items[0].workChange)
    }

    func testWordingAndChips() {
        XCTAssertEqual(NurseHelpEvidence.pooledSurveys.label, "Surveys, pooled")
        XCTAssertEqual(NurseHelpEvidence.surveys.label, "Survey link")
        XCTAssertEqual(NurseHelpItem.pointsPhrase(0.4), "less than 1 point lower")
        XCTAssertEqual(NurseHelpItem.pointsPhrase(1.2), "about 1 point lower")
        XCTAssertEqual(NurseHelpItem.pointsPhrase(2.5), "about 3 points lower")
        let staffing = NurseHelpItem(kind: .staffing, points: 3, low: 2, high: 4, evidence: .pooledSurveys,
                                     workChange: nil, fewerPatients: 1)
        XCTAssertEqual(staffing.name, "1 fewer patient per nurse on your unit")
        XCTAssertNil(staffing.rangeLine)
        let heavy = NurseProfile(sex: .female, age: 24, yearsInNursing: 1, hoursPerWeek: 60, setting: .hospital,
                                 directCare: true, shiftLength: .twelvePlus, breaks: .rarelyNever, patientsPerNurse: 8)
        let items = NurseMap.whatHelps(profile: heavy)
        XCTAssertEqual(Set(items.map(\.kind)), Set(NurseHelpItem.Kind.allCases))
        XCTAssertEqual(items.first { $0.kind == .staffing }?.name, "2 fewer patients per nurse on your unit")
        for pair in zip(items, items.dropFirst()) { XCTAssertGreaterThanOrEqual(pair.0.points, pair.1.points) }
        for item in items {
            XCTAssertEqual(item.workChange?.rawValue, [.breaks, .shift, .hours].contains(item.kind) ? item.id : nil)
            XCTAssertFalse(item.why.contains("\u{2014}"))
        }
        XCTAssertFalse(NurseMap.whatHelpsFooter.contains("\u{2014}"))
    }

    func testPromisesExistInTheModel() {
        for promise in NurseHelpPromise.all {
            for id in promise.interventionIDs {
                XCTAssertNotNil(NurseMapModel.bundled.intervention(id), "\(promise.id) \(id)")
            }
        }
        XCTAssertEqual(NurseHelpPromise.all.map(\.actionTitle), ["Try muscle relaxation", "Talk to someone", "How to ask for it"])
    }

    func testRaiseRowsAndStaffingCurveOutOfHundred() throws {
        let rows = NurseMapModel.bundled.raiseRows()
        XCTAssertEqual(rows.map(\.id), NurseMapModel.bundled.meta.map(\.id))
        let breaks = try XCTUnwrap(rows.first { $0.id == "breaksRarely" })
        XCTAssertEqual(NurseMap.whole(breaks.typical), 51)
        XCTAssertEqual(NurseMap.whole(breaks.withFactor), 63)
        XCTAssertEqual(breaks.extraLine, "+12 nurses")
        XCTAssertEqual(breaks.spoken, "Rarely or never getting breaks: 63 out of 100 nurses instead of 51.")
        let curve = NurseMapModel.bundled.staffingCurvePerHundred()
        XCTAssertEqual(curve.map(\.patients), Array(4...10))
        XCTAssertEqual(curve[0].nurses, NurseMap.perHundred(1), accuracy: 1e-12)
        for p in curve {
            XCTAssertLessThanOrEqual(p.low, p.nurses + 1e-12)
            XCTAssertGreaterThanOrEqual(p.high, p.nurses - 1e-12)
            XCTAssertTrue((0...100).contains(p.nurses))
        }
        for pair in zip(curve, curve.dropFirst()) { XCTAssertGreaterThan(pair.1.nurses, pair.0.nurses) }
    }
}
