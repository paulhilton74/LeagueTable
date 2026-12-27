import CoreGraphics
import Foundation

struct BoardCalibration: Equatable {
    var center: CGPoint
    var radius: CGFloat
    /// Clockwise rotation of the 20 away from straight up, in degrees.
    var rotationDegrees: Double

    static func from(bull: CGPoint, outerEdge: CGPoint, twenty: CGPoint) -> BoardCalibration {
        let radius = hypot(outerEdge.x - bull.x, outerEdge.y - bull.y)
        var degrees = atan2(twenty.x - bull.x, -(twenty.y - bull.y)) * 180 / .pi
        if degrees < 0 { degrees += 360 }
        return BoardCalibration(center: bull, radius: max(radius, 1), rotationDegrees: degrees)
    }

    func hit(at point: CGPoint) -> DartHit {
        let board = normalizedPoint(for: point)
        return DartboardGeometry.hit(normalizedX: board.x, normalizedY: board.y)
    }

    func normalizedPoint(for point: CGPoint) -> (x: Double, y: Double) {
        let dx = Double(point.x - center.x)
        let dy = Double(point.y - center.y)
        let theta = rotationDegrees * .pi / 180
        // Undo a clockwise board rotation. Image Y grows downward.
        let rx = dx * cos(theta) + dy * sin(theta)
        let ry = -dx * sin(theta) + dy * cos(theta)
        let scale = max(Double(radius), 1)
        return (rx / scale, ry / scale)
    }
}

struct GrayImage: Equatable {
    var width: Int
    var height: Int
    var pixels: [UInt8]

    func pixel(x: Int, y: Int) -> UInt8 {
        guard x >= 0, y >= 0, x < width, y < height else { return 0 }
        return pixels[y * width + x]
    }
}
