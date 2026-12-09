import Foundation

// The burnout map (docs/NURSE-MAP.md). tools/nurse_map_engine.py is the reference;
// this file must match evidence/golden/nurse_map_cases.json to 1e-9.
// Everything here runs on the phone and nothing is sent anywhere.

public enum NurseSex: String, Codable, CaseIterable, Sendable {
    /// `other` covers "another way" and "prefer not to say".
    case female, male, other
}

public enum NurseSetting: String, Codable, CaseIterable, Sendable {
    case hospital, otherInpatient, outpatient, notPatientFacing

    /// Patients per nurse is asked only for these settings.
    public var asksPatientsPerNurse: Bool { self == .hospital || self == .otherInpatient }
}

public enum BreakAccess: String, Codable, CaseIterable, Sendable {
    case alwaysUsually, sometimes, rarelyNever, unknown
}

/// The work profile. Shift length reuses ShiftLength; nil means "Not sure".
public struct NurseProfile: Codable, Equatable, Sendable {
    public static let ageRange = 18...80
    public static let yearsRange = 0...50
    public static let hoursRange = 0...100
    public static let patientsRange = 1...12

    public var sex: NurseSex
    public var age: Int
    public var yearsInNursing: Int
    public var hoursPerWeek: Int
    public var setting: NurseSetting
    public var directCare: Bool
    public var shiftLength: ShiftLength?
    public var breaks: BreakAccess
    /// nil when not known or not asked.
    public var patientsPerNurse: Int?

    public init(sex: NurseSex, age: Int, yearsInNursing: Int, hoursPerWeek: Int, setting: NurseSetting,
                directCare: Bool, shiftLength: ShiftLength? = nil, breaks: BreakAccess = .unknown,
                patientsPerNurse: Int? = nil) {
        self.sex = sex
        self.age = age
        self.yearsInNursing = yearsInNursing
        self.hoursPerWeek = hoursPerWeek
        self.setting = setting
        self.directCare = directCare
        self.shiftLength = shiftLength
        self.breaks = breaks
        self.patientsPerNurse = patientsPerNurse
    }

    /// The starting answers for a first-time user: a typical US hospital nurse.
    public static let typical = NurseProfile(sex: .female, age: 45, yearsInNursing: 15, hoursPerWeek: 40,
                                             setting: .hospital, directCare: true)

    /// True when every answer is in the range the questions allow.
    public var isValid: Bool {
        guard Self.ageRange.contains(age), Self.yearsRange.contains(yearsInNursing),
              Self.hoursRange.contains(hoursPerWeek) else { return false }
        if let n = patientsPerNurse, !Self.patientsRange.contains(n) { return false }
        return true
    }

    /// The profile as saved: patients per nurse is dropped where it isn't asked.
    public var normalized: NurseProfile {
        var copy = self
        if !setting.asksPatientsPerNurse { copy.patientsPerNurse = nil }
        return copy
    }
}

public enum NurseMapError: Error, Equatable {
    case answersNeeded
    case answerOutOfRange
    case profileOutOfRange
}

/// One step of the plan. Raw values are the ids in docs/NURSE-MAP.md.
public enum NurseMapPlanStep: String, Codable, CaseIterable, Sendable, Identifiable {
    case unwind
    case breathing1 = "breathing-1"
    case pacedBreathing = "paced-breathing"
    case protectBreaks = "protect-breaks"
    case muscleRelaxation = "muscle-relaxation"
    case bodyScan = "body-scan"
    case planRecovery = "plan-recovery"
    case talkToSomeone = "talk-to-someone"

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .unwind: return "Unwind for a minute"
        case .breathing1: return "One-minute breathing"
        case .pacedBreathing: return "Four minutes of paced breathing"
        case .protectBreaks: return "Protect your next break"
        case .muscleRelaxation: return "Muscle relaxation, 8 minutes"
        case .bodyScan: return "A guided body scan, 6 minutes"
        case .planRecovery: return "Plan some recovery"
        case .talkToSomeone: return "Talk with someone you trust"
        }
    }

    public var line: String {
        switch self {
        case .unwind: return "Three light games for a short break."
        case .breathing1: return "A slow breath in, a longer breath out."
        case .pacedBreathing: return "Breathe in for 4, hold for 4, out for 6. The app keeps time."
        case .protectBreaks: return "Set a reminder to step away for a few minutes on your next shift."
        case .muscleRelaxation: return "Tense and release one muscle group at a time."
        case .bodyScan: return "Move your attention slowly from head to feet."
        case .planRecovery: return "Ideas for time off, your schedule and asking for support."
        case .talkToSomeone: return "A counselor, your employee assistance program, or your doctor can help you think this through."
        }
    }

    /// The guided session this step opens, if it is one.
    public var guidedSession: GuidedSession? {
        switch self {
        case .pacedBreathing: return .pacedBreathing
        case .muscleRelaxation: return .muscleRelaxation
        case .bodyScan: return .bodyScan
        default: return nil
        }
    }
}

public enum NurseMapLevel: Int, Codable, CaseIterable, Sendable, Comparable {
    case steady = 1, watch, strained, heavy

    public var name: String {
        switch self {
        case .steady: return "Steady"
        case .watch: return "Watch"
        case .strained: return "Strained"
        case .heavy: return "Heavy"
        }
    }

    /// The level card's wording (docs/NURSE-MAP.md §8).
    public var message: String {
        switch self {
        case .steady: return "Your answers sit in the steady zone. Keep the small habits that help."
        case .watch: return "Some signs of strain. A few minutes of recovery each day can help you stay ahead of it."
        case .strained: return "Your answers are in the range studies call moderate. It's worth making room for stronger recovery and looking at what's driving it."
        case .heavy: return "Your answers are in the range studies call high. You don't have to handle this alone: talking with someone is a strong next step."
        }
    }

    /// The score range this level's band covers on the map's up axis.
    public var scoreBand: ClosedRange<Double> {
        switch self {
        case .steady: return 0...35
        case .watch: return 35...50
        case .strained: return 50...75
        case .heavy: return 75...100
        }
    }

    /// Steps this level adds, in order.
    public var addedSteps: [NurseMapPlanStep] {
        switch self {
        case .steady: return [.unwind, .breathing1]
        case .watch: return [.pacedBreathing, .protectBreaks]
        case .strained: return [.muscleRelaxation, .bodyScan, .planRecovery]
        case .heavy: return [.talkToSomeone]
        }
    }

    public static func < (lhs: NurseMapLevel, rhs: NurseMapLevel) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// One work-pattern factor, as an odds multiplier against a typical nurse.
public struct NurseMapFactor: Equatable, Sendable, Identifiable {
    public enum Kind: String, CaseIterable, Sendable {
        // Declaration order is the tie order.
        case hours, age, years, setting, directCare, sex, staffing, shift, breaks

        public var title: String {
            switch self {
            case .hours: return "Hours per week"
            case .age: return "Age"
            case .years: return "Years in nursing"
            case .setting: return "Where you work"
            case .directCare: return "Direct patient care"
            case .sex: return "Sex"
            case .staffing: return "Patients per nurse"
            case .shift: return "Shift length"
            case .breaks: return "Breaks on shift"
            }
        }

        /// What "typical" means for this factor.
        public var typical: String {
            switch self {
            case .hours: return "Compared with 40 hours a week."
            case .age: return "Compared with age 45."
            case .years: return "Compared with 15 years in nursing."
            case .setting: return "Compared with working in a hospital."
            case .directCare: return "Compared with mostly direct patient care."
            case .sex: return "Compared with the mix of US nurses."
            case .staffing: return "Compared with about 6 patients per nurse."
            case .shift: return "Compared with the usual mix of shift lengths."
            case .breaks: return "Compared with the usual mix of break access."
            }
        }
    }

    public let kind: Kind
    public let term: Double
    public var multiplier: Double { exp(term) }
    public var id: String { kind.rawValue }

    /// "about 1.4 times the odds" (two significant figures).
    public var phrase: String { "about \(NurseMap.twoSignificant(multiplier)) times the odds" }
}

/// Everything the map shows for one set of answers.
public struct NurseMapEvaluation: Equatable, Sendable {
    public let linearPredictor: Double
    /// Work-pattern likelihood, 0...1.
    public let likelihood: Double
    /// 0...100 among US nurses.
    public let percentile: Double
    /// 0...100.
    public let cbiScore: Double
    public let level: NurseMapLevel
    public let plan: [NurseMapPlanStep]
    /// All factors that apply, strongest first.
    public let factors: [NurseMapFactor]

    /// Factors worth listing: multiplier below 0.95 or above 1.05, at most five.
    /// Empty means "Close to typical".
    public var shownFactors: [NurseMapFactor] {
        Array(factors.filter { $0.multiplier < 0.95 || $0.multiplier > 1.05 }.prefix(5))
    }
}

public extension NurseMapEvaluation {
    /// Rebuilds a saved result's screen: its numbers, plus factors from the saved profile.
    init(result: NurseMapResult, profile: NurseProfile, model: NurseMapModel = .bundled) {
        let fit = NurseMap.likelihood(profile, model: model)
        self.init(linearPredictor: fit.linearPredictor, likelihood: result.likelihood,
                  percentile: result.percentile, cbiScore: result.cbiScore, level: result.level,
                  plan: NurseMap.plan(result.level), factors: fit.factors)
    }
}

/// Which questions a result came from (docs/NURSE-MAP.md section 12).
public enum NurseMapCheck: String, Codable, CaseIterable, Sendable {
    /// 9 questions: 5 about work and items 1, 2, 5 and 7.
    case quick
    /// 17 questions: all 9 about work, all 7 items and the national comparison question.
    case full

    public var title: String {
        switch self {
        case .quick: return "Quick check"
        case .full: return "Full check"
        }
    }

    /// The line under the title on the choice screen.
    public var line: String {
        switch self {
        case .quick: return "9 questions, about a minute. Nearly as accurate."
        case .full: return "17 questions, about 3 minutes. The most accurate, and it unlocks shift, break and staffing advice."
        }
    }

    /// The feelings items this check asks, as indices into the 7.
    public var items: [Int] {
        switch self {
        case .quick: return NurseMap.quickItems
        case .full: return Array(0..<7)
        }
    }

    /// True when the check ends with the national comparison question.
    public var asksComparison: Bool { self == .full }

    /// The check a new set of questions starts on: the free snapshot starts on the Quick
    /// check, a retake on the check used last time, and a first map on the Full check.
    public static func starting(last: NurseMapCheck?, isSnapshot: Bool) -> NurseMapCheck {
        if isSnapshot { return .quick }
        return last ?? .full
    }

    /// "From a Quick check" on the Where you are card, and its link.
    public static let fromQuickCheck = "From a Quick check"
    public static let takeFullCheck = "Take the Full check for the most accurate map"
}

/// One saved result. The last 24 are kept on the phone.
public struct NurseMapResult: Codable, Equatable, Sendable {
    public var date: Date
    public var cbiScore: Double
    public var likelihood: Double
    public var percentile: Double
    public var level: NurseMapLevel
    /// The national comparison answer (index 0..4), if given.
    public var comparison: Int?
    /// Which check the answers came from. Results saved before the Quick check are Full checks.
    public var check: NurseMapCheck

    public init(date: Date, cbiScore: Double, likelihood: Double, percentile: Double,
                level: NurseMapLevel, comparison: Int? = nil, check: NurseMapCheck = .full) {
        self.date = date
        self.cbiScore = cbiScore
        self.likelihood = likelihood
        self.percentile = percentile
        self.level = level
        self.comparison = comparison
        self.check = check
    }

    public init(_ evaluation: NurseMapEvaluation, date: Date, comparison: Int? = nil, check: NurseMapCheck = .full) {
        self.init(date: date, cbiScore: evaluation.cbiScore, likelihood: evaluation.likelihood,
                  percentile: evaluation.percentile, level: evaluation.level, comparison: comparison, check: check)
    }

    private enum CodingKeys: String, CodingKey {
        case date, cbiScore, likelihood, percentile, level, comparison, check
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        date = try c.decode(Date.self, forKey: .date)
        cbiScore = try c.decode(Double.self, forKey: .cbiScore)
        likelihood = try c.decode(Double.self, forKey: .likelihood)
        percentile = try c.decode(Double.self, forKey: .percentile)
        level = try c.decode(NurseMapLevel.self, forKey: .level)
        comparison = try c.decodeIfPresent(Int.self, forKey: .comparison)
        // Results saved before the Quick check have no check: they were all Full checks.
        let raw: String? = try c.decodeIfPresent(String.self, forKey: .check)
        check = raw.flatMap(NurseMapCheck.init(rawValue:)) ?? .full
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(date, forKey: .date)
        try c.encode(cbiScore, forKey: .cbiScore)
        try c.encode(likelihood, forKey: .likelihood)
        try c.encode(percentile, forKey: .percentile)
        try c.encode(level, forKey: .level)
        try c.encodeIfPresent(comparison, forKey: .comparison)
        try c.encode(check, forKey: .check)
    }
}

public enum NurseMap {
    public static let keptResults = 24
    public static let retakeAfterDays = 14

    /// The Copenhagen Burnout Inventory work-related items, shown exactly.
    public static let questions: [String] = [
        "Do you feel worn out at the end of the working day?",
        "Are you exhausted in the morning at the thought of another day at work?",
        "Do you feel that every working hour is tiring for you?",
        "Do you have enough energy for family and friends during leisure time?",
        "Is your work emotionally exhausting?",
        "Does your work frustrate you?",
        "Do you feel burnt out because of your work?"
    ]
    /// Helper line under a question, by index.
    public static let questionHelp: [Int: String] = [1: "Or before your next shift."]
    public static let frequencyAnswers = ["Never or almost never", "Seldom", "Sometimes", "Often", "Always"]
    public static let degreeAnswers = ["To a very low degree", "To a low degree", "Somewhat",
                                       "To a high degree", "To a very high degree"]
    public static let comparisonQuestion = "Over the past month, how often have you felt burned out from your work?"

    /// The answer labels for question `index` (0..6).
    public static func answers(forQuestion index: Int) -> [String] {
        index < 4 ? frequencyAnswers : degreeAnswers
    }

    public static let crisisMessage = "If you are in crisis or thinking about harming yourself, call or text 988 in the US, or your local emergency number."

    // MARK: Up axis

    /// Mean of the answered item scores (25 per step; item 4 reversed). 0...100.
    /// An item not asked (nil, the Quick check) is left out; at least 4 must be answered.
    public static func cbiScore(_ answers: [Int?]) throws -> Double {
        guard answers.count == 7 else { throw NurseMapError.answersNeeded }
        var total = 0.0
        var given = 0
        for (i, answer) in answers.enumerated() {
            guard let a = answer else { continue }
            guard (0...4).contains(a) else { throw NurseMapError.answerOutOfRange }
            total += i == 3 ? Double(100 - 25 * a) : Double(25 * a)
            given += 1
        }
        guard given >= minimumAnswers else { throw NurseMapError.answersNeeded }
        return total / Double(given)
    }

    // MARK: Quick check (docs/NURSE-MAP.md section 12)

    /// At least this many of the 7 items must be answered.
    public static let minimumAnswers = 4
    /// The Quick check's items, as indices into the 7: items 1, 2, 5 and 7.
    public static let quickItems = [0, 1, 4, 6]
    /// Weighted median of age minus years in nursing (NSSRN 2022), for a Quick check without years.
    public static let quickAgeMinusYears = 27

    /// The Quick check's 4 answers placed into the 7-item list, nil elsewhere.
    public static func quickAnswers(_ four: [Int]) throws -> [Int?] {
        guard four.count == quickItems.count else { throw NurseMapError.answersNeeded }
        var out: [Int?] = Array(repeating: nil, count: 7)
        for (k, i) in quickItems.enumerated() { out[i] = four[k] }
        return out
    }

    /// A full profile from the Quick check's work questions. Direct care is assumed unless the
    /// setting is not patient-facing; shift, breaks and staffing stay unknown. Without
    /// `yearsInNursing`, it is age minus `quickAgeMinusYears`, kept to 0...50.
    public static func quickProfile(sex: NurseSex, age: Int, hoursPerWeek: Int, setting: NurseSetting,
                                    yearsInNursing: Int? = nil) -> NurseProfile {
        let years: Int = yearsInNursing ?? min(max(age - quickAgeMinusYears, 0), 50)
        return NurseProfile(sex: sex, age: age, yearsInNursing: years, hoursPerWeek: hoursPerWeek,
                            setting: setting, directCare: setting != .notPatientFacing,
                            shiftLength: nil, breaks: .unknown, patientsPerNurse: nil)
    }

    /// The Quick check's profile from the answers the user gave on its work page.
    public static func quickProfile(from profile: NurseProfile) -> NurseProfile {
        quickProfile(sex: profile.sex, age: profile.age, hoursPerWeek: profile.hoursPerWeek,
                     setting: profile.setting, yearsInNursing: profile.yearsInNursing)
    }

    /// The profile to save after a Quick check. The 5 work answers come from `answered`; a
    /// saved profile keeps what an earlier check already knew (direct care, shift length,
    /// breaks, patients per nurse), and only what isn't known is filled in as `quickProfile`
    /// does. With no saved profile this is `quickProfile(from: answered)` exactly.
    public static func quickProfile(from answered: NurseProfile, saved: NurseProfile?) -> NurseProfile {
        var merged = quickProfile(from: answered)
        guard let saved else { return merged }
        merged.directCare = saved.directCare
        merged.shiftLength = saved.shiftLength ?? merged.shiftLength
        merged.breaks = saved.breaks != .unknown ? saved.breaks : merged.breaks
        merged.patientsPerNurse = saved.patientsPerNurse ?? merged.patientsPerNurse
        return merged
    }

    /// The published band name for a score: "low", "moderate", "high" or "severe".
    public static func scoreBand(_ score: Double) -> String {
        if score < 50 { return "low" }
        if score < 75 { return "moderate" }
        if score < 100 { return "high" }
        return "severe"
    }

    /// "Studies using this questionnaire call scores of 50 to 74 moderate."
    public static func scoreBandSentence(_ score: Double) -> String {
        switch scoreBand(score) {
        case "low": return "Studies using this questionnaire call scores under 50 low."
        case "moderate": return "Studies using this questionnaire call scores of 50 to 74 moderate."
        case "high": return "Studies using this questionnaire call scores of 75 to 99 high."
        default: return "Studies using this questionnaire call a score of 100 severe."
        }
    }

    // MARK: Across axis

    private static func clamp(_ x: Double, _ lo: Double, _ hi: Double) -> Double { min(max(x, lo), hi) }
    private static func flag(_ b: Bool) -> Double { b ? 1 : 0 }

    /// Linear predictor, likelihood and factors (strongest first; ties keep Kind order).
    public static func likelihood(_ profile: NurseProfile, model: NurseMapModel = .bundled)
        -> (linearPredictor: Double, likelihood: Double, factors: [NurseMapFactor]) {
        let s = model.survey
        let c = model.centering
        let share = s.femaleShare
        let xFemale: Double
        switch profile.sex {
        case .female: xFemale = 1
        case .male: xFemale = 0
        case .other: xFemale = share
        }
        let a = (clamp(Double(profile.age), 20, 79) - 45) / 10
        let y10 = (clamp(Double(profile.yearsInNursing), 0, 45) - 15) / 10
        let h = clamp(Double(profile.hoursPerWeek), 0, 80)
        let to40 = (min(h, 40) - 36) / 10
        let over40 = max(h - 40, 0) / 10
        let xHospital = flag(profile.setting == .hospital)
        let xInpatient = flag(profile.setting == .otherInpatient)
        let xOutpatient = flag(profile.setting == .outpatient)
        let care = flag(profile.directCare)

        var lp = s.beta("const")
        lp += s.beta("female") * xFemale
        lp += s.beta("age10") * a
        lp += s.beta("age10_sq") * a * a
        lp += s.beta("years10") * y10
        lp += s.beta("hours_to40_10") * to40
        lp += s.beta("hours_over40_10") * over40
        lp += s.beta("hospital") * xHospital
        lp += s.beta("inpatient_other") * xInpatient
        lp += s.beta("outpatient") * xOutpatient
        lp += s.beta("patient_care") * care

        var terms: [NurseMapFactor.Kind: Double] = [:]
        terms[.hours] = s.beta("hours_to40_10") * ((min(h, 40) - 40) / 10) + s.beta("hours_over40_10") * over40
        terms[.age] = s.beta("age10") * a + s.beta("age10_sq") * a * a
        terms[.years] = s.beta("years10") * y10
        let settingSum = s.beta("hospital") * xHospital + s.beta("inpatient_other") * xInpatient
            + s.beta("outpatient") * xOutpatient
        terms[.setting] = settingSum - s.beta("hospital")
        terms[.directCare] = s.beta("patient_care") * (care - 1)
        terms[.sex] = s.beta("female") * (xFemale - share)

        if let n = profile.patientsPerNurse {
            let off = model.logOR("staffing") * (clamp(Double(n), 1, 12) - c.staffingPatients)
            lp += off
            terms[.staffing] = off
        }
        if let shift = profile.shiftLength {
            let off12 = model.logOR("shift12") * (flag(shift == .twelvePlus) - c.shift12Share)
            let off10 = model.logOR("shift10") * (flag(shift == .about10) - c.shift10Share)
            let off = off12 + off10
            lp += off
            terms[.shift] = off
        }
        if profile.breaks != .unknown {
            let offR = model.logOR("breaksRarely") * (flag(profile.breaks == .rarelyNever) - c.breaksRarelyShare)
            let offS = model.logOR("breaksSometimes") * (flag(profile.breaks == .sometimes) - c.breaksSometimesShare)
            let off = offR + offS
            lp += off
            terms[.breaks] = off
        }

        let p = 1 / (1 + exp(-lp))
        let present: [(Int, NurseMapFactor)] = NurseMapFactor.Kind.allCases.enumerated().compactMap { i, kind in
            terms[kind].map { (i, NurseMapFactor(kind: kind, term: $0)) }
        }
        let sorted = present.sorted { l, r in
            let la = abs(l.1.term), ra = abs(r.1.term)
            return la != ra ? la > ra : l.0 < r.0
        }
        return (lp, p, sorted.map(\.1))
    }

    /// Where `p` falls among US nurses' survey-model estimates, 0...100.
    public static func percentile(_ p: Double, quantiles q: [Double]) -> Double {
        guard q.count == 101 else { return 0 }
        if p <= q[0] { return 0 }
        if p >= q[100] { return 100 }
        var i = 0
        for j in 0..<100 where q[j] <= p { i = j }
        return Double(i) + (p - q[i]) / (q[i + 1] - q[i])
    }

    public static func level(score: Double, percentile: Double) -> NurseMapLevel {
        var raw: Int
        if score < 35 { raw = 1 } else if score < 50 { raw = 2 } else if score < 75 { raw = 3 } else { raw = 4 }
        if percentile >= 75 && raw <= 2 { raw += 1 }
        return NurseMapLevel(rawValue: raw) ?? .heavy
    }

    /// Each level keeps the steps below it and puts its own first.
    public static func plan(_ level: NurseMapLevel) -> [NurseMapPlanStep] {
        NurseMapLevel.allCases.reversed().filter { $0 <= level }.flatMap(\.addedSteps)
    }

    public static func evaluate(profile: NurseProfile, answers: [Int?],
                                model: NurseMapModel = .bundled) throws -> NurseMapEvaluation {
        guard profile.isValid else { throw NurseMapError.profileOutOfRange }
        let score = try cbiScore(answers)
        let fit = likelihood(profile, model: model)
        let pct = percentile(fit.likelihood, quantiles: model.survey.quantiles)
        let lvl = level(score: score, percentile: pct)
        return NurseMapEvaluation(linearPredictor: fit.linearPredictor, likelihood: fit.likelihood,
                                  percentile: pct, cbiScore: score, level: lvl, plan: plan(lvl),
                                  factors: fit.factors)
    }

    // MARK: Display helpers

    /// Rounds half away from zero, as the spec asks.
    public static func whole(_ x: Double) -> Int { Int(x.rounded(.toNearestOrAwayFromZero)) }

    /// Two significant figures without trailing zeros: 1.4, 0.72, 2.
    public static func twoSignificant(_ x: Double) -> String {
        guard x > 0, x.isFinite else { return "0" }
        let digits = max(0, 1 - Int(floor(log10(x))))
        let scale = pow(10, Double(digits))
        let rounded = (x * scale).rounded(.toNearestOrAwayFromZero) / scale
        var text = String(format: "%.\(digits)f", rounded)
        if text.contains(".") {
            while text.hasSuffix("0") { text.removeLast() }
            if text.hasSuffix(".") { text.removeLast() }
        }
        return text
    }

    /// The map's spoken summary.
    public static func accessibilitySummary(_ e: NurseMapEvaluation) -> String {
        "Your score is \(whole(e.cbiScore)) of 100 and your work-pattern likelihood is \(whole(e.likelihood * 100))%, higher than about \(whole(e.percentile))% of US nurses. Level \(e.level.rawValue): \(e.level.name)."
    }

    /// Adds a result, keeping the newest `keptResults` in date order.
    public static func appending(_ result: NurseMapResult, to results: [NurseMapResult]) -> [NurseMapResult] {
        let all = (results + [result]).sorted { $0.date < $1.date }
        return Array(all.suffix(keptResults))
    }

    /// True when the last result is at least 14 days old. No result means no prompt.
    public static func isRetakeDue(lastResult: Date?, now: Date, calendar: Calendar = .current) -> Bool {
        guard let last = lastResult else { return false }
        return DayKey(now, calendar: calendar).days(since: DayKey(last, calendar: calendar)) >= retakeAfterDays
    }
}

// MARK: - Research chart data (docs/NURSE-MAP.md §6)

public struct NurseMapCurvePoint: Equatable, Sendable, Identifiable {
    public let patients: Int
    public let odds: Double
    public let low: Double
    public let high: Double
    public var id: Int { patients }
}

public extension NurseMapModel {
    /// Odds of high burnout against 4 patients per nurse, for 4...10, with the 95% band.
    func staffingCurve() -> [NurseMapCurvePoint] {
        guard let f = metaFactor("staffing") else { return [] }
        return (4...10).map { n in
            let d = Double(n - 4)
            return NurseMapCurvePoint(patients: n, odds: exp(f.logOR * d),
                                      low: exp(log(f.lo) * d), high: exp(log(f.hi) * d))
        }
    }

    /// The US median work-pattern likelihood (0...1).
    var medianLikelihood: Double { survey.quantiles.count == 101 ? survey.quantiles[50] : 0.5 }
    /// The 75th percentile work-pattern likelihood (0...1).
    var upperQuartileLikelihood: Double { survey.quantiles.count == 101 ? survey.quantiles[75] : 0.6 }

    /// The 2021 answer shares in survey order.
    func comparisonShares(year: Int = 2021) -> [Double] {
        guard let row = survey.prevalence.first(where: { $0.year == year }) else { return [] }
        return NurseMapModel.comparisonAnswers.map { row.distribution[$0] ?? 0 }
    }
}
