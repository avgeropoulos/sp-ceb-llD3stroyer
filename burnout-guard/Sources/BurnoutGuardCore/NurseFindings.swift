import Foundation

// "Good news" and "hard truths" for the nurse app, bundled as Resources/nurse-findings.json.
// It is a copy of evidence/nurse-map/findings.json, built by tools/nurse_findings.py from the
// same model and studies as the burnout map; edit that script, not this file.

public struct NurseFinding: Decodable, Equatable, Hashable, Identifiable, Sendable {
    public struct Bar: Decodable, Equatable, Hashable, Sendable {
        public let label: String
        /// Share of nurses, 0 to 1.
        public let value: Double
    }

    public let id: String
    /// The big number on the card, for example "51%" or "+22% odds".
    public let figure: String
    public let headline: String
    public let detail: String
    /// Optional small chart: the groups being compared.
    public let compare: [Bar]?
    public let compareLabel: String?
    public let source: String
    public let url: String
}

public struct NurseFindings: Decodable, Equatable, Sendable {
    public let checkedOn: String
    public let good: [NurseFinding]
    public let hard: [NurseFinding]
    public let note: String

    public static func decode(_ data: Data) throws -> NurseFindings {
        try JSONDecoder().decode(NurseFindings.self, from: data)
    }

    /// The copy built into the app.
    public static let bundled: NurseFindings = {
        #if SWIFT_PACKAGE
        let bundle = Bundle.module
        #else
        let bundle = Bundle.main
        #endif
        guard let url = bundle.url(forResource: "nurse-findings", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let findings = try? NurseFindings.decode(data) else {
            fatalError("nurse-findings.json is missing from the app; run tools/nurse_findings.py")
        }
        return findings
    }()
}
