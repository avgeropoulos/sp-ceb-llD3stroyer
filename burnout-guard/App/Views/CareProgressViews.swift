import SwiftUI

// Shiftbloom: care points, streaks and your plant (docs/NURSE-PROGRESS.md §3, §5, §6).
// The Today strip, the shield-used row, Your progress, the Insights link and the Settings section.
// The numbers and the wording come from NurseProgress in BurnoutGuardCore/NurseProgress.swift.
// Bodies are kept small so the type checker stays fast.

// MARK: - Today: the progress strip

/// A card in the Today tint: the plant, the level and its bar, the daily goal ring, and the streak row.
/// Tapping it opens Your progress.
struct CareProgressStrip: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationLink {
            YourProgressView()
        } label: {
            CareStripCard(progress: model.careProgress)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(NurseProgress.stripAccessibility(model.careProgress))
        .accessibilityHint("Opens \(NurseProgress.progressTitle)")
        .accessibilityAddTraits(.isButton)
    }
}

private struct CareStripCard: View {
    let progress: CareProgress

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            CareStripTopRow(progress: progress)
            CareStreakRow(progress: progress)
            if progress.atRisk {
                Text(NurseProgress.atRiskLine)
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.tint(.today), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

/// Plant, level and ring side by side; stacked at accessibility text sizes.
private struct CareStripTopRow: View {
    let progress: CareProgress
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 16) {
                    CarePlantView(level: progress.level, name: progress.levelName)
                    CaptionedGoalRing(progress: progress)
                }
                CareLevelSummary(progress: progress)
            }
        } else {
            HStack(alignment: .center, spacing: 12) {
                CarePlantView(level: progress.level, name: progress.levelName)
                CareLevelSummary(progress: progress)
                CaptionedGoalRing(progress: progress)
            }
        }
    }
}

/// The ring with a small "Today" under it (docs/SHIFTBLOOM-FIRST-WEEK.md C.11). The ring's label stays.
private struct CaptionedGoalRing: View {
    let progress: CareProgress

    var body: some View {
        VStack(spacing: 4) {
            CareGoalRing(progress: progress, size: 56)
            Text(NurseProgress.ringCaption)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Theme.secondaryText)
                .accessibilityHidden(true)
        }
    }
}

/// The level name in bold, a thin bar from the level's floor to the next, and "{a} of {b} to {next}".
struct CareLevelSummary: View {
    let progress: CareProgress
    var titleFont: Font = .headline

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(progress.levelName)
                .font(titleFont.weight(.bold))
                .foregroundStyle(Theme.text)
            CareLevelBar(fraction: NurseProgress.barFraction(progress))
            Text(NurseProgress.barLine(progress))
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct CareLevelBar: View {
    let fraction: Double

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.ink(.today).opacity(0.18))
                Capsule().fill(Theme.ink(.today))
                    .frame(width: max(6, proxy.size.width * CGFloat(fraction)))
            }
        }
        .frame(height: 6)
        .accessibilityHidden(true)
    }
}

/// The daily goal ring: fills by today's points out of the goal, "{today}/{goal}" in the centre.
/// When the goal is met it turns the Insights ink and shows a check.
struct CareGoalRing: View {
    let progress: CareProgress
    var size: CGFloat = 56
    /// Overrides the fill, for the goal moment's ring completing.
    var fill: Double?

    private var color: Color { progress.goalMet ? Theme.ink(.insights) : Theme.ink(.today) }

    var body: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.2), lineWidth: size * 0.1)
            Circle()
                .trim(from: 0, to: fill ?? NurseProgress.ringFraction(progress))
                .stroke(color, style: StrokeStyle(lineWidth: size * 0.1, lineCap: .round))
                .rotationEffect(.degrees(-90))
            CareRingCentre(progress: progress, color: color)
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(NurseProgress.ringAccessibility(progress))
    }
}

private struct CareRingCentre: View {
    let progress: CareProgress
    let color: Color

    var body: some View {
        if progress.goalMet {
            Image(systemName: "checkmark")
                .font(.body.weight(.bold))
                .foregroundStyle(color)
        } else {
            Text(NurseProgress.ringText(progress))
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.text)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .padding(.horizontal, 6)
        }
    }
}

/// A flame with "{streak} day streak", and the shields when any are held.
private struct CareStreakRow: View {
    let progress: CareProgress

    var body: some View {
        HStack(spacing: 16) {
            Label {
                Text(NurseProgress.streakText(progress.streak))
                    .foregroundStyle(Theme.text)
            } icon: {
                Image(systemName: "flame.fill")
                    .foregroundStyle(Theme.ink(.today))
            }
            if progress.shields > 0 {
                CareShieldsLabel(count: progress.shields)
            }
        }
        .font(.subheadline.weight(.semibold))
    }
}

private struct CareShieldsLabel: View {
    let count: Int

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<count, id: \.self) { _ in
                Image(systemName: "shield.fill")
                    .foregroundStyle(Theme.ink(.today))
                    .accessibilityHidden(true)
            }
            Text(NurseProgress.shieldsText(count))
                .foregroundStyle(Theme.text)
        }
    }
}

/// "A shield kept your streak going on {weekday}. Rest matters too." Once, after the app opens.
struct ShieldUsedTodayRow: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let day = model.shieldUsedDay {
            HStack(spacing: 12) {
                Image(systemName: "shield")
                    .foregroundStyle(Theme.ink(.today))
                    .accessibilityHidden(true)
                Text(NurseProgress.shieldUsedText(day))
                    .font(.subheadline)
                    .foregroundStyle(Theme.text)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .accessibilityElement(children: .combine)
        }
    }
}

// MARK: - Insights: the link to Your progress

struct YourProgressLinkRow: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        // Simple mode hides the Your progress link (docs/SHIFTBLOOM-TRUST.md SB-10).
        if !model.simpleMode {
            link
        }
    }

    private var link: some View {
        NavigationLink {
            YourProgressView()
        } label: {
            YourProgressLinkLabel(progress: model.careProgress)
        }
        .buttonStyle(.plain)
    }
}

private struct YourProgressLinkLabel: View {
    let progress: CareProgress

    var body: some View {
        HStack(spacing: 12) {
            CarePlantView(level: progress.level, name: progress.levelName, size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(NurseProgress.progressTitle)
                    .font(.headline)
                    .foregroundStyle(Theme.text)
                Text(NurseProgress.levelLine(progress))
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.footnote)
                .foregroundStyle(Theme.ink(.insights))
                .accessibilityHidden(true)
        }
        .card()
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Your progress (§5)

struct YourProgressView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                YourProgressHero(progress: model.careProgress)
                ShareProgressButton()
                YourProgressStats(progress: model.careProgress)
                CareWeekCard(progress: model.careProgress, today: model.today)
                CareEarnsCard()
                YourProgressMilestonesLink()
                InviteFriendRow(carded: true)
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle(NurseProgress.progressTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
    }
}

/// The large plant, the level and the bar.
private struct YourProgressHero: View {
    let progress: CareProgress

    var body: some View {
        VStack(spacing: 16) {
            CarePlantView(level: progress.level, name: progress.levelName, size: 180)
                .frame(maxWidth: .infinity)
            CareLevelSummary(progress: progress, titleFont: .title2)
        }
        .padding(18)
        .background(Theme.tint(.today), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

/// Total care points, the streak, the best streak and the shields.
private struct YourProgressStats: View {
    let progress: CareProgress

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            CareStatRow(label: NurseProgress.totalLabel, value: "\(progress.total)")
            CareStatRow(label: NurseProgress.streakLabel, value: NurseProgress.daysText(progress.streak))
            CareStatRow(label: NurseProgress.bestStreakLabel, value: NurseProgress.daysText(progress.bestStreak))
            CareStatRow(label: NurseProgress.shieldsLabel, value: NurseProgress.shieldsHeldText(progress.shields))
            Text(NurseProgress.shieldsHelp)
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .card()
    }
}

private struct CareStatRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .foregroundStyle(Theme.secondaryText)
            Spacer(minLength: 12)
            Text(value)
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.text)
                .multilineTextAlignment(.trailing)
        }
        .accessibilityElement(children: .combine)
    }
}

/// This week as 7 small columns of points, the goal as a line, weekday letters under them.
private struct CareWeekCard: View {
    let progress: CareProgress
    let today: DayKey

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            NurseEyebrow(text: NurseProgress.weekTitle, section: .today)
            CareWeekColumns(progress: progress, days: NurseProgress.weekDays(today: today))
                .frame(height: 120)
                // One element: the goal summary, then each day's points.
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(NurseProgress.weekTitle)
                .accessibilityValue(NurseProgress.weekAccessibility(progress, today: today))
            CareWeekLetters(days: NurseProgress.weekDays(today: today))
        }
        .card()
    }
}

private struct CareWeekColumns: View {
    let progress: CareProgress
    let days: [DayKey]

    private var top: Double { Double(max(progress.goal, progress.week.max() ?? 0, 1)) }

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .bottom) {
                HStack(alignment: .bottom, spacing: 10) {
                    ForEach(0..<7, id: \.self) { i in
                        CareWeekColumn(points: progress.week[i], top: top, height: proxy.size.height, met: progress.week[i] >= progress.goal)
                    }
                }
                CareGoalLine()
                    .offset(y: -proxy.size.height * CGFloat(Double(progress.goal) / top))
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .bottom)
        }
    }
}

private struct CareWeekColumn: View {
    let points: Int
    let top: Double
    let height: CGFloat
    let met: Bool

    private var barHeight: CGFloat {
        guard points > 0 else { return 3 }
        return max(3, height * CGFloat(Double(points) / top))
    }

    var body: some View {
        RoundedRectangle(cornerRadius: 4, style: .continuous)
            .fill(met ? Theme.ink(.insights) : Theme.ink(.today))
            .frame(height: barHeight)
            .frame(maxWidth: .infinity)
            .opacity(points == 0 ? 0.3 : 1)
    }
}

/// The daily goal as a dashed line.
private struct CareGoalLine: View {
    var body: some View {
        Rectangle()
            .stroke(Theme.secondaryText, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
            .frame(height: 1)
            .accessibilityHidden(true)
    }
}

private struct CareWeekLetters: View {
    let days: [DayKey]

    var body: some View {
        HStack(spacing: 10) {
            ForEach(days, id: \.self) { day in
                Text(NurseProgress.weekdayLetter(day))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.secondaryText)
                    .frame(maxWidth: .infinity)
            }
        }
        .accessibilityHidden(true)
    }
}

/// "What earns care points", in plain words, with its source.
private struct CareEarnsCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(NurseProgress.earnsTitle)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.text)
                .accessibilityAddTraits(.isHeader)
            ForEach(CareEventKind.allCases, id: \.self) { kind in
                CareEarnsRow(kind: kind)
            }
            Text(NurseProgress.earnsFooter)
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            CareEarnsSource()
        }
        .card()
    }
}

private struct CareEarnsRow: View {
    let kind: CareEventKind

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(kind.earnsTitle)
                .font(.subheadline)
                .foregroundStyle(Theme.text)
            Text(kind.earnsDetail)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.ink(.today))
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }
}

/// The source line: game elements in health apps add a small benefit in randomized trials.
private struct CareEarnsSource: View {
    var body: some View {
        if let entry = EvidenceLibrary.entry(NurseProgress.evidenceID) {
            NavigationLink {
                SourceDetailView(entryID: entry.id)
            } label: {
                CareEarnsSourceLabel(entry: entry)
            }
            .buttonStyle(.plain)
        }
    }
}

private struct CareEarnsSourceLabel: View {
    let entry: EvidenceEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(entry.wording)
                .font(.footnote)
                .foregroundStyle(Theme.text)
                .multilineTextAlignment(.leading)
            Text(entry.shortSource)
                .font(.caption)
                .foregroundStyle(Theme.accent)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .contentShape(Rectangle())
    }
}

private struct YourProgressMilestonesLink: View {
    var body: some View {
        NavigationLink {
            MilestonesScreen()
        } label: {
            HStack {
                Label(NurseProgress.milestonesLink, systemImage: "rosette")
                    .font(.headline)
                    .foregroundStyle(Theme.ink(.insights))
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink(.insights))
                    .accessibilityHidden(true)
            }
            .card()
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Settings (§2, §6)

/// "Daily care goal" (10, 20, 30 or 50) and the "Streak reminder" switch. Nurse app, subscribers.
struct CareGoalSettingsSection: View {
    @Environment(AppModel.self) private var model
    @State private var denied = false

    var body: some View {
        @Bindable var model = model
        Section {
            Picker("Points a day", selection: $model.careGoal) {
                ForEach(NurseProgress.goals, id: \.self) { goal in
                    Text("\(goal) points").tag(goal)
                }
            }
            Toggle(NurseProgress.reminderSwitch, isOn: $model.streakReminderEnabled)
            if denied {
                Text("Notifications are turned off for \(AppInfo.name). You can allow them in the Settings app.")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
            }
        } header: {
            Text(NurseProgress.goalSettingTitle)
        } footer: {
            Text(NurseProgress.goalSettingHelp)
        }
        .onChange(of: model.streakReminderEnabled) { _, on in update(on) }
        // Simple mode hides the plant, points, streak and celebrations (docs/SHIFTBLOOM-TRUST.md SB-10).
        Section {
            Toggle(TimeOffCopy.simpleMode, isOn: $model.simpleMode)
        } footer: {
            Text(TimeOffCopy.simpleModeFooter)
        }
    }

    private func update(_ on: Bool) {
        guard on else {
            model.refreshStreakReminder()
            return
        }
        Task {
            if await ReminderScheduler.requestPermission() {
                denied = false
                model.refreshStreakReminder()
            } else {
                denied = true
                model.streakReminderEnabled = false
            }
        }
    }
}
