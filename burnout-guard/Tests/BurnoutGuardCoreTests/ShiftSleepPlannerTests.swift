import XCTest
@testable import BurnoutGuardCore

/// Replays evidence/golden/shift_sleep_cases.json, written by tools/shift_sleep_engine.py
/// (docs/NURSE-HOOK.md part 3): whole minutes, same item order, invalid cases rejected.
final class ShiftSleepPlannerTests: XCTestCase {
    private var root: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    }

    private func golden() throws -> [String: Any] {
        let data = try Data(contentsOf: root.appendingPathComponent("evidence/golden/shift_sleep_cases.json"))
        return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    func testGoldenCases() throws {
        let cases = try XCTUnwrap(golden()["cases"] as? [[String: Any]])
        XCTAssertGreaterThanOrEqual(cases.count, 14)
        for c in cases {
            let name = c["name"] as! String
            let kind = try XCTUnwrap(ShiftSleepKind(rawValue: c["kind"] as! String), name)
            let plan = try XCTUnwrap(ShiftSleepPlanner.plan(kind: kind, start: c["start"] as! Int, end: c["end"] as! Int,
                                                            commute: c["commute"] as! Int), name)
            let expected = c["expected"] as! [String: Any]
            XCTAssertEqual(plan.length, expected["length"] as? Int, name)
            XCTAssertEqual(plan.sleepStart, expected["sleepStart"] as? Int, name)
            XCTAssertEqual(plan.sleepEnd, expected["sleepEnd"] as? Int, name)
            let items = expected["items"] as! [[String: Any]]
            XCTAssertEqual(plan.items.map(\.id.rawValue), items.map { $0["id"] as! String }, name)
            XCTAssertEqual(plan.items.map(\.minute), items.map { $0["minute"] as! Int }, name)
        }
    }

    func testGoldenInvalidCasesAreRejected() throws {
        let cases = try XCTUnwrap(golden()["invalidCases"] as? [[String: Any]])
        XCTAssertGreaterThanOrEqual(cases.count, 3)
        for c in cases {
            let kind = try XCTUnwrap(ShiftSleepKind(rawValue: c["kind"] as! String))
            XCTAssertNil(ShiftSleepPlanner.plan(kind: kind, start: c["start"] as! Int, end: c["end"] as! Int,
                                                commute: c["commute"] as! Int), c["name"] as! String)
        }
    }

    func testLengthsAndBounds() {
        XCTAssertEqual(ShiftSleepPlanner.shiftLength(start: 19 * 60, end: 7 * 60), 720)
        XCTAssertEqual(ShiftSleepPlanner.shiftLength(start: 600, end: 600), 1440)
        XCTAssertNotNil(ShiftSleepPlanner.plan(kind: .evening, start: 18 * 60, end: 22 * 60, commute: 0))
        XCTAssertNotNil(ShiftSleepPlanner.plan(kind: .night, start: 15 * 60, end: 7 * 60, commute: 0))
        XCTAssertNil(ShiftSleepPlanner.plan(kind: .day, start: 9 * 60, end: 12 * 60 + 59, commute: 0))
        XCTAssertNil(ShiftSleepPlanner.plan(kind: .day, start: -1, end: 600, commute: 0))
        XCTAssertNil(ShiftSleepPlanner.plan(kind: .day, start: 0, end: 1440, commute: 0))
        // Day shifts of 12 hours or more get the drive check; shorter day shifts do not.
        let long = ShiftSleepPlanner.plan(kind: .day, start: 7 * 60, end: 19 * 60, commute: 30)
        XCTAssertNotNil(long?.minute(of: .driveCheck))
        XCTAssertNil(long?.minute(of: .nap))
        let short = ShiftSleepPlanner.plan(kind: .day, start: 7 * 60, end: 15 * 60, commute: 30)
        XCTAssertNil(short?.minute(of: .driveCheck))
    }

    func testCopyAndEvidence() {
        XCTAssertEqual(ShiftSleepItemID.allCases.map(\.rawValue),
                       ["shiftStart", "nap", "shiftEnd", "sunglasses", "driveCheck", "caffeineCutoff", "windDown", "sleep", "wake"])
        XCTAssertEqual(ShiftSleepItemID.caffeineCutoff.title, "Last caffeine")
        XCTAssertEqual(ShiftSleepItemID.nap.title, "Nap on a break, if your unit allows")
        XCTAssertNil(ShiftSleepItemID.shiftStart.line)
        XCTAssertEqual(ShiftSleepItemID.sleep.line, "Aim for at least 7 hours.")
        let ids = ShiftSleepItemID.allCases.compactMap(\.evidenceID)
        XCTAssertEqual(ids, ["night-shift-naps", "morning-light-nurses", "night-shift-driving", "caffeine-six-hours", "seven-hours-sleep"])
        // Every source is in the bundled nurse content.
        let previous = Edition.current
        Edition.current = .nurse
        defer { Edition.current = previous }
        let entries = ContentLibrary.bundled.evidence.entries
        for id in ids {
            XCTAssertTrue(entries.contains { $0.id == id }, id)
        }
        for item in ShiftSleepItemID.allCases {
            XCTAssertFalse(item.title.contains("\u{2014}"))
            XCTAssertFalse((item.line ?? "").contains("\u{2014}"))
        }
        XCTAssertFalse(ShiftSleepPlanner.footer.contains("\u{2014}"))
    }

    func testDayOffsets() {
        XCTAssertEqual(ShiftSleepPlanner.dayOffset(ofMinute: -1), -1)
        XCTAssertEqual(ShiftSleepPlanner.dayOffset(ofMinute: -1440), -1)
        XCTAssertEqual(ShiftSleepPlanner.dayOffset(ofMinute: -1441), -2)
        XCTAssertEqual(ShiftSleepPlanner.dayOffset(ofMinute: 0), 0)
        XCTAssertEqual(ShiftSleepPlanner.dayOffset(ofMinute: 1439), 0)
        XCTAssertEqual(ShiftSleepPlanner.dayOffset(ofMinute: 1440), 1)
    }

    func testDefaultsAndDates() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "America/Chicago"))
        let now = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 5, hour: 10)))

        let day = ShiftSleepInputs.defaults(lastShift: nil, now: now, calendar: calendar)
        XCTAssertEqual(day.kind, .day)
        XCTAssertEqual(day.commute, 30)
        XCTAssertEqual(day.endMinute, 19 * 60)
        // 07:00 has passed today, so the default is tomorrow.
        XCTAssertEqual(calendar.dateComponents([.day, .hour], from: day.start), DateComponents(day: 6, hour: 7))

        let night = ShiftSleepInputs.defaults(lastShift: .night, now: now, calendar: calendar)
        XCTAssertEqual(night.kind, .night)
        XCTAssertEqual(calendar.dateComponents([.day, .hour], from: night.start), DateComponents(day: 5, hour: 19))
        XCTAssertTrue(night.endsNextDay(calendar: calendar))
        XCTAssertEqual(ShiftSleepInputs.defaults(lastShift: .off, now: now, calendar: calendar).kind, .day)
        XCTAssertEqual(ShiftSleepInputs.defaults(lastShift: .evening, now: now, calendar: calendar).kind, .evening)

        let plan = try XCTUnwrap(ShiftSleepPlanner.plan(night, calendar: calendar))
        let sleep = ShiftSleepPlanner.date(ofMinute: plan.sleepStart, startDay: night.start, calendar: calendar)
        // 19:00 to 07:00, 30 min commute: sleep at 08:00 the next day.
        XCTAssertEqual(calendar.dateComponents([.day, .hour, .minute], from: sleep), DateComponents(day: 6, hour: 8, minute: 0))

        let evening = night.switching(to: .evening, calendar: calendar)
        XCTAssertEqual(evening.startMinute(calendar: calendar), 15 * 60)
        XCTAssertEqual(evening.endMinute, 23 * 60)
        XCTAssertFalse(evening.endsNextDay(calendar: calendar))
        XCTAssertEqual(ShiftSleepInputs(kind: .day, start: now, endMinute: 2000, commute: 500).commute, 120)
    }

    func testStoreSavesExportsAndDeletesTheInputs() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("shift-sleep-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let store = CheckInStore(fileURL: url)
        XCTAssertNil(store.data.shiftSleep)
        let inputs = ShiftSleepInputs(kind: .night, start: Date(timeIntervalSince1970: 1_800_000_000), endMinute: 420,
                                      commute: 45, caffeineReminder: true, windDownReminder: false)
        try store.saveShiftSleep(inputs)

        let reloaded = CheckInStore(fileURL: url)
        try reloaded.load()
        XCTAssertEqual(reloaded.data.shiftSleep, inputs)
        let exported = String(decoding: try reloaded.exportJSON(), as: UTF8.self)
        XCTAssertTrue(exported.contains("shiftSleep"))
        XCTAssertTrue(exported.contains("\"commute\" : 45"))

        try reloaded.deleteAll()
        XCTAssertNil(reloaded.data.shiftSleep)
        let fresh = CheckInStore(fileURL: url)
        try fresh.load()
        XCTAssertNil(fresh.data.shiftSleep)
    }

    func testOldFilesAndEmptyExportsHaveNoInputs() throws {
        let json = #"{"version":1,"checkIns":[],"nudges":[]}"#
        let data = try JSONDecoder().decode(StoredData.self, from: Data(json.utf8))
        XCTAssertNil(data.shiftSleep)
        let encoded = String(decoding: try JSONEncoder().encode(StoredData()), as: UTF8.self)
        XCTAssertFalse(encoded.contains("shiftSleep"))
    }
}
