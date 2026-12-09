import Foundation

// The numbers behind the burnout map (docs/NURSE-MAP.md), bundled as
// Resources/nurse-map-model.json. It is a copy of evidence/nurse-map/model.json,
// built by tools/nurse_map_analysis.py; edit that, not this file.

public struct NurseMapModel: Decodable, Equatable, Sendable {
    public struct Coefficient: Decodable, Equatable, Sendable {
        public let beta: Double
        public let se: Double
    }

    /// One bar of a "share who felt burned out a few times a week or more" chart.
    public struct Group: Decodable, Equatable, Sendable {
        public let label: String
        public let n: Int
        public let high: Double
    }

    public struct Prevalence: Decodable, Equatable, Sendable {
        public let year: Int
        public let n: Int
        public let high: Double
        /// Keyed by the survey's answer labels (see NurseMapModel.comparisonAnswers).
        public let distribution: [String: Double]
    }

    public struct Calibration: Decodable, Equatable, Sendable {
        public let decile: Int
        public let predicted: Double
        public let observed: Double
    }

    /// One sex's share in an age band of survey.bySexAge, with its 95% interval.
    public struct SexAgeShare: Decodable, Equatable, Sendable {
        public let n: Int
        public let high: Double
        public let lo: Double
        public let hi: Double
    }

    /// One age band of survey.bySexAge (docs/NURSE-MAP.md §13). maxAge is nil for the top band.
    public struct SexAgeRow: Decodable, Equatable, Sendable {
        public let label: String
        public let minAge: Int
        public let maxAge: Int?
        public let women: SexAgeShare
        public let men: SexAgeShare
        public let all: SexAgeShare
    }

    public struct Survey: Decodable, Equatable, Sendable {
        public let name: String
        public let publisher: String
        public let url: String
        public let outcome: String
        public let respondents: Int
        public let modelled: Int
        public let femaleShare: Double
        public let prevalence: [Prevalence]
        public let byAgeGroup: [Group]
        public let byYearsInNursing: [Group]
        public let bySetting: [Group]
        public let byWeeklyHours: [Group]
        public let bySex: [Group]
        /// Optional so an older model file still decodes; "Nurses like you" is hidden without it.
        public let bySexAge: [SexAgeRow]?
        public let coefficients: [String: Coefficient]
        public let auc: Double
        public let cvAuc: [Double]
        public let calibration: [Calibration]
        /// 101 non-decreasing values: q[0] the minimum, q[100] the maximum.
        public let quantiles: [Double]

        public func beta(_ name: String) -> Double { coefficients[name]?.beta ?? 0 }
    }

    public struct Study: Decodable, Equatable, Sendable, Identifiable {
        public let id: String
        public let label: String
        public let nurses: Int?
        public let or: Double
        public let lo: Double
        public let hi: Double
        public let weight: Double
        public let outcome: String
        public let whereFound: String
        public let citation: String
        public let url: String

        enum CodingKeys: String, CodingKey {
            case id, label, nurses, or, lo, hi, weight, outcome, citation, url
            case whereFound = "where"
        }
    }

    /// One pooled factor of the meta-analysis.
    public struct MetaFactor: Decodable, Equatable, Sendable, Identifiable {
        public let id: String
        public let label: String
        public let unit: String
        public let k: Int
        public let logOR: Double
        public let se: Double
        public let or: Double
        public let lo: Double
        public let hi: Double
        public let tau2: Double
        public let i2: Double
        public let q: Double
        public let studies: [Study]
    }

    public struct Centering: Decodable, Equatable, Sendable {
        public let staffingPatients: Double
        public let staffingSource: String
        public let shift12Share: Double
        public let shift10Share: Double
        public let shiftSource: String
        public let breaksRarelyShare: Double
        public let breaksSometimesShare: Double
        public let breaksSource: String
    }

    public struct Intervention: Decodable, Equatable, Sendable, Identifiable {
        public let id: String
        public let plan: [String]
        public let wording: String
        public let figure: String
        public let design: String
        public let citation: String
        public let url: String

        /// "Musker et al., 2024" style label.
        public var shortSource: String { EvidenceLibrary.shortSource(citation) }
    }

    /// Inputs for the "Where you could be" projections (docs/NURSE-MAP.md §9).
    public struct Projection: Decodable, Equatable, Sendable {
        /// Work-related burnout score SD among nurses (score points per unit of g).
        public let scoreSD: Double
        public let scoreSDSource: String
        public let scoreSDCitation: String
        public let scoreSDUrl: String
        /// Pooled program effect (Hedges' g) and its 95% interval.
        public let programG: Double
        public let programGLo: Double
        public let programGHi: Double
        /// Id of the intervention entry the program effect comes from.
        public let programSource: String
        /// Weeks over which the change builds, then holds.
        public let rampWeeks: Double
        public let rampSource: String
        /// Weeks shown on the chart (0 through this).
        public let horizonWeeks: Int
        /// Practice days a week that count as the full program dose.
        public let referenceDaysPerWeek: Double
        public let referenceDaysSource: String
        /// sqrt(3)/pi: turns a log odds ratio into an effect size (Chinn 2000).
        public let oddsToEffectSize: Double
        public let oddsToEffectSizeSource: String
        public let oddsToEffectSizeCitation: String
        public let oddsToEffectSizeUrl: String
    }

    public let version: Int
    public let checkedOn: String
    public let survey: Survey
    public let meta: [MetaFactor]
    public let centering: Centering
    public let interventions: [Intervention]
    public let projection: Projection

    /// The national survey's own answers, in order (index 0..4).
    public static let comparisonAnswers = ["Never", "A few times a year", "A few times a month",
                                           "A few times a week", "Every day"]

    public func metaFactor(_ id: String) -> MetaFactor? { meta.first { $0.id == id } }

    /// Pooled log odds ratio; 0 if the factor is missing.
    public func logOR(_ id: String) -> Double { metaFactor(id)?.logOR ?? 0 }

    public func intervention(_ id: String) -> Intervention? { interventions.first { $0.id == id } }

    /// Evidence for one plan step.
    public func interventions(forStep step: String) -> [Intervention] {
        interventions.filter { $0.plan.contains(step) }
    }

    public static func decode(_ data: Data) throws -> NurseMapModel {
        try JSONDecoder().decode(NurseMapModel.self, from: data)
    }

    /// The copy built into the app.
    public static let bundled: NurseMapModel = {
        #if SWIFT_PACKAGE
        let bundle = Bundle.module
        #else
        let bundle = Bundle.main
        #endif
        guard let url = bundle.url(forResource: "nurse-map-model", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let model = try? NurseMapModel.decode(data) else {
            fatalError("nurse-map-model.json is missing from the app; copy evidence/nurse-map/model.json")
        }
        return model
    }()
}
