import Foundation

/// 拍摄元数据，对应 Capture Bundle 中的 meta.json（DESIGN.md §4.1）。
public struct CaptureMetadata: Codable, Hashable, Sendable {
    public var schemaVersion: Int
    public var captureDate: Date
    /// 图像像素尺寸（方向已校正后的宽高）
    public var pixelWidth: Int
    public var pixelHeight: Int
    /// 原生镜头物理焦距（毫米）
    public var focalLengthMM: Double
    /// 原生镜头 35mm 等效焦距（毫米），距离映射需要
    public var focalLength35mmEquivalent: Double?
    /// 相机内参 fx（像素），深度模型使用
    public var focalLengthPixels: Double?
    /// 原生镜头 f 值
    public var aperture: Double
    /// 拍摄时的对焦距离（米），若系统可提供
    public var focusDistanceMeters: Double?
    public var exposureDurationSeconds: Double
    public var iso: Double

    public init(
        schemaVersion: Int = 1,
        captureDate: Date,
        pixelWidth: Int,
        pixelHeight: Int,
        focalLengthMM: Double,
        focalLength35mmEquivalent: Double?,
        focalLengthPixels: Double?,
        aperture: Double,
        focusDistanceMeters: Double?,
        exposureDurationSeconds: Double,
        iso: Double
    ) {
        self.schemaVersion = schemaVersion
        self.captureDate = captureDate
        self.pixelWidth = pixelWidth
        self.pixelHeight = pixelHeight
        self.focalLengthMM = focalLengthMM
        self.focalLength35mmEquivalent = focalLength35mmEquivalent
        self.focalLengthPixels = focalLengthPixels
        self.aperture = aperture
        self.focusDistanceMeters = focusDistanceMeters
        self.exposureDurationSeconds = exposureDurationSeconds
        self.iso = iso
    }
}

/// 一次拍摄。对应磁盘上的一个 `.lensbundle` 目录。
public struct CaptureBundle: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let url: URL
    public var metadata: CaptureMetadata

    public init(id: UUID, url: URL, metadata: CaptureMetadata) {
        self.id = id
        self.url = url
        self.metadata = metadata
    }
}
