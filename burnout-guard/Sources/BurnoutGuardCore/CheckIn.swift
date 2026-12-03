import Foundation

/// Everyday body sensations a user can note. These are self-observations for
/// the user's own journal. They are never interpreted as symptoms of anything.
public enum BodySignal: String, Codable, CaseIterable, Sendable {
    case tension
    case headache
    case stomach
    case tiredEyes
    case restless
    case heavy

    public var label: String {
        switch self {
        case .tension: return "Tight shoulders or jaw"
        case .headache: return "Headache"
        case .stomach: return "Unsettled stomach"
        case .tiredEyes: return "Tired eyes"
        case .restless: return "Restless or wired"
        case .heavy: return "Heavy or run down"
        }
    }
}

/// Yesterday's shift (Nurse Burnout Guard asks; Burnout Guard leaves it empty).
public enum ShiftType: String, Codable, CaseIterable, Sendable {
    case off, day, evening, night
}

public enum ShiftLength: String, Codable, CaseIterable, Sendable {
    case upTo8, about10, twelvePlus
}

/// One morning check-in: five quick answers.
public struct CheckIn: Codable, Equatable, Identifiable, Sendable {
    public static let scale = 1...5

    public var day: DayKey
    /// 1 (very poor) ... 5 (great)
    public var sleep: Int
    /// 1 (drained) ... 5 (full of energy)
    public var energy: Int
    /// 1 (low) ... 5 (good)
    public var mood: Int
    public var bodySignals: Set<BodySignal>
    /// Did the user get real downtime yesterday?
    public var hadDowntime: Bool
    public var recordedAt: Date
    /// Did the user take a real lunch break yesterday? nil when not answered. Optional.
    public var tookLunchBreak: Bool?
    /// Yesterday's shift, if the user worked one (nurse edition). nil when not asked.
    public var shift: ShiftType?
    public var shiftLength: ShiftLength?
    /// Did the user stay past the end of the shift? nil when not answered.
    public var stayedLate: Bool?

    /// True when yesterday was a working shift (not a day off, and answered).
    public var workedShift: Bool { shift != nil && shift != .off }

    public var id: DayKey { day }

    public init(day: DayKey, sleep: Int, energy: Int, mood: Int,
                bodySignals: Set<BodySignal> = [], hadDowntime: Bool, recordedAt: Date = Date(),
                tookLunchBreak: Bool? = nil, shift: ShiftType? = nil, shiftLength: ShiftLength? = nil,
                stayedLate: Bool? = nil) {
        self.day = day
        self.sleep = Self.clamp(sleep)
        self.energy = Self.clamp(energy)
        self.mood = Self.clamp(mood)
        self.bodySignals = bodySignals
        self.hadDowntime = hadDowntime
        self.tookLunchBreak = tookLunchBreak
        self.shift = shift
        self.shiftLength = shiftLength
        self.stayedLate = stayedLate
        self.recordedAt = recordedAt
    }

    private static func clamp(_ value: Int) -> Int {
        min(max(value, scale.lowerBound), scale.upperBound)
    }

    /// A 0–100 summary of the day's answers (higher = more strain).
    /// It is simple arithmetic on the user's own answers, not a clinical score.
    public var strain: Double {
        let sleepPart = Double(5 - sleep) / 4
        let energyPart = Double(5 - energy) / 4
        let moodPart = Double(5 - mood) / 4
        let bodyPart = Double(min(bodySignals.count, 3)) / 3
        let downtimePart: Double = hadDowntime ? 0 : 1
        let total = 0.25 * sleepPart + 0.20 * energyPart + 0.25 * moodPart + 0.15 * bodyPart + 0.15 * downtimePart
        return (total * 100).rounded()
    }

    public var isPoorSleep: Bool { sleep <= 2 }
    public var isLowEnergy: Bool { energy <= 2 }
    public var isLowMood: Bool { mood <= 2 }
}
