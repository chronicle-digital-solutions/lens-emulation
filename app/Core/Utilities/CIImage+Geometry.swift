import CoreImage

extension CIImage {
    /// 把 extent 原点移到 (0,0)
    public func originNormalized() -> CIImage {
        guard extent.origin != .zero, !extent.isInfinite else { return self }
        return transformed(by: CGAffineTransform(translationX: -extent.origin.x, y: -extent.origin.y))
    }

    /// 等比缩小到长边不超过 maxPixelDimension（不放大），结果 extent 为整数且原点 (0,0)
    public func scaledToFit(maxPixelDimension: Int) -> CIImage {
        let base = originNormalized()
        let longest = max(base.extent.width, base.extent.height)
        guard longest > CGFloat(maxPixelDimension), longest > 0 else { return base }
        let scale = CGFloat(maxPixelDimension) / longest
        let scaled = base
            .applyingFilter("CILanczosScaleTransform", parameters: [
                kCIInputScaleKey: scale,
                kCIInputAspectRatioKey: 1.0,
            ])
            .originNormalized()
        let size = CGSize(width: floor(scaled.extent.width), height: floor(scaled.extent.height))
        return scaled.cropped(to: CGRect(origin: .zero, size: size))
    }

    /// 线性插值拉伸到指定尺寸（用于把低分辨率深度/遮罩对齐到图像）
    public func resized(to size: CGSize) -> CIImage {
        let base = originNormalized()
        guard base.extent.width > 0, base.extent.height > 0 else { return base }
        let transform = CGAffineTransform(scaleX: size.width / base.extent.width, y: size.height / base.extent.height)
        return base.samplingLinear().transformed(by: transform)
    }
}
