import XCTest
@testable import BurnoutGuardCore

/// Your calendar and milestones (docs/NURSE-CALENDAR.md): replays every case in
/// evidence/golden/nurse_calendar_cases.json (tools/nurse_calendar_engine.py), then the
/// .ics writer, the wording and the store.
final class NurseCalendarTests: XCTestCase {
    private var root: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    }

    private func golden() throws -> [String: Any] {
        let data = try Data(contentsOf: root.appendingPathComponent("evidence/golden/nurse_calendar_cases.json"))
        return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    private func day(_ s: Any?) throws -> DayKey {
        try XCTUnwrap(DayKey(string: try XCTUnwrap(s as? String)))
    }

    // MARK: - Golden cases

    func testGoldenImportCases() throws {
        let cases = try XCTUnwrap(golden()["importCases"] as? [[String: Any]])
        XCTAssertEqual(cases.count, 6)
        for c in cases {
            let name = c["name"] as! String
            let events: [CalendarEvent] = (c["events"] as! [[String: Any]]).map {
                CalendarEvent(title: $0["title"] as! String, start: $0["start"] as! String, end: $0["end"] as! String,
                              allDay: $0["allDay"] as? Bool ?? false)
            }
            let existing = Set(try (c["existingDates"] as! [String]).map { try day($0) })
            let result = NurseCalendar.importEvents(events, existingDates: existing, today: try day(c["today"]))
            let expected = c["expected"] as! [String: Any]

            let shifts = expected["shifts"] as! [[String: Any]]
            XCTAssertEqual(result.shifts.count, shifts.count, name)
            for (got, want) in zip(result.shifts, shifts) {
                XCTAssertEqual(got.date, try day(want["date"]), name)
                XCTAssertEqual(got.kind.rawValue, want["kind"] as? String, name)
                XCTAssertEqual(got.start, want["start"] as? Int, name)
                XCTAssertEqual(got.end, want["end"] as? Int, name)
            }
            let skipped = expected["skipped"] as! [[String: Any]]
            XCTAssertEqual(result.skipped.map(\.title), skipped.map { $0["title"] as! String }, name)
            XCTAssertEqual(result.skipped.map(\.reason.rawValue), skipped.map { $0["reason"] as! String }, name)
        }
    }

    func testGoldenMilestoneCases() throws {
        let cases = try XCTUnwrap(golden()["milestoneCases"] as? [[String: Any]])
        XCTAssertEqual(cases.count, 9)
        for c in cases {
            let name = c["name"] as! String
            let s = c["stats"] as! [String: Any]
            let stats = MilestoneStats(
                checkInDates: try (s["checkInDates"] as! [String]).map { try day($0) },
                mapScores: (s["mapScores"] as! [Any]).map { ($0 as! NSNumber).doubleValue },
                goodThings: s["goodThings"] as! Int, sessionDays: s["sessionDays"] as! Int,
                plannedShifts: s["plannedShifts"] as! Int, hardShifts: s["hardShifts"] as! Int)
            let result = NurseCalendar.milestones(stats)
            let expected = c["expected"] as! [String: Any]
            XCTAssertEqual(result.reached.map(\.rawValue), expected["reached"] as! [String], name)
            XCTAssertEqual(result.next?.rawValue, expected["next"] as? String, name)
            let v = expected["values"] as! [String: Int]
            let got = result.values
            XCTAssertEqual(got.checkIns, v["checkIns"], name)
            XCTAssertEqual(got.bestStreak, v["bestStreak"], name)
            XCTAssertEqual(got.mapResults, v["mapResults"], name)
            XCTAssertEqual(got.mapDrop, v["mapDrop"], name)
            XCTAssertEqual(got.goodThings, v["goodThings"], name)
            XCTAssertEqual(got.sessionDays, v["sessionDays"], name)
            XCTAssertEqual(got.plannedShifts, v["plannedShifts"], name)
            XCTAssertEqual(got.hardShifts, v["hardShifts"], name)
        }
    }

    // MARK: - Import details

    func testImportKeepsTitlesForThePreviewAndListsSkippedReasons() {
        let today = DayKey(year: 2026, month: 12, day: 7)
        let result = NurseCalendar.importEvents([
            CalendarEvent(title: "Night 7p-7a", start: "2026-12-08T19:00", end: "2026-12-09T07:00"),
            CalendarEvent(title: "Old", start: "2026-12-01T07:00", end: "2026-12-01T19:00"),
            CalendarEvent(title: "Lunch", start: "2026-12-09T12:00", end: "2026-12-09T13:00")
        ], existingDates: [], today: today)
        XCTAssertEqual(result.shifts.map(\.title), ["Night 7p-7a"])
        XCTAssertEqual(result.shifts.first?.rosterShift(kind: .day), RosterShift(date: DayKey(year: 2026, month: 12, day: 8),
                                                                                 kind: .day, start: 1140, end: 420))
        XCTAssertEqual(result.listedSkipped.map(\.title), ["Lunch"])
        XCTAssertEqual(ImportSkipReason.allDay.text, "All-day event")
        XCTAssertEqual(ImportSkipReason.tooShort.text, "Shorter than 4 hours")
        XCTAssertEqual(ImportSkipReason.tooLong.text, "Longer than 16 hours")
        XCTAssertEqual(ImportSkipReason.sameDay.text, "Another event that day was used")
        XCTAssertEqual(ImportSkipReason.alreadyScheduled.text, "You already have a shift that day")
        XCTAssertNil(ImportSkipReason.outsideRange.text)
    }

    func testEventFromDatesUsesLocalWallClock() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "America/New_York"))
        let start = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 8, hour: 19, minute: 0, second: 30)))
        let event = CalendarEvent(title: "N", start: start, end: start.addingTimeInterval(12 * 3600), allDay: false,
                                  calendar: calendar)
        XCTAssertEqual(event.start, "2026-12-08T19:00")
        XCTAssertEqual(event.end, "2026-12-09T07:00")
    }

    func testImportWording() {
        XCTAssertEqual(NurseCalendar.importRow, "Import from your calendar")
        XCTAssertEqual(NurseCalendar.importRowLine, "One tap each time your roster changes.")
        XCTAssertEqual(NurseCalendar.accessOff, "Calendar access is off. You can turn it on in Settings.")
        XCTAssertEqual(NurseCalendar.foundText(3), "Found 3 shifts")
        XCTAssertEqual(NurseCalendar.foundText(1), "Found 1 shift")
        XCTAssertEqual(NurseCalendar.skippedText(2), "Skipped 2")
        XCTAssertEqual(NurseCalendar.addText(3), "Add 3 shifts")
        XCTAssertEqual(NurseCalendar.addedText(3), "Added 3 shifts.")
        XCTAssertEqual(NurseCalendar.previewLine(date: "Tue, Dec 8", kind: .night, start: "7:00 PM", end: "7:00 AM"),
                       "Tue, Dec 8: Night, 7:00 PM to 7:00 AM")
        XCTAssertEqual(NurseCalendar.exportRow, "Add to your calendar")
    }

    // MARK: - Milestone wording

    func testMilestoneBadgesAndLines() {
        XCTAssertEqual(MilestoneID.allCases.count, 14)
        XCTAssertEqual(MilestoneID.firstCheckIn.badge, "First check-in")
        XCTAssertEqual(MilestoneID.firstCheckIn.line, "You started. That's the hardest part.")
        XCTAssertEqual(MilestoneID.streak30.badge, "30 check-ins in a row")
        XCTAssertEqual(MilestoneID.streak7.badge, "7 check-ins in a row")
        XCTAssertEqual(MilestoneID.streak30.line, "A month in a row. Impressive.")
        XCTAssertEqual(MilestoneID.mapDown10.badge, "Map score down 10")
        XCTAssertEqual(MilestoneID.mapDown10.line, "Your map score came down 10 points.")
        XCTAssertEqual(MilestoneID.sessions10.badge, "10 recovery days")
        XCTAssertEqual(MilestoneID.hardShiftCare.badge, "Took a moment")
        XCTAssertEqual(MilestoneID.hardShiftCare.line, "You looked after yourself after a hard shift.")
        for id in MilestoneID.allCases {
            XCTAssertFalse(id.badge.contains("\u{2014}") || id.line.contains("\u{2014}"), id.rawValue)
        }
        XCTAssertEqual(NurseCalendar.newMilestoneText(.checkIns7), "New milestone: 7 check-ins")
    }

    func testNextText() {
        let twelve = (0..<12).map { DayKey(year: 2026, month: 11, day: 1).adding(days: $0 * 2) }
        let result = NurseCalendar.milestones(MilestoneStats(checkInDates: twelve))
        XCTAssertEqual(result.next, .checkIns30)
        XCTAssertEqual(result.nextText, "Next: 30 check-ins (12 of 30)")
        XCTAssertEqual(result.nextProgress, 0.4, accuracy: 0.0001)
        XCTAssertEqual(NurseCalendar.progressText(.mapDown5, value: 2), "Down 2 of 5 points")
        XCTAssertEqual(NurseCalendar.nextText(.mapDown10, value: 7), "Next: Map score down 10 (Down 7 of 10 points)")
    }

    func testHardShiftCareIsNeverTheNextGoal() {
        let lots = NurseCalendar.milestones(MilestoneStats(
            checkInDates: (0..<120).map { DayKey(year: 2026, month: 1, day: 1).adding(days: $0) },
            mapScores: [70, 50], goodThings: 52, sessionDays: 12, plannedShifts: 10, hardShifts: 0))
        XCTAssertNil(lots.next)
        XCTAssertNil(lots.nextText)
        XCTAssertFalse(lots.reached.contains(.hardShiftCare))
    }

    func testBadgeOrderNewestFirstAndUnseen() {
        let reached: [MilestoneID] = [.firstCheckIn, .checkIns7, .streak7, .firstMap]
        XCTAssertEqual(NurseCalendar.badgeOrder(reached: reached, seen: []), [.firstMap, .streak7, .checkIns7, .firstCheckIn])
        XCTAssertEqual(NurseCalendar.badgeOrder(reached: reached, seen: ["firstMap", "firstCheckIn"]),
                       [.streak7, .checkIns7, .firstCheckIn, .firstMap])
        XCTAssertEqual(NurseCalendar.unseen(reached: reached, seen: ["firstCheckIn", "checkIns7"]), [.firstMap, .streak7])
        XCTAssertEqual(NurseCalendar.seenAdding([.firstCheckIn, .streak7], to: ["firstCheckIn"]), ["firstCheckIn", "streak7"])
    }

    func testSeenMilestonesStayReachedWhenACountFalls() {
        // 10 shifts planned was reached and seen; saving My shifts later dropped old shifts to 6.
        let now = NurseCalendar.milestones(MilestoneStats(checkInDates: [DayKey(year: 2026, month: 12, day: 1)],
                                                          plannedShifts: 6))
        XCTAssertFalse(now.reached.contains(.shiftsPlanned10))
        let kept = NurseCalendar.keepingSeen(now, seen: ["firstCheckIn", "shiftsPlanned10", "unknownId"])
        XCTAssertEqual(kept.reached, [.firstCheckIn, .shiftsPlanned10])
        XCTAssertEqual(kept.next, .checkIns7)
        XCTAssertEqual(kept.values, now.values)
        XCTAssertTrue(NurseCalendar.unseen(reached: kept.reached, seen: ["firstCheckIn", "shiftsPlanned10"]).isEmpty)
        // Nothing seen: unchanged.
        XCTAssertEqual(NurseCalendar.keepingSeen(now, seen: []), now)
    }

    // MARK: - .ics

    private let today = DayKey(year: 2026, month: 12, day: 7)

    func testEventsCoverTheStripWithTheSleepPlan() {
        let shifts = [
            RosterShift(date: today.adding(days: -1), kind: .day, start: 420, end: 1140),
            RosterShift(date: today.adding(days: 1), kind: .night, start: 1140, end: 420),
            RosterShift(date: today, kind: .day, start: 420, end: 1140),
            RosterShift(date: today.adding(days: 14), kind: .day, start: 420, end: 1140)
        ]
        let events = ShiftCalendarFile.events(shifts, today: today, commute: 30) { minute, _ in "m\(minute)" }
        XCTAssertEqual(events.map(\.date), [today, today.adding(days: 1)])
        XCTAssertEqual(events[1].title, "Night shift")
        XCTAssertEqual(events[1].uid, "2026-12-08-shift@nurseburnoutguard")
        let plan = ShiftSleepPlanner.plan(kind: .night, start: 1140, end: 420, commute: 30)!
        let caffeine = plan.minute(of: .caffeineCutoff) ?? plan.sleepStart
        XCTAssertEqual(events[1].description, "Sleep m\(plan.sleepStart) to m\(plan.sleepEnd). Last caffeine m\(caffeine).")
        XCTAssertEqual(ShiftCalendarFile.description(sleep: "8:00 AM", wake: "3:00 PM", caffeine: "2:00 AM"),
                       "Sleep 8:00 AM to 3:00 PM. Last caffeine 2:00 AM.")
    }

    func testICSFile() {
        let now = Date(timeIntervalSince1970: 1_796_644_800) // 2026-12-07T12:00:00Z
        let events = [
            ShiftCalendarEvent(date: DayKey(year: 2026, month: 12, day: 8), kind: .night, start: 1140, end: 420,
                               description: "Sleep 8:00 AM to 3:00 PM. Last caffeine 2:00 AM."),
            ShiftCalendarEvent(date: DayKey(year: 2026, month: 12, day: 31), kind: .day, start: 420, end: 1170)
        ]
        let ics = ShiftCalendarFile.ics(events, now: now)
        XCTAssertEqual(ics, [
            "BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//Shiftbloom//My shifts//EN", "CALSCALE:GREGORIAN",
            "METHOD:PUBLISH",
            "BEGIN:VEVENT", "UID:2026-12-08-shift@nurseburnoutguard", "DTSTAMP:20261207T120000Z",
            "DTSTART:20261208T190000", "DTEND:20261209T070000", "SUMMARY:Night shift",
            "DESCRIPTION:Sleep 8:00 AM to 3:00 PM. Last caffeine 2:00 AM.", "END:VEVENT",
            "BEGIN:VEVENT", "UID:2026-12-31-shift@nurseburnoutguard", "DTSTAMP:20261207T120000Z",
            "DTSTART:20261231T070000", "DTEND:20261231T193000", "SUMMARY:Day shift", "END:VEVENT",
            "END:VCALENDAR"
        ].map { $0 + "\r\n" }.joined())
        // Every line ends with CRLF and no bare LF is left.
        XCTAssertFalse(ics.replacingOccurrences(of: "\r\n", with: "").contains("\n"))
    }

    func testICSOvernightAcrossTheYear() {
        let e = ShiftCalendarEvent(date: DayKey(year: 2026, month: 12, day: 31), kind: .night, start: 1140, end: 420)
        let ics = ShiftCalendarFile.ics([e], now: Date(timeIntervalSince1970: 0))
        XCTAssertTrue(ics.contains("DTSTART:20261231T190000\r\n"))
        XCTAssertTrue(ics.contains("DTEND:20270101T070000\r\n"))
        XCTAssertTrue(ics.contains("DTSTAMP:19700101T000000Z\r\n"))
    }

    func testEscaping() {
        XCTAssertEqual(ShiftCalendarFile.escape("a,b;c\\d\ne\r\nf"), "a\\,b\\;c\\\\d\\ne\\nf")
    }

    func testFoldingAt75Octets() {
        let line = "DESCRIPTION:" + String(repeating: "x", count: 200)
        let folded = ShiftCalendarFile.fold(line)
        let parts = folded.components(separatedBy: "\r\n")
        XCTAssertEqual(parts.count, 3)
        XCTAssertEqual(parts[0].utf8.count, 75)
        XCTAssertTrue(parts.dropFirst().allSatisfy { $0.hasPrefix(" ") && $0.utf8.count <= 75 })
        XCTAssertEqual(parts.enumerated().map { $0.offset == 0 ? $0.element : String($0.element.dropFirst()) }.joined(), line)
        XCTAssertEqual(ShiftCalendarFile.fold("SUMMARY:Day shift"), "SUMMARY:Day shift")
    }

    func testFoldingNeverSplitsAUTF8Character() {
        // 8:00\u{202F}AM, as iOS formats times, and accented text: multi-byte characters near the fold.
        let line = "DESCRIPTION:" + String(repeating: "é", count: 40) + "Sleep 8:00\u{202F}AM"
        let parts = ShiftCalendarFile.fold(line).components(separatedBy: "\r\n")
        XCTAssertTrue(parts.allSatisfy { $0.utf8.count <= 75 })
        XCTAssertEqual(parts.enumerated().map { $0.offset == 0 ? $0.element : String($0.element.dropFirst()) }.joined(), line)
        // A whole ICS with a long description folds every line.
        let e = ShiftCalendarEvent(date: today, kind: .day, start: 420, end: 1140,
                                   description: "Sleep 11:30\u{202F}PM to 7:00\u{202F}AM, then rest; the planner\\says. " + String(repeating: "é", count: 60))
        let ics = ShiftCalendarFile.ics([e], now: Date())
        for line in ics.components(separatedBy: "\r\n") { XCTAssertLessThanOrEqual(line.utf8.count, 75) }
        XCTAssertTrue(ics.contains("\\,") && ics.contains("\\;") && ics.contains("\\\\"))
    }

    // MARK: - Store

    func testStoreSavesExportsAndDeletesCalendarAndMilestones() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("calendar-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let store = CheckInStore(fileURL: url)
        var exported = String(decoding: try store.exportJSON(), as: UTF8.self)
        XCTAssertFalse(exported.contains("seenMilestones"))
        XCTAssertFalse(exported.contains("calendarIds"))

        try store.saveMyShifts([RosterShift(date: today.adding(days: 2), kind: .night, start: 1140, end: 420)])
        try store.addImportedShifts([
            RosterShift(date: today.adding(days: 1), kind: .day, start: 420, end: 1140),
            RosterShift(date: today.adding(days: 2), kind: .day, start: 420, end: 1140)
        ])
        XCTAssertEqual(store.data.myShifts.map(\.date), [today.adding(days: 1), today.adding(days: 2)])
        XCTAssertEqual(store.data.myShifts.last?.kind, .night)

        try store.saveCalendarIds(["work-cal"])
        try store.markMilestonesSeen(["firstCheckIn", "checkIns7"])
        try store.markMilestonesSeen(["checkIns7", "streak7"])

        let reloaded = CheckInStore(fileURL: url)
        try reloaded.load()
        XCTAssertEqual(reloaded.data.calendarIds, ["work-cal"])
        XCTAssertEqual(reloaded.data.seenMilestones, ["firstCheckIn", "checkIns7", "streak7"])
        exported = String(decoding: try reloaded.exportJSON(), as: UTF8.self)
        XCTAssertTrue(exported.contains("seenMilestones"))
        XCTAssertTrue(exported.contains("work-cal"))

        try reloaded.deleteAll()
        XCTAssertTrue(reloaded.data.seenMilestones.isEmpty)
        XCTAssertTrue(reloaded.data.calendarIds.isEmpty)
        let fresh = CheckInStore(fileURL: url)
        try fresh.load()
        XCTAssertTrue(fresh.data.seenMilestones.isEmpty)
    }
}
