import Foundation

/// EDIT ME: everything the app says about the physician founder lives here.
/// The text below is placeholder copy. Replace it with the founder's real
/// name, credentials and story before shipping, and have the founder approve
/// every article that carries their byline.
public enum FounderProfile {
    public static let name = "Dr. Founder Name"
    public static let credentials = "MD, Internal Medicine"

    public static var byline: String { "\(name), \(credentials)" }

    public struct StoryScreen: Sendable {
        public let title: String
        public let paragraphs: [String]
    }

    /// Shown as onboarding screens 2 and 3.
    public static let story: [StoryScreen] = [
        StoryScreen(
            title: "Built by a physician who has been there",
            paragraphs: [
                "I'm an internal medicine physician. For years I told patients to rest, while running on four hours of sleep and skipped lunches myself.",
                "I didn't notice how depleted I was until it had been building for months. Looking back, the signs were small and daily, and easy to explain away one at a time."
            ]
        ),
        StoryScreen(
            title: "Why Burnout Guard exists",
            paragraphs: [
                "I wanted something simple: a one-minute morning check-in that notices the slow drift I couldn't see in myself, and says so kindly.",
                "Burnout Guard doesn't diagnose or treat anything. It helps you see your own patterns and nudges you toward a pause before you need one badly."
            ]
        )
    ]
}
