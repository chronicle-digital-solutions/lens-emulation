import CoreImage
import Foundation

/// 假深度估计：画面上远下近的渐变。只用于没有真值深度的照片。
public final class MockDepthEstimator: DepthEstimator, @unchecked Sendable {
    public let modelInfo = DepthModelInfo(name: "Mock", version: "0", license: .commercial)

    public init() {}

    public func estimateDepth(image: CIImage, focalLengthPixels: Double?) async throws -> any DepthMap {
        try await Task.sleep(for: .milliseconds(400))
        let extent = image.extent
        let aspect = extent.width > 0 ? extent.height / extent.width : 0.75
        let width = 192
        let height = max(1, Int((CGFloat(width) * aspect).rounded()))
        var values = [Float](repeating: 0, count: width * height)
        for y in 0..<height {
            let v = (Float(y) + 0.5) / Float(height)
            let depth = 0.8 + (1 - v) * 5.2
            for x in 0..<width {
                values[y * width + x] = depth
            }
        }
        return BufferDepthMap(buffer: FloatImageBuffer(width: width, height: height, values: values))
    }
}
