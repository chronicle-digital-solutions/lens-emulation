import CoreGraphics
import CoreImage
import Foundation

/// CPU 端单通道浮点图像缓冲（行优先，第 0 行为图像顶部）。
/// 用于深度采样、Mock 渲染等。与 `CIImage(bitmapData:)` 及 `CIContext.render(toBitmap:)` 的行序一致。
public struct FloatImageBuffer: Sendable {
    public let width: Int
    public let height: Int
    public var values: [Float]

    public init(width: Int, height: Int, values: [Float]) {
        precondition(width > 0 && height > 0 && values.count == width * height, "FloatImageBuffer 尺寸与数据长度不符")
        self.width = width
        self.height = height
        self.values = values
    }

    /// 把单通道 CIImage（取 R 通道）渲染到 CPU，长边不超过 maxPixelDimension
    public init(rendering image: CIImage, maxPixelDimension: Int, context: CIContext = RenderContext.shared) {
        let scaled = image.scaledToFit(maxPixelDimension: maxPixelDimension)
        let w = max(1, Int(scaled.extent.width.rounded(.down)))
        let h = max(1, Int(scaled.extent.height.rounded(.down)))
        var values = [Float](repeating: 0, count: w * h)
        values.withUnsafeMutableBytes { raw in
            guard let base = raw.baseAddress else { return }
            context.render(
                scaled,
                toBitmap: base,
                rowBytes: w * MemoryLayout<Float>.size,
                bounds: CGRect(x: 0, y: 0, width: w, height: h),
                format: .Rf,
                colorSpace: nil
            )
        }
        self.init(width: w, height: h, values: values)
    }

    public subscript(x: Int, y: Int) -> Float {
        values[y * width + x]
    }

    /// UI 坐标（左上原点，0...1）处、半径 radius 像素窗口内有效值（有限且 > 0）的中值
    public func median(atNormalized point: CGPoint, radius: Int = 2) -> Float? {
        let cx = min(max(Int((point.x * CGFloat(width)).rounded(.down)), 0), width - 1)
        let cy = min(max(Int((point.y * CGFloat(height)).rounded(.down)), 0), height - 1)
        var samples: [Float] = []
        samples.reserveCapacity((2 * radius + 1) * (2 * radius + 1))
        for y in max(0, cy - radius)...min(height - 1, cy + radius) {
            for x in max(0, cx - radius)...min(width - 1, cx + radius) {
                let v = self[x, y]
                if v.isFinite && v > 0 { samples.append(v) }
            }
        }
        guard !samples.isEmpty else { return nil }
        samples.sort()
        return samples[samples.count / 2]
    }

    /// 生成单通道（.Rf）CIImage，不做色彩管理
    public func makeCIImage() -> CIImage {
        let data = values.withUnsafeBufferPointer { Data(buffer: $0) }
        return CIImage(
            bitmapData: data,
            bytesPerRow: width * MemoryLayout<Float>.size,
            size: CGSize(width: width, height: height),
            format: .Rf,
            colorSpace: nil
        )
    }
}

/// 以 `FloatImageBuffer` 为后端的通用深度图实现。
public final class BufferDepthMap: DepthMap, @unchecked Sendable {
    public let buffer: FloatImageBuffer
    public let image: CIImage
    public let uncertainty: CIImage?

    public init(buffer: FloatImageBuffer, uncertainty: CIImage? = nil) {
        self.buffer = buffer
        self.image = buffer.makeCIImage()
        self.uncertainty = uncertainty
    }

    public func depth(atNormalized point: CGPoint) -> Float? {
        buffer.median(atNormalized: point, radius: 2)
    }
}
