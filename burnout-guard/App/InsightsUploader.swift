import Foundation

/// Sends the opted-in anonymous weekly summary, at most once per week.
/// Inert until `AppLinks.insightsEndpoint` is set: with no endpoint, nothing
/// is ever transmitted. Callers must check the user's opt-in first.
enum InsightsUploader {
    private static let lastWeekKey = "lastSharedInsightWeek"

    /// Shiftbloom (the NURSE target): an empty function, so no network code for insights compiles into the
    /// nurse app at all (docs/SHIFTBLOOM-TRUST.md SB-03).
    static func sendIfNeeded(_ insight: AnonymousWeeklyInsight, defaults: UserDefaults = .standard) async {
        #if !NURSE
        guard let endpoint = AppLinks.insightsEndpoint,
              defaults.string(forKey: lastWeekKey) != insight.week,
              let body = try? JSONEncoder().encode(insight) else { return }

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = body

        // Ephemeral session: no cookies, no cache, nothing that could link weeks together.
        let session = URLSession(configuration: .ephemeral)
        guard let (_, response) = try? await session.data(for: request),
              let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { return }
        defaults.set(insight.week, forKey: lastWeekKey)
        #endif
    }
}
