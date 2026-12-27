import XCTest
@testable import DartsScore

final class DartboardGeometryTests: XCTestCase {
    func testInnerBullIsFifty() {
        XCTAssertEqual(DartboardGeometry.hit(normalizedX: 0, normalizedY: 0), .innerBull)
        XCTAssertEqual(DartboardGeometry.hit(normalizedX: 0, normalizedY: 0).points, 50)
    }

    func testOuterBullIsTwentyFive() {
        let hit = DartboardGeometry.hit(normalizedX: 0.06, normalizedY: 0)
        XCTAssertEqual(hit, .outerBull)
        XCTAssertEqual(hit.points, 25)
    }

    func testMissOutsideDoubleRing() {
        XCTAssertTrue(DartboardGeometry.hit(normalizedX: 0, normalizedY: -1.05).isMiss)
    }

    func testTopOfBoardIsTwenty() {
        XCTAssertEqual(DartboardGeometry.segment(normalizedX: 0, normalizedY: -0.8), 20)
        let tripleTwenty = DartboardGeometry.hit(normalizedX: 0, normalizedY: -0.605)
        XCTAssertEqual(tripleTwenty.shortLabel, "T20")
        XCTAssertEqual(tripleTwenty.points, 60)
    }

    func testRightOfBoardIsSix() {
        XCTAssertEqual(DartboardGeometry.segment(normalizedX: 0.8, normalizedY: 0), 6)
    }

    func testDoubleTwenty() {
        let hit = DartboardGeometry.hit(normalizedX: 0, normalizedY: -0.976)
        XCTAssertEqual(hit.shortLabel, "D20")
        XCTAssertTrue(hit.isDouble)
        XCTAssertEqual(hit.points, 40)
    }

    func testSingleTwentyBetweenBullAndTriple() {
        let hit = DartboardGeometry.hit(normalizedX: 0, normalizedY: -0.3)
        XCTAssertEqual(hit.shortLabel, "20")
        XCTAssertEqual(hit.points, 20)
    }
}
