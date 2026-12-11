import Foundation

// The nurse app's layout: five sections, the "Where you are" card and the square map's
// quadrant labels (docs/NURSE-NAV.md). Shiftbloom only. Wording only; the
// numbers come from the burnout map (NurseMap.swift) and Week in review (WeekReview.swift).

public enum NurseLayout {
    // MARK: - Today

    /// Shiftbloom's Today header at any hour: a nurse may be starting a night shift at 19:00 or waking at
    /// 15:00, so a time-of-day greeting is often wrong (docs/SHIFTBLOOM-TRUST.md SB-06a).
    public static let nurseGreeting = "Hello"

    /// Burnout Guard only. "Good morning" from 5:00 to 11:59, "Good afternoon" from 12:00 to 16:59,
    /// otherwise "Good evening".
    public static func greeting(hour: Int) -> String {
        switch hour {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        default: return "Good evening"
        }
    }

    public static let nextStepEyebrow = "Your next step"
    public static let findOutTitle = "Find out where you stand"
    public static let findOutLine = "About a minute, then a plan made for you."
    public static let planIntroLine = "About a minute: a few questions about your work and how you've been feeling. You'll get a plan made for you."

    // MARK: - Where you are: meter 1, "How you feel"

    /// The segment of the "How you feel" meter that a score falls in, by score alone
    /// (0 to 35 Steady, 35 to 50 Watch, 50 to 75 Strained, 75 to 100 Heavy).
    public static func feelSegment(score: Double) -> NurseMapLevel {
        if score < 35 { return .steady }
        if score < 50 { return .watch }
        if score < 75 { return .strained }
        return .heavy
    }

    /// Each segment's share of the meter's width, in order (0.35, 0.15, 0.25, 0.25).
    public static func segmentShare(_ level: NurseMapLevel) -> Double {
        let band: ClosedRange<Double> = level.scoreBand
        return (band.upperBound - band.lowerBound) / 100
    }

    /// "62 of 100", the label above the marker.
    public static func scoreLabel(_ score: Double) -> String {
        "\(NurseMap.whole(score)) of 100"
    }

    /// Where a 0 to 100 value sits along a meter, as a fraction from 0 to 1.
    public static func meterFraction(_ value: Double) -> Double {
        min(max(value / 100, 0), 1)
    }

    // MARK: - Where you are: meter 2, "Your work load"

    /// round(percentile), kept within 0 to 100.
    public static func workLoadPercent(_ percentile: Double) -> Int {
        min(max(NurseMap.whole(percentile), 0), 100)
    }

    /// "Heavier than 62 of 100 US nurses" from 50 up, otherwise "Lighter than 70 of 100 US nurses".
    public static func workLoadText(percentile: Double) -> String {
        let pct: Int = workLoadPercent(percentile)
        if pct >= 50 {
            return "Heavier than \(pct) of 100 US nurses"
        }
        return "Lighter than \(100 - pct) of 100 US nurses"
    }

    // MARK: - Where you are: takeaway and summary

    /// One bold sentence from the level and the work-load percentile.
    public static func takeaway(level: NurseMapLevel, percentile: Double) -> String {
        let heavier: Bool = workLoadPercent(percentile) >= 50
        let feelingIt: Bool = level >= .strained
        switch (feelingIt, heavier) {
        case (false, false): return "Lighter load, and you're coping well. Keep your small habits."
        case (false, true): return "Heavy load, but you're coping for now. Protect your recovery."
        case (true, false): return "You're feeling it, even with a lighter load. Recovery comes first."
        case (true, true): return "Heavy load, and you're feeling it. Your plan starts with the biggest wins."
        }
    }

    /// The card's single VoiceOver summary.
    public static func whereYouAreSummary(score: Double, level: NurseMapLevel, percentile: Double) -> String {
        let segment: String = feelSegment(score: score).name
        let load: String = workLoadText(percentile: percentile)
        let sentence: String = takeaway(level: level, percentile: percentile)
        return "How you feel: \(scoreLabel(score)), \(segment). Your work load: \(load). \(sentence)"
    }

    /// "Level 3: Strained", the chip on the card.
    public static func levelChip(_ level: NurseMapLevel) -> String {
        "Level \(level.rawValue): \(level.name)"
    }

    // MARK: - Where you could be (My plan)

    /// "If nothing changes: about 62. With your plan: about 48 by Feb 27."
    public static func whereYouCouldBeLine(_ p: NurseMapProjection, date: String) -> String {
        let s0: Int = NurseMap.whole(p.startScore)
        let plan12: Int = NurseMap.whole(p.scenario(.plan)?.endScore ?? p.startScore)
        return "If nothing changes: about \(s0). With your plan: about \(plan12) by \(date)."
    }

    // MARK: - The square map

    /// The four corners of the full map, split across by the US median line.
    public enum Quadrant: CaseIterable, Sendable {
        case topLeft, topRight, bottomLeft, bottomRight

        public var label: String {
            switch self {
            case .topLeft: return "Lighter load, feeling it"
            case .topRight: return "Heavier load, feeling it"
            case .bottomLeft: return "Lighter load, feeling OK"
            case .bottomRight: return "Heavier load, feeling OK"
            }
        }

        public var isTop: Bool { self == .topLeft || self == .topRight }
        public var isRight: Bool { self == .topRight || self == .bottomRight }
    }

    public static let mapUpTitle = "How burned out you feel"
    public static let mapAcrossTitle = "Your work load compared with US nurses"
    public static let mapAcrossSubtitle = "Out of 100 US nurses, how many have a lighter work load than yours"
    /// The across axis is the percentile (0 to 100), the same number as the work-load meter.
    /// The US median line sits at 50 and the shaded "top 25%" strip runs from 75 to 100.
    public static let mapMedianX: Double = 50
    public static let mapTopQuarterX: Double = 75
    /// Tick values across, written without percent signs.
    public static let mapAcrossTicks: [Double] = [0, 25, 50, 75, 100]
    /// The plot's largest side, in points.
    public static let mapMaxSide: Double = 420

    /// The plot's side: the available width, but never more than 420.
    public static func mapSide(availableWidth: Double) -> Double {
        max(min(availableWidth, mapMaxSide), 0)
    }

    // MARK: - Sleep: "Your shifts lately"

    /// The last 7 days' shift counts, the same as Week in review.
    public struct ShiftsLately: Equatable, Sendable {
        public let shiftsWorked: Int
        public let nightShifts: Int
        public let longShifts: Int
        public let mealBreaks: Int
        public let mealAnswered: Int

        /// The card's rows. The meal break row is left out when no shift answered it.
        public var rows: [String] {
            var list: [String] = [
                "Shifts worked: \(shiftsWorked)",
                "Night shifts: \(nightShifts)",
                "12 hours or more: \(longShifts)"
            ]
            if mealAnswered > 0 {
                list.append("Meal breaks: \(mealBreaks) of \(mealAnswered) shifts")
            }
            return list
        }
    }

    public static let shiftsLatelyTitle = "Your shifts lately"

    /// nil when no check-in in the last 7 days (today and the 6 before) answered the shift question.
    public static func shiftsLately(checkIns: [CheckIn], today: DayKey) -> ShiftsLately? {
        let recent: [CheckIn] = checkIns.filter { (0...6).contains(today.days(since: $0.day)) }
        guard recent.contains(where: { $0.shift != nil }) else { return nil }
        let review: WeekReview = WeekReview.make(checkIns: checkIns, today: today)
        return ShiftsLately(shiftsWorked: review.shiftsWorked, nightShifts: review.nightShifts,
                            longShifts: review.longShifts, mealBreaks: review.lunchBreakDays,
                            mealAnswered: review.lunchAnswered)
    }
}
