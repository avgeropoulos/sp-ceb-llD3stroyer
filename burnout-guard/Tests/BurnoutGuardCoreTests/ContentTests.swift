import XCTest
@testable import BurnoutGuardCore

final class ContentTests: XCTestCase {
    private var fixtures: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("evidence/golden/content")
    }

    private func fixture(_ name: String) throws -> (Data, String) {
        let data = try Data(contentsOf: fixtures.appendingPathComponent("\(name).json"))
        let sig = try String(contentsOf: fixtures.appendingPathComponent("\(name).json.sig"), encoding: .utf8)
        return (data, sig)
    }

    private var testKey: String {
        (try? String(contentsOf: fixtures.appendingPathComponent("test-public-key.txt"), encoding: .utf8)) ?? ""
    }

    override func tearDown() {
        ContentLibrary.useBundled()
    }

    func testBuiltInContentLoadsAndIsUsable() {
        let pack = ContentLibrary.bundled
        XCTAssertTrue(pack.isUsable)
        XCTAssertEqual(pack.format, ContentConfig.supportedFormat)
        XCTAssertEqual(pack.articles.items.count, 8)
        XCTAssertEqual(pack.founder.story.count, 2)
        XCTAssertNotNil(pack.appVersions["ios"])
        XCTAssertEqual(EvidenceLibrary.entry("microbreaks-fatigue")?.effectHigh, 0.50)
        XCTAssertFalse(ContentConfig.publicKey.isEmpty)
    }

    func testUsingAPackChangesWhatTheAppShowsAndCanBeUndone() throws {
        let (data, _) = try fixture("valid-newer")
        let pack = try ContentPack.decode(data)
        ContentLibrary.use(pack)
        XCTAssertEqual(FounderProfile.name, "Dr. Updated Name")
        XCTAssertEqual(ArticleLibrary.all.first?.title, "Updated title from a content update")
        XCTAssertEqual(ArticleLibrary.all.first?.byline, "Dr. Updated Name, \(FounderProfile.credentials)")
        ContentLibrary.useBundled()
        XCTAssertEqual(FounderProfile.name, ContentLibrary.bundled.founder.name)
    }

    func testUnusablePacksAreRecognised() throws {
        XCTAssertFalse(try ContentPack.decode(fixture("missing-engine-entry").0).isUsable)
        XCTAssertFalse(try ContentPack.decode(fixture("future-format").0).isUsable)
        XCTAssertTrue(try ContentPack.decode(fixture("valid-newer").0).isUsable)
    }

    func testSignedUpdatesAreAcceptedOnlyWhenValidAndNewer() throws {
        let current = ContentLibrary.bundled.version
        let (good, goodSig) = try fixture("valid-newer")
        #if canImport(CryptoKit)
        XCTAssertNotNil(ContentUpdate.accept(good, signature: goodSig, currentVersion: current, publicKey: testKey))
        #else
        // Linux has no CryptoKit, so nothing is ever accepted there.
        XCTAssertNil(ContentUpdate.accept(good, signature: goodSig, currentVersion: current, publicKey: testKey))
        #endif
        // Same file, already have it.
        XCTAssertNil(ContentUpdate.accept(good, signature: goodSig, currentVersion: current + 1, publicKey: testKey))
        // Signed with the test key, so the app's real key must reject it.
        XCTAssertNil(ContentUpdate.accept(good, signature: goodSig, currentVersion: current))
        for name in ["tampered", "older", "missing-engine-entry", "future-format"] {
            let (data, sig) = try fixture(name)
            XCTAssertNil(ContentUpdate.accept(data, signature: sig, currentVersion: current, publicKey: testKey), name)
        }
        XCTAssertNil(ContentUpdate.accept(Data("not json".utf8), signature: "AAAA", currentVersion: 0, publicKey: testKey))
    }

    func testOlderContentWithoutSupportEmailStillLoads() throws {
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: fixture("valid-newer").0) as? [String: Any])
        var links = try XCTUnwrap(json["links"] as? [String: Any])
        XCTAssertNotNil(links.removeValue(forKey: "supportEmail"))
        json["links"] = links
        let pack = try ContentPack.decode(JSONSerialization.data(withJSONObject: json))
        XCTAssertNil(pack.links.supportEmail)
        XCTAssertTrue(pack.isUsable)
        XCTAssertNotNil(ContentLibrary.bundled.links.supportEmail)
    }

    func testVersionComparison() {
        XCTAssertTrue(ContentUpdate.isOlder("1.0", than: "1.1"))
        XCTAssertTrue(ContentUpdate.isOlder("1.9", than: "1.10"))
        XCTAssertTrue(ContentUpdate.isOlder("1", than: "1.0.1"))
        XCTAssertFalse(ContentUpdate.isOlder("1.0", than: "1.0.0"))
        XCTAssertFalse(ContentUpdate.isOlder("2.0", than: "1.9.9"))
    }
}
