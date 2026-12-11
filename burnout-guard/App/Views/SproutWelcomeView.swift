import SwiftUI

// Shiftbloom: the animated welcome before the onboarding pages (docs/SHIFTBLOOM-POLISH.md §1).
// Nurse app only; OnboardingView shows it once, first. It reuses the care plant's drawing
// (CarePlantView.swift) and grows it from level 1 to level 3.
// Bodies are kept small with typed helpers so the type checker stays fast.

enum SproutWelcomeText {
    static let title = ShiftbloomGrowth.welcomeTitle
    static let line = ShiftbloomGrowth.welcomeLine
    /// The privacy promise under the welcome line (docs/SHIFTBLOOM-TRUST.md SB-03).
    static let privacy = ShiftbloomGrowth.privacyLine
    static let small = "Your plant grows every time you look after yourself."
    static let start = "Let's start"
}

/// The phases of the welcome, in order.
private struct SproutState {
    var potShown = false
    var seedFalling = false
    var seedLanded = false
    var growth: Double = 1
    var leavesOpened = false
    var sparkleShown = false
    var textShown = false
}

struct SproutWelcomeView: View {
    let start: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @State private var state = SproutState()
    @State private var hasRun = false

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                SproutPlant(state: state)
                    .padding(.top, 40)
                SproutWelcomeTexts(shown: state.textShown, start: start)
            }
            .padding(24)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.tint(.today).ignoresSafeArea())
        .sensoryFeedback(.impact(weight: .light), trigger: state.leavesOpened) { _, opened in opened }
        .task { await run() }
    }

    private func run() async {
        guard !hasRun else { return }
        hasRun = true
        if reduceMotion {
            showAtOnce()
            return
        }
        if voiceOver { state.textShown = true }
        await step(0.4, .easeOut(duration: 0.4)) { state.potShown = true }
        await step(0.3, .easeIn(duration: 0.3)) { state.seedFalling = true }
        state.seedLanded = true
        await step(1.2, .easeInOut(duration: 1.2)) { state.growth = 3 }
        state.leavesOpened = true
        await step(0.3, .spring(response: 0.3, dampingFraction: 0.55)) { state.sparkleShown = true }
        withAnimation(.easeIn(duration: 0.4)) { state.textShown = true }
    }

    /// Level 3 straight away with a fade (Reduce Motion).
    private func showAtOnce() {
        state.seedFalling = true
        state.seedLanded = true
        state.growth = 3
        withAnimation(.easeIn(duration: 0.4)) {
            state.potShown = true
            state.sparkleShown = true
            state.textShown = true
        }
    }

    private func step(_ seconds: Double, _ animation: Animation, _ change: () -> Void) async {
        withAnimation(animation, change)
        try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
    }
}

// MARK: - The plant

/// The pot rises in, a seed drops into the soil, the plant grows to level 3, and a sparkle pops.
/// Decorative: hidden from VoiceOver.
private struct SproutPlant: View {
    let state: SproutState
    private let size: CGFloat = 220

    var body: some View {
        ZStack {
            CarePlant(growth: state.growth, seed: state.seedLanded ? 1 : 0)
            if !state.seedLanded {
                FallingSeed(progress: state.seedFalling ? 1 : 0)
                    .opacity(state.seedFalling ? 1 : 0)
            }
            SproutSparkle()
                .scaleEffect(state.sparkleShown ? 1 : 0.2)
                .opacity(state.sparkleShown ? 1 : 0)
        }
        .frame(width: size, height: size)
        .opacity(state.potShown ? 1 : 0)
        .offset(y: state.potShown ? 0 : 24)
        .accessibilityHidden(true)
    }
}

/// The seed on its way down, in the plant's 100 x 100 box; it lands where the level 1 seed sits.
private struct FallingSeed: View, Animatable {
    var progress: Double

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        let y: Double = 68 - 40 * (1 - progress)
        return Canvas { context, size in
            SproutBox.apply(&context, size: size)
            context.fill(Path(ellipseIn: CGRect(x: 46, y: y, width: 8, height: 5)), with: .color(PlantColors.seed))
        }
    }
}

/// A small four-point sparkle just above the level 3 plant's top.
private struct SproutSparkle: View {
    var body: some View {
        Canvas { context, size in
            SproutBox.apply(&context, size: size)
            context.fill(PlantShapes.sparkle(CGPoint(x: 56, y: 36), radius: 5), with: .color(Theme.ink(.today).opacity(0.85)))
        }
    }
}

/// The same 100 x 100 box, centred and scaled to fit, as PlantPainter uses.
private enum SproutBox {
    static func apply(_ context: inout GraphicsContext, size: CGSize) {
        let scale: CGFloat = min(size.width, size.height) / 100
        context.translateBy(x: (size.width - 100 * scale) / 2, y: (size.height - 100 * scale) / 2)
        context.scaleBy(x: scale, y: scale)
    }
}

// MARK: - Text and button

private struct SproutWelcomeTexts: View {
    let shown: Bool
    let start: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            Text(SproutWelcomeText.title)
                .font(.largeTitle.weight(.semibold))
                .foregroundStyle(Theme.text)
                .accessibilityAddTraits(.isHeader)
                .accessibilitySortPriority(3)
            Text(SproutWelcomeText.line)
                .font(.title3)
                .foregroundStyle(Theme.text)
                .accessibilitySortPriority(2)
            Text(SproutWelcomeText.privacy)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.text)
                .accessibilitySortPriority(1.5)
            Text(SproutWelcomeText.small)
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
                .accessibilitySortPriority(1)
            Button(SproutWelcomeText.start, action: start)
                .buttonStyle(PrimaryButtonStyle())
                .padding(.top, 12)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .opacity(shown ? 1 : 0)
        .allowsHitTesting(shown)
        .accessibilityElement(children: .contain)
    }
}
