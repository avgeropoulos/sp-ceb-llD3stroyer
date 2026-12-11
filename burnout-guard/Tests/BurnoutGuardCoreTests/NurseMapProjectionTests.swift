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

    // MARK: - SB-02 One score story (golden: standardPlan, trialRange, projectionSummaryCases, levelNoteCases)

    func testGoldenStandardPlanAndTrialRange() throws {
        let g = try golden()
        let standard = try XCTUnwrap(g["standardPlan"] as? [String: Any])
        XCTAssertEqual(NurseMapPlanChoice.standard.daysPerWeek, standard["daysPerWeek"] as? Int)
        XCTAssertEqual(NurseMapPlanChoice.standard.changes.map(\.rawValue), standard["changes"] as? [String])
        let range = try XCTUnwrap(g["trialRange"] as? [String: Any])
        XCTAssertEqual(NurseMap.trialRange.low, range["low"] as? Int)
        XCTAssertEqual(NurseMap.trialRange.high, range["high"] as? Int)
        XCTAssertEqual(NurseMap.trialRange, NurseMapTrialRange(low: 3, high: 28))
    }

    func testGoldenProjectionSummaryCases() throws {
        let g = try golden()
        let cases = try XCTUnwrap(g["projectionSummaryCases"] as? [[String: Any]])
        let projections = try XCTUnwrap(g["projectionCases"] as? [[String: Any]])
        XCTAssertEqual(cases.count, 10)
        for c in cases {
            let name = c["name"] as! String
            // Cases with their own profile run on the standard plan; the others reuse the projection case by name.
            let source: [String: Any] = c["profile"] != nil ? c : try XCTUnwrap(projections.first { $0["name"] as? String == name }, name)
            let prof = profile(source["profile"] as! [String: Any])
            let days = source["daysPerWeek"] as! Int
            let ch = changes(source["changes"])
            if c["profile"] != nil {
                XCTAssertEqual(days, NurseMapPlanChoice.standard.daysPerWeek, name)
                XCTAssertTrue(ch.isEmpty, name)
            }
            let p = try NurseMap.project(profile: prof, answers: source["answers"] as! [Int], daysPerWeek: days, changes: ch)
            let summary = NurseMap.projectionSummary(p)
            let e = c["expected"] as! [String: Any]
            XCTAssertEqual(summary.startScore, e["startScore"] as? Int, "\(name) startScore")
            let tr = e["trialRange"] as! [String: Any]
            XCTAssertEqual(summary.trialRange.low, tr["low"] as? Int, name)
            XCTAssertEqual(summary.trialRange.high, tr["high"] as? Int, name)
            let lines = e["lines"] as! [[String: Any]]
            XCTAssertEqual(summary.lines.map(\.kind.rawValue), lines.map { $0["id"] as! String }, name)
            for (a, b) in zip(summary.lines, lines) {
                let tag = "\(name) \(a.kind.rawValue)"
                XCTAssertEqual(a.endScore, b["endScore"] as? Int, "\(tag) endScore")
                XCTAssertEqual(a.endLow, b["endLow"] as? Int, "\(tag) endLow")
                XCTAssertEqual(a.endHigh, b["endHigh"] as? Int, "\(tag) endHigh")
                XCTAssertEqual(a.endLevel.rawValue, b["endLevel"] as? Int, "\(tag) endLevel")
            }
        }
    }

    func testGoldenLevelNoteCases() throws {
        let cases = try XCTUnwrap(golden()["levelNoteCases"] as? [[String: Any]])
        XCTAssertEqual(cases.count, 12)
        for c in cases {
            let score = num(c["score"]), pct = num(c["percentile"])
            let note = NurseMap.levelNote(score: score, percentile: pct)
            let e = c["expected"] as! [String: Any]
            let tag = "\(score) / \(pct)"
            XCTAssertEqual(note.level.rawValue, e["level"] as? Int, tag)
            XCTAssertEqual(note.scoreLevel.rawValue, e["scoreLevel"] as? Int, tag)
            XCTAssertEqual(note.bumped, e["bumped"] as? Bool, tag)
            XCTAssertEqual(note.percentWhole, e["percentWhole"] as? Int, tag)
            XCTAssertEqual(NurseMap.levelNoteLine(note) != nil, note.bumped, tag)
        }
    }

    func testCopyBuilders() throws {
        XCTAssertEqual(NurseMap.headline(NurseMap.trialRange),
                       "In trials of similar programs, scores went down by about 3 to 28 points on average. Your plan line is an estimate, not a prediction for you.")
        XCTAssertEqual(NurseMap.headline, NurseMap.headline(NurseMap.trialRange))
        // The level note only when bumped; 38.0 at the 75.2th percentile gives exactly the spec's line.
        XCTAssertEqual(NurseMap.levelNoteLine(NurseMap.levelNote(score: 38.0, percentile: 75.2)),
                       "Level 3 because your work load is heavier than 75 of 100 US nurses, even though your score alone is in Watch.")
        XCTAssertNil(NurseMap.levelNoteLine(NurseMap.levelNote(score: 50, percentile: 90)))
        // Practice line.
        XCTAssertEqual(NurseMap.practiceLine(.standard), "Your plan: practicing 3 days a week.")
        XCTAssertEqual(NurseMap.practiceLine(NurseMapPlanChoice(daysPerWeek: 1)), "Your plan: practicing 1 day a week.")
        XCTAssertEqual(NurseMap.practiceLine(NurseMapPlanChoice(daysPerWeek: 5, changes: [.breaks, .hours])),
                       "Your plan: practicing 5 days a week, plus 2 work changes.")
        // Chart caption, from the golden typical-standard-plan numbers (plan 42, 36 to 48).
        let p = try NurseMap.project(profile: .typical, answers: [2, 2, 2, 2, 2, 2, 2], daysPerWeek: 3, changes: [])
        XCTAssertEqual(NurseMap.planRangeCaption(NurseMap.projectionSummary(p)), "Your plan line by week 12: between 36 and 48.")
    }

    func testScoreLineAndHistory() throws {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = try XCTUnwrap(TimeZone(identifier: "America/Chicago"))
        let us = Locale(identifier: "en_US")
        func date(_ m: Int, _ d: Int) throws -> Date {
            try XCTUnwrap(cal.date(from: DateComponents(year: 2026, month: m, day: d, hour: 10)))
        }
        let quick = NurseMapResult(date: try date(11, 20), cbiScore: 56.2, likelihood: 0.3, percentile: 60, level: .strained, check: .quick)
        let full = NurseMapResult(date: try date(11, 28), cbiScore: 53.6, likelihood: 0.3, percentile: 60, level: .strained, check: .full)
        let now = try date(12, 11)
        XCTAssertEqual(NurseMap.scoreLine(latest: full, now: now, locale: us, calendar: cal), "Your score: 54 (Full check, Nov 28).")
        XCTAssertEqual(NurseMap.scoreHistoryLine(latest: full, previous: quick, now: now, locale: us, calendar: cal),
                       "It was 56 on your Quick check on Nov 20.")
        XCTAssertEqual(NurseMap.scoreLines([quick, full], now: now, locale: us, calendar: cal).count, 2)
        // The same whole score: no history line.
        let same = NurseMapResult(date: try date(11, 20), cbiScore: 54.4, likelihood: 0.3, percentile: 60, level: .strained, check: .quick)
        XCTAssertNil(NurseMap.scoreHistoryLine(latest: full, previous: same, now: now, locale: us, calendar: cal))
        XCTAssertNil(NurseMap.scoreHistoryLine(latest: full, previous: nil, now: now, locale: us, calendar: cal))
        XCTAssertEqual(NurseMap.scoreLines([full], now: now, locale: us, calendar: cal), ["Your score: 54 (Full check, Nov 28)."])
    }

    /// SB-04: the read-only results page lists every result newest first, each with its own dated score line
    /// and its history line against the result before it.
    func testResultHistoryNewestFirstWithDatedLines() throws {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = try XCTUnwrap(TimeZone(identifier: "America/Chicago"))
        let us = Locale(identifier: "en_US")
        func date(_ m: Int, _ d: Int) throws -> Date {
            try XCTUnwrap(cal.date(from: DateComponents(year: 2026, month: m, day: d, hour: 10)))
        }
        let first = NurseMapResult(date: try date(10, 2), cbiScore: 61, likelihood: 0.3, percentile: 60, level: .strained, check: .full)
        let quick = NurseMapResult(date: try date(11, 20), cbiScore: 56.2, likelihood: 0.3, percentile: 60, level: .strained, check: .quick)
        let full = NurseMapResult(date: try date(11, 28), cbiScore: 53.6, likelihood: 0.3, percentile: 60, level: .strained, check: .full)
        let now = try date(12, 11)
        let history = NurseMap.resultHistory([first, quick, full])
        XCTAssertEqual(history.map(\.result), [full, quick, first])
        XCTAssertEqual(history.map(\.id), [2, 1, 0])
        XCTAssertEqual(history.map(\.previous), [quick, first, nil])
        XCTAssertEqual(NurseMap.scoreLines(latest: history[0].result, previous: history[0].previous, now: now, locale: us, calendar: cal),
                       ["Your score: 54 (Full check, Nov 28).", "It was 56 on your Quick check on Nov 20."])
        XCTAssertEqual(NurseMap.scoreLines(latest: history[1].result, previous: history[1].previous, now: now, locale: us, calendar: cal),
                       ["Your score: 56 (Quick check, Nov 20).", "It was 61 on your Full check on Oct 2."])
        XCTAssertEqual(NurseMap.scoreLines(latest: history[2].result, previous: history[2].previous, now: now, locale: us, calendar: cal),
                       ["Your score: 61 (Full check, Oct 2)."])
        // The newest entry says the same as every other screen's score lines.
        XCTAssertEqual(NurseMap.scoreLines(latest: full, previous: quick, now: now, locale: us, calendar: cal),
                       NurseMap.scoreLines([first, quick, full], now: now, locale: us, calendar: cal))
        XCTAssertTrue(NurseMap.resultHistory([]).isEmpty)
    }

    // MARK: - SB-15 The 1-minute reset never feeds the projection

    /// `project()` takes the plan's practice days only: there is no parameter for a breathing log, so the
    /// same plan gives the same projection whether 0 or 30 days of sessions were logged.
    func testProjectionIgnoresLoggedSessions() throws {
        let answers = [2, 3, 2, 3, 2, 3, 2]
        let breathingLog: [DayKey] = (0..<30).map { DayKey(year: 2026, month: 11, day: 1).adding(days: $0) }
        let noLog = try NurseMap.project(profile: .typical, answers: answers, daysPerWeek: 3, changes: [])
        let withLog = try NurseMap.project(profile: .typical, answers: answers, daysPerWeek: 3, changes: [])
        XCTAssertEqual(breathingLog.count, 30)
        XCTAssertEqual(noLog, withLog)
        XCTAssertEqual(noLog.dose, 0.5)
    }
}
