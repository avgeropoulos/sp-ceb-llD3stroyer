import Foundation

public struct DailyNudge: Codable, Equatable, Sendable {
    public var day: DayKey
    public var nudge: Nudge
}

public struct StoredData: Codable, Equatable, Sendable {
    public var version = 1
    public var checkIns: [CheckIn] = []
    public var nudges: [DailyNudge] = []
    /// Days on which the user finished the breathing exercise.
    public var breathingDays: [DayKey] = []
    /// Nurse app: the burnout map's work profile, if the user has answered it.
    public var nurseProfile: NurseProfile?
    /// Nurse app: the newest burnout map results (at most NurseMap.keptResults), oldest first.
    public var nurseMapResults: [NurseMapResult] = []
    /// Nurse app: the "Your plan" choice for the map's projections. nil until the user changes it.
    public var nurseMapPlan: NurseMapPlanChoice?
    /// Nurse app: the shift sleep planner's last inputs and reminder switches. nil until used.
    public var shiftSleep: ShiftSleepInputs?
    /// Nurse app: My shifts, keyed by calendar date. Left out of the file and the export when empty.
    public var myShifts: [RosterShift] = []
    /// Nurse app: Three good things, one entry per date. Left out of the file and the export when empty.
    public var threeGoodThings: [GoodThingsEntry] = []
    /// Nurse app: Pay settings for Hours and pay. Left out of the file and the export until set.
    public var paySettings: PaySettings?
    /// Nurse app: licence and certifications, and their continuing education hours. Left out when empty.
    public var credentials: [Credential] = []
    public var ceEntries: [CEEntry] = []
    /// Nurse app: After a hard shift entries, private. Left out when empty.
    public var hardShifts: [HardShiftEntry] = []
    /// Nurse app: milestone ids already reached and noticed, in the order seen (docs/NURSE-CALENDAR.md part 3).
    /// Left out when empty.
    public var seenMilestones: [String] = []
    /// Nurse app: the calendar ids chosen for "Import from your calendar" (part 1). Empty until chosen.
    /// Left out when empty.
    public var calendarIds: [String] = []
    /// Nurse app: care points events, one row per action (docs/NURSE-PROGRESS.md §1). Left out when empty.
    public var careEvents: [CareEvent] = []
    /// Nurse app: true once earlier events were rebuilt from the data already stored (§1). Left out until then.
    public var careBackfillDone = false
    /// Nurse app: Time off ranges, past ones kept so the streak stays right (docs/SHIFTBLOOM-TRUST.md SB-10).
    /// Exported and deleted with everything else. Left out when empty.
    public var timeOff: [TimeOffRange] = []

    public init() {}

    private enum CodingKeys: String, CodingKey {
        case version, checkIns, nudges, breathingDays, nurseProfile, nurseMapResults, nurseMapPlan, shiftSleep
        case myShifts, threeGoodThings
        case paySettings, credentials, ceEntries, hardShifts
        case seenMilestones, calendarIds
        case careEvents, careBackfillDone
        case timeOff
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 1
        checkIns = try c.decodeIfPresent([CheckIn].self, forKey: .checkIns) ?? []
        nudges = try c.decodeIfPresent([DailyNudge].self, forKey: .nudges) ?? []
        // Files written before v2 have no breathing log.
        breathingDays = try c.decodeIfPresent([DayKey].self, forKey: .breathingDays) ?? []
        // Files written before the burnout map have neither.
        nurseProfile = try c.decodeIfPresent(NurseProfile.self, forKey: .nurseProfile)
        nurseMapResults = try c.decodeIfPresent([NurseMapResult].self, forKey: .nurseMapResults) ?? []
        // Files written before the projections have no plan.
        nurseMapPlan = try c.decodeIfPresent(NurseMapPlanChoice.self, forKey: .nurseMapPlan)
        // Files written before the shift sleep planner have no planner inputs.
        shiftSleep = try c.decodeIfPresent(ShiftSleepInputs.self, forKey: .shiftSleep)
        // Files written before My shifts and Three good things have neither.
        myShifts = try c.decodeIfPresent([RosterShift].self, forKey: .myShifts) ?? []
        threeGoodThings = try c.decodeIfPresent([GoodThingsEntry].self, forKey: .threeGoodThings) ?? []
        // Files written before the nurse tools have none of these.
        paySettings = try c.decodeIfPresent(PaySettings.self, forKey: .paySettings)
        credentials = try c.decodeIfPresent([Credential].self, forKey: .credentials) ?? []
        ceEntries = try c.decodeIfPresent([CEEntry].self, forKey: .ceEntries) ?? []
        hardShifts = try c.decodeIfPresent([HardShiftEntry].self, forKey: .hardShifts) ?? []
        // Files written before the calendar import and milestones have neither.
        seenMilestones = try c.decodeIfPresent([String].self, forKey: .seenMilestones) ?? []
        calendarIds = try c.decodeIfPresent([String].self, forKey: .calendarIds) ?? []
        // Files written before care points have neither.
        careEvents = try c.decodeIfPresent([CareEvent].self, forKey: .careEvents) ?? []
        careBackfillDone = try c.decodeIfPresent(Bool.self, forKey: .careBackfillDone) ?? false
        timeOff = try c.decodeIfPresent([TimeOffRange].self, forKey: .timeOff) ?? []
    }

    /// The same keys as before My shifts and Three good things; the new lists only when they have entries,
    /// so Burnout Guard's file and export are unchanged.
    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(version, forKey: .version)
        try c.encode(checkIns, forKey: .checkIns)
        try c.encode(nudges, forKey: .nudges)
        try c.encode(breathingDays, forKey: .breathingDays)
        try c.encodeIfPresent(nurseProfile, forKey: .nurseProfile)
        try c.encode(nurseMapResults, forKey: .nurseMapResults)
        try c.encodeIfPresent(nurseMapPlan, forKey: .nurseMapPlan)
        try c.encodeIfPresent(shiftSleep, forKey: .shiftSleep)
        if !myShifts.isEmpty { try c.encode(myShifts, forKey: .myShifts) }
        if !threeGoodThings.isEmpty { try c.encode(threeGoodThings, forKey: .threeGoodThings) }
        try c.encodeIfPresent(paySettings, forKey: .paySettings)
        if !credentials.isEmpty { try c.encode(credentials, forKey: .credentials) }
        if !ceEntries.isEmpty { try c.encode(ceEntries, forKey: .ceEntries) }
        if !hardShifts.isEmpty { try c.encode(hardShifts, forKey: .hardShifts) }
        if !seenMilestones.isEmpty { try c.encode(seenMilestones, forKey: .seenMilestones) }
        if !calendarIds.isEmpty { try c.encode(calendarIds, forKey: .calendarIds) }
        if !careEvents.isEmpty { try c.encode(careEvents, forKey: .careEvents) }
        if careBackfillDone { try c.encode(careBackfillDone, forKey: .careBackfillDone) }
        if !timeOff.isEmpty { try c.encode(timeOff, forKey: .timeOff) }
    }
}

/// Keeps everything in one JSON file inside the app's own container.
/// Nothing in this type talks to the network.
public final class CheckInStore {
    public let fileURL: URL
    public private(set) var data = StoredData()

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    /// Application Support/BurnoutGuard/checkins.json
    public static func defaultFileURL() throws -> URL {
        let support = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                  appropriateFor: nil, create: true)
        return support.appendingPathComponent("BurnoutGuard", isDirectory: true)
            .appendingPathComponent("checkins.json")
    }

    private static var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }

    private static var decoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    public func load() throws {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            data = StoredData()
            return
        }
        data = try Self.decoder.decode(StoredData.self, from: Data(contentsOf: fileURL))
    }

    /// Adds the check-in, replacing any existing one for the same day.
    public func save(_ checkIn: CheckIn) throws {
        var next = data
        next.checkIns.removeAll { $0.day == checkIn.day }
        next.checkIns.append(checkIn)
        next.checkIns.sort { $0.day < $1.day }
        try persist(next)
    }

    public func nudge(on day: DayKey) -> Nudge? {
        data.nudges.first { $0.day == day }?.nudge
    }

    /// IDs of nudges shown in the `days` days before `day`.
    public func recentNudgeIDs(before day: DayKey, days: Int = 3) -> [String] {
        data.nudges.filter { (1...days).contains(day.days(since: $0.day)) }.map(\.nudge.id)
    }

    public func setNudge(_ nudge: Nudge, on day: DayKey) throws {
        var next = data
        next.nudges.removeAll { $0.day == day }
        next.nudges.append(DailyNudge(day: day, nudge: nudge))
        next.nudges.sort { $0.day < $1.day }
        try persist(next)
    }

    /// Records that the breathing exercise was finished on `day` (once per day).
    public func recordBreathing(on day: DayKey) throws {
        guard !data.breathingDays.contains(day) else { return }
        var next = data
        next.breathingDays.append(day)
        next.breathingDays.sort()
        try persist(next)
    }

    /// Saves the burnout map profile and adds the result, keeping the newest 24.
    public func saveNurseMap(profile: NurseProfile, result: NurseMapResult) throws {
        var next = data
        next.nurseProfile = profile.normalized
        next.nurseMapResults = NurseMap.appending(result, to: next.nurseMapResults)
        try persist(next)
    }

    /// Saves the "Your plan" choice (practice days and work changes) for the map's projections.
    public func saveNurseMapPlan(_ plan: NurseMapPlanChoice) throws {
        var next = data
        next.nurseMapPlan = plan
        try persist(next)
    }

    /// Saves the shift sleep planner's inputs and reminder switches.
    public func saveShiftSleep(_ inputs: ShiftSleepInputs) throws {
        var next = data
        next.shiftSleep = inputs
        try persist(next)
    }

    /// Saves My shifts (one per date, sorted).
    public func saveMyShifts(_ shifts: [RosterShift]) throws {
        var next = data
        next.myShifts = shifts.sorted { $0.date < $1.date }
        try persist(next)
    }

    /// Saves tonight's (or another date's) three good things, replacing that date's entry.
    public func saveGoodThings(_ items: [GoodThing], on date: DayKey) throws {
        var next = data
        next.threeGoodThings = ThreeGoodThings.replacing(items, on: date, in: next.threeGoodThings)
        try persist(next)
    }

    // MARK: Nurse tools (docs/NURSE-TOOLS.md)

    public func savePaySettings(_ settings: PaySettings) throws {
        var next = data
        next.paySettings = settings
        try persist(next)
    }

    /// Adds the credential, or replaces the one with the same id.
    public func saveCredential(_ credential: Credential) throws {
        var next = data
        next.credentials.removeAll { $0.id == credential.id }
        next.credentials.append(credential)
        next.credentials = NurseTools.sortedCredentials(next.credentials)
        try persist(next)
    }

    /// Removes the credential and its continuing education entries.
    public func deleteCredential(id: String) throws {
        var next = data
        next.credentials.removeAll { $0.id == id }
        next.ceEntries.removeAll { $0.credentialId == id }
        try persist(next)
    }

    /// Adds the entry, or replaces the one with the same id.
    public func saveCEEntry(_ entry: CEEntry) throws {
        var next = data
        next.ceEntries.removeAll { $0.id == entry.id }
        next.ceEntries.append(entry)
        next.ceEntries.sort { $0.date < $1.date }
        try persist(next)
    }

    public func deleteCEEntry(id: String) throws {
        var next = data
        next.ceEntries.removeAll { $0.id == id }
        try persist(next)
    }

    /// Saves a hard-shift entry, replacing that date's entry.
    public func saveHardShift(_ entry: HardShiftEntry) throws {
        var next = data
        next.hardShifts = HardShift.saving(entry, in: next.hardShifts)
        try persist(next)
    }

    /// "I'm OK" on the next day's card.
    public func dismissHardShiftFollowUp(on date: DayKey) throws {
        var next = data
        next.hardShifts = HardShift.dismissingFollowUp(on: date, in: next.hardShifts)
        try persist(next)
    }

    // MARK: Your calendar and milestones (docs/NURSE-CALENDAR.md)

    /// Adds shifts found in the calendar to My shifts, leaving dates that already have a shift alone.
    public func addImportedShifts(_ shifts: [RosterShift]) throws {
        var next = data
        let taken = Set(next.myShifts.map(\.date))
        var added: [DayKey: RosterShift] = [:]
        for s in shifts where !taken.contains(s.date) && added[s.date] == nil { added[s.date] = s }
        next.myShifts = (next.myShifts + added.values).sorted { $0.date < $1.date }
        try persist(next)
    }

    /// Remembers the calendars chosen for the import, by id.
    /// Replaces the Time off ranges.
    public func saveTimeOff(_ ranges: [TimeOffRange]) throws {
        var next = data
        next.timeOff = ranges.sorted { $0.start < $1.start }
        try persist(next)
    }

    /// SB-01: renames a saved credential called exactly "RN licence" or "LPN/LVN licence" to the US spelling.
    /// Returns true when something changed. Any other name is left alone.
    @discardableResult
    public func migrateCredentialSpelling() throws -> Bool {
        var next = data
        var changed = false
        for i in next.credentials.indices {
            let fixed: String = ShiftbloomTrust.migratedCredentialName(next.credentials[i].name)
            if fixed != next.credentials[i].name {
                next.credentials[i].name = fixed
                changed = true
            }
        }
        guard changed else { return false }
        try persist(next)
        return true
    }

    public func saveCalendarIds(_ ids: [String]) throws {
        var next = data
        next.calendarIds = ids
        try persist(next)
    }

    /// Marks milestones as seen, keeping the order they were first seen. Nothing is written if none is new.
    public func markMilestonesSeen(_ ids: [String]) throws {
        let fresh = ids.filter { !data.seenMilestones.contains($0) }
        guard !fresh.isEmpty else { return }
        var next = data
        next.seenMilestones += fresh
        try persist(next)
    }

    // MARK: Care points (docs/NURSE-PROGRESS.md)

    /// Adds one event. Nothing is written when the day's cap for that kind is already reached,
    /// because one more would add no points. Returns true when the event was added.
    @discardableResult
    public func addCareEvent(_ event: CareEvent) throws -> Bool {
        guard !NurseProgress.isCapped(event, in: data.careEvents) else { return false }
        var next = data
        next.careEvents.append(event)
        try persist(next)
        return true
    }

    /// Once: rebuilds earlier events from the data already stored (check-ins, breathing log, good things,
    /// hard shifts, map results, CE entries) and marks it done. Returns true when it ran.
    @discardableResult
    public func backfillCareEventsIfNeeded(calendar: Calendar = .current) throws -> Bool {
        guard !data.careBackfillDone else { return false }
        var next = data
        next.careEvents = NurseProgress.merging(backfill: NurseProgress.backfill(from: data, calendar: calendar),
                                                into: data.careEvents)
        next.careBackfillDone = true
        try persist(next)
        return true
    }

    /// Permanently removes every check-in and nudge from the device.
    public func deleteAll() throws {
        if FileManager.default.fileExists(atPath: fileURL.path) {
            try FileManager.default.removeItem(at: fileURL)
        }
        data = StoredData()
    }

    /// The user's full data as JSON, for the "Export my data" option.
    public func exportJSON() throws -> Data {
        try Self.encoder.encode(data)
    }

    private func persist(_ next: StoredData) throws {
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        let encoded = try Self.encoder.encode(next)
        #if os(iOS)
        // Encrypted on disk whenever the phone is locked.
        try encoded.write(to: fileURL, options: [.atomic, .completeFileProtection])
        #else
        try encoded.write(to: fileURL, options: [.atomic])
        #endif
        #if canImport(Darwin)
        // Keep the file out of iCloud and computer backups: on-device only.
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var url = fileURL
        try? url.setResourceValues(values)
        #endif
        data = next
    }
}
