# AGENTS.md — Codex 工作说明

你在本项目中负责 **底层实现**：拍摄、深度估计、离线光学工具链、Metal 渲染内核、胶片引擎。UI、集成和全局交接由 Claude 负责（见 `CLAUDE.md`）。

## 开始工作前

1. 读 `docs/DESIGN.md`，尤其是第 3、4、7、9 节
2. 读 `docs/HANDOFF.md` 最新几条，确认分配给你的任务

## 你负责的目录

- `app/Capture/` — AVFoundation 拍摄 RAW，Capture Bundle 读写
- `app/Depth/` — 单目 AI 深度估计（`DepthEstimator` 接口，模型可替换）、边缘细化
- `app/LensEngine/` — Metal：PSF 查表、分层 scatter 合成、暗角/畸变/色差
- `app/FilmEngine/` — LUT（Phase 0）与物理胶片模型（Phase 1）
- `tools/` — Python 离线工具：光线追迹、PSF 烘焙与压缩、胶片模型拟合

## 规则

- 实现必须符合 `app/Core/Interfaces/` 中的 protocol。需要改接口时，不要自行修改：在 `docs/HANDOFF.md` 写明理由和建议方案，由 Claude 确认
- 全流程保持线性、half-float，中间环节不得 clamp 高光（DESIGN.md 3.1）
- 数学相关实现要附推导文档（`docs/math/`）和单元测试
- 性能相关改动要附测量数据（设备型号、分辨率、耗时）
- 不使用真实品牌或型号名作为资源 ID 或用户可见字符串；内部参考来源写在 `docs/` 中
- 一个 PR 只做一件事；分支命名 `codex/<topic>`
- 每次工作结束在 `docs/HANDOFF.md` 追加交接记录
