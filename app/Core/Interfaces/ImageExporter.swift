import CoreImage
import Foundation

public enum ExportFormat: CaseIterable, Sendable {
    /// 10-bit HEIC，Display P3（默认）
    case heic10DisplayP3
    /// 16-bit TIFF，Display P3（专业导出）
    case tiff16DisplayP3

    public var fileExtension: String {
        switch self {
        case .heic10DisplayP3: return "heic"
        case .tiff16DisplayP3: return "tiff"
        }
    }
}

/// 导出（DESIGN.md §3 Output）。默认实现：`CoreImageExporter`。
public protocol ImageExporter: AnyObject {
    /// 把线性工作空间图像做显示变换并写入临时文件，返回文件地址
    func export(_ image: CIImage, format: ExportFormat, suggestedName: String) async throws -> URL
}
