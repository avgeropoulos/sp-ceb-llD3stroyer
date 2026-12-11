import Foundation

// "What helps" (docs/NURSE-MAP.md §10) and "out of 100 nurses" (§11).
// tools/nurse_map_engine.py `what_helps()` and `per_hundred()` are the reference; this file
// must match `whatHelpsCases` and `perHundredCases` in evidence/golden/nurse_map_cases.json
// to 1e-9. Points are estimates on the map's up axis, from studies of nurses.

/// How strong the evidence behind a "What helps" item is. Declaration order is strongest first.
public enum NurseHelpEvidence: String, Codable, CaseIterable, Sendable {
    case pooledTrials, pooledSurveys, surveys

    /// The chip text.
    public var label: String {
        switch self {
        case .pooledTrials: return "Trials, pooled"
        case .pooledSurveys: return "Surveys, pooled"
        case .surveys: return "Survey link"
        }
    }

    /// Spoken explanation of the chip.
    public var spoken: String {
        switch self {
        case .pooledTrials: return "Evidence: trials, pooled, the strongest kind."
        case .pooledSurveys: return "Evidence: surveys, pooled."
        case .surveys: return "Evidence: a survey link."
        }
    }
}

/// One ranked way to lower burnout, in score points on the map's up axis (higher = bigger drop).
public struct NurseHelpItem: Equatable, Sendable, Identifiable {
    /// Declaration order is the tie order.
    public enum Kind: String, CaseIterable, Sendable {
        case program, breaks, shift, hours, staffing
    }

    public let kind: Kind
    public let points: Double
    public let low: Double
    public let high: Double
    public let evidence: NurseHelpEvidence
    /// The projection-plan work change this item toggles, if any.
    public let workChange: NurseWorkChange?
    /// Staffing only: how many fewer patients per nurse.
    public let fewerPatients: Int?

    public var id: String { kind.rawValue }

    /// Plain name.
    public var name: String {
        switch kind {
        case .program: return "A relaxation or mindfulness routine"
        case .breaks: return "Take your breaks on most shifts"
        case .shift: return "Shifts of 8 hours or less"
        case .hours: return "Cap your week at 40 hours"
        case .staffing:
            let n: Int = fewerPatients ?? NurseMap.staffingFewer
            return n == 1 ? "1 fewer patient per nurse on your unit" : "\(n) fewer patients per nurse on your unit"
        }
    }

    /// One plain sentence of why.
    public var why: String {
        switch kind {
        case .program: return "In trials, nurses who did programs like this for about 8 weeks scored lower than nurses who did not."
        case .breaks: return "Nurses who could take their breaks had lower burnout than those who rarely could."
        case .shift: return "Nurses on shorter shifts reported less burnout than nurses on 12-hour shifts."
        case .hours: return "Burnout rose with every extra hour past 40 in the national survey."
        case .staffing: return "Units with fewer patients per nurse had less burnout in every study we pooled."
        }
    }

    /// True for the row drawn with a whisker for its likely range (the program row).
    public var showsRange: Bool { kind == .program }

    /// "about 16 points lower", whole numbers.
    public var pointsLine: String { NurseHelpItem.pointsPhrase(points) }

    /// "about 3 to 28 points in trials", or nil when the row has no range. It describes the trials, not
    /// the user, so it never says "likely" (docs/SHIFTBLOOM-TRUST.md SB-02b).
    public var rangeLine: String? {
        guard showsRange else { return nil }
        return "about \(NurseMap.whole(low)) to \(NurseMap.whole(high)) points in trials"
    }

    /// The row as it should be read aloud.
    public var spoken: String {
        var parts: [String] = [name, pointsLine]
        if let rangeLine { parts.append(rangeLine) }
        parts.append(evidence.spoken)
        parts.append(why)
        return parts.joined(separator: ". ")
    }

    static func pointsPhrase(_ points: Double) -> String {
        let n: Int = NurseMap.whole(points)
        if n < 1 { return "less than 1 point lower" }
        return n == 1 ? "about 1 point lower" : "about \(n) points lower"
    }
}

/// A group under "Also showed promise": results on other scales, so no bars.
public struct NurseHelpPromise: Equatable, Sendable, Identifiable {
    public enum Kind: String, CaseIterable, Sendable {
        case muscleRelaxation, support, schedule
    }

    public let kind: Kind
    public var id: String { kind.rawValue }

    public var title: String {
        switch kind {
        case .muscleRelaxation: return "Muscle relaxation"
        case .support: return "Supervision and peer support"
        case .schedule: return "A say in your schedule"
        }
    }

    /// Ids of `interventions` in the model, in order.
    public var interventionIDs: [String] {
        switch kind {
        case .muscleRelaxation: return ["pmr-covid-nurses", "pmr-icu-nurses"]
        case .support: return ["interventions-nurses-2024"]
        case .schedule: return ["schedule-choice"]
        }
    }

    public var actionTitle: String {
        switch kind {
        case .muscleRelaxation: return "Try muscle relaxation"
        case .support: return "Talk to someone"
        case .schedule: return "How to ask for it"
        }
    }

    public static let all: [NurseHelpPromise] = Kind.allCases.map { NurseHelpPromise(kind: $0) }
}

/// One row of "What raises burnout, out of 100 nurses" (§11).
public struct NurseRaiseRow: Equatable, Sendable, Identifiable {
    public let id: String
    public let label: String
    /// Nurses out of 100 with high burnout at the national rate (about 51).
    public let typical: Double
    /// The same with this factor's pooled odds ratio applied.
    public let withFactor: Double

    /// Whole-number difference, as the labels show it (63 minus 51 = 12).
    public var extraNurses: Int { NurseMap.whole(withFactor) - NurseMap.whole(typical) }

    /// "+12 nurses"
    public var extraLine: String {
        let n: Int = extraNurses
        let sign: String = n >= 0 ? "+" : "\u{2212}"
        return n == 1 || n == -1 ? "\(sign)1 nurse" : "\(sign)\(abs(n)) nurses"
    }

    /// "Rarely or never getting breaks: 63 out of 100 nurses instead of 51."
    public var spoken: String {
        "\(label): \(NurseMap.whole(withFactor)) out of 100 nurses instead of \(NurseMap.whole(typical))."
    }
}

/// One point of the staffing curve in nurses out of 100 with high burnout.
public struct NurseMapHundredPoint: Equatable, Sendable, Identifiable {
    public let patients: Int
    public let nurses: Double
    public let low: Double
    public let high: Double
    public var id: Int { patients }
}

public extension NurseMap {
    /// Staffing row: this many fewer patients per nurse (at most).
    static let staffingFewer = 2

    static let whatHelpsTitle = "What helps you most"
    static let whatHelpsUnit = "Points lower on your burnout score (0 to 100)"
    static let whatHelpsNoMapPrompt = "Take the 2-minute map to see which work changes would help you most"
    static let whatHelpsFooter = "Points are estimates on the up axis of your map, from studies of nurses. Trials test a program directly; surveys show links, not proof. Shiftbloom itself has not been tested in a trial."

    /// Nurses out of 100 with high burnout if the newest national rate had this odds ratio applied.
    static func perHundred(_ oddsRatio: Double, model: NurseMapModel = .bundled) -> Double {
        let base: Double = model.survey.prevalence.max(by: { $0.year < $1.year })?.high ?? 0.5
        let odds: Double = base / (1 - base) * oddsRatio
        return 100 * odds / (1 + odds)
    }

    /// Ranked ways to lower burnout, biggest drop first. A nil profile ranks only the program.
    static func whatHelps(profile: NurseProfile?, model: NurseMapModel = .bundled) -> [NurseHelpItem] {
        let pr: NurseMapModel.Projection = model.projection
        let sd: Double = pr.scoreSD
        let k: Double = pr.oddsToEffectSize
        var items: [NurseHelpItem] = [
            NurseHelpItem(kind: .program, points: -pr.programG * sd, low: -pr.programGHi * sd,
                          high: -pr.programGLo * sd, evidence: .pooledTrials, workChange: nil, fewerPatients: nil)
        ]
        if let profile {
            let lp0: Double = likelihood(profile, model: model).linearPredictor
            for change in workChangesAvailable(profile) {
                let lp1: Double = likelihood(applying([change], to: profile), model: model).linearPredictor
                let pts: Double = (lp0 - lp1) * k * sd
                let kind: NurseHelpItem.Kind = NurseHelpItem.Kind(rawValue: change.rawValue) ?? .breaks
                items.append(NurseHelpItem(kind: kind, points: pts, low: pts, high: pts, evidence: .surveys,
                                           workChange: change, fewerPatients: nil))
            }
            if let n = profile.patientsPerNurse, profile.setting.asksPatientsPerNurse,
               let f = model.metaFactor("staffing") {
                let nc: Int = min(max(n, 1), 12)
                let fewer: Int = min(staffingFewer, nc - 1)
                if fewer > 0 {
                    let scale: Double = Double(fewer) * k * sd
                    items.append(NurseHelpItem(kind: .staffing, points: f.logOR * scale, low: log(f.lo) * scale,
                                               high: log(f.hi) * scale, evidence: .pooledSurveys,
                                               workChange: nil, fewerPatients: fewer))
                }
            }
        }
        let order: [NurseHelpItem.Kind] = NurseHelpItem.Kind.allCases
        func key(_ x: Double) -> Double { (x * 1e9).rounded(.toNearestOrEven) / 1e9 }
        return items.sorted { l, r in
            let a: Double = key(l.points), b: Double = key(r.points)
            if a != b { return a > b }
            return (order.firstIndex(of: l.kind) ?? 0) < (order.firstIndex(of: r.kind) ?? 0)
        }
    }

    /// Plain labels for the pooled factors in "What raises burnout".
    static func plainFactorLabel(_ id: String) -> String? {
        switch id {
        case "staffing": return "One more patient per nurse"
        case "shift12": return "Shifts of 12 hours or more"
        case "shift10": return "Shifts of about 10 hours"
        case "breaksRarely": return "Rarely or never getting breaks"
        case "breaksSometimes": return "Only sometimes getting breaks"
        default: return nil
        }
    }
}

public extension NurseMapModel {
    /// "What raises burnout, out of 100 nurses": one row per pooled factor, in model order.
    func raiseRows() -> [NurseRaiseRow] {
        let typical: Double = NurseMap.perHundred(1, model: self)
        return meta.map { f in
            NurseRaiseRow(id: f.id, label: NurseMap.plainFactorLabel(f.id) ?? f.label, typical: typical,
                          withFactor: NurseMap.perHundred(f.or, model: self))
        }
    }

    /// The staffing curve as nurses out of 100 with high burnout, with 4 patients at the national rate.
    func staffingCurvePerHundred() -> [NurseMapHundredPoint] {
        staffingCurve().map { p in
            NurseMapHundredPoint(patients: p.patients, nurses: NurseMap.perHundred(p.odds, model: self),
                                 low: NurseMap.perHundred(p.low, model: self),
                                 high: NurseMap.perHundred(p.high, model: self))
        }
    }
}
