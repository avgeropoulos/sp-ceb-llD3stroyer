import XCTest
@testable import BurnoutGuardCore

/// The same examples are in the Android GamesTest.
final class GamesTests: XCTestCase {
    func testDeckIsSixPairsAndStableForASeed() {
        let a = MatchGame(seed: 42)
        XCTAssertEqual(a.symbols.count, 12)
        XCTAssertEqual(Dictionary(grouping: a.symbols, by: { $0 }).mapValues(\.count), [0: 2, 1: 2, 2: 2, 3: 2, 4: 2, 5: 2])
        XCTAssertEqual(a.symbols, MatchGame(seed: 42).symbols)
        XCTAssertEqual(a.symbols, [5, 2, 1, 1, 0, 3, 2, 4, 3, 4, 0, 5], "same deck as Android")
        XCTAssertNotEqual(a.symbols, MatchGame(seed: 7).symbols)
    }

    func testMatchRules() {
        var g = MatchGame(seed: 42)
        let first = 0
        let partner = g.symbols.indices.first { $0 != first && g.symbols[$0] == g.symbols[first] }!
        let other = g.symbols.indices.first { g.symbols[$0] != g.symbols[first] }!
        XCTAssertEqual(g.flip(first), .flipped)
        XCTAssertEqual(g.flip(first), .ignored, "same card twice")
        XCTAssertEqual(g.flip(other), .mismatch)
        XCTAssertTrue(g.isShowingMismatch)
        XCTAssertEqual(g.flip(partner), .ignored, "no third card while two are showing")
        g.hideMismatch()
        XCTAssertEqual(g.cards[first], .faceDown)
        XCTAssertEqual(g.flip(first), .flipped)
        XCTAssertEqual(g.flip(partner), .matched)
        XCTAssertEqual(g.flip(partner), .ignored, "matched cards stay")
        XCTAssertEqual(g.moves, 2)
    }

    func testPerfectGameTakesSixMoves() {
        var g = MatchGame(seed: 3)
        for pair in 0..<MatchGame.pairCount {
            let idx = g.symbols.indices.filter { g.symbols[$0] == pair }
            XCTAssertEqual(g.flip(idx[0]), .flipped)
            XCTAssertEqual(g.flip(idx[1]), .matched)
        }
        XCTAssertTrue(g.isComplete)
        XCTAssertEqual(g.moves, 6)
    }

    func testBreathGarden() {
        var garden = BreathGarden()
        garden.press(at: 0)
        XCTAssertTrue(garden.isHolding)
        XCTAssertFalse(garden.release(at: 1.5), "too short")
        XCTAssertFalse(garden.release(at: 3), "no press")
        for i in 0..<8 {
            garden.press(at: Double(i) * 10)
            garden.release(at: Double(i) * 10 + 4)
        }
        XCTAssertEqual(garden.flowers, 6, "stops at the goal")
        XCTAssertTrue(garden.isComplete)
    }

    func testBubbleRound() {
        var round = BubbleRound(startedAt: 100)
        round.pop(at: 101)
        round.pop(at: 159.9)
        round.pop(at: 160)
        XCTAssertEqual(round.popped, 2)
        XCTAssertEqual(round.remaining(at: 130), 30)
        XCTAssertTrue(round.isOver(at: 170))
    }
}
