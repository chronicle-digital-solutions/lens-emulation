import CoreGraphics
import CoreImage

/// 逐像素米制深度图。
public protocol DepthMap: AnyObject {
    /// 单通道深度（R 通道，单位：米，Float16/Float32）。
    /// 覆盖与原图相同的画面范围，extent 原点为 (0,0)；分辨率可以低于原图，使用方负责重采样。
    var image: CIImage { get }
    /// 单通道不确定度（越大越不可信），可选
    var uncertainty: CIImage? { get }
    /// UI 坐标（左上原点，0...1）处的深度（米），用于点按对焦。
    /// 会在主线程同步调用，实现必须很快（预先缓存 CPU 端缓冲）；应取小窗口中值以抗噪。
    func depth(atNormalized point: CGPoint) -> Float?
}

public enum ModelLicense: Sendable {
    case commercial
    case nonCommercial
}

public struct DepthModelInfo: Sendable {
    public let name: String
    public let version: String
    public let license: ModelLicense

    public init(name: String, version: String, license: ModelLicense) {
        self.name = name
        self.version = version
        self.license = license
    }

    /// 非商用许可的模型不得进入产品版（DESIGN.md §4.2）
    public var isAllowedInProduct: Bool { license == .commercial }
}

/// 单目深度估计（DESIGN.md §4.2）。实现：Depth 模块（Codex）。
///
/// 契约：
/// - 输入为线性场景参考图像（`CaptureBundleStore.loadImage` 的输出）。
/// - 输出米制深度；实现自行处理模型输入的缩放与色彩转换。
/// - 其他模块只能依赖本协议，不得依赖具体模型。
public protocol DepthEstimator: AnyObject {
    var modelInfo: DepthModelInfo { get }
    /// - Parameter focalLengthPixels: 相机内参 fx（像素），可用时应传给模型以减小尺度误差
    func estimateDepth(image: CIImage, focalLengthPixels: Double?) async throws -> any DepthMap
}
