import LensCore
import SwiftUI

/// 图库：只列出 `.lensbundle` 照片（DESIGN.md §6）
struct GalleryView: View {
    let refreshToken: Int
    let onOpen: (CaptureBundle) -> Void
    let onCapture: () -> Void

    @Environment(AppEnvironment.self) private var env
    @State private var bundles: [CaptureBundle] = []
    @State private var isLoading = true
    @State private var errorMessage: String?

    private let columns = [GridItem(.adaptive(minimum: 110), spacing: 2)]

    var body: some View {
        ZStack(alignment: .bottom) {
            Theme.background.ignoresSafeArea()
            content
            ShutterButton(action: onCapture)
                .padding(.bottom, 28)
        }
        .navigationTitle("图库")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.background, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .task(id: refreshToken) { await reload() }
    }

    @ViewBuilder
    private var content: some View {
        if isLoading && bundles.isEmpty {
            ProgressView()
                .tint(Theme.textSecondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if let errorMessage {
            Text(errorMessage)
                .font(.system(size: 14))
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .padding(32)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if bundles.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: "camera.aperture")
                    .font(.system(size: 36))
                    .foregroundStyle(Theme.textTertiary)
                Text("还没有照片，点下方按钮拍一张")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.textSecondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 2) {
                    ForEach(bundles) { bundle in
                        Button {
                            onOpen(bundle)
                        } label: {
                            ThumbnailCell(bundle: bundle)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.bottom, 130)
            }
        }
    }

    private func reload() async {
        do {
            bundles = try await env.store.allBundles()
            errorMessage = nil
        } catch {
            errorMessage = "无法读取图库：\(error.localizedDescription)"
        }
        isLoading = false
    }
}

private struct ThumbnailCell: View {
    let bundle: CaptureBundle

    @Environment(AppEnvironment.self) private var env
    @State private var image: CGImage?

    var body: some View {
        Rectangle()
            .fill(Theme.surface)
            .aspectRatio(1, contentMode: .fit)
            .overlay {
                if let image {
                    Image(decorative: image, scale: 1)
                        .resizable()
                        .scaledToFill()
                }
            }
            .clipped()
            .contentShape(Rectangle())
            .task(id: bundle.id) {
                image = try? await env.store.thumbnail(for: bundle, maxPixelDimension: 400)
            }
    }
}
