import CoreGraphics
import Foundation
import LensCore

/// 深度可视化：按逆深度映射为灰度，近亮远暗。
enum DepthVisualizer {
    static func makeImage(from depth: any DepthMap, maxPixelDimension: Int = 512) -> CGImage? {
        let buffer = FloatImageBuffer(rendering: depth.image, maxPixelDimension: maxPixelDimension)
        let valid = buffer.values.filter { $0.isFinite && $0 > 0 }
        guard let near = valid.min(), let far = valid.max() else { return nil }
        let invNear = 1 / near
        let invFar = 1 / far
        let range = max(invNear - invFar, 1e-6)

        var pixels = [UInt8](repeating: 0, count: buffer.width * buffer.height)
        for i in pixels.indices {
            let d = buffer.values[i]
            guard d.isFinite, d > 0 else { continue }
            let t = (1 / d - invFar) / range
            pixels[i] = UInt8(max(0, min(255, (t * 255).rounded())))
        }

        guard let provider = CGDataProvider(data: Data(pixels) as CFData) else { return nil }
        return CGImage(
            width: buffer.width,
            height: buffer.height,
            bitsPerComponent: 8,
            bitsPerPixel: 8,
            bytesPerRow: buffer.width,
            space: CGColorSpaceCreateDeviceGray(),
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.none.rawValue),
            provider: provider,
            decode: nil,
            shouldInterpolate: true,
            intent: .defaultIntent
        )
    }
}
