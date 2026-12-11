import Foundation

// What VoiceOver reads for charts drawn in the app: the Trends line, the Outlook days and
// Your progress's week of care points. Plain words and whole numbers, so a chart can be
// understood without seeing it. Kept here so the wording is unit-tested.

/// The Trends chart's spoken summary and per-point values.
public enum TrendSpoken {
    /// "Day strain, last 7 days: 5 check-ins. Lowest 32, highest 61, most recent 45, out of 100."
    /// `values` are oldest first; `outOf` is the top of the scale (5 or 100).
    public static func summary(measure: String, values: [Double], windowDays: Int, outOf: Int) -> String {
        let opening = "\(measure), last \(windowDays) days"
        guard let latest = values.last, let low = values.min(), let high = values.max() else {
            return "\(opening): no check-ins yet."
        }
        let count = values.count == 1 ? "1 check-in" : "\(values.count) check-ins"
        if values.count == 1 {
            return "\(opening): \(count), \(whole(latest)) out of \(outOf)."
        }
        return "\(opening): \(count). Lowest \(whole(low)), highest \(whole(high)), most recent \(whole(latest)), out of \(outOf)."
    }

    /// One point's value: "45 out of 100".
    public static func value(_ v: Double, outOf: Int) -> String {
        "\(whole(v)) out of \(outOf)"
    }

    static func whole(_ v: Double) -> Int { Int(v.rounded()) }
}

extension OutlookDay {
    /// "Likely heavier than usual" ("Probably heavier than usual" in Shiftbloom, which never says "likely"
    /// about the user's own numbers, docs/SHIFTBLOOM-TRUST.md SB-02b), "Could be heavier than usual", or nil
    /// on an ordinary day.
    public var tagSpoken: String? { tagSpoken(nurse: Edition.current == .nurse) }

    public func tagSpoken(nurse: Bool) -> String? {
        OwnNumbersCopy.outlookTag(tag, nurse: nurse).map { $0 + " than usual" }
    }

    /// "Monday: about 45, likely between 38 and 52. Likely heavier than usual." In Shiftbloom:
    /// "Monday: about 45, between 38 and 52. Probably heavier than usual."
    public func spoken(weekday: String, nurse: Bool = Edition.current == .nurse) -> String {
        let lowEnd = TrendSpoken.whole(min(low, high))
        let highEnd = TrendSpoken.whole(max(low, high))
        let between = nurse ? "between" : "likely between"
        let line = "\(weekday): about \(TrendSpoken.whole(expected)), \(between) \(lowEnd) and \(highEnd)."
        guard let tagSpoken = tagSpoken(nurse: nurse) else { return line }
        return line + " " + tagSpoken + "."
    }
}

extension NurseProgress {
    /// Your progress's week chart as one sentence and the seven days:
    /// "Daily goal of 20 points met on 2 of 7 days. Tuesday: 25 points. ... Monday: 0 points."
    public static func weekAccessibility(_ p: CareProgress, today: DayKey) -> String {
        let days = weekDays(today: today)
        let points: [Int] = (0..<days.count).map { $0 < p.week.count ? p.week[$0] : 0 }
        let met = p.goal > 0 ? points.filter { $0 >= p.goal }.count : 0
        var parts = ["Daily goal of \(p.goal) points met on \(met) of \(days.count) days"]
        for (day, n) in zip(days, points) {
            parts.append(weekColumnAccessibility(day, points: n))
        }
        return parts.joined(separator: ". ") + "."
    }
}
