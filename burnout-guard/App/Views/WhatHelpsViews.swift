import SwiftUI

// "What helps you most" (docs/NURSE-MAP.md §10), Nurse Burnout Guard only.
// The ranking comes from NurseMap.whatHelps in BurnoutGuardCore/NurseMapWhatHelps.swift.
// Points are estimates on the map's up axis from studies of nurses, not promises.
// Bodies are kept small with typed helpers so the type checker stays fast.

// MARK: - Entry points

/// Today: below the burnout map card. Shows the top two items.
struct WhatHelpsHomeCard: View {
    @Environment(AppModel.self) private var model

    private var top: [NurseHelpItem] { Array(model.whatHelps.prefix(2)) }

    var body: some View {
        NavigationLink {
            WhatHelpsView()
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                Label(NurseMap.whatHelpsTitle, systemImage: "chart.bar.fill")
                    .font(.headline)
                    .foregroundStyle(Theme.text)
                ForEach(top) { item in
                    TopHelpLine(item: item)
                }
                if model.nurseMapResults.isEmpty {
                    Text("\(NurseMap.whatHelpsNoMapPrompt).")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondaryText)
                }
                Text("See what helps")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .card()
    }
}

private struct TopHelpLine: View {
    let item: NurseHelpItem

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(item.name)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.text)
            HStack(spacing: 8) {
                Text(item.pointsLine)
                    .font(.subheadline)
                    .foregroundStyle(Theme.accent)
                EvidenceChip(evidence: item.evidence)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(item.name), \(item.pointsLine). \(item.evidence.spoken)")
    }
}

/// Map screen: directly under the level card.
struct WhatHelpsMapButton: View {
    var body: some View {
        NavigationLink {
            WhatHelpsView()
        } label: {
            Label(NurseMap.whatHelpsTitle, systemImage: "chart.bar.fill")
        }
        .buttonStyle(PrimaryButtonStyle())
    }
}

/// Library: first row of the nurse section.
struct WhatHelpsLibraryRow: View {
    var body: some View {
        NavigationLink {
            WhatHelpsView()
        } label: {
            Text("What helps: ranked for you")
                .font(.headline)
        }
    }
}

// MARK: - The screen

struct WhatHelpsView: View {
    @Environment(AppModel.self) private var model

    private var items: [NurseHelpItem] { model.whatHelps }
    private var hasMap: Bool { !model.nurseMapResults.isEmpty }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                WhatHelpsHeader(top: items.first)
                if !hasMap {
                    WhatHelpsNoMapCard()
                }
                RankedHelpsCard(items: items)
                AlsoShowedPromiseCard()
                Text(NurseMap.whatHelpsFooter)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
                WellnessDisclaimer()
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle("What helps")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct WhatHelpsHeader: View {
    let top: NurseHelpItem?

    private var meaning: String {
        guard let top else { return "" }
        return "Start at the top. \"\(top.name)\" is the biggest drop the evidence points to for you."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(NurseMap.whatHelpsTitle)
                .font(.title2.weight(.bold))
                .foregroundStyle(Theme.text)
            Text("Ranked for you from studies of nurses. The longest bar is the biggest drop.")
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
            MeaningLine(text: meaning)
        }
    }
}

private struct WhatHelpsNoMapCard: View {
    @State private var askingQuestions = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(NurseMap.whatHelpsNoMapPrompt)
                .font(.headline)
                .foregroundStyle(Theme.text)
            Text("Until then, only the routine that trials tested is ranked.")
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
            Button("Take the map") { askingQuestions = true }
                .buttonStyle(PrimaryButtonStyle())
        }
        .card()
        .sheet(isPresented: $askingQuestions) {
            BurnoutMapQuestionsView()
        }
    }
}

// MARK: - Ranked bars

private struct RankedHelpsCard: View {
    let items: [NurseHelpItem]

    /// Every bar uses the same scale: the largest value any row reaches.
    private var scale: Double {
        let highs: [Double] = items.map { max($0.points, $0.showsRange ? $0.high : $0.points) }
        return max(highs.max() ?? 1, 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(NurseMap.whatHelpsUnit)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.secondaryText)
            ForEach(items) { item in
                HelpRow(item: item, scale: scale)
            }
            SeeTheNumbers {
                HelpNumbers(items: items)
            }
        }
        .card()
    }
}

private struct HelpRow: View {
    let item: NurseHelpItem
    let scale: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HelpRowInfo(item: item, scale: scale)
            HelpActions(item: item)
        }
        .padding(.bottom, 4)
    }
}

/// Name, bar, points, chip and why: read as one element.
private struct HelpRowInfo: View {
    let item: NurseHelpItem
    let scale: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(item.name)
                .font(.headline)
                .foregroundStyle(Theme.text)
            HelpBar(item: item, scale: scale)
                .frame(height: 26)
            HelpPointsLine(item: item)
            Text(item.why)
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(item.spoken)
    }
}

private struct HelpPointsLine: View {
    let item: NurseHelpItem

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(item.pointsLine)
                .font(.title3.weight(.bold))
                .foregroundStyle(Theme.accent)
            if let range = item.rangeLine {
                Text("(\(range))")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
            }
            Spacer(minLength: 4)
            EvidenceChip(evidence: item.evidence)
        }
    }
}

/// One big horizontal bar from 0 to the points, with a whisker for the likely range.
private struct HelpBar: View {
    let item: NurseHelpItem
    let scale: Double

    private func x(_ value: Double, _ width: CGFloat) -> CGFloat {
        width * CGFloat(min(max(value / scale, 0), 1))
    }

    var body: some View {
        GeometryReader { geo in
            let w: CGFloat = geo.size.width
            let h: CGFloat = geo.size.height
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Theme.accent.opacity(0.12))
                Capsule()
                    .fill(Theme.accent)
                    .frame(width: max(x(item.points, w), h))
                if item.showsRange {
                    HelpWhisker(from: x(item.low, w), to: x(item.high, w), height: h)
                }
            }
        }
        .accessibilityHidden(true)
    }
}

private struct HelpWhisker: View {
    let from: CGFloat
    let to: CGFloat
    let height: CGFloat

    var body: some View {
        Path { path in
            let mid: CGFloat = height / 2
            path.move(to: CGPoint(x: from, y: mid))
            path.addLine(to: CGPoint(x: to, y: mid))
            path.move(to: CGPoint(x: from, y: mid - 7))
            path.addLine(to: CGPoint(x: from, y: mid + 7))
            path.move(to: CGPoint(x: to, y: mid - 7))
            path.addLine(to: CGPoint(x: to, y: mid + 7))
        }
        .stroke(Theme.text.opacity(0.75), style: StrokeStyle(lineWidth: 2, lineCap: .round))
    }
}

struct EvidenceChip: View {
    let evidence: NurseHelpEvidence

    private var symbol: String {
        switch evidence {
        case .pooledTrials: return "checkmark.seal.fill"
        case .pooledSurveys: return "chart.bar.doc.horizontal"
        case .surveys: return "link"
        }
    }

    var body: some View {
        Label(evidence.label, systemImage: symbol)
            .font(.caption.weight(.semibold))
            .foregroundStyle(Theme.accent)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Theme.accent.opacity(0.12), in: Capsule())
            .lineLimit(1)
            .fixedSize()
    }
}

private struct HelpNumbers: View {
    let items: [NurseHelpItem]

    private func line(_ item: NurseHelpItem) -> String {
        let mid: String = String(format: "%.1f", item.points)
        guard item.low != item.high else { return "\(item.name): \(mid) points" }
        let lo: String = String(format: "%.1f", item.low)
        let hi: String = String(format: "%.1f", item.high)
        return "\(item.name): \(mid) points (95% range \(lo) to \(hi))"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(items) { item in
                Text(line(item))
            }
            Text("The routine uses the pooled trial effect (Hedges' g) times the spread of scores among nurses. Work changes use the survey and pooled odds ratios, turned into points with the square root of 3 divided by pi.")
        }
        .font(.caption)
        .foregroundStyle(Theme.secondaryText)
    }
}

// MARK: - Actions

/// A rounded action label shared by buttons, links and the session menu.
private struct HelpActionLabel: View {
    let title: String
    let systemImage: String
    var filled: Bool = false

    var body: some View {
        Label(title, systemImage: systemImage)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(filled ? Theme.background : Theme.accent)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(filled ? Theme.accent : Theme.accent.opacity(0.12),
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .contentShape(Rectangle())
    }
}

private struct HelpActions: View {
    let item: NurseHelpItem

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HelpPrimaryAction(kind: item.kind)
            if let change = item.workChange {
                PlanToggleButton(change: change)
            }
        }
    }
}

private struct HelpPrimaryAction: View {
    let kind: NurseHelpItem.Kind

    var body: some View {
        switch kind {
        case .program:
            ProgramActions()
        case .breaks:
            BreakReminderButton()
        case .shift, .hours:
            NavigationLink { PlanRecoveryView() } label: {
                HelpActionLabel(title: "How to ask for it", systemImage: "text.bubble")
            }
            .buttonStyle(.plain)
        case .staffing:
            NavigationLink { TalkToSomeoneView() } label: {
                HelpActionLabel(title: "Talk to someone about it", systemImage: "person.2")
            }
            .buttonStyle(.plain)
        }
    }
}

/// "Start a guided session" with the three sessions, and the plan's practice days.
private struct ProgramActions: View {
    @Environment(AppModel.self) private var model
    @State private var session: GuidedSessionChoice?

    private var daysLine: String? {
        let days: Int = model.nurseMapPlan.daysPerWeek
        guard !model.nurseMapResults.isEmpty, days > 0 else { return nil }
        return days == 1 ? "In your plan: 1 day a week" : "In your plan: \(days) days a week"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Menu {
                ForEach(GuidedSession.all) { guided in
                    Button(guided.title) { session = GuidedSessionChoice(session: guided) }
                }
            } label: {
                HelpActionLabel(title: "Start a guided session", systemImage: "play.circle.fill", filled: true)
            }
            if let daysLine {
                Label(daysLine, systemImage: "checkmark.circle.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.accent)
            }
        }
        .fullScreenCover(item: $session) { choice in
            GuidedSessionView(session: choice.session)
        }
    }
}

/// The existing 4-hour break reminder.
private struct BreakReminderButton: View {
    @State private var status: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button {
                Task { await schedule() }
            } label: {
                HelpActionLabel(title: "Remind me to take a break", systemImage: "bell")
            }
            .buttonStyle(.plain)
            if let status {
                Text(status)
                    .font(.footnote)
                    .foregroundStyle(Theme.accent)
            }
        }
    }

    private func schedule() async {
        if let when = await ReminderScheduler.scheduleBreakReminder() {
            status = "Reminder set for \(when.formatted(date: .omitted, time: .shortened))."
        } else {
            status = "Couldn't set a reminder. Notifications may be turned off."
        }
    }
}

/// "Add to my plan" / "In your plan": the same switch as on Where you could be.
private struct PlanToggleButton: View {
    @Environment(AppModel.self) private var model
    let change: NurseWorkChange

    private var isOn: Bool { model.nurseMapPlan.changes.contains(change) }

    var body: some View {
        Button {
            model.setMapPlanChange(change, on: !isOn)
        } label: {
            HelpActionLabel(title: isOn ? "In your plan" : "Add to my plan",
                            systemImage: isOn ? "checkmark.circle.fill" : "plus.circle", filled: isOn)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isOn ? "In your plan: \(change.label)" : "Add to my plan: \(change.label)")
        .accessibilityHint(isOn ? "Removes it from your plan." : "Adds it to Where you could be.")
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

// MARK: - Also showed promise

private struct AlsoShowedPromiseCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Also showed promise")
                .font(.headline)
                .foregroundStyle(Theme.text)
            Text("These studies used other scales, so they have no bars above.")
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)
            ForEach(NurseHelpPromise.all) { promise in
                PromiseGroup(promise: promise)
            }
        }
        .card()
    }
}

private struct PromiseGroup: View {
    let promise: NurseHelpPromise

    private var studies: [NurseMapModel.Intervention] {
        promise.interventionIDs.compactMap { NurseMapModel.bundled.intervention($0) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Divider()
            Text(promise.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.text)
            ForEach(studies) { study in
                InterventionEvidenceView(intervention: study)
            }
            PromiseAction(kind: promise.kind, title: promise.actionTitle)
        }
    }
}

private struct PromiseAction: View {
    let kind: NurseHelpPromise.Kind
    let title: String

    @State private var session: GuidedSessionChoice?

    var body: some View {
        switch kind {
        case .muscleRelaxation:
            Button {
                session = GuidedSessionChoice(session: .muscleRelaxation)
            } label: {
                HelpActionLabel(title: title, systemImage: "figure.cooldown")
            }
            .buttonStyle(.plain)
            .fullScreenCover(item: $session) { choice in
                GuidedSessionView(session: choice.session)
            }
        case .support:
            NavigationLink { TalkToSomeoneView() } label: {
                HelpActionLabel(title: title, systemImage: "person.2")
            }
            .buttonStyle(.plain)
        case .schedule:
            NavigationLink { PlanRecoveryView() } label: {
                HelpActionLabel(title: title, systemImage: "calendar")
            }
            .buttonStyle(.plain)
        }
    }
}
