import XCTest
@testable import BurnoutGuardCore

/// Shiftbloom's growth features (docs/SHIFTBLOOM-GROWTH.md): the review policy's test table, the
/// storage of the first open and the asks, the share and invite texts, the card's chips and the
/// share link in the content file.
final class ShiftbloomGrowthTests: XCTestCase {
    private func d(_ s: String) -> DayKey { DayKey(string: s)! }

    // MARK: - Review policy (part 1)

    private struct Row {
        let name: String
        let today: String
        let asks: [String]
        let lastHardShift: String?
        let todayMood: Int?
        let streak: Int
        let expected: Bool
    }

    /// The spec's table, row for row (firstOpen 2026-12-01, moment goalMet).
    private let table: [Row] = [
        Row(name: "too early", today: "2026-12-03", asks: [], lastHardShift: nil, todayMood: 4, streak: 5, expected: false),
        Row(name: "day 3 ok", today: "2026-12-04", asks: [], lastHardShift: nil, todayMood: 4, streak: 3, expected: true),
        Row(name: "short streak", today: "2026-12-10", asks: [], lastHardShift: nil, todayMood: 4, streak: 2, expected: false),
        Row(name: "asked 59 days ago", today: "2026-12-30", asks: ["2026-11-01"], lastHardShift: nil, todayMood: 4, streak: 9, expected: false),
        Row(name: "asked 60 days ago", today: "2026-12-31", asks: ["2026-11-01"], lastHardShift: nil, todayMood: 4, streak: 9, expected: true),
        Row(name: "three in a year", today: "2027-06-01", asks: ["2026-07-01", "2026-10-01", "2027-01-15"], lastHardShift: nil,
            todayMood: 5, streak: 9, expected: false),
        Row(name: "hard shift yesterday", today: "2026-12-10", asks: [], lastHardShift: "2026-12-09", todayMood: 4, streak: 9, expected: false),
        Row(name: "hard shift 2 days ago", today: "2026-12-10", asks: [], lastHardShift: "2026-12-08", todayMood: 4, streak: 9, expected: true),
        Row(name: "low mood", today: "2026-12-10", asks: [], lastHardShift: nil, todayMood: 2, streak: 9, expected: false),
        Row(name: "no mood yet", today: "2026-12-10", asks: [], lastHardShift: nil, todayMood: nil, streak: 9, expected: true)
    ]

    private func state(_ row: Row) -> ReviewState {
        ReviewState(firstOpen: d("2026-12-01"), asks: row.asks.map(d), lastHardShift: row.lastHardShift.map(d),
                    todayMood: row.todayMood, streak: row.streak)
    }

    func testReviewPolicyTable() {
        XCTAssertEqual(table.count, 10)
        for row in table {
            XCTAssertEqual(ReviewPolicy.shouldAsk(state(row), moment: .goalMet, today: d(row.today)), row.expected, row.name)
        }
    }

    func testEveryMomentFollowsTheSameRules() {
        for row in table {
            for moment in ReviewMoment.allCases {
                XCTAssertEqual(ReviewPolicy.shouldAsk(state(row), moment: moment, today: d(row.today)), row.expected,
                               "\(row.name) \(moment)")
            }
        }
    }

    func testReviewPolicyEdges() {
        let base = ReviewState(firstOpen: d("2026-12-01"), streak: 9)
        let today = d("2026-12-10")
        XCTAssertTrue(ReviewPolicy.shouldAsk(base, moment: .levelUp, today: today))
        var s = base
        s.lastHardShift = today
        XCTAssertFalse(ReviewPolicy.shouldAsk(s, moment: .levelUp, today: today), "hard shift today")
        s = base
        s.todayMood = 1
        XCTAssertFalse(ReviewPolicy.shouldAsk(s, moment: .levelUp, today: today), "mood 1")
        s.todayMood = 3
        XCTAssertTrue(ReviewPolicy.shouldAsk(s, moment: .levelUp, today: today), "mood 3")
        s = base
        s.asks = [today]
        XCTAssertFalse(ReviewPolicy.shouldAsk(s, moment: .milestone, today: today), "asked today")
        // Two asks within the year and the last one 60 days ago: still fewer than 3.
        s.asks = [d("2026-03-01"), d("2026-10-11")]
        XCTAssertTrue(ReviewPolicy.shouldAsk(s, moment: .milestone, today: today))
        // An ask exactly 365 days ago no longer counts toward the year.
        s.asks = [d("2025-12-10"), d("2026-03-01"), d("2026-10-11")]
        XCTAssertTrue(ReviewPolicy.shouldAsk(s, moment: .milestone, today: today))
        s.asks = [d("2025-12-11"), d("2026-03-01"), d("2026-10-11")]
        XCTAssertFalse(ReviewPolicy.shouldAsk(s, moment: .milestone, today: today))
    }

    // MARK: - Storage

    private func tempURL() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("review-\(UUID().uuidString)")
            .appendingPathComponent("review.json")
    }

    func testReviewStoreKeepsFirstOpenAndAsks() throws {
        let url = tempURL()
        let store = ReviewStore(fileURL: url)
        try store.load()
        XCTAssertEqual(store.record, ReviewRecord())
        try store.noteFirstOpen(d("2026-12-01"))
        try store.noteFirstOpen(d("2026-12-05"))
        XCTAssertEqual(store.record.firstOpen, d("2026-12-01"), "the first open is kept")
        try store.recordAsk(on: d("2026-12-04"))
        try store.recordAsk(on: d("2027-02-10"))

        let reopened = ReviewStore(fileURL: url)
        try reopened.load()
        XCTAssertEqual(reopened.record.firstOpen, d("2026-12-01"))
        XCTAssertEqual(reopened.record.asks, [d("2026-12-04"), d("2027-02-10")])

        let st = reopened.state(today: d("2027-02-11"), lastHardShift: d("2027-01-01"), todayMood: 4, streak: 5)
        XCTAssertEqual(st, ReviewState(firstOpen: d("2026-12-01"), asks: [d("2026-12-04"), d("2027-02-10")],
                                       lastHardShift: d("2027-01-01"), todayMood: 4, streak: 5))
        XCTAssertFalse(ReviewPolicy.shouldAsk(st, moment: .goalMet, today: d("2027-02-11")))

        // Asks older than a year are dropped when a new one is recorded.
        try reopened.recordAsk(on: d("2028-03-01"))
        XCTAssertEqual(reopened.record.asks, [d("2028-03-01")])

        try reopened.deleteAll()
        XCTAssertEqual(reopened.record, ReviewRecord())
        XCTAssertFalse(FileManager.default.fileExists(atPath: url.path))
        let afterDelete = ReviewStore(fileURL: url)
        try afterDelete.load()
        XCTAssertNil(afterDelete.record.firstOpen)
        XCTAssertTrue(afterDelete.record.asks.isEmpty)
        try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
    }

    func testReviewStateWithoutFirstOpenIsTooEarly() {
        let store = ReviewStore(fileURL: tempURL())
        let st = store.state(today: d("2026-12-10"), lastHardShift: nil, todayMood: nil, streak: 9)
        XCTAssertEqual(st.firstOpen, d("2026-12-10"))
        XCTAssertFalse(ReviewPolicy.shouldAsk(st, moment: .goalMet, today: d("2026-12-10")))
    }

    func testReviewDatesAreNotInTheExport() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("review-export-\(UUID().uuidString)")
        let checkIns = CheckInStore(fileURL: dir.appendingPathComponent("checkins.json"))
        let review = ReviewStore(fileURL: dir.appendingPathComponent("review.json"))
        try review.noteFirstOpen(d("2026-12-01"))
        try review.recordAsk(on: d("2026-12-04"))
        try checkIns.save(CheckIn(day: d("2026-12-04"), sleep: 3, energy: 3, mood: 4, bodySignals: [], hadDowntime: true))
        let export = String(decoding: try checkIns.exportJSON(), as: UTF8.self)
        XCTAssertFalse(export.contains("firstOpen"))
        XCTAssertFalse(export.contains("asks"))
        try? FileManager.default.removeItem(at: dir)
    }

    func testOlderReviewFileDecodes() throws {
        let record = try JSONDecoder().decode(ReviewRecord.self, from: Data("{}".utf8))
        XCTAssertEqual(record, ReviewRecord())
    }

    // MARK: - Share and invite texts (parts 2 and 3)

    private let link = "https://avgeropoulos.github.io/sp-ceb-llD3stroyer/nurse.html"

    func testShareAndInviteTexts() {
        XCTAssertEqual(ShiftbloomGrowth.shareText(link: link),
                       "Growing with Shiftbloom https://avgeropoulos.github.io/sp-ceb-llD3stroyer/nurse.html")
        XCTAssertEqual(ShiftbloomGrowth.inviteText(link: link),
                       "I've been using Shiftbloom to plan sleep around my shifts and keep burnout in check. Thought you might like it: https://avgeropoulos.github.io/sp-ceb-llD3stroyer/nurse.html")
        XCTAssertEqual(ShiftbloomGrowth.shareProgressButton, "Share my progress")
        XCTAssertEqual(ShiftbloomGrowth.shareButton, "Share")
        XCTAssertEqual(ShiftbloomGrowth.shareAccessibility, "Share my progress as an image")
        XCTAssertEqual(ShiftbloomGrowth.inviteTitle, "Invite a nurse friend")
        XCTAssertEqual(ShiftbloomGrowth.inviteLine, "Know someone running on empty? Send them Shiftbloom.")
        XCTAssertEqual(ShiftbloomGrowth.cardWordmark, "Shiftbloom")
        XCTAssertEqual(ShiftbloomGrowth.cardTagline, "Burnout care for nurses")
    }

    func testFirstImpressionWording() {
        XCTAssertEqual(ShiftbloomGrowth.welcomeTitle, "Welcome to Shiftbloom")
        XCTAssertEqual(ShiftbloomGrowth.welcomeLine, "Burnout care for nurses, built around every shift.")
        XCTAssertEqual(ShiftbloomGrowth.paywallJoinLine, "Join nurses who are planning rest around every shift.")
    }

    func testCardChips() {
        XCTAssertEqual(ShiftbloomGrowth.cardChips(streak: 12, total: 1240, milestones: 4).map(\.text),
                       ["12 day streak", "1240 care points", "4 milestones"])
        XCTAssertEqual(ShiftbloomGrowth.cardChips(streak: 12, total: 1240, milestones: 4).map(\.kind),
                       [.streak, .points, .milestones])
        XCTAssertEqual(ShiftbloomGrowth.cardChips(streak: 3, total: 90, milestones: 0).map(\.text),
                       ["3 day streak", "90 care points"])
        XCTAssertEqual(ShiftbloomGrowth.cardChips(streak: 1, total: 10, milestones: 1).map(\.text),
                       ["1 day streak", "10 care points", "1 milestone"])
        XCTAssertEqual(ShiftbloomGrowth.cardChips(streak: 0, total: 0, milestones: 0).map(\.text), ["0 care points"])
        XCTAssertEqual(ShiftbloomGrowth.cardLevelLine(6), "Level 6")
        let chips = ShiftbloomGrowth.cardChips(streak: 12, total: 1240, milestones: 4)
        XCTAssertEqual(ShiftbloomGrowth.cardSummary(levelName: "Blooming", level: 6, chips: chips),
                       "Blooming. Level 6. 12 day streak. 1240 care points. 4 milestones")
    }

    /// No em dashes anywhere in the new wording (PRODUCT-v2/v3).
    func testNoEmDashes() {
        let all = [ShiftbloomGrowth.shareText(link: link), ShiftbloomGrowth.inviteText(link: link),
                   ShiftbloomGrowth.inviteLine, ShiftbloomGrowth.welcomeLine, ShiftbloomGrowth.paywallJoinLine,
                   ShiftbloomGrowth.shareAccessibility, ShiftbloomGrowth.cardTagline]
        for s in all { XCTAssertFalse(s.contains("\u{2014}"), s) }
    }

    // MARK: - Links (part 5)

    func testNurseContentHasTheShareLink() {
        let saved = Edition.current
        defer { Edition.current = saved }
        Edition.current = .nurse
        XCTAssertEqual(ContentLibrary.bundled.links.share, link)
        XCTAssertEqual(ShiftbloomGrowth.shareLink(ContentLibrary.bundled.links), link)
        Edition.current = .general
        XCTAssertNil(ContentLibrary.bundled.links.share)
        XCTAssertEqual(ShiftbloomGrowth.shareLink(ContentLibrary.bundled.links), ShiftbloomGrowth.fallbackShareLink)
    }

    func testContentWithoutShareStillLoads() throws {
        let json = """
        {"terms": "https://example.com/t", "privacy": "https://example.com/p", "teamsEmail": "t@example.com"}
        """
        let links = try JSONDecoder().decode(ContentPack.Links.self, from: Data(json.utf8))
        XCTAssertNil(links.share)
        XCTAssertEqual(ShiftbloomGrowth.shareLink(links), ShiftbloomGrowth.fallbackShareLink)
        let withShare = try JSONDecoder().decode(ContentPack.Links.self, from: Data("""
        {"terms": "https://example.com/t", "privacy": "https://example.com/p", "teamsEmail": "t@example.com",
         "share": "https://apps.apple.com/app/id1"}
        """.utf8))
        XCTAssertEqual(ShiftbloomGrowth.shareLink(withShare), "https://apps.apple.com/app/id1")
        let notWeb = try JSONDecoder().decode(ContentPack.Links.self, from: Data("""
        {"terms": "https://example.com/t", "privacy": "https://example.com/p", "teamsEmail": "t@example.com", "share": "  "}
        """.utf8))
        XCTAssertEqual(ShiftbloomGrowth.shareLink(notWeb), ShiftbloomGrowth.fallbackShareLink)
        // Encoding leaves the key out when there is none, so general content is unchanged.
        let encoded = String(decoding: try JSONEncoder().encode(links), as: UTF8.self)
        XCTAssertFalse(encoded.contains("share"))
    }
}
