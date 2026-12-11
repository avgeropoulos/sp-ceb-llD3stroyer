import SwiftUI

// License and certifications (docs/NURSE-TOOLS.md part 2), Shiftbloom only, for subscribers:
// the card at the top of Learn, a credential's detail, adding one, adding CE hours and "Renewed".
// Status and pace come from NurseTools.credentialStatus, the wording from CredentialText.
// No state rules are built in. Everything stays on the phone.
// Bodies are kept small with typed helpers so the type checker stays fast.

/// Where the card sends the Learn tab's navigation stack.
struct CredentialRoute: Hashable, Identifiable {
    let id: String
}

/// "Jun 30, 2027".
private func longDay(_ day: DayKey) -> String {
    day.date().formatted(.dateTime.month(.abbreviated).day().year())
}

private extension CredentialState {
    /// Expired in red-orange, due soon in the Today ink, upcoming in the Learn ink, otherwise secondary text.
    var color: Color {
        switch self {
        case .expired: return Theme.warm
        case .dueSoon: return Theme.ink(.today)
        case .upcoming: return Theme.ink(.learn)
        case .ok: return Theme.secondaryText
        }
    }
}

// MARK: - The card

/// Subscribers, or read-only on the "Your Shiftbloom" home (docs/SHIFTBLOOM-TRUST.md SB-04).
/// Rows sorted by expiry; each opens its detail.
struct CredentialsCard: View {
    @Binding var open: CredentialRoute?
    /// No add, edit or delete; one "See plans" row instead. Saved reminders keep firing.
    var readOnly: Bool = false
    @Environment(SubscriptionManager.self) private var subscriptions
    @Environment(AppModel.self) private var model
    @State private var adding = false

    var body: some View {
        if subscriptions.hasAccess || readOnly {
            VStack(alignment: .leading, spacing: 12) {
                Text(CredentialText.title)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Theme.text)
                    .accessibilityAddTraits(.isHeader)
                CredentialRows(open: $open)
                if readOnly {
                    ReadOnlyPlansRow()
                } else {
                    CredentialAddButton { adding = true }
                }
            }
            .card()
            .sheet(isPresented: $adding) {
                AddCredentialSheet()
            }
            .onAppear { model.refreshCredentialReminders() }
        }
    }
}

private struct CredentialRows: View {
    @Binding var open: CredentialRoute?
    @Environment(AppModel.self) private var model

    var body: some View {
        let credentials: [Credential] = model.sortedCredentials
        if credentials.isEmpty {
            Text(CredentialText.emptyLine)
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        } else {
            ForEach(credentials) { credential in
                Button { open = CredentialRoute(id: credential.id) } label: {
                    CredentialRowLabel(credential: credential, status: model.credentialStatus(credential))
                }
                .buttonStyle(.plain)
                .accessibilityHint("Opens this credential")
            }
        }
    }
}

private struct CredentialAddButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(CredentialText.add, systemImage: "plus")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.ink(.learn))
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Add a license or certification")
    }
}

/// The name; "Expires {date}" with the chip; for credentials with CE, a thin bar and "{done} of {need} CE hours".
private struct CredentialRowLabel: View {
    let credential: Credential
    let status: CredentialStatus

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(credential.name)
                    .font(.headline)
                    .foregroundStyle(Theme.text)
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
                    .accessibilityHidden(true)
            }
            CredentialExpiryLine(expires: credential.expires, status: status)
            if let need = credential.ceHoursRequired {
                CredentialProgress(done: status.ceHours, need: need)
            }
        }
        .padding(.vertical, 6)
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

private struct CredentialExpiryLine: View {
    let expires: DayKey
    let status: CredentialStatus

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                expiryText
                CredentialChip(status: status)
            }
            VStack(alignment: .leading, spacing: 4) {
                expiryText
                CredentialChip(status: status)
            }
        }
    }

    private var expiryText: some View {
        Text(CredentialText.expires(longDay(expires)))
            .font(.subheadline)
            .foregroundStyle(Theme.secondaryText)
    }
}

private struct CredentialChip: View {
    let status: CredentialStatus

    var body: some View {
        Text(CredentialText.chip(daysLeft: status.daysLeft))
            .font(.caption.weight(.semibold))
            .foregroundStyle(status.state.color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .overlay(Capsule().stroke(status.state.color, lineWidth: 1))
    }
}

private struct CredentialProgress: View {
    let done: Double
    let need: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ProgressView(value: CredentialText.progressFraction(done: done, need: need))
                .tint(Theme.ink(.learn))
                .accessibilityHidden(true)
            Text(CredentialText.progress(done: done, need: need))
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)
        }
    }
}

// MARK: - Detail

/// The expiry and cycle, the reminder switch, the CE entries in this cycle with "Add CE hours",
/// the pace line, "Renewed" and "Delete".
struct CredentialDetailView: View {
    let id: String
    /// The "Your Shiftbloom" home: no Add CE hours, no Renewed, no Delete and no reminder switch; the reminder
    /// line stays while reminders are on.
    var readOnly: Bool = false
    @Environment(AppModel.self) private var model

    var body: some View {
        Group {
            if let credential = model.credential(id: id) {
                CredentialDetailList(credential: credential, status: model.credentialStatus(credential), readOnly: readOnly)
            } else {
                Color.clear
            }
        }
        .screenBackground()
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct CredentialDetailList: View {
    let credential: Credential
    let status: CredentialStatus
    let readOnly: Bool
    @State private var addingCE = false
    @State private var renewing = false

    var body: some View {
        List {
            CredentialSummarySection(credential: credential, status: status, readOnly: readOnly)
            CredentialCESection(credential: credential, status: status, readOnly: readOnly) { addingCE = true }
            if readOnly {
                Section { ReadOnlyPlansRow() }
            } else {
                CredentialActionsSection(credential: credential) { renewing = true }
            }
        }
        .scrollContentBackground(.hidden)
        .navigationTitle(credential.name)
        .sheet(isPresented: $addingCE) {
            AddCESheet(credentialID: credential.id)
        }
        .sheet(isPresented: $renewing) {
            RenewCredentialSheet(credential: credential)
        }
    }
}

/// Read-only (docs/SHIFTBLOOM-TRUST.md SB-04): no switch; the reminder line stays while reminders are on,
/// since saved reminders keep firing.
private struct CredentialSummarySection: View {
    let credential: Credential
    let status: CredentialStatus
    var readOnly: Bool = false

    var body: some View {
        Section {
            CredentialExpiryLine(expires: credential.expires, status: status)
                .frame(minHeight: 44, alignment: .leading)
            Text(CredentialText.cycle(credential.cycleYears))
                .foregroundStyle(Theme.text)
            if readOnly {
                if credential.remindersOn {
                    CredentialRemindersLine()
                }
            } else {
                CredentialReminderSwitch(credential: credential)
            }
        }
    }
}

/// "At 9:00 AM, 90, 30 and 7 days before." in the phone's own clock format (SB-06a).
private struct CredentialRemindersLine: View {
    private var line: String {
        ReminderCopy.licenseRemindersLine(ReminderTimeText.string(hour: CredentialText.reminderHour, minute: 0))
    }

    var body: some View {
        Text(line)
            .font(.footnote)
            .foregroundStyle(Theme.secondaryText)
            .fixedSize(horizontal: false, vertical: true)
    }
}

private struct CredentialReminderSwitch: View {
    let credential: Credential
    @Environment(AppModel.self) private var model

    private var isOn: Binding<Bool> {
        Binding<Bool>(
            get: { credential.remindersOn },
            set: { on in
                var next = credential
                next.remindersOn = on
                model.saveCredential(next)
            }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle("Remind me before it expires", isOn: isOn)
                .tint(Theme.accent)
                .foregroundStyle(Theme.text)
            CredentialRemindersLine()
            if credential.remindersOn, let status = model.credentialReminderStatus {
                Text(status)
                    .font(.footnote)
                    .foregroundStyle(Theme.warm)
            }
        }
    }
}

private struct CredentialCESection: View {
    let credential: Credential
    let status: CredentialStatus
    var readOnly: Bool = false
    let add: () -> Void
    @Environment(AppModel.self) private var model

    private var entries: [CEEntry] { NurseTools.cycleEntries(credential, ceEntries: model.ceEntries) }

    /// Swipe to delete, except read-only.
    private var deleteAction: ((IndexSet) -> Void)? {
        guard !readOnly else { return nil }
        let ids: [String] = entries.map(\.id)
        let appModel: AppModel = self.model
        return { offsets in
            for i in offsets { appModel.deleteCEEntry(id: ids[i]) }
        }
    }

    var body: some View {
        Section {
            if let need = credential.ceHoursRequired {
                CredentialProgress(done: status.ceHours, need: need)
            }
            if let pace = CredentialText.pace(status.hoursPerMonth) {
                Text(pace)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.text)
            }
            ForEach(entries) { entry in
                CEEntryRow(entry: entry)
            }
            .onDelete(perform: deleteAction)
            if !readOnly {
                Button(CredentialText.addCE, action: add)
                    .frame(minHeight: 44)
            }
        } footer: {
            Text(CredentialText.helpLine)
        }
    }
}

/// Date, title, provider and hours.
private struct CEEntryRow: View {
    let entry: CEEntry

    private var detail: String {
        [longDay(entry.date), entry.provider].filter { !$0.isEmpty }.joined(separator: ", ")
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.title.isEmpty ? "CE hours" : entry.title)
                    .foregroundStyle(Theme.text)
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
            }
            Spacer(minLength: 8)
            Text("\(CredentialText.number(entry.hours)) h")
                .foregroundStyle(Theme.text)
                .monospacedDigit()
                .accessibilityLabel("\(CredentialText.number(entry.hours)) hours")
        }
        .accessibilityElement(children: .combine)
    }
}

private struct CredentialActionsSection: View {
    let credential: Credential
    let renew: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var confirmingDelete = false

    var body: some View {
        Section {
            Button(CredentialText.renewed, action: renew)
                .frame(minHeight: 44)
            Button(CredentialText.delete, role: .destructive) { confirmingDelete = true }
                .frame(minHeight: 44)
        }
        .confirmationDialog("Delete \(credential.name)?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button(CredentialText.delete, role: .destructive) {
                dismiss()
                model.deleteCredential(id: credential.id)
            }
        }
    }
}

// MARK: - Adding and renewing

/// A name (quick picks or any), the expiry date and optional continuing education.
struct AddCredentialSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var expires = Calendar.current.date(byAdding: .year, value: 1, to: Date()) ?? Date()
    @State private var tracksCE = false
    @State private var hoursNeeded: Double = 30
    @State private var cycleYears: Int = Credential.defaultCycleYears

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                CredentialNameSection(name: $name)
                Section {
                    DatePicker("Expires", selection: $expires, displayedComponents: .date)
                }
                CredentialCEInputs(tracksCE: $tracksCE, hoursNeeded: $hoursNeeded, cycleYears: $cycleYears)
            }
            .navigationTitle(CredentialText.add)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(trimmedName.isEmpty)
                }
            }
        }
    }

    private func save() {
        let credential = Credential(name: String(trimmedName.prefix(80)), expires: DayKey(expires),
                                    ceHoursRequired: tracksCE ? hoursNeeded : nil, cycleYears: cycleYears)
        model.saveCredential(credential)
        dismiss()
    }
}

private struct CredentialNameSection: View {
    @Binding var name: String
    /// Grows with the text size (capped so one column always fits), so long names are not cut.
    @ScaledMetric(relativeTo: .subheadline) private var chipWidth: CGFloat = 120

    private var columns: [GridItem] { [GridItem(.adaptive(minimum: min(chipWidth, 280)), spacing: 8)] }

    var body: some View {
        Section {
            TextField("Name", text: $name)
                .frame(minHeight: 44)
            LazyVGrid(columns: columns, alignment: .leading, spacing: 8) {
                ForEach(CredentialText.quickPicks, id: \.self) { pick in
                    QuickPickChip(title: pick, isSelected: name == pick) { name = pick }
                }
            }
            .padding(.vertical, 4)
        }
    }
}

private struct QuickPickChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(isSelected ? Theme.background : Theme.ink(.learn))
                .multilineTextAlignment(.leading)
                .padding(.horizontal, 10)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .background(isSelected ? Theme.ink(.learn) : Theme.tint(.learn),
                            in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct CredentialCEInputs: View {
    @Binding var tracksCE: Bool
    @Binding var hoursNeeded: Double
    @Binding var cycleYears: Int

    var body: some View {
        Section {
            Toggle("Track continuing education", isOn: $tracksCE)
                .tint(Theme.accent)
            if tracksCE {
                Stepper(value: $hoursNeeded, in: 1...200, step: 1) {
                    Text("CE hours needed: \(CredentialText.number(hoursNeeded))")
                }
                Stepper(value: $cycleYears, in: 1...10) {
                    Text(CredentialText.cycle(cycleYears))
                }
            }
        } footer: {
            Text(CredentialText.helpLine)
        }
    }
}

/// Title, provider, hours to the quarter hour and the date.
private struct AddCESheet: View {
    let credentialID: String
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var provider = ""
    @State private var hours: Double = 1
    @State private var date = Date()

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Title", text: $title)
                        .frame(minHeight: 44)
                    TextField("Provider", text: $provider)
                        .frame(minHeight: 44)
                    Stepper(value: $hours, in: 0.25...100, step: 0.25) {
                        Text("Hours: \(CredentialText.number(hours))")
                    }
                    DatePicker("Date", selection: $date, in: ...Date(), displayedComponents: .date)
                }
            }
            .navigationTitle(CredentialText.addCE)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                }
            }
        }
    }

    private func save() {
        let entry = CEEntry(credentialId: credentialID, date: DayKey(date),
                            title: String(title.trimmingCharacters(in: .whitespacesAndNewlines).prefix(120)),
                            provider: String(provider.trimmingCharacters(in: .whitespacesAndNewlines).prefix(120)),
                            hours: CredentialText.quarterHours(hours))
        model.saveCEEntry(entry)
        dismiss()
    }
}

/// "Renewed": a new expiry date. The old CE entries are kept.
private struct RenewCredentialSheet: View {
    let credential: Credential
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var expires = Date()
    @State private var loaded = false

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("New expiration date", selection: $expires, displayedComponents: .date)
            }
            .navigationTitle(CredentialText.renewed)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                }
            }
        }
        .onAppear(perform: load)
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        let next: DayKey = credential.expires.addingYears(credential.cycleYears)
        expires = next.date()
    }

    private func save() {
        var next = credential
        next.expires = DayKey(expires)
        model.saveCredential(next)
        dismiss()
    }
}
