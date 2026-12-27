import CoreGraphics
import Foundation

struct BoardZoom: Equatable {
    var scale: CGFloat = 1
    var pan: CGSize = .zero

    static let minimumScale: CGFloat = 1
    static let maximumScale: CGFloat = 4

    mutating func setScale(_ newScale: CGFloat, side: CGFloat) {
        scale = min(max(newScale, Self.minimumScale), Self.maximumScale)
        if scale <= Self.minimumScale + 0.01 {
            scale = Self.minimumScale
            pan = .zero
        } else {
            pan = clampedPan(pan, side: side)
        }
    }

    mutating func setPan(_ newPan: CGSize, side: CGFloat) {
        pan = clampedPan(newPan, side: side)
    }

    /// Converts a tap in the visible board frame back to the unzoomed board coordinates.
    func boardPoint(fromScreen point: CGPoint, side: CGFloat) -> CGPoint {
        let center = CGPoint(x: side / 2, y: side / 2)
        return CGPoint(
            x: center.x + (point.x - center.x - pan.width) / scale,
            y: center.y + (point.y - center.y - pan.height) / scale
        )
    }

    /// Places an unzoomed board point onto the visible, zoomed frame.
    func screenPoint(fromBoard point: CGPoint, side: CGFloat) -> CGPoint {
        let center = CGPoint(x: side / 2, y: side / 2)
        return CGPoint(
            x: center.x + (point.x - center.x) * scale + pan.width,
            y: center.y + (point.y - center.y) * scale + pan.height
        )
    }

    private func clampedPan(_ proposed: CGSize, side: CGFloat) -> CGSize {
        let limit = max(0, side * (scale - 1) / 2)
        return CGSize(
            width: min(max(proposed.width, -limit), limit),
            height: min(max(proposed.height, -limit), limit)
        )
    }
}
