import CoreGraphics
import CoreImage
import Foundation

/// 色彩空间约定（DESIGN.md §3.1）
public enum ColorSpaces {
    /// 内部工作空间：线性 Rec.2020，允许超出 [0,1]
    public static let workingLinear: CGColorSpace = CGColorSpace(name: CGColorSpace.extendedLinearITUR_2020)!
    /// 线性 sRGB 原色（Mock 场景使用）
    public static let linearSRGB: CGColorSpace = CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!
    /// 显示与导出
    public static let displayP3: CGColorSpace = CGColorSpace(name: CGColorSpace.displayP3)!
}

/// 全局共享的 CIContext：线性 Rec.2020 工作空间、half-float 中间格式。
public enum RenderContext {
    public static let shared: CIContext = CIContext(options: [
        .workingColorSpace: ColorSpaces.workingLinear,
        .workingFormat: NSNumber(value: CIFormat.RGBAh.rawValue),
        .cacheIntermediates: false,
    ])
}
