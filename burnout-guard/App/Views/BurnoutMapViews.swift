import SwiftUI

// The burnout map (Nurse Burnout Guard only). Spec: docs/NURSE-MAP.md.
// The numbers come from BurnoutGuardCore/NurseMap.swift; everything stays on the phone.

extension NurseMapLevel {
    /// Soft level colours: green, yellow, orange, red-orange (never alarm red).
    var color: Color {
        switch self {
        case .steady: return Color(red: 0.36, green: 0.66, blue: 0.42)
        case .watch: return Color(red: 0.90, green: 0.74, blue: 0.24)
        case .strained: return Color(red: 0.93, green: 0.55, blue: 0.24)
        case .heavy: return Color(red: 0.88, green: 0.40, blue: 0.27)
        }
    }
}

// MARK: - Entry points

/// The card on Today, below the Unwind card.
struct BurnoutMapCard: View {
    @Environment(AppModel.self) private var model

    private var latest: NurseMapResult? { model.nurseMapResults.last }

    var body: some View {
        NavigationLink {
            BurnoutMapHome()
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                NurseIllustration(kind: .map, maxHeight: 150)
                Text("Where am I on the burnout map?")
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                BurnoutMapCardDetail(latest: latest, retakeDue: model.isMapRetakeDue)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .card()
    }
}

private struct BurnoutMapCardDetail: View {
    let latest: NurseMapResult?
    let retakeDue: Bool

    private var lastLine: String {
        guard let latest else { return "" }
        let when: String = latest.date.formatted(date: .abbreviated, time: .omitted)
        return "Last time (\(when)): level \(latest.level.rawValue), \(latest.level.name)."
    }

    var body: some View {
        if latest == nil {
            Text("Seven questions about how you feel and a few about your work. About 2 minutes.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.leading)
        } else {
            VStack(alignment: .leading, spacing: 6) {
                Text(lastLine)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if retakeDue {
                    Label("It's been two weeks. Want to check in on your map again?", systemImage: "arrow.clockwise")
                        .font(.subheadline)
                        .foregroundStyle(Theme.accent)
                }
            }
            .multilineTextAlignment(.leading)
        }
    }
}

/// The row in Trends.
struct BurnoutMapTrendsRow: View {
    @Environment(AppModel.self) private var model

    private var detail: String {
        guard let last = model.nurseMapResults.last else { return "Not taken yet" }
        return "Level \(last.level.rawValue), \(last.level.name)"
    }

    var body: some View {
        NavigationLink {
            BurnoutMapHome()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "map")
                    .foregroundStyle(Theme.accent)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Burnout map")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text(detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .card()
    }
}

// MARK: - The map screen

/// Shows the latest result, or an introduction before the first one.
struct BurnoutMapHome: View {
    @Environment(AppModel.self) private var model
    @State private var askingQuestions = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let evaluation = model.latestMapEvaluation {
                    BurnoutMapResultView(evaluation: evaluation, history: model.nurseMapResults,
                                         comparison: model.nurseMapResults.last?.comparison)
                    Button("Retake the questions") { askingQuestions = true }
                        .buttonStyle(PrimaryButtonStyle())
                } else {
                    BurnoutMapIntro { askingQuestions = true }
                }
                NavigationLink("How this works") { BurnoutMapHowItWorks() }
                    .font(.headline)
                WellnessDisclaimer()
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle("Burnout map")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $askingQuestions) {
            BurnoutMapQuestionsView()
        }
    }
}

private struct BurnoutMapIntro: View {
    let start: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            NurseIllustration(kind: .map, maxHeight: 170)
            Text("Where am I on the burnout map?")
                .font(.title2.weight(.semibold))
            Text("Answer a few questions about your work and seven about how you've been feeling. The map shows where your answers sit compared with research on US nurses, and gives you a plan to match. About 2 minutes.")
            Text("Your answers stay on this phone. The map is a reflection tool, not a diagnosis.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button("Start", action: start)
                .buttonStyle(PrimaryButtonStyle())
        }
        .card()
    }
}

/// The map, level card, plan, factors and national comparison for one result.
struct BurnoutMapResultView: View {
    let evaluation: NurseMapEvaluation
    let history: [NurseMapResult]
    let comparison: Int?

    /// Up to six earlier results, oldest first (the newest is the dot itself).
    private var trail: [NurseMapResult] {
        Array(history.dropLast().suffix(6))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            BurnoutMapPlot(evaluation: evaluation, trail: trail)
                .card()
            LevelCard(evaluation: evaluation)
            WhatHelpsMapButton()
            MapProjectionCard()
            if evaluation.level == .heavy {
                CrisisNotice()
            }
            MapPlanList(plan: evaluation.plan)
            WhyYouAreHere(evaluation: evaluation)
            NationalComparison(comparison: comparison, percentile: evaluation.percentile)
        }
    }
}

private struct LevelCard: View {
    let evaluation: NurseMapEvaluation

    private var heading: String { "Level \(evaluation.level.rawValue): \(evaluation.level.name)" }
    private var scoreLine: String {
        "Your score: \(NurseMap.whole(evaluation.cbiScore)) of 100. \(NurseMap.scoreBandSentence(evaluation.cbiScore))"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Circle()
                    .fill(evaluation.level.color)
                    .frame(width: 14, height: 14)
                    .accessibilityHidden(true)
                Text(heading)
                    .font(.title3.weight(.semibold))
            }
            Text(evaluation.level.message)
            Text(scoreLine)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .card()
    }
}

/// Shown above the plan at level 4.
struct CrisisNotice: View {
    private let callURL: URL? = URL(string: "tel:988")

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(NurseMap.crisisMessage)
            if let callURL {
                Link(destination: callURL) {
                    Label("Call 988", systemImage: "phone.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Theme.accent.opacity(0.15), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
        .card()
    }
}

// MARK: - Why you're here

private struct WhyYouAreHere: View {
    let evaluation: NurseMapEvaluation

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Why you're here")
                .font(.headline)
            Text("How each part of your work pattern compares with a typical US nurse's, as odds of feeling burned out a few times a week or more.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            if evaluation.shownFactors.isEmpty {
                Text("Close to typical")
                    .font(.subheadline.weight(.semibold))
            } else {
                ForEach(evaluation.shownFactors) { factor in
                    FactorRow(factor: factor)
                }
            }
            Text("These come from survey and study averages. They show links, not cause.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .card()
    }
}

private struct FactorRow: View {
    let factor: NurseMapFactor

    private var arrow: String { factor.multiplier > 1 ? "arrow.up.right" : "arrow.down.right" }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: arrow)
                .foregroundStyle(factor.multiplier > 1 ? Theme.warm : Theme.accent)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(factor.kind.title): \(factor.phrase)")
                    .font(.subheadline)
                Text(factor.kind.typical)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Compared with nurses nationally

private struct ComparisonBar: Identifiable {
    let id: Int
    let label: String
    let percent: Int
    let isYours: Bool
}

private struct NationalComparison: View {
    let comparison: Int?
    let percentile: Double

    private var bars: [ComparisonBar] {
        let shares: [Double] = NurseMapModel.bundled.comparisonShares()
        return shares.enumerated().map { i, share in
            ComparisonBar(id: i, label: NurseMapModel.comparisonAnswers[i],
                          percent: NurseMap.whole(share * 100), isYours: i == comparison)
        }
    }

    private var answerLine: String {
        guard let comparison, comparison >= 0, comparison < bars.count else {
            return "Answer the last question next time to see your answer here."
        }
        let bar: ComparisonBar = bars[comparison]
        return "You said \"\(bar.label)\". In 2021, \(bar.percent)% of US nurses gave the same answer."
    }

    /// Nurses out of 100 who answered a few times a week or every day.
    private var oftenOutOf100: Int {
        let shares: [Double] = NurseMapModel.bundled.comparisonShares()
        return NurseMap.whole(shares.suffix(2).reduce(0, +) * 100)
    }

    private var meaning: String {
        "In 2021, about \(oftenOutOf100) out of 100 US nurses felt burned out a few times a week or more. However you answered, you are not the only one."
    }

    private var patternLine: String {
        "Your work pattern's likelihood is higher than about \(NurseMap.whole(percentile))% of US nurses'."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Compared with nurses nationally")
                .font(.headline)
            MeaningLine(text: meaning)
            Text(NurseMap.comparisonQuestion)
                .font(.footnote)
                .foregroundStyle(.secondary)
            ForEach(bars) { bar in
                ComparisonBarRow(bar: bar)
            }
            Text(answerLine)
                .font(.subheadline)
            Text("Source: HRSA, 2022 National Sample Survey of Registered Nurses, answers about 2021.")
                .font(.caption)
                .foregroundStyle(.secondary)
            SeeTheNumbers {
                Text(patternLine)
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
            }
        }
        .card()
    }
}

private struct ComparisonBarRow: View {
    let bar: ComparisonBar

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(bar.label)
                    .font(.subheadline.weight(bar.isYours ? .semibold : .regular))
                if bar.isYours {
                    Text("You")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                }
                Spacer()
                Text("\(bar.percent)%")
                    .font(.subheadline)
                    .monospacedDigit()
            }
            GeometryReader { geo in
                Capsule()
                    .fill(bar.isYours ? Theme.accent : Theme.accent.opacity(0.3))
                    .frame(width: geo.size.width * CGFloat(bar.percent) / 100)
            }
            .frame(height: 8)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(bar.isYours ? "\(bar.label), your answer" : bar.label)
        .accessibilityValue("\(bar.percent)% of US nurses")
    }
}
