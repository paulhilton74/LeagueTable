import CoreGraphics
import Foundation

enum DartTipDetector {
    static func tip(reference: GrayImage, current: GrayImage, calibration: BoardCalibration) -> CGPoint? {
        guard reference.width == current.width,
              reference.height == current.height,
              reference.pixels.count == current.pixels.count else { return nil }

        let width = current.width
        let height = current.height
        var changed = [Bool](repeating: false, count: width * height)
        var changedCount = 0

        for y in 0..<height {
            for x in 0..<width {
                let index = y * width + x
                let delta = abs(Int(current.pixels[index]) - Int(reference.pixels[index]))
                guard delta >= 32 else { continue }
                let point = CGPoint(x: x, y: y)
                let distance = hypot(point.x - calibration.center.x, point.y - calibration.center.y)
                guard distance <= calibration.radius * 1.25 else { continue }
                changed[index] = true
                changedCount += 1
            }
        }

        guard changedCount >= 10 else { return nil }
        let blob = largestBlob(mask: changed, width: width, height: height)
        guard blob.count >= 10 else { return nil }
        return tipPoint(in: blob, calibration: calibration)
    }

    private static func largestBlob(mask: [Bool], width: Int, height: Int) -> [CGPoint] {
        var visited = [Bool](repeating: false, count: mask.count)
        var best: [CGPoint] = []

        for y in 0..<height {
            for x in 0..<width {
                let start = y * width + x
                guard mask[start], !visited[start] else { continue }
                var stack = [(x, y)]
                var blob: [CGPoint] = []
                visited[start] = true
                while let (cx, cy) = stack.popLast() {
                    blob.append(CGPoint(x: cx, y: cy))
                    for ny in (cy - 1)...(cy + 1) {
                        for nx in (cx - 1)...(cx + 1) {
                            guard nx >= 0, ny >= 0, nx < width, ny < height else { continue }
                            let index = ny * width + nx
                            guard mask[index], !visited[index] else { continue }
                            visited[index] = true
                            stack.append((nx, ny))
                        }
                    }
                }
                if blob.count > best.count {
                    best = blob
                }
            }
        }
        return best
    }

    private static func tipPoint(in blob: [CGPoint], calibration: BoardCalibration) -> CGPoint? {
        guard blob.count >= 2 else { return blob.first }

        let meanX = blob.reduce(0.0) { $0 + $1.x } / Double(blob.count)
        let meanY = blob.reduce(0.0) { $0 + $1.y } / Double(blob.count)
        var xx = 0.0
        var yy = 0.0
        var xy = 0.0
        for point in blob {
            let dx = point.x - meanX
            let dy = point.y - meanY
            xx += dx * dx
            yy += dy * dy
            xy += dx * dy
        }
        let angle = 0.5 * atan2(2 * xy, xx - yy)
        let axisX = cos(angle)
        let axisY = sin(angle)

        var minProjection = Double.greatestFiniteMagnitude
        var maxProjection = -Double.greatestFiniteMagnitude
        for point in blob {
            let projection = (point.x - meanX) * axisX + (point.y - meanY) * axisY
            minProjection = min(minProjection, projection)
            maxProjection = max(maxProjection, projection)
        }

        let endA = CGPoint(x: meanX + axisX * minProjection, y: meanY + axisY * minProjection)
        let endB = CGPoint(x: meanX + axisX * maxProjection, y: meanY + axisY * maxProjection)
        let distanceA = hypot(endA.x - calibration.center.x, endA.y - calibration.center.y)
        let distanceB = hypot(endB.x - calibration.center.x, endB.y - calibration.center.y)

        // Facing the board, the tip is the end nearer the board. The flight sits farther out.
        return distanceA <= distanceB ? endA : endB
    }
}
