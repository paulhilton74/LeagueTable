import XCTest
@testable import DartsScore

final class GameKindTests: XCTestCase {
    func testEveryGameHasClearInstructions() {
        for kind in GameKind.allCases {
            XCTAssertFalse(kind.title.isEmpty, kind.rawValue)
            XCTAssertFalse(kind.summary.isEmpty, kind.rawValue)
            XCTAssertGreaterThanOrEqual(kind.instructions.count, 4, kind.rawValue)
            for step in kind.instructions {
                XCTAssertFalse(step.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, kind.rawValue)
            }
        }
    }

    func testAroundTheClockInstructionsExplainTheOrderAndTheBull() {
        let text = GameKind.aroundTheClock.instructions.joined(separator: " ").lowercased()
        XCTAssertTrue(text.contains("1"))
        XCTAssertTrue(text.contains("20"))
        XCTAssertTrue(text.contains("bull"))
    }

    func testOldSettingsDecodeAs501() throws {
        let json = """
        {"startingScore":501,"doubleOut":true,"bestOf":3}
        """.data(using: .utf8)!
        let settings = try JSONDecoder().decode(GameSettings.self, from: json)
        XCTAssertEqual(settings.kind, .x01)
        XCTAssertEqual(settings.startingScore, 501)
        XCTAssertFalse(settings.practice)
    }
}
