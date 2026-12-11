import SwiftUI

// Shiftbloom's My plan (docs/NURSE-NAV.md §3): where you are and what to do next.
// Where you are, Your plan, Three good things (docs/NURSE-SHIFTS.md), What helps most for you, Where you could be, then links to the
// full map, the questions and How this works. Bodies are kept small so the type checker stays fast.

struct NursePlanView: View {
    @Environment(AppModel.self) private var model

    private var header: NurseSectionHeader {
        NurseSectionHeader(section: .plan, title: "My plan",
                           subtitle: "Where you are and what to do next", illustration: .map)
    }

    var body: some View {
        NavigationStack {
            NurseTabPage(header: header) {
                if let evaluation = model.latestMapEvaluation {
                    PlanWithResult(evaluation: evaluation)
                } else {
                    PlanFindOutCard()
                    ThreeGoodThingsSection()
                }
                WellnessDisclaimer()
                    .padding(.top, 8)
            }
        }
    }
}

private struct PlanWithResult: View {
    let evaluation: NurseMapEvaluation

    var body: some View {
        WhereYouAreCard(evaluation: evaluation)
        if evaluation.level == .heavy {
            CrisisNotice()
        }
        MapPlanList(plan: evaluation.plan)
        ThreeGoodThingsSection()
        PlanTopHelpsCard()
        PlanWhereYouCouldBeCard()
        PlanLinksCard()
    }
}

/// Before the first map result.
private struct PlanFindOutCard: View {
    @State private var askingQuestions = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(NurseLayout.findOutTitle)
                .font(.title2.weight(.semibold))
                .foregroundStyle(Theme.text)
                .accessibilityAddTraits(.isHeader)
            NurseIllustration(kind: .map, maxHeight: 150)
            Text(NurseLayout.planIntroLine)
                .foregroundStyle(Theme.text)
                .fixedSize(horizontal: false, vertical: true)
            Button("Start") { askingQuestions = true }
                .buttonStyle(PrimaryButtonStyle())
        }
        .card()
        .sheet(isPresented: $askingQuestions) {
            BurnoutMapQuestionsView()
        }
    }
}

// MARK: - What helps most for you

/// The top three What helps rows and "See all".
private struct PlanTopHelpsCard: View {
    @Environment(AppModel.self) private var model

    private var items: [NurseHelpItem] { Array(model.whatHelps.prefix(3)) }

    /// The same scale for every bar: the largest value any row reaches.
    private var scale: Double {
        let highs: [Double] = items.map { max($0.points, $0.showsRange ? $0.high : $0.points) }
        return max(highs.max() ?? 1, 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            NurseEyebrow(text: NurseSnapshot.whatHelpsTitle, section: .plan)
            Text(NurseMap.whatHelpsUnit)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.secondaryText)
            ForEach(items) { item in
                HelpRowInfo(item: item, scale: scale)
            }
            NavigationLink { WhatHelpsView() } label: {
                TextLinkLabel(text: "See all", section: .plan)
            }
            .buttonStyle(.plain)
        }
        .card()
    }
}

// MARK: - Where you could be

private struct PlanWhereYouCouldBeCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let projection = model.mapProjection {
            PlanProjectionSummary(projection: projection)
        }
    }
}

/// The trial range headline, the small chart with the plan line's band and its caption, and "See details"
/// (docs/SHIFTBLOOM-TRUST.md SB-02b: a range, not a one-number headline).
private struct PlanProjectionSummary: View {
    let projection: NurseMapProjection

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            NurseEyebrow(text: NurseMapProjection.title, section: .plan)
            Text(NurseMap.headline)
                .font(.subheadline)
                .foregroundStyle(Theme.text)
                .fixedSize(horizontal: false, vertical: true)
            ProjectionMiniChart(projection: projection, bands: true)
            Text(NurseMap.planRangeCaption(NurseMap.projectionSummary(projection)))
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)
            NavigationLink { MapProjectionScreen() } label: {
                TextLinkLabel(text: "See details", section: .plan)
            }
            .buttonStyle(.plain)
        }
        .card()
    }
}

/// The full "Where you could be", with the plan's days and work changes.
private struct MapProjectionScreen: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                MapProjectionCard(showsScore: true)
                WellnessDisclaimer()
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle(NurseMapProjection.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Links

/// "See the full map", "Retake the questions" (with "Due" after 14 days), "How this works" and
/// "After a hard shift" (docs/NURSE-TOOLS.md part 3, free for everyone).
private struct PlanLinksCard: View {
    @Environment(AppModel.self) private var model
    @State private var askingQuestions = false
    @State private var hardShift = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            NavigationLink { BurnoutMapHome() } label: {
                PlanLinkRow(title: "See the full map", symbol: "map", due: false)
            }
            .buttonStyle(.plain)
            Divider()
            Button { askingQuestions = true } label: {
                PlanLinkRow(title: "Retake the questions", symbol: "arrow.clockwise", due: model.isMapRetakeDue)
            }
            .buttonStyle(.plain)
            Divider()
            NavigationLink { BurnoutMapHowItWorks() } label: {
                PlanLinkRow(title: "How this works", symbol: "info.circle", due: false)
            }
            .buttonStyle(.plain)
            Divider()
            Button { hardShift = true } label: {
                PlanLinkRow(title: HardShift.planRow, symbol: "heart.text.square", due: false)
            }
            .buttonStyle(.plain)
        }
        .card()
        .sheet(isPresented: $askingQuestions) {
            BurnoutMapQuestionsView()
        }
        .sheet(isPresented: $hardShift) {
            HardShiftFlowView()
        }
    }
}

private struct PlanLinkRow: View {
    let title: String
    let symbol: String
    let due: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .foregroundStyle(Theme.ink(.plan))
                .iconColumn()
                .accessibilityHidden(true)
            Text(title)
                .foregroundStyle(Theme.text)
            if due {
                DueChip()
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)
                .accessibilityHidden(true)
        }
        .frame(minHeight: 44)
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}

private struct DueChip: View {
    var body: some View {
        Text("Due")
            .font(.caption.weight(.semibold))
            .foregroundStyle(Theme.ink(.today))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Theme.tint(.today), in: Capsule())
    }
}
