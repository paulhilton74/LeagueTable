import CoreGraphics
import XCTest
@testable import DartsScore

final class CameraScoringTests: XCTestCase {
    func testBullCentreScoresFifty() {
        let calibration = BoardCalibration(
            center: CGPoint(x: 200, y: 200),
            radius: 160,
            rotationDegrees: 0
        )
        let hit = calibration.hit(at: CGPoint(x: 200, y: 200))
        XCTAssertEqual(hit, .innerBull)
        XCTAssertEqual(hit.points, 50)
    }

    func testTopOfTheBoardScoresTwenty() {
        let calibration = BoardCalibration(
            center: CGPoint(x: 200, y: 200),
            radius: 160,
            rotationDegrees: 0
        )
        let tripleRadius = 160 * 0.605
        let hit = calibration.hit(at: CGPoint(x: 200, y: 200 - tripleRadius))
        XCTAssertEqual(hit.shortLabel, "T20")
        XCTAssertEqual(hit.points, 60)
    }

    func testRotatedBoardStillFindsTheTwenty() {
        let calibration = BoardCalibration(
            center: CGPoint(x: 200, y: 200),
            radius: 160,
            rotationDegrees: 90
        )
        // After a 90° clockwise turn, the 20 sits on the right of the image.
        let tripleRadius = 160 * 0.605
        let hit = calibration.hit(at: CGPoint(x: 200 + tripleRadius, y: 200))
        XCTAssertEqual(hit.shortLabel, "T20")
    }

    func testCalibrationFromBullEdgeAndTwenty() {
        let calibration = BoardCalibration.from(
            bull: CGPoint(x: 100, y: 120),
            outerEdge: CGPoint(x: 100, y: 120 - 80),
            twenty: CGPoint(x: 100, y: 120 - 50)
        )
        XCTAssertEqual(calibration.center, CGPoint(x: 100, y: 120))
        XCTAssertEqual(calibration.radius, 80, accuracy: 0.001)
        XCTAssertEqual(calibration.rotationDegrees, 0, accuracy: 0.5)
        XCTAssertEqual(calibration.hit(at: CGPoint(x: 100, y: 120)).points, 50)
    }

    func testDetectorFindsTheDartTipAndScoresTripleTwenty() {
        let calibration = BoardCalibration(
            center: CGPoint(x: 120, y: 120),
            radius: 100,
            rotationDegrees: 0
        )
        let tip = CGPoint(x: 120, y: 120 - 100 * 0.605)
        let flight = CGPoint(x: 120, y: tip.y - 28)
        let reference = SampleBoardImage.render(calibration: calibration, dartTip: nil, dartFlight: nil)
        let current = SampleBoardImage.render(calibration: calibration, dartTip: tip, dartFlight: flight)

        let detected = DartTipDetector.tip(reference: reference, current: current, calibration: calibration)
        XCTAssertNotNil(detected)
        let found = detected!
        XCTAssertEqual(found.x, tip.x, accuracy: 6)
        XCTAssertEqual(found.y, tip.y, accuracy: 6)

        let hit = calibration.hit(at: found)
        XCTAssertEqual(hit.shortLabel, "T20")
    }

    func testNoNewDartReturnsNoTip() {
        let calibration = BoardCalibration(
            center: CGPoint(x: 80, y: 80),
            radius: 60,
            rotationDegrees: 0
        )
        let board = SampleBoardImage.render(calibration: calibration, dartTip: nil, dartFlight: nil)
        XCTAssertNil(DartTipDetector.tip(reference: board, current: board, calibration: calibration))
    }
}
