import Foundation

// "Where you could be": projections on the burnout map (docs/NURSE-MAP.md §9).
// tools/nurse_map_engine.py `project()` is the reference; this file must match the
// `projectionCases` in evidence/golden/nurse_map_cases.json to 1e-9.
// Estimates from studies of nurses, not a prediction for any one person.

/// A work change a nurse can choose for "Your plan". Declaration order is display order.
public enum NurseWorkChange: String, Codable, CaseIterable, Sendable, Identifiable {
    case breaks, shift, hours

    public var id: String { rawValue }

    /// The toggle label.
    public var label: String {
        switch self {
        case .breaks: return "Take my breaks on most shifts"
        case .shift: return "Shifts of 8 hours or less"
        case .hours: return "Cap my week at 40 hours"
        }
    }
}

/// The nurse's chosen plan: practice days a week and work changes. Saved with the map.
public struct NurseMapPlanChoice: Codable, Equatable, Sendable {
    public static let daysRange = 0...7
    public static let defaultDays = 3

    public var daysPerWeek: Int
    /// Chosen work changes, in display order. Changes that are not available are ignored.
    public var changes: [NurseWorkChange]

    public init(daysPerWeek: Int = NurseMapPlanChoice.defaultDays, changes: [NurseWorkChange] = []) {
        self.daysPerWeek = min(max(daysPerWeek, Self.daysRange.lowerBound), Self.daysRange.upperBound)
        self.changes = NurseWorkChange.allCases.filter { changes.contains($0) }
    }

    /// The one plan every screen projects with when none is saved: 3 days a week, no work changes
    /// (docs/SHIFTBLOOM-TRUST.md SB-02, the engine's STANDARD_PLAN_DAYS and golden `standardPlan`).
    public static let standard = NurseMapPlanChoice(daysPerWeek: 3, changes: [])

    private enum CodingKeys: String, CodingKey { case daysPerWeek, changes }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let days = try c.decodeIfPresent(Int.self, forKey: .daysPerWeek) ?? Self.defaultDays
        // Unknown change ids (from a newer version) are dropped rather than failing the file.
        let raw = try c.decodeIfPresent([String].self, forKey: .changes) ?? []
        self.init(daysPerWeek: days, changes: raw.compactMap(NurseWorkChange.init(rawValue:)))
    }

    /// The same plan with one change switched on or off.
    public func setting(_ change: NurseWorkChange, on: Bool) -> NurseMapPlanChoice {
        var list = changes.filter { $0 != change }
        if on { list.append(change) }
        return NurseMapPlanChoice(daysPerWeek: daysPerWeek, changes: list)
    }
}

/// One week on a projection line, in score points (0...100).
public struct NurseMapProjectionPoint: Equatable, Sendable, Identifiable {
    public let week: Int
    public let score: Double
    public let low: Double
    public let high: Double
    public var id: Int { week }
}

/// One projection line.
public struct NurseMapScenario: Equatable, Sendable, Identifiable {
    public enum Kind: String, CaseIterable, Sendable {
        /// Raw value "none" as in the spec; the case is named to avoid Optional.none.
        case nothingChanges = "none"
        case program
        case plan

        public var name: String {
            switch self {
            case .nothingChanges: return "If nothing changes"
            case .program: return "With a typical program"
            case .plan: return "Your plan"
            }
        }

        /// True for lines drawn with a band.
        public var hasBand: Bool { self != .nothingChanges }
    }

    public let kind: Kind
    /// Percentile among US nurses for this line's work pattern (0...100).
    public let percentile: Double
    /// Work-pattern likelihood for this line's work pattern (0...1). The map's across axis uses `percentile`.
    public let likelihood: Double
    /// Weeks 0 through the horizon.
    public let points: [NurseMapProjectionPoint]
    public let endScore: Double
    public let endLevel: NurseMapLevel
    /// endScore minus today's score.
    public let change: Double

    public var id: String { kind.rawValue }
}

/// The three lines of "Where you could be".
public struct NurseMapProjection: Equatable, Sendable {
    public let startScore: Double
    public let startPercentile: Double
    public let startLikelihood: Double
    public let startLevel: NurseMapLevel
    /// Program dose from practice days, 0...1.
    public let dose: Double
    /// Score points from the chosen work changes (zero or less).
    public let workPoints: Double
    /// The chosen changes that apply, in the order given.
    public let applied: [NurseWorkChange]
    /// none, program, plan.
    public let scenarios: [NurseMapScenario]

    public func scenario(_ kind: NurseMapScenario.Kind) -> NurseMapScenario? {
        scenarios.first { $0.kind == kind }
    }

    public static let title = "Where you could be"

    public static let disclaimer = "Estimates from studies of nurses, not a prediction for you. The program line is the average change in trials of burnout programs. Your plan uses the same trials, scaled by how often you plan to practice, plus the work changes you picked, using the survey links on this map. Shiftbloom itself has not been tested in a trial."

    /// "If nothing changes, about 50. With a typical program, about 34 by week 12. With your plan, about 40 by week 12."
    public var accessibilitySummary: String {
        let none: Int = NurseMap.whole(scenario(.nothingChanges)?.endScore ?? startScore)
        let program: Int = NurseMap.whole(scenario(.program)?.endScore ?? startScore)
        let plan: Int = NurseMap.whole(scenario(.plan)?.endScore ?? startScore)
        return "If nothing changes, about \(none). With a typical program, about \(program) by week 12. With your plan, about \(plan) by week 12."
    }

    /// "about 34 by week 12"
    public func endLine(_ s: NurseMapScenario) -> String {
        "about \(NurseMap.whole(s.endScore)) by week \(s.points.last?.week ?? 12)"
    }

    /// "now Level 3 Strained → Level 2 Watch"
    public func levelLine(_ s: NurseMapScenario) -> String {
        "now Level \(startLevel.rawValue) \(startLevel.name) \u{2192} Level \(s.endLevel.rawValue) \(s.endLevel.name)"
    }

    /// The level line as it should be read aloud: "Level 3, Strained, now. About Level 2, Watch, by week 12."
    public func levelLineSpoken(_ s: NurseMapScenario) -> String {
        "Level \(startLevel.rawValue), \(startLevel.name), now. About Level \(s.endLevel.rawValue), \(s.endLevel.name), by week \(s.points.last?.week ?? 12)."
    }
}

public extension NurseMap {
    /// The work changes this nurse can choose, in display order.
    static func workChangesAvailable(_ profile: NurseProfile) -> [NurseWorkChange] {
        var out: [NurseWorkChange] = []
        if profile.breaks == .rarelyNever || profile.breaks == .sometimes { out.append(.breaks) }
        if profile.shiftLength == .twelvePlus || profile.shiftLength == .about10 { out.append(.shift) }
        if profile.hoursPerWeek > 40 { out.append(.hours) }
        return out
    }

    /// The profile with the available changes made; unavailable ones are ignored.
    static func applying(_ changes: [NurseWorkChange], to profile: NurseProfile) -> NurseProfile {
        let available = workChangesAvailable(profile)
        var next = profile
        for change in changes where available.contains(change) {
            switch change {
            case .breaks: next.breaks = .alwaysUsually
            case .shift: next.shiftLength = .upTo8
            case .hours: next.hoursPerWeek = 40
            }
        }
        return next
    }

    /// Share of the full change reached by `week`: builds evenly, then holds at 1.
    static func ramp(week: Int, model: NurseMapModel = .bundled) -> Double {
        min(Double(week) / model.projection.rampWeeks, 1.0)
    }

    /// The three projection lines from today's score and work profile.
    static func project(profile: NurseProfile, score s0: Double, daysPerWeek: Int, changes: [NurseWorkChange],
                        model: NurseMapModel = .bundled) -> NurseMapProjection {
        let pr: NurseMapModel.Projection = model.projection
        let sd: Double = pr.scoreSD
        let q: [Double] = model.survey.quantiles
        let fit0 = likelihood(profile, model: model)
        let p0: Double = 1 / (1 + exp(-fit0.linearPredictor))
        let pct0: Double = percentile(p0, quantiles: q)

        let fit1 = likelihood(applying(changes, to: profile), model: model)
        let pct1: Double = percentile(fit1.likelihood, quantiles: q)
        let work: Double = (fit1.linearPredictor - fit0.linearPredictor) * pr.oddsToEffectSize * sd
        let dose: Double = min(Double(max(daysPerWeek, 0)) / pr.referenceDaysPerWeek, 1.0)

        func clamp100(_ x: Double) -> Double { min(max(x, 0), 100) }

        func series(_ scale: Double, _ workPoints: Double) -> [NurseMapProjectionPoint] {
            (0...max(pr.horizonWeeks, 0)).map { w in
                let r: Double = ramp(week: w, model: model)
                let mid: Double = clamp100(s0 + r * (pr.programG * sd * scale + workPoints))
                let lo: Double = clamp100(s0 + r * (pr.programGLo * sd * scale + workPoints))
                let hi: Double = clamp100(s0 + r * (pr.programGHi * sd * scale + workPoints))
                return NurseMapProjectionPoint(week: w, score: mid, low: lo, high: hi)
            }
        }

        func scenario(_ kind: NurseMapScenario.Kind, _ scale: Double, _ workPoints: Double,
                      _ pct: Double, _ p: Double) -> NurseMapScenario {
            let pts: [NurseMapProjectionPoint] = series(scale, workPoints)
            let end: Double = pts.last?.score ?? s0
            return NurseMapScenario(kind: kind, percentile: pct, likelihood: p, points: pts, endScore: end,
                                    endLevel: level(score: end, percentile: pct), change: end - s0)
        }

        let available = workChangesAvailable(profile)
        return NurseMapProjection(
            startScore: s0, startPercentile: pct0, startLikelihood: p0,
            startLevel: level(score: s0, percentile: pct0),
            dose: dose, workPoints: work,
            applied: changes.filter { available.contains($0) },
            scenarios: [
                scenario(.nothingChanges, 0, 0, pct0, p0),
                scenario(.program, 1, 0, pct0, p0),
                scenario(.plan, dose, work, pct1, fit1.likelihood)
            ])
    }

    /// The same, scoring the seven answers first.
    static func project(profile: NurseProfile, answers: [Int?], daysPerWeek: Int, changes: [NurseWorkChange],
                        model: NurseMapModel = .bundled) throws -> NurseMapProjection {
        project(profile: profile, score: try cbiScore(answers), daysPerWeek: daysPerWeek, changes: changes, model: model)
    }

    /// The same, for a saved plan choice.
    static func project(profile: NurseProfile, score: Double, plan: NurseMapPlanChoice,
                        model: NurseMapModel = .bundled) -> NurseMapProjection {
        project(profile: profile, score: score, daysPerWeek: plan.daysPerWeek, changes: plan.changes, model: model)
    }
}

// MARK: - One score story (docs/SHIFTBLOOM-TRUST.md SB-02)
// tools/nurse_map_engine.py `trial_range`, `projection_summary` and `level_note` are the reference; these
// must match `trialRange`, `projectionSummaryCases` and `levelNoteCases` exactly (whole numbers).

/// X and Y of the projection headline: the pooled trial effect's interval in score points, smaller first.
public struct NurseMapTrialRange: Equatable, Sendable {
    public let low: Int
    public let high: Int
}

/// One line's week-12 numbers, rounded once here so no screen rounds on its own.
public struct NurseMapLineSummary: Equatable, Sendable {
    public let kind: NurseMapScenario.Kind
    public let endScore: Int
    public let endLow: Int
    public let endHigh: Int
    public let endLevel: NurseMapLevel
}

public struct NurseMapProjectionSummary: Equatable, Sendable {
    public let startScore: Int
    public let trialRange: NurseMapTrialRange
    /// none, program, plan.
    public let lines: [NurseMapLineSummary]

    public func line(_ kind: NurseMapScenario.Kind) -> NurseMapLineSummary? {
        lines.first { $0.kind == kind }
    }
}

/// Why the level is what it is: `bumped` when the work-pattern rule raised it above the score's own level.
public struct NurseMapLevelNote: Equatable, Sendable {
    public let level: NurseMapLevel
    public let scoreLevel: NurseMapLevel
    public let bumped: Bool
    public let percentWhole: Int
}

public extension NurseMap {
    /// The plan every projection uses: the saved one, else the standard plan.
    static func activePlan(saved: NurseMapPlanChoice?) -> NurseMapPlanChoice {
        saved ?? .standard
    }

    /// The trial range from the model (3 to 28 with the bundled model).
    static func trialRange(model: NurseMapModel = .bundled) -> NurseMapTrialRange {
        let pr: NurseMapModel.Projection = model.projection
        return NurseMapTrialRange(low: whole(-pr.programGHi * pr.scoreSD), high: whole(-pr.programGLo * pr.scoreSD))
    }

    static var trialRange: NurseMapTrialRange { trialRange() }

    /// Today's score, the trial range and each line's week-12 value and band, as whole numbers.
    static func projectionSummary(_ p: NurseMapProjection, model: NurseMapModel = .bundled) -> NurseMapProjectionSummary {
        let lines: [NurseMapLineSummary] = p.scenarios.map { sc in
            let end: NurseMapProjectionPoint? = sc.points.last
            return NurseMapLineSummary(kind: sc.kind, endScore: whole(end?.score ?? p.startScore),
                                       endLow: whole(end?.low ?? p.startScore), endHigh: whole(end?.high ?? p.startScore),
                                       endLevel: sc.endLevel)
        }
        return NurseMapProjectionSummary(startScore: whole(p.startScore), trialRange: trialRange(model: model), lines: lines)
    }

    /// The level, the level from the score alone, and whether the work pattern raised it.
    static func levelNote(score: Double, percentile: Double) -> NurseMapLevelNote {
        let lvl: NurseMapLevel = level(score: score, percentile: percentile)
        let alone: NurseMapLevel = level(score: score, percentile: 0)
        return NurseMapLevelNote(level: lvl, scoreLevel: alone, bumped: lvl != alone, percentWhole: whole(percentile))
    }

    // MARK: Copy builders (nurse)

    /// The projection headline on the snapshot, the paywall's first screen and Where you could be.
    static func headline(_ range: NurseMapTrialRange = trialRange) -> String {
        "In trials of similar programs, scores went down by about \(range.low) to \(range.high) points on average. Your plan line is an estimate, not a prediction for you."
    }

    static var headline: String { headline() }

    /// "Your plan line by week 12: between 36 and 48."
    static func planRangeCaption(_ summary: NurseMapProjectionSummary) -> String {
        let plan: NurseMapLineSummary? = summary.line(.plan)
        let low: Int = plan?.endLow ?? summary.startScore
        let high: Int = plan?.endHigh ?? summary.startScore
        return "Your plan line by week 12: between \(low) and \(high)."
    }

    /// "Your plan: practicing 3 days a week." ("1 day a week" for one), with ", plus 2 work changes" when
    /// the plan has changes ("1 work change" for one).
    static func practiceLine(_ plan: NurseMapPlanChoice) -> String {
        let days: String = plan.daysPerWeek == 1 ? "1 day" : "\(plan.daysPerWeek) days"
        let lead = "Your plan: practicing \(days) a week"
        let k: Int = plan.changes.count
        guard k > 0 else { return lead + "." }
        return lead + ", plus \(k == 1 ? "1 work change" : "\(k) work changes")."
    }

    /// "Level 3 because your work load is heavier than 75 of 100 US nurses, even though your score alone is
    /// in Watch." Nil unless the level was bumped.
    static func levelNoteLine(_ note: NurseMapLevelNote) -> String? {
        guard note.bumped else { return nil }
        return "Level \(note.level.rawValue) because your work load is heavier than \(note.percentWhole) of 100 US nurses, even though your score alone is in \(note.scoreLevel.name)."
    }

    /// "Your score: 54 (Full check, Nov 28)."
    static func scoreLine(latest: NurseMapResult, now: Date = Date(), locale: Locale = .current,
                          calendar: Calendar = .current) -> String {
        "Your score: \(whole(latest.cbiScore)) (\(latest.check.title), \(resultDate(latest, now: now, locale: locale, calendar: calendar)))."
    }

    /// "It was 56 on your Quick check on Nov 20." Nil when there is no previous result or the whole scores match.
    static func scoreHistoryLine(latest: NurseMapResult, previous: NurseMapResult?, now: Date = Date(),
                                 locale: Locale = .current, calendar: Calendar = .current) -> String? {
        guard let previous, whole(previous.cbiScore) != whole(latest.cbiScore) else { return nil }
        let date: String = resultDate(previous, now: now, locale: locale, calendar: calendar)
        return "It was \(whole(previous.cbiScore)) on your \(previous.check.title) on \(date)."
    }

    /// The score line, then the history line when there is one.
    static func scoreLines(_ results: [NurseMapResult], now: Date = Date(), locale: Locale = .current,
                           calendar: Calendar = .current) -> [String] {
        guard let latest = results.last else { return [] }
        let previous: NurseMapResult? = results.count >= 2 ? results[results.count - 2] : nil
        return scoreLines(latest: latest, previous: previous, now: now, locale: locale, calendar: calendar)
    }

    /// One result's score line, then its history line against `previous` when the whole scores differ.
    static func scoreLines(latest: NurseMapResult, previous: NurseMapResult?, now: Date = Date(),
                           locale: Locale = .current, calendar: Calendar = .current) -> [String] {
        [scoreLine(latest: latest, now: now, locale: locale, calendar: calendar),
         scoreHistoryLine(latest: latest, previous: previous, now: now, locale: locale, calendar: calendar)]
            .compactMap { $0 }
    }

    /// The read-only results page (SB-04): every saved result, newest first, each with the one before it.
    static func resultHistory(_ results: [NurseMapResult]) -> [NurseMapHistoryEntry] {
        results.indices.reversed().map { i in
            NurseMapHistoryEntry(index: i, result: results[i], previous: i > 0 ? results[i - 1] : nil)
        }
    }

    /// "Nov 28", with the year when it is not this year.
    private static func resultDate(_ r: NurseMapResult, now: Date, locale: Locale, calendar: Calendar) -> String {
        ShiftbloomTrust.paywallDate(DayKey(r.date, calendar: calendar), today: DayKey(now, calendar: calendar),
                                    locale: locale, calendar: calendar)
    }
}

/// One saved map result on the read-only results page, with the result before it for the history line.
public struct NurseMapHistoryEntry: Identifiable, Equatable, Sendable {
    /// The result's place in date order (0 is the oldest), stable while the list is on screen.
    public let index: Int
    public let result: NurseMapResult
    public let previous: NurseMapResult?

    public var id: Int { index }
}
