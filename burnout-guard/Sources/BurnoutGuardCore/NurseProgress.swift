import Foundation

// Care points, streaks with shields, levels and a growing plant (docs/NURSE-PROGRESS.md),
// Shiftbloom only, for subscribers. tools/nurse_progress_engine.py is the reference:
// `NurseProgress.dayPoints`, `levelFor` and `progress` must match
// evidence/golden/nurse_progress_cases.json exactly. The one-time backfill from data already
// stored, the decisions after an action and every line of wording are here too, so they are
// unit-tested. Events stay on the phone.

// MARK: - Events

/// What earned the points (docs/NURSE-PROGRESS.md §1).
public enum CareEventKind: String, Codable, CaseIterable, Sendable {
    case checkIn, session, unwind, goodThings, sleepPlan, hardShift, mapResult, ceLogged

    /// Points for each counted event.
    public var points: Int {
        switch self {
        case .checkIn, .session, .goodThings, .hardShift: return 10
        case .unwind, .sleepPlan, .ceLogged: return 5
        case .mapResult: return 20
        }
    }

    /// The most events of this kind counted on one day.
    public var dailyCap: Int {
        switch self {
        case .session, .unwind: return 2
        default: return 1
        }
    }

    /// The action, in plain words, for "What earns care points".
    public var earnsTitle: String {
        switch self {
        case .checkIn: return "Today's check-in"
        case .session: return "A breathing, paced breathing, muscle relaxation or body scan session"
        case .unwind: return "A finished Unwind game"
        case .goodThings: return "Three good things"
        case .sleepPlan: return "A shift sleep plan, or a shift added to My shifts"
        case .hardShift: return "After a hard shift"
        case .mapResult: return "A burnout map result"
        case .ceLogged: return "CE hours logged"
        }
    }

    /// "10 points, once a day" or "5 points, up to 2 a day".
    public var earnsDetail: String {
        dailyCap == 1 ? "\(points) points, once a day" : "\(points) points, up to \(dailyCap) a day"
    }
}

/// One action on one local date. Stored as `{date, kind}`.
public struct CareEvent: Codable, Hashable, Sendable {
    public var date: DayKey
    public var kind: CareEventKind

    public init(date: DayKey, kind: CareEventKind) {
        self.date = date
        self.kind = kind
    }
}

// MARK: - Results

/// A level: its number from 1, its name, the points it starts at and the next level's threshold.
public struct CareLevel: Equatable, Sendable {
    public var number: Int
    public var name: String
    public var floor: Int
    public var next: Int

    public init(number: Int, name: String, floor: Int, next: Int) {
        self.number = number
        self.name = name
        self.floor = floor
        self.next = next
    }
}

/// The whole progress state on one day (`progress` in the reference).
public struct CareProgress: Equatable, Sendable {
    public var total: Int
    public var today: Int
    public var goal: Int
    public var goalMet: Bool
    public var streak: Int
    public var bestStreak: Int
    public var shields: Int
    public var shieldedDays: [DayKey]
    public var atRisk: Bool
    public var level: Int
    public var levelName: String
    public var levelFloor: Int
    public var nextLevelAt: Int
    /// Points on the last 7 days, oldest first, today last.
    public var week: [Int]

    public static func empty(goal: Int = NurseProgress.defaultGoal) -> CareProgress {
        NurseProgress.progress(events: [], today: DayKey(year: 2000, month: 1, day: 1), goal: goal)
    }
}

/// What to show after an action added an event.
public struct CareReward: Equatable, Sendable {
    /// Points the action added (0 when the day's cap was already reached).
    public var points: Int
    /// Today first reached the goal, and the goal moment was not shown today yet.
    public var goalMoment: Bool
    /// A shield was earned with this action.
    public var shieldEarned: Bool
    /// The level before, when the level rose.
    public var levelUpFrom: Int?
    /// The state after the action.
    public var progress: CareProgress
    /// A quiet day (a date with a hard-shift entry, docs/SHIFTBLOOM-FIRST-WEEK.md A.1): nothing shows.
    public var quiet: Bool = false
    /// On a quiet day, the level before when the level rose: the level-up waits for a later date.
    public var heldLevelUpFrom: Int?

    /// The toast shows when points were added and the goal moment does not, and the day is not quiet.
    public var showsToast: Bool { points > 0 && !goalMoment && !quiet }
    public var levelUp: Bool { levelUpFrom != nil }
    /// Anything to show at all.
    public var isEmpty: Bool { !showsToast && !goalMoment && !levelUp }
}

// MARK: - Engine

public enum NurseProgress {
    public static let goals = [10, 20, 30, 50]
    public static let defaultGoal = 20
    public static let shieldEvery = 7
    public static let shieldMax = 2
    public static let levels = [0, 50, 150, 300, 500, 800, 1200, 1700, 2300, 3000, 4000, 5000]
    public static let levelNames = ["Seed", "Sprout", "Seedling", "Leafy", "Budding", "Blooming", "Flourishing",
                                    "Thriving", "Rooted", "Evergreen", "Grove", "Forest"]
    /// The streak reminder's time, 19:00 local.
    public static let reminderHour = 19

    /// A goal from Settings, or the default when it is not one of the choices.
    public static func validGoal(_ goal: Int) -> Int {
        goals.contains(goal) ? goal : defaultGoal
    }

    /// Points per date with the per-day caps applied (`day_points`).
    public static func dayPoints(_ events: [CareEvent]) -> [DayKey: Int] {
        var counts: [CareEvent: Int] = [:]
        var out: [DayKey: Int] = [:]
        let sorted = events.sorted { ($0.date, $0.kind.rawValue) < ($1.date, $1.kind.rawValue) }
        for e in sorted {
            let n = counts[e, default: 0]
            if n >= e.kind.dailyCap { continue }
            counts[e] = n + 1
            out[e.date, default: 0] += e.kind.points
        }
        return out
    }

    /// The level for a total (`level_for`): Forest from 5000, then "Forest 2" and up every 1000.
    public static func levelFor(_ total: Int) -> CareLevel {
        var i = 0
        while i + 1 < levels.count && total >= levels[i + 1] { i += 1 }
        if i == levels.count - 1 {
            let extra = (total - levels[i]) / 1000
            let floor = levels[i] + extra * 1000
            let name = extra == 0 ? levelNames[i] : "\(levelNames[i]) \(extra + 1)"
            return CareLevel(number: levels.count + extra, name: name, floor: floor, next: floor + 1000)
        }
        return CareLevel(number: i + 1, name: levelNames[i], floor: levels[i], next: levels[i + 1])
    }

    /// The whole progress state on `today` with the daily goal `goal` (`progress`).
    ///
    /// A day is active when it earned any points. A missed day uses a shield when one is held
    /// (the streak carries on), otherwise the streak ends. A shield is earned each time the streak
    /// reaches a multiple of 7 (at most 2 held). Today, until active, neither adds nor breaks it.
    ///
    /// Time off (docs/SHIFTBLOOM-TRUST.md, SB-10): a day inside one of `timeOff` pauses the streak. When it
    /// earned points it still counts; when it earned none it neither breaks the streak nor uses a shield.
    /// Today inside time off is never at risk. Points, the total and the level are unchanged.
    public static func progress(events: [CareEvent], today: DayKey, goal: Int,
                                timeOff: [TimeOffRange] = []) -> CareProgress {
        let pts = dayPoints(events)
        let total = pts.filter { $0.key <= today }.reduce(0) { $0 + $1.value }
        var streak = 0, best = 0, shields = 0
        var used: [DayKey] = []
        if let start = pts.keys.min() {
            let span = today.days(since: start)
            var active = Set<Int>()
            for (day, value) in pts where value > 0 { active.insert(day.days(since: start)) }
            var offset = 0
            while offset <= span {
                if active.contains(offset) {
                    streak += 1
                    best = max(best, streak)
                    if streak % shieldEvery == 0 { shields = min(shieldMax, shields + 1) }
                } else if offset < span && TimeOffRange.contains(start.adding(days: offset), in: timeOff) {
                    // Paused: no break, no shield used.
                } else if offset < span {
                    if streak > 0 && shields > 0 {
                        shields -= 1
                        used.append(start.adding(days: offset))
                    } else {
                        streak = 0
                    }
                }
                offset += 1
            }
        }
        let todayPoints = pts[today] ?? 0
        let level = levelFor(total)
        let week = (0..<7).map { pts[today.adding(days: $0 - 6)] ?? 0 }
        return CareProgress(total: total, today: todayPoints, goal: goal, goalMet: todayPoints >= goal,
                            streak: streak, bestStreak: best, shields: shields, shieldedDays: used,
                            atRisk: streak > 0 && todayPoints == 0 && !TimeOffRange.contains(today, in: timeOff), level: level.number, levelName: level.name,
                            levelFloor: level.floor, nextLevelAt: level.next, week: week)
    }

    // MARK: Storing

    /// True when one more event of this kind on that date would add no points (the cap is reached),
    /// so the phone need not keep it.
    public static func isCapped(_ event: CareEvent, in events: [CareEvent]) -> Bool {
        events.filter { $0 == event }.count >= event.kind.dailyCap
    }

    /// The one-time backfill (§1): events rebuilt from data already stored, sorted by date then kind.
    /// Check-in dates, breathing-log days (one session each), good-things dates, hard-shift dates,
    /// map result dates (in `calendar`) and CE entry dates. Unwind and sleepPlan count only from now on.
    public static func backfill(from data: StoredData, calendar: Calendar = .current) -> [CareEvent] {
        var events: [CareEvent] = []
        events += data.checkIns.map { CareEvent(date: $0.day, kind: .checkIn) }
        events += data.breathingDays.map { CareEvent(date: $0, kind: .session) }
        events += data.threeGoodThings.map { CareEvent(date: $0.date, kind: .goodThings) }
        events += data.hardShifts.map { CareEvent(date: $0.date, kind: .hardShift) }
        events += data.nurseMapResults.map { CareEvent(date: DayKey($0.date, calendar: calendar), kind: .mapResult) }
        events += data.ceEntries.map { CareEvent(date: $0.date, kind: .ceLogged) }
        return events.sorted { ($0.date, $0.kind.rawValue) < ($1.date, $1.kind.rawValue) }
    }

    /// Adds the backfill to events already recorded, leaving out a date and kind that is already there,
    /// so nothing counts twice.
    public static func merging(backfill: [CareEvent], into existing: [CareEvent]) -> [CareEvent] {
        let taken = Set(existing)
        let added = backfill.filter { !taken.contains($0) }
        return (existing + added).sorted { ($0.date, $0.kind.rawValue) < ($1.date, $1.kind.rawValue) }
    }

    // MARK: Decisions

    /// What to show after an action: compare the state before and after it.
    /// `goalMomentShownToday`: the goal moment already opened today (it shows once a day).
    /// `quiet`: today has a hard-shift entry, so the event still counts but nothing shows: no toast, no goal
    /// moment and no level-up. A level-up is kept in `heldLevelUpFrom` for a later date.
    public static func reward(before: CareProgress, after: CareProgress, goalMomentShownToday: Bool,
                              quiet: Bool = false) -> CareReward {
        let points = max(0, after.total - before.total)
        let rose: Int? = after.level > before.level ? before.level : nil
        if quiet {
            return CareReward(points: points, goalMoment: false, shieldEarned: after.shields > before.shields,
                              levelUpFrom: nil, progress: after, quiet: true, heldLevelUpFrom: rose)
        }
        let goalMoment = points > 0 && !before.goalMet && after.goalMet && !goalMomentShownToday
        return CareReward(points: points, goalMoment: goalMoment, shieldEarned: after.shields > before.shields,
                          levelUpFrom: rose, progress: after)
    }

    /// A held level-up joined with one already waiting: the lower level, so the sheet names the whole rise.
    public static func pendingLevelUp(held: Int?, waiting: Int?) -> Int? {
        switch (held, waiting) {
        case let (a?, b?): return min(a, b)
        case let (a?, nil): return a
        case let (nil, b?): return b
        default: return nil
        }
    }

    /// The level-up held back on a quiet day, to show now: only on a later date than the one it was held on,
    /// not on another quiet day, and only while the level is still above the one it rose from.
    public static func pendingLevelUpReward(from: Int?, heldOn: DayKey?, today: DayKey, quietToday: Bool,
                                            progress: CareProgress) -> CareReward? {
        guard let from, let heldOn, heldOn < today, !quietToday, progress.level > from else { return nil }
        return CareReward(points: 0, goalMoment: false, shieldEarned: false, levelUpFrom: from, progress: progress)
    }

    /// The evening reminder is due today: a streak to keep and no points yet today.
    public static func reminderDue(_ p: CareProgress) -> Bool {
        p.streak > 0 && p.today == 0
    }

    /// The newest day a shield was used, when it is later than the last one already shown.
    public static func newShieldUsed(_ p: CareProgress, shownThrough: DayKey?) -> DayKey? {
        guard let newest = p.shieldedDays.max() else { return nil }
        if let shownThrough, newest <= shownThrough { return nil }
        return newest
    }

    // MARK: - Wording

    public static let progressTitle = "Your progress"
    public static let goalSettingTitle = "Daily care goal"
    public static let goalSettingHelp = "Small is fine. A check-in and one breath count."
    public static let reminderSwitch = "Streak reminder"
    public static let atRiskLine = "Any small step today keeps your streak."
    public static let goalMetTitle = "Daily goal met!"
    public static let shieldEarnedLine = "You earned a shield. It protects your streak on a day you can't make it."
    public static let keepGoing = "Keep going"
    public static let reminderBody = "A one-minute check-in or a few slow breaths is enough."
    public static let paywallBenefit = "Care points, streaks and a plant that grows as you look after yourself"
    public static let earnsTitle = "What earns care points"
    public static let totalLabel = "Total care points"
    public static let streakLabel = "Streak"
    public static let bestStreakLabel = "Best streak"
    public static let shieldsLabel = "Shields"
    public static let weekTitle = "This week"
    public static let milestonesLink = "Milestones"
    public static let shieldsHelp = "You earn a shield every 7 days in a row, and hold up to 2. A missed day uses one, so your streak keeps going."
    /// The source line under "What earns care points": game elements in health apps (Nishi 2024).
    public static let evidenceID = "gamified-health-apps"
    public static let earnsFooter = "Rest counts too. There are no points for opening the app."

    /// "120 of 200 to Budding": the points into this level, of the level's width, and the next name.
    public static func barLine(_ p: CareProgress) -> String {
        "\(p.total - p.levelFloor) of \(p.nextLevelAt - p.levelFloor) to \(levelFor(p.nextLevelAt).name)"
    }

    /// From the level's floor (0) to the next level (1).
    public static func barFraction(_ p: CareProgress) -> Double {
        let width = p.nextLevelAt - p.levelFloor
        guard width > 0 else { return 0 }
        return min(1, max(0, Double(p.total - p.levelFloor) / Double(width)))
    }

    /// "{today}/{goal}" in the ring's centre.
    public static func ringText(_ p: CareProgress) -> String { "\(p.today)/\(p.goal)" }

    /// Today's points out of the goal, at most 1.
    public static func ringFraction(_ p: CareProgress) -> Double {
        guard p.goal > 0 else { return 0 }
        return min(1, Double(p.today) / Double(p.goal))
    }

    /// "{streak} day streak", or "Start a streak today" at 0.
    public static func streakText(_ streak: Int) -> String {
        streak == 0 ? "Start a streak today" : "\(streak) day streak"
    }

    /// "1 shield", "2 shields". Left out of the strip at 0.
    public static func shieldsText(_ n: Int) -> String {
        n == 1 ? "1 shield" : "\(n) shields"
    }

    /// The strip's level line for VoiceOver, and the ring's.
    public static func ringAccessibility(_ p: CareProgress) -> String {
        p.goalMet ? "Daily goal met: \(p.today) of \(p.goal) care points today"
            : "Daily goal: \(p.today) of \(p.goal) care points today"
    }

    /// One summary for the whole strip.
    public static func stripAccessibility(_ p: CareProgress) -> String {
        var parts = [plantLabel(p), barLine(p), ringAccessibility(p), streakText(p.streak)]
        if p.shields > 0 { parts.append(shieldsText(p.shields)) }
        if p.atRisk { parts.append(atRiskLine) }
        return parts.joined(separator: ". ")
    }

    /// "+10 care points".
    public static func toastText(_ points: Int) -> String { "+\(points) care points" }

    /// The goal moment's lines: "Daily goal met!", "{streak} day streak" and, when a shield was earned, its line.
    public static func goalMomentLines(_ reward: CareReward) -> [String] {
        var lines = [goalMetTitle, "\(reward.progress.streak) day streak"]
        if reward.shieldEarned { lines.append(shieldEarnedLine) }
        return lines
    }

    /// "You grew to {name}!"
    public static func levelUpTitle(_ name: String) -> String { "You grew to \(name)!" }

    /// The level-up sheet's line, by level (Forest and up share one).
    public static func levelUpLine(_ level: Int) -> String {
        switch level {
        case ...2: return "Small steps add up."
        case 3: return "You keep showing up for yourself."
        case 4: return "This is becoming a habit."
        case 5: return "Something good is starting."
        case 6: return "Look at you bloom."
        case 7: return "Steady care, real growth."
        case 8: return "You make looking after yourself look easy."
        case 9: return "Deep roots carry you through hard weeks."
        case 10: return "Through every season."
        case 11: return "You've grown a whole grove."
        default: return "A forest of good days."
        }
    }

    /// "A shield kept your streak going on {weekday}. Rest matters too."
    public static func shieldUsedText(_ day: DayKey) -> String {
        "A shield kept your streak going on \(weekdayName(day)). Rest matters too."
    }

    /// "Keep your {n} day streak going"
    public static func reminderTitle(_ streak: Int) -> String { "Keep your \(streak) day streak going" }

    /// "Your plant: {name}, stage {n}". Plant levels are called stages; burnout keeps "Level".
    public static func plantLabel(name: String, level: Int) -> String { "Your plant: \(name), stage \(level)" }

    public static func plantLabel(_ p: CareProgress) -> String { plantLabel(name: p.levelName, level: p.level) }

    /// "1 day", "12 days" on Your progress.
    public static func daysText(_ n: Int) -> String { n == 1 ? "1 day" : "\(n) days" }

    /// "1 of 2" shields held, on Your progress.
    public static func shieldsHeldText(_ n: Int) -> String { "\(n) of \(shieldMax)" }

    /// "Stage 4: Leafy" on Your progress.
    public static func levelLine(_ p: CareProgress) -> String { "Stage \(p.level): \(p.levelName)" }

    /// The small caption under the goal ring on Today's strip.
    public static let ringCaption = "Today"

    private static let weekdayNames = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]

    public static func weekdayName(_ day: DayKey) -> String { weekdayNames[day.weekdayIndex] }

    /// "M", "T", ... for the week's columns.
    public static func weekdayLetter(_ day: DayKey) -> String { String(weekdayNames[day.weekdayIndex].prefix(1)) }

    /// The 7 days of `week`, oldest first.
    public static func weekDays(today: DayKey) -> [DayKey] {
        (0..<7).map { today.adding(days: $0 - 6) }
    }

    /// "Monday: 20 points" for a week column.
    public static func weekColumnAccessibility(_ day: DayKey, points: Int) -> String {
        "\(weekdayName(day)): \(points) points"
    }
}

// MARK: - Time off (docs/SHIFTBLOOM-TRUST.md, SB-10)

/// An inclusive range of days off. Past ranges are kept so the streak stays right.
public struct TimeOffRange: Codable, Equatable, Hashable, Sendable {
    public var start: DayKey
    public var end: DayKey

    public init(start: DayKey, end: DayKey) {
        self.start = min(start, end)
        self.end = max(start, end)
    }

    public func contains(_ day: DayKey) -> Bool { start <= day && day <= end }

    public static func contains(_ day: DayKey, in ranges: [TimeOffRange]) -> Bool {
        ranges.contains { $0.contains(day) }
    }

    /// The range `day` falls in, if any.
    public static func current(_ day: DayKey, in ranges: [TimeOffRange]) -> TimeOffRange? {
        ranges.last { $0.contains(day) }
    }

    /// Saves `range`, replacing any range that overlaps it, sorted by start. Days before `today` that an
    /// overlapping range covered stay time off (and so do any it covered before `range` starts), so moving
    /// "From" on an ongoing range never changes the streak's past.
    public static func saving(_ range: TimeOffRange, in ranges: [TimeOffRange], today: DayKey) -> [TimeOffRange] {
        let others = ranges.filter { $0.end < range.start || $0.start > range.end }
        let keepUntil: DayKey = min(range.start, today).adding(days: -1)
        let pastParts: [TimeOffRange] = ranges.compactMap { r in
            guard !others.contains(r), r.start <= keepUntil else { return nil }
            return TimeOffRange(start: r.start, end: min(r.end, keepUntil))
        }
        return (others + pastParts + [range]).sorted { $0.start < $1.start }
    }

    /// "End time off now": the range covering `today` ends yesterday (or goes when it started today).
    /// Past ranges stay as they were.
    public static func ending(on today: DayKey, in ranges: [TimeOffRange]) -> [TimeOffRange] {
        ranges.compactMap { r in
            guard r.contains(today) else { return r }
            guard r.start < today else { return nil }
            return TimeOffRange(start: r.start, end: today.adding(days: -1))
        }
    }
}
