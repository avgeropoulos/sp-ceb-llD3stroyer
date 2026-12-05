import XCTest
@testable import BurnoutGuardCore

/// Three good things (docs/NURSE-SHIFTS.md part 2).
final class ThreeGoodThingsTests: XCTestCase {
    private let today = DayKey(year: 2026, month: 12, day: 5)

    func testCleaningAndSave() {
        XCTAssertFalse(ThreeGoodThings.canSave([GoodThing(what: "  "), GoodThing(what: "", why: "\n")]))
        XCTAssertTrue(ThreeGoodThings.canSave([GoodThing(what: ""), GoodThing(what: "", why: "x")]))
        let long = String(repeating: "a", count: 250)
        let cleaned = ThreeGoodThings.cleaned([GoodThing(what: " Lunch outside ", why: long), GoodThing(what: ""),
                                               GoodThing(what: "A"), GoodThing(what: "fourth is ignored")])
        XCTAssertEqual(cleaned.count, 2)
        XCTAssertEqual(cleaned[0].what, "Lunch outside")
        XCTAssertEqual(cleaned[0].why.count, 200)
        XCTAssertEqual(ThreeGoodThings.limited(long).count, 200)
    }

    func testOneEntryPerDateAndEditingReplacesIt() {
        var entries = ThreeGoodThings.replacing([GoodThing(what: "A")], on: today, in: [])
        entries = ThreeGoodThings.replacing([GoodThing(what: "B", why: "because")], on: today.adding(days: -1), in: entries)
        entries = ThreeGoodThings.replacing([GoodThing(what: "C"), GoodThing(what: "D")], on: today, in: entries)
        XCTAssertEqual(entries.map(\.date), [today.adding(days: -1), today])
        XCTAssertEqual(entries.last?.items.map(\.what), ["C", "D"])
        // Saving no text removes the date's entry.
        XCTAssertEqual(ThreeGoodThings.replacing([GoodThing(what: " ")], on: today, in: entries).map(\.date),
                       [today.adding(days: -1)])
    }

    func testDoneTonightCountAndRecent() {
        let entries = [
            GoodThingsEntry(date: today.adding(days: -30), items: [GoodThing(what: "too old")]),
            GoodThingsEntry(date: today.adding(days: -29), items: [GoodThing(what: "a"), GoodThing(what: "b")]),
            GoodThingsEntry(date: today.adding(days: -1), items: [GoodThing(what: "c"), GoodThing(what: "d"), GoodThing(what: "e")])
        ]
        XCTAssertFalse(ThreeGoodThings.isDone(entries, today: today))
        XCTAssertTrue(ThreeGoodThings.isDone(entries, today: today.adding(days: -1)))
        XCTAssertEqual(ThreeGoodThings.count(entries, today: today), 5)
        XCTAssertEqual(ThreeGoodThings.recent(entries, today: today).map(\.date),
                       [today.adding(days: -1), today.adding(days: -29)])
        XCTAssertNil(ThreeGoodThings.countLine(0))
        XCTAssertEqual(ThreeGoodThings.countLine(1), "1 good thing noted in the last 30 days")
        XCTAssertEqual(ThreeGoodThings.countLine(5), "5 good things noted in the last 30 days")
    }

    func testTodayRowAndEditing() {
        XCTAssertFalse(ThreeGoodThings.showsTodayRow(hour: 17, done: false))
        XCTAssertTrue(ThreeGoodThings.showsTodayRow(hour: 18, done: false))
        XCTAssertTrue(ThreeGoodThings.showsTodayRow(hour: 23, done: false))
        XCTAssertFalse(ThreeGoodThings.showsTodayRow(hour: 20, done: true))
        let items = ThreeGoodThings.editableItems(GoodThingsEntry(date: today, items: [GoodThing(what: "a")]))
        XCTAssertEqual(items.count, 3)
        XCTAssertEqual(ThreeGoodThings.firstEmptyIndex(items), 1)
        XCTAssertEqual(ThreeGoodThings.firstEmptyIndex(ThreeGoodThings.editableItems(nil)), 0)
        XCTAssertNil(ThreeGoodThings.firstEmptyIndex([GoodThing(what: "a"), GoodThing(what: "b"), GoodThing(what: "c")]))
    }

    func testCopyAndSources() {
        XCTAssertEqual(ThreeGoodThings.prompts.count, 5)
        XCTAssertEqual(ThreeGoodThings.defaultReminderHour, 21)
        let texts = [ThreeGoodThings.title, ThreeGoodThings.line, ThreeGoodThings.writeButton, ThreeGoodThings.privateNote,
                     ThreeGoodThings.notificationBody, ThreeGoodThings.todayRow] + ThreeGoodThings.prompts
        for text in texts { XCTAssertFalse(text.contains("\u{2014}"), text) }
        let previous = Edition.current
        Edition.current = .nurse
        defer { Edition.current = previous }
        let entries = ContentLibrary.bundled.evidence.entries
        for id in ThreeGoodThings.researchIDs + [ThreeGoodThings.sourceID] {
            XCTAssertTrue(entries.contains { $0.id == id }, id)
        }
    }

    func testStoreSavesExportsAndDeletes() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("tgt-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let store = CheckInStore(fileURL: url)
        try store.saveGoodThings([GoodThing(what: "A colleague helped me", why: "busy night")], on: today)
        try store.saveGoodThings([GoodThing(what: "I took a real break")], on: today)

        let reloaded = CheckInStore(fileURL: url)
        try reloaded.load()
        XCTAssertEqual(reloaded.data.threeGoodThings, [GoodThingsEntry(date: today, items: [GoodThing(what: "I took a real break")])])
        let exported = String(decoding: try reloaded.exportJSON(), as: UTF8.self)
        XCTAssertTrue(exported.contains("threeGoodThings"))
        XCTAssertTrue(exported.contains("I took a real break"))

        try reloaded.deleteAll()
        XCTAssertTrue(reloaded.data.threeGoodThings.isEmpty)
        let fresh = CheckInStore(fileURL: url)
        try fresh.load()
        XCTAssertTrue(fresh.data.threeGoodThings.isEmpty)
    }
}
