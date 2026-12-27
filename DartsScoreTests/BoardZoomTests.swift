import CoreGraphics
import XCTest
@testable import DartsScore

final class BoardZoomTests: XCTestCase {
    func testCentreTapStaysOnTheBullWhenZoomed() {
        var zoom = BoardZoom()
        zoom.setScale(2.5, side: 300)
        let boardPoint = zoom.boardPoint(fromScreen: CGPoint(x: 150, y: 150), side: 300)
        XCTAssertEqual(boardPoint.x, 150, accuracy: 0.001)
        XCTAssertEqual(boardPoint.y, 150, accuracy: 0.001)
    }

    func testZoomedTapMapsBackToTheSameBoardPoint() {
        var zoom = BoardZoom()
        zoom.setScale(2, side: 300)
        zoom.setPan(CGSize(width: 20, height: -10), side: 300)

        // A board point 30pt above centre appears farther from centre after zoom and pan.
        let screen = CGPoint(x: 150 + 20, y: 150 - 60 - 10)
        let boardPoint = zoom.boardPoint(fromScreen: screen, side: 300)
        XCTAssertEqual(boardPoint.x, 150, accuracy: 0.001)
        XCTAssertEqual(boardPoint.y, 120, accuracy: 0.001)
    }

    func testZoomOutReturnsToTheFullBoard() {
        var zoom = BoardZoom()
        zoom.setScale(3, side: 300)
        zoom.setPan(CGSize(width: 40, height: 40), side: 300)
        zoom.setScale(1, side: 300)
        XCTAssertEqual(zoom.scale, 1)
        XCTAssertEqual(zoom.pan, .zero)
    }

    func testZoomedAndPannedDoubleTwentyMapsBackToTheRing() {
        var zoom = BoardZoom()
        zoom.setScale(2.5, side: 300)
        // Bring the top of the board back into view after zooming around the bull.
        zoom.setPan(CGSize(width: 0, height: 140), side: 300)

        let scoringRadius: CGFloat = 300 * 0.40
        let doubleTwenty = CGPoint(x: 150, y: 150 - 0.976 * scoringRadius)
        let screen = zoom.screenPoint(fromBoard: doubleTwenty, side: 300)
        let mapped = zoom.boardPoint(fromScreen: screen, side: 300)

        XCTAssertEqual(mapped.x, doubleTwenty.x, accuracy: 0.001)
        XCTAssertEqual(mapped.y, doubleTwenty.y, accuracy: 0.001)

        let dx = Double(mapped.x - 150) / Double(scoringRadius)
        let dy = Double(mapped.y - 150) / Double(scoringRadius)
        XCTAssertEqual(DartboardGeometry.hit(normalizedX: dx, normalizedY: dy).shortLabel, "D20")
    }

    func testPanCannotSlideTheBoardPastTheFrame() {
        var zoom = BoardZoom()
        zoom.setScale(2, side: 300)
        zoom.setPan(CGSize(width: 400, height: -400), side: 300)
        XCTAssertEqual(zoom.pan.width, 150, accuracy: 0.001)
        XCTAssertEqual(zoom.pan.height, -150, accuracy: 0.001)
    }
}
