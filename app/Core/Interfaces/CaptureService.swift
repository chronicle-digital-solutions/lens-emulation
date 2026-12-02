import UIKit

/// 拍摄服务（DESIGN.md §4.1）。实现：Capture 模块（Codex）。
///
/// 契约：
/// - `capturePhoto()` 拍摄线性 RAW，写入新的 Capture Bundle（含 meta.json），**不负责深度**。
///   深度由 App 层在拍摄后调用 `DepthEstimator` 生成并通过 `CaptureBundleStore.saveDepth` 存入。
/// - 返回的 bundle 必须已经能被 `CaptureBundleStore` 读取。
@MainActor
public protocol CaptureService: AnyObject {
    var isRunning: Bool { get }
    /// 请求相机权限，返回是否已授权
    func requestAuthorization() async -> Bool
    func start() async throws
    func stop()
    /// 取景预览视图。App 会把它嵌入 SwiftUI，实现方负责其内部布局。
    func makePreviewView() -> UIView
    func capturePhoto() async throws -> CaptureBundle
}
