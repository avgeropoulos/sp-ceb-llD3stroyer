import StoreKit
import SwiftUI
import UIKit

// Shiftbloom: what shows after an action earns care points (docs/NURSE-PROGRESS.md §3):
// the "+{n} care points" toast, the goal moment once a day, and the level-up sheet. Actions
// happen inside sheets and full-screen games, so these show in a window of their own above the
// app. The window lets touches through during the toast, and takes them only for the goal moment
// and the level-up sheet. Bodies are kept small so the type checker stays fast.

/// The window above the app that holds the celebrations. Hidden while there is nothing to show.
@MainActor
final class CareCelebrationWindow {
    static let shared = CareCelebrationWindow()
    private var window: UIWindow?

    /// Creates the window once, in the app's window scene.
    func attach(model: AppModel) {
        guard window == nil else { return }
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first else { return }
        let root = CareCelebrationLayer()
            .environment(model)
            .tint(Theme.accent)
            .fontDesign(Theme.fontDesign)
        let host = UIHostingController(rootView: root)
        host.view.backgroundColor = .clear
        let overlay = UIWindow(windowScene: scene)
        overlay.windowLevel = UIWindow.Level(rawValue: UIWindow.Level.normal.rawValue + 1)
        overlay.backgroundColor = .clear
        overlay.rootViewController = host
        overlay.isUserInteractionEnabled = false
        overlay.isHidden = true
        window = overlay
    }

    func setVisible(_ visible: Bool) {
        window?.isHidden = !visible
        if !visible { window?.isUserInteractionEnabled = false }
    }

    /// Touches go to the celebration only while the goal moment or the level-up sheet shows.
    func setInteractive(_ interactive: Bool) {
        window?.isUserInteractionEnabled = interactive
    }

    /// The celebrations window, so the share sheet can show above the goal moment and the level-up sheet.
    var hostWindow: UIWindow? { window }

    func owns(_ other: UIWindow) -> Bool { other === window }
}

/// Shows the window while there is a celebration, and hides it a moment after (so a sheet can slide away).
struct CareCelebrationVisibility: ViewModifier {
    @Environment(AppModel.self) private var model

    func body(content: Content) -> some View {
        content
            .onAppear {
                CareCelebrationWindow.shared.attach(model: model)
                // A level-up held from a quiet day can be waiting before the window is attached.
                if model.careReward != nil { show(true) }
            }
            .onChange(of: model.careReward?.id) { _, id in show(id != nil) }
    }

    private func show(_ visible: Bool) {
        guard !visible else {
            CareCelebrationWindow.shared.setVisible(true)
            return
        }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(450))
            if model.careReward == nil { CareCelebrationWindow.shared.setVisible(false) }
        }
    }
}

/// The window's root: one celebration at a time.
struct CareCelebrationLayer: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ZStack {
            Color.clear
            // Simple mode: no toast, goal moment, confetti or level-up (docs/SHIFTBLOOM-TRUST.md SB-10).
            if !model.simpleMode, let item = model.careReward {
                CareCelebrationRun(item: item)
                    .id(item.id)
            }
        }
        .ignoresSafeArea()
    }
}

private enum CelebrationPhase {
    case waiting, toast, goal, levelUp, done
}

/// The toast or the goal moment, then the level-up sheet when the level rose.
private struct CareCelebrationRun: View {
    let item: CareRewardItem
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.requestReview) private var requestReview
    @State private var phase: CelebrationPhase = .waiting
    /// Share was tapped on the goal moment: it stays open until tapped away.
    @State private var held = false

    private var levelUpShown: Binding<Bool> {
        Binding(get: { phase == .levelUp }, set: { if !$0 { finish() } })
    }

    var body: some View {
        ZStack {
            if phase == .toast {
                CareToast(text: NurseProgress.toastText(item.reward.points), progress: item.reward.progress)
                    .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            }
            if phase == .goal {
                GoalMomentView(reward: item.reward, close: endFirst, share: shareFromGoal)
                    .transition(.opacity)
            }
        }
        .sheet(isPresented: levelUpShown) {
            LevelUpSheet(from: item.reward.levelUpFrom ?? item.reward.progress.level, progress: item.reward.progress)
        }
        .onChange(of: phase) { _, next in
            CareCelebrationWindow.shared.setInteractive(next == .goal || next == .levelUp)
        }
        .task { await run() }
    }

    private func run() async {
        let reward: CareReward = item.reward
        let first: CelebrationPhase = reward.goalMoment ? .goal : (reward.showsToast ? .toast : .waiting)
        if first != .waiting {
            withAnimation(reduceMotion ? .easeInOut(duration: 0.3) : .spring(duration: 0.45)) { phase = first }
            announce(reward)
            let wait: Duration = first == .goal ? .milliseconds(2500) : .milliseconds(2000)
            try? await Task.sleep(for: wait)
        }
        if !held { endFirst() }
    }

    /// The share sheet shows above the goal moment, from the celebrations window, while the moment stays open.
    private func shareFromGoal() {
        held = true
        ProgressShare.share(progress: item.reward.progress, milestones: model.milestonesReachedCount,
                            in: CareCelebrationWindow.shared.hostWindow)
    }

    /// The toast or the goal moment is over (or was tapped away): the level-up next, or done.
    private func endFirst() {
        guard phase == .waiting || phase == .toast || phase == .goal else { return }
        // The goal moment was dismissed: maybe ask for a review. A level-up next asks after "Keep going" instead.
        if phase == .goal && !item.reward.levelUp { askForReview(.goalMet) }
        if item.reward.levelUp {
            withAnimation(.easeInOut(duration: 0.3)) { phase = .levelUp }
        } else {
            withAnimation(.easeInOut(duration: 0.3)) { phase = .done }
            finish()
        }
    }

    private func finish() {
        phase = .done
        if model.careReward?.id == item.id { model.careReward = nil }
    }

    private func askForReview(_ moment: ReviewMoment) {
        guard model.reviewDue(moment) else { return }
        let action: RequestReviewAction = requestReview
        Task { @MainActor in
            // After the celebration has gone.
            try? await Task.sleep(for: .milliseconds(600))
            action()
        }
    }

    private func announce(_ reward: CareReward) {
        let text: String = reward.goalMoment
            ? NurseProgress.goalMomentLines(reward).joined(separator: " ")
            : NurseProgress.toastText(reward.points)
        UIAccessibility.post(notification: .announcement, argument: text)
    }
}

// MARK: - The toast

/// "+10 care points" with the plant, sliding up from the bottom.
private struct CareToast: View {
    let text: String
    let progress: CareProgress

    var body: some View {
        VStack {
            Spacer()
            HStack(spacing: 10) {
                CarePlant(growth: Double(progress.level))
                    .frame(width: 32, height: 32)
                Text(text)
                    .font(.headline)
                    .foregroundStyle(Theme.text)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .background(Theme.tint(.today), in: Capsule())
            .shadow(color: .black.opacity(0.15), radius: 10, y: 4)
            .padding(.bottom, 110)
            .accessibilityElement(children: .combine)
        }
    }
}

// MARK: - The goal moment

/// Full screen for 2.5 seconds, tap to close: soft confetti (a fade only with Reduce Motion),
/// the ring completing, "Daily goal met!", the streak and, when a shield was earned, its line.
private struct GoalMomentView: View {
    let reward: CareReward
    let close: () -> Void
    let share: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var ringFill: Double = 0
    @State private var appeared = false

    var body: some View {
        ZStack {
            Theme.background.opacity(0.94)
            if !reduceMotion {
                ConfettiView()
            }
            VStack(spacing: 4) {
                GoalMomentContent(reward: reward, ringFill: ringFill)
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction(.default, close)
                ShareTextButton(action: share)
            }
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onTapGesture(perform: close)
        .accessibilityElement(children: .contain)
        .accessibilityAction(.escape, close)
        .sensoryFeedback(.impact(weight: .light), trigger: appeared)
        .onAppear(perform: start)
    }

    private func start() {
        appeared = true
        let before: Double = NurseProgress.ringFraction(reward.progress) >= 1 ? 0.6 : 0
        ringFill = reduceMotion ? 1 : before
        guard !reduceMotion else { return }
        withAnimation(.easeOut(duration: 0.9)) { ringFill = 1 }
    }
}

private struct GoalMomentContent: View {
    let reward: CareReward
    let ringFill: Double

    var body: some View {
        VStack(spacing: 18) {
            CareGoalRing(progress: reward.progress, size: 120, fill: ringFill)
            ForEach(Array(NurseProgress.goalMomentLines(reward).enumerated()), id: \.offset) { index, line in
                GoalMomentLine(text: line, index: index)
            }
        }
        .padding(32)
        .frame(maxWidth: 420)
    }
}

private struct GoalMomentLine: View {
    let text: String
    let index: Int

    var body: some View {
        Text(text)
            .font(index == 0 ? .largeTitle.weight(.bold) : (index == 1 ? .title3.weight(.semibold) : .body))
            .foregroundStyle(index == 2 ? Theme.secondaryText : Theme.text)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// Soft confetti in the five section colours, falling for a few seconds.
private struct ConfettiView: View {
    @State private var start = Date()
    private let pieces: [ConfettiPiece] = ConfettiPiece.make(count: 70)

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                let t: Double = timeline.date.timeIntervalSince(start)
                for piece in pieces {
                    piece.draw(&context, size: size, time: t)
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct ConfettiPiece {
    let x: Double
    let delay: Double
    let speed: Double
    let sway: Double
    let spin: Double
    let color: Color

    private static let colors: [Color] = NurseSection.allCases.map { Theme.ink($0) }

    static func make(count: Int) -> [ConfettiPiece] {
        var generator = SystemRandomNumberGenerator()
        return (0..<count).map { i in
            ConfettiPiece(x: Double.random(in: 0...1, using: &generator), delay: Double.random(in: 0...0.8, using: &generator),
                          speed: Double.random(in: 0.25...0.45, using: &generator),
                          sway: Double.random(in: 8...24, using: &generator),
                          spin: Double.random(in: -4...4, using: &generator), color: colors[i % colors.count])
        }
    }

    func draw(_ context: inout GraphicsContext, size: CGSize, time: Double) {
        let t: Double = time - delay
        guard t > 0 else { return }
        let y: Double = -20 + t * speed * size.height
        guard y < size.height + 20 else { return }
        let px: Double = x * size.width + sin(t * 2 + x * 10) * sway
        var piece = context
        piece.opacity = max(0, min(1, 2.4 - t * 0.6))
        piece.translateBy(x: px, y: y)
        piece.rotate(by: .radians(t * spin))
        piece.fill(Path(roundedRect: CGRect(x: -4, y: -2.5, width: 8, height: 5), cornerRadius: 1.5), with: .color(color))
    }
}

// MARK: - Level up

/// The plant growing from its old stage to its new one (a cross-fade with Reduce Motion),
/// "You grew to {name}!", the level's line and "Keep going".
private struct LevelUpSheet: View {
    let from: Int
    let progress: CareProgress
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.requestReview) private var requestReview
    @State private var appeared = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                LevelUpPlant(from: from, to: progress.level)
                    .accessibilityElement()
                    .accessibilityLabel(NurseProgress.plantLabel(progress))
                Text(NurseProgress.levelUpTitle(progress.levelName))
                    .font(.title.weight(.bold))
                    .foregroundStyle(Theme.text)
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                Text(NurseProgress.levelUpLine(progress.level))
                    .font(.title3)
                    .foregroundStyle(Theme.secondaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Button(NurseProgress.keepGoing, action: keepGoing)
                    .buttonStyle(PrimaryButtonStyle())
                ShareTextButton(action: share)
                if offersSimpleMode {
                    SimpleModeOffer(answer: answerOffer)
                }
            }
            .padding(24)
        }
        .screenBackground()
        .sensoryFeedback(.success, trigger: appeared)
        .onAppear {
            appeared = true
            // Shown once: the offer counts as made as soon as this first sheet shows it.
            offersSimpleMode = model.showsSimpleModeOffer
            if offersSimpleMode { model.answerSimpleModeOffer(hide: false) }
        }
    }

    /// Simple mode is offered once, on the first level-up sheet (docs/SHIFTBLOOM-TRUST.md SB-10).
    @State private var offersSimpleMode = false

    private func answerOffer(hide: Bool) {
        model.answerSimpleModeOffer(hide: hide)
        offersSimpleMode = false
        if hide { dismiss() }
    }

    /// "Keep going": close, then maybe ask for a review once the sheet has gone.
    private func keepGoing() {
        dismiss()
        guard model.reviewDue(.levelUp) else { return }
        let action: RequestReviewAction = requestReview
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(600))
            action()
        }
    }

    /// The share sheet above this sheet, in the celebrations window.
    private func share() {
        ProgressShare.share(progress: progress, milestones: model.milestonesReachedCount,
                            in: CareCelebrationWindow.shared.hostWindow)
    }
}

/// "Prefer it simpler? You can hide the plant and points." with "Keep it" and "Hide them".
private struct SimpleModeOffer: View {
    let answer: (Bool) -> Void

    var body: some View {
        VStack(spacing: 8) {
            Text(TimeOffCopy.simpleOffer)
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 24) {
                Button(TimeOffCopy.keepIt) { answer(false) }
                    .frame(minHeight: 44)
                Button(TimeOffCopy.hideThem) { answer(true) }
                    .frame(minHeight: 44)
            }
            .font(.subheadline.weight(.semibold))
        }
        .padding(.top, 8)
    }
}

private struct LevelUpPlant: View {
    let from: Int
    let to: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var growth: Double = 1
    @State private var newShown = false

    var body: some View {
        ZStack {
            if reduceMotion {
                CarePlant(growth: Double(from)).opacity(newShown ? 0 : 1)
                CarePlant(growth: Double(to)).opacity(newShown ? 1 : 0)
            } else {
                CarePlant(growth: growth)
            }
        }
        .frame(width: 200, height: 200)
        .padding(.top, 12)
        .background(Theme.tint(.today), in: Circle())
        .onAppear(perform: grow)
    }

    private func grow() {
        growth = Double(from)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(400))
            if reduceMotion {
                withAnimation(.easeInOut(duration: 0.8)) { newShown = true }
            } else {
                withAnimation(.easeInOut(duration: 1.6)) { growth = Double(to) }
            }
        }
    }
}
