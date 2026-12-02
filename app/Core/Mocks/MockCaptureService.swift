import UIKit

/// 假相机：预览为渐变画面，拍摄时生成一个新的合成场景写入 MockBundleStore（带真值深度）。
@MainActor
public final class MockCaptureService: CaptureService {
    public private(set) var isRunning = false
    private let store: MockBundleStore
    private var counter = 3

    public init(store: MockBundleStore) {
        self.store = store
    }

    public func requestAuthorization() async -> Bool { true }

    public func start() async throws { isRunning = true }

    public func stop() { isRunning = false }

    public func makePreviewView() -> UIView { MockPreviewView() }

    public func capturePhoto() async throws -> CaptureBundle {
        try await Task.sleep(for: .milliseconds(250))
        counter += 1
        let variant = counter
        let scene = await Task.detached(priority: .userInitiated) {
            MockSceneFactory.make(variant: variant)
        }.value
        return store.add(scene)
    }
}

private final class MockPreviewView: UIView {
    private let gradient = CAGradientLayer()
    private let label = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        gradient.colors = [
            UIColor(red: 0.10, green: 0.11, blue: 0.14, alpha: 1).cgColor,
            UIColor(red: 0.28, green: 0.18, blue: 0.10, alpha: 1).cgColor,
        ]
        gradient.startPoint = CGPoint(x: 0, y: 0)
        gradient.endPoint = CGPoint(x: 1, y: 1)
        layer.addSublayer(gradient)

        label.text = "MOCK CAMERA"
        label.font = .monospacedSystemFont(ofSize: 13, weight: .medium)
        label.textColor = UIColor.white.withAlphaComponent(0.5)
        label.textAlignment = .center
        addSubview(label)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradient.frame = bounds
        label.frame = bounds
    }
}
