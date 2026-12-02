import CoreImage

/// 胶片层渲染（DESIGN.md §4.5）。实现：FilmEngine 模块（Codex）。
///
/// 契约：
/// - 输入为镜头层输出（线性、未 clamp），输出仍为线性工作空间，显示变换由管线完成。
/// - 颗粒必须按输出分辨率缩放：同一参数在预览与导出中观感应一致。
/// - `parameters.film == nil` 时管线不会调用本方法。
/// - 应响应任务取消。
public protocol FilmRenderer: AnyObject {
    var availableFilms: [FilmDescriptor] { get }
    func render(_ image: CIImage, parameters: FilmParameters, quality: RenderQuality) async throws -> CIImage
}
