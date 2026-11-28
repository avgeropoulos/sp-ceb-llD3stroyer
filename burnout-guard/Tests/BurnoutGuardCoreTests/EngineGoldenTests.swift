import XCTest
@testable import BurnoutGuardCore

/// Replays evidence/golden/engine_cases.json, written by the Python reference
/// (tools/reference_engines.py), and requires the same answers to within 1e-9.
/// The Android tests replay the same file.
final class EngineGoldenTests: XCTestCase {
    private let tol = 1e-9

    private func golden() throws -> [String: Any] {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let data = try Data(contentsOf: root.appendingPathComponent("evidence/golden/engine_cases.json"))
        return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    private func day(_ s: Any?) -> DayKey { DayKey(string: s as! String)! }

    private func checkIns(_ raw: [[String: Any]]) -> [CheckIn] {
        raw.map { o in
            CheckIn(day: day(o["day"]), sleep: o["sleep"] as! Int, energy: o["energy"] as! Int, mood: o["mood"] as! Int,
                    bodySignals: Set(BodySignal.allCases.prefix(o["signals"] as! Int)),
                    hadDowntime: o["downtime"] as! Bool,
                    recordedAt: Date(timeIntervalSince1970: Double(o["recordedAt"] as! Int)),
                    tookLunchBreak: o["lunch"] as? Bool)
        }
    }

    private func near(_ label: String, _ expected: Any?, _ actual: Double?, file: StaticString = #filePath, line: UInt = #line) {
        guard let e = (expected as? NSNumber)?.doubleValue, let a = actual else {
            return XCTFail("\(label): missing value (expected \(String(describing: expected)), got \(String(describing: actual)))", file: file, line: line)
        }
        XCTAssertLessThanOrEqual(abs(e - a), tol, "\(label): expected \(e), got \(a)", file: file, line: line)
    }

    func testStrainCoreAndRestMatchForEveryAnswer() throws {
        let rows = try XCTUnwrap(golden()["strainTable"] as? [[Any]])
        XCTAssertEqual(rows.count, 5 * 5 * 5 * 4 * 2)
        for r in rows {
            let c = CheckIn(day: DayKey(year: 2026, month: 1, day: 1), sleep: r[0] as! Int, energy: r[1] as! Int,
                            mood: r[2] as! Int, bodySignals: Set(BodySignal.allCases.prefix(r[3] as! Int)),
                            hadDowntime: r[4] as! Bool)
            XCTAssertEqual(c.strain, (r[5] as! NSNumber).doubleValue, "strain \(r)")
            XCTAssertEqual(c.coreScore, (r[6] as! NSNumber).doubleValue, "core \(r)")
            XCTAssertEqual(c.restScore, (r[7] as! NSNumber).doubleValue, "rest \(r)")
        }
    }

    func testEvidenceEffectsMatchReference() throws {
        let k = try XCTUnwrap(golden()["constants"] as? [String: Any])
        XCTAssertEqual(WhatIfEngine.lunchEffect, (k["lunchD"] as! NSNumber).doubleValue)
        XCTAssertEqual(WhatIfEngine.breathingEffect, (k["breathingD"] as! NSNumber).doubleValue)
    }

    func testOutlookAndWhatIfMatchReference() throws {
        let cases = try XCTUnwrap(golden()["cases"] as? [[String: Any]])
        XCTAssertGreaterThanOrEqual(cases.count, 10)
        for c in cases {
            let name = c["name"] as! String
            let cis = checkIns(c["checkIns"] as! [[String: Any]])
            let today = day(c["today"])
            let breathing = (c["breathingDays"] as! [String]).map { day($0) }
            let opts = c["options"] as! [String: Any]
            checkOutlook(name, c["outlook"] as! [String: Any], OutlookEngine.outlook(checkIns: cis, today: today))
            checkWhatIf("\(name)/lunch", c["lunch"] as! [String: Any],
                        WhatIfEngine.habit(.lunch, checkIns: cis, today: today,
                                           currentDays: opts["current"] as? Int, targetDays: opts["target"] as? Int))
            checkWhatIf("\(name)/breathing", c["breathing"] as! [String: Any],
                        WhatIfEngine.habit(.breathing, checkIns: cis, today: today, breathingDays: breathing))
            checkWhatIf("\(name)/downtime", c["downtime"] as! [String: Any], WhatIfEngine.downtime(checkIns: cis, today: today))
            checkWhatIf("\(name)/sleep", c["sleep"] as! [String: Any], WhatIfEngine.sleep(checkIns: cis, today: today))
        }
    }

    private func checkOutlook(_ name: String, _ e: [String: Any], _ a: Outlook) {
        XCTAssertEqual(a.remaining, e["remaining"] as! Int, "\(name) remaining")
        switch (e["status"] as! String, a.status) {
        case ("needMoreData", .needMoreData(let have, _)): XCTAssertEqual(have, e["have"] as! Int, name)
        case ("stale", .stale(let last)): XCTAssertEqual(last, day(e["lastDay"]), name)
        case ("needRecentData", .needRecentData(let have, _)): XCTAssertEqual(have, e["have"] as! Int, name)
        case ("ready", .ready(let f)):
            XCTAssertEqual(e["model"] as! String, f.model == .dampedTrend ? "M1" : "M0", "\(name) model")
            near("\(name) alpha", e["alpha"], f.alpha)
            near("\(name) beta", e["beta"], f.beta)
            near("\(name) sigma", e["sigma"], f.sigma)
            near("\(name) threshold", e["threshold"], f.threshold)
            XCTAssertEqual(f.origin, day(e["origin"]))
            near("\(name) heavier", e["expectedHeavierDays"], f.expectedHeavierDays)
            near("\(name) usual", e["usualHeavierDays"], f.usualHeavierDays)
            near("\(name) recent", e["recentAverage"], f.recentAverage)
            let levels: [WeekLevel: String] = [.steady: "steady", .building: "building", .heavyStretch: "heavyStretch"]
            XCTAssertEqual(e["weekLevel"] as? String, levels[f.weekLevel], "\(name) level")
            let dirs: [WeekDirection: String] = [.rising: "rising", .flat: "flat", .easing: "easing"]
            XCTAssertEqual(e["direction"] as? String, dirs[f.direction], "\(name) direction")
            let days = e["days"] as! [[String: Any]]
            XCTAssertEqual(f.days.count, 7)
            let tags: [DayTag: String] = [.none: "none", .possiblyHeavier: "possiblyHeavier", .likelyHeavier: "likelyHeavier"]
            for (i, d) in days.enumerated() {
                let ad = f.days[i]
                XCTAssertEqual(ad.day, day(d["day"]))
                XCTAssertEqual(ad.horizon, d["h"] as! Int)
                near("\(name) d\(i) expected", d["expected"], ad.expected)
                near("\(name) d\(i) low", d["low"], ad.low)
                near("\(name) d\(i) high", d["high"], ad.high)
                near("\(name) d\(i) p", d["pHeavier"], ad.pHeavier)
                XCTAssertEqual(d["tag"] as? String, tags[ad.tag], "\(name) d\(i) tag")
            }
            if let acc = e["accuracy"] as? [String: Any] {
                guard let aa = f.accuracy else { return XCTFail("\(name): missing accuracy") }
                XCTAssertEqual(aa.evaluated, acc["evaluated"] as! Int)
                near("\(name) typical", acc["typicalError"], aa.typicalError)
                near("\(name) within10", acc["within10"], aa.within10)
                near("\(name) baseline", acc["baselineError"], aa.baselineError)
            } else {
                XCTAssertNil(f.accuracy, name)
            }
        default:
            XCTFail("\(name): expected \(e["status"]!), got \(a.status)")
        }
    }

    private func checkWhatIf(_ name: String, _ e: [String: Any], _ a: WhatIf) {
        switch (e["status"] as! String, a) {
        case ("needMoreData", .needMoreData(let have, _)): XCTAssertEqual(have, e["have"] as! Int, name)
        case ("stale", .stale(let last)): XCTAssertEqual(last, day(e["lastDay"]), name)
        case ("needMoreOfEach", .needMoreOfEach(let w, let wo, _)):
            XCTAssertEqual(w, e["haveWith"] as! Int, name); XCTAssertEqual(wo, e["haveWithout"] as! Int, name)
        case ("needMoreHistory", .needMoreHistory(let have, _)): XCTAssertEqual(have, e["have"] as! Int, name)
        case ("needMoreVariety", .needMoreVariety(let have, _)): XCTAssertEqual(have, e["have"] as! Int, name)
        case ("alreadyEveryDay", .alreadyEveryDay), ("alreadyAtTop", .alreadyAtTop), ("noClearPattern", .noClearPattern): break
        case ("ready", .ready(let r)):
            let sources: [WhatIfSource: String] = [.research: "research", .researchPlusYours: "researchPlusYours", .yours: "yours"]
            XCTAssertEqual(e["source"] as? String, sources[r.source], "\(name) source")
            XCTAssertEqual(r.n1, e["n1"] as! Int, "\(name) n1")
            XCTAssertEqual(r.n0, e["n0"] as! Int, "\(name) n0")
            for (key, value) in [("shift", r.shift), ("shiftLow", r.shiftLow), ("shiftHigh", r.shiftHigh),
                                 ("averageNow", r.averageNow), ("averageAfter", r.averageAfter),
                                 ("averageAfterLow", r.averageAfterLow), ("averageAfterHigh", r.averageAfterHigh),
                                 ("heavierNow", r.heavierNow), ("heavierAfter", r.heavierAfter)] {
                near("\(name) \(key)", e[key], value)
            }
            if let cur = e["currentDays"] as? Int {
                XCTAssertEqual(r.currentDays, cur, "\(name) current")
                XCTAssertEqual(r.targetDays, e["targetDays"] as? Int, "\(name) target")
                XCTAssertEqual(r.defaultCurrentDays, e["defaultCurrentDays"] as? Int, "\(name) default")
            }
            if e["directShare"] != nil { near("\(name) direct", e["directShare"], r.directShare) }
            if e["k"] != nil { near("\(name) k", e["k"], r.sleepStep) }
        default:
            XCTFail("\(name): expected \(e["status"]!), got \(a)")
        }
    }
}
