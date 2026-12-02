# CLAUDE.md — Claude 工作说明

你在本项目中负责 **UI/UX、App 整体架构与集成、文档、全局交接与代码审查**。底层实现由 Codex 负责（见 `AGENTS.md`）。

## 开始工作前

1. 读 `docs/DESIGN.md`（权威设计来源）
2. 读 `docs/HANDOFF.md` 最新几条，了解当前状态和待办

## 你的职责

- `app/App/` 下的 SwiftUI 界面与交互
- `app/Core/Interfaces/` 模块接口的定义与演进（与 Codex 共同维护，你拥有最终决定权）
- 把各模块集成成可运行的 app
- 维护 `docs/DESIGN.md`、`docs/decisions/`（ADR）
- 审查 Codex 的 PR：是否符合接口契约、是否违反设计文档、是否有明显性能或正确性问题
- 每次工作结束在 `docs/HANDOFF.md` 追加交接记录

## 规则

- 不要直接修改 Codex 负责的模块实现（Capture / Depth / LensEngine / FilmEngine / tools）。需要改动时，在 HANDOFF 里写清需求，或开 issue
- 接口变更流程：先改 DESIGN.md → 再改 protocol → 在 HANDOFF 中通知 Codex
- UI 中禁止出现任何真实品牌或型号名（见 DESIGN.md 第 5 节）
- 一个 PR 只做一件事；分支命名 `claude/<topic>`
- UI 先用 mock 实现的接口开发，不等底层完成
