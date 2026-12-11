import XCTest
@testable import BurnoutGuardCore

/// Care points, streaks, shields and levels (docs/NURSE-PROGRESS.md): replays every case in
/// evidence/golden/nurse_progress_cases.json (tools/nurse_progress_engine.py), then the backfill,
/// the decisions after an action, the wording and the store.
final class NurseProgressTests: XCTestCase {
    private var root: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    }

    private func golden() throws -> [String: Any] {
        let data = try Data(contentsOf: root.appendingPathComponent("evidence/golden/nurse_progress_cases.json"))
        return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    private func day(_ s: Any?) throws -> DayKey {
        try XCTUnwrap(DayKey(string: try XCTUnwrap(s as? String)))
    }

    private let today = DayKey(year: 2026, month: 12, day: 7)

    private func events(_ kind: CareEventKind, from start: DayKey, days: Int) -> [CareEvent] {
        (0..<days).map { CareEvent(date: start.adding(days: $0), kind: kind) }
    }

    // MARK: - Golden cases

    func testGoldenTablesMatch() throws {
        let g = try golden()
        let points = try XCTUnwrap(g["points"] as? [String: [Int]])
        XCTAssertEqual(points.count, CareEventKind.allCases.count)
        for kind in CareEventKind.allCases {
            XCTAssertEqual(points[kind.rawValue], [kind.points, kind.dailyCap], kind.rawValue)
        }
        XCTAssertEqual(g["levels"] as? [Int], NurseProgress.levels)
        XCTAssertEqual(g["levelNames"] as? [String], NurseProgress.levelNames)
    }

    func testGoldenProgressCases() throws {
        let cases = try XCTUnwrap(golden()["cases"] as? [[String: Any]])
        XCTAssertEqual(cases.count, 12)
        for c in cases {
            let name = c["name"] as! String
            let events: [CareEvent] = try (c["events"] as! [[String: Any]]).map {
                CareEvent(date: try day($0["date"]), kind: try XCTUnwrap(CareEventKind(rawValue: $0["kind"] as! String)))
            }
            let p = NurseProgress.progress(events: events, today: try day(c["today"]), goal: c["goal"] as! Int)
            let e = c["expected"] as! [String: Any]
            XCTAssertEqual(p.total, e["total"] as? Int, name)
            XCTAssertEqual(p.today, e["today"] as? Int, name)
            XCTAssertEqual(p.goal, e["goal"] as? Int, name)
            XCTAssertEqual(p.goalMet, e["goalMet"] as? Bool, name)
            XCTAssertEqual(p.streak, e["streak"] as? Int, name)
            XCTAssertEqual(p.bestStreak, e["bestStreak"] as? Int, name)
            XCTAssertEqual(p.shields, e["shields"] as? Int, name)
            XCTAssertEqual(p.shieldedDays.map(\.description), e["shieldedDays"] as? [String], name)
            XCTAssertEqual(p.atRisk, e["atRisk"] as? Bool, name)
            XCTAssertEqual(p.level, e["level"] as? Int, name)
            XCTAssertEqual(p.levelName, e["levelName"] as? String, name)
            XCTAssertEqual(p.levelFloor, e["levelFloor"] as? Int, name)
            XCTAssertEqual(p.nextLevelAt, e["nextLevelAt"] as? Int, name)
            XCTAssertEqual(p.week, e["week"] as? [Int], name)
        }
    }

    func testGoldenTimeOffCases() throws {
        let cases = try XCTUnwrap(golden()["timeOffCases"] as? [[String: Any]])
        XCTAssertEqual(cases.count, 9)
        for c in cases {
            let name = c["name"] as! String
            let events: [CareEvent] = try (c["events"] as! [[String: Any]]).map {
                CareEvent(date: try day($0["date"]), kind: try XCTUnwrap(CareEventKind(rawValue: $0["kind"] as! String)))
            }
            let ranges: [TimeOffRange] = try (c["timeOff"] as! [[String: Any]]).map {
                TimeOffRange(start: try day($0["start"]), end: try day($0["end"]))
            }
            let p = NurseProgress.progress(events: events, today: try day(c["today"]), goal: c["goal"] as! Int, timeOff: ranges)
            let e = c["expected"] as! [String: Any]
            XCTAssertEqual(p.total, e["total"] as? Int, name)
            XCTAssertEqual(p.today, e["today"] as? Int, name)
            XCTAssertEqual(p.goal, e["goal"] as? Int, name)
            XCTAssertEqual(p.goalMet, e["goalMet"] as? Bool, name)
            XCTAssertEqual(p.streak, e["streak"] as? Int, name)
            XCTAssertEqual(p.bestStreak, e["bestStreak"] as? Int, name)
            XCTAssertEqual(p.shields, e["shields"] as? Int, name)
            XCTAssertEqual(p.shieldedDays.map(\.description), e["shieldedDays"] as? [String], name)
            XCTAssertEqual(p.atRisk, e["atRisk"] as? Bool, name)
            XCTAssertEqual(p.level, e["level"] as? Int, name)
            XCTAssertEqual(p.levelName, e["levelName"] as? String, name)
            XCTAssertEqual(p.levelFloor, e["levelFloor"] as? Int, name)
            XCTAssertEqual(p.nextLevelAt, e["nextLevelAt"] as? Int, name)
            XCTAssertEqual(p.week, e["week"] as? [Int], name)
        }
    }

    /// SB-15: finishing the 1-minute reset records exactly one `session` event (10 points, capped at 2 a day).
    func testOneMinuteResetAddsOneSessionEvent() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("reset-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let store = CheckInStore(fileURL: url)
        XCTAssertTrue(try store.addCareEvent(CareEvent(date: today, kind: .session)))
        XCTAssertEqual(store.data.careEvents.filter { $0.kind == .session }.count, 1)
        XCTAssertEqual(CareEventKind.session.points, 10)
        let p = NurseProgress.progress(events: store.data.careEvents, today: today, goal: 20)
        XCTAssertEqual(p.today, 10)
    }

    func testGoldenLevelCases() throws {
        let cases = try XCTUnwrap(golden()["levelCases"] as? [[String: Any]])
        XCTAssertEqual(cases.count, 10)
        for c in cases {
            let total = c["total"] as! Int
            let expected = c["expected"] as! [Any]
            let level = NurseProgress.levelFor(total)
            XCTAssertEqual(level.number, expected[0] as? Int, "\(total)")
            XCTAssertEqual(level.name, expected[1] as? String, "\(total)")
            XCTAssertEqual(level.floor, expected[2] as? Int, "\(total)")
            XCTAssertEqual(level.next, expected[3] as? Int, "\(total)")
        }
    }

    // MARK: - Engine details

    func testDayPointsAppliesCapsPerKindAndDay() {
        let events = events(.session, from: today, days: 1) + events(.session, from: today, days: 1)
            + events(.session, from: today, days: 1) + events(.unwind, from: today.adding(days: -1), days: 2)
        let pts = NurseProgress.dayPoints(events)
        XCTAssertEqual(pts[today], 25)
        XCTAssertEqual(pts[today.adding(days: -1)], 5)
    }

    func testTodayDoesNotBreakTheStreakUntilItIsOver() {
        let p = NurseProgress.progress(events: events(.checkIn, from: today.adding(days: -3), days: 3), today: today, goal: 20)
        XCTAssertEqual(p.streak, 3)
        XCTAssertTrue(p.atRisk)
        XCTAssertTrue(NurseProgress.reminderDue(p))
        let next = NurseProgress.progress(events: events(.checkIn, from: today.adding(days: -3), days: 3),
                                          today: today.adding(days: 1), goal: 20)
        XCTAssertEqual(next.streak, 0)
        XCTAssertFalse(next.atRisk)
        XCTAssertFalse(NurseProgress.reminderDue(next))
    }

    func testValidGoal() {
        XCTAssertEqual(NurseProgress.goals, [10, 20, 30, 50])
        XCTAssertEqual(NurseProgress.validGoal(30), 30)
        XCTAssertEqual(NurseProgress.validGoal(25), 20)
        XCTAssertEqual(NurseProgress.defaultGoal, 20)
    }

    // MARK: - Backfill

    func testBackfillRebuildsEarlierEventsFromStoredData() {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        var data = StoredData()
        let d1 = DayKey(year: 2026, month: 11, day: 1)
        let d2 = DayKey(year: 2026, month: 11, day: 2)
        data.checkIns = [CheckIn(day: d1, sleep: 7, energy: 3, mood: 3, hadDowntime: true)]
        data.breathingDays = [d1, d2]
        data.threeGoodThings = [GoodThingsEntry(date: d2, items: [GoodThing(what: "Tea")])]
        data.hardShifts = [HardShiftEntry(date: d2)]
        data.nurseMapResults = [NurseMapResult(date: d2.date(in: utc), cbiScore: 40, likelihood: 0.3, percentile: 50,
                                               level: .watch)]
        data.ceEntries = [CEEntry(credentialId: "rn", date: d1, hours: 2)]
        data.myShifts = [RosterShift(date: d1, kind: .day, start: 420, end: 1140)]
        data.shiftSleep = ShiftSleepInputs.defaults(lastShift: nil, now: d1.date(in: utc))

        let events = NurseProgress.backfill(from: data, calendar: utc)
        XCTAssertEqual(events, [
            CareEvent(date: d1, kind: .ceLogged), CareEvent(date: d1, kind: .checkIn), CareEvent(date: d1, kind: .session),
            CareEvent(date: d2, kind: .goodThings), CareEvent(date: d2, kind: .hardShift),
            CareEvent(date: d2, kind: .mapResult), CareEvent(date: d2, kind: .session)
        ])
        // Unwind and sleepPlan only count from now on.
        XCTAssertFalse(events.contains { $0.kind == .unwind || $0.kind == .sleepPlan })
        let p = NurseProgress.progress(events: events, today: d2, goal: 20)
        XCTAssertEqual(p.total, 25 + 50)
        XCTAssertEqual(p.streak, 2)
    }

    func testMergingLeavesOutWhatIsAlreadyRecorded() {
        let recorded = [CareEvent(date: today, kind: .session)]
        let merged = NurseProgress.merging(backfill: [CareEvent(date: today, kind: .session),
                                                      CareEvent(date: today, kind: .checkIn)], into: recorded)
        XCTAssertEqual(merged, [CareEvent(date: today, kind: .checkIn), CareEvent(date: today, kind: .session)])
    }

    // MARK: - After an action

    func testRewardToastGoalMomentShieldAndLevelUp() {
        let before = NurseProgress.progress(events: events(.checkIn, from: today.adding(days: -6), days: 6), today: today, goal: 10)
        let withToday = events(.checkIn, from: today.adding(days: -6), days: 7)
        let after = NurseProgress.progress(events: withToday, today: today, goal: 10)
        let reward = NurseProgress.reward(before: before, after: after, goalMomentShownToday: false)
        XCTAssertEqual(reward.points, 10)
        XCTAssertTrue(reward.goalMoment)
        XCTAssertFalse(reward.showsToast)
        XCTAssertTrue(reward.shieldEarned)
        XCTAssertNil(reward.levelUpFrom)
        XCTAssertEqual(NurseProgress.goalMomentLines(reward), [
            "Daily goal met!", "7 day streak",
            "You earned a shield. It protects your streak on a day you can't make it."
        ])

        // Once a day: shown already, so the toast shows instead.
        let again = NurseProgress.reward(before: before, after: after, goalMomentShownToday: true)
        XCTAssertFalse(again.goalMoment)
        XCTAssertTrue(again.showsToast)

        // Over the cap: nothing to show.
        let capped = NurseProgress.reward(before: after, after: after, goalMomentShownToday: false)
        XCTAssertEqual(capped.points, 0)
        XCTAssertTrue(capped.isEmpty)
    }

    func testLevelUp() {
        let before = NurseProgress.progress(events: events(.checkIn, from: today.adding(days: -4), days: 4), today: today, goal: 20)
        let after = NurseProgress.progress(events: events(.checkIn, from: today.adding(days: -4), days: 5), today: today, goal: 20)
        let reward = NurseProgress.reward(before: before, after: after, goalMomentShownToday: false)
        XCTAssertEqual(reward.levelUpFrom, 1)
        XCTAssertEqual(after.levelName, "Sprout")
        XCTAssertTrue(reward.showsToast)
        XCTAssertFalse(reward.goalMoment)
    }

    /// A date with a hard-shift entry (docs/SHIFTBLOOM-FIRST-WEEK.md A.1): the event counts, nothing shows,
    /// and a level-up waits for a later date.
    func testQuietRewardHoldsTheLevelUp() {
        let before = NurseProgress.progress(events: events(.checkIn, from: today.adding(days: -4), days: 4), today: today, goal: 10)
        let after = NurseProgress.progress(events: events(.checkIn, from: today.adding(days: -4), days: 5), today: today, goal: 10)
        let loud = NurseProgress.reward(before: before, after: after, goalMomentShownToday: false)
        XCTAssertTrue(loud.goalMoment)
        XCTAssertEqual(loud.levelUpFrom, 1)

        let quiet = NurseProgress.reward(before: before, after: after, goalMomentShownToday: false, quiet: true)
        XCTAssertEqual(quiet.points, 10)
        XCTAssertTrue(quiet.quiet)
        XCTAssertFalse(quiet.goalMoment)
        XCTAssertFalse(quiet.showsToast)
        XCTAssertNil(quiet.levelUpFrom)
        XCTAssertFalse(quiet.levelUp)
        XCTAssertTrue(quiet.isEmpty)
        XCTAssertEqual(quiet.heldLevelUpFrom, 1)
        XCTAssertEqual(quiet.progress, after)

        // No level rise: nothing held.
        let small = NurseProgress.reward(before: after, after: after, goalMomentShownToday: false, quiet: true)
        XCTAssertNil(small.heldLevelUpFrom)
        XCTAssertTrue(small.isEmpty)

        // The lower level wins when two are held.
        XCTAssertEqual(NurseProgress.pendingLevelUp(held: 2, waiting: 1), 1)
        XCTAssertEqual(NurseProgress.pendingLevelUp(held: 3, waiting: nil), 3)
        XCTAssertEqual(NurseProgress.pendingLevelUp(held: nil, waiting: 2), 2)
        XCTAssertNil(NurseProgress.pendingLevelUp(held: nil, waiting: nil))

        // Shown on a later date that is not quiet, as a level-up on its own.
        let tomorrow = today.adding(days: 1)
        XCTAssertNil(NurseProgress.pendingLevelUpReward(from: 1, heldOn: today, today: today, quietToday: false, progress: after))
        XCTAssertNil(NurseProgress.pendingLevelUpReward(from: 1, heldOn: today, today: tomorrow, quietToday: true, progress: after))
        XCTAssertNil(NurseProgress.pendingLevelUpReward(from: nil, heldOn: today, today: tomorrow, quietToday: false, progress: after))
        XCTAssertNil(NurseProgress.pendingLevelUpReward(from: 2, heldOn: today, today: tomorrow, quietToday: false, progress: after))
        let later = NurseProgress.pendingLevelUpReward(from: 1, heldOn: today, today: tomorrow, quietToday: false, progress: after)
        XCTAssertEqual(later?.levelUpFrom, 1)
        XCTAssertEqual(later?.points, 0)
        XCTAssertEqual(later?.showsToast, false)
        XCTAssertEqual(later?.goalMoment, false)
        XCTAssertEqual(later?.levelUp, true)
    }

    func testStageWordingAndRingCaption() {
        let p = NurseProgress.progress(events: events(.checkIn, from: today.adding(days: -30), days: 31), today: today, goal: 20)
        XCTAssertEqual(NurseProgress.levelLine(p), "Stage \(p.level): \(p.levelName)")
        XCTAssertEqual(NurseProgress.plantLabel(name: "Leafy", level: 4), "Your plant: Leafy, stage 4")
        XCTAssertEqual(NurseProgress.levelUpTitle("Blooming"), "You grew to Blooming!")
        XCTAssertEqual(NurseProgress.ringCaption, "Today")
        XCTAssertTrue(NurseProgress.stripAccessibility(p).contains(", stage \(p.level)"))
    }

    func testGoalMomentLinesWithoutShield() {
        let before = NurseProgress.progress(events: [], today: today, goal: 10)
        let after = NurseProgress.progress(events: [CareEvent(date: today, kind: .checkIn)], today: today, goal: 10)
        let reward = NurseProgress.reward(before: before, after: after, goalMomentShownToday: false)
        XCTAssertEqual(NurseProgress.goalMomentLines(reward), ["Daily goal met!", "1 day streak"])
        XCTAssertNil(reward.levelUpFrom)
    }

    func testNewShieldUsedShowsOnce() {
        let evs = events(.checkIn, from: DayKey(year: 2026, month: 11, day: 20), days: 7)
            + events(.checkIn, from: DayKey(year: 2026, month: 11, day: 28), days: 3)
        let p = NurseProgress.progress(events: evs, today: DayKey(year: 2026, month: 11, day: 30), goal: 10)
        let used = NurseProgress.newShieldUsed(p, shownThrough: nil)
        XCTAssertEqual(used, DayKey(year: 2026, month: 11, day: 27))
        XCTAssertNil(NurseProgress.newShieldUsed(p, shownThrough: used))
        XCTAssertEqual(NurseProgress.shieldUsedText(used!), "A shield kept your streak going on Friday. Rest matters too.")
    }

    // MARK: - Wording

    func testStripTexts() {
        let p = NurseProgress.progress(events: events(.mapResult, from: today.adding(days: -11), days: 12)
                                       + [CareEvent(date: today, kind: .checkIn)], today: today, goal: 20)
        XCTAssertEqual(p.total, 250)
        XCTAssertEqual(p.levelName, "Seedling")
        XCTAssertEqual(NurseProgress.barLine(p), "100 of 150 to Leafy")
        XCTAssertEqual(NurseProgress.barFraction(p), 100.0 / 150.0, accuracy: 1e-9)
        XCTAssertEqual(NurseProgress.ringText(p), "30/20")
        XCTAssertEqual(NurseProgress.ringFraction(p), 1)
        XCTAssertEqual(NurseProgress.streakText(0), "Start a streak today")
        XCTAssertEqual(NurseProgress.streakText(12), "12 day streak")
        XCTAssertEqual(NurseProgress.shieldsText(1), "1 shield")
        XCTAssertEqual(NurseProgress.shieldsText(2), "2 shields")
        XCTAssertEqual(NurseProgress.daysText(1), "1 day")
        XCTAssertEqual(NurseProgress.daysText(12), "12 days")
        XCTAssertEqual(NurseProgress.shieldsHeldText(1), "1 of 2")
        XCTAssertEqual(NurseProgress.levelLine(p), "Stage 3: Seedling")
        XCTAssertEqual(NurseProgress.atRiskLine, "Any small step today keeps your streak.")
        XCTAssertEqual(NurseProgress.plantLabel(p), "Your plant: Seedling, stage 3")
        XCTAssertEqual(NurseProgress.toastText(10), "+10 care points")
        XCTAssertEqual(NurseProgress.goalSettingTitle, "Daily care goal")
        XCTAssertEqual(NurseProgress.goalSettingHelp, "Small is fine. A check-in and one breath count.")
        XCTAssertEqual(NurseProgress.reminderSwitch, "Streak reminder")

        let forest = NurseProgress.levelFor(5200)
        XCTAssertEqual(forest.name, "Forest")
        let top = NurseProgress.progress(events: [], today: today, goal: 20)
        XCTAssertEqual(NurseProgress.barLine(top), "0 of 50 to Sprout")
    }

    func testBarLineBeyondForestNamesTheNextForest() {
        var p = NurseProgress.progress(events: [], today: today, goal: 20)
        let level = NurseProgress.levelFor(5300)
        p.total = 5300
        p.level = level.number
        p.levelName = level.name
        p.levelFloor = level.floor
        p.nextLevelAt = level.next
        XCTAssertEqual(NurseProgress.barLine(p), "300 of 1000 to Forest 2")
    }

    func testLevelUpTexts() {
        XCTAssertEqual(NurseProgress.levelUpTitle("Leafy"), "You grew to Leafy!")
        let lines = (2...13).map(NurseProgress.levelUpLine)
        XCTAssertEqual(lines, [
            "Small steps add up.", "You keep showing up for yourself.", "This is becoming a habit.",
            "Something good is starting.", "Look at you bloom.", "Steady care, real growth.",
            "You make looking after yourself look easy.", "Deep roots carry you through hard weeks.",
            "Through every season.", "You've grown a whole grove.", "A forest of good days.", "A forest of good days."
        ])
        XCTAssertEqual(NurseProgress.keepGoing, "Keep going")
    }

    func testReminderAndPaywallTexts() {
        XCTAssertEqual(NurseProgress.reminderTitle(4), "Keep your 4 day streak going")
        XCTAssertEqual(NurseProgress.reminderBody, "A one-minute check-in or a few slow breaths is enough.")
        XCTAssertEqual(NurseProgress.reminderHour, 19)
        XCTAssertEqual(NurseProgress.paywallBenefit,
                       "Care points, streaks and a plant that grows as you look after yourself")
    }

    func testEarnsTableAndWeek() {
        XCTAssertEqual(CareEventKind.checkIn.earnsDetail, "10 points, once a day")
        XCTAssertEqual(CareEventKind.session.earnsDetail, "10 points, up to 2 a day")
        XCTAssertEqual(CareEventKind.mapResult.earnsDetail, "20 points, once a day")
        let days = NurseProgress.weekDays(today: today)
        XCTAssertEqual(days.first, DayKey(year: 2026, month: 12, day: 1))
        XCTAssertEqual(days.last, today)
        XCTAssertEqual(days.map(NurseProgress.weekdayLetter), ["T", "W", "T", "F", "S", "S", "M"])
        XCTAssertEqual(NurseProgress.weekColumnAccessibility(today, points: 20), "Monday: 20 points")
    }

    func testNoEmDashesInWording() {
        var texts = [NurseProgress.goalSettingHelp, NurseProgress.atRiskLine, NurseProgress.shieldEarnedLine,
                     NurseProgress.reminderBody, NurseProgress.paywallBenefit, NurseProgress.shieldsHelp,
                     NurseProgress.earnsFooter]
        texts += CareEventKind.allCases.flatMap { [$0.earnsTitle, $0.earnsDetail] }
        texts += (1...14).map(NurseProgress.levelUpLine)
        for t in texts { XCTAssertFalse(t.contains("\u{2014}"), t) }
    }

    func testSourceLineEvidenceIsBundledInTheNurseContent() throws {
        let data = try Data(contentsOf: root.appendingPathComponent("Sources/BurnoutGuardCore/Resources/content-nurse.json"))
        let pack = try ContentPack.decode(data)
        XCTAssertNotNil(pack.evidence.entries.first { $0.id == NurseProgress.evidenceID })
    }

    // MARK: - Store

    func testStoreAddsBackfillsExportsAndDeletesCareEvents() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("progress-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let store = CheckInStore(fileURL: url)
        try store.save(CheckIn(day: today.adding(days: -1), sleep: 7, energy: 3, mood: 3, hadDowntime: true))
        var exported = String(decoding: try store.exportJSON(), as: UTF8.self)
        XCTAssertFalse(exported.contains("careEvents"))
        XCTAssertFalse(exported.contains("careBackfillDone"))

        XCTAssertTrue(try store.addCareEvent(CareEvent(date: today, kind: .session)))
        XCTAssertTrue(try store.backfillCareEventsIfNeeded())
        XCTAssertFalse(try store.backfillCareEventsIfNeeded())
        XCTAssertEqual(store.data.careEvents, [CareEvent(date: today.adding(days: -1), kind: .checkIn),
                                               CareEvent(date: today, kind: .session)])
        // Over the day's cap, nothing more is written.
        XCTAssertTrue(try store.addCareEvent(CareEvent(date: today, kind: .session)))
        XCTAssertFalse(try store.addCareEvent(CareEvent(date: today, kind: .session)))
        XCTAssertEqual(store.data.careEvents.count, 3)

        let reloaded = CheckInStore(fileURL: url)
        try reloaded.load()
        XCTAssertEqual(reloaded.data.careEvents, store.data.careEvents)
        XCTAssertTrue(reloaded.data.careBackfillDone)
        exported = String(decoding: try reloaded.exportJSON(), as: UTF8.self)
        XCTAssertTrue(exported.contains("\"careEvents\""))
        XCTAssertTrue(exported.contains("\"kind\" : \"session\""))

        try reloaded.deleteAll()
        XCTAssertTrue(reloaded.data.careEvents.isEmpty)
        XCTAssertFalse(reloaded.data.careBackfillDone)
    }

    func testOldFilesDecodeWithoutCareEvents() throws {
        let json = Data(#"{"version":1,"checkIns":[],"nudges":[],"nurseMapResults":[]}"#.utf8)
        let data = try JSONDecoder().decode(StoredData.self, from: json)
        XCTAssertTrue(data.careEvents.isEmpty)
        XCTAssertFalse(data.careBackfillDone)
    }
}
