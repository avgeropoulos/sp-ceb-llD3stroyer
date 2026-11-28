import SwiftUI

/// One minute of paced breathing: in for 4 seconds, out for 6.
struct BreathingView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var expanded = false
    @State private var prompt = "Get comfortable"
    @State private var finished = false

    private let breaths = 6

    var body: some View {
        VStack(spacing: 40) {
            Spacer()
            ZStack {
                Circle()
                    .fill(Theme.accent.opacity(0.15))
                    .frame(width: 260, height: 260)
                Circle()
                    .fill(Theme.accent.opacity(0.55))
                    .frame(width: 260, height: 260)
                    .scaleEffect(reduceMotion ? 0.8 : (expanded ? 1 : 0.45))
            }
            .accessibilityHidden(true)

            Text(prompt)
                .font(.title2.weight(.semibold))
                .contentTransition(.opacity)
                .accessibilityAddTraits(.updatesFrequently)

            Spacer()
            Button(finished ? "Done" : "End early") { dismiss() }
                .buttonStyle(PrimaryButtonStyle())
        }
        .padding(24)
        .screenBackground()
        .task { await run() }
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
