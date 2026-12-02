import CoreGraphics
import CoreImage
import Foundation

public enum MockError: Error {
    case notFound
    case renderFailed
}

/// 内存中的 Capture Bundle 存储。首次读取时生成若干合成场景。
/// 第一张不带深度，用来走"拍摄后估计深度"的流程。
public final class MockBundleStore: CaptureBundleStore, @unchecked Sendable {
    private struct Entry {
        var bundle: CaptureBundle
        var image: CIImage
        var depth: (any DepthMap)?
        var edit: EditState?
    }

    private let lock = NSLock()
    private var entries: [UUID: Entry] = [:]
    private var order: [UUID] = []
    private var seeded = false
    private let seedCount: Int
    private let context: CIContext

    public init(seedCount: Int = 3, context: CIContext = RenderContext.shared) {
        self.seedCount = seedCount
        self.context = context
    }

    @discardableResult
    func add(_ scene: MockScene, includeDepth: Bool = true) -> CaptureBundle {
        let id = UUID()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(id.uuidString).lensbundle")
        let bundle = CaptureBundle(id: id, url: url, metadata: scene.metadata)
        let entry = Entry(
            bundle: bundle,
            image: scene.image,
            depth: includeDepth ? BufferDepthMap(buffer: scene.depth) : nil,
            edit: nil
        )
        lock.withLock {
            entries[id] = entry
            order.insert(id, at: 0)
        }
        return bundle
    }

    private func seedIfNeeded() async {
        let needsSeed = lock.withLock { () -> Bool in
            if seeded { return false }
            seeded = true
            return true
        }
        guard needsSeed else { return }
        let count = seedCount
        let scenes = await Task.detached(priority: .userInitiated) {
            (0..<count).map { MockSceneFactory.make(variant: $0) }
        }.value
        // 倒序插入，使 variant 0 显示在最前
        for (index, scene) in scenes.enumerated().reversed() {
            add(scene, includeDepth: index != 0)
        }
    }

    private func entry(for bundle: CaptureBundle) throws -> Entry {
        guard let entry = lock.withLock({ entries[bundle.id] }) else { throw MockError.notFound }
        return entry
    }

    public func allBundles() async throws -> [CaptureBundle] {
        await seedIfNeeded()
        return lock.withLock { order.compactMap { entries[$0]?.bundle } }
    }

    public func loadImage(for bundle: CaptureBundle) async throws -> CIImage {
        try entry(for: bundle).image
    }

    public func loadDepth(for bundle: CaptureBundle) async throws -> (any DepthMap)? {
        try entry(for: bundle).depth
    }

    public func saveDepth(_ depth: any DepthMap, for bundle: CaptureBundle) async throws {
        try lock.withLock {
            guard entries[bundle.id] != nil else { throw MockError.notFound }
            entries[bundle.id]?.depth = depth
        }
    }

    public func loadEditState(for bundle: CaptureBundle) async throws -> EditState? {
        try entry(for: bundle).edit
    }

    public func saveEditState(_ state: EditState, for bundle: CaptureBundle) async throws {
        try lock.withLock {
            guard entries[bundle.id] != nil else { throw MockError.notFound }
            entries[bundle.id]?.edit = state
        }
    }

    public func thumbnail(for bundle: CaptureBundle, maxPixelDimension: Int) async throws -> CGImage {
        let image = try entry(for: bundle).image.scaledToFit(maxPixelDimension: maxPixelDimension)
        guard let cgImage = context.createCGImage(image, from: image.extent, format: .RGBA8, colorSpace: ColorSpaces.displayP3) else {
            throw MockError.renderFailed
        }
        return cgImage
    }

    public func delete(_ bundle: CaptureBundle) async throws {
        lock.withLock {
            entries[bundle.id] = nil
            order.removeAll { $0 == bundle.id }
        }
    }
}
