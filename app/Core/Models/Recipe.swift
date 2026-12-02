import Foundation

/// 配方 = 镜头 + 胶片 + 参数，可复用到任意照片（DESIGN.md §5）。
/// 不含对焦距离：对焦属于单张照片。
public struct Recipe: Codable, Hashable, Sendable {
    public struct FilmParams: Codable, Hashable, Sendable {
        public var strength: Double
        public var grain: Double
        public var halation: Double

        public init(strength: Double, grain: Double, halation: Double) {
            self.strength = strength
            self.grain = grain
            self.halation = halation
        }
    }

    public var version: Int
    public var name: String
    public var lens: LensID?
    public var film: FilmID?
    public var aperture: Double
    public var distanceMapping: DistanceMapping
    public var filmParams: FilmParams

    enum CodingKeys: String, CodingKey {
        case version, name, lens, film, aperture, distanceMapping
        case filmParams = "film_params"
    }

    public init(
        version: Int = 1,
        name: String,
        lens: LensID?,
        film: FilmID?,
        aperture: Double,
        distanceMapping: DistanceMapping,
        filmParams: FilmParams
    ) {
        self.version = version
        self.name = name
        self.lens = lens
        self.film = film
        self.aperture = aperture
        self.distanceMapping = distanceMapping
        self.filmParams = filmParams
    }

    /// 从当前编辑参数生成配方
    public init(name: String, lens: LensParameters, film: FilmParameters) {
        self.init(
            name: name,
            lens: lens.lens,
            film: film.film,
            aperture: lens.aperture,
            distanceMapping: lens.distanceMapping,
            filmParams: FilmParams(strength: film.strength, grain: film.grain, halation: film.halation)
        )
    }

    /// 把配方应用到一张照片的参数上，保留该照片的对焦
    public func applied(to lens: LensParameters, film: FilmParameters) -> (lens: LensParameters, film: FilmParameters) {
        var l = lens
        l.lens = self.lens
        l.aperture = aperture
        l.distanceMapping = distanceMapping
        var f = film
        f.film = self.film
        f.strength = filmParams.strength
        f.grain = filmParams.grain
        f.halation = filmParams.halation
        return (l, f)
    }

    /// 显示用名称，例如 "L50 · F4 · f/2.0"
    public var code: String {
        var parts: [String] = [lens?.rawValue ?? "BYPASS"]
        if let film { parts.append(film.rawValue) }
        parts.append(String(format: "f/%.1f", aperture))
        return parts.joined(separator: " · ")
    }
}
