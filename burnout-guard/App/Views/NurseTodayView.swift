import SwiftUI

// Nurse Burnout Guard's Today (docs/NURSE-NAV.md §2): short on purpose. The check-in,
// the day's nudge, your next step, four quick tiles, the finding of the day and the streak.
// Unwind, the burnout map, What helps and the sleep planner live in their own tabs now.
// Bodies are kept small so the type checker stays fast.

struct NurseTodayView: View {
    @Environment(AppModel.self) private var model
    @Environment(ContentUpdater.self) private var content
    @State private var showingCheckIn = false

    private var header: NurseSectionHeader {
        let hour: Int = Calendar.current.component(.hour, from: Date())
        let date: String = model.today.date().formatted(.dateTime.weekday(.wide).month(.wide).day())
        return NurseSectionHeader(section: .today, title: NurseLayout.greeting(hour: hour),
                                  subtitle: date, illustration: .welcome)
    }

    var body: some View {
        NavigationStack {
            NurseTabPage(header: header) {
                if let update = content.appUpdate {
                    AppUpdateBanner(message: update.message, storeURL: update.storeURL)
                }
                CareProgressStrip()
                ShieldUsedTodayRow()
                TodayCheckInSection { showingCheckIn = true }
                HardShiftFollowUpCard()
                NewMilestoneTodayRow()
                NextStepCard()
                QuickTilesGrid()
                GoodThingsTonightTodayRow()
                FindingOfTheDayCard()
                TodayStreakLine(streak: model.report.checkInStreak)
                HardShiftTodayRow()
                WellnessDisclaimer()
                    .padding(.top, 8)
            }
            .sheet(isPresented: $showingCheckIn) {
                CheckInFlowView()
            }
        }
    }
}

/// Today's check-in card (or the prompt), then the day's nudge.
private struct TodayCheckInSection: View {
    @Environment(AppModel.self) private var model
    let openCheckIn: () -> Void

    var body: some View {
        if let checkIn = model.todaysCheckIn {
            TodaySummaryCard(checkIn: checkIn, edit: openCheckIn)
            if let nudge = model.todaysNudge {
                NudgeCard(nudge: nudge)
            }
        } else {
            CheckInPromptCard(start: openCheckIn)
        }
    }
}

private struct TodayStreakLine: View {
    let streak: Int

    var body: some View {
        if streak > 1 {
            Label("\(streak) days in a row", systemImage: "calendar")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Your next step

private struct NextStepCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let step = model.latestMapEvaluation?.plan.first {
            NextStepPlanned(step: step)
        } else {
            NextStepFindOut()
        }
    }
}

/// The first step of the plan, with Start and "See my plan".
private struct NextStepPlanned: View {
    let step: NurseMapPlanStep
    @Environment(NurseNavigation.self) private var navigation

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            NurseEyebrow(text: NurseLayout.nextStepEyebrow, section: .plan)
            NextStepText(title: step.title, line: step.line)
            PlanStepStartButton(step: step)
            Button { navigation.tab = .plan } label: {
                TextLinkLabel(text: "See my plan", section: .plan)
            }
            .buttonStyle(.plain)
        }
        .card()
    }
}

/// Before the first map result: "Find out where you stand".
private struct NextStepFindOut: View {
    @State private var askingQuestions = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            NurseEyebrow(text: NurseLayout.nextStepEyebrow, section: .plan)
            NextStepText(title: NurseLayout.findOutTitle, line: NurseLayout.findOutLine)
            Button("Start") { askingQuestions = true }
                .buttonStyle(PrimaryButtonStyle())
        }
        .card()
        .sheet(isPresented: $askingQuestions) {
            BurnoutMapQuestionsView()
        }
    }
}

private struct NextStepText: View {
    let title: String
    let line: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.text)
            Text(line)
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// A text link in the section's ink, at least 44 points tall.
struct TextLinkLabel: View {
    let text: String
    let section: NurseSection

    var body: some View {
        Text(text)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Theme.ink(section))
            .frame(minHeight: 44)
            .contentShape(Rectangle())
    }
}

// MARK: - Quick tiles

/// A 2 x 2 grid (one column at accessibility sizes), each tile in its section's colours.
private struct QuickTilesGrid: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var columns: [GridItem] {
        let count: Int = dynamicTypeSize.isAccessibilitySize ? 1 : 2
        return Array(repeating: GridItem(.flexible(), spacing: 12), count: count)
    }

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            UnwindTile()
            BreatheTile()
            SleepPlanTile()
            MyMapTile()
        }
    }
}

/// Icon and title in the section's ink, on its tint.
struct QuickTileLabel: View {
    let title: String
    let symbol: String
    let section: NurseSection

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: symbol)
                .font(.title2)
                .accessibilityHidden(true)
            Spacer(minLength: 0)
            Text(title)
                .font(.headline)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(Theme.ink(section))
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
        .background(Theme.tint(section), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

private struct UnwindTile: View {
    @State private var showing = false

    var body: some View {
        Button { showing = true } label: {
            QuickTileLabel(title: "Unwind", symbol: "bubbles.and.sparkles", section: .today)
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showing) {
            UnwindSheet()
        }
    }
}

private struct BreatheTile: View {
    @State private var showing = false

    var body: some View {
        Button { showing = true } label: {
            QuickTileLabel(title: "Breathe for a minute", symbol: "wind", section: .insights)
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showing) {
            BreathingView()
        }
    }
}

private struct SleepPlanTile: View {
    @Environment(NurseNavigation.self) private var navigation

    var body: some View {
        Button { navigation.tab = .sleep } label: {
            QuickTileLabel(title: "Sleep plan", symbol: "moon.zzz", section: .sleep)
        }
        .buttonStyle(.plain)
    }
}

/// The full map, or the questions before the first result.
private struct MyMapTile: View {
    @Environment(AppModel.self) private var model
    @State private var askingQuestions = false

    private var tileLabel: QuickTileLabel {
        QuickTileLabel(title: "My map", symbol: "map", section: .plan)
    }

    var body: some View {
        if model.nurseMapResults.isEmpty {
            Button { askingQuestions = true } label: { tileLabel }
                .buttonStyle(.plain)
                .sheet(isPresented: $askingQuestions) {
                    BurnoutMapQuestionsView()
                }
        } else {
            NavigationLink { BurnoutMapHome() } label: { tileLabel }
                .buttonStyle(.plain)
        }
    }
}
