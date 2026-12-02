import CoreImage
import Foundation

/// 基于 Core Image 的默认导出实现。
public final class CoreImageExporter: ImageExporter, @unchecked Sendable {
    private let context: CIContext

    public init(context: CIContext = RenderContext.shared) {
        self.context = context
    }

    public func export(_ image: CIImage, format: ExportFormat, suggestedName: String) async throws -> URL {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("Exports", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent(suggestedName).appendingPathExtension(format.fileExtension)
        if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }

        let output = image.originNormalized()
        switch format {
        case .heic10DisplayP3:
            try context.writeHEIF10Representation(of: output, to: url, colorSpace: ColorSpaces.displayP3, options: [:])
        case .tiff16DisplayP3:
            try context.writeTIFFRepresentation(of: output, to: url, format: .RGBA16, colorSpace: ColorSpaces.displayP3, options: [:])
        }
        return url
    }
}
