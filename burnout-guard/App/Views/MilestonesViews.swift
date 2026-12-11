import StoreKit
import SwiftUI

// Milestones (docs/NURSE-CALENDAR.md part 3), Shiftbloom only: a small card under
// Your month in Insights, and the one-time "New milestone" row on Today. What is reached and
// the wording come from NurseCalendar.milestones in BurnoutGuardCore/NurseCalendar.swift.
// Bodies are kept small so the type checker stays fast.

/// Reached milestones as badges (newest first, up to 6, then "See all") and the "Next" line.
struct MilestonesCard: View {
    @Environment(SubscriptionManager.self) private var subscriptions
    @Environment(AppModel.self) private var model

    var body: some View {
        if subscriptions.hasAccess {
            MilestonesContent(badges: model.milestoneBadges, result: model.milestoneResult)
                .onAppear { model.markMilestonesSeen() }
        }
    }
}

private struct MilestonesContent: View {
    let badges: [MilestoneID]
    let result: MilestoneResult

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(NurseCalendar.milestonesTitle)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.text)
                .accessibilityAddTraits(.isHeader)
            if !badges.isEmpty {
                MilestoneBadgeGrid(ids: Array(badges.prefix(NurseCalendar.badgeLimit)))
                MilestonesSeeAllLink(ids: badges)
            }
            if let text = result.nextText {
                MilestoneNextLine(text: text, progress: result.nextProgress)
            }
        }
        .card()
    }
}

private struct MilestoneBadgeGrid: View {
    let ids: [MilestoneID]
    /// Grows with the text size, so large text gets one badge per row.
    @ScaledMetric(relativeTo: .footnote) private var minimumWidth: CGFloat = 140

    private var columns: [GridItem] {
        // Capped below the narrowest card, so one column always fits.
        [GridItem(.adaptive(minimum: min(minimumWidth, 280)), spacing: 8, alignment: .leading)]
    }

    var body: some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: 8) {
            ForEach(ids) { id in
                MilestoneBadge(id: id)
            }
        }
    }
}

/// A rounded badge in the Insights tint.
private struct MilestoneBadge: View {
    let id: MilestoneID

    var body: some View {
        Label(id.badge, systemImage: "rosette")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Theme.ink(.insights))
            // Wraps instead of cutting off at large text sizes.
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.tint(.insights), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .accessibilityLabel(id.badge + ". " + id.line)
    }
}

private struct MilestonesSeeAllLink: View {
    let ids: [MilestoneID]

    var body: some View {
        NavigationLink {
            MilestonesListView(ids: ids)
        } label: {
            TextLinkLabel(text: NurseCalendar.seeAll, section: .insights)
        }
        .buttonStyle(.plain)
    }
}

/// "Next: 30 check-ins (12 of 30)" with a thin progress bar.
private struct MilestoneNextLine: View {
    let text: String
    let progress: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(text)
                .font(.subheadline)
                .foregroundStyle(Theme.text)
                .fixedSize(horizontal: false, vertical: true)
            ProgressView(value: progress)
                .tint(Theme.ink(.insights))
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Milestones as a screen of its own, opened from Your progress (docs/NURSE-PROGRESS.md §5).
struct MilestonesScreen: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            MilestonesContent(badges: model.milestoneBadges, result: model.milestoneResult)
                .padding(20)
        }
        .screenBackground()
        .navigationTitle(NurseCalendar.milestonesTitle)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { model.markMilestonesSeen() }
    }
}

/// Every reached milestone, newest first, with its line.
private struct MilestonesListView: View {
    let ids: [MilestoneID]

    var body: some View {
        List(ids) { id in
            MilestoneListRow(id: id)
        }
        .navigationTitle(NurseCalendar.milestonesTitle)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct MilestoneListRow: View {
    let id: MilestoneID

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "rosette")
                .foregroundStyle(Theme.ink(.insights))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(id.badge)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.text)
                Text(id.line)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Today

/// "New milestone: {Badge}" in the Insights tint, once. Tapping it opens Insights.
struct NewMilestoneTodayRow: View {
    @Environment(AppModel.self) private var model
    @Environment(NurseNavigation.self) private var navigation
    @Environment(\.requestReview) private var requestReview

    var body: some View {
        if let id = model.newMilestone {
            Button {
                model.markMilestonesSeen()
                navigation.tab = .insights
                // A happy moment: maybe ask for a store review (docs/SHIFTBLOOM-GROWTH.md part 1).
                if model.reviewDue(.milestone) { requestReview() }
            } label: {
                NewMilestoneLabel(text: NurseCalendar.newMilestoneText(id))
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens Insights")
        }
    }
}

private struct NewMilestoneLabel: View {
    let text: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "rosette")
                .foregroundStyle(Theme.ink(.insights))
                .accessibilityHidden(true)
            Text(text)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.text)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.footnote)
                .foregroundStyle(Theme.ink(.insights))
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 44)
        .padding(.vertical, 4)
        .background(Theme.tint(.insights), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
