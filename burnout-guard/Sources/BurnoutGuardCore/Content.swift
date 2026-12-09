import Foundation
#if canImport(CryptoKit)
import CryptoKit
#endif

// Everything the app says that can change without an app update: research
// findings, articles, the founder's story, links and the newest app versions.
// The copy built into the app is Resources/content.json, written by
// tools/build_content.py. A newer copy can be downloaded; it is used only if its
// signature checks out against ContentConfig.publicKey (see ContentUpdate).

/// Where updates come from. EDIT ME if you host the content somewhere else.
public enum ContentConfig {
    /// The signed content file for this app. Its signature is at the same address plus ".sig".
    public static var url: URL {
        Edition.current == .nurse
            ? URL(string: "https://avgeropoulos.github.io/sp-ceb-llD3stroyer/content/nurse/v1/content.json")!
            : URL(string: "https://avgeropoulos.github.io/sp-ceb-llD3stroyer/content/v1/content.json")!
    }
    /// Public half of the signing key (P-256, DER, base64). The private half is
    /// the CONTENT_SIGNING_KEY secret used by the publishing workflow.
    public static let publicKey = "MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAE/Z8vomxx5l8ob9yHxbfvZHwdn9k0KhMlUbsGZHG9SRt9jMOE4tFx/gKg4K/VBetnZBEqlDh9FQCXZEawHCMWWw=="
    /// Content files with a different format number are ignored.
    public static let supportedFormat = 1
}

public enum EvidenceTopic: String, CaseIterable, Codable, Sendable {
    case definition, prevalence, shifts, sleep, breaks, recovery, helps, careers
}

public struct EvidenceEntry: Identifiable, Equatable, Codable, Sendable {
    public let id: String
    public let topic: EvidenceTopic
    public let fields: [String]
    public let tags: [String]
    public let wording: String
    public let figure: String
    public let studied: String
    public let design: String
    public let citation: String
    public let url: String
    public let source: String
    public let causal: Bool
    public let effect: Double?
    public let effectLow: Double?
    public let effectHigh: Double?

    enum CodingKeys: String, CodingKey {
        case id, topic, fields, tags, wording, figure, studied, design, citation, url, source, causal
        case effect = "d", effectLow = "dLow", effectHigh = "dHigh"
    }

    /// "Albulescu et al., 2022" style label for source lines.
    public var shortSource: String { EvidenceLibrary.shortSource(citation) }
}

/// A short, plain-language piece of general wellness education.
public struct Article: Identifiable, Equatable, Codable, Sendable {
    public let id: String
    public let title: String
    public let summary: String
    public let minutes: Int
    public let paragraphs: [String]

    public var byline: String { FounderProfile.byline }
}

public struct ContentPack: Equatable, Codable, Sendable {
    public struct Evidence: Equatable, Codable, Sendable {
        public let checkedOn: String
        public let entries: [EvidenceEntry]
    }
    public struct Articles: Equatable, Codable, Sendable {
        public let disclaimer: String
        public let items: [Article]
    }
    public struct Founder: Equatable, Codable, Sendable {
        public let name: String
        public let credentials: String
        public let story: [FounderProfile.StoryScreen]
    }
    public struct Links: Equatable, Codable, Sendable {
        public let terms: String
        public let privacy: String
        public let teamsEmail: String
        /// Added in content version 2026-11-29; older files fall back to teamsEmail.
        public let supportEmail: String?
        /// What share cards and invites link to (docs/SHIFTBLOOM-GROWTH.md), nurse content only.
        /// Added in content version 2026-12-09; older files have none and fall back to the website page.
        public let share: String?
    }
    public struct AppVersion: Equatable, Codable, Sendable {
        public let latest: String
        public let minimum: String
        public let storeUrl: String
    }

    public let format: Int
    /// "general" or "nurse"; older files have none and count as general.
    public let edition: String?
    public let version: Int
    public let evidence: Evidence
    public let articles: Articles
    public let founder: Founder
    public let links: Links
    public let appVersions: [String: AppVersion]
    public let updateMessage: String

    public static func decode(_ data: Data) throws -> ContentPack {
        try JSONDecoder().decode(ContentPack.self, from: data)
    }

    /// True when the app can safely use this content.
    public var isUsable: Bool {
        // A download must be for this app: never show nurse content in Burnout Guard, or the reverse.
        guard (edition ?? "general") == Edition.current.rawValue else { return false }
        guard format == ContentConfig.supportedFormat, !articles.items.isEmpty, founder.story.count == 2,
              links.terms.hasPrefix("https://"), links.privacy.hasPrefix("https://") else { return false }
        for id in ["microbreaks-fatigue", "breathwork-stress"] {
            guard let e = evidence.entries.first(where: { $0.id == id }),
                  let d = e.effect, let lo = e.effectLow, let hi = e.effectHigh,
                  0 < lo, lo < d, d < hi else { return false }
        }
        return Set(evidence.entries.map(\.id)).count == evidence.entries.count
    }
}

/// The content the app is using right now: a verified download, or the built-in copy.
public enum ContentLibrary {
    private static let lock = NSLock()
    private static var override: ContentPack?

    private static let generalPack = load("content")
    private static let nursePack = load("content-nurse")

    /// The copy built into this app (it depends on Edition.current).
    public static var bundled: ContentPack { Edition.current == .nurse ? nursePack : generalPack }

    private static func load(_ name: String) -> ContentPack {
        #if SWIFT_PACKAGE
        let bundle = Bundle.module
        #else
        let bundle = Bundle.main
        #endif
        guard let url = bundle.url(forResource: name, withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let pack = try? ContentPack.decode(data) else {
            fatalError("\(name).json is missing from the app; run tools/build_content.py")
        }
        return pack
    }

    public static var current: ContentPack {
        lock.lock(); defer { lock.unlock() }
        return override ?? bundled
    }

    /// Switches to a downloaded pack. Callers must have checked it with ContentUpdate.
    public static func use(_ pack: ContentPack) {
        lock.lock(); defer { lock.unlock() }
        override = pack
    }

    public static func useBundled() {
        lock.lock(); defer { lock.unlock() }
        override = nil
    }
}

public enum ContentSignature {
    /// Checks an ECDSA P-256 / SHA-256 signature (DER, base64) against a public key (DER, base64).
    public static func isValid(_ data: Data, signatureBase64: String, publicKeyBase64: String) -> Bool {
        #if canImport(CryptoKit)
        guard let keyData = Data(base64Encoded: publicKeyBase64.trimmingCharacters(in: .whitespacesAndNewlines)),
              let sigData = Data(base64Encoded: signatureBase64.trimmingCharacters(in: .whitespacesAndNewlines)),
              let key = try? P256.Signing.PublicKey(derRepresentation: keyData),
              let signature = try? P256.Signing.ECDSASignature(derRepresentation: sigData) else { return false }
        return key.isValidSignature(signature, for: data)
        #else
        return false
        #endif
    }
}

public enum ContentUpdate {
    /// Returns the pack if it is signed with the given key, readable, usable, and newer than
    /// currentVersion. Otherwise nil, and the app keeps what it has.
    public static func accept(_ data: Data, signature: String, currentVersion: Int,
                              publicKey: String = ContentConfig.publicKey) -> ContentPack? {
        guard ContentSignature.isValid(data, signatureBase64: signature, publicKeyBase64: publicKey),
              let pack = try? ContentPack.decode(data),
              pack.version > currentVersion,
              pack.isUsable else { return nil }
        return pack
    }

    /// Compares dotted versions such as "1.10" and "1.9" (missing parts count as 0).
    public static func isOlder(_ installed: String, than other: String) -> Bool {
        let a = installed.split(separator: ".").map { Int($0) ?? 0 }
        let b = other.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(a.count, b.count) {
            let x = i < a.count ? a[i] : 0
            let y = i < b.count ? b[i] : 0
            if x != y { return x < y }
        }
        return false
    }
}

public enum EvidenceLibrary {
    public static var checkedOn: String { ContentLibrary.current.evidence.checkedOn }
    public static var all: [EvidenceEntry] { ContentLibrary.current.evidence.entries }

    public static func entry(_ id: String) -> EvidenceEntry? { all.first { $0.id == id } }

    public static func tagged(_ tag: String) -> [EvidenceEntry] { all.filter { $0.tags.contains(tag) } }

    /// Entries for a professional field: those for that field first, then those for everyone.
    public static func forField(_ field: String?, tag: String) -> [EvidenceEntry] {
        let tagged = tagged(tag)
        let own = field.map { f in tagged.filter { $0.fields.contains(f) } } ?? []
        let general = tagged.filter { $0.fields.contains("all") && !own.contains($0) }
        return own + general
    }

    static func shortSource(_ citation: String) -> String {
        if citation.hasPrefix("World Health Organization") { return "World Health Organization, 2019" }
        if citation.hasPrefix("Pew Research Center") { return "Pew Research Center, 2023" }
        let first = citation.split(separator: " ").first.map(String.init) ?? citation
        let authors = citation.components(separatedBy: ". ").first ?? ""
        // The publication year: the one before a journal volume (";"), else before "." or "(",
        // else the first year. Titles can mention other years.
        let yearRange = citation.range(of: #"(19|20)\d\d(?=;)"#, options: .regularExpression)
            ?? citation.range(of: #"(19|20)\d\d(?=[.(])"#, options: .regularExpression)
            ?? citation.range(of: #"(19|20)\d\d"#, options: .regularExpression)
        let year = yearRange.map { String(citation[$0]) } ?? ""
        return authors.contains(",") ? "\(first) et al., \(year)" : "\(first), \(year)"
    }
}

public enum ArticleLibrary {
    public static var disclaimer: String { ContentLibrary.current.articles.disclaimer }
    public static var all: [Article] { ContentLibrary.current.articles.items }
}

/// The physician founder. Edit content/founder.json, not this file.
public enum FounderProfile {
    public struct StoryScreen: Equatable, Codable, Sendable {
        public let title: String
        public let paragraphs: [String]
    }

    public static var name: String { ContentLibrary.current.founder.name }
    public static var credentials: String { ContentLibrary.current.founder.credentials }
    public static var byline: String { "\(name), \(credentials)" }
    /// Shown as onboarding screens 2 and 3.
    public static var story: [StoryScreen] { ContentLibrary.current.founder.story }
}
