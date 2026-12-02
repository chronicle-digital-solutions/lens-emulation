import CoreImage
import Foundation

/// 假胶片渲染：简单调色 + 高光光晕 + 噪声颗粒。只为 UI 反馈，不代表物理模型。
public final class MockFilmRenderer: FilmRenderer, @unchecked Sendable {
    public let availableFilms: [FilmDescriptor] = [
        FilmDescriptor(id: "F2", summary: "中性负片 200 型", iso: 200),
        FilmDescriptor(id: "F4", summary: "暖调人像 400 型", iso: 400),
        FilmDescriptor(id: "F8", summary: "高饱和反转片 100 型", iso: 100),
        FilmDescriptor(id: "F9", summary: "黑白 400 型", iso: 400),
    ]

    public init() {}

    public func render(_ image: CIImage, parameters: FilmParameters, quality: RenderQuality) async throws -> CIImage {
        guard let id = parameters.film else { return image }
        let extent = image.extent

        var look: CIImage
        switch id.rawValue {
        case "F4":
            look = image
                .applyingFilter("CITemperatureAndTint", parameters: [
                    "inputNeutral": CIVector(x: 6500, y: 0),
                    "inputTargetNeutral": CIVector(x: 7300, y: 8), // 调暖
                ])
                .applyingFilter("CIColorControls", parameters: [
                    kCIInputSaturationKey: 0.9,
                    kCIInputContrastKey: 0.95,
                    kCIInputBrightnessKey: 0.0,
                ])
        case "F8":
            look = image.applyingFilter("CIColorControls", parameters: [
                kCIInputSaturationKey: 1.35,
                kCIInputContrastKey: 1.12,
                kCIInputBrightnessKey: 0.0,
            ])
        case "F9":
            look = image.applyingFilter("CIColorControls", parameters: [
                kCIInputSaturationKey: 0.0,
                kCIInputContrastKey: 1.1,
                kCIInputBrightnessKey: 0.0,
            ])
        default:
            look = image.applyingFilter("CIColorControls", parameters: [
                kCIInputSaturationKey: 0.95,
                kCIInputContrastKey: 1.0,
                kCIInputBrightnessKey: 0.0,
            ])
        }
        look = look.cropped(to: extent)

        var result = look
        if parameters.strength < 1 {
            result = image
                .applyingFilter("CIDissolveTransition", parameters: [
                    kCIInputTargetImageKey: look,
                    kCIInputTimeKey: max(0, parameters.strength),
                ])
                .cropped(to: extent)
        }
        try Task.checkCancellation()

        // 光晕：取超过 1.0 的高光能量，大半径模糊后偏红橙叠加
        if parameters.halation > 0 {
            let k = CGFloat(parameters.halation) * 1.5
            let highlights = result
                .applyingFilter("CIColorMatrix", parameters: [
                    "inputBiasVector": CIVector(x: -1, y: -1, z: -1, w: 0),
                ])
                .applyingFilter("CIColorClamp", parameters: [
                    "inputMinComponents": CIVector(x: 0, y: 0, z: 0, w: 0),
                    "inputMaxComponents": CIVector(x: 50, y: 50, z: 50, w: 0),
                ])
            let halo = highlights
                .clampedToExtent()
                .applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: extent.width * 0.012])
                .cropped(to: extent)
                .applyingFilter("CIColorMatrix", parameters: [
                    "inputRVector": CIVector(x: 0.33 * k, y: 0.33 * k, z: 0.33 * k, w: 0),
                    "inputGVector": CIVector(x: 0.12 * k, y: 0.12 * k, z: 0.12 * k, w: 0),
                    "inputBVector": CIVector(x: 0.03 * k, y: 0.03 * k, z: 0.03 * k, w: 0),
                    "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 0),
                ])
            result = halo.applyingFilter("CIAdditionCompositing", parameters: [kCIInputBackgroundImageKey: result])
        }

        // 颗粒：单色噪声，按像素尺度
        if parameters.grain > 0, let noiseSource = CIFilter(name: "CIRandomGenerator")?.outputImage {
            let amp = CGFloat(parameters.grain) * 0.08
            let channel = CIVector(x: 0, y: amp, z: 0, w: 0)
            let noise = noiseSource
                .applyingFilter("CIColorMatrix", parameters: [
                    "inputRVector": channel,
                    "inputGVector": channel,
                    "inputBVector": channel,
                    "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 0),
                    "inputBiasVector": CIVector(x: -amp / 2, y: -amp / 2, z: -amp / 2, w: 0),
                ])
                .applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: 0.5])
                .cropped(to: extent)
            result = noise.applyingFilter("CIAdditionCompositing", parameters: [kCIInputBackgroundImageKey: result])
        }

        return result.cropped(to: extent)
    }
}
