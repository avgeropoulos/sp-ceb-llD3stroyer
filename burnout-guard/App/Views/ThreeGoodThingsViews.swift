import SwiftUI

// Three good things (docs/NURSE-SHIFTS.md part 2), Shiftbloom only: the card on My plan,
// the entry sheet, past entries and the Today row. The rules and wording come from ThreeGoodThings
// in BurnoutGuardCore/ThreeGoodThings.swift. Entries stay on the phone.
// Bodies are kept small with typed helpers so the type checker stays fast.

/// My plan: the card, then "See past entries" when there are any.
struct ThreeGoodThingsSection: View {
    var body: some View {
        ThreeGoodThingsCard()
        PastGoodThingsRow()
    }
}

private struct ThreeGoodThingsCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(ThreeGoodThings.title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.text)
                .accessibilityAddTraits(.isHeader)
            Text(ThreeGoodThings.line)
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            GoodThingsTonightStatus()
            GoodThingsCountLine()
            GoodThingsSources()
            GoodThingsReminderControls()
        }
        .card()
    }
}

/// "Write tonight's three", or "Done for today" with a check and "Edit".
private struct GoodThingsTonightStatus: View {
    @Environment(AppModel.self) private var model
    @Environment(NurseNavigation.self) private var navigation

    var body: some View {
        if model.goodThingsDoneTonight {
            HStack(spacing: 12) {
                Label(ThreeGoodThings.doneLabel, systemImage: "checkmark.circle.fill")
                    .font(.headline)
                    .foregroundStyle(Theme.ink(.plan))
                Spacer(minLength: 8)
                Button(ThreeGoodThings.editButton) { navigation.writingGoodThings = true }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.ink(.plan))
                    .frame(minWidth: 44, minHeight: 44)
                    .accessibilityLabel("Edit tonight's three good things")
            }
        } else {
            Button(ThreeGoodThings.writeButton) { navigation.writingGoodThings = true }
                .buttonStyle(PrimaryButtonStyle())
        }
    }
}

private struct GoodThingsCountLine: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let line = ThreeGoodThings.countLine(model.goodThingsCount) {
            Text(line)
                .font(.subheadline)
                .foregroundStyle(Theme.text)
        }
    }
}

/// The source line (three-good-things-hcw) and "See the research".
private struct GoodThingsSources: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let entry = EvidenceLibrary.entry(ThreeGoodThings.sourceID) {
                NavigationLink {
                    SourceDetailView(entryID: entry.id)
                } label: {
                    Text("Source: \(entry.shortSource)")
                        .font(.caption)
                        .foregroundStyle(Theme.ink(.plan))
                        .multilineTextAlignment(.leading)
                        .frame(minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            NavigationLink {
                GoodThingsResearchView()
            } label: {
                TextLinkLabel(text: ThreeGoodThings.seeResearch, section: .plan)
            }
            .buttonStyle(.plain)
        }
    }
}

/// "Remind me each evening" and its time (21:00 unless changed).
private struct GoodThingsReminderControls: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        VStack(alignment: .leading, spacing: 8) {
            Toggle(ThreeGoodThings.reminderSwitch, isOn: $model.goodThingsReminderEnabled)
                .tint(Theme.accent)
                .foregroundStyle(Theme.text)
            if model.goodThingsReminderEnabled {
                DatePicker("Time", selection: $model.goodThingsReminderTime, displayedComponents: .hourAndMinute)
                    .foregroundStyle(Theme.text)
            }
        }
        .onChange(of: model.goodThingsReminderEnabled) { _, _ in model.refreshGoodThingsReminder() }
        .onChange(of: model.goodThingsReminderTime) { _, _ in model.refreshGoodThingsReminder() }
    }
}

/// The two studies behind the card.
private struct GoodThingsResearchView: View {
    private var entries: [EvidenceEntry] {
        ThreeGoodThings.researchIDs.compactMap { EvidenceLibrary.entry($0) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(entries) { entry in
                    GoodThingsResearchRow(entry: entry)
                }
                WellnessDisclaimer()
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle(ThreeGoodThings.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct GoodThingsResearchRow: View {
    let entry: EvidenceEntry

    var body: some View {
        NavigationLink {
            SourceDetailView(entryID: entry.id)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Text(entry.wording)
                    .foregroundStyle(Theme.text)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Text(entry.shortSource)
                    .font(.caption)
                    .foregroundStyle(Theme.ink(.plan))
            }
            .card()
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Past entries

/// "See past entries", shown when there are entries from the last 30 days.
private struct PastGoodThingsRow: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if !model.recentGoodThings.isEmpty {
            NavigationLink {
                PastGoodThingsView()
            } label: {
                PastGoodThingsRowLabel()
            }
            .buttonStyle(.plain)
        }
    }
}

private struct PastGoodThingsRowLabel: View {
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "list.bullet")
                .foregroundStyle(Theme.ink(.plan))
                .frame(width: 28)
                .accessibilityHidden(true)
            Text(ThreeGoodThings.seePastEntries)
                .foregroundStyle(Theme.text)
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)
                .accessibilityHidden(true)
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        .card()
    }
}

/// "Past entries": the last 30 days, newest first.
private struct PastGoodThingsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(model.recentGoodThings) { entry in
                    PastGoodThingsEntryCard(entry: entry)
                }
                Text(ThreeGoodThings.privateNote)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle(ThreeGoodThings.pastEntriesTitle)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct PastGoodThingsEntryCard: View {
    let entry: GoodThingsEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(entry.date.date().formatted(.dateTime.weekday(.wide).month(.wide).day()))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.ink(.plan))
            ForEach(Array(entry.items.enumerated()), id: \.offset) { index, item in
                PastGoodThingRow(number: index + 1, item: item)
            }
        }
        .card()
    }
}

private struct PastGoodThingRow: View {
    let number: Int
    let item: GoodThing

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(number).")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.secondaryText)
            VStack(alignment: .leading, spacing: 2) {
                if !item.what.isEmpty {
                    Text(item.what)
                        .foregroundStyle(Theme.text)
                }
                if !item.why.isEmpty {
                    Text(item.why)
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - The entry sheet

/// Three numbered fields with prompt chips under the first empty one, Save, and the privacy line.
struct ThreeGoodThingsEntrySheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var items: [GoodThing] = ThreeGoodThings.editableItems(nil)
    @State private var loaded = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    GoodThingsFields(items: $items)
                    Button(ThreeGoodThings.saveButton, action: save)
                        .buttonStyle(PrimaryButtonStyle())
                        .disabled(!ThreeGoodThings.canSave(items))
                    Text(ThreeGoodThings.privateNote)
                        .font(.footnote)
                        .foregroundStyle(Theme.secondaryText)
                }
                .padding(20)
            }
            .screenBackground()
            .navigationTitle(ThreeGoodThings.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .onAppear(perform: load)
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        items = ThreeGoodThings.editableItems(model.goodThingsTonight)
    }

    private func save() {
        model.saveGoodThings(items)
        dismiss()
    }
}

private struct GoodThingsFields: View {
    @Binding var items: [GoodThing]

    private var chipsIndex: Int? { ThreeGoodThings.firstEmptyIndex(items) }

    var body: some View {
        ForEach(0..<ThreeGoodThings.fieldCount, id: \.self) { index in
            VStack(alignment: .leading, spacing: 10) {
                GoodThingField(number: index + 1, item: $items[index])
                if chipsIndex == index {
                    GoodThingPromptChips { prompt in items[index].what = prompt }
                }
            }
        }
    }
}

/// "1." with "What went well?" and, smaller, "Why did it happen?". Up to 200 characters each.
private struct GoodThingField: View {
    let number: Int
    @Binding var item: GoodThing

    private var what: Binding<String> {
        Binding<String>(get: { item.what }, set: { item.what = ThreeGoodThings.limited($0) })
    }

    private var why: Binding<String> {
        Binding<String>(get: { item.why }, set: { item.why = ThreeGoodThings.limited($0) })
    }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(number).")
                .font(.headline)
                .foregroundStyle(Theme.ink(.plan))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 8) {
                TextField(ThreeGoodThings.whatPlaceholder, text: what)
                    .font(.body)
                    .accessibilityLabel("Good thing \(number): what went well?")
                TextField(ThreeGoodThings.whyPlaceholder, text: why)
                    .font(.subheadline)
                    .accessibilityLabel("Good thing \(number): why did it happen? Optional")
            }
            .textFieldStyle(.plain)
            .foregroundStyle(Theme.text)
        }
        .padding(14)
        .frame(minHeight: 44)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

/// Prompts to tap when stuck; each fills the field it sits under.
private struct GoodThingPromptChips: View {
    let fill: (String) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(ThreeGoodThings.prompts, id: \.self) { prompt in
                    Button { fill(prompt) } label: {
                        Text(prompt)
                            .font(.subheadline)
                            .foregroundStyle(Theme.ink(.plan))
                            .padding(.horizontal, 12)
                            .frame(minHeight: 44)
                            .background(Theme.tint(.plan), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Fills in this good thing")
                }
            }
        }
    }
}

// MARK: - Today

/// After 18:00, when tonight's three are not done: "Three good things tonight?" with "Write".
struct GoodThingsTonightTodayRow: View {
    @Environment(AppModel.self) private var model
    @Environment(NurseNavigation.self) private var navigation

    /// Hidden while a roster shift is under way (docs/SHIFTBLOOM-FIRST-WEEK.md B.6).
    private var shows: Bool {
        let now = Date()
        let hour: Int = Calendar.current.component(.hour, from: now)
        return ThreeGoodThings.showsTodayRow(hour: hour, done: model.goodThingsDoneTonight)
            && !model.rosterShiftInProgress(now: now)
    }

    var body: some View {
        if shows {
            HStack(spacing: 12) {
                Image(systemName: "sparkles")
                    .foregroundStyle(Theme.ink(.plan))
                    .accessibilityHidden(true)
                Text(ThreeGoodThings.todayRow)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Button(ThreeGoodThings.todayButton) { navigation.writingGoodThings = true }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.ink(.plan))
                    .frame(minWidth: 44, minHeight: 44)
                    .accessibilityLabel("Write three good things")
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 4)
            .background(Theme.tint(.plan), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }
}
