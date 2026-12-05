import XCTest
@testable import BurnoutGuardCore

/// My shifts (docs/NURSE-SHIFTS.md part 1): replays `scheduleCases` from
/// evidence/golden/shift_sleep_cases.json (tools/shift_sleep_engine.py `schedule()`),
/// then the alert wording, the stored roster and the reminders.
final class ShiftScheduleTests: XCTestCase {
    private var root: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    }

    private func scheduleCases() throws -> [[String: Any]] {
        let data = try Data(contentsOf: root.appendingPathComponent("evidence/golden/shift_sleep_cases.json"))
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        return try XCTUnwrap(json["scheduleCases"] as? [[String: Any]])
    }

    private func shift(_ d: [String: Any]) throws -> ScheduledShift {
        ScheduledShift(day: d["day"] as! Int, kind: try XCTUnwrap(ShiftSleepKind(rawValue: d["kind"] as! String)),
                       start: d["start"] as! Int, end: d["end"] as! Int, commute: d["commute"] as? Int ?? 30)
    }

    private static func optionalInt(_ value: Any?) -> Int? {
        value is NSNull ? nil : value as? Int
    }

    func testGoldenScheduleCases() throws {
        let cases = try scheduleCases()
        XCTAssertGreaterThanOrEqual(cases.count, 10)
        for c in cases {
            let name = c["name"] as! String
            let input = try (c["shifts"] as! [[String: Any]]).map(shift)
            let result = ShiftSchedule.schedule(input)
            let expected = c["expected"] as! [String: Any]

            let shifts = expected["shifts"] as! [[String: Any]]
            XCTAssertEqual(result.shifts.count, shifts.count, name)
            for (got, want) in zip(result.shifts, shifts) {
                XCTAssertEqual(got.shift, try shift(want), name)
                let plan = want["plan"] as! [String: Any]
                XCTAssertEqual(got.plan.length, plan["length"] as? Int, name)
                XCTAssertEqual(got.plan.sleepStart, plan["sleepStart"] as? Int, name)
                XCTAssertEqual(got.plan.sleepEnd, plan["sleepEnd"] as? Int, name)
                let items = plan["items"] as! [[String: Any]]
                XCTAssertEqual(got.plan.items.map(\.id.rawValue), items.map { $0["id"] as! String }, name)
                XCTAssertEqual(got.plan.items.map(\.minute), items.map { $0["minute"] as! Int }, name)
            }

            let runs = (expected["nightRuns"] as! [[String: Any]]).map {
                NightRun(firstDay: $0["firstDay"] as! Int, nights: $0["nights"] as! Int,
                         restMinutes: Self.optionalInt($0["restMinutes"]))
            }
            XCTAssertEqual(result.nightRuns, runs, name)
            let quick = (expected["quickReturns"] as! [[String: Any]]).map {
                QuickReturn(fromDay: $0["fromDay"] as! Int, toDay: $0["toDay"] as! Int, gapMinutes: $0["gapMinutes"] as! Int)
            }
            XCTAssertEqual(result.quickReturns, quick, name)
            let overlaps = (expected["overlaps"] as! [[String: Any]]).map {
                ShiftOverlap(fromDay: $0["fromDay"] as! Int, toDay: $0["toDay"] as! Int)
            }
            XCTAssertEqual(result.overlaps, overlaps, name)
        }
    }

    func testGoldenCasesCoverEveryAlert() throws {
        let cases = try scheduleCases()
        let names = Set(cases.map { $0["name"] as! String })
        for name in ["empty", "three-nights-then-days-off", "four-nights-no-later-shift",
                     "evening-then-early-day-quick-return", "night-then-day-same-day-overlap", "exactly-eleven-hours"] {
            XCTAssertTrue(names.contains(name), name)
        }
    }

    func testInvalidShiftsAreLeftOut() {
        let result = ShiftSchedule.schedule([ScheduledShift(day: 0, kind: .day, start: 540, end: 720)])
        XCTAssertTrue(result.shifts.isEmpty)
    }

    // MARK: - Wording

    func testNightRunWording() {
        XCTAssertEqual(ShiftSchedule.nightRunText(nights: 4, weekday: "Monday", restMinutes: nil),
                       "4 nights in a row from Monday. Fatigue tends to build by the second and third night.")
        // 55 hours or more: no rest sentence.
        XCTAssertEqual(ShiftSchedule.nightRunText(nights: 3, weekday: "Monday", restMinutes: 3300),
                       "3 nights in a row from Monday. Fatigue tends to build by the second and third night.")
        XCTAssertEqual(ShiftSchedule.nightRunText(nights: 3, weekday: "Tuesday", restMinutes: 3299),
                       "3 nights in a row from Tuesday. Fatigue tends to build by the second and third night. Only 54 hours off after. A longer break after a run of nights went with less exhaustion.")
    }

    func testQuickReturnAndOverlapWording() {
        XCTAssertEqual(ShiftSchedule.quickReturnText(gapMinutes: 450, fromWeekday: "Monday", toWeekday: "Tuesday"),
                       "Only 7 hours between Monday and Tuesday shifts. Short gaps between shifts are linked with shorter sleep and fatigue.")
        XCTAssertEqual(ShiftSchedule.quickReturnText(gapMinutes: 59, fromWeekday: "Monday", toWeekday: "Tuesday"),
                       "Only less than an hour between Monday and Tuesday shifts. Short gaps between shifts are linked with shorter sleep and fatigue.")
        XCTAssertEqual(ShiftSchedule.quickReturnText(gapMinutes: 0, fromWeekday: "Monday", toWeekday: "Tuesday"),
                       "Only less than an hour between Monday and Tuesday shifts. Short gaps between shifts are linked with shorter sleep and fatigue.")
        XCTAssertEqual(ShiftSchedule.quickReturnText(gapMinutes: 60, fromWeekday: "Monday", toWeekday: "Tuesday"),
                       "Only 1 hour between Monday and Tuesday shifts. Short gaps between shifts are linked with shorter sleep and fatigue.")
        XCTAssertEqual(ShiftSchedule.overlapText(weekday: "Wednesday"),
                       "Wednesday's shift starts before the one before it ends. Check the times.")
    }

    func testNextShiftLine() {
        XCTAssertEqual(ShiftSchedule.nextShiftLine(kind: .night, day: "Tue", start: "7:00 PM", sleep: "8:00 AM",
                                                   wake: "3:00 PM", caffeine: "2:00 AM"),
                       "Next: Night, Tue 7:00 PM. Sleep 8:00 AM to 3:00 PM, last caffeine 2:00 AM.")
    }

    func testAlertsFromASchedule() {
        let n = { (d: Int) in ScheduledShift(day: d, kind: .night, start: 19 * 60, end: 7 * 60) }
        // Three nights, then a day shift 2 days later; an evening then an early day; an overlap.
        let result = ShiftSchedule.schedule([n(0), n(1), n(2),
                                             ScheduledShift(day: 4, kind: .day, start: 7 * 60, end: 19 * 60),
                                             ScheduledShift(day: 6, kind: .evening, start: 15 * 60, end: 23 * 60 + 30),
                                             ScheduledShift(day: 7, kind: .day, start: 7 * 60, end: 15 * 60),
                                             n(9), ScheduledShift(day: 10, kind: .day, start: 6 * 60, end: 14 * 60)])
        let names = ["Sat", "Sun", "Mon", "Tue", "Wed", "Thu", "Fri"]
        let alerts = ShiftSchedule.alerts(result) { names[$0 % 7] }
        XCTAssertEqual(alerts.map(\.kind), [.nightRun, .quickReturn, .overlap])
        // Night 3 ends day 3 07:00; day shift starts day 4 07:00: 24 hours off.
        XCTAssertEqual(alerts[0].text, "3 nights in a row from Sat. Fatigue tends to build by the second and third night. Only 24 hours off after. A longer break after a run of nights went with less exhaustion.")
        XCTAssertEqual(alerts[0].evidenceIDs, ["night-run-fatigue", "rest-after-nights"])
        XCTAssertEqual(alerts[1].text, "Only 7 hours between Fri and Sat shifts. Short gaps between shifts are linked with shorter sleep and fatigue.")
        XCTAssertEqual(alerts[1].evidenceIDs, ["quick-returns"])
        XCTAssertEqual(alerts[2].text, "Tue's shift starts before the one before it ends. Check the times.")
        XCTAssertEqual(alerts[2].evidenceIDs, [])

        let long = ShiftSchedule.schedule([n(0), n(1), n(2), ScheduledShift(day: 6, kind: .day, start: 7 * 60, end: 19 * 60)])
        XCTAssertEqual(ShiftSchedule.alerts(long) { names[$0] }.first?.evidenceIDs, ["night-run-fatigue"])
    }

    func testWordingHasNoEmDashesAndSourcesExist() {
        let texts = [ShiftSchedule.nightRunText(nights: 3, weekday: "Monday", restMinutes: 100),
                     ShiftSchedule.quickReturnText(gapMinutes: 10, fromWeekday: "Monday", toWeekday: "Tuesday"),
                     ShiftSchedule.overlapText(weekday: "Monday"), ShiftSchedule.emptyLine, ShiftSchedule.reminderSwitch]
        for text in texts { XCTAssertFalse(text.contains("\u{2014}"), text) }
        let previous = Edition.current
        Edition.current = .nurse
        defer { Edition.current = previous }
        let entries = ContentLibrary.bundled.evidence.entries
        for id in ["night-run-fatigue", "rest-after-nights", "quick-returns"] {
            XCTAssertTrue(entries.contains { $0.id == id }, id)
        }
    }

    // MARK: - Roster

    private let today = DayKey(year: 2026, month: 12, day: 5)

    func testRosterKeepsOnePerDateAndDropsOldDays() {
        let old = RosterShift.defaults(date: today.adding(days: -2), kind: .day)
        let yesterday = RosterShift.defaults(date: today.adding(days: -1), kind: .night)
        let a = RosterShift.defaults(date: today.adding(days: 3), kind: .day)
        let b = RosterShift.defaults(date: today.adding(days: 3), kind: .evening)
        let loaded = ShiftRoster.loaded([a, old, yesterday, b], today: today)
        XCTAssertEqual(loaded, [yesterday, b])
        XCTAssertEqual(ShiftRoster.checkInShift(loaded, today: today), .night)
        XCTAssertNil(ShiftRoster.checkInShift([a], today: today))
        // Only today and later are scheduled.
        let scheduled = ShiftRoster.scheduled(loaded + [RosterShift.defaults(date: today.adding(days: 14), kind: .day)],
                                              today: today, commute: 45)
        XCTAssertEqual(scheduled, [ScheduledShift(day: 3, kind: .evening, start: 900, end: 1380, commute: 45)])

        var roster = ShiftRoster.setting(a, on: today, in: loaded)
        XCTAssertEqual(ShiftRoster.shift(on: today, in: roster)?.kind, .day)
        XCTAssertEqual(ShiftRoster.shift(on: today, in: roster)?.date, today)
        roster = ShiftRoster.setting(nil, on: today, in: roster)
        XCTAssertNil(ShiftRoster.shift(on: today, in: roster))
        XCTAssertEqual(roster.count, 2)
        XCTAssertEqual(ShiftRoster.stripDays(today: today).count, 14)
        XCTAssertEqual(ShiftRoster.stripDays(today: today).first, today)
        XCTAssertEqual(ShiftSleepKind.evening.shortLabel, "Eve")
        XCTAssertEqual(ShiftSleepKind.night.symbolName, "moon")
    }

    func testNextShiftPlannerInputsAndReminders() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "America/Chicago"))
        // 20:00 on Dec 5: today's day shift has started, tomorrow's night has not.
        let now = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 5, hour: 20)))
        let result = ShiftSchedule.schedule([ScheduledShift(day: 0, kind: .day, start: 420, end: 1140),
                                             ScheduledShift(day: 1, kind: .night, start: 1140, end: 420, commute: 30)])
        let next = try XCTUnwrap(ShiftRoster.nextShift(result, now: now, calendar: calendar))
        XCTAssertEqual(next.shift.day, 1)

        let base = ShiftSleepInputs(kind: .day, start: now, endMinute: 0, commute: 45, caffeineReminder: true)
        let inputs = ShiftRoster.plannerInputs(for: next.shift, base: base, now: now, calendar: calendar)
        XCTAssertEqual(inputs.kind, .night)
        XCTAssertEqual(inputs.endMinute, 420)
        XCTAssertEqual(inputs.commute, 45)
        XCTAssertTrue(inputs.caffeineReminder)
        XCTAssertEqual(calendar.dateComponents([.day, .hour], from: inputs.start), DateComponents(day: 6, hour: 19))

        // Today's day shift: caffeine and wind-down were the night before, so only tomorrow's night counts.
        let moments = ShiftRoster.reminderMoments(result, now: now, calendar: calendar)
        XCTAssertEqual(moments.map(\.day), [1, 1])
        XCTAssertEqual(moments.map(\.item), [.caffeineCutoff, .windDown])
        // Night 19:00 to 07:00, 30 min commute: sleep 08:00 on Dec 7, caffeine 02:00, wind-down 07:30.
        XCTAssertEqual(calendar.dateComponents([.day, .hour, .minute], from: moments[0].date),
                       DateComponents(day: 7, hour: 2, minute: 0))
        XCTAssertEqual(calendar.dateComponents([.day, .hour, .minute], from: moments[1].date),
                       DateComponents(day: 7, hour: 7, minute: 30))
    }

    func testYesterdaysNightShiftKeepsThisMorningsWindDown() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "America/Chicago"))
        // 03:00 on Dec 6, during the night shift that started at 19:00 on Dec 5.
        let now = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 6, hour: 3)))
        let day = DayKey(year: 2026, month: 12, day: 6)
        let roster = [RosterShift(date: day.adding(days: -1), kind: .night, start: 1140, end: 420)]
        // The strip and alerts start today, so they leave it out.
        XCTAssertTrue(ShiftRoster.scheduled(roster, today: day, commute: 30).isEmpty)
        let result = ShiftRoster.reminderSchedule(roster, today: day, commute: 30)
        let moments = ShiftRoster.reminderMoments(result, now: now, calendar: calendar)
        // Caffeine was at 02:00; the wind-down at 07:30 this morning is still ahead.
        XCTAssertEqual(moments.map(\.day), [-1])
        XCTAssertEqual(moments.map(\.item), [.windDown])
        XCTAssertEqual(calendar.dateComponents([.day, .hour, .minute], from: moments[0].date),
                       DateComponents(day: 6, hour: 7, minute: 30))
    }

    func testPlanTimesKeepTheirClockTimeAcrossDaylightSaving() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "America/New_York"))
        // Clocks go forward on March 8, 2026 and back on November 1, 2026.
        for dayOfMonth in [(3, 8), (11, 1)] {
            let start = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: dayOfMonth.0,
                                                                         day: dayOfMonth.1, hour: 12)))
            let shiftStart = ShiftSleepPlanner.date(ofMinute: 19 * 60, startDay: start, calendar: calendar)
            XCTAssertEqual(calendar.dateComponents([.day, .hour, .minute], from: shiftStart),
                           DateComponents(day: dayOfMonth.1, hour: 19, minute: 0))
            let nextMorning = ShiftSleepPlanner.date(ofMinute: 1440 + 7 * 60 + 30, startDay: start, calendar: calendar)
            XCTAssertEqual(calendar.dateComponents([.day, .hour, .minute], from: nextMorning),
                           DateComponents(day: dayOfMonth.1 + 1, hour: 7, minute: 30))
            let eveBefore = ShiftSleepPlanner.date(ofMinute: -60, startDay: start, calendar: calendar)
            XCTAssertEqual(calendar.dateComponents([.hour, .minute], from: eveBefore), DateComponents(hour: 23, minute: 0))
            XCTAssertLessThan(eveBefore, calendar.startOfDay(for: start))
        }
    }

    // MARK: - Storage

    func testStoreSavesExportsAndDeletesShifts() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("my-shifts-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let store = CheckInStore(fileURL: url)
        let shifts = [RosterShift(date: today.adding(days: 2), kind: .night, start: 1140, end: 420),
                      RosterShift.defaults(date: today, kind: .day)]
        try store.saveMyShifts(shifts)

        let reloaded = CheckInStore(fileURL: url)
        try reloaded.load()
        XCTAssertEqual(reloaded.data.myShifts.map(\.date), [today, today.adding(days: 2)])
        let exported = String(decoding: try reloaded.exportJSON(), as: UTF8.self)
        XCTAssertTrue(exported.contains("myShifts"))
        XCTAssertTrue(exported.contains("\"2026-12-07\""))

        try reloaded.deleteAll()
        XCTAssertTrue(reloaded.data.myShifts.isEmpty)
        let fresh = CheckInStore(fileURL: url)
        try fresh.load()
        XCTAssertTrue(fresh.data.myShifts.isEmpty)
    }

    func testEmptyListsAreLeftOutOfTheExport() throws {
        let encoded = String(decoding: try JSONEncoder().encode(StoredData()), as: UTF8.self)
        XCTAssertFalse(encoded.contains("myShifts"))
        XCTAssertFalse(encoded.contains("threeGoodThings"))
        // The keys written before these features are all still there.
        for key in ["version", "checkIns", "nudges", "breathingDays", "nurseMapResults"] {
            XCTAssertTrue(encoded.contains("\"\(key)\""), key)
        }
        let old = #"{"version":1,"checkIns":[],"nudges":[]}"#
        let data = try JSONDecoder().decode(StoredData.self, from: Data(old.utf8))
        XCTAssertTrue(data.myShifts.isEmpty)
        XCTAssertTrue(data.threeGoodThings.isEmpty)
    }
}
