import Foundation

/// The Sunday "week in review": the last 7 days (today and the 6 before)
/// compared with the 7 days before that. The Android app has the same rules in
/// WeekReview.kt; both test suites check the same examples.
public struct WeekReview: Equatable, Sendable {
    public enum Headline: Sendable { case noCheckIns, firstWeek, lighter, similar, heavier }
    /// One suggestion for next week.
    public enum Focus: Sendable { case checkIn, downtime, sleep, lunch, keepGoing }

    public let firstDay: DayKey
    public let lastDay: DayKey
    public let checkIns: Int
    public let averageStrain: Double?
    public let previousAverageStrain: Double?
    public let averageSleep: Double?
    public let averageEnergy: Double?
    public let averageMood: Double?
    public let downtimeDays: Int
    public let lunchAnswered: Int
    public let lunchBreakDays: Int
    public let breathingSessions: Int
    /// Nurse edition: shifts worked this week, and how many were nights or 12+ hours.
    public let shiftsWorked: Int
    public let nightShifts: Int
    public let longShifts: Int
    public let stayedLateShifts: Int
    /// Only when there are at least 2 check-ins and they differ. Ties go to the earlier day.
    public let lightestDay: DayKey?
    public let heaviestDay: DayKey?
    public let headline: Headline
    public let focus: Focus

    public static func make(checkIns: [CheckIn], breathingDays: [DayKey] = [], today: DayKey) -> WeekReview {
        let sorted = checkIns.sorted { $0.day < $1.day }
        let this = sorted.filter { (0...6).contains(today.days(since: $0.day)) }
        let last = sorted.filter { (7...13).contains(today.days(since: $0.day)) }
        func mean(_ xs: [Double]) -> Double? { xs.isEmpty ? nil : xs.reduce(0, +) / Double(xs.count) }

        let strain = mean(this.map(\.strain))
        let previous = mean(last.map(\.strain))
        let headline: Headline
        if this.isEmpty {
            headline = .noCheckIns
        } else if let strain, let previous {
            let change = strain - previous
            headline = change <= -5 ? .lighter : (change >= 5 ? .heavier : .similar)
        } else {
            headline = .firstWeek
        }

        var lightest: DayKey?
        var heaviest: DayKey?
        if this.count >= 2, let lo = this.map(\.strain).min(), let hi = this.map(\.strain).max(), hi > lo {
            lightest = this.first { $0.strain == lo }?.day
            heaviest = this.first { $0.strain == hi }?.day
        }

        let downtime = this.filter(\.hadDowntime).count
        let lunchAnswered = this.filter { $0.tookLunchBreak != nil }.count
        let lunchDays = this.filter { $0.tookLunchBreak == true }.count
        let sleep = mean(this.map { Double($0.sleep) })
        let focus: Focus
        if this.isEmpty {
            focus = .checkIn
        } else if downtime * 2 < this.count {
            focus = .downtime
        } else if let sleep, sleep < 3 {
            focus = .sleep
        } else if lunchAnswered >= 3 && lunchDays * 2 < lunchAnswered {
            focus = .lunch
        } else {
            focus = .keepGoing
        }

        return WeekReview(
            firstDay: today.adding(days: -6), lastDay: today,
            checkIns: this.count,
            averageStrain: strain, previousAverageStrain: previous,
            averageSleep: sleep,
            averageEnergy: mean(this.map { Double($0.energy) }),
            averageMood: mean(this.map { Double($0.mood) }),
            downtimeDays: downtime, lunchAnswered: lunchAnswered, lunchBreakDays: lunchDays,
            breathingSessions: Set(breathingDays).filter { (0...6).contains(today.days(since: $0)) }.count,
            shiftsWorked: this.filter(\.workedShift).count,
            nightShifts: this.filter { $0.shift == .night }.count,
            longShifts: this.filter { $0.workedShift && $0.shiftLength == .twelvePlus }.count,
            stayedLateShifts: this.filter { $0.workedShift && $0.stayedLate == true }.count,
            lightestDay: lightest, heaviestDay: heaviest,
            headline: headline, focus: focus
        )
    }
}
