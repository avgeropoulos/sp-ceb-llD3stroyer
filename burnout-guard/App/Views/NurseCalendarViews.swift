#if NURSE
import SwiftUI
import UIKit

// Your calendar (docs/NURSE-CALENDAR.md parts 1 and 2), Nurse Burnout Guard only: the two rows
// under the My shifts strip. The import and the .ics file come from NurseCalendar and
// ShiftCalendarFile in BurnoutGuardCore/NurseCalendar.swift; the calendar is read by CalendarReader.
// The import is never automatic. Event titles are shown in the preview and never stored.
// Bodies are kept small with typed helpers so the type checker stays fast.

/// "Import from your calendar" and "Add to your calendar".
struct MyShiftsCalendarRows: View {
    @State private var importing = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Button { importing = true } label: {
                CalendarRowLabel(title: NurseCalendar.importRow, line: NurseCalendar.importRowLine,
                                 symbol: "calendar.badge.plus")
            }
            .buttonStyle(.plain)
            CalendarExportRow()
        }
        .sheet(isPresented: $importing) {
            CalendarImportSheet()
        }
    }
}

private struct CalendarRowLabel: View {
    let title: String
    let line: String?
    let symbol: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .foregroundStyle(Theme.ink(.sleep))
                .frame(width: 24)
                .accessibilityHidden(true)
            CalendarRowText(title: title, line: line)
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)
                .accessibilityHidden(true)
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }
}

private struct CalendarRowText: View {
    let title: String
    let line: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.text)
            if let line {
                Text(line)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
            }
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Add to your calendar

private struct ShareFile: Identifiable {
    let url: URL
    var id: String { url.path }
}

/// Writes the strip's shifts (today and later) to an .ics file and opens the share sheet.
/// No calendar permission: the user's calendar app does the import.
private struct CalendarExportRow: View {
    @Environment(AppModel.self) private var model
    @State private var file: ShareFile?

    var body: some View {
        let enabled: Bool = model.hasUpcomingShifts
        Button(action: export) {
            CalendarRowLabel(title: NurseCalendar.exportRow, line: nil, symbol: "square.and.arrow.up")
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.45)
        .sheet(item: $file) { item in
            ActivityShareSheet(url: item.url)
                .presentationDetents([.medium, .large])
        }
    }

    private func export() {
        do {
            file = ShareFile(url: try model.shiftsCalendarFile())
        } catch {
            model.errorMessage = "Your shifts couldn't be written to a file. Please try again."
        }
    }
}

/// The system share sheet for one file.
struct ActivityShareSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

// MARK: - Import from your calendar

private enum ImportStage: Equatable {
    case loading, denied, preview
    case added(Int)
}

/// Access, then the preview (with the calendars to read), then "Added {n} shifts.".
private struct CalendarImportSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    /// Made when the sheet starts, not on every view update.
    @State private var reader: CalendarReader?
    @State private var stage: ImportStage = .loading
    @State private var calendars: [CalendarChoice] = []
    @State private var chosen: Set<String> = []
    @State private var found = CalendarImport(shifts: [], skipped: [])
    @State private var included: Set<DayKey> = []
    @State private var kinds: [DayKey: ShiftSleepKind] = [:]

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(NurseCalendar.importRow)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(isAdded ? "Done" : "Cancel") { dismiss() }
                    }
                }
        }
        .task { await start() }
    }

    private var isAdded: Bool {
        if case .added = stage { return true }
        return false
    }

    @ViewBuilder private var content: some View {
        switch stage {
        case .loading:
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .denied:
            CalendarAccessOff()
        case .preview:
            CalendarImportPreview(found: found, calendars: calendars, chosen: chosenBinding,
                                  included: $included, kinds: $kinds, add: add)
        case .added(let n):
            CalendarImportAdded(count: n) { dismiss() }
        }
    }

    /// Ticking a calendar is remembered by id and reads the calendar again.
    private var chosenBinding: Binding<Set<String>> {
        Binding<Set<String>>(
            get: { chosen },
            set: { next in
                chosen = next
                model.saveCalendarIds(next.sorted())
                readEvents(ids: next)
            }
        )
    }

    private func start() async {
        guard stage == .loading else { return }
        let reader = CalendarReader()
        self.reader = reader
        switch CalendarReader.access {
        case .granted:
            load(reader)
        case .notAsked:
            let allowed: Bool = await reader.requestAccess()
            if allowed { load(reader) } else { stage = .denied }
        case .denied:
            stage = .denied
        }
    }

    /// All calendars are ticked the first time; after that, the ones chosen before.
    private func load(_ reader: CalendarReader) {
        calendars = reader.calendars()
        let all = Set(calendars.map(\.id))
        let saved = Set(model.calendarIds).intersection(all)
        let ids: Set<String> = saved.isEmpty ? all : saved
        chosen = ids
        readEvents(with: reader, ids: ids)
    }

    private func readEvents(with given: CalendarReader? = nil, ids: Set<String>) {
        let events: [CalendarEvent] = (given ?? reader)?.events(calendarIds: ids) ?? []
        found = NurseCalendar.importEvents(events, existingDates: model.shiftDates, today: DayKey(Date()))
        included = Set(found.shifts.map(\.date))
        kinds = Dictionary(found.shifts.map { ($0.date, $0.kind) }, uniquingKeysWith: { first, _ in first })
        stage = .preview
    }

    private func add() {
        model.saveCalendarIds(chosen.sorted())
        let shifts: [RosterShift] = found.shifts
            .filter { included.contains($0.date) }
            .map { $0.rosterShift(kind: kinds[$0.date]) }
        stage = .added(model.importShifts(shifts))
    }
}

/// Access refused: the line and a button to the app's settings.
private struct CalendarAccessOff: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(NurseCalendar.accessOff)
                .foregroundStyle(Theme.text)
                .fixedSize(horizontal: false, vertical: true)
            Button("Open Settings", action: openSettings)
                .buttonStyle(PrimaryButtonStyle())
            Spacer()
        }
        .padding(24)
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}

private struct CalendarImportAdded: View {
    let count: Int
    let done: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label(NurseCalendar.addedText(count), systemImage: "checkmark.circle")
                .font(.headline)
                .foregroundStyle(Theme.text)
            Button("Done", action: done)
                .buttonStyle(PrimaryButtonStyle())
            Spacer()
        }
        .padding(24)
    }
}

// MARK: - The preview

private struct CalendarImportPreview: View {
    let found: CalendarImport
    let calendars: [CalendarChoice]
    @Binding var chosen: Set<String>
    @Binding var included: Set<DayKey>
    @Binding var kinds: [DayKey: ShiftSleepKind]
    let add: () -> Void

    private var count: Int { found.shifts.filter { included.contains($0.date) }.count }

    var body: some View {
        Form {
            Section {
                ForEach(found.shifts) { shift in
                    ImportedShiftRow(shift: shift, isOn: isOn(shift.date), kind: kind(shift))
                }
            } header: {
                Text(NurseCalendar.foundText(found.shifts.count))
            }
            SkippedEventsSection(skipped: found.listedSkipped)
            CalendarChoiceSection(calendars: calendars, chosen: $chosen)
            Section {
                Button(NurseCalendar.addText(count), action: add)
                    .disabled(count == 0)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
        }
    }

    private func isOn(_ date: DayKey) -> Binding<Bool> {
        Binding<Bool>(
            get: { included.contains(date) },
            set: { on in
                if on { included.insert(date) } else { included.remove(date) }
            }
        )
    }

    private func kind(_ shift: ImportedShift) -> Binding<ShiftSleepKind> {
        Binding<ShiftSleepKind>(
            get: { kinds[shift.date] ?? shift.kind },
            set: { kinds[shift.date] = $0 }
        )
    }
}

/// "Tue, Dec 8: Night, 7:00 PM to 7:00 AM", the event title under it, a switch and the kind picker.
private struct ImportedShiftRow: View {
    let shift: ImportedShift
    @Binding var isOn: Bool
    @Binding var kind: ShiftSleepKind

    private var line: String {
        let day: Date = shift.date.date()
        let date: String = day.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
        let start: String = ShiftSleepPlanner.date(ofMinute: shift.start, startDay: day).formatted(date: .omitted, time: .shortened)
        let end: String = ShiftSleepPlanner.date(ofMinute: shift.end, startDay: day).formatted(date: .omitted, time: .shortened)
        return NurseCalendar.previewLine(date: date, kind: kind, start: start, end: end)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle(isOn: $isOn) {
                ImportedShiftText(line: line, title: shift.title)
            }
            .tint(Theme.accent)
            Picker("Shift", selection: $kind) {
                ForEach(ShiftSleepKind.allCases) { k in
                    Text(k.label).tag(k)
                }
            }
            .pickerStyle(.segmented)
            .disabled(!isOn)
        }
        .padding(.vertical, 4)
    }
}

private struct ImportedShiftText: View {
    let line: String
    let title: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(line)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.text)
            if !title.isEmpty {
                Text(title)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// "Skipped {m}", expandable, each event with its reason. Events outside the 14 days are not listed.
private struct SkippedEventsSection: View {
    let skipped: [SkippedEvent]

    var body: some View {
        if !skipped.isEmpty {
            Section {
                DisclosureGroup(NurseCalendar.skippedText(skipped.count)) {
                    ForEach(Array(skipped.enumerated()), id: \.offset) { _, event in
                        SkippedEventRow(event: event)
                    }
                }
            }
        }
    }
}

private struct SkippedEventRow: View {
    let event: SkippedEvent

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(event.title)
                .font(.subheadline)
                .foregroundStyle(Theme.text)
            Text(event.reason.text ?? "")
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Which calendars to read, remembered by id.
private struct CalendarChoiceSection: View {
    let calendars: [CalendarChoice]
    @Binding var chosen: Set<String>

    var body: some View {
        Section("Calendars") {
            ForEach(calendars) { c in
                Toggle(isOn: binding(c.id)) {
                    CalendarRowText(title: c.title, line: c.source.isEmpty ? nil : c.source)
                }
                .tint(Theme.accent)
            }
        }
    }

    private func binding(_ id: String) -> Binding<Bool> {
        Binding<Bool>(
            get: { chosen.contains(id) },
            set: { on in
                var next = chosen
                if on { next.insert(id) } else { next.remove(id) }
                chosen = next
            }
        )
    }
}
#endif
