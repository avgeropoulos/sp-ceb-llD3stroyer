import SwiftUI
import UIKit

// "Unwind": three light games for a short break (Shiftbloom).
// Rules live in BurnoutGuardCore/Games.swift; wording in docs/PRODUCT-nurse.md.
// Nothing is saved except the breathing-log day when the garden is finished, and, in the
// subscriber's nurse tabs, a care points event when any game is finished (docs/NURSE-PROGRESS.md).

enum UnwindGame: String, CaseIterable, Identifiable {
    case bubbles, match, garden
    var id: String { rawValue }

    var title: String {
        switch self {
        case .bubbles: return "Bubble pop"
        case .match: return "Calm match"
        case .garden: return "Breathing garden"
        }
    }

    var subtitle: String {
        switch self {
        case .bubbles: return "Pop drifting bubbles for a minute."
        case .match: return "Find the six pairs."
        case .garden: return "Hold to breathe in, let go to breathe out. Each breath grows a flower."
        }
    }

    var symbol: String {
        switch self {
        case .bubbles: return "bubbles.and.sparkles"
        case .match: return "square.grid.3x3"
        case .garden: return "camera.macro"
        }
    }
}

/// The card on Today (nurse app only).
struct UnwindCard: View {
    @State private var playing: UnwindGame?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            NurseIllustration(kind: .unwind, maxHeight: 150)
            Text("Unwind for a minute")
                .font(.headline)
            Text("Three light games for a short break. No scores to beat.")
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
            ForEach(UnwindGame.allCases) { game in
                Button { playing = game } label: {
                    HStack(spacing: 12) {
                        Image(systemName: game.symbol)
                            .foregroundStyle(Theme.accent)
                            .iconColumn()
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(game.title).foregroundStyle(.primary)
                            Text(game.subtitle)
                                .font(.caption)
                                .foregroundStyle(Theme.secondaryText)
                                .multilineTextAlignment(.leading)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.footnote)
                            .foregroundStyle(Theme.secondaryText)
                            .accessibilityHidden(true)
                    }
                    .padding(.vertical, 4)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .card()
        .fullScreenCover(item: $playing) { game in
            switch game {
            case .bubbles: BubblePopView()
            case .match: CalmMatchView()
            case .garden: BreathingGardenView()
            }
        }
    }
}

private func lightTap() {
    UIImpactFeedbackGenerator(style: .light).impactOccurred()
}

private struct GameFrame<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            content
                .screenBackground()
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close") { dismiss() }
                    }
                }
        }
    }
}

private struct GameOver: View {
    let message: String
    var again: (() -> Void)?
    @Environment(\.dismiss) private var dismiss
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(spacing: 16) {
            Text(message)
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)
            if let again {
                Button("Again", action: again)
                    .buttonStyle(PrimaryButtonStyle())
            }
            Button("Done") { dismiss() }
                .font(.headline)
        }
        .padding(24)
        .card()
        .padding(24)
        // A finished game: shown once per finish, so each round counts (at most 2 a day).
        .onAppear { model.recordCare(.unwind) }
    }
}

// MARK: - Bubble pop

struct BubblePopView: View {
    private struct Bubble: Identifiable {
        let id = UUID()
        let x: CGFloat          // 0...1 across the screen
        let y: CGFloat          // reduce-motion position, 0...1
        let size: CGFloat
        let born: TimeInterval
        let duration: TimeInterval
        let color: Color
        let phase: Double
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var round = BubbleRound(startedAt: Date().timeIntervalSinceReferenceDate)
    @State private var bubbles: [Bubble] = []
    @State private var lastSpawn: TimeInterval = 0

    private let colors = [Theme.accent, Theme.warm, Color(red: 0.55, green: 0.72, blue: 0.9)]

    var body: some View {
        GameFrame(title: "Bubble pop") {
            TimelineView(.animation) { context in
                let now = context.date.timeIntervalSinceReferenceDate
                GeometryReader { geo in
                    ZStack(alignment: .top) {
                        ForEach(bubbles) { bubble in
                            let pos = position(bubble, now: now, in: geo.size)
                            Circle()
                                .fill(bubble.color.opacity(0.6))
                                .overlay(Circle().stroke(Color.white.opacity(0.6), lineWidth: 2))
                                .frame(width: bubble.size, height: bubble.size)
                                .position(pos)
                                .onTapGesture { pop(bubble) }
                                .accessibilityLabel("Bubble")
                                .accessibilityAddTraits(.isButton)
                        }
                        HStack {
                            Text("Popped: \(round.popped)")
                            Spacer()
                            Text(secondsLeft(now))
                                .monospacedDigit()
                        }
                        .font(.headline)
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                        if round.isOver(at: now) {
                            GameOver(message: "Nice break. You popped \(round.popped) bubbles.", again: restart)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    }
                    .onChange(of: now) { _, t in tick(t, size: geo.size) }
                }
            }
        }
    }

    private func position(_ b: Bubble, now: TimeInterval, in size: CGSize) -> CGPoint {
        let width: CGFloat = size.width
        let height: CGFloat = size.height
        let left: CGFloat = b.x * width
        if reduceMotion {
            let top: CGFloat = 80
            let span: CGFloat = height - 160
            return CGPoint(x: left, y: top + b.y * span)
        }
        let progress: Double = (now - b.born) / b.duration
        let travel: CGFloat = height + 2 * b.size
        let risen: CGFloat = CGFloat(progress) * travel
        let y: CGFloat = height + b.size - risen
        let angle: Double = progress * 6 + b.phase
        let sway: CGFloat = CGFloat(sin(angle) * 14)
        return CGPoint(x: left + sway, y: y)
    }

    private func tick(_ now: TimeInterval, size: CGSize) {
        guard !round.isOver(at: now) else {
            if !bubbles.isEmpty { bubbles.removeAll() }
            return
        }
        bubbles.removeAll { now - $0.born > (reduceMotion ? 4 : $0.duration) }
        if now - lastSpawn > 0.7 {
            lastSpawn = now
            let x = CGFloat.random(in: 0.12...0.88)
            let y = CGFloat.random(in: 0...1)
            let size = CGFloat.random(in: 50...90)
            let duration = Double.random(in: 6...9)
            let phase = Double.random(in: 0...6)
            let color: Color = colors.randomElement() ?? Theme.accent
            bubbles.append(Bubble(x: x, y: y, size: size, born: now, duration: duration, color: color, phase: phase))
        }
    }

    private func secondsLeft(_ now: TimeInterval) -> String {
        let seconds: Int = Int(round.remaining(at: now).rounded(.up))
        return "\(seconds) s"
    }

    private func pop(_ bubble: Bubble) {
        let now = Date().timeIntervalSinceReferenceDate
        guard !round.isOver(at: now) else { return }
        lightTap()
        round.pop(at: now)
        withAnimation(.easeOut(duration: 0.15)) {
            bubbles.removeAll { $0.id == bubble.id }
        }
    }

    private func restart() {
        bubbles.removeAll()
        round = BubbleRound(startedAt: Date().timeIntervalSinceReferenceDate)
    }
}

// MARK: - Calm match

struct CalmMatchView: View {
    private static let symbols = ["leaf.fill", "moon.fill", "sun.max.fill", "drop.fill", "star.fill", "cloud.fill"]
    private static let names = ["leaf", "moon", "sun", "water drop", "star", "cloud"]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var game = MatchGame(seed: UInt64.random(in: 1...UInt64.max))

    var body: some View {
        GameFrame(title: "Calm match") {
            ScrollView {
                VStack(spacing: 16) {
                    Text("Moves: \(game.moves)")
                        .font(.headline)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                        ForEach(game.cards.indices, id: \.self) { i in
                            card(i)
                        }
                    }
                    if game.isComplete {
                        GameOver(message: "All six pairs in \(game.moves) moves.") {
                            game = MatchGame(seed: UInt64.random(in: 1...UInt64.max))
                        }
                    }
                }
                .padding(20)
            }
        }
    }

    private func card(_ i: Int) -> some View {
        let state = game.cards[i]
        let symbol = game.symbols[i]
        let showing = state != .faceDown
        return Button {
            tap(i)
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(showing ? Theme.card : Theme.accent)
                if showing {
                    Image(systemName: Self.symbols[symbol])
                        .font(.system(size: 34))
                        .foregroundStyle(state == .matched ? Theme.accent.opacity(0.5) : Theme.accent)
                }
            }
            .aspectRatio(0.8, contentMode: .fit)
            .rotation3DEffect(.degrees(flipAngle(showing)), axis: (x: 0, y: 1, z: 0))
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: state)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(cardLabel(i))
    }

    private func flipAngle(_ showing: Bool) -> Double {
        if reduceMotion || showing { return 0 }
        return 180
    }

    private func cardLabel(_ i: Int) -> String {
        let name: String = Self.names[game.symbols[i]]
        switch game.cards[i] {
        case .faceDown: return "Card \(i + 1), face down"
        case .matched: return "\(name), matched"
        case .faceUp: return "Card \(i + 1), \(name)"
        }
    }

    private func tap(_ i: Int) {
        switch game.flip(i) {
        case .ignored:
            return
        case .matched:
            lightTap()
        case .mismatch:
            Task {
                try? await Task.sleep(for: .milliseconds(800))
                game.hideMismatch()
            }
        case .flipped:
            break
        }
    }
}

// MARK: - Breathing garden

struct BreathingGardenView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var garden = BreathGarden()
    @State private var hint: String?
    @State private var recorded = false

    var body: some View {
        GameFrame(title: "Breathing garden") {
            VStack(spacing: 28) {
                HStack(spacing: 10) {
                    ForEach(0..<BreathGarden.goal, id: \.self) { i in
                        Image(systemName: i < garden.flowers ? "camera.macro" : "circle.dotted")
                            .font(.title2)
                            .foregroundStyle(i < garden.flowers ? Theme.warm : Theme.secondaryText)
                    }
                }
                // Six icons in a row: capped so they still fit across at the largest text sizes.
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(garden.flowers) of \(BreathGarden.goal) flowers")

                if garden.isComplete {
                    GameOver(message: "Six slow breaths. Nicely done.")
                } else {
                    Text(garden.isHolding ? "Breathe in..." : "Breathe out...")
                        .font(.title2.weight(.semibold))
                    Circle()
                        .fill(Theme.accent.opacity(0.55))
                        .frame(width: circleSize, height: circleSize)
                        .scaleEffect(circleScale)
                        .animation(circleAnimation, value: garden.isHolding)
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { _ in
                                    if !garden.isHolding { garden.press(at: Date().timeIntervalSinceReferenceDate) }
                                }
                                .onEnded { _ in release() }
                        )
                        .accessibilityLabel("Hold to breathe in, let go to breathe out")
                        .accessibilityAddTraits(.isButton)
                    Text(hint ?? "Hold the circle to breathe in. Let go to breathe out.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
            }
            .padding(24)
        }
    }

    /// Smaller at accessibility text sizes, so the words around it keep their room.
    private var circleSize: CGFloat { dynamicTypeSize.isAccessibilitySize ? 150 : 220 }

    private var circleScale: CGFloat {
        if reduceMotion { return 1 }
        return garden.isHolding ? 1.15 : 0.7
    }

    private var circleAnimation: Animation? {
        if reduceMotion { return nil }
        let seconds: Double = garden.isHolding ? 4 : 5
        return .easeInOut(duration: seconds)
    }

    private func release() {
        if garden.release(at: Date().timeIntervalSinceReferenceDate) {
            lightTap()
            hint = nil
            if garden.isComplete && !recorded {
                recorded = true
                // The breathing log as before; the care points come from the finished game.
                model.recordBreathing(care: nil)
            }
        } else {
            hint = "Try holding a little longer."
        }
    }
}
