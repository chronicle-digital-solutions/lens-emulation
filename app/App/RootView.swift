import LensCore
import SwiftUI

/// 根视图：图库为首页，拍摄与编辑器以全屏方式呈现。
struct RootView: View {
    @State private var editingBundle: CaptureBundle?
    @State private var showingCapture = false
    @State private var galleryRefreshToken = 0

    var body: some View {
        NavigationStack {
            GalleryView(
                refreshToken: galleryRefreshToken,
                onOpen: { editingBundle = $0 },
                onCapture: { showingCapture = true }
            )
        }
        .fullScreenCover(isPresented: $showingCapture) {
            CaptureView { bundle in
                showingCapture = false
                galleryRefreshToken += 1
                // 等拍摄页关闭动画结束再打开编辑器，避免两个全屏页冲突
                Task {
                    try? await Task.sleep(for: .milliseconds(400))
                    editingBundle = bundle
                }
            }
        }
        .fullScreenCover(item: $editingBundle, onDismiss: { galleryRefreshToken += 1 }) { bundle in
            EditorView(bundle: bundle)
        }
    }
}
