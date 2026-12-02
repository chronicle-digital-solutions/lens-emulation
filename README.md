# lens-emulation

iPhone 相机 app：用 AI 估计照片深度，基于真实光学和胶片模型，在后期模拟不同光圈、对焦、镜头结构、快门和胶片的成像效果。

- 设计文档：[`docs/DESIGN.md`](docs/DESIGN.md)
- 交接日志：[`docs/HANDOFF.md`](docs/HANDOFF.md)
- 分工：Claude 负责 UI 与集成（[`CLAUDE.md`](CLAUDE.md)），Codex 负责底层实现（[`AGENTS.md`](AGENTS.md)）

当前阶段：**Phase 0 · 自用 MVP**

## 构建

需要 Xcode 16 或以上，iOS 18。

```sh
brew install xcodegen
xcodegen
open LensEmulation.xcodeproj
```

首次在真机运行需在 Xcode 的 Signing & Capabilities 中选择自己的开发者团队。

当前 App 运行在 Mock 模式：图库里是合成测试场景，拍摄会生成新的合成场景，镜头和胶片是简化的占位效果。底层模块完成后在 `app/App/AppEnvironment.swift` 中替换为真实实现。

## 测试

```sh
cd app && swift test   # 或在 Xcode 中运行 LensCoreTests
```
