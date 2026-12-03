import Foundation

/// Something the rolling 7- and 30-day windows show. Purely descriptive.
public enum TrendPattern: Equatable, Sendable {
    case poorSleepStreak(nights: Int)
    case lowMoodWeek(days: Int)
    case risingStrain(pointsPerDay: Double)
    case decliningRecovery(downtimeDays: Int, checkIns: Int)
    case strainAboveBaseline(points: Double)
    case lowEnergyStreak(days: Int)
    /// Nurse edition: night shifts on consecutive days, ending yesterday or the day before.
    case nightShiftRun(nights: Int)
    /// Nurse edition: meal breaks missed on most recent shifts.
    case missedBreaks(missed: Int, shifts: Int)
    /// Nurse edition: shifts of 12 hours or more in the last 7 days.
    case longShiftRun(shifts: Int)
    case improving
    case steady
}

public struct WindowSummary: Equatable, Sendable {
    public let days: Int
    public let checkIns: Int
    public let averageSleep: Double?
    public let averageEnergy: Double?
    public let averageMood: Double?
    public let averageStrain: Double?
    public let downtimeDays: Int

    init(days: Int, entries: [CheckIn]) {
        self.days = days
        checkIns = entries.count
        averageSleep = TrendAnalyzer.mean(entries.map { Double($0.sleep) })
        averageEnergy = TrendAnalyzer.mean(entries.map { Double($0.energy) })
        averageMood = TrendAnalyzer.mean(entries.map { Double($0.mood) })
        averageStrain = TrendAnalyzer.mean(entries.map(\.strain))
        downtimeDays = entries.filter(\.hadDowntime).count
    }
}

public struct TrendReport: Equatable, Sendable {
    public let today: DayKey
    public let week: WindowSummary
    public let month: WindowSummary
    /// Most important first. Never empty: falls back to `.steady`.
    public let patterns: [TrendPattern]
    /// Days in a row (ending today or yesterday) with a check-in.
    public let checkInStreak: Int
}

public enum TrendAnalyzer {
    // Thresholds, kept together so they are easy to review and tune.
    static let streakLength = 3
    static let minimumWeekEntries = 5
    static let minimumBaselineEntries = 7
    static let risingSlope = 3.0          // strain points per day across the week
    static let risingFloor = 40.0         // don't call a rise "rising stress" while strain is still low
    static let baselineGap = 10.0         // week average vs. the prior 23 days
    static let lowDowntimeDays = 2
    static let downtimeRateDrop = 0.3
    static let lowMoodDays = 4
    static let nightRun = 2               // night shifts in a row
    static let missedBreaks = 2           // at least this many, and at least half of answered shifts
    static let longShifts = 3             // 12+ hour shifts in 7 days

    public static func report(checkIns: [CheckIn], today: DayKey) -> TrendReport {
        let sorted = checkIns.filter { $0.day <= today }.sorted { $0.day < $1.day }
        let week = sorted.filter { today.days(since: $0.day) < 7 }
        let month = sorted.filter { today.days(since: $0.day) < 30 }
        let baseline = month.filter { today.days(since: $0.day) >= 7 }

        var patterns: [TrendPattern] = []

        let sleepStreak = trailingStreak(sorted, today: today, where: \.isPoorSleep)
        if sleepStreak >= streakLength {
            patterns.append(.poorSleepStreak(nights: sleepStreak))
        }

        let lowMood = week.filter(\.isLowMood).count
        if lowMood >= lowMoodDays {
            patterns.append(.lowMoodWeek(days: lowMood))
        }

        let nightStreak = trailingStreak(sorted, today: today, where: { $0.shift == .night })
        if nightStreak >= nightRun {
            patterns.append(.nightShiftRun(nights: nightStreak))
        }

        let answeredShifts = week.filter { $0.workedShift && $0.tookLunchBreak != nil }
        let missed = answeredShifts.filter { $0.tookLunchBreak == false }.count
        if missed >= missedBreaks && missed * 2 >= answeredShifts.count {
            patterns.append(.missedBreaks(missed: missed, shifts: answeredShifts.count))
        }

        let long = week.filter { $0.workedShift && $0.shiftLength == .twelvePlus }.count
        if long >= longShifts {
            patterns.append(.longShiftRun(shifts: long))
        }

        let weekSlope = week.count >= minimumWeekEntries ? slope(week, today: today) : nil
        if let weekSlope, weekSlope >= risingSlope, (week.last?.strain ?? 0) >= risingFloor {
            patterns.append(.risingStrain(pointsPerDay: weekSlope))
        }

        if week.count >= minimumWeekEntries {
            let downtime = week.filter(\.hadDowntime).count
            let weekRate = Double(downtime) / Double(week.count)
            let baselineRate = baseline.count >= minimumBaselineEntries
                ? Double(baseline.filter(\.hadDowntime).count) / Double(baseline.count)
                : nil
            let droppedFromBaseline = baselineRate.map { weekRate <= $0 - downtimeRateDrop } ?? false
            if downtime <= lowDowntimeDays || droppedFromBaseline {
                patterns.append(.decliningRecovery(downtimeDays: downtime, checkIns: week.count))
            }
        }

        if week.count >= 4, baseline.count >= minimumBaselineEntries,
           let weekAverage = mean(week.map(\.strain)), let baseAverage = mean(baseline.map(\.strain)),
           weekAverage - baseAverage >= baselineGap {
            patterns.append(.strainAboveBaseline(points: weekAverage - baseAverage))
        }

        let energyStreak = trailingStreak(sorted, today: today, where: \.isLowEnergy)
        if energyStreak >= streakLength {
            patterns.append(.lowEnergyStreak(days: energyStreak))
        }

        if patterns.isEmpty {
            if let weekSlope, weekSlope <= -risingSlope {
                patterns.append(.improving)
            } else {
                patterns.append(.steady)
            }
        }

        return TrendReport(
            today: today,
            week: WindowSummary(days: 7, entries: week),
            month: WindowSummary(days: 30, entries: month),
            patterns: patterns,
            checkInStreak: trailingStreak(sorted, today: today, where: { _ in true })
        )
    }

    /// Length of the run of consecutive calendar days, ending today or
    /// yesterday, where every check-in satisfies `condition`. A missed day
    /// ends the run.
    static func trailingStreak(_ sorted: [CheckIn], today: DayKey, where condition: (CheckIn) -> Bool) -> Int {
        guard let last = sorted.last, today.days(since: last.day) <= 1 else { return 0 }
        var count = 0
        var expected = last.day
        for entry in sorted.reversed() {
            guard entry.day == expected, condition(entry) else { break }
            count += 1
            expected = expected.adding(days: -1)
        }
        return count
    }

    /// Least-squares slope of strain against day number (points per day).
    static func slope(_ entries: [CheckIn], today: DayKey) -> Double? {
        guard entries.count >= 2 else { return nil }
        let xs = entries.map { Double(-today.days(since: $0.day)) }
        let ys = entries.map(\.strain)
        guard let meanX = mean(xs), let meanY = mean(ys) else { return nil }
        var numerator = 0.0
        var denominator = 0.0
        for (x, y) in zip(xs, ys) {
            numerator += (x - meanX) * (y - meanY)
            denominator += (x - meanX) * (x - meanX)
        }
        return denominator == 0 ? nil : numerator / denominator
    }

    static func mean(_ values: [Double]) -> Double? {
        values.isEmpty ? nil : values.reduce(0, +) / Double(values.count)
    }
}
