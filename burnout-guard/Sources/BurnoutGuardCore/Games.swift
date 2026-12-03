import Foundation

// Logic for the "Unwind" games (Nurse Burnout Guard). The screens live in the
// apps; the rules live here so iOS and Android behave the same. The Android
// app has the same rules in Games.kt, and both test suites check the same examples.

/// Calm match: 6 pairs on 12 cards. Two face-up cards that don't match turn back over.
public struct MatchGame: Equatable, Sendable {
    public static let pairCount = 6

    public enum Card: Equatable, Sendable {
        case faceDown, faceUp, matched
    }

    public enum FlipResult: Equatable, Sendable {
        case ignored
        case flipped
        case matched
        /// Not a pair: both cards must turn back over (call `hideMismatch()` after a pause).
        case mismatch
    }

    /// symbols[i] is the pair id (0..<6) of card i.
    public let symbols: [Int]
    public private(set) var cards: [Card]
    public private(set) var moves = 0
    private var open: [Int] = []

    /// The same seed always gives the same deck, so tests and screenshots are stable.
    public init(seed: UInt64) {
        var deck = (0..<Self.pairCount).flatMap { [$0, $0] }
        var state = seed == 0 ? 0x9E3779B97F4A7C15 : seed
        for i in stride(from: deck.count - 1, to: 0, by: -1) {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            let j = Int((state >> 33) % UInt64(i + 1))
            deck.swapAt(i, j)
        }
        symbols = deck
        cards = Array(repeating: .faceDown, count: deck.count)
    }

    public var isComplete: Bool { cards.allSatisfy { $0 == .matched } }
    /// True while two unmatched cards are showing; further taps are ignored until hideMismatch().
    public var isShowingMismatch: Bool { open.count == 2 }

    public mutating func flip(_ index: Int) -> FlipResult {
        guard cards.indices.contains(index), cards[index] == .faceDown, open.count < 2 else { return .ignored }
        cards[index] = .faceUp
        open.append(index)
        guard open.count == 2 else { return .flipped }
        moves += 1
        let (a, b) = (open[0], open[1])
        if symbols[a] == symbols[b] {
            cards[a] = .matched
            cards[b] = .matched
            open.removeAll()
            return .matched
        }
        return .mismatch
    }

    public mutating func hideMismatch() {
        guard open.count == 2 else { return }
        for i in open { cards[i] = .faceDown }
        open.removeAll()
    }
}

/// Breathing garden: hold to breathe in, let go to breathe out. A hold of at
/// least `minimumHold` seconds, released, is one breath and grows one flower.
public struct BreathGarden: Equatable, Sendable {
    public static let goal = 6
    public static let minimumHold: TimeInterval = 2

    public private(set) var flowers = 0
    private var pressedAt: TimeInterval?

    public init() {}

    public var isComplete: Bool { flowers >= Self.goal }
    public var isHolding: Bool { pressedAt != nil }

    public mutating func press(at time: TimeInterval) {
        guard !isComplete else { return }
        pressedAt = time
    }

    /// Returns true when this release completed a breath.
    @discardableResult
    public mutating func release(at time: TimeInterval) -> Bool {
        guard let start = pressedAt else { return false }
        pressedAt = nil
        guard !isComplete, time - start >= Self.minimumHold else { return false }
        flowers += 1
        return true
    }
}

/// Bubble pop: a 60-second round. Only the count matters; there is no way to lose.
public struct BubbleRound: Equatable, Sendable {
    public static let seconds: TimeInterval = 60

    public private(set) var popped = 0
    public let startedAt: TimeInterval

    public init(startedAt: TimeInterval) {
        self.startedAt = startedAt
    }

    public func remaining(at time: TimeInterval) -> TimeInterval { max(0, Self.seconds - (time - startedAt)) }
    public func isOver(at time: TimeInterval) -> Bool { remaining(at: time) == 0 }

    public mutating func pop(at time: TimeInterval) {
        guard !isOver(at: time) else { return }
        popped += 1
    }
}
