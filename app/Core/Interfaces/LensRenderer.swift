import CoreImage

public struct LensRenderInput {
    /// 线性场景参考图像，extent 原点 (0,0)。预览时已由管线缩放。
    public let image: CIImage
    /// 深度图，分辨率与 image 无关，渲染器负责重采样到 image 尺寸
    public let depth: any DepthMap
    public let metadata: CaptureMetadata
    public let parameters: LensParameters

    public init(image: CIImage, depth: any DepthMap, metadata: CaptureMetadata, parameters: LensParameters) {
        self.image = image
        self.depth = depth
        self.metadata = metadata
        self.parameters = parameters
    }
}

/// 镜头层渲染（DESIGN.md §4.3、§4.4）。实现：LensEngine 模块（Codex，Metal）。
///
/// 契约：
/// - 输出与输入同尺寸、同色彩空间（线性），**不得 clamp 高光**。
/// - `parameters.lens == nil`（BYPASS）时管线不会调用本方法。
/// - 应响应任务取消（`Task.checkCancellation()`），编辑器会频繁取消过期的预览渲染。
public protocol LensRenderer: AnyObject {
    var availableLenses: [LensDescriptor] { get }
    func render(_ input: LensRenderInput, quality: RenderQuality) async throws -> CIImage
}
