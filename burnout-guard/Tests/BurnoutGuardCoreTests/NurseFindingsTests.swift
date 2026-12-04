import XCTest
@testable import BurnoutGuardCore

final class NurseFindingsTests: XCTestCase {
    private var root: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    }

    func testBundledFindingsMatchEvidenceCopy() throws {
        let data = try Data(contentsOf: root.appendingPathComponent("evidence/nurse-map/findings.json"))
        XCTAssertEqual(NurseFindings.bundled, try NurseFindings.decode(data))
    }

    func testFindingsAreBalancedAndSourced() {
        let f = NurseFindings.bundled
        XCTAssertGreaterThanOrEqual(f.good.count, 5)
        XCTAssertGreaterThanOrEqual(f.hard.count, 5)
        let all = f.good + f.hard
        XCTAssertEqual(Set(all.map(\.id)).count, all.count)
        for item in all {
            XCTAssertFalse(item.figure.isEmpty)
            XCTAssertTrue(item.url.hasPrefix("https://"), item.id)
            XCTAssertFalse(item.detail.contains("\u{2014}"), "no em dashes: \(item.id)")
            for bar in item.compare ?? [] { XCTAssertTrue((0...1).contains(bar.value), item.id) }
        }
    }

    func testFindingsAgreeWithTheMapModel() {
        let model = NurseMapModel.bundled
        let y2021 = model.survey.prevalence.first { $0.year == 2021 }!
        let pandemic = NurseFindings.bundled.hard.first { $0.id == "pandemic" }!
        XCTAssertEqual(pandemic.figure, "\(Int((y2021.high * 100).rounded()))%")
        XCTAssertEqual(pandemic.compare?.last?.value ?? 0, y2021.high, accuracy: 1e-4)
    }
}
