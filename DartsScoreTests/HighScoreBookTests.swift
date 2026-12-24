import XCTest
@testable import DartsScore

final class HighScoreBookTests: XCTestCase {
    func testFirstThreeDartScoreSetsTheRecordWithoutBreakingIt() {
        var book = HighScoreBook()
        XCTAssertFalse(book.consider(playerName: "Alice", visitTotal: 100))
        XCTAssertEqual(book.bestScore(for: "Alice"), 100)
    }

    func testHigherThreeDartScoreBreaksTheRecord() {
        var book = HighScoreBook()
        _ = book.consider(playerName: "Alice", visitTotal: 100)
        XCTAssertTrue(book.consider(playerName: "Alice", visitTotal: 140))
        XCTAssertEqual(book.bestScore(for: "Alice"), 140)
        XCTAssertFalse(book.consider(playerName: "Alice", visitTotal: 140))
        XCTAssertFalse(book.consider(playerName: "Alice", visitTotal: 85))
        XCTAssertEqual(book.bestScore(for: "Alice"), 140)
    }

    func testRenameKeepsTheBestScore() {
        var book = HighScoreBook()
        _ = book.consider(playerName: "Alice", visitTotal: 121)
        book.rename(from: "Alice", to: "Ali")
        XCTAssertNil(book.bestScore(for: "Alice"))
        XCTAssertEqual(book.bestScore(for: "Ali"), 121)
    }
}
