import CoreGraphics
import Foundation

enum DartboardGeometry {
    /// Official board proportions, using the outer double wire as radius 1.
    static let innerBullRadius = 6.35 / 170.0
    static let outerBullRadius = 15.9 / 170.0
    static let tripleInnerRadius = 99.0 / 170.0
    static let tripleOuterRadius = 107.0 / 170.0
    static let doubleInnerRadius = 162.0 / 170.0
    static let doubleOuterRadius = 1.0

    /// Clockwise from the top: 20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5
    static let segmentsClockwiseFromTop = [20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5]

    static let sectorAngle = 360.0 / 20.0

    /// Hit-test a point in board coordinates where the scoring area has radius 1 and +Y is down.
    static func hit(normalizedX x: Double, normalizedY y: Double) -> DartHit {
        let radius = hypot(x, y)
        if radius > doubleOuterRadius {
            return .miss()
        }
        if radius <= innerBullRadius {
            return .innerBull
        }
        if radius <= outerBullRadius {
            return .outerBull
        }

        let segment = segment(normalizedX: x, normalizedY: y)
        if radius >= tripleInnerRadius && radius <= tripleOuterRadius {
            return .triple(segment)
        }
        if radius >= doubleInnerRadius && radius <= doubleOuterRadius {
            return .double(segment)
        }
        return .single(segment)
    }

    static func segment(normalizedX x: Double, normalizedY y: Double) -> Int {
        // 0° is straight up; positive angles run clockwise to match the board.
        var degrees = atan2(x, -y) * 180.0 / .pi
        if degrees < 0 { degrees += 360.0 }
        let shifted = (degrees + sectorAngle / 2.0).truncatingRemainder(dividingBy: 360.0)
        let index = Int(shifted / sectorAngle) % segmentsClockwiseFromTop.count
        return segmentsClockwiseFromTop[index]
    }

    /// Unit direction of a segment centre, with +Y down.
    static func centreDirection(forSegment segment: Int) -> CGPoint {
        guard let index = segmentsClockwiseFromTop.firstIndex(of: segment) else {
            return .zero
        }
        let degrees = Double(index) * sectorAngle
        let radians = degrees * .pi / 180.0
        return CGPoint(x: sin(radians), y: -cos(radians))
    }
}
