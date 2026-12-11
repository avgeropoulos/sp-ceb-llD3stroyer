import SwiftUI

struct WhatIfDetailView: View {
    @Environment(AppModel.self) private var model
    let kind: WhatIfKind

    private var result: WhatIf { model.whatIf(kind) }

    /// The days-per-week pair shown on the steppers: the user's choice, else the engine's defaults.
    private var days: (current: Int, target: Int)? {
        if let chosen = model.whatIfDays[kind] { return chosen }
        if case .ready(let r) = result, let c = r.currentDays, let t = r.targetDays { return (c, t) }
        return nil
    }

    private var description: String {
        switch kind {
        case .lunch:
            return AppInfo.isNurse ? "Step away from the unit for a real meal break on shift."
                                   : "Step away from work for a real lunch break."
        case .downtime: return "Have an evening with work properly switched off."
        case .breathing: return "Finish the one-minute breathing exercise."
        case .sleep:
            if case .ready(let r) = result, let k = r.sleepStep, k < 1 {
                return "Rate your sleep a little better on the 1 to 5 scale."
            }
            return "Rate your sleep one point better on the 1 to 5 scale."
        }
    }

    private var nowLabel: String {
        AppInfo.isNurse && kind == .lunch ? "Shifts a week with a break now" : "Days a week now"
    }

    private var aimLabel: String {
        AppInfo.isNurse && kind == .lunch ? "Shifts a week you'd aim for" : "Days a week you'd aim for"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(description)
                    .font(.title3)

                if kind != .sleep, let days {
                    VStack(spacing: 10) {
                        Stepper("\(nowLabel): \(days.current)", value: Binding(
                            get: { days.current },
                            set: { model.whatIfDays[kind] = ($0, max(days.target, $0)) }
                        ), in: 0...7)
                        Stepper("\(aimLabel): \(days.target)", value: Binding(
                            get: { days.target },
                            set: { model.whatIfDays[kind] = (days.current, max($0, days.current)) }
                        ), in: days.current...7)
                    }
                    .card()
                }

                statusCard

                VStack(alignment: .leading, spacing: 10) {
                    Text("What research found")
                        .font(.headline)
                    ForEach(EvidenceLibrary.tagged(kind.evidenceTag)) { entry in
                        EvidenceRow(entry: entry)
                    }
                }
                .card()

                WellnessDisclaimer()
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle(kind.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private var statusCard: some View {
        switch result {
        case .ready(let r):
            ReadyEstimate(kind: kind, estimate: r)
        case .needMoreData(let have, _):
            notice("This needs 10 check-ins from your last 30 days. You have \(have).")
        case .stale:
            notice("Check in today to bring this up to date.")
        case .needMoreOfEach(let with, let without, _):
            notice("This needs at least 5 days with downtime and 5 without. You have \(with) and \(without).")
        case .needMoreHistory(let have, _):
            notice("This needs 14 check-ins from the last 90 days. You have \(have).")
        case .needMoreVariety(let have, _):
            notice("This needs at least 3 different sleep ratings. You have \(have).")
        case .alreadyEveryDay:
            notice("You already do this every day. Nice.")
        case .alreadyAtTop:
            notice("Your sleep ratings are already at the top of the scale.")
        case .noClearPattern:
            notice("Your own check-ins don't show a clear pattern for this yet. Here is what research found.")
        }
    }

    private func notice(_ text: String) -> some View {
        Text(text).card()
    }
}

private struct ReadyEstimate: View {
    let kind: WhatIfKind
    let estimate: WhatIfEstimate

    private var sourceLine: String {
        switch estimate.source {
        case .research: return "Based on published research. Your own check-ins will sharpen this."
        case .researchPlusYours: return "Based on published research and \(estimate.n1 + estimate.n0) of your own days."
        case .yours: return "Based on the pattern in your own check-ins."
        }
    }

    /// Shiftbloom says "day score" (docs/SHIFTBLOOM-FIRST-WEEK.md C.8).
    private var averageLine: String {
        let now: Int = whole(estimate.averageNow)
        return AppInfo.isNurse ? FirstWeek.whatIfAverage(now)
            : "Your average strain over your last 30 days of check-ins: \(now)."
    }

    private func points(_ value: Double) -> String {
        value < 10 ? String(format: "%.1f", value) : "\(whole(value))"
    }

    var body: some View {
        let low = whole(min(estimate.averageAfterLow, estimate.averageAfterHigh))
        let high = whole(max(estimate.averageAfterLow, estimate.averageAfterHigh))
        VStack(alignment: .leading, spacing: 10) {
            Text(averageLine)
            Text("With this change: about \(whole(estimate.averageAfter)) (likely between \(low) and \(high)).")
                .font(.headline)
            Text("Heavier-than-usual days in a month: about \(whole(estimate.heavierNow)) now, about \(whole(estimate.heavierAfter)) with this change.")
            Text(sourceLine)
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)
            if estimate.source != .yours {
                Text("Studies measured short breaks or breathing practice against fatigue or stress, not this score, so the estimate assumes the effect on you is somewhere between none and the size seen in studies, most likely about half.")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
            }
            if let direct = estimate.directShare {
                Text("About \(points(direct)) points of this comes straight from how the score is built; the rest is how your other answers tend to differ.")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
            }
            Text("An estimate, not a promise. Patterns in your own check-ins are not proof of cause.")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.secondaryText)
        }
        .card()
    }
}
