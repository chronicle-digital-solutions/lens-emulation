import LensCore
import SwiftUI

/// 编辑器（DESIGN.md §6）：改对焦、镜头、光圈、距离映射、胶片。
struct EditorView: View {
    let bundle: CaptureBundle

    @Environment(AppEnvironment.self) private var env
    @Environment(\.dismiss) private var dismiss
    @State private var model: EditorViewModel?

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            if let model {
                EditorContent(
                    model: model,
                    onCancel: { dismiss() },
                    onDone: {
                        Task {
                            await model.save()
                            dismiss()
                        }
                    }
                )
            } else {
                ProgressView().tint(Theme.textSecondary)
            }
        }
        .task {
            guard model == nil else { return }
            let newModel = EditorViewModel(bundle: bundle, environment: env)
            model = newModel
            await newModel.load()
        }
    }
}

private struct EditorContent: View {
    @Bindable var model: EditorViewModel
    let onCancel: () -> Void
    let onDone: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            EditorTopBar(title: model.title, onCancel: onCancel, onDone: onDone)
            Rectangle().fill(Theme.stroke).frame(height: 1)

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    StatusChip(
                        isRendering: model.isRendering || model.isLoading,
                        milliseconds: model.lastRenderMilliseconds,
                        focusDistance: model.lensParams.focusDistanceMeters
                    )
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)

                    PreviewCanvas(model: model)

                    toolRow
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)

                    Rectangle().fill(Theme.stroke).frame(height: 1)

                    VStack(alignment: .leading, spacing: 28) {
                        lensSection
                        apertureSection
                        mappingSection
                        filmSection
                        focusRow
                    }
                    .padding(20)
                    .padding(.bottom, 24)
                }
            }
        }
        .sheet(item: $model.exportedFile) { file in
            ActivityView(items: [file.url])
                .presentationDetents([.medium, .large])
        }
        .alert(
            "出错了",
            isPresented: Binding(
                get: { model.errorMessage != nil },
                set: { if !$0 { model.errorMessage = nil } }
            ),
            actions: { Button("好", role: .cancel) {} },
            message: { Text(model.errorMessage ?? "") }
        )
    }

    // MARK: - 工具栏

    private var toolRow: some View {
        HStack(spacing: 10) {
            IconButton(systemName: "eye", isActive: model.showOriginal, accessibilityLabel: "对比原图") {
                model.showOriginal.toggle()
                if model.showOriginal { model.showDepth = false }
            }
            IconButton(systemName: "square.3.layers.3d", isActive: model.showDepth, accessibilityLabel: "显示深度") {
                model.showDepth.toggle()
                if model.showDepth { model.showOriginal = false }
            }
            Spacer()
            IconButton(systemName: "square.and.arrow.up", isBusy: model.isExporting, accessibilityLabel: "导出") {
                Task { await model.export() }
            }
        }
    }

    // MARK: - 镜头

    private var lensSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "镜头", trailing: model.nativeLensInfo)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    OptionCard(
                        eyebrow: "BYPASS",
                        title: "OFF",
                        subtitle: "原生",
                        isSelected: model.isBypass,
                        action: { model.selectLens(nil) }
                    )
                    ForEach(model.lenses) { lens in
                        OptionCard(
                            eyebrow: "LENS",
                            title: lens.id.rawValue,
                            subtitle: lens.summary,
                            isSelected: model.lensParams.lens == lens.id,
                            action: { model.selectLens(lens.id) }
                        )
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    // MARK: - 光圈

    private var apertureSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(
                title: "光圈",
                trailing: model.isBypass ? "—" : Format.aperture(model.lensParams.aperture),
                trailingAccent: !model.isBypass
            )
            if model.isBypass {
                Text("选择一支镜头后可调整光圈")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.textTertiary)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 64), spacing: 10)], spacing: 10) {
                    ForEach(model.apertureStops, id: \.self) { stop in
                        StopButton(
                            label: Format.aperture(stop),
                            isSelected: model.lensParams.aperture == stop,
                            action: { model.selectAperture(stop) }
                        )
                    }
                }
            }
        }
    }

    // MARK: - 距离映射

    private var mappingSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "距离映射")
            UnderlineSegmentedPicker(
                options: [
                    (value: DistanceMapping.equivalentMagnification, label: "Equiv. Mag"),
                    (value: DistanceMapping.realDistance, label: "Real Dist"),
                ],
                selection: $model.lensParams.distanceMapping
            )
            Text(model.lensParams.distanceMapping == .equivalentMagnification
                 ? "保持构图：模拟用这支镜头拍出同样画面时的景深"
                 : "保持位置：模拟在手机所在位置用这支镜头拍摄")
                .font(.system(size: 12))
                .foregroundStyle(Theme.textTertiary)
        }
        .disabled(model.isBypass)
        .opacity(model.isBypass ? 0.4 : 1)
    }

    // MARK: - 胶片

    private var filmSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "胶片", trailing: model.filmParams.film?.rawValue ?? "OFF", trailingAccent: model.filmParams.film != nil)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    OptionCard(
                        eyebrow: "FILM",
                        title: "OFF",
                        subtitle: "数码原色",
                        isSelected: model.filmParams.film == nil,
                        action: { model.selectFilm(nil) }
                    )
                    ForEach(model.films) { film in
                        OptionCard(
                            eyebrow: film.iso.map { "ISO \($0)" } ?? "FILM",
                            title: film.id.rawValue,
                            subtitle: film.summary,
                            isSelected: model.filmParams.film == film.id,
                            action: { model.selectFilm(film.id) }
                        )
                    }
                }
                .padding(.vertical, 2)
            }
            VStack(spacing: 14) {
                LabeledSlider(label: "强度", value: $model.filmParams.strength, isEnabled: model.filmParams.film != nil)
                LabeledSlider(label: "颗粒", value: $model.filmParams.grain, isEnabled: model.filmParams.film != nil)
                LabeledSlider(label: "光晕", value: $model.filmParams.halation, isEnabled: model.filmParams.film != nil)
            }
            .padding(.top, 4)
        }
    }

    // MARK: - 对焦

    private var focusRow: some View {
        HStack(spacing: 12) {
            Image(systemName: "scope")
                .font(.system(size: 18))
                .foregroundStyle(Theme.accent)
            Text("对焦 \(Format.distance(model.lensParams.focusDistanceMeters)) · 点按或拖动对焦框")
                .font(Theme.mono(13))
                .foregroundStyle(Theme.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer()
            IconButton(systemName: "arrow.clockwise", accessibilityLabel: "对焦复位") {
                model.resetFocus()
            }
        }
    }
}

// MARK: - 子视图

private struct EditorTopBar: View {
    let title: String
    let onCancel: () -> Void
    let onDone: () -> Void

    var body: some View {
        ZStack {
            VStack(spacing: 2) {
                Text(title)
                    .font(Theme.mono(16, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text("LENS EMULATION")
                    .font(Theme.mono(10))
                    .tracking(2)
                    .foregroundStyle(Theme.textTertiary)
            }
            HStack {
                Button("取消", action: onCancel)
                    .font(.system(size: 17))
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                Button("完成", action: onDone)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Theme.accent)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }
}

private struct StatusChip: View {
    let isRendering: Bool
    let milliseconds: Int?
    let focusDistance: Double

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(isRendering ? Theme.accent : Theme.ok)
                .frame(width: 8, height: 8)
            Text("\(milliseconds.map { "\($0) ms" } ?? "— ms") · \(Format.distance(focusDistance))")
                .font(Theme.mono(13))
                .foregroundStyle(Theme.textPrimary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.stroke))
    }
}

/// 预览画布：显示渲染结果 / 原图 / 深度，点按或拖动设置对焦点。
private struct PreviewCanvas: View {
    @Bindable var model: EditorViewModel

    var body: some View {
        ZStack {
            Theme.surface
            if let image = model.shownImage {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .interpolation(.high)
            } else {
                ProgressView().tint(Theme.textSecondary)
            }
        }
        .aspectRatio(model.imageAspectRatio, contentMode: .fit)
        .overlay {
            GeometryReader { geo in
                let point = model.focusPoint
                ZStack(alignment: .topLeading) {
                    Color.clear
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    guard geo.size.width > 0, geo.size.height > 0 else { return }
                                    model.setFocus(normalized: CGPoint(
                                        x: value.location.x / geo.size.width,
                                        y: value.location.y / geo.size.height
                                    ))
                                }
                        )
                    FocusReticle()
                        .position(x: point.x * geo.size.width, y: point.y * geo.size.height)
                        .allowsHitTesting(false)
                }
            }
        }
        .overlay(alignment: .topTrailing) {
            if model.showOriginal || model.showDepth {
                Text(model.showDepth ? "DEPTH" : "ORIGINAL")
                    .font(Theme.mono(11, weight: .semibold))
                    .tracking(1.5)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.black.opacity(0.6), in: RoundedRectangle(cornerRadius: 6))
                    .foregroundStyle(Theme.textPrimary)
                    .padding(10)
            }
        }
    }
}

private struct FocusReticle: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 3)
                .stroke(Theme.accent, lineWidth: 2)
                .frame(width: 52, height: 52)
            Circle()
                .fill(Theme.accent)
                .frame(width: 6, height: 6)
        }
    }
}
