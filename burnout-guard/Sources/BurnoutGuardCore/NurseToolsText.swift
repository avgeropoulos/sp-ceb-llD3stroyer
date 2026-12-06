import Foundation

// The wording of Hours and pay, "Should I pick up this shift?" and Licence and certifications
// (docs/NURSE-TOOLS.md parts 1 and 2), kept here so it is unit-tested. Money arrives already
// formatted in the phone's currency; dates arrive already formatted ("Dec 6").

public enum PayText {
    public static let title = "Hours and pay"
    public static let settingsTitle = "Pay settings"
    public static let estimateLine = "An estimate from your shifts and pay settings, not a payslip."
    public static let addRateLine = "Add your pay rate to see an estimate."
    public static let overtimeRuleLine = "Many employers have their own overtime rules. Check yours."
    public static let burnoutLine = "Weeks over 48 hours go with more burnout in the national survey. Protect your days off after this one."
    /// The existing hours finding (nurse-findings.json, Hard truths).
    public static let burnoutFindingID = "long-weeks"

    public static let extraTitle = "Should I pick up this shift?"
    public static let extraSheetRow = "Thinking of picking it up?"
    public static let addToShifts = "Add to my shifts"
    public static let notThisTime = "Not this time"
    public static let extraFooter = "Your call. Extra money can matter a lot; so can rest."

    /// Paid minutes as hours to one decimal place, without a trailing ".0": "46", "11.5".
    public static func hours(_ minutes: Int) -> String {
        let m = max(0, minutes)
        let tenths = (m * 10 + 30) / 60
        return tenths % 10 == 0 ? "\(tenths / 10)" : "\(tenths / 10).\(tenths % 10)"
    }

    /// "46 hours" ("1 hour" for one).
    public static func hoursTotal(_ minutes: Int) -> String {
        let h = hours(minutes)
        return h == "1" ? "1 hour" : "\(h) hours"
    }

    /// "Dec 6 to Dec 19".
    public static func periodLabel(start: String, end: String) -> String { "\(start) to \(end)" }

    /// "40 regular, 6 overtime"; the overtime part only when it is more than 0.
    public static func split(regularMinutes: Int, overtimeMinutes: Int) -> String {
        let regular = "\(hours(regularMinutes)) regular"
        return overtimeMinutes > 0 ? "\(regular), \(hours(overtimeMinutes)) overtime" : regular
    }

    /// "About $1,234.56 before tax".
    public static func about(_ money: String) -> String { "About \(money) before tax" }

    /// "Week of Dec 6: 46 hours (6 overtime)"; the overtime part only when it is more than 0.
    public static func weekRow(weekOf: String, minutes: Int, overtimeMinutes: Int) -> String {
        let base = "Week of \(weekOf): \(hoursTotal(minutes))"
        return overtimeMinutes > 0 ? "\(base) (\(hours(overtimeMinutes)) overtime)" : base
    }

    /// "+11.5 hours, about +$670.87 before tax", or "+11.5 hours" without a base rate.
    public static func added(minutes: Int, money: String?) -> String {
        let h = "+\(hoursTotal(minutes))"
        guard let money else { return h }
        return "\(h), about +\(money) before tax"
    }

    /// "6 of those hours are overtime."
    public static func overtimeShare(_ overtimeMinutes: Int) -> String {
        "\(hours(overtimeMinutes)) of those hours are overtime."
    }

    /// "That week: 34.5 hours, then 46."
    public static func weekChange(beforeMinutes: Int, afterMinutes: Int) -> String {
        "That week: \(hours(beforeMinutes)) hours, then \(hours(afterMinutes))."
    }

    /// The burnout map line, with both percentiles rounded.
    public static func mapLine(pctBefore: Double, pctAfter: Double) -> String {
        "If extra shifts like this became a weekly habit: your work load would go from heavier than \(NurseMap.whole(pctBefore)) to heavier than \(NurseMap.whole(pctAfter)) of 100 US nurses."
    }

    /// The pay-settings weekday names, 0 Monday .. 6 Sunday, listed Sunday first.
    public static let weekdayChoices: [(value: Int, name: String)] = [
        (6, "Sunday"), (0, "Monday"), (1, "Tuesday"), (2, "Wednesday"), (3, "Thursday"), (4, "Friday"), (5, "Saturday")
    ]
}

public enum CredentialText {
    public static let title = "My licence and certifications"
    public static let emptyLine = "Keep your licence and certifications in one place, with reminders before they expire."
    public static let add = "Add"
    public static let addCE = "Add CE hours"
    public static let renewed = "Renewed"
    public static let delete = "Delete"
    public static let helpLine = "Requirements differ by state and licence. Check your board of nursing for yours."
    public static let quickPicks = ["RN licence", "LPN/LVN licence", "BLS", "ACLS", "PALS", "NRP", "TNCC",
                                    "Specialty certification"]
    public static let reminderHour = 9
    public static let defaultReminderBody = "Renewal coming up. Open the app to see what's left."

    /// Hours to two decimal places at most, without trailing zeros: "7.5", "30", "7.25".
    public static func number(_ x: Double) -> String {
        let hundredths = Int((max(0, x) * 100).rounded(.toNearestOrAwayFromZero))
        let whole = hundredths / 100
        let frac = hundredths % 100
        if frac == 0 { return "\(whole)" }
        if frac % 10 == 0 { return "\(whole).\(frac / 10)" }
        return String(format: "%d.%02d", whole, frac)
    }

    /// "Expires Jun 30, 2027".
    public static func expires(_ date: String) -> String { "Expires \(date)" }

    /// "Expired", "{d} days left" (90 days or less) or "{m} months left".
    public static func chip(daysLeft: Int) -> String {
        if daysLeft < 0 { return "Expired" }
        if daysLeft <= NurseTools.upcomingDays { return daysLeft == 1 ? "1 day left" : "\(daysLeft) days left" }
        let months = NurseMap.whole(Double(daysLeft) / 30.4375)
        return months == 1 ? "1 month left" : "\(months) months left"
    }

    /// "17.5 of 30 CE hours".
    public static func progress(done: Double, need: Double) -> String {
        "\(number(done)) of \(number(need)) CE hours"
    }

    /// 0...1 for the progress bar.
    public static func progressFraction(done: Double, need: Double) -> Double {
        need > 0 ? min(1, max(0, done / need)) : 1
    }

    /// "2 hours a month to finish on time", or nil when there is nothing to pace.
    public static func pace(_ hoursPerMonth: Double?) -> String? {
        guard let h = hoursPerMonth, h > 0 else { return nil }
        let n = number(h)
        return n == "1" ? "1 hour a month to finish on time" : "\(n) hours a month to finish on time"
    }

    /// "RN licence expires in 30 days".
    public static func reminderTitle(name: String, daysBefore: Int) -> String {
        "\(name) expires in \(daysBefore) days"
    }

    /// "{r} CE hours still to go. Open the app to plan them." when hours remain.
    public static func reminderBody(ceRemaining: Double?) -> String {
        if let r = ceRemaining, r > 0 {
            return "\(number(r)) CE hours still to go. Open the app to plan them."
        }
        return defaultReminderBody
    }

    /// The cycle line in the detail: "Renewal cycle: 2 years".
    public static func cycle(_ years: Int) -> String {
        years == 1 ? "Renewal cycle: 1 year" : "Renewal cycle: \(years) years"
    }

    /// Rounds CE hours to the quarter hour.
    public static func quarterHours(_ x: Double) -> Double {
        (max(0, x) * 4).rounded(.toNearestOrAwayFromZero) / 4
    }
}
