import SwiftUI

struct HomeView: View {
    @Environment(AppModel.self) private var model
    @Environment(ContentUpdater.self) private var content
    @State private var showingCheckIn = false

    /// The shift in the latest check-in (they are kept oldest first) and the hour now.
    private var headerIllustration: Illustration {
        let latestShift: ShiftType? = model.checkIns.last?.shift
        let hour: Int = Calendar.current.component(.hour, from: Date())
        return Illustration.today(latestShift: latestShift, hour: hour)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let update = content.appUpdate {
                        AppUpdateBanner(message: update.message, storeURL: update.storeURL)
                    }

                    // Shiftbloom only; nothing in Burnout Guard.
                    NurseIllustration(kind: headerIllustration, maxHeight: 140)

                    Text(model.today.date().formatted(.dateTime.weekday(.wide).month().day()))
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)

                    if let checkIn = model.todaysCheckIn {
                        if let nudge = model.todaysNudge {
                            NudgeCard(nudge: nudge)
                        }
                        TodaySummaryCard(checkIn: checkIn) { showingCheckIn = true }
                    } else {
                        CheckInPromptCard { showingCheckIn = true }
                    }

                    if model.report.checkInStreak > 1 {
                        Label("\(model.report.checkInStreak) \(AppInfo.isNurse ? "days" : "mornings") in a row", systemImage: "calendar")
                            .font(.subheadline)
                            .foregroundStyle(Theme.secondaryText)
                    }

                    if case .needMoreData = model.outlook.status, model.outlook.remaining > 0 {
                        Label(model.outlook.remaining == 1
                              ? "Your outlook appears after 1 more check-in."
                              : "Your outlook appears after \(model.outlook.remaining) more check-ins.",
                              systemImage: "chart.line.uptrend.xyaxis")
                            .font(.subheadline)
                            .foregroundStyle(Theme.secondaryText)
                    }

                    WellnessDisclaimer()
                        .padding(.top, 8)
                }
                .padding(20)
            }
            .screenBackground()
            .navigationTitle("Today")
            .sheet(isPresented: $showingCheckIn) {
                CheckInFlowView()
            }
            .alert("Something went wrong", isPresented: Binding(
                get: { model.errorMessage != nil },
                set: { if !$0 { model.errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(model.errorMessage ?? "")
            }
        }
    }
}

/// "Update" banner when a newer app version is out.
struct AppUpdateBanner: View {
    let message: String
    let storeURL: URL

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        // Side by side; the link under the message at accessibility text sizes.
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) {
                    Text(message)
                        .fixedSize(horizontal: false, vertical: true)
                    updateLink
                }
            } else {
                HStack {
                    Text(message)
                    Spacer()
                    updateLink
                }
            }
        }
        .font(.subheadline)
        .card()
    }

    private var updateLink: some View {
        Link("Update", destination: storeURL)
            .font(.subheadline.weight(.semibold))
            .frame(minHeight: 44)
    }
}

/// Today's check-in prompt, before the day's answers.
struct CheckInPromptCard: View {
    let start: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(AppInfo.isNurse ? "Hello" : "Good morning")
                .font(.title2.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            Text(AppInfo.isNurse ? FirstWeek.checkInDescription
                 : "Five quick questions about sleep, energy, mood, your body, and yesterday's downtime.")
                .foregroundStyle(Theme.secondaryText)
            Button("Start today's check-in", action: start)
                .buttonStyle(PrimaryButtonStyle())
        }
        .card()
    }
}

/// Today's answers, with Edit.
struct TodaySummaryCard: View {
    let checkIn: CheckIn
    let edit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("This morning")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button("Edit", action: edit)
                    .font(.subheadline)
                    .frame(minHeight: 44)
                    .accessibilityLabel("Edit today's check-in")
            }
            ScoreTilesRow(checkIn: checkIn)
            Label(checkIn.hadDowntime ? "Had downtime yesterday" : "No real downtime yesterday",
                  systemImage: checkIn.hadDowntime ? "leaf" : "leaf.circle")
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
            if !checkIn.bodySignals.isEmpty {
                Text(BodySignal.allCases.filter(checkIn.bodySignals.contains).map(\.label).joined(separator: " · "))
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
            }
        }
        .card()
    }
}

/// Sleep, energy and mood side by side; stacked at accessibility text sizes so the labels fit.
private struct ScoreTilesRow: View {
    let checkIn: CheckIn
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: 8) { tiles }
        } else {
            HStack(spacing: 12) { tiles }
        }
    }

    @ViewBuilder
    private var tiles: some View {
        ScoreTile(label: "Sleep", value: checkIn.sleep, words: CheckInWords.sleep)
        ScoreTile(label: "Energy", value: checkIn.energy, words: CheckInWords.energy)
        ScoreTile(label: "Mood", value: checkIn.mood, words: CheckInWords.mood)
    }
}

private struct ScoreTile: View {
    let label: String
    let value: Int
    /// The answer words; Shiftbloom shows "4 of 5" with the word under it (docs/SHIFTBLOOM-TRUST.md SB-02b).
    let words: [String]

    var body: some View {
        if AppInfo.isNurse {
            NurseScoreTile(label: label, value: value, words: words)
        } else {
            generalTile
        }
    }

    private var generalTile: some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(.title2.weight(.semibold))
            Text(label)
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Theme.background, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label) \(value) out of 5")
    }
}

/// Shiftbloom's tile: "Energy", "4 of 5" and "Good"; read as "Energy, 4 of 5, Good".
private struct NurseScoreTile: View {
    let label: String
    let value: Int
    let words: [String]

    var body: some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
            Text(CheckInWords.tileValue(value))
                .font(.title3.weight(.semibold))
            Text(CheckInWords.word(words, value))
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Theme.background, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(CheckInWords.accessibilityLabel(title: label, value: value, words: words))
    }
}

/// The break nudge's button. Nurse app: with My shifts, 4 hours into the current or next shift
/// (docs/SHIFTBLOOM-FIRST-WEEK.md B.5); otherwise 4 hours from now.
private struct NudgeBreakReminderButton: View {
    @Environment(AppModel.self) private var model
    @Binding var status: String?

    private var target: Date? { AppInfo.isNurse ? model.breakReminderDate() : nil }

    var body: some View {
        Button(FirstWeek.breakButton(hasShift: target != nil)) {
            let at: Date? = AppInfo.isNurse ? model.breakReminderDate() : nil
            Task { await schedule(at: at) }
        }
        .buttonStyle(PrimaryButtonStyle())
    }

    private func schedule(at date: Date?) async {
        let when: Date?
        if AppInfo.isNurse {
            when = await model.scheduleBreakReminder(at: date)
        } else if let date {
            when = await ReminderScheduler.scheduleBreakReminder(at: date)
        } else {
            when = await ReminderScheduler.scheduleBreakReminder()
        }
        if let when {
            let time: String = Calendar.current.isDateInToday(when)
                ? when.formatted(date: .omitted, time: .shortened)
                : when.formatted(.dateTime.weekday(.wide).hour().minute())
            status = "Reminder set for \(time)."
        } else {
            status = "Couldn't set a reminder. Notifications may be turned off."
        }
    }
}

/// The day's single nudge.
struct NudgeCard: View {
    let nudge: Nudge
    @State private var showingBreathing = false
    @State private var lunchStatus: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Today's nudge", systemImage: "sparkle")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.warm)
            Text(nudge.title)
                .font(.title3.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            Text(nudge.body)
            Text(nudge.reason)
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)

            switch nudge.action {
            case .breathing:
                Button("Start breathing exercise") { showingBreathing = true }
                    .buttonStyle(PrimaryButtonStyle())
            case .lunchReminder:
                if let lunchStatus {
                    Text(lunchStatus)
                        .font(.subheadline)
                        .foregroundStyle(Theme.accent)
                } else if AppInfo.isNurse {
                    NurseLunchReminderButton(status: $lunchStatus)
                } else {
                    Button("Remind me at 12:30") {
                        Task {
                            let scheduled = await ReminderScheduler.scheduleLunchReminder()
                            lunchStatus = scheduled
                                ? "Reminder set for 12:30."
                                : "Couldn't set a reminder. It may be past 12:30, or notifications are turned off."
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                }
            case .breakReminder:
                if let lunchStatus {
                    Text(lunchStatus)
                        .font(.subheadline)
                        .foregroundStyle(Theme.accent)
                } else {
                    NudgeBreakReminderButton(status: $lunchStatus)
                }
            case .planTimeOff:
                Text("Next step: check your time-off balance and pick a date.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.accent)
            case .none:
                EmptyView()
            }

            if nudge.showsSupport {
                Divider()
                SupportResources()
            }
        }
        .card()
        .sheet(isPresented: $showingBreathing) {
            BreathingView()
        }
    }
}

/// Shiftbloom's lunch nudge: the time in the phone's own clock format (docs/SHIFTBLOOM-TRUST.md SB-06a). A lunch
/// time inside a planned sleep window is not set; the button shows the failure line instead (SB-06b).
private struct NurseLunchReminderButton: View {
    @Environment(AppModel.self) private var model
    @Binding var status: String?

    private var time: String { ReminderTimeText.string(hour: 12, minute: 30) }

    var body: some View {
        Button(ReminderCopy.remindAt(time)) {
            let label: String = time
            Task {
                var scheduled = false
                if !model.lunchFallsInSleep() && !model.isTimeOff(Date()) {
                    scheduled = await ReminderScheduler.scheduleLunchReminder()
                }
                status = scheduled ? ReminderCopy.reminderSet(label) : ReminderCopy.reminderFailed(label)
            }
        }
        .buttonStyle(PrimaryButtonStyle())
    }
}
