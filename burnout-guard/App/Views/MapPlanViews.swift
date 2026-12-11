import SwiftUI

/// The plan for a map level, each step wired to the feature it opens.
struct MapPlanList: View {
    let plan: [NurseMapPlanStep]

    @State private var session: GuidedSessionChoice?
    @State private var showingUnwind = false
    @State private var showingBreathing = false
    @State private var breakStatus: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Your plan")
                .font(.headline)
            Text("Start with the first step. The ones below it still help.")
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)
            ForEach(plan) { step in
                planRow(step)
            }
        }
        .card()
        .fullScreenCover(item: $session) { choice in
            GuidedSessionView(session: choice.session)
        }
        .sheet(isPresented: $showingUnwind) {
            UnwindSheet()
        }
        .sheet(isPresented: $showingBreathing) {
            BreathingView()
        }
    }

    @ViewBuilder
    private func planRow(_ step: NurseMapPlanStep) -> some View {
        switch step {
        case .planRecovery:
            NavigationLink { PlanRecoveryView() } label: { PlanStepLabel(step: step) }
                .buttonStyle(.plain)
        case .talkToSomeone:
            NavigationLink { TalkToSomeoneView() } label: { PlanStepLabel(step: step) }
                .buttonStyle(.plain)
        case .protectBreaks:
            ProtectBreakRow(status: $breakStatus)
        default:
            Button { open(step) } label: { PlanStepLabel(step: step) }
                .buttonStyle(.plain)
        }
    }

    private func open(_ step: NurseMapPlanStep) {
        switch step {
        case .unwind: showingUnwind = true
        case .breathing1: showingBreathing = true
        default:
            if let guided = step.guidedSession { session = GuidedSessionChoice(session: guided) }
        }
    }
}

struct GuidedSessionChoice: Identifiable {
    let session: GuidedSession
    var id: String { session.id }
}

struct PlanStepLabel: View {
    let step: NurseMapPlanStep

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: PlanStepLabel.symbol(step))
                .foregroundStyle(Theme.accent)
                .iconColumn()
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(step.title)
                    .foregroundStyle(.primary)
                Text(step.line)
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
            }
            .multilineTextAlignment(.leading)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)
                .accessibilityHidden(true)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }

    static func symbol(_ step: NurseMapPlanStep) -> String {
        switch step {
        case .unwind: return "bubbles.and.sparkles"
        case .breathing1: return "wind"
        case .pacedBreathing: return "lungs"
        case .protectBreaks: return "bell"
        case .muscleRelaxation: return "figure.cooldown"
        case .bodyScan: return "figure.mind.and.body"
        case .planRecovery: return "calendar"
        case .talkToSomeone: return "person.2"
        }
    }
}

/// Uses the existing break reminder (ReminderScheduler.scheduleBreakReminder).
private struct ProtectBreakRow: View {
    @Binding var status: String?
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button {
                Task { await schedule() }
            } label: {
                PlanStepLabel(step: .protectBreaks)
            }
            .buttonStyle(.plain)
            if let status {
                Text(status)
                    .font(.subheadline)
                    .foregroundStyle(Theme.accent)
            }
        }
    }

    private func schedule() async {
        if let when = await model.scheduleBreakReminder() {
            status = "Reminder set for \(when.formatted(date: .omitted, time: .shortened))."
        } else {
            status = "Couldn't set a reminder. Notifications may be turned off."
        }
    }
}

/// "Start" on Today's "Your next step": opens a plan step exactly as its row in the plan does.
struct PlanStepStartButton: View {
    let step: NurseMapPlanStep
    @Environment(AppModel.self) private var model

    @State private var session: GuidedSessionChoice?
    @State private var showingUnwind = false
    @State private var showingBreathing = false
    @State private var breakStatus: String?

    init(step: NurseMapPlanStep) {
        self.step = step
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            startControl
            if let breakStatus {
                Text(breakStatus)
                    .font(.subheadline)
                    .foregroundStyle(Theme.accent)
            }
        }
        .fullScreenCover(item: $session) { choice in
            GuidedSessionView(session: choice.session)
        }
        .sheet(isPresented: $showingUnwind) {
            UnwindSheet()
        }
        .sheet(isPresented: $showingBreathing) {
            BreathingView()
        }
    }

    @ViewBuilder
    private var startControl: some View {
        switch step {
        case .planRecovery:
            NavigationLink("Start") { PlanRecoveryView() }
                .buttonStyle(PrimaryButtonStyle())
        case .talkToSomeone:
            NavigationLink("Start") { TalkToSomeoneView() }
                .buttonStyle(PrimaryButtonStyle())
        default:
            Button("Start", action: open)
                .buttonStyle(PrimaryButtonStyle())
        }
    }

    private func open() {
        switch step {
        case .unwind: showingUnwind = true
        case .breathing1: showingBreathing = true
        case .protectBreaks: Task { await scheduleBreak() }
        default:
            if let guided = step.guidedSession { session = GuidedSessionChoice(session: guided) }
        }
    }

    private func scheduleBreak() async {
        if let when = await model.scheduleBreakReminder() {
            breakStatus = "Reminder set for \(when.formatted(date: .omitted, time: .shortened))."
        } else {
            breakStatus = "Couldn't set a reminder. Notifications may be turned off."
        }
    }
}

/// The three Unwind games in a sheet.
struct UnwindSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                UnwindCard()
                    .padding(20)
            }
            .screenBackground()
            .navigationTitle("Unwind")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Evidence

/// One study from model.json "interventions", with its source.
struct InterventionEvidenceView: View {
    let intervention: NurseMapModel.Intervention

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(intervention.wording)
                .font(.subheadline)
            Text(intervention.figure)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.accent)
            Text("\(intervention.design). \(intervention.shortSource).")
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
            if let url = URL(string: intervention.url) {
                Link("Open the source", destination: url)
                    .font(.caption)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The pooled staffing result from our meta-analysis.
struct StaffingEvidenceView: View {
    private var factor: NurseMapModel.MetaFactor? { NurseMapModel.bundled.metaFactor("staffing") }

    private func line(_ f: NurseMapModel.MetaFactor) -> String {
        let or: String = String(format: "%.2f", f.or)
        let lo: String = String(format: "%.2f", f.lo)
        let hi: String = String(format: "%.2f", f.hi)
        return "Across \(f.k) studies of hospital nurses, each extra patient per nurse went with about \(or) times the odds of high burnout (95% CI \(lo) to \(hi)). This shows a link, not cause."
    }

    var body: some View {
        if let f = factor {
            VStack(alignment: .leading, spacing: 6) {
                Text(line(f))
                    .font(.subheadline)
                Text("Pooled by this app from: \(f.studies.map(\.label).joined(separator: "; ")).")
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
            }
        }
    }
}

// MARK: - Plan pages

struct PlanRecoveryView: View {
    private var scheduleEvidence: NurseMapModel.Intervention? { NurseMapModel.bundled.intervention("schedule-choice") }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Plan some recovery")
                    .font(.title2.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                RecoveryCard(title: "Time off",
                             text: "Look at your next four weeks and choose one stretch of days off to protect.") {
                    EmptyView()
                }
                RecoveryCard(title: "Your schedule",
                             text: "Nurses with more say over their shift length reported less exhaustion. If you can, ask about self-scheduling or a different shift pattern.") {
                    if let scheduleEvidence {
                        InterventionEvidenceView(intervention: scheduleEvidence)
                    }
                }
                RecoveryCard(title: "Staffing and breaks",
                             text: "Research links heavy patient loads and missed breaks with burnout. Raising it with your manager, a unit council or your union is not complaining; it is part of the picture.") {
                    StaffingEvidenceView()
                }
                WellnessDisclaimer()
            }
            .padding(20)
        }
        .screenBackground()
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct RecoveryCard<Evidence: View>: View {
    let title: String
    let text: String
    @ViewBuilder var evidence: Evidence

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
            Text(text)
            evidence
        }
        .card()
    }
}

struct TalkToSomeoneView: View {
    private let options: [String] = ["A licensed counselor or therapist", "Your primary care doctor",
                                     "A peer support group for nurses"]
    private var evidence: NurseMapModel.Intervention? { NurseMapModel.bundled.intervention("interventions-nurses-2024") }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Talk with someone you trust")
                    .font(.title2.weight(.semibold))
                VStack(alignment: .leading, spacing: 12) {
                    Text("Many employers offer a free, confidential employee assistance program (EAP). Your HR page or badge card usually lists the number.")
                    ForEach(options, id: \.self) { option in
                        Label(option, systemImage: "person.crop.circle")
                    }
                }
                .card()
                CrisisNotice()
                if let evidence {
                    InterventionEvidenceView(intervention: evidence)
                        .card()
                }
                WellnessDisclaimer()
            }
            .padding(20)
        }
        .screenBackground()
        .navigationBarTitleDisplayMode(.inline)
    }
}
