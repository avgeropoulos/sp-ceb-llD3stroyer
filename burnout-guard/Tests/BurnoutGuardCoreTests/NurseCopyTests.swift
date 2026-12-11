import Foundation
import XCTest
@testable import BurnoutGuardCore

/// SB-01 (docs/SHIFTBLOOM-TRUST.md): every string the nurse app shows is US English, says "Shiftbloom" and has no
/// em dash. Reads the app's Swift sources as text (App/, Widget/, Sources/BurnoutGuardCore/), the built-in nurse
/// content and the store frame captions, pulls out the string literals and fails with the file and line of any
/// literal that says "Burnout Guard", has an em dash, a British spelling, or hard-codes "12:30" or "18:00"
/// (SB-06a: times follow the phone's clock format).
final class NurseCopyTests: XCTestCase {
    private var root: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    }

    /// Whole words, case-insensitive. "license" and "practice" are allowed.
    private let british = try! NSRegularExpression(
        pattern: "\\b(licenc\\w*|honour\\w*|colour\\w*|favourite\\w*|cancelled|cancelling|practis(e|ed|es|ing)|centre\\w*|"
            + "expiry|expiries|programme\\w*|whilst|towards|behaviour\\w*|organis(e|ed|es|ing|ation\\w*)|"
            + "recognis(e|ed|es|ing)|realis(e|ed|es|ing|ation)|labelled|judgement\\w*|catalogue\\w*|defence\\w*|"
            + "travell\\w*|counsell\\w*|modell\\w*|enrol|fulfil)\\b",
        options: [.caseInsensitive])

    /// A literal that only Burnout Guard shows, or that the nurse app never shows. Interpolations read as "…".
    /// Any new entry needs a reviewer's sign-off.
    private struct Allowed {
        let file: String
        let literal: String
    }

    private let generalOnlyLiterals: [Allowed] = [
        // The general app's name; Shiftbloom's comes from the other branch of AppInfo.name.
        Allowed(file: "AppInfo.swift", literal: "Burnout Guard"),
        // Burnout Guard's paywall terms (generalBody). Shiftbloom's terms come from PaywallCopy.terms.
        Allowed(file: "PaywallView.swift",
                literal: "Free for 7 days, then … …. Renews automatically until cancelled. Cancel any time in your Apple ID settings, at least 24 hours before the trial or period ends."),
        Allowed(file: "PaywallView.swift", literal: "Renews automatically until cancelled. Cancel any time in your Apple ID settings."),
        // The founder byline on Burnout Guard's onboarding story pages; the nurse onboarding skips them.
        Allowed(file: "OnboardingView.swift", literal: "— …"),
        // NEW, needs sign-off: Burnout Guard's "Our story" byline; Shiftbloom shows the byline without a dash.
        Allowed(file: "SettingsView.swift", literal: "\\u{2014} …"),
        // NEW, needs sign-off: Burnout Guard's lunch nudge. Shiftbloom's uses ReminderCopy with the phone's format.
        Allowed(file: "HomeView.swift", literal: "Remind me at 12:30"),
        Allowed(file: "HomeView.swift", literal: "Reminder set for 12:30."),
        Allowed(file: "HomeView.swift", literal: "Couldn't set a reminder. It may be past 12:30, or notifications are turned off."),
        // NEW, needs sign-off: the old spellings the one-time credential rename looks for; never shown.
        Allowed(file: "ShiftbloomTrust.swift", literal: "RN licence"),
        Allowed(file: "ShiftbloomTrust.swift", literal: "LPN/LVN licence")
    ]

    // MARK: - Checking one string

    /// The reason a string fails, or nil.
    private func problem(_ text: String, times: Bool = true) -> String? {
        if text.contains("Burnout Guard") { return "says Burnout Guard" }
        if text.contains("\u{2014}") || text.contains("\\u{2014}") { return "has an em dash" }
        let range = NSRange(text.startIndex..., in: text)
        if let m = british.firstMatch(in: text, range: range), let r = Range(m.range, in: text) {
            return "British spelling \"\(text[r])\""
        }
        if times && (text.contains("12:30") || text.contains("18:00")) { return "hard-codes a time" }
        return nil
    }

    // MARK: - Swift string literals

    /// The string literals on one line, outside `//` comments, with each interpolation read as "…".
    static func literals(_ line: String) -> [String] {
        let chars: [Character] = Array(line)
        var out: [String] = []
        var i = 0
        while i < chars.count {
            if chars[i] == "/", i + 1 < chars.count, chars[i + 1] == "/" { break }
            guard chars[i] == "\"" else { i += 1; continue }
            var j = i + 1
            var buf = ""
            while j < chars.count, chars[j] != "\"" {
                if chars[j] == "\\", j + 1 < chars.count {
                    if chars[j + 1] == "(" {
                        var depth = 1
                        var k = j + 2
                        while k < chars.count, depth > 0 {
                            if chars[k] == "(" { depth += 1 } else if chars[k] == ")" { depth -= 1 }
                            k += 1
                        }
                        buf += "…"
                        j = k
                        continue
                    }
                    buf.append(chars[j])
                    buf.append(chars[j + 1])
                    j += 2
                    continue
                }
                buf.append(chars[j])
                j += 1
            }
            out.append(buf)
            i = j + 1
        }
        return out
    }

    private func swiftFiles(in folder: String) -> [URL] {
        let base = root.appendingPathComponent(folder)
        guard let walker = FileManager.default.enumerator(at: base, includingPropertiesForKeys: nil) else { return [] }
        return walker.compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" }
            .sorted { $0.path < $1.path }
    }

    private func isAllowed(file: String, literal: String) -> Bool {
        generalOnlyLiterals.contains { $0.file == file && $0.literal == literal }
    }

    func testLiteralParser() {
        XCTAssertEqual(Self.literals(#"Text("Hello \(name), you")  // "Burnout Guard""#), ["Hello …, you"])
        XCTAssertEqual(Self.literals(#"f("a", "b \("c")")"#), ["a", "b …"])
        XCTAssertEqual(Self.literals(#"x = "say \"hi\"""#), [#"say \"hi\""#])
    }

    func testCheckerCatchesEachPattern() {
        XCTAssertNotNil(problem("My licence"))
        XCTAssertNotNil(problem("Renews until cancelled"))
        XCTAssertNotNil(problem("Burnout Guard is here"))
        XCTAssertNotNil(problem("A \u{2014} B"))
        XCTAssertNotNil(problem("Remind me at 12:30"))
        XCTAssertNotNil(problem("Walk towards it"))
        XCTAssertNil(problem("My license and certifications"))
        XCTAssertNil(problem("Practice 3 days a week"))
        XCTAssertNil(problem("A realistic plan"))
    }

    func testAppSourcesUseNurseCopy() throws {
        var failures: [String] = []
        var scanned = 0
        for folder in ["App", "Widget", "Sources/BurnoutGuardCore"] {
            for url in swiftFiles(in: folder) {
                let text = try String(contentsOf: url, encoding: .utf8)
                let name: String = url.lastPathComponent
                for (n, line) in text.components(separatedBy: "\n").enumerated() {
                    if line.trimmingCharacters(in: .whitespaces).hasPrefix("//") { continue }
                    for literal in Self.literals(line) {
                        scanned += 1
                        guard let reason = problem(literal), !isAllowed(file: name, literal: literal) else { continue }
                        failures.append("\(folder)/\(name):\(n + 1) \(reason): \(literal)")
                    }
                }
            }
        }
        XCTAssertGreaterThan(scanned, 1000)
        XCTAssertEqual(failures, [], failures.joined(separator: "\n"))
    }

    func testNurseContentUsesNurseCopy() throws {
        let url = root.appendingPathComponent("Sources/BurnoutGuardCore/Resources/content-nurse.json")
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        var texts: [(String, String)] = []
        func collect(_ x: Any?, _ path: String) {
            if let s = x as? String { texts.append((path, s)) }
            if let a = x as? [Any] { for (i, v) in a.enumerated() { collect(v, "\(path)[\(i)]") } }
            if let d = x as? [String: Any] { for (k, v) in d { collect(v, "\(path).\(k)") } }
        }
        // Articles, evidence wording, the founder story and the update message, as on Android.
        collect(object["articles"], "articles")
        for (i, e) in ((object["evidence"] as? [[String: Any]]) ?? []).enumerated() {
            collect(e["wording"], "evidence[\(i)].wording")
        }
        collect(object["founder"], "founder")
        collect(object["updateMessage"], "updateMessage")
        XCTAssertGreaterThan(texts.count, 50)
        let failures: [String] = texts.compactMap { path, s in problem(s, times: false).map { "\(path) \($0)" } }
        XCTAssertEqual(failures, [], failures.joined(separator: "\n"))
    }

    func testStoreFrameCaptions() throws {
        let url = root.appendingPathComponent("tools/make_store_frames.py")
        let text = try String(contentsOf: url, encoding: .utf8)
        let lines: [String] = text.components(separatedBy: "\n")
        let start = try XCTUnwrap(lines.firstIndex { $0.hasPrefix("FRAMES = [") })
        var failures: [String] = []
        var i = start + 1
        while i < lines.count, !lines[i].hasPrefix("]") {
            for literal in Self.literals(lines[i]) {
                if let reason = problem(literal, times: false) { failures.append("line \(i + 1) \(reason): \(literal)") }
            }
            i += 1
        }
        XCTAssertGreaterThan(i - start, 5)
        XCTAssertEqual(failures, [], failures.joined(separator: "\n"))
    }
}
