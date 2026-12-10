import Foundation

// Shiftbloom's growth features (docs/SHIFTBLOOM-GROWTH.md), nurse app only: when to ask for a
// store review, where the review dates are kept, the share card's wording and the invite text.
// Nothing here holds health data: the share card shows only the level, the streak, care points
// and the number of milestones, never a burnout score, a map position, a mood, a sleep answer,
// a hard shift, pay or shift times.

// MARK: - Asking for a store review (part 1)

/// The happy moment the review prompt may follow.
public enum ReviewMoment: String, Codable, CaseIterable, Sendable {
    /// The goal moment was dismissed.
    case goalMet
    /// "Keep going" was tapped on the level-up sheet.
    case levelUp
    /// The New milestone row was tapped.
    case milestone
}

/// What the review policy looks at.
public struct ReviewState: Equatable, Sendable {
    public var firstOpen: DayKey
    /// The dates of earlier asks.
    public var asks: [DayKey]
    /// The date of the last hard-shift entry, or nil.
    public var lastHardShift: DayKey?
    /// Today's mood answer from 1 to 5, or nil before today's check-in.
    public var todayMood: Int?
    /// The current care points streak.
    public var streak: Int

    public init(firstOpen: DayKey, asks: [DayKey] = [], lastHardShift: DayKey? = nil, todayMood: Int? = nil, streak: Int) {
        self.firstOpen = firstOpen
        self.asks = asks
        self.lastHardShift = lastHardShift
        self.todayMood = todayMood
        self.streak = streak
    }
}

public enum ReviewPolicy {
    public static let minDaysSinceFirstOpen = 3
    public static let minStreak = 3
    public static let daysBetweenAsks = 60
    public static let maxAsksPerYear = 3

    /// True only when every rule holds: at least 3 days since the first open, a streak of 3 or more,
    /// no ask in the last 60 days, fewer than 3 asks in the last 365 days, no hard-shift entry today
    /// or yesterday, and today's mood (when answered) is not 1 or 2. The moment does not change the rules.
    public static func shouldAsk(_ state: ReviewState, moment: ReviewMoment, today: DayKey) -> Bool {
        guard today.days(since: state.firstOpen) >= minDaysSinceFirstOpen else { return false }
        guard state.streak >= minStreak else { return false }
        let ages: [Int] = state.asks.map { today.days(since: $0) }
        guard !ages.contains(where: { $0 < daysBetweenAsks }) else { return false }
        guard ages.filter({ $0 < 365 }).count < maxAsksPerYear else { return false }
        if let hard = state.lastHardShift, today.days(since: hard) <= 1 { return false }
        if let mood = state.todayMood, mood <= 2 { return false }
        return true
    }
}

/// The first open and the ask dates. Kept on the phone in a file of their own, so they are never in
/// Export (they hold no health data). Delete clears them.
public struct ReviewRecord: Codable, Equatable, Sendable {
    public var firstOpen: DayKey?
    public var asks: [DayKey]

    public init(firstOpen: DayKey? = nil, asks: [DayKey] = []) {
        self.firstOpen = firstOpen
        self.asks = asks
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        firstOpen = try c.decodeIfPresent(DayKey.self, forKey: .firstOpen)
        asks = try c.decodeIfPresent([DayKey].self, forKey: .asks) ?? []
    }
}

public final class ReviewStore {
    public let fileURL: URL
    public private(set) var record = ReviewRecord()

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    /// Application Support/BurnoutGuard/review.json, next to the check-ins but not part of them.
    public static func defaultFileURL() throws -> URL {
        let support = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                  appropriateFor: nil, create: true)
        return support.appendingPathComponent("BurnoutGuard", isDirectory: true)
            .appendingPathComponent("review.json")
    }

    public func load() throws {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            record = ReviewRecord()
            return
        }
        record = try JSONDecoder().decode(ReviewRecord.self, from: Data(contentsOf: fileURL))
    }

    /// Records the first open once. Later calls change nothing.
    public func noteFirstOpen(_ day: DayKey) throws {
        guard record.firstOpen == nil else { return }
        var next = record
        next.firstOpen = day
        try persist(next)
    }

    /// Records an ask, keeping only the asks of the last 365 days.
    public func recordAsk(on day: DayKey) throws {
        var next = record
        next.asks = (next.asks + [day]).filter { day.days(since: $0) < 365 }.sorted()
        try persist(next)
    }

    /// The policy's state for today, with the first open as today when it was never recorded.
    public func state(today: DayKey, lastHardShift: DayKey?, todayMood: Int?, streak: Int) -> ReviewState {
        ReviewState(firstOpen: record.firstOpen ?? today, asks: record.asks, lastHardShift: lastHardShift,
                    todayMood: todayMood, streak: streak)
    }

    /// Delete all my data: the first open and the asks go too.
    public func deleteAll() throws {
        if FileManager.default.fileExists(atPath: fileURL.path) {
            try FileManager.default.removeItem(at: fileURL)
        }
        record = ReviewRecord()
    }

    private func persist(_ next: ReviewRecord) throws {
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(next)
        #if os(iOS)
        try data.write(to: fileURL, options: [.atomic, .completeFileProtection])
        #else
        try data.write(to: fileURL, options: [.atomic])
        #endif
        #if canImport(Darwin)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var url = fileURL
        try? url.setResourceValues(values)
        #endif
        record = next
    }
}

// MARK: - Share card, invite and first impression (parts 2 to 4)

/// One rounded chip on the share card.
public struct ShareCardChip: Equatable, Sendable {
    public enum Kind: String, Equatable, Sendable {
        case streak, points, milestones
    }

    public var kind: Kind
    public var text: String

    public init(kind: Kind, text: String) {
        self.kind = kind
        self.text = text
    }
}

public enum ShiftbloomGrowth {
    public static let appName = "Shiftbloom"
    /// Where share cards and invites link when the content file has no share link.
    public static let fallbackShareLink = "https://avgeropoulos.github.io/sp-ceb-llD3stroyer/nurse.html"

    // Share your progress
    public static let shareProgressButton = "Share my progress"
    public static let shareButton = "Share"
    public static let shareAccessibility = "Share my progress as an image"
    public static let cardWordmark = "Shiftbloom"
    public static let cardTagline = "Burnout care for nurses"
    /// The card's size in points, rendered at 1x.
    public static let cardWidth = 1080.0
    public static let cardHeight = 1350.0
    public static let cardCornerRadius = 64.0
    public static let cardPlantHeight = 520.0
    public static let cardFileName = "Shiftbloom-progress.png"

    // Invite a nurse friend
    public static let inviteTitle = "Invite a nurse friend"
    public static let inviteLine = "Know someone running on empty? Send them Shiftbloom."

    // First impression
    public static let welcomeTitle = "Welcome to Shiftbloom"
    public static let welcomeLine = "Burnout care for nurses, built around every shift."
    public static let paywallJoinLine = "Join nurses who are planning rest around every shift."

    /// The content file's share link when it is a web link, otherwise the website page.
    public static func shareLink(_ links: ContentPack.Links) -> String {
        if let share = links.share?.trimmingCharacters(in: .whitespacesAndNewlines), share.hasPrefix("https://") {
            return share
        }
        return fallbackShareLink
    }

    /// "Growing with Shiftbloom {link}"
    public static func shareText(link: String) -> String {
        "Growing with Shiftbloom \(link)"
    }

    /// The invite's message.
    public static func inviteText(link: String) -> String {
        "I've been using Shiftbloom to plan sleep around my shifts and keep burnout in check. Thought you might like it: \(link)"
    }

    /// "Stage {n}" under the plant stage name (plant levels are called stages).
    public static func cardLevelLine(_ level: Int) -> String { "Stage \(level)" }

    /// Up to 3 chips: "{streak} day streak" (while there is a streak), "{total} care points", and
    /// "{milestones} milestones" only with 1 or more ("1 milestone" for one).
    public static func cardChips(streak: Int, total: Int, milestones: Int) -> [ShareCardChip] {
        var chips: [ShareCardChip] = []
        if streak > 0 { chips.append(ShareCardChip(kind: .streak, text: "\(streak) day streak")) }
        chips.append(ShareCardChip(kind: .points, text: "\(total) care points"))
        if milestones > 0 {
            chips.append(ShareCardChip(kind: .milestones, text: milestones == 1 ? "1 milestone" : "\(milestones) milestones"))
        }
        return chips
    }

    /// The card's description for VoiceOver and the share preview: the level and the chips.
    public static func cardSummary(levelName: String, level: Int, chips: [ShareCardChip]) -> String {
        ([levelName, cardLevelLine(level)] + chips.map(\.text)).joined(separator: ". ")
    }
}
