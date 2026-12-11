import SwiftUI

// The shift sleep planner (docs/NURSE-HOOK.md part 3), Shiftbloom only.
// The times come from ShiftSleepPlanner in BurnoutGuardCore/ShiftSleepPlanner.swift.
// General sleep tips from published research, not medical advice. Nothing is sent anywhere.
// Bodies are kept small with typed helpers so the type checker stays fast.

// MARK: - Entry points

/// Library: a row under "Shifts and staffing".
struct ShiftSleepLibraryRow: View {
    var body: some View {
        NavigationLink {
            ShiftSleepPlannerView()
        } label: {
            Text(ShiftSleepPlanner.title)
                .font(.headline)
        }
    }
}

// MARK: - The screen

struct ShiftSleepPlannerView: View {
    var body: some View {
        ScrollView {
            ShiftSleepPlannerSections()
                .padding(20)
        }
        .screenBackground()
        .navigationTitle("Plan sleep around a shift")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// The planner without its screen: inputs, summary, timeline, reminders and footer.
/// Shown on ShiftSleepPlannerView and, in the nurse app, inline on the Sleep tab.
struct ShiftSleepPlannerSections: View {
    @Environment(AppModel.self) private var model
    @State private var inputs: ShiftSleepInputs = ShiftSleepInputs.defaults(lastShift: nil, now: Date())
    @State private var loaded = false
    @State private var reminderStatus: [ShiftSleepReminder: String] = [:]
    /// The inputs the planner itself set (loading or a My shifts request); changes from these are the user's.
    @State private var autoInputs: ShiftSleepInputs?

    private var plan: ShiftSleepPlan? { ShiftSleepPlanner.plan(inputs) }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ShiftSleepInputsCard(inputs: $inputs)
            if let plan {
                ShiftSleepResult(plan: plan, startDay: inputs.start)
                ShiftSleepRemindersCard(inputs: $inputs, status: reminderStatus)
            } else {
                Text(ShiftSleepPlanner.invalidLengthMessage)
                    .font(.headline)
                    .foregroundStyle(Theme.warm)
                    .card()
            }
            Text(ShiftSleepPlanner.footer)
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)
            WellnessDisclaimer()
        }
        .onAppear(perform: load)
        .onChange(of: inputs) { _, next in
            model.saveShiftSleep(next, byUser: next != autoInputs)
            Task { await syncReminders(next) }
        }
        .onChange(of: model.plannerRequest) { _, request in
            applyRequest(request)
        }
    }

    /// Starts on the next shift in My shifts, if there is one (docs/NURSE-SHIFTS.md).
    private func load() {
        guard !loaded else { return }
        loaded = true
        inputs = model.plannerStartingInputs()
        autoInputs = inputs
        applyRequest(model.plannerRequest)
    }

    /// My shifts' next-shift line was tapped: show that shift here.
    private func applyRequest(_ request: ShiftSleepInputs?) {
        guard let request else { return }
        inputs = request
        autoInputs = request
        model.plannerRequest = nil
    }

    /// Schedules the switched-on reminders for the shown times; cancels the others.
    private func syncReminders(_ current: ShiftSleepInputs) async {
        let shown: ShiftSleepPlan? = ShiftSleepPlanner.plan(current)
        for reminder in ShiftSleepReminder.allCases {
            let isOn: Bool = reminder == .caffeine ? current.caffeineReminder : current.windDownReminder
            guard isOn, let minute = shown?.minute(of: reminder.item) else {
                ReminderScheduler.cancelShiftSleepReminder(reminder)
                reminderStatus[reminder] = nil
                continue
            }
            let when: Date = ShiftSleepPlanner.date(ofMinute: minute, startDay: current.start)
            // Quiet on time off (docs/SHIFTBLOOM-TRUST.md 0.4); Today's Time off line says reminders are quiet.
            guard !model.isTimeOff(when) else {
                ReminderScheduler.cancelShiftSleepReminder(reminder)
                reminderStatus[reminder] = nil
                continue
            }
            let result: ShiftSleepReminderResult = await ReminderScheduler.scheduleShiftSleepReminder(reminder, at: when)
            reminderStatus[reminder] = result.message
        }
    }
}

// MARK: - Inputs

private struct ShiftSleepInputsCard: View {
    @Binding var inputs: ShiftSleepInputs

    private var kind: Binding<ShiftSleepKind> {
        Binding<ShiftSleepKind>(
            get: { inputs.kind },
            set: { inputs = inputs.switching(to: $0) }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Shift")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.text)
            Picker("Shift", selection: kind) {
                ForEach(ShiftSleepKind.allCases) { k in
                    Text(k.label).tag(k)
                }
            }
            .adaptivePickerStyle()
            DatePicker("Starts", selection: $inputs.start, displayedComponents: [.date, .hourAndMinute])
            ShiftEndPicker(inputs: $inputs)
            Stepper(value: $inputs.commute, in: ShiftSleepPlanner.commuteRange, step: ShiftSleepPlanner.commuteStep) {
                Text("\(inputs.commute) min commute")
            }
        }
        .foregroundStyle(Theme.text)
        .card()
    }
}

/// "Ends": a time, shown with "next day" when it falls on the day after the start.
private struct ShiftEndPicker: View {
    @Binding var inputs: ShiftSleepInputs

    private var end: Binding<Date> {
        Binding<Date>(
            get: { ShiftSleepPlanner.date(ofMinute: inputs.endMinute, startDay: inputs.start) },
            set: { newValue in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                inputs.endMinute = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
            }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            DatePicker("Ends", selection: end, displayedComponents: .hourAndMinute)
            if inputs.endsNextDay() {
                Text("next day")
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
    }
}

// MARK: - Summary and timeline

/// Short-time labels for plan minutes, relative to the shift's start day.
private struct PlanClock {
    let startDay: Date

    func date(_ minute: Int) -> Date {
        ShiftSleepPlanner.date(ofMinute: minute, startDay: startDay)
    }

    func time(_ minute: Int) -> String {
        date(minute).formatted(date: .omitted, time: .shortened)
    }

    /// "the day before", "next day", a weekday further out, or nil on the start day.
    func day(_ minute: Int) -> String? {
        switch ShiftSleepPlanner.dayOffset(ofMinute: minute) {
        case 0: return nil
        case -1: return "the day before"
        case 1: return "next day"
        default: return date(minute).formatted(.dateTime.weekday(.wide))
        }
    }
}

struct ShiftSleepResult: View {
    let plan: ShiftSleepPlan
    let startDay: Date

    private var clock: PlanClock { PlanClock(startDay: startDay) }

    private var summary: String {
        let cutoff: Int = plan.minute(of: .caffeineCutoff) ?? plan.sleepStart
        return "Sleep \(clock.time(plan.sleepStart)) to \(clock.time(plan.sleepEnd)). Last caffeine \(clock.time(cutoff))."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(summary)
                .font(.headline)
                .foregroundStyle(Theme.text)
                .fixedSize(horizontal: false, vertical: true)
            ForEach(plan.items) { item in
                ShiftSleepRow(item: item, clock: clock)
            }
        }
        .card()
    }
}

private struct ShiftSleepRow: View {
    let item: ShiftSleepItem
    let clock: PlanClock
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .subheadline) private var timeWidth: CGFloat = 96

    var body: some View {
        // At accessibility sizes the time goes above the text, so neither is squeezed.
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 6) {
                ShiftSleepTimeLabel(item: item, clock: clock)
                ShiftSleepRowText(id: item.id)
            }
        } else {
            HStack(alignment: .top, spacing: 12) {
                ShiftSleepTimeLabel(item: item, clock: clock)
                    .frame(width: timeWidth, alignment: .leading)
                Image(systemName: ShiftSleepRow.symbol(item.id))
                    .foregroundStyle(Theme.accent)
                    .iconColumn(24)
                    .accessibilityHidden(true)
                ShiftSleepRowText(id: item.id)
            }
        }
    }

    static func symbol(_ id: ShiftSleepItemID) -> String {
        switch id {
        case .shiftStart: return "briefcase"
        case .nap: return "zzz"
        case .shiftEnd: return "flag"
        case .sunglasses: return "sunglasses"
        case .driveCheck: return "car"
        case .caffeineCutoff: return "cup.and.saucer"
        case .windDown: return "moon"
        case .sleep: return "bed.double"
        case .wake: return "alarm"
        }
    }
}

private struct ShiftSleepTimeLabel: View {
    let item: ShiftSleepItem
    let clock: PlanClock

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if item.id == .nap {
                Text("On a break")
                    .font(.subheadline.weight(.semibold))
            } else {
                Text(clock.time(item.minute))
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                if let day = clock.day(item.minute) {
                    Text(day)
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                }
            }
        }
        .foregroundStyle(Theme.text)
        .accessibilityElement(children: .combine)
    }
}

private struct ShiftSleepRowText: View {
    let id: ShiftSleepItemID

    private var entry: EvidenceEntry? {
        id.evidenceID.flatMap { EvidenceLibrary.entry($0) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(id.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.text)
            if let line = id.line {
                Text(line)
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let entry {
                NavigationLink {
                    SourceDetailView(entryID: entry.id)
                } label: {
                    Text("Source: \(entry.shortSource)")
                        .font(.caption)
                        .foregroundStyle(Theme.accent)
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Reminders

private struct ShiftSleepRemindersCard: View {
    @Binding var inputs: ShiftSleepInputs
    let status: [ShiftSleepReminder: String]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ShiftSleepReminderSwitch(reminder: .caffeine, isOn: $inputs.caffeineReminder,
                                     status: status[.caffeine])
            ShiftSleepReminderSwitch(reminder: .windDown, isOn: $inputs.windDownReminder,
                                     status: status[.windDown])
        }
        .card()
    }
}

private struct ShiftSleepReminderSwitch: View {
    let reminder: ShiftSleepReminder
    @Binding var isOn: Bool
    let status: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle(reminder.switchLabel, isOn: $isOn)
                .tint(Theme.accent)
                .foregroundStyle(Theme.text)
            if let status {
                Text(status)
                    .font(.footnote)
                    .foregroundStyle(Theme.warm)
            }
        }
    }
}
