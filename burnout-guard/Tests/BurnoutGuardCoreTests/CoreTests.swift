import XCTest
@testable import BurnoutGuardCore

final class CoreTests: XCTestCase {
    let today = DayKey(year: 2026, month: 11, day: 28)

    /// A calm, well-rested day `daysAgo` days before today, with overrides.
    func entry(_ daysAgo: Int, sleep: Int = 4, energy: Int = 4, mood: Int = 4,
               signals: Set<BodySignal> = [], downtime: Bool = true) -> CheckIn {
        CheckIn(day: today.adding(days: -daysAgo), sleep: sleep, energy: energy, mood: mood,
                bodySignals: signals, hadDowntime: downtime)
    }

    // MARK: DayKey

    func testDayKeyArithmeticCrossesMonthAndLeapDay() {
        XCTAssertEqual(DayKey(year: 2024, month: 2, day: 28).adding(days: 2), DayKey(year: 2024, month: 3, day: 1))
        XCTAssertEqual(DayKey(year: 2026, month: 1, day: 1).adding(days: -1), DayKey(year: 2025, month: 12, day: 31))
        XCTAssertEqual(today.days(since: today.adding(days: -30)), 30)
        XCTAssertEqual(today.description, "2026-11-28")
        XCTAssertEqual(DayKey(string: "2026-11-28"), today)
    }

    // MARK: Strain

    func testStrainRange() {
        XCTAssertEqual(entry(0, sleep: 5, energy: 5, mood: 5).strain, 0)
        let worst = entry(0, sleep: 1, energy: 1, mood: 1, signals: [.tension, .headache, .stomach], downtime: false)
        XCTAssertEqual(worst.strain, 100)
    }

    func testAnswersAreClampedToScale() {
        let checkIn = CheckIn(day: today, sleep: 9, energy: 0, mood: 3, hadDowntime: true)
        XCTAssertEqual(checkIn.sleep, 5)
        XCTAssertEqual(checkIn.energy, 1)
    }

    // MARK: Patterns

    func testThreeConsecutivePoorSleepNightsAreDetected() {
        let report = TrendAnalyzer.report(checkIns: [entry(3), entry(2, sleep: 2), entry(1, sleep: 1), entry(0, sleep: 2)], today: today)
        XCTAssertEqual(report.patterns.first, .poorSleepStreak(nights: 3))
    }

    func testTwoPoorNightsAreNotAStreak() {
        let report = TrendAnalyzer.report(checkIns: [entry(2), entry(1, sleep: 1), entry(0, sleep: 2)], today: today)
        XCTAssertEqual(report.patterns, [.steady])
    }

    func testMissedDayBreaksSleepStreak() {
        // Poor sleep on days 3, 2 and 0, but nothing logged yesterday.
        let report = TrendAnalyzer.report(checkIns: [entry(3, sleep: 1), entry(2, sleep: 1), entry(0, sleep: 1)], today: today)
        XCTAssertFalse(report.patterns.contains { if case .poorSleepStreak = $0 { return true } else { return false } })
    }

    func testStreakStillCountsBeforeTodaysCheckIn() {
        let report = TrendAnalyzer.report(checkIns: [entry(3, sleep: 2), entry(2, sleep: 2), entry(1, sleep: 2)], today: today)
        XCTAssertEqual(report.patterns.first, .poorSleepStreak(nights: 3))
    }

    func testOldStreakIsIgnored() {
        let report = TrendAnalyzer.report(checkIns: [entry(6, sleep: 1), entry(5, sleep: 1), entry(4, sleep: 1)], today: today)
        XCTAssertEqual(report.patterns, [.steady])
    }

    func testSteadilyRisingStrainIsDetected() {
        // Mood and energy slide a little every day; sleep stays fine.
        let week = [
            entry(6, energy: 5, mood: 5), entry(5, energy: 5, mood: 4), entry(4, energy: 4, mood: 4),
            entry(3, energy: 4, mood: 3), entry(2, energy: 3, mood: 3, signals: [.tension]),
            entry(1, energy: 3, mood: 3, signals: [.tension, .headache]),
            entry(0, energy: 3, mood: 3, signals: [.tension, .headache], downtime: false)
        ]
        let report = TrendAnalyzer.report(checkIns: week, today: today)
        guard case .risingStrain(let slope)? = report.patterns.first else {
            return XCTFail("Expected rising strain, got \(report.patterns)")
        }
        XCTAssertGreaterThan(slope, 3)
    }

    func testRisingButStillLowStrainIsNotFlagged() {
        let week = [entry(4, sleep: 5, energy: 5, mood: 5), entry(3, sleep: 5, energy: 5, mood: 5),
                    entry(2, sleep: 5, energy: 5, mood: 4), entry(1, sleep: 5, energy: 4, mood: 4),
                    entry(0, sleep: 4, energy: 4, mood: 4)]
        XCTAssertEqual(TrendAnalyzer.report(checkIns: week, today: today).patterns, [.steady])
    }

    func testDecliningRecoveryIsDetected() {
        let week = (0..<7).map { entry($0, downtime: $0 == 5) }
        let report = TrendAnalyzer.report(checkIns: week, today: today)
        XCTAssertEqual(report.patterns.first, .decliningRecovery(downtimeDays: 1, checkIns: 7))
    }

    func testRecoveryDropAgainstThirtyDayBaseline() {
        // Downtime nearly every day earlier in the month, then 3 of 7 this week.
        let baseline = (7..<30).map { entry($0) }
        let week = (0..<7).map { entry($0, downtime: $0 >= 4) }
        let report = TrendAnalyzer.report(checkIns: baseline + week, today: today)
        XCTAssertTrue(report.patterns.contains(.decliningRecovery(downtimeDays: 3, checkIns: 7)))
        XCTAssertEqual(report.month.checkIns, 30)
        XCTAssertEqual(report.week.downtimeDays, 3)
    }

    func testWeekHeavierThanBaselineIsDetected() {
        let baseline = (7..<30).map { entry($0, sleep: 5, energy: 5, mood: 5) }
        let week = (0..<7).map { entry($0, sleep: 3, energy: 3, mood: 3) }
        let report = TrendAnalyzer.report(checkIns: baseline + week, today: today)
        XCTAssertTrue(report.patterns.contains { if case .strainAboveBaseline = $0 { return true } else { return false } })
    }

    func testLowMoodWeekAndPriorityOrder() {
        var week = (0..<7).map { entry($0, mood: $0 < 4 ? 2 : 4) }
        week[0].sleep = 1; week[1].sleep = 1; week[2].sleep = 2
        let report = TrendAnalyzer.report(checkIns: week, today: today)
        XCTAssertEqual(Array(report.patterns.prefix(2)), [.poorSleepStreak(nights: 3), .lowMoodWeek(days: 4)])
    }

    func testImprovingWeek() {
        let week = (0..<7).map { entry($0, sleep: 5 - $0 / 2, energy: 5 - $0 / 2, mood: 5 - $0 / 2) }
        XCTAssertEqual(TrendAnalyzer.report(checkIns: week, today: today).patterns, [.improving])
    }

    func testEmptyHistoryIsSteady() {
        let report = TrendAnalyzer.report(checkIns: [], today: today)
        XCTAssertEqual(report.patterns, [.steady])
        XCTAssertNil(report.week.averageSleep)
        XCTAssertEqual(report.checkInStreak, 0)
    }

    func testCheckInStreakAndFutureEntriesIgnored() {
        let report = TrendAnalyzer.report(checkIns: [entry(2), entry(1), entry(0), entry(-1, sleep: 1)], today: today)
        XCTAssertEqual(report.checkInStreak, 3)
        XCTAssertEqual(report.week.checkIns, 3)
    }

    // MARK: Nudges

    func testNudgeMatchesTopPatternAndAvoidsRepeats() {
        let report = TrendAnalyzer.report(checkIns: [entry(2, sleep: 2), entry(1, sleep: 1), entry(0, sleep: 2)], today: today)
        let first = NudgeEngine.nudge(for: report)
        XCTAssertEqual(first.id, "sleep.breathe")
        XCTAssertEqual(first.action, .breathing)
        XCTAssertTrue(first.reason.contains("3 rough nights"))
        let second = NudgeEngine.nudge(for: report, recentNudgeIDs: [first.id])
        XCTAssertEqual(second.id, "sleep.winddown")
        let all = NudgeEngine.candidates(for: .poorSleepStreak(nights: 3)).map(\.id)
        XCTAssertTrue(all.contains(NudgeEngine.nudge(for: report, recentNudgeIDs: all).id))
    }

    func testRecoveryNudgeSuggestsTimeOffAndLowMoodShowsSupport() {
        XCTAssertEqual(NudgeEngine.candidates(for: .decliningRecovery(downtimeDays: 1, checkIns: 7)).first?.action, .planTimeOff)
        XCTAssertTrue(NudgeEngine.candidates(for: .lowMoodWeek(days: 4)).allSatisfy(\.showsSupport))
    }

    func testNudgeIDsAreUniqueAndCopyIsNonDiagnostic() {
        let patterns: [TrendPattern] = [.poorSleepStreak(nights: 3), .lowMoodWeek(days: 4), .risingStrain(pointsPerDay: 4),
                                        .decliningRecovery(downtimeDays: 1, checkIns: 7), .strainAboveBaseline(points: 12),
                                        .lowEnergyStreak(days: 3), .improving, .steady]
        let nudges = patterns.flatMap { NudgeEngine.candidates(for: $0) }
        XCTAssertEqual(Set(nudges.map(\.id)).count, nudges.count)
        let banned = ["diagnos", "disorder", "depress", "anxiety", "insomnia", "treat", "symptom", "you have", "you should see"]
        for nudge in nudges {
            let text = "\(nudge.title) \(nudge.body) \(nudge.reason)".lowercased()
            for word in banned {
                XCTAssertFalse(text.contains(word), "\(nudge.id) contains \"\(word)\"")
            }
        }
    }

    // MARK: Store

    func temporaryStore() -> CheckInStore {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("burnout-guard-tests-\(UUID().uuidString)", isDirectory: true)
            .appendingPathComponent("checkins.json")
        addTeardownBlock { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        return CheckInStore(fileURL: url)
    }

    func testStoreRoundTripReplaceAndDelete() throws {
        let store = temporaryStore()
        try store.load()
        XCTAssertTrue(store.data.checkIns.isEmpty)

        try store.save(entry(1, signals: [.tension, .tiredEyes]))
        try store.save(entry(0, sleep: 2))
        try store.save(entry(0, sleep: 5))   // editing today replaces, never duplicates
        let nudge = NudgeEngine.candidates(for: .steady)[0]
        try store.setNudge(nudge, on: today)

        let reopened = CheckInStore(fileURL: store.fileURL)
        try reopened.load()
        XCTAssertEqual(reopened.data.checkIns.map(\.day), [today.adding(days: -1), today])
        XCTAssertEqual(reopened.data.checkIns.last?.sleep, 5)
        XCTAssertEqual(reopened.data.checkIns.first?.bodySignals, [.tension, .tiredEyes])
        XCTAssertEqual(reopened.nudge(on: today), nudge)
        XCTAssertEqual(reopened.recentNudgeIDs(before: today.adding(days: 1)), [nudge.id])
        XCTAssertEqual(reopened.recentNudgeIDs(before: today), [])

        let exported = try XCTUnwrap(String(data: reopened.exportJSON(), encoding: .utf8))
        XCTAssertTrue(exported.contains("\"2026-11-28\""))

        try reopened.deleteAll()
        XCTAssertFalse(FileManager.default.fileExists(atPath: store.fileURL.path))
        XCTAssertTrue(reopened.data.checkIns.isEmpty)
        XCTAssertNil(reopened.nudge(on: today))
    }

    func testBreathingLogLunchAnswerAndOldFiles() throws {
        let store = temporaryStore()
        try store.load()
        var checkIn = entry(0)
        checkIn.tookLunchBreak = true
        try store.save(checkIn)
        try store.save(entry(1))
        try store.recordBreathing(on: today)
        try store.recordBreathing(on: today)            // once per day
        try store.recordBreathing(on: today.adding(days: -2))

        let reopened = CheckInStore(fileURL: store.fileURL)
        try reopened.load()
        XCTAssertEqual(reopened.data.breathingDays, [today.adding(days: -2), today])
        XCTAssertEqual(reopened.data.checkIns.last?.tookLunchBreak, true)
        XCTAssertNil(reopened.data.checkIns.first?.tookLunchBreak)
        let exported = try XCTUnwrap(String(data: reopened.exportJSON(), encoding: .utf8))
        XCTAssertTrue(exported.contains("\"breathingDays\""))
        XCTAssertTrue(exported.contains("\"tookLunchBreak\" : true"))

        // A file written by version 1, before the breathing log and lunch answer existed.
        let old = #"{"version":1,"checkIns":[{"day":"2026-11-27","sleep":3,"energy":3,"mood":3,"bodySignals":[],"hadDowntime":true,"recordedAt":"2026-11-27T08:00:00Z"}],"nudges":[]}"#
        try Data(old.utf8).write(to: store.fileURL)
        try reopened.load()
        XCTAssertEqual(reopened.data.checkIns.count, 1)
        XCTAssertNil(reopened.data.checkIns[0].tookLunchBreak)
        XCTAssertEqual(reopened.data.breathingDays, [])

        try reopened.deleteAll()
        XCTAssertEqual(reopened.data.breathingDays, [])
    }

    func testEvidenceLibraryIsWellFormed() {
        XCTAssertGreaterThanOrEqual(EvidenceLibrary.all.count, 30)
        XCTAssertEqual(Set(EvidenceLibrary.all.map(\.id)).count, EvidenceLibrary.all.count)
        XCTAssertFalse(EvidenceLibrary.tagged("career").isEmpty)
        for kind in ["lunch", "breathing", "downtime", "sleep"] {
            XCTAssertFalse(EvidenceLibrary.tagged("whatif:\(kind)").isEmpty, kind)
        }
        XCTAssertEqual(EvidenceLibrary.entry("microbreaks-fatigue")?.shortSource, "Albulescu et al., 2022")
        XCTAssertEqual(EvidenceLibrary.entry("who-definition")?.shortSource, "World Health Organization, 2019")
        XCTAssertEqual(EvidenceLibrary.entry("short-sleep-predicts-burnout")?.shortSource, "Söderström et al., 2012")
        // The title mentions 2011; the paper is from 2025.
        XCTAssertEqual(EvidenceLibrary.entry("prevalence-physicians")?.shortSource, "Shanafelt et al., 2025")
        let nursing = EvidenceLibrary.forField("Nursing", tag: "career")
        XCTAssertEqual(nursing.first?.fields.contains("Nursing"), true)
        for e in EvidenceLibrary.all {
            XCTAssertTrue(e.url.hasPrefix("https://"), e.id)
            XCTAssertFalse(e.wording.contains("\u{2014}"), e.id)
        }
    }

    // MARK: Anonymous insights

    func testInsightIsCoarseAndNeedsEnoughData() throws {
        XCTAssertNil(AnonymousWeeklyInsight.build(checkIns: [entry(0), entry(1), entry(2)], today: today, field: nil))

        let week = (0..<6).map { entry($0, sleep: $0 % 2 == 0 ? 3 : 4, downtime: $0 < 3) }
        let insight = try XCTUnwrap(AnonymousWeeklyInsight.build(checkIns: week, today: today, field: " Nursing "))
        XCTAssertEqual(insight.week, "2026-W48")
        XCTAssertEqual(insight.field, "Nursing")
        XCTAssertEqual(insight.checkInRange, "6-7")
        XCTAssertEqual(insight.averageSleep, 3.5)
        XCTAssertEqual(insight.downtimeRange, "3-5")

        let json = try XCTUnwrap(String(data: JSONEncoder().encode(insight), encoding: .utf8))
        XCTAssertFalse(json.contains("2026-11"), "No calendar dates may appear in the shared payload")
        let keys = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(insight)) as? [String: Any]).keys
        XCTAssertEqual(Set(keys), ["schema", "week", "field", "checkInRange", "averageSleep", "averageEnergy", "averageMood", "downtimeRange"])
    }

    // MARK: Content

    func testArticleLibrary() {
        XCTAssertGreaterThanOrEqual(ArticleLibrary.all.count, 8)
        XCTAssertEqual(Set(ArticleLibrary.all.map(\.id)).count, ArticleLibrary.all.count)
        for article in ArticleLibrary.all {
            XCTAssertFalse(article.paragraphs.isEmpty)
            XCTAssertEqual(article.byline, FounderProfile.byline)
            let words = article.paragraphs.joined(separator: " ").split(separator: " ").count
            XCTAssertLessThan(words, 350, "\(article.id) should stay short")
        }
        XCTAssertEqual(FounderProfile.story.count, 2)
    }
}
