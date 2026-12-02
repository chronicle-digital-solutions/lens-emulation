import CoreGraphics
import Foundation

/// 距离映射模式（DESIGN.md §4.4）
public enum DistanceMapping: String, Codable, CaseIterable, Sendable {
    /// 等效放大率：虚拟相机后退到使主体放大率一致的位置（默认）
    case equivalentMagnification = "equivMag"
    /// 真实距离：虚拟相机在手机实际位置
    case realDistance = "realDist"
}

/// 渲染质量
public enum RenderQuality: Hashable, Sendable {
    /// 编辑器预览：输入已缩放到长边不超过该像素数
    case preview(maxPixelDimension: Int)
    /// 全分辨率导出
    case export
}

/// 镜头层参数
public struct LensParameters: Codable, Hashable, Sendable {
    /// nil 表示 BYPASS（不做镜头模拟）
    public var lens: LensID?
    /// f 值
    public var aperture: Double
    /// 对焦距离（米）
    public var focusDistanceMeters: Double
    /// UI 对焦点（左上原点，0...1），仅用于界面显示与恢复
    public var focusPoint: CGPoint?
    public var distanceMapping: DistanceMapping

    public init(
        lens: LensID? = "L50",
        aperture: Double = 2.0,
        focusDistanceMeters: Double = 1.0,
        focusPoint: CGPoint? = nil,
        distanceMapping: DistanceMapping = .equivalentMagnification
    ) {
        self.lens = lens
        self.aperture = aperture
        self.focusDistanceMeters = focusDistanceMeters
        self.focusPoint = focusPoint
        self.distanceMapping = distanceMapping
    }
}

/// 胶片层参数。强度类参数范围均为 0...1。
public struct FilmParameters: Codable, Hashable, Sendable {
    /// nil 表示不做胶片模拟
    public var film: FilmID?
    public var strength: Double
    public var grain: Double
    public var halation: Double

    public init(film: FilmID? = nil, strength: Double = 1.0, grain: Double = 0.3, halation: Double = 0.3) {
        self.film = film
        self.strength = strength
        self.grain = grain
        self.halation = halation
    }
}

/// 单张照片的编辑状态（非破坏式），存为 bundle 中的 edit.json。
public struct EditState: Codable, Hashable, Sendable {
    public var schemaVersion: Int
    public var lens: LensParameters
    public var film: FilmParameters

    public init(schemaVersion: Int = 1, lens: LensParameters, film: FilmParameters) {
        self.schemaVersion = schemaVersion
        self.lens = lens
        self.film = film
    }
}
