import SwiftUI

// The free burnout snapshot before the paywall (docs/NURSE-HOOK.md part 1). Nurse Burnout
// Guard only: RootView shows it to nurses with no access and no saved map result, once.
// It reuses the burnout map's questions, plot, level card, projection chart and What helps rows.
// Bodies are kept small with typed helpers so the type checker stays fast.

/// Intro, then the map's two question pages, then the Snapshot screen.
struct BurnoutSnapshotFlow: View {
    @Environment(AppModel.self) private var model
    @State private var askingQuestions = false

    private var isShowingResult: Bool {
        model.snapshotStage == .started && model.latestMapEvaluation != nil
    }

    var body: some View {
        Group {
            if isShowingResult {
                BurnoutSnapshotScreen()
            } else {
                SnapshotIntroView(start: start, skip: skip)
            }
        }
        .sheet(isPresented: $askingQuestions) {
            // The free snapshot starts on the Quick check (docs/NURSE-MAP.md §12).
            BurnoutMapQuestionsView(isSnapshot: true)
        }
    }

    private func start() {
        model.snapshotStage = .started
        askingQuestions = true
    }

    private func skip() {
        model.snapshotStage = .skipped
    }
}

// MARK: - Intro

private struct SnapshotIntroView: View {
    let start: () -> Void
    let skip: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                NurseIllustration(kind: .map, maxHeight: 200)
                    .padding(.top, 24)
                Text(NurseSnapshot.introTitle)
                    .font(.largeTitle.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                    .foregroundStyle(Theme.text)
                Text(NurseSnapshot.introBody)
                    .foregroundStyle(Theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Start", action: start)
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.top, 8)
                Button("Skip for now", action: skip)
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .padding(24)
        }
        .screenBackground()
    }
}

// MARK: - The Snapshot screen

private struct BurnoutSnapshotScreen: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(NurseSnapshot.title)
                    .font(.largeTitle.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                    .foregroundStyle(Theme.text)
                    .padding(.top, 24)
                if let evaluation = model.latestMapEvaluation {
                    SnapshotResultSection(evaluation: evaluation)
                }
                if let projection = model.snapshotProjection {
                    SnapshotProjectionCard(projection: projection)
                }
                SnapshotHelpsCard(items: Array(model.whatHelps.prefix(3)))
                SnapshotNotNowButton(notNow: notNow)
                WellnessDisclaimer()
            }
            .padding(20)
        }
        // "Start my 12-week plan" stays in view, pinned to the bottom (docs/SHIFTBLOOM-FIRST-WEEK.md D.15).
        .safeAreaInset(edge: .bottom) {
            SnapshotStartPlanBar(startPlan: startPlan)
        }
        .screenBackground()
    }

    private func startPlan() {
        model.snapshotStage = .plan
    }

    private func notNow() {
        model.snapshotStage = .skipped
    }
}

/// The map, the level card (with the 988 line at level 4), the percentile sentence and
/// "Nurses like you" (docs/NURSE-MAP.md §13).
private struct SnapshotResultSection: View {
    let evaluation: NurseMapEvaluation

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SnapshotMapPlot(evaluation: evaluation)
                .card()
            LevelCard(evaluation: evaluation)
            if evaluation.level == .heavy {
                CrisisNotice()
            }
            VStack(alignment: .leading, spacing: 12) {
                Text(NurseSnapshot.percentileSentence(evaluation.percentile))
                    .font(.headline)
                    .foregroundStyle(Theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                NursesLikeYouLine()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()
        }
    }
}

/// "Where you could be in 12 weeks": the same plan as every screen, the saved one or the standard plan
/// (docs/SHIFTBLOOM-TRUST.md SB-02), with the trial range and the plan line's band.
private struct SnapshotProjectionCard: View {
    let projection: NurseMapProjection
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(NurseSnapshot.projectionTitle)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
                .foregroundStyle(Theme.text)
            ProjectionHeadlineBlock(projection: projection, plan: model.paywallPlan)
            ProjectionRows(projection: projection)
            Text(NurseMapProjection.disclaimer)
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)
        }
        .card()
    }
}

/// The projection headline, the practice line, the chart with the plan line's band and its caption.
/// Shared by the snapshot and the personal paywall (docs/SHIFTBLOOM-TRUST.md SB-02b).
struct ProjectionHeadlineBlock: View {
    let projection: NurseMapProjection
    let plan: NurseMapPlanChoice

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(NurseMap.headline)
                .font(.subheadline)
                .foregroundStyle(Theme.text)
                .fixedSize(horizontal: false, vertical: true)
            Text(NurseMap.practiceLine(plan))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.text)
            ProjectionMiniChart(projection: projection, bands: true)
            Text(NurseMap.planRangeCaption(NurseMap.projectionSummary(projection)))
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)
        }
    }
}

/// The top three rows of What helps, without their buttons (those come with the plan).
private struct SnapshotHelpsCard: View {
    let items: [NurseHelpItem]

    /// The same scale for every bar: the largest value any row reaches.
    private var scale: Double {
        let highs: [Double] = items.map { max($0.points, $0.showsRange ? $0.high : $0.points) }
        return max(highs.max() ?? 1, 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(NurseSnapshot.whatHelpsTitle)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
                .foregroundStyle(Theme.text)
            Text(NurseMap.whatHelpsUnit)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.secondaryText)
            ForEach(items) { item in
                HelpRowInfo(item: item, scale: scale)
            }
        }
        .card()
    }
}

private struct SnapshotNotNowButton: View {
    let notNow: () -> Void

    var body: some View {
        Button(NurseSnapshot.notNow, action: notNow)
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 44)
            .padding(.top, 4)
    }
}

/// The pinned bar with "Start my 12-week plan", on the screen's background.
private struct SnapshotStartPlanBar: View {
    let startPlan: () -> Void

    var body: some View {
        Button(NurseSnapshot.startPlan, action: startPlan)
            .buttonStyle(PrimaryButtonStyle())
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 8)
            .background(Theme.background.ignoresSafeArea(edges: .bottom))
    }
}
