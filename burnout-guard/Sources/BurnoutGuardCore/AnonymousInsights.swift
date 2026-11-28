import Foundation

/// The only thing that could ever leave the device, and only after the user
/// opts in. It is deliberately coarse: one row per week, rounded averages and
/// ranges, no identifiers, no dates finer than the week, no free text.
public struct AnonymousWeeklyInsight: Codable, Equatable, Sendable {
    public var schema = 1
    /// ISO week, for example "2026-W48".
    public let week: String
    /// Broad field chosen by the user (for example "Nursing"), or nil.
    public let field: String?
    public let checkInRange: String
    public let averageSleep: Double
    public let averageEnergy: Double
    public let averageMood: Double
    public let downtimeRange: String

    /// Returns nil unless the week has enough check-ins to be meaningful.
    public static func build(checkIns: [CheckIn], today: DayKey, field: String?) -> AnonymousWeeklyInsight? {
        let week = checkIns.filter { (0..<7).contains(today.days(since: $0.day)) }
        guard week.count >= 4 else { return nil }

        var iso = Calendar(identifier: .iso8601)
        iso.timeZone = TimeZone(identifier: "UTC")!
        let parts = iso.dateComponents([.yearForWeekOfYear, .weekOfYear], from: today.date(in: iso))
        let label = String(format: "%04d-W%02d", parts.yearForWeekOfYear ?? today.year, parts.weekOfYear ?? 1)

        func roundedHalf(_ values: [Int]) -> Double {
            let mean = Double(values.reduce(0, +)) / Double(values.count)
            return (mean * 2).rounded() / 2
        }
        let downtime = week.filter(\.hadDowntime).count
        let trimmedField = field?.trimmingCharacters(in: .whitespacesAndNewlines)

        return AnonymousWeeklyInsight(
            week: label,
            field: (trimmedField?.isEmpty ?? true) ? nil : trimmedField,
            checkInRange: week.count <= 5 ? "4-5" : "6-7",
            averageSleep: roundedHalf(week.map(\.sleep)),
            averageEnergy: roundedHalf(week.map(\.energy)),
            averageMood: roundedHalf(week.map(\.mood)),
            downtimeRange: downtime <= 2 ? "0-2" : (downtime <= 5 ? "3-5" : "6-7")
        )
    }
}

/// Fields offered during setup. Broad on purpose so a choice can't single anyone out.
public enum ProfessionalField: String, CaseIterable, Sendable {
    case medicine = "Medicine"
    case nursing = "Nursing"
    case law = "Law"
    case firstResponse = "First response"
    case technology = "Technology"
    case other = "Other"
}
