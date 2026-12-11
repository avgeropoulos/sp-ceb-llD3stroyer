import Foundation

// Your month (docs/NURSE-MONTH.md part 1), Shiftbloom only.
// A recap of the calendar month so far, from data already on the phone.

public struct MonthRecap: Equatable, Sendable {
    public struct Row: Equatable, Sendable {
        public let label: String
        public let value: String

        public init(_ label: String, _ value: String) {
            self.label = label
            self.value = value
        }
    }

    /// "December".
    public let monthName: String
    /// The bold sentence above the rows, or the "check in a few more days" line when `isEarly`.
    public let headline: String
    public let rows: [Row]
    /// Fewer than 3 check-ins in the window: only the check-ins row, and `headline` is the plain line below it.
    public let isEarly: Bool

    public static let title = "Your month"
    public static let earlyLine = "Check in a few more days to see your month take shape."
    /// The check-in's 0 to 100 score is the "day strain" (docs/SHIFTBLOOM-TRUST.md SB-02b).
    public static let dayStrainLabel = "Average day strain"
    public static let mapLabel = "Burnout map score"
    static let minimumCheckIns = 3
    static let maxRows = 7
    static let strainGap = 2
    static let mapDrop = 5
    static let habitDays = 20
    static let goodThingsMany = 10

    static let monthNames = ["January", "February", "March", "April", "May", "June", "July",
                             "August", "September", "October", "November", "December"]

    /// One summary for VoiceOver: the headline, then each row.
    public var accessibilitySummary: String {
        let parts = [Self.title + ", " + monthName + "."]
            + (isEarly ? [] : [headline])
            + rows.map { "\($0.label): \($0.value)." }
            + (isEarly ? [headline] : [])
        return parts.joined(separator: " ")
    }

    /// The recap for the month containing `today`, from the 1st to today, against the whole previous month.
    /// - Parameters:
    ///   - sessions: the breathing log, one day per day with a finished session (breathing, paced breathing,
    ///     muscle relaxation or body scan). Each day counts once.
    ///   - hardShifts: the dates of saved After a hard shift entries (docs/NURSE-TOOLS.md part 3).
    ///   - calendar: turns map result dates into days.
    public static func make(today: DayKey, checkIns: [CheckIn], goodThings: [GoodThingsEntry],
                            sessions: [DayKey], mapResults: [NurseMapResult], hardShifts: [DayKey] = [],
                            calendar: Calendar = .current) -> MonthRecap {
        let monthName = monthNames[min(max(today.month, 1), 12) - 1]
        let previous = previousMonth(of: today)
        func inWindow(_ day: DayKey) -> Bool { day.year == today.year && day.month == today.month && day <= today }

        let month = checkIns.filter { inWindow($0.day) }
        let last = checkIns.filter { $0.day.year == previous.year && $0.day.month == previous.month }
        let n = Set(month.map(\.day)).count
        let d = today.day
        let checkInRow = Row("Check-ins", "\(n) of \(d) \(d == 1 ? "day" : "days")")

        guard n >= minimumCheckIns else {
            return MonthRecap(monthName: monthName, headline: earlyLine, rows: [checkInRow], isEarly: true)
        }

        var rows = [checkInRow]

        // Strain: the same per-check-in score as Trends (CheckIn.strain).
        let strain = TrendAnalyzer.mean(month.map(\.strain)) ?? 0
        let lastStrain = TrendAnalyzer.mean(last.map(\.strain))
        let change = lastStrain.map { strain - $0 }
        rows.append(Row(dayStrainLabel, strainValue(strain, change: change)))

        let shifts = month.filter(\.workedShift)
        if !shifts.isEmpty {
            let nights = shifts.filter { $0.shift == .night }.count
            let long = shifts.filter { $0.shiftLength == .twelvePlus }.count
            rows.append(Row("Shifts", shiftsValue(shifts: shifts.count, nights: nights, long: long)))
        }

        let answered = shifts.filter { $0.tookLunchBreak != nil }
        if !answered.isEmpty {
            let breaks = answered.filter { $0.tookLunchBreak == true }.count
            rows.append(Row("Meal breaks", "\(breaks) of \(answered.count) \(answered.count == 1 ? "shift" : "shifts")"))
        }

        let good = goodThings.filter { inWindow($0.date) }.reduce(0) { $0 + $1.items.count }
        if good >= 1 { rows.append(Row("Three good things", "\(good) noted")) }

        let hard = hardShifts.filter(inWindow).count
        if hard >= 1 { rows.append(Row("Hard shifts", "\(hard)")) }

        let recovery = Set(sessions.filter(inWindow)).count
        if recovery >= 1 { rows.append(Row("Recovery sessions", "\(recovery)")) }

        let maps = mapResults
            .filter { inWindow(DayKey($0.date, calendar: calendar)) }
            .sorted { $0.date < $1.date }
        var mapFall = 0
        if maps.count >= 2, let first = maps.first, let latest = maps.last {
            let a = NurseMap.whole(first.cbiScore)
            let b = NurseMap.whole(latest.cbiScore)
            mapFall = a - b
            rows.append(Row(mapLabel, "\(a) to \(b)"))
        }

        let headline: String
        if mapFall >= mapDrop {
            headline = "Your map score came down \(mapFall) points this month."
        } else if let change, change < 0, whole(-change) >= strainGap {
            headline = "A lighter month than the last one."
        } else if n >= habitDays {
            headline = "You checked in on \(n) days this month. That's a strong habit."
        } else if good >= goodThingsMany {
            headline = "\(good) good things noted this month."
        } else {
            headline = "Here's your month so far."
        }

        return MonthRecap(monthName: monthName, headline: headline, rows: Array(rows.prefix(maxRows)), isEarly: false)
    }

    /// "41, down 3 from last month (lighter)", "41, up 3 from last month (tougher)",
    /// "41, about the same as last month", or "41" with no last month.
    static func strainValue(_ strain: Double, change: Double?) -> String {
        let a = "\(whole(strain))"
        guard let change else { return a }
        let x = whole(abs(change))
        if x < strainGap { return a + ", about the same as last month" }
        return a + (change < 0 ? ", down \(x) from last month (lighter)" : ", up \(x) from last month (tougher)")
    }

    /// "12 shifts: 4 nights, 3 of them 12 hours or longer", with "1 shift" and "1 night" for one.
    static func shiftsValue(shifts: Int, nights: Int, long: Int) -> String {
        let s: String = shifts == 1 ? "1 shift" : "\(shifts) shifts"
        let n: String = nights == 1 ? "1 night" : "\(nights) nights"
        return "\(s): \(n), \(long) of them 12 hours or longer"
    }

    static func previousMonth(of day: DayKey) -> (year: Int, month: Int) {
        day.month == 1 ? (day.year - 1, 12) : (day.year, day.month - 1)
    }

    static func whole(_ x: Double) -> Int { Int(x.rounded(.toNearestOrAwayFromZero)) }
}
