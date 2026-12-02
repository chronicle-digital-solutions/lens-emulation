import SwiftUI
import UIKit

/// 白色圆环快门按钮
struct ShutterButton: View {
    var isBusy: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().stroke(Color.white, lineWidth: 4).frame(width: 74, height: 74)
                Circle()
                    .fill(isBusy ? Theme.accent : Color.white)
                    .frame(width: 60, height: 60)
                    .scaleEffect(isBusy ? 0.85 : 1)
            }
            .animation(.easeOut(duration: 0.15), value: isBusy)
        }
        .buttonStyle(.plain)
        .disabled(isBusy)
        .accessibilityLabel("拍摄")
    }
}

/// 分组标题：左侧标题，右侧可选数值
struct SectionHeader: View {
    let title: String
    var trailing: String?
    var trailingAccent: Bool = false

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.textSecondary)
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(Theme.mono(14, weight: trailingAccent ? .semibold : .regular))
                    .foregroundStyle(trailingAccent ? Theme.accent : Theme.textTertiary)
            }
        }
    }
}

/// 镜头 / 胶片选择卡片
struct OptionCard: View {
    let eyebrow: String
    let title: String
    let subtitle: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                Text(eyebrow)
                    .font(Theme.mono(11))
                    .tracking(1.5)
                    .foregroundStyle(Theme.textTertiary)
                Text(title)
                    .font(Theme.mono(20, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text(subtitle)
                    .font(Theme.mono(11))
                    .foregroundStyle(isSelected ? Theme.accent : Theme.textSecondary)
                    .lineLimit(1)
            }
            .frame(width: 150, alignment: .leading)
            .padding(14)
            .background(isSelected ? Theme.surfaceRaised : Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cornerRadius)
                    .stroke(isSelected ? Theme.accent : Theme.stroke, lineWidth: isSelected ? 1.5 : 1)
            )
        }
        .buttonStyle(.plain)
    }
}

/// 档位按钮（光圈等）
struct StopButton: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(Theme.mono(15, weight: isSelected ? .semibold : .regular))
                .foregroundStyle(isSelected ? Theme.accent : Theme.textPrimary)
                .frame(maxWidth: .infinity, minHeight: 46)
                .background(isSelected ? Theme.accent.opacity(0.14) : Theme.surface, in: RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(isSelected ? Theme.accent : Theme.stroke, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

/// 两项分段选择，选中项下方有强调色下划线
struct UnderlineSegmentedPicker<Value: Hashable>: View {
    let options: [(value: Value, label: String)]
    @Binding var selection: Value

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options.indices, id: \.self) { index in
                let option = options[index]
                let selected = option.value == selection
                Button {
                    selection = option.value
                } label: {
                    VStack(spacing: 0) {
                        Text(option.label)
                            .font(Theme.mono(15, weight: selected ? .semibold : .regular))
                            .foregroundStyle(selected ? Theme.textPrimary : Theme.textSecondary)
                            .frame(maxWidth: .infinity, minHeight: 46)
                        Rectangle()
                            .fill(selected ? Theme.accent : Color.clear)
                            .frame(height: 2)
                    }
                    .background(selected ? Theme.surfaceRaised : Theme.surface)
                }
                .buttonStyle(.plain)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.stroke))
    }
}

/// 带标签和数值的滑杆，范围 0...1，显示为百分比
struct LabeledSlider: View {
    let label: String
    @Binding var value: Double
    var isEnabled: Bool = true

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label)
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                Text("\(Int((value * 100).rounded()))")
                    .font(Theme.mono(13))
                    .foregroundStyle(Theme.textTertiary)
            }
            Slider(value: $value, in: 0...1)
                .tint(Theme.accent)
        }
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.4)
    }
}

/// 方形图标按钮（编辑器工具栏）
struct IconButton: View {
    let systemName: String
    var isActive: Bool = false
    var isBusy: Bool = false
    let accessibilityLabel: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                if isBusy {
                    ProgressView().tint(Theme.textPrimary)
                } else {
                    Image(systemName: systemName)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(isActive ? Theme.accent : Theme.textPrimary)
                }
            }
            .frame(width: 48, height: 44)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(isActive ? Theme.accent : Theme.stroke, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(isBusy)
        .accessibilityLabel(accessibilityLabel)
    }
}

/// 系统分享面板
struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
