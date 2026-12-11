import SwiftUI

// My shifts (docs/NURSE-SHIFTS.md part 1), Shiftbloom only: the roster card at the top
// of the Sleep tab. The schedule, alerts and wording come from ShiftSchedule and ShiftRoster in
// BurnoutGuardCore/ShiftSchedule.swift. Everything stays on the phone.
// Bodies are kept small with typed helpers so the type checker stays fast.

/// The "My shifts" card: the 14-day strip, the next shift, the alerts and the reminder switch.
struct MyShiftsCard: View {
    @Environment(AppModel.self) private var model
    @State private var editing: ShiftDayEdit?
    /// The "Your Shiftbloom" home without a plan (docs/SHIFTBLOOM-TRUST.md SB-04): the strip and alerts only,
    /// no editing, with one "See plans" row.
    var readOnly: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(ShiftSchedule.title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.text)
                .accessibilityAddTraits(.isHeader)
            MyShiftsStrip { day in if !readOnly { editing = ShiftDayEdit(date: day) } }
            #if NURSE
            // Your calendar (docs/NURSE-CALENDAR.md parts 1 and 2), nurse app only.
            if !readOnly { MyShiftsCalendarRows() }
            #endif
            MyShiftsSummary()
            if readOnly {
                ReadOnlyPlansRow()
            } else {
                MyShiftsEditingRows()
            }
        }
        .card()
        .sheet(item: $editing) { edit in
            ShiftDaySheet(date: edit.date)
        }
        .onAppear { model.refreshMyShiftsReminders() }
    }
}

/// The widget tip, "Thinking of picking up a shift?" and the reminder switch: with a plan only.
private struct MyShiftsEditingRows: View {
    var body: some View {
        MyShiftsWidgetTip()
        MyShiftsPickUpRow()
        MyShiftsReminderToggle()
    }
}

/// The day being edited, for the sheet.
private struct ShiftDayEdit: Identifiable {
    let date: DayKey
    var id: String { date.description }
}

// MARK: - The strip

/// The next 14 days, today first, 7 at a time (4 at accessibility sizes), scrolling sideways.
private struct MyShiftsStrip: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let open: (DayKey) -> Void

    private var visible: Int { dynamicTypeSize.isAccessibilitySize ? 4 : 7 }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(ShiftRoster.stripDays(today: model.today), id: \.self) { day in
                    ShiftDayTile(day: day, shift: model.rosterShift(on: day), isToday: day == model.today) {
                        open(day)
                    }
                    .containerRelativeFrame(.horizontal, count: visible, spacing: 6)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.viewAligned)
    }
}

/// Time labels for a shift's minutes on its own day.
private struct ShiftTimes {
    let day: DayKey

    func date(_ minute: Int) -> Date {
        ShiftSleepPlanner.date(ofMinute: minute, startDay: day.date())
    }

    func time(_ minute: Int) -> String {
        date(minute).formatted(date: .omitted, time: .shortened)
    }
}

private struct ShiftDayTile: View {
    let day: DayKey
    let shift: RosterShift?
    let isToday: Bool
    let action: () -> Void

    private var accessibilityText: String {
        let date: String = day.date().formatted(.dateTime.weekday(.wide).month(.wide).day())
        let prefix: String = isToday ? "Today, \(date)" : date
        guard let shift else { return "\(prefix): Off" }
        let times = ShiftTimes(day: day)
        return "\(prefix): \(shift.kind.label), \(times.time(shift.start)) to \(times.time(shift.end))"
    }

    var body: some View {
        Button(action: action) {
            ShiftDayTileLabel(day: day, shift: shift, isToday: isToday)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityHint("Opens this day's shift")
        .accessibilityAddTraits(.isButton)
    }
}

private struct ShiftDayTileLabel: View {
    let day: DayKey
    let shift: RosterShift?
    let isToday: Bool

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: 12, style: .continuous) }

    var body: some View {
        VStack(spacing: 4) {
            Text(day.date().formatted(.dateTime.weekday(.narrow)))
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Theme.secondaryText)
            Text(day.date().formatted(.dateTime.day()))
                .font(.headline)
                .foregroundStyle(Theme.text)
            ShiftDayTileKind(shift: shift)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, minHeight: 88)
        .background(shift == nil ? Theme.background : Theme.tint(.sleep), in: shape)
        .overlay(shape.stroke(isToday ? Theme.ink(.sleep) : Color.clear, lineWidth: 2))
        .contentShape(shape)
    }
}

private struct ShiftDayTileKind: View {
    let shift: RosterShift?

    var body: some View {
        if let shift {
            VStack(spacing: 2) {
                Image(systemName: shift.kind.symbolName)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink(.sleep))
                Text(shift.shortLabel)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Theme.ink(.sleep))
            }
        } else {
            Text("Off")
                .font(.caption2)
                .foregroundStyle(Theme.secondaryText)
        }
    }
}

// MARK: - Next shift and alerts

/// The empty line, or the next shift and the alerts.
private struct MyShiftsSummary: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let schedule: ShiftScheduleResult = model.shiftSchedule
        if schedule.shifts.isEmpty {
            Text(ShiftSchedule.emptyLine)
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        } else {
            if let next = ShiftRoster.nextShift(schedule, now: Date()) {
                NextShiftButton(next: next)
            }
            MyShiftsAlerts(schedule: schedule, today: model.today)
        }
    }
}

/// "Next: Night, Tue 7:00 PM. Sleep 8:00 AM to 3:00 PM, last caffeine 2:00 AM." Loads the shift into the planner.
private struct NextShiftButton: View {
    @Environment(AppModel.self) private var model
    let next: ScheduledShiftPlan

    private func date(_ minute: Int, now: Date) -> Date {
        ShiftRoster.date(ofMinute: minute, day: next.shift.day, today: now)
    }

    private func time(_ minute: Int, now: Date) -> String {
        date(minute, now: now).formatted(date: .omitted, time: .shortened)
    }

    private var text: String {
        let now = Date()
        let plan: ShiftSleepPlan = next.plan
        let caffeine: Int = plan.minute(of: .caffeineCutoff) ?? plan.sleepStart
        let day: String = date(next.shift.start, now: now).formatted(.dateTime.weekday(.abbreviated))
        return ShiftSchedule.nextShiftLine(kind: next.shift.kind, day: day, start: time(next.shift.start, now: now),
                                           sleep: time(plan.sleepStart, now: now), wake: time(plan.sleepEnd, now: now),
                                           caffeine: time(caffeine, now: now))
    }

    private func load() {
        model.plannerRequest = ShiftRoster.plannerInputs(for: next.shift, base: model.shiftSleepInputsOrDefaults(),
                                                         now: Date())
    }

    var body: some View {
        Button(action: load) {
            HStack(alignment: .center, spacing: 8) {
                Text(text)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.text)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Image(systemName: "chevron.down")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink(.sleep))
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Shows this shift in the planner below")
    }
}

private struct MyShiftsAlerts: View {
    let schedule: ShiftScheduleResult
    let today: DayKey

    private var alerts: [ShiftAlert] {
        ShiftSchedule.alerts(schedule) { offset in
            today.adding(days: offset).date().formatted(.dateTime.weekday(.wide))
        }
    }

    var body: some View {
        ForEach(Array(alerts.enumerated()), id: \.offset) { _, alert in
            ShiftAlertRow(alert: alert)
        }
    }
}

/// One alert, in the Today tint with the Today ink icon, and its source lines.
struct ShiftAlertRow: View {
    let alert: ShiftAlert

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle")
                .foregroundStyle(Theme.ink(.today))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(alert.text)
                    .font(.subheadline)
                    .foregroundStyle(Theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                ShiftAlertSources(entryIDs: alert.evidenceIDs)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .background(Theme.tint(.today), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

/// One source: "Source: Kubo et al., 2022", opening its page. Two or more: one row, "Sources: A and B",
/// opening a short list, so the 44pt targets don't stack with gaps (docs/SHIFTBLOOM-TRUST.md SB-01).
private struct ShiftAlertSources: View {
    let entryIDs: [String]

    private var entries: [EvidenceEntry] { entryIDs.compactMap { EvidenceLibrary.entry($0) } }

    var body: some View {
        let found = entries
        if found.count == 1, let entry = found.first {
            NavigationLink {
                SourceDetailView(entryID: entry.id)
            } label: {
                ShiftAlertSourceLabel(text: ShiftbloomTrust.sourcesRow([entry.shortSource]))
            }
            .buttonStyle(.plain)
        } else if found.count > 1 {
            NavigationLink {
                ShiftAlertSourcesList(entryIDs: found.map(\.id))
            } label: {
                ShiftAlertSourceLabel(text: ShiftbloomTrust.sourcesRow(found.map(\.shortSource)))
            }
            .buttonStyle(.plain)
        }
    }
}

private struct ShiftAlertSourceLabel: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(Theme.ink(.today))
            .multilineTextAlignment(.leading)
            .frame(minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
    }
}

/// The sources of one alert, each opening its existing source page.
struct ShiftAlertSourcesList: View {
    let entryIDs: [String]

    var body: some View {
        List(entryIDs, id: \.self) { id in
            if let entry = EvidenceLibrary.entry(id) {
                NavigationLink {
                    SourceDetailView(entryID: entry.id)
                } label: {
                    Text(entry.shortSource)
                }
            }
        }
        .navigationTitle("Sources")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Surface the good stuff (docs/SHIFTBLOOM-FIRST-WEEK.md E.19)

/// "Thinking of picking up a shift?": opens "Should I pick up this shift?".
private struct MyShiftsPickUpRow: View {
    var body: some View {
        NavigationLink {
            ExtraShiftView(date: nil, onFinish: nil)
        } label: {
            HStack(spacing: 8) {
                Text(FirstWeek.pickUpRow)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.ink(.sleep))
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink(.sleep))
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Once, after the first shift is saved: the Next shift widget tip, until closed.
private struct MyShiftsWidgetTip: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if model.showsWidgetTip {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "rectangle.on.rectangle")
                    .foregroundStyle(Theme.ink(.sleep))
                    .accessibilityHidden(true)
                Text(FirstWeek.widgetTip)
                    .font(.subheadline)
                    .foregroundStyle(Theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 4)
                MyShiftsWidgetTipClose { model.dismissWidgetTip() }
            }
            .padding(12)
            .background(Theme.tint(.sleep), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }
}

private struct MyShiftsWidgetTipClose: View {
    let close: () -> Void

    var body: some View {
        Button(action: close) {
            Image(systemName: "xmark")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.secondaryText)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Close tip")
    }
}

// MARK: - Reminders

private struct MyShiftsReminderToggle: View {
    @Environment(AppModel.self) private var model

    private var isOn: Binding<Bool> {
        Binding<Bool>(
            get: { model.myShiftsRemindersEnabled },
            set: { model.setMyShiftsReminders($0) }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle(ShiftSchedule.reminderSwitch, isOn: isOn)
                .tint(Theme.accent)
                .foregroundStyle(Theme.text)
            if let status = model.myShiftsReminderStatus {
                Text(status)
                    .font(.footnote)
                    .foregroundStyle(Theme.warm)
            }
        }
    }
}

// MARK: - The day sheet

/// "Day", "Evening", "Night" or "Off", then start and end, then Save. "Off" removes the shift.
private struct ShiftDaySheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let date: DayKey

    @State private var kind: ShiftSleepKind?
    @State private var start: Int = ShiftSleepKind.day.defaultStartMinute
    @State private var end: Int = ShiftSleepKind.day.defaultEndMinute
    @State private var loaded = false

    private var title: String {
        date.date().formatted(.dateTime.weekday(.wide).month(.wide).day())
    }

    private var isValid: Bool {
        guard let kind else { return true }
        return ShiftSleepPlanner.plan(kind: kind, start: start, end: end, commute: model.plannerCommute) != nil
    }

    /// Switching kind: that day's saved times if it is the saved kind, else the planner's defaults.
    private var kindChoice: Binding<ShiftSleepKind?> {
        Binding<ShiftSleepKind?>(
            get: { kind },
            set: { newKind in
                kind = newKind
                guard let newKind else { return }
                var shift: RosterShift = RosterShift.defaults(date: date, kind: newKind)
                if let saved = model.rosterShift(on: date), saved.kind == newKind {
                    shift = saved
                }
                start = shift.start
                end = shift.end
            }
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ShiftKindPicker(kind: kindChoice)
                }
                if kind != nil {
                    ShiftDayTimes(date: date, start: $start, end: $end, isValid: isValid)
                }
                Section {
                    Button("Save", action: save)
                        .disabled(!isValid)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                if model.rosterShift(on: date) == nil {
                    PickUpShiftRow(date: date) { dismiss() }
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .onAppear(perform: load)
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        if let saved = model.rosterShift(on: date) {
            kind = saved.kind
            start = saved.start
            end = saved.end
        }
    }

    private func save() {
        let shift: RosterShift? = kind.map { RosterShift(date: date, kind: $0, start: start, end: end) }
        model.setShift(shift, on: date)
        dismiss()
    }
}

private struct ShiftKindPicker: View {
    @Binding var kind: ShiftSleepKind?

    var body: some View {
        Picker("Shift", selection: $kind) {
            ForEach(ShiftSleepKind.allCases) { k in
                Text(k.label).tag(Optional(k))
            }
            Text("Off").tag(ShiftSleepKind?.none)
        }
        .adaptivePickerStyle()
    }
}

private struct ShiftDayTimes: View {
    let date: DayKey
    @Binding var start: Int
    @Binding var end: Int
    let isValid: Bool

    var body: some View {
        Section {
            MinuteOfDayPicker(title: "Starts", date: date, minute: $start)
            MinuteOfDayPicker(title: "Ends", date: date, minute: $end)
            if end <= start {
                Text("next day")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
            }
            if !isValid {
                Text(ShiftSleepPlanner.invalidLengthMessage)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.warm)
            }
        }
    }
}

/// A time picker for a minute of the day (0..1439).
struct MinuteOfDayPicker: View {
    let title: String
    let date: DayKey
    @Binding var minute: Int

    private var selection: Binding<Date> {
        Binding<Date>(
            get: { ShiftSleepPlanner.date(ofMinute: minute, startDay: date.date()) },
            set: { newValue in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                minute = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
            }
        )
    }

    var body: some View {
        DatePicker(title, selection: selection, displayedComponents: .hourAndMinute)
    }
}

/// A day with no shift: "Thinking of picking it up?" opens "Should I pick up this shift?" for that day
/// (docs/NURSE-TOOLS.md part 1). Adding the shift there closes the day sheet.
private struct PickUpShiftRow: View {
    let date: DayKey
    let finish: () -> Void

    var body: some View {
        Section {
            NavigationLink {
                ExtraShiftView(date: date, onFinish: finish)
            } label: {
                Text(PayText.extraSheetRow)
                    .foregroundStyle(Theme.text)
                    .frame(minHeight: 44, alignment: .leading)
            }
        }
    }
}
