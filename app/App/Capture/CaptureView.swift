import LensCore
import SwiftUI
import UIKit

/// 拍摄页。Phase 0 取景不做实时模拟。
struct CaptureView: View {
    let onCaptured: (CaptureBundle) -> Void

    @Environment(AppEnvironment.self) private var env
    @Environment(\.dismiss) private var dismiss
    @State private var isCapturing = false
    @State private var isAuthorized: Bool?
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Button("取消") { dismiss() }
                        .font(.system(size: 17))
                        .foregroundStyle(Theme.textSecondary)
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)

                Group {
                    if isAuthorized == false {
                        Text("需要相机权限，请在系统设置中开启")
                            .font(.system(size: 15))
                            .foregroundStyle(Theme.textSecondary)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        CameraPreview(capture: env.capture)
                    }
                }
                .aspectRatio(3.0 / 4.0, contentMode: .fit)
                .clipped()

                Spacer()

                if let errorMessage {
                    Text(errorMessage)
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.accent)
                        .padding(.bottom, 12)
                }

                ShutterButton(isBusy: isCapturing) {
                    Task { await capture() }
                }
                .disabled(isAuthorized != true)
                .padding(.bottom, 36)
            }
        }
        .task {
            let granted = await env.capture.requestAuthorization()
            isAuthorized = granted
            guard granted else { return }
            do {
                try await env.capture.start()
            } catch {
                errorMessage = "相机启动失败：\(error.localizedDescription)"
            }
        }
        .onDisappear { env.capture.stop() }
    }

    private func capture() async {
        guard !isCapturing else { return }
        isCapturing = true
        defer { isCapturing = false }
        do {
            let bundle = try await env.capture.capturePhoto()
            onCaptured(bundle)
        } catch {
            errorMessage = "拍摄失败：\(error.localizedDescription)"
        }
    }
}

private struct CameraPreview: UIViewRepresentable {
    let capture: any CaptureService

    func makeUIView(context: Context) -> UIView {
        capture.makePreviewView()
    }

    func updateUIView(_ uiView: UIView, context: Context) {}
}
