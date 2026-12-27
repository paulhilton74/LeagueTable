import CoreGraphics
import Foundation
import UIKit

enum GrayImageConversion {
    static func make(from image: CGImage, maxWidth: Int = 480) -> GrayImage? {
        let scale = min(1, CGFloat(maxWidth) / CGFloat(image.width))
        let width = max(Int(CGFloat(image.width) * scale), 1)
        let height = max(Int(CGFloat(image.height) * scale), 1)
        var pixels = [UInt8](repeating: 0, count: width * height)
        let colorSpace = CGColorSpaceCreateDeviceGray()
        guard let context = CGContext(
            data: &pixels,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.none.rawValue
        ) else { return nil }
        context.interpolationQuality = .medium
        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: 1, y: -1)
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        return GrayImage(width: width, height: height, pixels: pixels)
    }

    static func make(from image: UIImage, maxWidth: Int = 480) -> GrayImage? {
        guard let cgImage = image.cgImage else { return nil }
        return make(from: cgImage, maxWidth: maxWidth)
    }

    static func uiImage(from gray: GrayImage) -> UIImage? {
        let data = Data(gray.pixels)
        guard let provider = CGDataProvider(data: data as CFData),
              let cgImage = CGImage(
                width: gray.width,
                height: gray.height,
                bitsPerComponent: 8,
                bitsPerPixel: 8,
                bytesPerRow: gray.width,
                space: CGColorSpaceCreateDeviceGray(),
                bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.none.rawValue),
                provider: provider,
                decode: nil,
                shouldInterpolate: false,
                intent: .defaultIntent
              ) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}
