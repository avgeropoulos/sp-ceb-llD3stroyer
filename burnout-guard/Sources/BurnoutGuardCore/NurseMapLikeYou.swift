import Foundation

// "Nurses like you" (docs/NURSE-MAP.md §13): the national survey's share of nurses of the
// user's sex and age band who felt burned out a few times a week or more in 2021.
// A port of nurses_like_you in tools/nurse_map_engine.py; golden cases in likeYouCases.

public struct NursesLikeYou: Equatable, Sendable {
    /// The age band's label, for example "40 to 49".
    public let band: String
    public let share: Double
    public let lo: Double
    public let hi: Double
    /// The other sex's share in the same band; nil for "other".
    public let otherShare: Double?
    public let text: String

    /// The small note shown under the line.
    public static let note = "A national survey figure, not a prediction about you."
}

extension NurseMap {
    /// nil when the model has no survey.bySexAge table or no band covers the age.
    public static func nursesLikeYou(sex: NurseSex, age: Int, model: NurseMapModel = .bundled) -> NursesLikeYou? {
        guard let rows = model.survey.bySexAge,
              let row = rows.first(where: { age >= $0.minAge && ($0.maxAge == nil || age <= $0.maxAge!) })
        else { return nil }
        let band = row.label.prefix(1).lowercased() + row.label.dropFirst()
        let me: NurseMapModel.SexAgeShare
        let other: NurseMapModel.SexAgeShare?
        let who: String
        let otherWho: String
        switch sex {
        case .female: (me, other, who, otherWho) = (row.women, row.men, "women nurses", "men")
        case .male: (me, other, who, otherWho) = (row.men, row.women, "men nurses", "women")
        case .other: (me, other, who, otherWho) = (row.all, nil, "nurses", "")
        }
        let ages = band.hasPrefix("under") ? band : "aged " + band
        var text = "Among US \(who) \(ages), \(likeYouPercent(me.high))% felt burned out a few times a week or more in 2021"
        if let other {
            text += " (\(otherWho) the same age: \(likeYouPercent(other.high))%)."
        } else {
            text += "."
        }
        return NursesLikeYou(band: row.label, share: me.high, lo: me.lo, hi: me.hi,
                             otherShare: other?.high, text: text)
    }

    /// int(100 * x + 0.5), as in the Python reference.
    static func likeYouPercent(_ x: Double) -> Int { Int(100 * x + 0.5) }
}
