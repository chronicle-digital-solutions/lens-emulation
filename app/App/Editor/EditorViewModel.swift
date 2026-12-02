import CoreGraphics
import CoreImage
import Foundation
import LensCore
import Observation

struct ExportedFile: Identifiable {
    let id = UUID()
    let url: URL
}

/// 编辑器状态与渲染调度。参数一变就取消旧渲染、短暂防抖后重新渲染预览。
@MainActor
@Observable
final class EditorViewModel {
    static let previewMaxPixelDimension = 1600

    let bundle: CaptureBundle
    private let env: AppEnvironment

    var lensParams = LensParameters() { didSet { scheduleRender() } }
    var filmParams = FilmParameters() { didSet { scheduleRender() } }

    private(set) var displayImage: CGImage?
    private(set) var originalImage: CGImage?
    private(set) var depthImage: CGImage?
    var showOriginal = false
    var showDepth = false

    private(set) var isLoading = true
    private(set) var isRendering = false
    private(set) var lastRenderMilliseconds: Int?
    private(set) var isExporting = false
    var exportedFile: ExportedFile?
    var errorMessage: String?

    @ObservationIgnored private var previewSource: CIImage?
    @ObservationIgnored private var fullSource: CIImage?
    @ObservationIgnored private var depth: (any DepthMap)?
    @ObservationIgnored private var renderTask: Task<Void, Never>?

    init(bundle: CaptureBundle, environment: AppEnvironment) {
        self.bundle = bundle
        self.env = environment
    }

    // MARK: - 派生信息

    var lenses: [LensDescriptor] { env.lensRenderer.availableLenses }
    var films: [FilmDescriptor] { env.filmRenderer.availableFilms }
    var selectedLens: LensDescriptor? { lenses.first { $0.id == lensParams.lens } }
    var apertureStops: [Double] { selectedLens?.apertureStops ?? [] }
    var isBypass: Bool { lensParams.lens == nil }

    var imageAspectRatio: CGFloat {
        let m = bundle.metadata
        guard m.pixelWidth > 0, m.pixelHeight > 0 else { return 4.0 / 3.0 }
        return CGFloat(m.pixelWidth) / CGFloat(m.pixelHeight)
    }

    var title: String {
        guard let lens = selectedLens else { return "BYPASS" }
        return "\(lens.id) · \(Format.aperture(lensParams.aperture))"
    }

    var nativeLensInfo: String {
        let m = bundle.metadata
        let focal = m.focalLength35mmEquivalent.map { "\(Int($0.rounded()))mm" } ?? String(format: "%.1fmm", m.focalLengthMM)
        return "原生 \(focal) · \(String(format: "f/%.2f", m.aperture))"
    }

    var focusPoint: CGPoint { lensParams.focusPoint ?? CGPoint(x: 0.5, y: 0.5) }

    /// 当前预览要显示的图
    var shownImage: CGImage? {
        if showDepth { return depthImage }
        if showOriginal { return originalImage }
        return displayImage ?? originalImage
    }

    // MARK: - 加载

    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let image = try await env.store.loadImage(for: bundle).originNormalized()
            fullSource = image
            let preview = image.scaledToFit(maxPixelDimension: Self.previewMaxPixelDimension)
            previewSource = preview
            originalImage = try await env.pipeline.displayImage(for: preview)

            var depthMap = try await env.store.loadDepth(for: bundle)
            if depthMap == nil {
                let estimated = try await env.depthEstimator.estimateDepth(
                    image: image,
                    focalLengthPixels: bundle.metadata.focalLengthPixels
                )
                try await env.store.saveDepth(estimated, for: bundle)
                depthMap = estimated
            }
            depth = depthMap
            if let depthMap {
                depthImage = DepthVisualizer.makeImage(from: depthMap)
            }

            if let saved = try await env.store.loadEditState(for: bundle) {
                lensParams = saved.lens
                filmParams = saved.film
            } else {
                resetFocus()
            }
            scheduleRender(immediately: true)
        } catch {
            errorMessage = "无法加载照片：\(error.localizedDescription)"
        }
    }

    // MARK: - 操作

    func setFocus(normalized point: CGPoint) {
        let clamped = CGPoint(x: min(max(point.x, 0), 1), y: min(max(point.y, 0), 1))
        var params = lensParams
        params.focusPoint = clamped
        if let d = depth?.depth(atNormalized: clamped) {
            params.focusDistanceMeters = Double(d)
        }
        lensParams = params
    }

    func resetFocus() {
        setFocus(normalized: CGPoint(x: 0.5, y: 0.5))
    }

    func selectLens(_ id: LensID?) {
        var params = lensParams
        params.lens = id
        if let lens = lenses.first(where: { $0.id == id }), !lens.apertureStops.contains(params.aperture) {
            let current = params.aperture
            params.aperture = lens.apertureStops.min(by: { abs($0 - current) < abs($1 - current) }) ?? current
        }
        lensParams = params
    }

    func selectAperture(_ aperture: Double) {
        lensParams.aperture = aperture
    }

    func selectFilm(_ id: FilmID?) {
        filmParams.film = id
    }

    func save() async {
        do {
            try await env.store.saveEditState(EditState(lens: lensParams, film: filmParams), for: bundle)
        } catch {
            errorMessage = "保存失败：\(error.localizedDescription)"
        }
    }

    func export() async {
        guard let source = fullSource, let depth, !isExporting else { return }
        isExporting = true
        defer { isExporting = false }
        do {
            let image = try await env.pipeline.render(
                image: source,
                depth: depth,
                metadata: bundle.metadata,
                lens: lensParams,
                film: filmParams,
                quality: .export
            )
            let name = "LENS_" + String(bundle.id.uuidString.prefix(8))
            let url = try await env.exporter.export(image, format: .heic10DisplayP3, suggestedName: name)
            exportedFile = ExportedFile(url: url)
        } catch {
            errorMessage = "导出失败：\(error.localizedDescription)"
        }
    }

    // MARK: - 渲染调度

    private func scheduleRender(immediately: Bool = false) {
        guard let source = previewSource, let depth else { return }
        renderTask?.cancel()

        let lens = lensParams
        let film = filmParams
        let metadata = bundle.metadata
        let pipeline = env.pipeline
        isRendering = true

        renderTask = Task { [weak self] in
            if !immediately {
                try? await Task.sleep(for: .milliseconds(40))
            }
            guard !Task.isCancelled else { return }
            let clock = ContinuousClock()
            let start = clock.now
            do {
                let image = try await pipeline.renderDisplayImage(
                    image: source,
                    depth: depth,
                    metadata: metadata,
                    lens: lens,
                    film: film,
                    quality: .preview(maxPixelDimension: Self.previewMaxPixelDimension)
                )
                guard !Task.isCancelled, let self else { return }
                let elapsed = start.duration(to: clock.now)
                self.displayImage = image
                self.lastRenderMilliseconds = Int(
                    Double(elapsed.components.seconds) * 1000 + Double(elapsed.components.attoseconds) / 1e15
                )
                self.isRendering = false
            } catch is CancellationError {
                // 被新的渲染取代
            } catch {
                guard !Task.isCancelled, let self else { return }
                self.errorMessage = "渲染失败：\(error.localizedDescription)"
                self.isRendering = false
            }
        }
    }
}
