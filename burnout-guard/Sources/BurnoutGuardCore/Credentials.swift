import Foundation

// Licence and certifications (docs/NURSE-TOOLS.md part 2), Shiftbloom only.
// `NurseTools.credentialStatus` must match `credentialCases` in
// evidence/golden/nurse_tools_cases.json (tools/nurse_tools_engine.py `credential_status`).
// No state rules are built in: requirements differ by state and licence.

/// A licence or certification, stored on the phone.
public struct Credential: Codable, Equatable, Identifiable, Sendable {
    public var id: String
    public var name: String
    public var expires: DayKey
    /// Continuing education hours needed per cycle; nil when none are tracked.
    public var ceHoursRequired: Double?
    /// The renewal cycle in years. Default 2.
    public var cycleYears: Int
    /// Reminders 90, 30 and 7 days before expiry. On by default.
    public var remindersOn: Bool

    public static let defaultCycleYears = 2

    public init(id: String = UUID().uuidString, name: String, expires: DayKey, ceHoursRequired: Double? = nil,
                cycleYears: Int = Credential.defaultCycleYears, remindersOn: Bool = true) {
        self.id = id
        self.name = name
        self.expires = expires
        self.ceHoursRequired = ceHoursRequired
        self.cycleYears = max(1, cycleYears)
        self.remindersOn = remindersOn
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, expires, ceHoursRequired, cycleYears, remindersOn
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        expires = try c.decode(DayKey.self, forKey: .expires)
        ceHoursRequired = try c.decodeIfPresent(Double.self, forKey: .ceHoursRequired)
        cycleYears = try c.decodeIfPresent(Int.self, forKey: .cycleYears) ?? Self.defaultCycleYears
        remindersOn = try c.decodeIfPresent(Bool.self, forKey: .remindersOn) ?? true
    }
}

/// Continuing education hours for one credential.
public struct CEEntry: Codable, Equatable, Identifiable, Sendable {
    public var id: String
    public var credentialId: String
    public var date: DayKey
    public var title: String
    public var provider: String
    public var hours: Double

    public init(id: String = UUID().uuidString, credentialId: String, date: DayKey, title: String = "",
                provider: String = "", hours: Double) {
        self.id = id
        self.credentialId = credentialId
        self.date = date
        self.title = title
        self.provider = provider
        self.hours = hours
    }
}

public enum CredentialState: String, Equatable, Sendable {
    case expired, dueSoon, upcoming, ok
}

public struct CredentialStatus: Equatable, Sendable {
    public let daysLeft: Int
    public let state: CredentialState
    /// Hours dated after (expiry - cycle) and on or before expiry.
    public let ceHours: Double
    /// nil without a requirement.
    public let ceRemaining: Double?
    /// Remaining hours spread over the months left, rounded up to 0.5; 0 when done;
    /// nil when expired or without a requirement.
    public let hoursPerMonth: Double?
    /// The days 90, 30 and 7 before expiry that are after today.
    public let reminders: [DayKey]
}

extension NurseTools {
    public static let reminderDays = [90, 30, 7]
    public static let dueSoonDays = 30
    public static let upcomingDays = 90

    public static func credentialStatus(_ cred: Credential, ceEntries: [CEEntry], today: DayKey) -> CredentialStatus {
        let exp = cred.expires
        let days = exp.days(since: today)
        let state: CredentialState = days < 0 ? .expired : days <= dueSoonDays ? .dueSoon
            : days <= upcomingDays ? .upcoming : .ok
        let start = exp.addingYears(-cred.cycleYears)
        let hours: Double = ceEntries
            .filter { $0.credentialId == cred.id && start < $0.date && $0.date <= exp }
            .reduce(0.0) { $0 + $1.hours }
        var remaining: Double?
        var perMonth: Double?
        if let req = cred.ceHoursRequired {
            let left = max(0.0, req - hours)
            remaining = left
            if days >= 0 {
                let months = max(1.0, Double(days) / 30.4375)
                perMonth = left == 0 ? 0.0 : -pythonFloorDiv(-left / months, 0.5) * 0.5
            }
        }
        let reminders: [DayKey] = reminderDays.map { exp.adding(days: -$0) }.filter { $0 > today }
        return CredentialStatus(daysLeft: days, state: state, ceHours: round4(hours),
                                ceRemaining: remaining.map(round4), hoursPerMonth: perMonth, reminders: reminders)
    }

    /// Python's round(x, 4) for the values here.
    static func round4(_ x: Double) -> Double { (x * 10_000).rounded() / 10_000 }

    /// Credentials sorted by expiry (then name), as on the card.
    public static func sortedCredentials(_ creds: [Credential]) -> [Credential] {
        creds.sorted { $0.expires != $1.expires ? $0.expires < $1.expires : $0.name < $1.name }
    }

    /// The entries of one credential inside its current cycle, newest first.
    public static func cycleEntries(_ cred: Credential, ceEntries: [CEEntry]) -> [CEEntry] {
        let start = cred.expires.addingYears(-cred.cycleYears)
        return ceEntries
            .filter { $0.credentialId == cred.id && start < $0.date && $0.date <= cred.expires }
            .sorted { $0.date > $1.date }
    }

    /// The next reminder date for a credential (the reminders after today), or nil.
    /// Only the next one is scheduled per credential, to stay under iOS's 64 pending notifications.
    public static func nextReminder(_ cred: Credential, today: DayKey)
        -> (date: DayKey, daysBefore: Int)? {
        guard cred.remindersOn else { return nil }
        for n in reminderDays {
            let d = cred.expires.adding(days: -n)
            if d > today { return (d, n) }
        }
        return nil
    }

    /// iOS keeps at most 64 pending notifications per app, shared with the check-in, My shifts,
    /// Three good things and planner reminders, so credentials use at most 12 (NotificationBudget).
    public static let maxCredentialReminders = NotificationBudget.credentials

    /// Every credential's reminders after today (90, 30 and 7 days before expiry, reminders on),
    /// soonest first and at most `limit`. The ones left out are scheduled on a later app open.
    public static func reminderPlan(_ creds: [Credential], ceEntries: [CEEntry], today: DayKey,
                                    limit: Int = maxCredentialReminders) -> [CredentialReminder] {
        var out: [CredentialReminder] = []
        for cred in creds where cred.remindersOn {
            let status = credentialStatus(cred, ceEntries: ceEntries, today: today)
            for n in reminderDays {
                let date = cred.expires.adding(days: -n)
                guard date > today else { continue }
                out.append(CredentialReminder(credentialId: cred.id, date: date, daysBefore: n,
                                              title: CredentialText.reminderTitle(name: cred.name, daysBefore: n),
                                              body: CredentialText.reminderBody(ceRemaining: status.ceRemaining)))
            }
        }
        out.sort { $0.date != $1.date ? $0.date < $1.date : $0.identifier < $1.identifier }
        return Array(out.prefix(max(0, limit)))
    }
}

/// One reminder before a credential expires, at 9:00 on `date`.
public struct CredentialReminder: Equatable, Sendable {
    /// Every credential reminder's notification id starts with this.
    public static let idPrefix = "credential-reminder-"

    public let credentialId: String
    public let date: DayKey
    public let daysBefore: Int
    public let title: String
    public let body: String

    /// A fixed id per credential and reminder: "credential-reminder-{id}-{days}".
    public var identifier: String { "\(Self.idPrefix)\(credentialId)-\(daysBefore)" }
}
