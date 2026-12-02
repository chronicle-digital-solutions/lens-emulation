# ADR 0001：工程结构——XcodeGen + 本地 Swift Package 分模块

- 状态：已采纳
- 日期：2026-12-02

## 背景

Claude 和 Codex 并行开发不同模块，需要：
1. 模块边界由编译器强制，避免互相直接依赖实现；
2. 工程文件不产生合并冲突（`.pbxproj` 由两个代理同时修改极易冲突）。

## 决定

- 用 **XcodeGen**（`project.yml`）生成 Xcode 工程，生成的 `.xcodeproj` 不入库。
- App 之外的代码放进本地 Swift Package **LensKit**（`app/Package.swift`），每个模块一个 target：
  `LensCore`、`Capture`、`Depth`、`LensEngine`、`FilmEngine`。
- 底层模块只依赖 `LensCore`，彼此之间不得互相依赖；App target 依赖全部模块，但只通过 `LensCore` 的接口使用它们。
- Swift 语言模式先用 Swift 5（`swiftLanguageModes: [.v5]`），避免 Swift 6 严格并发检查拖慢原型阶段；Phase 3 前再评估迁移。

## 影响

- 新增源文件不需要改工程文件：放进对应目录即可。
- 新增模块或第三方依赖时修改 `app/Package.swift`，属于接口级变更，按 CLAUDE.md 的流程通知对方。
- 本地构建：`brew install xcodegen && xcodegen && open LensEmulation.xcodeproj`。
