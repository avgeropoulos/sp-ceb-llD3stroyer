import SwiftUI
import UIKit

/// One minute of paced breathing: in for 4 seconds, out for 6.
struct BreathingView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var expanded = false
    @State private var prompt = "Get comfortable"
    @State private var finished = false

    private let breaths = 6

    /// Smaller at accessibility text sizes, so the prompt and the button keep their room.
    private var circleSize: CGFloat { dynamicTypeSize.isAccessibilitySize ? 160 : 260 }

    var body: some View {
        VStack(spacing: 40) {
            Spacer()
            ZStack {
                Circle()
                    .fill(Theme.accent.opacity(0.15))
                Circle()
                    .fill(Theme.accent.opacity(0.55))
                    .scaleEffect(reduceMotion ? 0.8 : (expanded ? 1 : 0.45))
            }
            .frame(width: circleSize, height: circleSize)
            .accessibilityHidden(true)

            Text(prompt)
                .font(.title2.weight(.semibold))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .contentTransition(.opacity)
                .accessibilityAddTraits(.updatesFrequently)

            Spacer()
            Button(finished ? "Done" : "End early") { dismiss() }
                .buttonStyle(PrimaryButtonStyle())
        }
        .padding(24)
        .screenBackground()
        .task { await run() }
        // VoiceOver users may have their eyes closed: speak each new prompt.
        .onChange(of: prompt) { _, next in
            UIAccessibility.post(notification: .announcement, argument: next)
        }
    }

    private func run() async {
        try? await Task.sleep(for: .seconds(1.5))
        for _ in 0..<breaths {
            if Task.isCancelled { return }
            prompt = "Breathe in"
            withAnimation(.easeInOut(duration: 4)) { expanded = true }
            try? await Task.sleep(for: .seconds(4))
            if Task.isCancelled { return }
            prompt = "Breathe out slowly"
            withAnimation(.easeInOut(duration: 6)) { expanded = false }
            try? await Task.sleep(for: .seconds(6))
        }
        if Task.isCancelled { return }
        prompt = "Nicely done"
        finished = true
        model.recordBreathing()
    }
}
