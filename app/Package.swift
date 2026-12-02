// swift-tools-version: 6.0
// LensKit：App 之外的全部模块。模块边界见 docs/DESIGN.md §10、§11。
// - LensCore：接口（Interfaces）、数据模型、渲染管线、Mock 实现（Claude 维护）
// - Capture / Depth / LensEngine / FilmEngine：底层实现（Codex 负责）
import PackageDescription

let package = Package(
    name: "LensKit",
    platforms: [.iOS(.v18)],
    products: [
        .library(name: "LensCore", targets: ["LensCore"]),
        .library(name: "Capture", targets: ["Capture"]),
        .library(name: "Depth", targets: ["Depth"]),
        .library(name: "LensEngine", targets: ["LensEngine"]),
        .library(name: "FilmEngine", targets: ["FilmEngine"]),
    ],
    targets: [
        .target(name: "LensCore", path: "Core"),
        .target(name: "Capture", dependencies: ["LensCore"], path: "Capture"),
        .target(name: "Depth", dependencies: ["LensCore"], path: "Depth"),
        .target(name: "LensEngine", dependencies: ["LensCore"], path: "LensEngine"),
        .target(name: "FilmEngine", dependencies: ["LensCore"], path: "FilmEngine"),
        .testTarget(name: "LensCoreTests", dependencies: ["LensCore"], path: "Tests/LensCoreTests"),
    ],
    swiftLanguageModes: [.v5]
)
