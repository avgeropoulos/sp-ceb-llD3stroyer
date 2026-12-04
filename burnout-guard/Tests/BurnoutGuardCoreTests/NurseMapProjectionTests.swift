import XCTest
@testable import BurnoutGuardCore

/// Replays `projectionCases` in evidence/golden/nurse_map_cases.json (tools/nurse_map_engine.py
/// `project()`) to within 1e-9, plus the projection rules of docs/NURSE-MAP.md §9.
final class NurseMapProjectionTests: XCTestCase {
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

    private func changes(_ x: Any?) -> [NurseWorkChange] {
        (x as! [String]).map { NurseWorkChange(rawValue: $0)! }
    }

    func testModelHasProjectionInputs() {
        let pr = NurseMapModel.bundled.projection
        XCTAssertEqual(pr.scoreSD, 22.28)
        XCTAssertEqual(pr.programG, -0.71)
        XCTAssertEqual(pr.programGLo, -1.27)
        XCTAssertEqual(pr.programGHi, -0.14)
        XCTAssertEqual(pr.rampWeeks, 8)
        XCTAssertEqual(pr.horizonWeeks, 12)
        XCTAssertEqual(pr.referenceDaysPerWeek, 6)
        XCTAssertEqual(pr.oddsToEffectSize, sqrt(3) / Double.pi, accuracy: 1e-12)
        XCTAssertNotNil(NurseMapModel.bundled.intervention(pr.programSource))
    }

    func testWorkChangeOrderAndRawValues() {
        XCTAssertEqual(NurseWorkChange.allCases.map(\.rawValue), ["breaks", "shift", "hours"])
        XCTAssertEqual(NurseWorkChange.breaks.label, "Take my breaks on most shifts")
        XCTAssertEqual(NurseWorkChange.shift.label, "Shifts of 8 hours or less")
        XCTAssertEqual(NurseWorkChange.hours.label, "Cap my week at 40 hours")
        XCTAssertEqual(NurseMapScenario.Kind.allCases.map(\.rawValue), ["none", "program", "plan"])
    }

    func testGoldenProjectionCases() throws {
        let cases = try XCTUnwrap(golden()["projectionCases"] as? [[String: Any]])
        XCTAssertGreaterThanOrEqual(cases.count, 7)
        for c in cases {
            let name = c["name"] as! String
            let e = c["expected"] as! [String: Any]
            let prof = profile(c["profile"] as! [String: Any])
            XCTAssertEqual(NurseMap.workChangesAvailable(prof).map(\.rawValue), c["available"] as! [String], "\(name) available")
            let result = try NurseMap.project(profile: prof, answers: c["answers"] as! [Int],
                                              daysPerWeek: c["daysPerWeek"] as! Int, changes: changes(c["changes"]))
            XCTAssertEqual(result.startScore, num(e["startScore"]), accuracy: tol, "\(name) startScore")
            XCTAssertEqual(result.startPercentile, num(e["startPercentile"]), accuracy: tol, "\(name) startPercentile")
            XCTAssertEqual(result.startLevel.rawValue, e["startLevel"] as! Int, "\(name) startLevel")
            XCTAssertEqual(result.dose, num(e["dose"]), accuracy: tol, "\(name) dose")
            XCTAssertEqual(result.workPoints, num(e["workPoints"]), accuracy: tol, "\(name) workPoints")
            XCTAssertEqual(result.applied.map(\.rawValue), e["applied"] as! [String], "\(name) applied")
            let scenarios = e["scenarios"] as! [[String: Any]]
            XCTAssertEqual(result.scenarios.map(\.id), scenarios.map { $0["id"] as! String }, "\(name) scenario ids")
            for (s, x) in zip(result.scenarios, scenarios) {
                let tag = "\(name) \(s.id)"
                XCTAssertEqual(s.percentile, num(x["percentile"]), accuracy: tol, "\(tag) percentile")
                XCTAssertEqual(s.endScore, num(x["endScore"]), accuracy: tol, "\(tag) endScore")
                XCTAssertEqual(s.endLevel.rawValue, x["endLevel"] as! Int, "\(tag) endLevel")
                XCTAssertEqual(s.change, num(x["change"]), accuracy: tol, "\(tag) change")
                let points = x["points"] as! [[String: Any]]
                XCTAssertEqual(s.points.count, points.count, "\(tag) point count")
                for (a, b) in zip(s.points, points) {
                    XCTAssertEqual(a.week, b["week"] as! Int, "\(tag) week")
                    XCTAssertEqual(a.score, num(b["score"]), accuracy: tol, "\(tag) w\(a.week) score")
                    XCTAssertEqual(a.low, num(b["low"]), accuracy: tol, "\(tag) w\(a.week) low")
                    XCTAssertEqual(a.high, num(b["high"]), accuracy: tol, "\(tag) w\(a.week) high")
                }
            }
        }
    }

    func testWeeksRunZeroToTwelveAndRampHolds() throws {
        let r = try NurseMap.project(profile: .typical, answers: [2, 2, 2, 2, 2, 2, 2], daysPerWeek: 3, changes: [])
        for s in r.scenarios { XCTAssertEqual(s.points.map(\.week), Array(0...12)) }
        XCTAssertEqual(NurseMap.ramp(week: 0), 0)
        XCTAssertEqual(NurseMap.ramp(week: 4), 0.5)
        XCTAssertEqual(NurseMap.ramp(week: 8), 1)
        XCTAssertEqual(NurseMap.ramp(week: 12), 1)
        let program = try XCTUnwrap(r.scenario(.program))
        XCTAssertEqual(program.points[8].score, program.points[12].score)
        XCTAssertEqual(program.points[0].score, 50)
        for p in program.points { XCTAssertLessThanOrEqual(p.low, p.score); XCTAssertGreaterThanOrEqual(p.high, p.score) }
    }

    func testEveryValueIsClamped() throws {
        // A score of 0 with every change: every line would go below zero.
        let heavyPattern = NurseProfile(sex: .female, age: 30, yearsInNursing: 5, hoursPerWeek: 70, setting: .hospital,
                                        directCare: true, shiftLength: .about10, breaks: .rarelyNever)
        let low = NurseMap.project(profile: heavyPattern, score: 0, daysPerWeek: 7, changes: NurseWorkChange.allCases)
        for s in low.scenarios {
            for p in s.points {
                XCTAssertEqual(p.score, 0); XCTAssertEqual(p.low, 0); XCTAssertEqual(p.high, 0)
            }
        }
        // Scores never go above 100 either, even from 100.
        let top = NurseMap.project(profile: .typical, score: 100, daysPerWeek: 0, changes: [])
        for s in top.scenarios {
            for p in s.points {
                for v in [p.score, p.low, p.high] { XCTAssertTrue((0...100).contains(v)) }
            }
        }
        // A part-way case: the floor hits the low band before the line.
        let mid = NurseMap.project(profile: .typical, score: 20, daysPerWeek: 6, changes: [])
        let program = try XCTUnwrap(mid.scenario(.program))
        XCTAssertEqual(program.points[12].low, 0)
        XCTAssertGreaterThan(program.points[12].score, 0)
    }

    func testUnavailableChangesAreIgnored() {
        let steady = NurseProfile(sex: .female, age: 45, yearsInNursing: 15, hoursPerWeek: 32, setting: .hospital,
                                  directCare: true, shiftLength: .upTo8, breaks: .alwaysUsually)
        XCTAssertTrue(NurseMap.workChangesAvailable(steady).isEmpty)
        XCTAssertEqual(NurseMap.applying(NurseWorkChange.allCases, to: steady), steady)
        let all = NurseMap.project(profile: steady, score: 40, daysPerWeek: 2, changes: NurseWorkChange.allCases)
        let none = NurseMap.project(profile: steady, score: 40, daysPerWeek: 2, changes: [])
        XCTAssertEqual(all.workPoints, 0)
        XCTAssertTrue(all.applied.isEmpty)
        XCTAssertEqual(all.scenarios, none.scenarios)

        // Unknown shift and breaks offer nothing; hours only over 40.
        var unknowns = NurseProfile.typical
        XCTAssertTrue(NurseMap.workChangesAvailable(unknowns).isEmpty)
        unknowns.hoursPerWeek = 41
        XCTAssertEqual(NurseMap.workChangesAvailable(unknowns), [.hours])
        let r = NurseMap.project(profile: unknowns, score: 50, daysPerWeek: 3, changes: [.shift, .hours, .breaks])
        XCTAssertEqual(r.applied, [.hours])
        XCTAssertLessThan(r.workPoints, 0)
    }

    func testZeroDaysAndNoChangesEqualsNothingChanges() throws {
        let heavy = NurseProfile(sex: .female, age: 24, yearsInNursing: 1, hoursPerWeek: 60, setting: .hospital,
                                 directCare: true, shiftLength: .twelvePlus, breaks: .rarelyNever, patientsPerNurse: 8)
        let r = NurseMap.project(profile: heavy, score: 67.857, daysPerWeek: 0, changes: [])
        let none = try XCTUnwrap(r.scenario(.nothingChanges))
        let plan = try XCTUnwrap(r.scenario(.plan))
        XCTAssertEqual(r.dose, 0)
        XCTAssertEqual(r.workPoints, 0)
        XCTAssertEqual(plan.points.map(\.score), none.points.map(\.score))
        XCTAssertEqual(plan.points.map(\.low), none.points.map(\.low))
        XCTAssertEqual(plan.points.map(\.high), none.points.map(\.high))
        XCTAssertEqual(plan.endScore, none.endScore)
        XCTAssertEqual(plan.endLevel, none.endLevel)
        XCTAssertEqual(plan.percentile, none.percentile)
        XCTAssertEqual(plan.change, 0)
        // "If nothing changes" has no band.
        for p in none.points { XCTAssertEqual(p.low, p.score); XCTAssertEqual(p.high, p.score) }
    }

    func testDoseCapsAtSixDays() {
        XCTAssertEqual(NurseMap.project(profile: .typical, score: 50, daysPerWeek: 3, changes: []).dose, 0.5)
        XCTAssertEqual(NurseMap.project(profile: .typical, score: 50, daysPerWeek: 6, changes: []).dose, 1)
        XCTAssertEqual(NurseMap.project(profile: .typical, score: 50, daysPerWeek: 7, changes: []).dose, 1)
        XCTAssertEqual(NurseMap.project(profile: .typical, score: 50, daysPerWeek: -2, changes: []).dose, 0)
    }

    func testPlanMovesAcrossAndWording() throws {
        let heavy = NurseProfile(sex: .female, age: 24, yearsInNursing: 1, hoursPerWeek: 60, setting: .hospital,
                                 directCare: true, shiftLength: .twelvePlus, breaks: .rarelyNever, patientsPerNurse: 8)
        let r = NurseMap.project(profile: heavy, score: 50, plan: NurseMapPlanChoice(daysPerWeek: 6, changes: [.breaks]))
        let plan = try XCTUnwrap(r.scenario(.plan))
        let changed = NurseMap.likelihood(NurseMap.applying([.breaks], to: heavy))
        XCTAssertEqual(plan.likelihood, changed.likelihood, accuracy: 1e-12)
        XCTAssertLessThan(plan.likelihood, r.startLikelihood)
        XCTAssertLessThan(plan.percentile, r.startPercentile)

        let typical = try NurseMap.project(profile: .typical, answers: [2, 2, 2, 2, 2, 2, 2], daysPerWeek: 3, changes: [])
        XCTAssertEqual(typical.accessibilitySummary,
                       "If nothing changes, about 50. With a typical program, about 34 by week 12. With your plan, about 42 by week 12.")
        let program = try XCTUnwrap(typical.scenario(.program))
        XCTAssertEqual(typical.endLine(program), "about 34 by week 12")
        XCTAssertEqual(typical.levelLine(program), "now Level 3 Strained \u{2192} Level 1 Steady")
        XCTAssertEqual(typical.levelLineSpoken(program), "Level 3, Strained, now. About Level 1, Steady, by week 12.")
        let texts: [String] = [NurseMapProjection.title, NurseMapProjection.disclaimer, typical.accessibilitySummary]
            + NurseWorkChange.allCases.map(\.label) + NurseMapScenario.Kind.allCases.map(\.name)
        for t in texts { XCTAssertFalse(t.contains("\u{2014}"), t) }
    }

    func testPlanChoiceNormalizesAndToggles() throws {
        let plan = NurseMapPlanChoice(daysPerWeek: 9, changes: [.hours, .breaks, .hours])
        XCTAssertEqual(plan.daysPerWeek, 7)
        XCTAssertEqual(plan.changes, [.breaks, .hours])
        XCTAssertEqual(NurseMapPlanChoice(daysPerWeek: -1).daysPerWeek, 0)
        XCTAssertEqual(NurseMapPlanChoice.standard.daysPerWeek, 3)
        XCTAssertTrue(NurseMapPlanChoice.standard.changes.isEmpty)
        XCTAssertEqual(plan.setting(.shift, on: true).changes, [.breaks, .shift, .hours])
        XCTAssertEqual(plan.setting(.breaks, on: false).changes, [.hours])
        let json = #"{"changes":["shift","somethingNew"]}"#
        let decoded = try JSONDecoder().decode(NurseMapPlanChoice.self, from: Data(json.utf8))
        XCTAssertEqual(decoded, NurseMapPlanChoice(daysPerWeek: 3, changes: [.shift]))
    }

    func testStoreSavesExportsAndDeletesThePlan() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("nurse-plan-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let store = CheckInStore(fileURL: url)
        XCTAssertNil(store.data.nurseMapPlan)
        try store.saveNurseMapPlan(NurseMapPlanChoice(daysPerWeek: 5, changes: [.shift, .breaks]))

        let reloaded = CheckInStore(fileURL: url)
        try reloaded.load()
        XCTAssertEqual(reloaded.data.nurseMapPlan, NurseMapPlanChoice(daysPerWeek: 5, changes: [.breaks, .shift]))
        let exported = String(decoding: try reloaded.exportJSON(), as: UTF8.self)
        XCTAssertTrue(exported.contains("nurseMapPlan"))
        XCTAssertTrue(exported.contains("\"daysPerWeek\" : 5"))

        // Saving the map keeps the plan.
        let e = try NurseMap.evaluate(profile: .typical, answers: [2, 2, 2, 2, 2, 2, 2])
        try reloaded.saveNurseMap(profile: .typical, result: NurseMapResult(e, date: Date(timeIntervalSince1970: 1_800_000_000)))
        XCTAssertEqual(reloaded.data.nurseMapPlan?.daysPerWeek, 5)

        try reloaded.deleteAll()
        XCTAssertNil(reloaded.data.nurseMapPlan)
        let fresh = CheckInStore(fileURL: url)
        try fresh.load()
        XCTAssertNil(fresh.data.nurseMapPlan)
    }

    func testOldFilesWithoutThePlanStillLoad() throws {
        let json = #"{"version":1,"checkIns":[],"nudges":[],"nurseMapResults":[]}"#
        let data = try JSONDecoder().decode(StoredData.self, from: Data(json.utf8))
        XCTAssertNil(data.nurseMapPlan)
    }
}
