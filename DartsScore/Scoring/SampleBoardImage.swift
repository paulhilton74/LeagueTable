import CoreGraphics
import Foundation

enum SampleBoardImage {
    static let sampleCalibration = BoardCalibration(
        center: CGPoint(x: 160, y: 170),
        radius: 130,
        rotationDegrees: 0
    )

    static var sampleTip: CGPoint {
        CGPoint(x: 160, y: 170 - 130 * 0.605)
    }

    static var sampleFlight: CGPoint {
        CGPoint(x: 160, y: sampleTip.y - 30)
    }

    static func emptySample() -> GrayImage {
        render(calibration: sampleCalibration, dartTip: nil, dartFlight: nil)
    }

    static func sampleWithDart() -> GrayImage {
        render(calibration: sampleCalibration, dartTip: sampleTip, dartFlight: sampleFlight)
    }

    static func render(calibration: BoardCalibration, dartTip: CGPoint?, dartFlight: CGPoint?) -> GrayImage {
        let width = Int(calibration.center.x + calibration.radius + 36)
        let height = Int(calibration.center.y + calibration.radius + 36)
        var pixels = [UInt8](repeating: 24, count: width * height)

        for y in 0..<height {
            for x in 0..<width {
                let dx = CGFloat(x) - calibration.center.x
                let dy = CGFloat(y) - calibration.center.y
                let radius = hypot(dx, dy)
                let normalized = radius / calibration.radius
                let index = y * width + x
                if normalized > 1.05 {
                    pixels[index] = 24
                } else if normalized > DartboardGeometry.doubleInnerRadius {
                    pixels[index] = 70
                } else if normalized > DartboardGeometry.tripleOuterRadius {
                    pixels[index] = 190
                } else if normalized > DartboardGeometry.tripleInnerRadius {
                    pixels[index] = 70
                } else if normalized > DartboardGeometry.outerBullRadius {
                    pixels[index] = 200
                } else if normalized > DartboardGeometry.innerBullRadius {
                    pixels[index] = 60
                } else {
                    pixels[index] = 40
                }
            }
        }

        if let dartTip, let dartFlight {
            drawDart(tip: dartTip, flight: dartFlight, width: width, height: height, pixels: &pixels)
        }

        return GrayImage(width: width, height: height, pixels: pixels)
    }

    private static func drawDart(tip: CGPoint, flight: CGPoint, width: Int, height: Int, pixels: inout [UInt8]) {
        let steps = max(Int(hypot(flight.x - tip.x, flight.y - tip.y) * 2), 1)
        for step in 0...steps {
            let t = CGFloat(step) / CGFloat(steps)
            let x = tip.x + (flight.x - tip.x) * t
            let y = tip.y + (flight.y - tip.y) * t
            let thickness: CGFloat = t < 0.2 ? 1.5 : 3.5
            let minX = max(Int(x - thickness), 0)
            let maxX = min(Int(x + thickness), width - 1)
            let minY = max(Int(y - thickness), 0)
            let maxY = min(Int(y + thickness), height - 1)
            for py in minY...maxY {
                for px in minX...maxX {
                    let distance = hypot(CGFloat(px) - x, CGFloat(py) - y)
                    if distance <= thickness {
                        pixels[py * width + px] = 8
                    }
                }
            }
        }
    }
}
