import SwiftUI

// Shiftbloom's Today (docs/NURSE-NAV.md §2): short on purpose. The check-in,
// the day's nudge, your next step, four quick tiles, the finding of the day and the streak.
// Unwind, the burnout map, What helps and the sleep planner live in their own tabs now.
// Bodies are kept small so the type checker stays fast.

struct NurseTodayView: View {
    @Environment(AppModel.self) private var model
    @Environment(ContentUpdater.self) private var content
    @Environment(NurseNavigation.self) private var navigation
    @State private var showingCheckIn = false

    /// "Hello" at any hour: a nurse may start a night shift at 19:00 (docs/SHIFTBLOOM-TRUST.md SB-06a).
    private var header: NurseSectionHeader {
        let date: String = model.today.date().formatted(.dateTime.weekday(.wide).month(.wide).day())
        return NurseSectionHeader(section: .today, title: NurseLayout.nurseGreeting,
                                  subtitle: date, illustration: .welcome)
    }

    var body: some View {
        NavigationStack {
            NurseTabPage(header: header) {
                if let update = content.appUpdate {
                    AppUpdateBanner(message: update.message, storeURL: update.storeURL)
                }
                TodayProgressRows(firstSession: navigation.firstSession)
                TimeOffTodayLine()
                TodayCheckInSection { showingCheckIn = true }
                // Directly under the check-in card (docs/SHIFTBLOOM-FIRST-WEEK.md D.12).
                HardShiftTodayRow()
                ReminderOfferCard()
                HardShiftFollowUpCard()
                TodayMilestoneRow(firstSession: navigation.firstSession)
                TodayNextUp()
                QuickTilesGrid()
                GoodThingsTonightTodayRow()
                FindingOfTheDayCard()
                WellnessDisclaimer()
                    .padding(.top, 8)
            }
            .sheet(isPresented: $showingCheckIn) {
                CheckInFlowView()
            }
            .modifier(FreeLookTodayTracking(active: navigation.firstSession))
        }
    }
}

/// The care points strip and the shield row, left out in the first session's free look and in Simple mode
/// (docs/SHIFTBLOOM-TRUST.md SB-10).
private struct TodayProgressRows: View {
    let firstSession: Bool
    @Environment(AppModel.self) private var model

    var body: some View {
        if !firstSession && !model.simpleMode {
            CareProgressStrip()
            ShieldUsedTodayRow()
        }
    }
}

/// The one-time "New milestone" row, left out in the free look.
private struct TodayMilestoneRow: View {
    let firstSession: Bool

    var body: some View {
        if !firstSession {
            NewMilestoneTodayRow()
        }
    }
}

/// In the free look, Today's page going away (another tab or a pushed screen) ends it.
private struct FreeLookTodayTracking: ViewModifier {
    @Environment(AppModel.self) private var model
    let active: Bool

    func body(content: Content) -> some View {
        content
            .onAppear { if active { model.freeLookTodayAppeared() } }
            .onDisappear { if active { model.freeLookTodayDisappeared() } }
    }
}

/// Today's check-in card, or the prompt.
private struct TodayCheckInSection: View {
    @Environment(AppModel.self) private var model
    let openCheckIn: () -> Void

    var body: some View {
        if let checkIn = model.todaysCheckIn {
            TodaySummaryCard(checkIn: checkIn, edit: openCheckIn)
        } else {
            CheckInPromptCard(start: openCheckIn)
        }
    }
}

/// One next step (docs/SHIFTBLOOM-FIRST-WEEK.md D.12): after today's check-in, the day's nudge, or Your next
/// step when today has no nudge; before it, Your next step.
private struct TodayNextUp: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if model.todaysCheckIn != nil, let nudge = model.todaysNudge {
            NudgeCard(nudge: nudge)
        } else {
            NextStepCard()
        }
    }
}

/// "Same time tomorrow?" once, after the first check-in (docs/SHIFTBLOOM-FIRST-WEEK.md A.4).
private struct ReminderOfferCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if model.showsReminderOffer && model.todaysCheckIn != nil {
            ReminderOfferContent(offered: model.reminderOfferTime)
        }
    }
}

private struct ReminderOfferContent: View {
    @Environment(AppModel.self) private var model
    @State private var time: Date

    init(offered: Date) {
        _time = State(initialValue: offered)
    }

    private var line: String {
        FirstWeek.reminderLine(time: time.formatted(date: .omitted, time: .shortened))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(FirstWeek.reminderTitle)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.text)
                .accessibilityAddTraits(.isHeader)
            Text(line)
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            DatePicker("Time", selection: $time, displayedComponents: .hourAndMinute)
                .foregroundStyle(Theme.text)
            ReminderOfferButtons(accept: { model.answerReminderOffer(accept: true, time: time) },
                                 decline: { model.answerReminderOffer(accept: false, time: time) })
        }
        .card()
    }
}

private struct ReminderOfferButtons: View {
    let accept: () -> Void
    let decline: () -> Void

    var body: some View {
        VStack(spacing: 4) {
            Button(FirstWeek.reminderAccept, action: accept)
                .buttonStyle(PrimaryButtonStyle())
            Button(action: decline) {
                TextLinkLabel(text: FirstWeek.reminderDecline, section: .today)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.plain)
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
            OneMinuteBreathingLink()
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
            OneMinuteBreathingLink()
        }
        .card()
        .sheet(isPresented: $askingQuestions) {
            BurnoutMapQuestionsView()
        }
    }
}

/// "Reset for 1 minute" under Start (docs/SHIFTBLOOM-TRUST.md SB-15): the one-minute breathing, a session care
/// event as before. It never feeds the projection, which uses only the plan's practice days.
private struct OneMinuteBreathingLink: View {
    @State private var showing = false

    var body: some View {
        Button { showing = true } label: {
            TextLinkLabel(text: FirstWeek.oneMinuteLink, section: .plan)
                .multilineTextAlignment(.leading)
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showing) {
            BreathingView()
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
                .accessibilityAddTraits(.isHeader)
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
