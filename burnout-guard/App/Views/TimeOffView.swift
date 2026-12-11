import SwiftUI

// Time off (docs/SHIFTBLOOM-TRUST.md SB-10), Shiftbloom only: a start and end date, inclusive. While today
// is inside it the streak is paused (NurseProgress.progress with timeOff), and check-in, streak, Three good
// things, recap and My shifts reminders are quiet. License and trial reminders still fire. Past ranges
// are kept so the streak stays right; they are in Export and cleared by Delete.
// Bodies are kept small with typed helpers so the type checker stays fast.

/// The Settings row and its footer.
struct TimeOffSettingsSection: View {
    var body: some View {
        Section {
            NavigationLink(TimeOffCopy.row) { TimeOffView() }
        } footer: {
            Text(TimeOffCopy.footer)
        }
    }
}

struct TimeOffView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var from = Date()
    @State private var to = Date()
    @State private var loaded = false

    var body: some View {
        Form {
            Section {
                DatePicker(TimeOffCopy.from, selection: $from, displayedComponents: .date)
                DatePicker(TimeOffCopy.to, selection: $to, in: from..., displayedComponents: .date)
                Button(TimeOffCopy.save, action: save)
            } footer: {
                Text(TimeOffCopy.footer)
            }
            if let current = model.currentTimeOff {
                Section {
                    Text(TimeOffCopy.todayLine(current, today: model.today))
                    Button(TimeOffCopy.endNow, role: .destructive) { model.endTimeOffNow() }
                }
            }
        }
        .navigationTitle(TimeOffCopy.row)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: load)
    }

    /// Starts from the range under way or coming up, else today.
    private func load() {
        guard !loaded else { return }
        loaded = true
        if let range = model.upcomingTimeOff {
            from = range.start.date()
            to = range.end.date()
        }
    }

    private func save() {
        model.saveTimeOff(TimeOffRange(start: DayKey(from), end: DayKey(to)))
        dismiss()
    }
}

/// Today's line while time off is on: "Time off from Dec 20 to Jan 10. Your streak is paused and reminders
/// are quiet." with "End time off now".
struct TimeOffTodayLine: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let current = model.currentTimeOff {
            VStack(alignment: .leading, spacing: 8) {
                Text(TimeOffCopy.todayLine(current, today: model.today))
                    .font(.subheadline)
                    .foregroundStyle(Theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                Button(TimeOffCopy.endNow) { model.endTimeOffNow() }
                    .font(.subheadline.weight(.semibold))
                    .frame(minHeight: 44)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()
        }
    }
}
