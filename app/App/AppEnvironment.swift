import Foundation
import LensCore
import Observation

/// 依赖容器：App 只通过 LensCore 的接口访问各模块。
/// 底层模块完成后，新增 `makeLive()` 用真实实现替换对应的 Mock，UI 代码无需改动。
@MainActor
@Observable
final class AppEnvironment {
    let store: any CaptureBundleStore
    let capture: any CaptureService
    let depthEstimator: any DepthEstimator
    let lensRenderer: any LensRenderer
    let filmRenderer: any FilmRenderer
    let exporter: any ImageExporter
    let pipeline: RenderPipeline

    init(
        store: any CaptureBundleStore,
        capture: any CaptureService,
        depthEstimator: any DepthEstimator,
        lensRenderer: any LensRenderer,
        filmRenderer: any FilmRenderer,
        exporter: any ImageExporter
    ) {
        self.store = store
        self.capture = capture
        self.depthEstimator = depthEstimator
        self.lensRenderer = lensRenderer
        self.filmRenderer = filmRenderer
        self.exporter = exporter
        self.pipeline = RenderPipeline(lensRenderer: lensRenderer, filmRenderer: filmRenderer)
    }

    static func makeMock() -> AppEnvironment {
        let store = MockBundleStore()
        return AppEnvironment(
            store: store,
            capture: MockCaptureService(store: store),
            depthEstimator: MockDepthEstimator(),
            lensRenderer: MockLensRenderer(),
            filmRenderer: MockFilmRenderer(),
            exporter: CoreImageExporter()
        )
    }
}
