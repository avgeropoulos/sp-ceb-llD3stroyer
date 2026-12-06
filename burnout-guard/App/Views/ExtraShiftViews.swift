import SwiftUI

// "Should I pick up this shift?" (docs/NURSE-TOOLS.md part 1), Nurse Burnout Guard only, for
// subscribers. Opened from the Hours and pay card and from the My shifts day sheet for a day with no
// shift. The numbers come from NurseTools.extraShift, the sleep plan from the shift sleep planner and
// the alerts from ShiftSchedule with the shift added. Your call: nothing is decided for the nurse.
// Bodies are kept small with typed helpers so the type checker stays fast.

struct ExtraShiftView: View {
    /// The day to start on; nil picks the first day without a shift from today.
    let date: DayKey?
    /// Called after "Add to my shifts" (the day sheet closes itself); nil pops this screen.
    /// "Not this time" always pops this screen.
    let onFinish: (() -> Void)?

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var day: DayKey = DayKey(Date())
    @State private var kind: ShiftSleepKind = .day
    @State private var start: Int = ShiftSleepKind.day.defaultStartMinute
    @State private var end: Int = ShiftSleepKind.day.defaultEndMinute
    @State private var loaded = false

    private var extra: RosterShift { RosterShift(date: day, kind: kind, start: start, end: end) }

    private var plan: ShiftSleepPlan? {
        ShiftSleepPlanner.plan(kind: kind, start: start, end: end, commute: model.plannerCommute)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ExtraShiftInputs(day: $day, kind: $kind, start: $start, end: $end, today: model.today)
                if let plan {
                    ExtraShiftResults(extra: extra, plan: plan)
                    ExtraShiftButtons(add: add, notNow: { dismiss() })
                } else {
                    Text(ShiftSleepPlanner.invalidLengthMessage)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.warm)
                }
                Text(PayText.extraFooter)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle(PayText.extraTitle)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: load)
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        if let date {
            day = date
        } else {
            let days: [DayKey] = ShiftRoster.stripDays(today: model.today)
            day = days.first { model.rosterShift(on: $0) == nil } ?? model.today
        }
    }

    private func add() {
        model.setShift(extra, on: day)
        if let onFinish { onFinish() } else { dismiss() }
    }
}

// MARK: - Inputs

/// The day (within My shifts' 14 days), the kind and the times.
private struct ExtraShiftInputs: View {
    @Binding var day: DayKey
    @Binding var kind: ShiftSleepKind
    @Binding var start: Int
    @Binding var end: Int
    let today: DayKey

    private var dayRange: ClosedRange<Date> {
        today.date()...today.adding(days: ShiftSchedule.horizonDays - 1).date()
    }

    private var dayChoice: Binding<Date> {
        Binding<Date>(get: { day.date() }, set: { day = DayKey($0) })
    }

    private var kindChoice: Binding<ShiftSleepKind> {
        Binding<ShiftSleepKind>(
            get: { kind },
            set: { newKind in
                kind = newKind
                start = newKind.defaultStartMinute
                end = newKind.defaultEndMinute
            }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            DatePicker("Day", selection: dayChoice, in: dayRange, displayedComponents: .date)
            Picker("Shift", selection: kindChoice) {
                ForEach(ShiftSleepKind.allCases) { k in
                    Text(k.label).tag(k)
                }
            }
            .pickerStyle(.segmented)
            MinuteOfDayPicker(title: "Starts", date: day, minute: $start)
            MinuteOfDayPicker(title: "Ends", date: day, minute: $end)
            if end <= start {
                Text("next day")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
            }
        }
        .foregroundStyle(Theme.text)
        .card()
    }
}

// MARK: - Results

private struct ExtraShiftResults: View {
    let extra: RosterShift
    let plan: ShiftSleepPlan
    @Environment(AppModel.self) private var model

    var body: some View {
        let result: ExtraShiftResult = model.extraShift(extra)
        ExtraShiftNumbers(result: result, hasRate: model.paySettingsOrDefaults.hasBaseRate)
        ShiftSleepResult(plan: plan, startDay: extra.date.date())
        ExtraShiftAlerts(extra: extra)
    }
}

/// "+{h} hours, about +{money} before tax", the overtime, the week and the burnout map line.
private struct ExtraShiftNumbers: View {
    let result: ExtraShiftResult
    let hasRate: Bool

    private var addedLine: String {
        PayText.added(minutes: result.addedMinutes, money: hasRate ? Money.format(cents: result.addedCents) : nil)
    }

    private var mapLine: String? {
        guard let a = result.pctBefore, let b = result.pctAfter else { return nil }
        return PayText.mapLine(pctBefore: a, pctAfter: b)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(addedLine)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.text)
            if result.addedOvertimeMinutes > 0 {
                ExtraShiftLine(text: PayText.overtimeShare(result.addedOvertimeMinutes))
            }
            ExtraShiftLine(text: PayText.weekChange(beforeMinutes: result.weekMinutesBefore,
                                                    afterMinutes: result.weekMinutesAfter))
            if let mapLine {
                ExtraShiftLine(text: mapLine)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .card()
        .accessibilityElement(children: .combine)
    }
}

private struct ExtraShiftLine: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(Theme.text)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// The My shifts alerts the shift would add: a run of nights, a quick return or an overlap.
private struct ExtraShiftAlerts: View {
    let extra: RosterShift
    @Environment(AppModel.self) private var model

    private var alerts: [ShiftAlert] {
        let today: DayKey = model.today
        let weekday: (Int) -> String = { offset in
            today.adding(days: offset).date().formatted(.dateTime.weekday(.wide))
        }
        let pair = model.schedules(adding: extra)
        return NurseTools.addedAlerts(before: ShiftSchedule.alerts(pair.before, weekday: weekday),
                                      after: ShiftSchedule.alerts(pair.after, weekday: weekday))
    }

    var body: some View {
        ForEach(Array(alerts.enumerated()), id: \.offset) { _, alert in
            ShiftAlertRow(alert: alert)
        }
    }
}

private struct ExtraShiftButtons: View {
    let add: () -> Void
    let notNow: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            Button(PayText.addToShifts, action: add)
                .buttonStyle(PrimaryButtonStyle())
            Button(action: notNow) {
                Text(PayText.notThisTime)
                    .font(.headline)
                    .foregroundStyle(Theme.accent)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }
}
