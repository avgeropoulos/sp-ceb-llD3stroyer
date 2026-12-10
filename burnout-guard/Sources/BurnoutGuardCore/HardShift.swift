import Foundation

// After a hard shift (docs/NURSE-TOOLS.md part 3), Shiftbloom only, free for everyone.
// A calm screen for after a code, a patient's death, violence, or any shift that stays with you.
// Nothing here is a diagnosis. Entries are private, stay on the phone, are exported and deleted.

/// A saved hard shift: the date, the feelings picked and an optional private note.
public struct HardShiftEntry: Codable, Equatable, Sendable {
    public var date: DayKey
    public var feelings: [String]
    public var note: String?
    /// "I'm OK" on the next day's card.
    public var followUpDone: Bool

    public init(date: DayKey, feelings: [String] = [], note: String? = nil, followUpDone: Bool = false) {
        self.date = date
        self.feelings = feelings
        self.note = note
        self.followUpDone = followUpDone
    }

    private enum CodingKeys: String, CodingKey {
        case date, feelings, note, followUpDone
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        date = try c.decode(DayKey.self, forKey: .date)
        feelings = try c.decodeIfPresent([String].self, forKey: .feelings) ?? []
        note = try c.decodeIfPresent(String.self, forKey: .note)
        followUpDone = try c.decodeIfPresent(Bool.self, forKey: .followUpDone) ?? false
    }
}

public enum HardShift {
    // Entry points
    public static let todayRow = "Hard shift?"
    public static let planRow = "After a hard shift"
    public static let checkInLink = "Was it a hard shift? Take a moment."
    public static let screenTitle = "After a hard shift"
    public static let next = "Next"
    public static let save = "Save"

    // Step 1
    public static let pauseTitle = "Take a moment."
    public static let pauseBody = "If you can, stop for a few breaths. If someone died, many teams take a short pause to honour the person and the care they were given. You can do it alone, right now."
    public static let pauseButton = "Begin the pause"
    public static let pauseSeconds = 45

    // Step 2
    public static let feelingsTitle = "Notice how you are."
    public static let feelings = ["Sad", "Shaken", "Numb", "Angry", "Guilty", "Exhausted", "OK, actually"]

    // Step 3
    public static let smallThingTitle = "One small thing for you."
    public static let breathingChoice = "Two minutes of slow breathing"
    public static let writeChoice = "Write it down"
    public static let sleepChoice = "Plan tonight's sleep"
    public static let noteLimit = 500

    // Step 4
    public static let supportTitle = "You don't have to carry this alone."
    public static let supportBody = "Talking with a colleague you trust, your charge nurse or your employee assistance program can help. Many hospitals also have peer support after hard events."
    public static let crisisRow = "988 Suicide and Crisis Lifeline (call or text 988)"
    public static let eapRow = "Your employee assistance program"
    public static let eapLine = "The number is usually on your badge card or HR page."

    // Step 5
    public static let saveLine = "Only you can see this. It stays on your phone."

    // The next day
    public static let followUpLine = "Yesterday was a hard shift. How are you today?"
    public static let followUpOK = "I'm OK"
    public static let followUpMoment = "Take a moment"

    public static let evidenceID = "the-pause-code-blue"
    public static let stepCount = 5

    /// The check-in's last step adds the link when today's mood answer is the lowest (1).
    public static func showsCheckInLink(mood: Int?) -> Bool { mood == 1 }

    /// Trims the note to 500 characters; an empty note is nil.
    public static func cleanedNote(_ note: String) -> String? {
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : String(trimmed.prefix(noteLimit))
    }

    /// Feelings in the chips' order, only known ones.
    public static func cleanedFeelings(_ picked: Set<String>) -> [String] {
        feelings.filter(picked.contains)
    }

    /// Saves an entry for `date`, replacing that date's entry. Sorted by date. The flow always ends on
    /// Save and starts empty, so a second pass that day without a note or feelings keeps the earlier
    /// note and feelings rather than wiping them.
    public static func saving(_ entry: HardShiftEntry, in entries: [HardShiftEntry]) -> [HardShiftEntry] {
        var next = entry
        if let earlier = entries.first(where: { $0.date == entry.date }) {
            if next.note == nil { next.note = earlier.note }
            if next.feelings.isEmpty { next.feelings = earlier.feelings }
        }
        return (entries.filter { $0.date != entry.date } + [next]).sorted { $0.date < $1.date }
    }

    /// The next day's card: yesterday has a saved entry that was not answered with "I'm OK".
    public static func followUp(_ entries: [HardShiftEntry], today: DayKey) -> HardShiftEntry? {
        let yesterday = today.adding(days: -1)
        return entries.first { $0.date == yesterday && !$0.followUpDone }
    }

    /// "I'm OK": marks the entry on `date` as answered.
    public static func dismissingFollowUp(on date: DayKey, in entries: [HardShiftEntry]) -> [HardShiftEntry] {
        entries.map { e in
            var e = e
            if e.date == date { e.followUpDone = true }
            return e
        }
    }
}
