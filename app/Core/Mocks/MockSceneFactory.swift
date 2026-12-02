import CoreImage
import Foundation

/// 合成测试场景：远处墙面带高光点（测试焦外光斑）、透视地板、三个不同距离的球。
/// 同时生成与之完全对应的真值深度。仅供 Mock 使用。
struct MockScene {
    let image: CIImage
    let depth: FloatImageBuffer
    let metadata: CaptureMetadata
}

enum MockSceneFactory {
    private struct Ball {
        var cx: Double
        var cy: Double
        var r: Double
        var depth: Double
        var color: (Double, Double, Double)
    }

    private static let horizon = 0.5
    private static let wallDepth = 6.0

    static func make(variant: Int, width: Int = 960, height: Int = 720) -> MockScene {
        let balls = makeBalls(variant: variant)
        let aspect = Double(height) / Double(width)

        // 线性 RGBA float 图像
        var rgba = [Float](repeating: 0, count: width * height * 4)
        for y in 0..<height {
            let v = (Double(y) + 0.5) / Double(height)
            for x in 0..<width {
                let u = (Double(x) + 0.5) / Double(width)
                let s = sample(u: u, v: v, aspect: aspect, width: width, balls: balls)
                let i = (y * width + x) * 4
                rgba[i] = Float(s.r)
                rgba[i + 1] = Float(s.g)
                rgba[i + 2] = Float(s.b)
                rgba[i + 3] = 1
            }
        }
        let data = rgba.withUnsafeBufferPointer { Data(buffer: $0) }
        let image = CIImage(
            bitmapData: data,
            bytesPerRow: width * 4 * MemoryLayout<Float>.size,
            size: CGSize(width: width, height: height),
            format: .RGBAf,
            colorSpace: ColorSpaces.linearSRGB
        )

        // 真值深度（1/4 分辨率）
        let dw = max(1, width / 4)
        let dh = max(1, height / 4)
        var depth = [Float](repeating: 0, count: dw * dh)
        for y in 0..<dh {
            let v = (Double(y) + 0.5) / Double(dh)
            for x in 0..<dw {
                let u = (Double(x) + 0.5) / Double(dw)
                depth[y * dw + x] = Float(sample(u: u, v: v, aspect: aspect, width: width, balls: balls).depth)
            }
        }

        let metadata = CaptureMetadata(
            captureDate: Date().addingTimeInterval(-Double(variant) * 3600),
            pixelWidth: width,
            pixelHeight: height,
            focalLengthMM: 6.86,
            focalLength35mmEquivalent: 24,
            focalLengthPixels: Double(width) * 24.0 / 36.0,
            aperture: 1.78,
            focusDistanceMeters: nil,
            exposureDurationSeconds: 1.0 / 120.0,
            iso: 100
        )
        return MockScene(image: image, depth: FloatImageBuffer(width: dw, height: dh, values: depth), metadata: metadata)
    }

    private static func makeBalls(variant: Int) -> [Ball] {
        let palettes: [[(Double, Double, Double)]] = [
            [(0.80, 0.15, 0.10), (0.20, 0.60, 0.25), (0.15, 0.30, 0.80)],
            [(0.90, 0.60, 0.10), (0.60, 0.20, 0.70), (0.10, 0.60, 0.70)],
            [(0.85, 0.85, 0.80), (0.80, 0.30, 0.40), (0.30, 0.50, 0.20)],
        ]
        let index = ((variant % 3) + 3) % 3
        let palette = palettes[index]
        let shift = Double(index) * 0.07
        // 按深度从近到远排列，命中检测时近的优先
        return [
            Ball(cx: 0.84 - shift, cy: 0.80, r: 0.11, depth: 0.7, color: palette[2]),
            Ball(cx: 0.28 + shift, cy: 0.66, r: 0.13, depth: 1.0, color: palette[0]),
            Ball(cx: 0.60, cy: 0.58 - shift * 0.3, r: 0.08, depth: 2.2, color: palette[1]),
        ]
    }

    private static func sample(
        u: Double, v: Double, aspect: Double, width: Int, balls: [Ball]
    ) -> (r: Double, g: Double, b: Double, depth: Double) {
        // 球
        for ball in balls {
            let dx = (u - ball.cx) / ball.r
            let dy = (v - ball.cy) * aspect / ball.r
            let r2 = dx * dx + dy * dy
            if r2 < 1 {
                let nz = (1 - r2).squareRoot()
                let lambert = max(0, -0.4 * dx - 0.5 * dy + 0.77 * nz)
                let diffuse = 0.12 + 0.88 * lambert
                let specular = pow(lambert, 40) * 4.0 // HDR 高光
                return (
                    ball.color.0 * diffuse + specular,
                    ball.color.1 * diffuse + specular,
                    ball.color.2 * diffuse + specular,
                    ball.depth - 0.05 * nz
                )
            }
        }

        // 地板
        if v > horizon {
            let t = (v - horizon) / (1 - horizon)
            let d = 0.6 / max(t, 0.6 / wallDepth)
            if d < wallDepth {
                let worldX = (u - 0.5) * d * 1.2
                let plank = 0.5 + 0.5 * sin(worldX * 12)
                let seam = 0.85 + 0.15 * sin(d * 9)
                let k = (0.65 + 0.35 * plank) * seam
                return (0.32 * k, 0.20 * k, 0.11 * k, d)
            }
        }

        // 墙与高光点
        let gradient = 0.6 + 0.4 * v
        var color = (0.07 * gradient, 0.08 * gradient, 0.10 * gradient)
        let lightRows: [Double] = [0.14, 0.30]
        for (row, ly) in lightRows.enumerated() {
            for i in 0..<9 {
                let lx = 0.08 + Double(i) * 0.105 + (row == 1 ? 0.05 : 0)
                let px = (u - lx) * Double(width)
                let py = (v - ly) * Double(width) * aspect
                if px * px + py * py < 12 {
                    color = (6.0, 4.5, 2.6) // HDR 暖色灯点
                }
            }
        }
        return (color.0, color.1, color.2, wallDepth)
    }
}
