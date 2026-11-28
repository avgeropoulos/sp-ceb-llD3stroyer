import Foundation

/// EDIT ME before submitting to the App Store: these must point at real pages.
enum AppLinks {
    static let terms = URL(string: "https://example.com/burnout-guard/terms")!
    static let privacy = URL(string: "https://example.com/burnout-guard/privacy")!
    /// Where "Bring Burnout Guard to your team" emails go.
    static let teamsEmail = "teams@example.com"

    /// Where opted-in anonymous weekly summaries are sent. While this is nil,
    /// nothing is ever uploaded, whatever the user's setting.
    static let insightsEndpoint: URL? = nil
}
