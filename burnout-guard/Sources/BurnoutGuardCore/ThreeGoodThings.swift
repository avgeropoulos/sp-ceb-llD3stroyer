import Foundation

// Three good things (docs/NURSE-SHIFTS.md part 2), Nurse Burnout Guard only.
// A short evening reflection. Entries stay on the phone, are exported and are deleted with the rest.

/// One good thing: what went well, and (optionally) why.
public struct GoodThing: Codable, Equatable, Sendable {
    public var what: String
    public var why: String

    public init(what: String, why: String = "") {
        self.what = what
        self.why = why
    }

    private enum CodingKeys: String, CodingKey { case what, why }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        what = try c.decodeIfPresent(String.self, forKey: .what) ?? ""
        why = try c.decodeIfPresent(String.self, forKey: .why) ?? ""
    }
}

/// One evening's entry. One per date; editing replaces it.
public struct GoodThingsEntry: Codable, Equatable, Sendable, Identifiable {
    public var date: DayKey
    public var items: [GoodThing]

    public var id: DayKey { date }

    public init(date: DayKey, items: [GoodThing]) {
        self.date = date
        self.items = items
    }
}

public enum ThreeGoodThings {
    public static let fieldCount = 3
    public static let maxLength = 200
    /// The days counted and listed.
    public static let windowDays = 30
    /// The Today row shows from this hour on.
    public static let todayRowHour = 18
    public static let defaultReminderHour = 21
    public static let defaultReminderMinute = 0

    public static let title = "Three good things"
    public static let line = "Each evening, write down three things that went well today, and why. It takes about two minutes."
    public static let writeButton = "Write tonight's three"
    public static let doneLabel = "Done for today"
    public static let editButton = "Edit"
    public static let seeResearch = "See the research"
    public static let reminderSwitch = "Remind me each evening"
    public static let whatPlaceholder = "What went well?"
    public static let whyPlaceholder = "Why did it happen?"
    public static let saveButton = "Save"
    public static let privateNote = "Only you can see these. They stay on your phone."
    public static let pastEntriesTitle = "Past entries"
    public static let seePastEntries = "See past entries"
    public static let todayRow = "Three good things tonight?"
    public static let todayButton = "Write"
    public static let notificationTitle = "Three good things"
    public static let notificationBody = "What went well today? Two minutes is enough."
    /// The card's source line, then the entries "See the research" opens.
    public static let sourceID = "three-good-things-hcw"
    public static let researchIDs = ["three-good-things-hcw", "three-good-things-nurses-rct"]
    public static let prompts = [
        "A patient or family thanked me",
        "A colleague helped me",
        "I took a real break",
        "Something made me laugh",
        "I did something well"
    ]

    /// "{n} good things noted in the last 30 days", or nil when there are none.
    public static func countLine(_ n: Int) -> String? {
        guard n > 0 else { return nil }
        return n == 1 ? "1 good thing noted in the last 30 days" : "\(n) good things noted in the last 30 days"
    }

    /// Cuts a field to 200 characters.
    public static func limited(_ text: String) -> String {
        text.count > maxLength ? String(text.prefix(maxLength)) : text
    }

    /// Trimmed, limited items, leaving out those with neither field filled.
    public static func cleaned(_ items: [GoodThing]) -> [GoodThing] {
        items.prefix(fieldCount).compactMap { item in
            let what = limited(item.what.trimmingCharacters(in: .whitespacesAndNewlines))
            let why = limited(item.why.trimmingCharacters(in: .whitespacesAndNewlines))
            return what.isEmpty && why.isEmpty ? nil : GoodThing(what: what, why: why)
        }
    }

    /// Save is enabled when at least one field has text.
    public static func canSave(_ items: [GoodThing]) -> Bool {
        !cleaned(items).isEmpty
    }

    /// The entries with `items` saved for `date`, replacing any entry for that date, sorted by date.
    /// Saving no text removes the date's entry.
    public static func replacing(_ items: [GoodThing], on date: DayKey, in entries: [GoodThingsEntry]) -> [GoodThingsEntry] {
        var next = entries.filter { $0.date != date }
        let clean = cleaned(items)
        if !clean.isEmpty { next.append(GoodThingsEntry(date: date, items: clean)) }
        return next.sorted { $0.date < $1.date }
    }

    public static func entry(on date: DayKey, in entries: [GoodThingsEntry]) -> GoodThingsEntry? {
        entries.first { $0.date == date && !$0.items.isEmpty }
    }

    /// True when tonight's entry is saved.
    public static func isDone(_ entries: [GoodThingsEntry], today: DayKey) -> Bool {
        entry(on: today, in: entries) != nil
    }

    /// Entries from the last 30 days (today and the 29 before it), newest first.
    public static func recent(_ entries: [GoodThingsEntry], today: DayKey) -> [GoodThingsEntry] {
        entries
            .filter { (0..<windowDays).contains(today.days(since: $0.date)) && !$0.items.isEmpty }
            .sorted { $0.date > $1.date }
    }

    /// Good things noted in the last 30 days.
    public static func count(_ entries: [GoodThingsEntry], today: DayKey) -> Int {
        recent(entries, today: today).reduce(0) { $0 + $1.items.count }
    }

    /// The Today tab's row: after 18:00 when tonight's three are not done.
    public static func showsTodayRow(hour: Int, done: Bool) -> Bool {
        hour >= todayRowHour && !done
    }

    /// The fields to edit: the saved items, padded to three.
    public static func editableItems(_ entry: GoodThingsEntry?) -> [GoodThing] {
        var items = Array((entry?.items ?? []).prefix(fieldCount))
        while items.count < fieldCount { items.append(GoodThing(what: "")) }
        return items
    }

    /// The index of the first field with no "what", where the prompt chips show; nil when all are filled.
    public static func firstEmptyIndex(_ items: [GoodThing]) -> Int? {
        items.firstIndex { $0.what.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }
}
