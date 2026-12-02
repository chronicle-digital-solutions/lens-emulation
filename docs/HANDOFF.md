# 交接日志

最新记录在最上面。每条记录格式：

```
## YYYY-MM-DD · 作者（Claude / Codex）
**完成**：
**进行中**：
**阻塞 / 需要对方处理**：
**下一步**：
```

---

## 2026-12-02 · Claude
**完成**：建立仓库；写出设计文档 v0.1（`docs/DESIGN.md`）、Claude 与 Codex 工作说明。
**进行中**：无
**阻塞 / 需要对方处理**：DESIGN.md 第 12 节的待决问题需要负责人确认，尤其是最低机型和 L50 的专利配方选择。
**下一步（Phase 0）**：
- Claude：搭建 Xcode 工程骨架；定义 `Core/Interfaces/` 初版 protocol；编辑器 UI（基于 mock 引擎）
- Codex：`tools/raytrace` 序列光线追迹 + 单支镜头 PSF 烘焙原型；Capture 模块拍摄 ProRAW 并写入 Capture Bundle；Depth 模块接入 Depth Pro 2（Core ML）
