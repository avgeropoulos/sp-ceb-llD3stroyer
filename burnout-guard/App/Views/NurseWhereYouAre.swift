import SwiftUI

// "Where you are" (docs/NURSE-NAV.md §6): two meters and one sentence, so the map's result
// reads at a glance. On My plan and at the top of the full map screen. Nurse app only.
// The wording comes from NurseLayout in BurnoutGuardCore/NurseLayout.swift.
// Bodies are kept small so the type checker stays fast.

struct WhereYouAreCard: View {
    let evaluation: NurseMapEvaluation

    private var summary: String {
        NurseLayout.whereYouAreSummary(score: evaluation.cbiScore, level: evaluation.level,
                                       percentile: evaluation.percentile)
    }

    private var takeaway: String {
        NurseLayout.takeaway(level: evaluation.level, percentile: evaluation.percentile)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            WhereYouAreSummary(evaluation: evaluation, takeaway: takeaway)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(summary)
            WhereYouAreScore(evaluation: evaluation)
            NursesLikeYouLine()
            QuickCheckNote()
        }
        .card()
    }
}

/// The dated score lines and, when the work pattern raised the level, why (docs/SHIFTBLOOM-TRUST.md SB-02).
private struct WhereYouAreScore: View {
    let evaluation: NurseMapEvaluation
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            MapScoreLines(results: model.nurseMapResults)
            if let note = NurseMap.levelNoteLine(NurseMap.levelNote(score: evaluation.cbiScore,
                                                                    percentile: evaluation.percentile)) {
                Text(note)
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

private struct WhereYouAreSummary: View {
    let evaluation: NurseMapEvaluation
    let takeaway: String

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            WhereYouAreTopRow(level: evaluation.level)
            FeelMeter(score: evaluation.cbiScore)
            WorkLoadMeter(percentile: evaluation.percentile)
            Text(takeaway)
                .font(.headline)
                .foregroundStyle(Theme.text)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// "Nurses like you" (docs/NURSE-MAP.md §13): the survey's share for the saved profile's sex
/// and age band, with a small note that it is a group figure. Hidden without a profile or
/// when the model has no sex-by-age table. Also on the free snapshot.
struct NursesLikeYouLine: View {
    @Environment(AppModel.self) private var model

    private var likeYou: NursesLikeYou? {
        guard let profile = model.nurseProfile else { return nil }
        return NurseMap.nursesLikeYou(sex: profile.sex, age: profile.age)
    }

    var body: some View {
        if let likeYou {
            VStack(alignment: .leading, spacing: 4) {
                Text(likeYou.text)
                    .font(.subheadline)
                    .foregroundStyle(Theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                Text(NursesLikeYou.note)
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
        }
    }
}

/// After a Quick check: "From a Quick check" and a link to the Full check (docs/NURSE-MAP.md §12).
private struct QuickCheckNote: View {
    @Environment(AppModel.self) private var model
    @State private var takingFullCheck = false

    var body: some View {
        if model.lastMapCheck == .quick {
            VStack(alignment: .leading, spacing: 6) {
                Text(NurseMapCheck.fromQuickCheck)
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
                Button(NurseMapCheck.takeFullCheck) { takingFullCheck = true }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .multilineTextAlignment(.leading)
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(.isLink)
            }
            .sheet(isPresented: $takingFullCheck) {
                BurnoutMapQuestionsView(upgrade: true)
            }
        }
    }
}

private struct WhereYouAreTopRow: View {
    let level: NurseMapLevel

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .center, spacing: 8) {
                NurseEyebrow(text: "Where you are", section: .plan)
                Spacer(minLength: 8)
                LevelChip(level: level)
            }
            VStack(alignment: .leading, spacing: 8) {
                NurseEyebrow(text: "Where you are", section: .plan)
                LevelChip(level: level)
            }
        }
    }
}

/// "Level 3: Strained" with the level's colour, as on the level card.
struct LevelChip: View {
    let level: NurseMapLevel

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(level.color)
                .frame(width: 10, height: 10)
            Text(NurseLayout.levelChip(level))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.text)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(level.color.opacity(0.22), in: Capsule())
    }
}

// MARK: - Meter 1: How you feel

private struct FeelMeter: View {
    let score: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("How you feel")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.text)
            MeterValueLabel(text: NurseLayout.scoreLabel(score), fraction: NurseLayout.meterFraction(score))
            MeterBar(fraction: NurseLayout.meterFraction(score), markerColor: NurseLayout.feelSegment(score: score).color) {
                FeelTrack()
            }
            FeelSegmentNames(current: NurseLayout.feelSegment(score: score))
        }
    }
}

/// Four segments sized by their score ranges, in the level colours.
private struct FeelTrack: View {
    var body: some View {
        GeometryReader { geo in
            HStack(spacing: 0) {
                ForEach(NurseMapLevel.allCases, id: \.self) { level in
                    Rectangle()
                        .fill(level.color)
                        .frame(width: geo.size.width * CGFloat(NurseLayout.segmentShare(level)))
                }
            }
        }
    }
}

/// The segment names under the bar, each under its segment. At accessibility sizes only
/// the user's segment is named.
private struct FeelSegmentNames: View {
    let current: NurseMapLevel
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .caption) private var rowHeight: CGFloat = 16

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            Text(current.name)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.text)
        } else {
            GeometryReader { geo in
                HStack(spacing: 0) {
                    ForEach(NurseMapLevel.allCases, id: \.self) { level in
                        FeelSegmentName(level: level, isCurrent: level == current)
                            .frame(width: geo.size.width * CGFloat(NurseLayout.segmentShare(level)), alignment: .leading)
                    }
                }
            }
            .frame(height: rowHeight)
        }
    }
}

private struct FeelSegmentName: View {
    let level: NurseMapLevel
    let isCurrent: Bool

    var body: some View {
        Text(level.name)
            .font(.caption.weight(isCurrent ? .bold : .regular))
            .foregroundStyle(isCurrent ? Theme.text : Theme.secondaryText)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.trailing, 2)
    }
}

// MARK: - Meter 2: Your work load

private struct WorkLoadMeter: View {
    let percentile: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Your work load")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.text)
            MeterBar(fraction: NurseLayout.meterFraction(percentile), markerColor: Theme.ink(.today)) {
                WorkLoadTrack()
            }
            WorkLoadEnds()
            Text(NurseLayout.workLoadText(percentile: percentile))
                .font(.subheadline)
                .foregroundStyle(Theme.text)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Shaded from the Insights tint to the Today ink.
private struct WorkLoadTrack: View {
    var body: some View {
        LinearGradient(colors: [Theme.tint(.insights), Theme.ink(.today)],
                       startPoint: .leading, endPoint: .trailing)
    }
}

private struct WorkLoadEnds: View {
    var body: some View {
        HStack {
            Text("Lighter")
            Spacer()
            Text("Heavier")
        }
        .font(.caption)
        .foregroundStyle(Theme.secondaryText)
    }
}

// MARK: - Meter parts

/// A rounded bar with a marker (a circle with a white ring) at the fraction.
private struct MeterBar<Track: View>: View {
    let fraction: Double
    let markerColor: Color
    @ViewBuilder var track: Track

    var body: some View {
        track
            .frame(height: 12)
            .clipShape(Capsule())
            .overlay {
                MeterMarker(fraction: fraction, color: markerColor)
            }
            .padding(.vertical, 3)
    }
}

private struct MeterMarker: View {
    let fraction: Double
    let color: Color

    var body: some View {
        GeometryReader { geo in
            Circle()
                .fill(color)
                .overlay(Circle().stroke(Color.white, lineWidth: 3))
                .frame(width: 18, height: 18)
                .position(x: MeterLayout.x(fraction, width: geo.size.width, margin: 9), y: geo.size.height / 2)
        }
    }
}

/// "62 of 100" above the marker, kept inside the card at both ends.
private struct MeterValueLabel: View {
    let text: String
    let fraction: Double
    @ScaledMetric(relativeTo: .caption) private var height: CGFloat = 18
    @ScaledMetric(relativeTo: .caption) private var halfWidth: CGFloat = 34

    var body: some View {
        GeometryReader { geo in
            Text(text)
                .font(.caption.weight(.bold))
                .foregroundStyle(Theme.text)
                .fixedSize()
                .position(x: MeterLayout.x(fraction, width: geo.size.width, margin: halfWidth), y: geo.size.height / 2)
        }
        .frame(height: height)
    }
}

private enum MeterLayout {
    /// The marker's centre: the fraction of the width, kept `margin` away from both ends.
    static func x(_ fraction: Double, width: CGFloat, margin: CGFloat) -> CGFloat {
        let raw: CGFloat = width * CGFloat(fraction)
        let low: CGFloat = min(margin, width / 2)
        let high: CGFloat = max(width - margin, width / 2)
        return min(max(raw, low), high)
    }
}
