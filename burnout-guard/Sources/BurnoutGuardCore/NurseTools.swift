import Foundation

// Hours and pay, "Should I pick up this shift?" and licence and certifications
// (docs/NURSE-TOOLS.md), Nurse Burnout Guard only. tools/nurse_tools_engine.py is the
// reference; `pay`, `extraShift` and `credentialStatus` must match
// evidence/golden/nurse_tools_cases.json exactly: money in integer cents, minutes as integers,
// and floating sums in the reference's order (shift by shift, sorted by date then start).
// Money and rules are always estimates. Everything stays on the phone.

// MARK: - Pay settings

/// How often the nurse is paid.
public enum PayPeriodKind: String, Codable, CaseIterable, Sendable, Identifiable {
    case weekly, everyTwoWeeks

    public var id: String { rawValue }
    public var days: Int { self == .weekly ? 7 : 14 }
    public var label: String { self == .weekly ? "Weekly" : "Every 2 weeks" }
}

/// The engine's inputs, as in the reference: rates per hour, the unpaid break in minutes,
/// the first day of the pay week (0 Monday .. 6 Sunday) and the 40-hour overtime switch.
public struct PayRules: Equatable, Sendable {
    public var baseRate: Double
    public var eveningDiff: Double
    public var nightDiff: Double
    public var weekendDiff: Double
    public var unpaidBreak: Int
    public var weekStarts: Int
    public var overtime: Bool

    public init(baseRate: Double, eveningDiff: Double = 0, nightDiff: Double = 0, weekendDiff: Double = 0,
                unpaidBreak: Int = 30, weekStarts: Int = 6, overtime: Bool = true) {
        self.baseRate = baseRate
        self.eveningDiff = eveningDiff
        self.nightDiff = nightDiff
        self.weekendDiff = weekendDiff
        self.unpaidBreak = unpaidBreak
        self.weekStarts = weekStarts
        self.overtime = overtime
    }
}

/// "Pay settings", stored on the phone. Money is kept in integer cents of the phone's currency.
public struct PaySettings: Codable, Equatable, Sendable {
    /// nil until the nurse adds a base rate: the card then shows hours only.
    public var baseRateCents: Int?
    public var eveningDiffCents: Int
    public var nightDiffCents: Int
    public var weekendDiffCents: Int
    /// Minutes per shift. Default 30.
    public var unpaidBreak: Int
    /// 0 Monday .. 6 Sunday, as in the reference. Default Sunday.
    public var weekStarts: Int
    public var period: PayPeriodKind
    /// The first day of a current pay period; nil uses `PaySettings.defaultPeriodAnchor`.
    public var periodStart: DayKey?
    /// Overtime after 40 hours a week at 1.5x. On by default.
    public var overtime: Bool

    public static let defaultUnpaidBreak = 30
    public static let sunday = 6
    /// A Sunday, so two-week periods line up with Sunday weeks until the nurse picks a start date.
    public static let defaultPeriodAnchor = DayKey(year: 2026, month: 1, day: 4)

    public init(baseRateCents: Int? = nil, eveningDiffCents: Int = 0, nightDiffCents: Int = 0,
                weekendDiffCents: Int = 0, unpaidBreak: Int = PaySettings.defaultUnpaidBreak,
                weekStarts: Int = PaySettings.sunday, period: PayPeriodKind = .everyTwoWeeks,
                periodStart: DayKey? = nil, overtime: Bool = true) {
        self.baseRateCents = baseRateCents
        self.eveningDiffCents = eveningDiffCents
        self.nightDiffCents = nightDiffCents
        self.weekendDiffCents = weekendDiffCents
        self.unpaidBreak = unpaidBreak
        self.weekStarts = weekStarts
        self.period = period
        self.periodStart = periodStart
        self.overtime = overtime
    }

    public var hasBaseRate: Bool { (baseRateCents ?? 0) > 0 }

    /// The engine's rules. Rates are cents / 100, so 4250 is exactly the reference's 42.5.
    public var rules: PayRules {
        PayRules(baseRate: Double(baseRateCents ?? 0) / 100, eveningDiff: Double(eveningDiffCents) / 100,
                 nightDiff: Double(nightDiffCents) / 100, weekendDiff: Double(weekendDiffCents) / 100,
                 unpaidBreak: max(0, unpaidBreak), weekStarts: min(max(weekStarts, 0), 6), overtime: overtime)
    }

    private enum CodingKeys: String, CodingKey {
        case baseRateCents, eveningDiffCents, nightDiffCents, weekendDiffCents, unpaidBreak, weekStarts
        case period, periodStart, overtime
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        baseRateCents = try c.decodeIfPresent(Int.self, forKey: .baseRateCents)
        eveningDiffCents = try c.decodeIfPresent(Int.self, forKey: .eveningDiffCents) ?? 0
        nightDiffCents = try c.decodeIfPresent(Int.self, forKey: .nightDiffCents) ?? 0
        weekendDiffCents = try c.decodeIfPresent(Int.self, forKey: .weekendDiffCents) ?? 0
        unpaidBreak = try c.decodeIfPresent(Int.self, forKey: .unpaidBreak) ?? Self.defaultUnpaidBreak
        weekStarts = try c.decodeIfPresent(Int.self, forKey: .weekStarts) ?? Self.sunday
        period = try c.decodeIfPresent(PayPeriodKind.self, forKey: .period) ?? .everyTwoWeeks
        periodStart = try c.decodeIfPresent(DayKey.self, forKey: .periodStart)
        overtime = try c.decodeIfPresent(Bool.self, forKey: .overtime) ?? true
    }
}

// MARK: - Results

public struct PayWeek: Equatable, Sendable {
    /// Weeks counted from the week holding the earliest shift.
    public let week: Int
    public let minutes: Int
    public let overtimeMinutes: Int
}

public struct PayResult: Equatable, Sendable {
    public let minutes: Int
    public let regularMinutes: Int
    public let overtimeMinutes: Int
    public let baseCents: Int
    public let overtimeCents: Int
    public let differentialCents: Int
    public let totalCents: Int
    public let weeks: [PayWeek]

    public static let empty = PayResult(minutes: 0, regularMinutes: 0, overtimeMinutes: 0, baseCents: 0,
                                        overtimeCents: 0, differentialCents: 0, totalCents: 0, weeks: [])
}

public struct ExtraShiftResult: Equatable, Sendable {
    public let addedMinutes: Int
    /// Pay with the shift minus pay without it, so any overtime it tips the week into counts.
    public let addedCents: Int
    public let weekMinutesBefore: Int
    public let weekMinutesAfter: Int
    /// The overtime minutes the shift adds to its week (not in the reference's output).
    public let addedOvertimeMinutes: Int
    /// nil without a burnout map profile.
    public let pctBefore: Double?
    public let pctAfter: Double?
    public let hoursPerWeekBefore: Int?
    public let hoursPerWeekAfter: Int?
}

// MARK: - The engine

public enum NurseTools {
    /// Minutes a week, the US federal rule (FLSA); many employers differ.
    public static let overtimeAfter = 40 * 60
    public static let overtimeRate = 1.5
    /// Weeks over 48 hours show the burnout line.
    public static let longWeek = 48 * 60

    /// Round half away from zero to the cent, as an integer number of cents.
    public static func cents(_ x: Double) -> Int {
        let v = x * 100
        return v >= 0 ? Int(v + 0.5) : -Int(-v + 0.5)
    }

    public static func paidMinutes(_ shift: RosterShift, unpaidBreak: Int) -> Int {
        max(0, ShiftSleepPlanner.shiftLength(start: shift.start, end: shift.end) - max(0, unpaidBreak))
    }

    /// The first day of the pay week holding `date`. weekStarts: 0 Monday .. 6 Sunday.
    public static func weekStart(of date: DayKey, weekStarts: Int) -> DayKey {
        date.adding(days: -floorMod(date.weekdayIndex - weekStarts, 7))
    }

    /// Index of the pay week holding `date`, counted from the week holding `anchor`.
    public static func weekIndex(_ date: DayKey, weekStarts: Int, anchor: DayKey) -> Int {
        floorDiv(date.days(since: weekStart(of: anchor, weekStarts: weekStarts)), 7)
    }

    /// Hours and pay for some shifts. A shift belongs to the date it starts. Overtime: paid
    /// minutes over 40 hours in a pay week, at 1.5 times the base rate. Differentials are paid
    /// per hour on top, not multiplied by overtime. Weekend = the shift starts on Saturday or Sunday.
    public static func pay(_ shifts: [RosterShift], rules: PayRules) -> PayResult {
        guard let anchor = shifts.map(\.date).min() else { return .empty }
        let sorted: [RosterShift] = shifts.enumerated().sorted { l, r in
            if l.element.date != r.element.date { return l.element.date < r.element.date }
            if l.element.start != r.element.start { return l.element.start < r.element.start }
            return l.offset < r.offset
        }.map(\.element)
        var byWeek: [Int: [RosterShift]] = [:]
        for s in sorted {
            byWeek[weekIndex(s.date, weekStarts: rules.weekStarts, anchor: anchor), default: []].append(s)
        }
        var total = 0, regular = 0, overtime = 0
        var diffMoney = 0.0
        var weeks: [PayWeek] = []
        for w in byWeek.keys.sorted() {
            let list: [RosterShift] = byWeek[w] ?? []
            let mins: [Int] = list.map { paidMinutes($0, unpaidBreak: rules.unpaidBreak) }
            let wkTotal: Int = mins.reduce(0, +)
            let wkOT: Int = rules.overtime ? max(0, wkTotal - overtimeAfter) : 0
            total += wkTotal
            overtime += wkOT
            regular += wkTotal - wkOT
            weeks.append(PayWeek(week: w, minutes: wkTotal, overtimeMinutes: wkOT))
            for (s, m) in zip(list, mins) {
                var rate = 0.0
                if s.kind == .evening {
                    rate += rules.eveningDiff
                } else if s.kind == .night {
                    rate += rules.nightDiff
                }
                if s.date.weekdayIndex >= 5 { rate += rules.weekendDiff }
                diffMoney += rate * Double(m) / 60
            }
        }
        let baseC = cents(rules.baseRate * Double(regular) / 60)
        let otC = cents(rules.baseRate * overtimeRate * Double(overtime) / 60)
        let diffC = cents(diffMoney)
        return PayResult(minutes: total, regularMinutes: regular, overtimeMinutes: overtime, baseCents: baseC,
                         overtimeCents: otC, differentialCents: diffC, totalCents: baseC + otC + diffC, weeks: weeks)
    }

    /// "Should I pick up this shift?" for one extra shift added to its pay week. The percentile uses
    /// the map profile's usual hours plus the shift's paid hours (rounded to whole hours, at most 100).
    public static func extraShift(profile: NurseProfile?, shifts: [RosterShift], extra: RosterShift,
                                  rules: PayRules, model: NurseMapModel = .bundled) -> ExtraShiftResult {
        let anchor: DayKey = (shifts.map(\.date) + [extra.date]).min() ?? extra.date
        let w = weekIndex(extra.date, weekStarts: rules.weekStarts, anchor: anchor)
        let sameWeek = shifts.filter { weekIndex($0.date, weekStarts: rules.weekStarts, anchor: anchor) == w }
        let before = pay(sameWeek, rules: rules)
        let after = pay(sameWeek + [extra], rules: rules)
        let added = paidMinutes(extra, unpaidBreak: rules.unpaidBreak)
        var pct0: Double?, pct1: Double?, h0: Int?, h1: Int?
        if let profile {
            let usual = profile.hoursPerWeek
            let more = min(100, usual + Int(Double(added) / 60 + 0.5))
            var heavier = profile
            heavier.hoursPerWeek = more
            pct0 = NurseMap.percentile(NurseMap.likelihood(profile, model: model).likelihood,
                                       quantiles: model.survey.quantiles)
            pct1 = NurseMap.percentile(NurseMap.likelihood(heavier, model: model).likelihood,
                                       quantiles: model.survey.quantiles)
            h0 = usual
            h1 = more
        }
        return ExtraShiftResult(addedMinutes: added, addedCents: after.totalCents - before.totalCents,
                                weekMinutesBefore: before.minutes, weekMinutesAfter: after.minutes,
                                addedOvertimeMinutes: after.overtimeMinutes - before.overtimeMinutes,
                                pctBefore: pct0, pctAfter: pct1, hoursPerWeekBefore: h0, hoursPerWeekAfter: h1)
    }

    // MARK: Integer and float helpers that behave like Python's

    static func floorDiv(_ a: Int, _ b: Int) -> Int {
        let q = a / b
        return (a % b != 0 && (a < 0) != (b < 0)) ? q - 1 : q
    }

    static func floorMod(_ a: Int, _ b: Int) -> Int { a - floorDiv(a, b) * b }

    /// Python's float `a // b`.
    static func pythonFloorDiv(_ a: Double, _ b: Double) -> Double {
        var mod = fmod(a, b)
        var div = (a - mod) / b
        if mod != 0 {
            if (b < 0) != (mod < 0) {
                mod += b
                div -= 1
            }
        }
        if div != 0 {
            var floordiv = div.rounded(.down)
            if div - floordiv > 0.5 { floordiv += 1 }
            return floordiv
        }
        return (a / b).sign == .minus ? -0.0 : 0.0
    }
}

extension DayKey {
    /// Monday 0 .. Sunday 6, like Python's `date.weekday()`.
    public var weekdayIndex: Int {
        NurseTools.floorMod(days(since: DayKey(year: 1970, month: 1, day: 5)), 7)
    }

    /// The same day `years` later (or earlier); 29 February becomes the 28th in a common year.
    public func addingYears(_ years: Int) -> DayKey {
        let y = year + years
        if month == 2 && day == 29 && !DayKey.isLeap(y) {
            return DayKey(year: y, month: 2, day: 28)
        }
        return DayKey(year: y, month: month, day: day)
    }

    static func isLeap(_ y: Int) -> Bool { (y % 4 == 0 && y % 100 != 0) || y % 400 == 0 }
}

// MARK: - Pay periods

public struct PayPeriod: Equatable, Sendable {
    public let start: DayKey
    /// The last day, inclusive.
    public let end: DayKey

    public func contains(_ day: DayKey) -> Bool { start <= day && day <= end }
}

/// The card's numbers for one pay period.
public struct PayPeriodSummary: Equatable, Sendable {
    public struct Week: Equatable, Sendable {
        /// The week's first day, for "Week of Dec 6".
        public let start: DayKey
        public let minutes: Int
        public let overtimeMinutes: Int
    }

    public let period: PayPeriod
    public let result: PayResult
    public let weeks: [Week]
    /// A week in the period passes 48 hours.
    public var showsBurnoutLine: Bool { weeks.contains { $0.minutes > NurseTools.longWeek } }
}

extension NurseTools {
    /// The pay period holding `today`, counted in whole periods from the settings' start date.
    public static func period(containing today: DayKey, settings: PaySettings) -> PayPeriod {
        let length = settings.period.days
        let anchor = settings.periodStart ?? PaySettings.defaultPeriodAnchor
        let k = floorDiv(today.days(since: anchor), length)
        let start = anchor.adding(days: k * length)
        return PayPeriod(start: start, end: start.adding(days: length - 1))
    }

    /// The first day of the previous pay period: the roster keeps shifts from here on.
    public static func previousPeriodStart(today: DayKey, settings: PaySettings) -> DayKey {
        period(containing: today, settings: settings).start.adding(days: -settings.period.days)
    }

    /// Hours and pay for the shifts in the current period, with one row per week that has shifts.
    public static func summary(shifts: [RosterShift], settings: PaySettings, today: DayKey) -> PayPeriodSummary {
        let period = period(containing: today, settings: settings)
        let inPeriod = shifts.filter { period.contains($0.date) }
        let rules = settings.rules
        let result = pay(inPeriod, rules: rules)
        var weeks: [PayPeriodSummary.Week] = []
        if let first = inPeriod.map(\.date).min() {
            let firstWeek = weekStart(of: first, weekStarts: rules.weekStarts)
            weeks = result.weeks.map {
                PayPeriodSummary.Week(start: firstWeek.adding(days: 7 * $0.week), minutes: $0.minutes,
                                      overtimeMinutes: $0.overtimeMinutes)
            }
        }
        return PayPeriodSummary(period: period, result: result, weeks: weeks)
    }

    /// The My shifts alerts that `after` has and `before` does not: what an extra shift would add.
    public static func addedAlerts(before: [ShiftAlert], after: [ShiftAlert]) -> [ShiftAlert] {
        let old = Set(before.map(\.text))
        return after.filter { !old.contains($0.text) }
    }
}
