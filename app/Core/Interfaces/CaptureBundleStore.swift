import CoreGraphics
import CoreImage

/// Capture Bundle 的读写（DESIGN.md §4.1）。实现：Capture 模块（Codex）。
///
/// 契约：
/// - `loadImage` 返回**线性、未 clamp** 的场景参考图像（DESIGN.md §3.1），extent 原点为 (0,0)，方向已校正。
/// - 所有方法可在任意线程调用。
public protocol CaptureBundleStore: AnyObject {
    /// 全部照片，最新的在前
    func allBundles() async throws -> [CaptureBundle]
    func loadImage(for bundle: CaptureBundle) async throws -> CIImage
    /// 尚未生成深度时返回 nil
    func loadDepth(for bundle: CaptureBundle) async throws -> (any DepthMap)?
    func saveDepth(_ depth: any DepthMap, for bundle: CaptureBundle) async throws
    /// 尚未编辑过时返回 nil
    func loadEditState(for bundle: CaptureBundle) async throws -> EditState?
    func saveEditState(_ state: EditState, for bundle: CaptureBundle) async throws
    /// 已做显示变换（Display P3，8-bit）的缩略图
    func thumbnail(for bundle: CaptureBundle, maxPixelDimension: Int) async throws -> CGImage
    func delete(_ bundle: CaptureBundle) async throws
}
