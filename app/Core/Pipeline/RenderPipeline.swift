import CoreGraphics
import CoreImage

public enum PipelineError: Error {
    case renderFailed
}

/// 渲染管线：镜头层 → 胶片层 → 显示变换（DESIGN.md §3）。顺序不可调换。
/// 由 App 层持有，Claude 维护。
public final class RenderPipeline: @unchecked Sendable {
    public let lensRenderer: any LensRenderer
    public let filmRenderer: any FilmRenderer
    public let context: CIContext

    public init(lensRenderer: any LensRenderer, filmRenderer: any FilmRenderer, context: CIContext = RenderContext.shared) {
        self.lensRenderer = lensRenderer
        self.filmRenderer = filmRenderer
        self.context = context
    }

    /// 输出线性工作空间图像（未做显示变换）
    public func render(
        image: CIImage,
        depth: any DepthMap,
        metadata: CaptureMetadata,
        lens: LensParameters,
        film: FilmParameters,
        quality: RenderQuality
    ) async throws -> CIImage {
        var working = image.originNormalized()
        if case let .preview(maxPixelDimension) = quality {
            working = working.scaledToFit(maxPixelDimension: maxPixelDimension)
        }

        if lens.lens != nil {
            let input = LensRenderInput(image: working, depth: depth, metadata: metadata, parameters: lens)
            working = try await lensRenderer.render(input, quality: quality)
        }
        try Task.checkCancellation()

        if film.film != nil, film.strength > 0 {
            working = try await filmRenderer.render(working, parameters: film, quality: quality)
        }
        try Task.checkCancellation()
        return working
    }

    /// 渲染并做显示变换，供编辑器预览
    public func renderDisplayImage(
        image: CIImage,
        depth: any DepthMap,
        metadata: CaptureMetadata,
        lens: LensParameters,
        film: FilmParameters,
        quality: RenderQuality
    ) async throws -> CGImage {
        let rendered = try await render(image: image, depth: depth, metadata: metadata, lens: lens, film: film, quality: quality)
        return try makeDisplayImage(rendered)
    }

    /// 不经过镜头和胶片层，仅做显示变换（例如原图对比）
    public func displayImage(for image: CIImage) async throws -> CGImage {
        try makeDisplayImage(image.originNormalized())
    }

    public func makeDisplayImage(_ image: CIImage) throws -> CGImage {
        guard let cgImage = context.createCGImage(image, from: image.extent, format: .RGBA8, colorSpace: ColorSpaces.displayP3) else {
            throw PipelineError.renderFailed
        }
        return cgImage
    }
}
