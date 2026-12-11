import SwiftUI
import UIKit

// After a hard shift (docs/NURSE-TOOLS.md part 3), Shiftbloom only, free for everyone (no
// access check). A calm five-step screen for after a code, a patient's death, violence, or any shift
// that stays with you, plus its entry points: the Today row, the My plan link, the check-in link on
// the lowest mood and the next day's card. Wording comes from HardShift in BurnoutGuardCore.
// Nothing is stored unless the nurse taps Save, and then only on the phone.
// Bodies are kept small with typed helpers so the type checker stays fast.

extension Notification.Name {
    /// "Plan tonight's sleep": switch to the Sleep tab.
    static let openSleepTab = Notification.Name("BurnoutGuardOpenSleepTab")
}

// MARK: - The flow

struct HardShiftFlowView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppModel.self) private var model
    @State private var step = 0
    @State private var feelings: Set<String> = []
    @State private var note = ""

    private var isLast: Bool { step == HardShift.stepCount - 1 }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 20) {
                ProgressView(value: Double(step + 1), total: Double(HardShift.stepCount))
                    .tint(Theme.ink(.today))
                    .accessibilityLabel("Step \(step + 1) of \(HardShift.stepCount)")
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        HardShiftStep(step: step, feelings: $feelings, note: $note, close: { dismiss() })
                        HardShiftSourceLine()
                    }
                }
                .frame(maxHeight: .infinity, alignment: .top)
                Button(isLast ? HardShift.save : HardShift.next, action: advance)
                    .buttonStyle(PrimaryButtonStyle())
            }
            .padding(24)
            .screenBackground()
            .navigationTitle(HardShift.screenTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { HardShiftToolbar(step: $step, close: { dismiss() }) }
        }
    }

    private func advance() {
        if isLast {
            model.saveHardShift(feelings: feelings, note: note)
            dismiss()
        } else {
            withAnimation { step += 1 }
        }
    }
}

private struct HardShiftToolbar: ToolbarContent {
    @Binding var step: Int
    let close: () -> Void

    var body: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Close", action: close)
        }
        ToolbarItem(placement: .topBarTrailing) {
            if step > 0 {
                Button("Back") { withAnimation { step -= 1 } }
            }
        }
    }
}

private struct HardShiftStep: View {
    let step: Int
    @Binding var feelings: Set<String>
    @Binding var note: String
    let close: () -> Void

    var body: some View {
        switch step {
        case 0: PauseStep()
        case 1: FeelingsStep(feelings: $feelings)
        case 2: SmallThingStep(note: $note, close: close)
        case 3: SupportStep()
        default: SaveStep()
        }
    }
}

private struct StepHeading: View {
    let title: String
    let line: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.title2.weight(.semibold))
                .foregroundStyle(Theme.text)
                .accessibilityAddTraits(.isHeader)
            if let line {
                Text(line)
                    .foregroundStyle(Theme.text)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: Step 1: the pause

private struct PauseStep: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            StepHeading(title: HardShift.pauseTitle, line: HardShift.pauseBody)
            PauseTimer()
        }
    }
}

/// A gentle 45-second timer. The screen stays on while it runs, with a soft haptic at the end.
private struct PauseTimer: View {
    @State private var remaining: Int = HardShift.pauseSeconds
    @State private var running = false
    @State private var finished = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if running {
                Text("\(remaining)")
                    .font(.system(.largeTitle, design: .rounded).weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(Theme.ink(.today))
                    .accessibilityLabel("\(remaining) seconds left")
            } else {
                Button(HardShift.pauseButton, action: begin)
                    .font(.headline)
                    .foregroundStyle(Theme.ink(.today))
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Theme.tint(.today), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
        .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.6), trigger: finished)
        .task(id: running) { await countDown() }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    private func begin() {
        remaining = HardShift.pauseSeconds
        running = true
        UIApplication.shared.isIdleTimerDisabled = true
    }

    private func countDown() async {
        guard running else { return }
        while remaining > 0 && !Task.isCancelled {
            try? await Task.sleep(for: .seconds(1))
            if Task.isCancelled { return }
            remaining -= 1
        }
        running = false
        finished += 1
        UIApplication.shared.isIdleTimerDisabled = false
    }
}

// MARK: Step 2: feelings

private struct FeelingsStep: View {
    @Binding var feelings: Set<String>
    /// Grows with the text size (capped so one column always fits), so long words are not cut.
    @ScaledMetric(relativeTo: .subheadline) private var chipWidth: CGFloat = 120

    private var columns: [GridItem] { [GridItem(.adaptive(minimum: min(chipWidth, 280)), spacing: 8)] }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            StepHeading(title: HardShift.feelingsTitle, line: nil)
            LazyVGrid(columns: columns, alignment: .leading, spacing: 8) {
                ForEach(HardShift.feelings, id: \.self) { feeling in
                    FeelingChip(title: feeling, isSelected: feelings.contains(feeling)) { toggle(feeling) }
                }
            }
        }
    }

    private func toggle(_ feeling: String) {
        if feelings.contains(feeling) { feelings.remove(feeling) } else { feelings.insert(feeling) }
    }
}

private struct FeelingChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isSelected ? Theme.background : Theme.ink(.today))
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .background(isSelected ? Theme.ink(.today) : Theme.tint(.today),
                            in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: Step 3: one small thing

private struct SmallThingStep: View {
    @Binding var note: String
    let close: () -> Void
    @State private var breathing = false
    @State private var writing = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            StepHeading(title: HardShift.smallThingTitle, line: nil)
            SmallThingRow(title: HardShift.breathingChoice, symbol: "wind") { breathing = true }
            SmallThingRow(title: HardShift.writeChoice, symbol: "square.and.pencil") { writing.toggle() }
            if writing {
                HardShiftNote(note: $note)
            }
            SmallThingRow(title: HardShift.sleepChoice, symbol: "moon.zzz", action: openSleep)
        }
        .sheet(isPresented: $breathing) {
            GuidedSessionView(session: .pacedBreathing)
        }
    }

    private func openSleep() {
        NotificationCenter.default.post(name: .openSleepTab, object: nil)
        close()
    }
}

private struct SmallThingRow: View {
    let title: String
    let symbol: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .foregroundStyle(Theme.ink(.today))
                    .iconColumn()
                    .accessibilityHidden(true)
                Text(title)
                    .foregroundStyle(Theme.text)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
                    .accessibilityHidden(true)
            }
            .padding(14)
            .frame(minHeight: 44)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// A private note, up to 500 characters.
private struct HardShiftNote: View {
    @Binding var note: String

    private var limited: Binding<String> {
        Binding<String>(get: { note }, set: { note = String($0.prefix(HardShift.noteLimit)) })
    }

    var body: some View {
        VStack(alignment: .trailing, spacing: 4) {
            TextEditor(text: limited)
                .frame(minHeight: 120)
                .scrollContentBackground(.hidden)
                .padding(8)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .accessibilityLabel(HardShift.writeChoice)
            Text("\(note.count) of \(HardShift.noteLimit)")
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
        }
    }
}

// MARK: Step 4: support

private struct SupportStep: View {
    private let callURL: URL? = URL(string: "tel:988")

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            StepHeading(title: HardShift.supportTitle, line: HardShift.supportBody)
            HStack(spacing: 12) {
                Text(HardShift.crisisRow)
                    .foregroundStyle(Theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                if let callURL {
                    Link(destination: callURL) {
                        Image(systemName: "phone.fill")
                            .frame(width: 44, height: 44)
                            .background(Theme.tint(.today), in: Circle())
                            .foregroundStyle(Theme.ink(.today))
                    }
                    .accessibilityLabel("Call 988")
                }
            }
            .card()
            VStack(alignment: .leading, spacing: 4) {
                Text(HardShift.eapRow)
                    .foregroundStyle(Theme.text)
                Text(HardShift.eapLine)
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .card()
            .accessibilityElement(children: .combine)
        }
    }
}

// MARK: Step 5: save

private struct SaveStep: View {
    var body: some View {
        StepHeading(title: HardShift.save, line: HardShift.saveLine)
    }
}

/// The source line: the-pause-code-blue.
private struct HardShiftSourceLine: View {
    var body: some View {
        if let entry = EvidenceLibrary.entry(HardShift.evidenceID) {
            NavigationLink {
                SourceDetailView(entryID: entry.id)
            } label: {
                Text("Source: \(entry.shortSource)")
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
                    .multilineTextAlignment(.leading)
                    .frame(minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - Entry points

/// Today: "Hard shift?", always shown at the bottom.
struct HardShiftTodayRow: View {
    @State private var showing = false

    var body: some View {
        Button { showing = true } label: {
            HStack(spacing: 12) {
                Image(systemName: "heart.text.square")
                    .foregroundStyle(Theme.ink(.today))
                    .accessibilityHidden(true)
                Text(HardShift.todayRow)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.text)
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
            .background(Theme.tint(.today), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens After a hard shift")
        .sheet(isPresented: $showing) {
            HardShiftFlowView()
        }
    }
}

/// The next day, after a saved entry: "Yesterday was a hard shift. How are you today?"
struct HardShiftFollowUpCard: View {
    @Environment(AppModel.self) private var model
    @State private var showing = false

    var body: some View {
        if model.hardShiftFollowUp != nil {
            VStack(alignment: .leading, spacing: 12) {
                Text(HardShift.followUpLine)
                    .foregroundStyle(Theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                HardShiftFollowUpButtons(ok: { model.dismissHardShiftFollowUp() }, moment: { showing = true })
            }
            .card()
            .sheet(isPresented: $showing) {
                HardShiftFlowView()
            }
        }
    }
}

private struct HardShiftFollowUpButtons: View {
    let ok: () -> Void
    let moment: () -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 16) { buttons }
            VStack(alignment: .leading, spacing: 4) { buttons }
        }
    }

    @ViewBuilder
    private var buttons: some View {
        Button(action: ok) {
            TextLinkLabel(text: HardShift.followUpOK, section: .today)
        }
        .buttonStyle(.plain)
        Button(action: moment) {
            TextLinkLabel(text: HardShift.followUpMoment, section: .today)
        }
        .buttonStyle(.plain)
    }
}

/// The check-in's last step, when today's mood answer is the lowest.
struct HardShiftCheckInLink: View {
    @State private var showing = false

    var body: some View {
        Button { showing = true } label: {
            Label(HardShift.checkInLink, systemImage: "heart.text.square")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.ink(.today))
                .multilineTextAlignment(.leading)
                .frame(minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.top, 10)
        .sheet(isPresented: $showing) {
            HardShiftFlowView()
        }
    }
}
