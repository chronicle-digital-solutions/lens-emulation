import CoreImage
import Foundation

/// 假镜头渲染：按薄透镜弥散圆大小做可变高斯模糊 + 简单暗角。
/// 只为让 UI 能看到合理的反馈，不代表真实光学（无 PSF 形状、无遮挡处理、Real Dist 未裁切视角）。
public final class MockLensRenderer: LensRenderer, @unchecked Sendable {
    public let availableLenses: [LensDescriptor] = [
        LensDescriptor(id: "L35", summary: "35mm 广角 · 非球面型", focalLengthMM: 35, apertureStops: [1.4, 2, 2.8, 4, 5.6, 8, 11, 16]),
        LensDescriptor(id: "L50", summary: "50mm 标准 · 双高斯型", focalLengthMM: 50, apertureStops: [1.4, 2, 2.8, 4, 5.6, 8, 11, 16]),
        LensDescriptor(id: "L85", summary: "85mm 人像 · 双高斯型", focalLengthMM: 85, apertureStops: [1.4, 2, 2.8, 4, 5.6, 8, 11, 16]),
    ]

    private let context: CIContext

    public init(context: CIContext = RenderContext.shared) {
        self.context = context
    }

    public func render(_ input: LensRenderInput, quality: RenderQuality) async throws -> CIImage {
        guard let id = input.parameters.lens, let lens = availableLenses.first(where: { $0.id == id }) else {
            return input.image
        }
        let image = input.image
        let width = Double(image.extent.width)
        guard width > 0 else { return image }

        let depth = FloatImageBuffer(rendering: input.depth.image, maxPixelDimension: 256, context: context)
        try Task.checkCancellation()

        let params = input.parameters
        let f = lens.focalLengthMM
        let n = max(params.aperture, 0.7)
        let nativeEquivalent = input.metadata.focalLength35mmEquivalent ?? 24
        let s = max(params.focusDistanceMeters, 0.05) * 1000 // mm
        // 等效放大率：虚拟相机后退，使主体放大率与原片一致
        let shift = params.distanceMapping == .equivalentMagnification ? s * (f / nativeEquivalent - 1) : 0
        let virtualFocus = s + shift
        let cocScale = (f * f) / (n * max(virtualFocus - f, 1)) // mm
        let pixelsPerMM = width / 36.0
        let maxRadius = max(1.0, width * 0.04)

        var mask = [Float](repeating: 0, count: depth.values.count)
        for i in 0..<depth.values.count {
            let d = Double(depth.values[i])
            guard d.isFinite, d > 0 else { continue }
            let virtualDepth = d * 1000 + shift
            let coc = cocScale * abs(virtualDepth - virtualFocus) / virtualDepth // 传感器上弥散圆直径（mm）
            let radius = coc * pixelsPerMM / 2
            mask[i] = Float(min(radius / maxRadius, 1))
        }
        try Task.checkCancellation()

        let gray = CIVector(x: 1, y: 0, z: 0, w: 0)
        let maskImage = FloatImageBuffer(width: depth.width, height: depth.height, values: mask)
            .makeCIImage()
            .resized(to: image.extent.size)
            .applyingFilter("CIColorMatrix", parameters: [
                "inputRVector": gray,
                "inputGVector": gray,
                "inputBVector": gray,
                "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 0),
                "inputBiasVector": CIVector(x: 0, y: 0, z: 0, w: 1),
            ])

        let blurred = image.clampedToExtent()
            .applyingFilter("CIMaskedVariableBlur", parameters: [
                "inputMask": maskImage.clampedToExtent(),
                kCIInputRadiusKey: maxRadius,
            ])
            .cropped(to: image.extent)

        // 大光圈暗角更明显
        let vignette = max(0, 1.2 - log2(n) * 0.35)
        return blurred
            .applyingFilter("CIVignette", parameters: [
                kCIInputIntensityKey: vignette,
                kCIInputRadiusKey: 1.6,
            ])
            .cropped(to: image.extent)
    }
}
