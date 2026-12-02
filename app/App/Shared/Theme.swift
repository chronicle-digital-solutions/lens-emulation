import SwiftUI

/// 设计语言：深色、等宽数字、橙色强调色（DESIGN.md §6）
enum Theme {
    static let background = Color(red: 0.055, green: 0.059, blue: 0.071)
    static let surface = Color(red: 0.090, green: 0.094, blue: 0.110)
    static let surfaceRaised = Color(red: 0.125, green: 0.130, blue: 0.150)
    static let stroke = Color.white.opacity(0.10)
    static let accent = Color(red: 0.91, green: 0.40, blue: 0.18)
    static let ok = Color(red: 0.30, green: 0.78, blue: 0.45)
    static let textPrimary = Color.white.opacity(0.92)
    static let textSecondary = Color.white.opacity(0.55)
    static let textTertiary = Color.white.opacity(0.35)

    static func mono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    static let cornerRadius: CGFloat = 12
}

enum Format {
    static func aperture(_ n: Double) -> String {
        String(format: "f/%.1f", n)
    }

    static func distance(_ meters: Double) -> String {
        meters >= 10 ? String(format: "%.0f m", meters) : String(format: "%.2f m", meters)
    }
}
