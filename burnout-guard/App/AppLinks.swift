import Foundation

/// EDIT ME before submitting to the App Store: content/links.json must point at real pages.
enum AppLinks {
    // Terms, privacy and the team email come from the content file
    // (content/links.json), so they can be changed without an app update.
    static var terms: URL {
        URL(string: ContentLibrary.current.links.terms) ?? URL(string: "https://example.com/burnout-guard/terms")!
    }
    static var privacy: URL {
        URL(string: ContentLibrary.current.links.privacy) ?? URL(string: "https://example.com/burnout-guard/privacy")!
    }
    /// Where "Bring Burnout Guard to your team" emails go.
    static var teamsEmail: String { ContentLibrary.current.links.teamsEmail }
    /// Shiftbloom: what share cards and invites link to (content/nurse/links.json `share`),
    /// the website page when the content file has none (docs/SHIFTBLOOM-GROWTH.md part 5).
    static var share: String { ShiftbloomGrowth.shareLink(ContentLibrary.current.links) }

    /// Where opted-in anonymous weekly summaries are sent. While this is nil,
    /// nothing is ever uploaded, whatever the user's setting.
    static let insightsEndpoint: URL? = nil
}
