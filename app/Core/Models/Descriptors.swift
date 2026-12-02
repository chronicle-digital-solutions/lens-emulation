import Foundation

/// 可选镜头的描述，用于 UI 展示。
public struct LensDescriptor: Identifiable, Hashable, Sendable {
    public let id: LensID
    /// 通用描述，例如 "50mm 标准 · 双高斯型"。不得含品牌或型号名。
    public let summary: String
    /// 全画幅焦距（毫米）
    public let focalLengthMM: Double
    /// 可选光圈档位（f 值，升序）
    public let apertureStops: [Double]

    public init(id: LensID, summary: String, focalLengthMM: Double, apertureStops: [Double]) {
        self.id = id
        self.summary = summary
        self.focalLengthMM = focalLengthMM
        self.apertureStops = apertureStops.sorted()
    }

    public var maxAperture: Double { apertureStops.first ?? 1.4 }
}

/// 可选胶片的描述，用于 UI 展示。
public struct FilmDescriptor: Identifiable, Hashable, Sendable {
    public let id: FilmID
    /// 通用描述，例如 "暖调人像 400 型"。不得含品牌或型号名。
    public let summary: String
    public let iso: Int?

    public init(id: FilmID, summary: String, iso: Int?) {
        self.id = id
        self.summary = summary
        self.iso = iso
    }
}
