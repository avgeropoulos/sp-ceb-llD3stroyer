import Foundation

// Timed guided sessions for the burnout map plan (docs/NURSE-MAP.md §4).
// Steps are plain data so they can later move into the content pack.

public struct GuidedStep: Equatable, Sendable {
    /// How the breathing circle moves during the step.
    public enum Motion: String, Sendable {
        case grow, hold, shrink, still
    }

    public let text: String
    public let seconds: Int
    public let motion: Motion

    public init(_ text: String, _ seconds: Int, motion: Motion = .still) {
        self.text = text
        self.seconds = seconds
        self.motion = motion
    }
}

public struct GuidedSession: Equatable, Sendable, Identifiable {
    public let id: String
    public let title: String
    /// Shown on the first screen, if any.
    public let note: String?
    public let steps: [GuidedStep]

    public init(id: String, title: String, note: String? = nil, steps: [GuidedStep]) {
        self.id = id
        self.title = title
        self.note = note
        self.steps = steps
    }

    public var totalSeconds: Int { steps.reduce(0) { $0 + $1.seconds } }

    /// Seconds from the start to the beginning of each step.
    public var stepStarts: [Int] {
        var starts: [Int] = []
        var t = 0
        for step in steps {
            starts.append(t)
            t += step.seconds
        }
        return starts
    }

    /// The step running `elapsed` seconds in (the last step once finished).
    public func stepIndex(at elapsed: Double) -> Int {
        var t = 0.0
        for (i, step) in steps.enumerated() {
            t += Double(step.seconds)
            if elapsed < t { return i }
        }
        return max(steps.count - 1, 0)
    }

    public static let all: [GuidedSession] = [pacedBreathing, muscleRelaxation, bodyScan]

    public static func session(_ id: String) -> GuidedSession? { all.first { $0.id == id } }

    /// 240 s: 17 cycles of in 4, hold 4, out 6 (238 s), then "Done" 2 s.
    public static let pacedBreathing: GuidedSession = {
        var steps: [GuidedStep] = []
        for _ in 0..<17 {
            steps.append(GuidedStep("Breathe in", 4, motion: .grow))
            steps.append(GuidedStep("Hold", 4, motion: .hold))
            steps.append(GuidedStep("Breathe out", 6, motion: .shrink))
        }
        steps.append(GuidedStep("Done", 2))
        return GuidedSession(id: "paced-breathing", title: "Four minutes of paced breathing", steps: steps)
    }()

    public static let muscleGroups = ["hands and forearms", "upper arms", "shoulders", "face",
                                      "chest and stomach", "legs", "feet"]

    /// 480 s: two rounds through seven muscle groups.
    public static let muscleRelaxation: GuidedSession = {
        var steps: [GuidedStep] = [GuidedStep("Get comfortable, sitting or lying down.", 20)]
        for group in muscleGroups {
            steps.append(GuidedStep("Tense your \(group)... hold.", 7))
            steps.append(GuidedStep("Let go. Notice the difference.", 23))
        }
        steps.append(GuidedStep("Now go round again, more gently.", 10))
        for group in muscleGroups {
            steps.append(GuidedStep("Tense your \(group) lightly.", 5))
            steps.append(GuidedStep("Release.", 25))
        }
        steps.append(GuidedStep("Breathe normally and rest.", 30))
        return GuidedSession(id: "muscle-relaxation", title: "Muscle relaxation, 8 minutes",
                             note: "Skip any area that hurts.", steps: steps)
    }()

    public static let bodyScanAreas = ["top of your head", "face and jaw", "neck and shoulders", "arms and hands",
                                       "chest and breathing", "stomach and back", "hips and legs", "feet"]

    /// 360 s: settle, eight areas of 40 s, then the whole body.
    public static let bodyScan: GuidedSession = {
        var steps: [GuidedStep] = [GuidedStep("Settle in and close your eyes if you like.", 20)]
        for area in bodyScanAreas {
            let name = area.prefix(1).uppercased() + area.dropFirst()
            steps.append(GuidedStep("\(name). Notice the area. If it feels tight, let it soften.", 40))
        }
        steps.append(GuidedStep("Notice your whole body, then open your eyes.", 20))
        return GuidedSession(id: "body-scan", title: "A guided body scan, 6 minutes", steps: steps)
    }()
}
