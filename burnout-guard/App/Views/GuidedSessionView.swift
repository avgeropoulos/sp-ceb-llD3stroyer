import SwiftUI
import UIKit

/// The shared timed-step player for paced breathing, muscle relaxation and the body scan.
/// Big text, a progress ring, pause and stop, the screen kept on while it runs, a light
/// haptic on each new step, and Reduce Motion respected. Finishing records today in the
/// breathing log, like the one-minute breathing exercise.
struct GuidedSessionView: View {
    let session: GuidedSession

    @Environment(\.dismiss) private var dismiss
    @Environment(AppModel.self) private var model

    @State private var started = false

    var body: some View {
        NavigationStack {
            Group {
                if started {
                    GuidedPlayer(session: session) { model.recordBreathing() }
                } else {
                    GuidedStart(session: session) { started = true }
                }
            }
            .screenBackground()
            .navigationTitle(session.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

private struct GuidedStart: View {
    let session: GuidedSession
    let start: () -> Void

    private var minutes: Int { session.totalSeconds / 60 }
    private var evidence: [NurseMapModel.Intervention] { NurseMapModel.bundled.interventions(forStep: session.id) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(session.title)
                    .font(.title2.weight(.semibold))
                Text("About \(minutes) minutes. Find a spot where you can stop for a moment.")
                if let note = session.note {
                    Label(note, systemImage: "exclamationmark.circle")
                        .font(.headline)
                }
                Button("Start", action: start)
                    .buttonStyle(PrimaryButtonStyle())
                ForEach(evidence) { item in
                    InterventionEvidenceView(intervention: item)
                        .card()
                }
                WellnessDisclaimer()
            }
            .padding(20)
        }
    }
}

private struct GuidedPlayer: View {
    let session: GuidedSession
    let completed: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var elapsed: Double = 0
    @State private var running = true
    @State private var finished = false
    @State private var stepIndex = 0

    private var total: Double { Double(session.totalSeconds) }
    private var progress: Double { min(elapsed / max(total, 1), 1) }
    private var step: GuidedStep { session.steps[stepIndex] }
    private var hasBreathingCircle: Bool { session.steps.contains { $0.motion != .still } }

    private var remainingText: String {
        let left: Int = max(Int((total - elapsed).rounded(.up)), 0)
        return String(format: "%d:%02d left", left / 60, left % 60)
    }

    /// Circle size for the current moment of a breathing step.
    private var circleScale: CGFloat {
        if reduceMotion { return 0.8 }
        let starts: [Int] = session.stepStarts
        let into: Double = elapsed - Double(starts[stepIndex])
        let fraction: Double = min(max(into / Double(max(step.seconds, 1)), 0), 1)
        switch step.motion {
        case .grow: return CGFloat(0.5 + 0.5 * fraction)
        case .hold: return 1
        case .shrink: return CGFloat(1 - 0.5 * fraction)
        case .still: return 0.5
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                GuidedRing(progress: progress, circleScale: hasBreathingCircle ? circleScale : nil,
                           animate: !reduceMotion)
                    .frame(maxWidth: 280)
                    .padding(.top, 12)
                Text(finished ? "Nicely done" : step.text)
                    .font(.title.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .accessibilityAddTraits(.updatesFrequently)
                Text(finished ? "Today is in your breathing log." : remainingText)
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
                    .monospacedDigit()
                GuidedControls(running: $running, finished: finished) { dismiss() }
            }
            .padding(24)
        }
        .sensoryFeedback(.selection, trigger: stepIndex)
        .onChange(of: stepIndex) { _, _ in announce() }
        .onChange(of: running) { _, isRunning in keepScreenOn(isRunning && !finished) }
        .onAppear { keepScreenOn(true) }
        .onDisappear { keepScreenOn(false) }
        .task { await tick() }
    }

    private func keepScreenOn(_ on: Bool) {
        UIApplication.shared.isIdleTimerDisabled = on
    }

    private func announce() {
        guard UIAccessibility.isVoiceOverRunning, !finished else { return }
        UIAccessibility.post(notification: .announcement, argument: step.text)
    }

    /// Ten times a second: advance the clock while running, move to the next step, finish.
    private func tick() async {
        var last = Date()
        while !Task.isCancelled && !finished {
            try? await Task.sleep(for: .milliseconds(100))
            let now = Date()
            if running {
                elapsed += now.timeIntervalSince(last)
            }
            last = now
            let index: Int = session.stepIndex(at: elapsed)
            if index != stepIndex { stepIndex = index }
            if elapsed >= total { finish() }
        }
    }

    private func finish() {
        elapsed = total
        finished = true
        running = false
        keepScreenOn(false)
        completed()
    }
}

private struct GuidedRing: View {
    let progress: Double
    /// nil when the session has no breathing circle.
    let circleScale: CGFloat?
    let animate: Bool

    var body: some View {
        ZStack {
            Circle()
                .stroke(Theme.accent.opacity(0.15), lineWidth: 10)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(Theme.accent, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .rotationEffect(.degrees(-90))
            if let circleScale {
                Circle()
                    .fill(Theme.accent.opacity(0.45))
                    .padding(24)
                    .scaleEffect(circleScale)
                    .animation(animate ? .linear(duration: 0.1) : nil, value: circleScale)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement()
        .accessibilityLabel("Progress")
        .accessibilityValue("\(Int((progress * 100).rounded())) percent")
    }
}

private struct GuidedControls: View {
    @Binding var running: Bool
    let finished: Bool
    let stop: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            if finished {
                Button("Done", action: stop)
                    .buttonStyle(PrimaryButtonStyle())
            } else {
                Button(running ? "Pause" : "Resume") { running.toggle() }
                    .buttonStyle(PrimaryButtonStyle())
                Button("Stop", role: .destructive, action: stop)
                    .font(.headline)
            }
        }
    }
}
