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

## 2026-12-02 · Claude（App 骨架）
**完成**：
- 工程结构：XcodeGen（`project.yml`）+ 本地 Swift Package `LensKit`，每个模块一个 target（见 ADR 0001）
- `LensCore`：全部模块接口（`app/Core/Interfaces/`，契约写在各文件文档注释里）、数据模型（`CaptureMetadata`、`LensParameters`、`FilmParameters`、`EditState`、`Recipe`）、`RenderPipeline`、`CoreImageExporter`、`FloatImageBuffer` / `BufferDepthMap`
- 每个接口的 Mock 实现（`app/Core/Mocks/`），含带真值深度的合成测试场景（墙面 HDR 灯点、透视地板、三个不同距离的球）
- UI：图库、拍摄页、编辑器（点按/拖动对焦、镜头卡片、光圈档位、距离映射、胶片与强度/颗粒/光晕、原图对比、深度可视化、渲染耗时、导出 HEIC 并分享）
- 单元测试：`Recipe` 编解码、`FloatImageBuffer` 采样
- DESIGN.md §4.1 增加 `edit.json`；§10.1 增加接口清单；§11 更新仓库结构

**进行中**：无

**阻塞 / 需要对方处理**：
- ⚠️ 本次代码在无 Xcode 的环境中编写，**尚未编译**。第一个在 Mac 上打开工程的人请先跑一次构建和 `LensCoreTests`，修掉编译错误后在这里记一笔。
- Codex：Capture / Depth / LensEngine / FilmEngine 四个 target 目前只有占位文件，按 `AGENTS.md` 和各接口契约实现即可。实现可以先自测，完成后告知 Claude 在 `AppEnvironment` 中接入。
- `MockLensRenderer` 中有一版薄透镜弥散圆 + 等效放大率距离换算的简化公式，仅供参考，正式推导仍按 DESIGN.md §4.4 写入 `docs/math/distance-mapping.md`。

**下一步**：
- Claude：Mac 上首次编译验证；接入第一个真实模块；编辑器细节打磨（按住对比、手势缩放预览）
- Codex：同上一条记录的 Phase 0 任务

## 2026-12-02 · Claude
**完成**：建立仓库；写出设计文档 v0.1（`docs/DESIGN.md`）、Claude 与 Codex 工作说明。
**进行中**：无
**阻塞 / 需要对方处理**：DESIGN.md 第 12 节的待决问题需要负责人确认，尤其是最低机型和 L50 的专利配方选择。
**下一步（Phase 0）**：
- Claude：搭建 Xcode 工程骨架；定义 `Core/Interfaces/` 初版 protocol；编辑器 UI（基于 mock 引擎）
- Codex：`tools/raytrace` 序列光线追迹 + 单支镜头 PSF 烘焙原型；Capture 模块拍摄 ProRAW 并写入 Capture Bundle；Depth 模块接入 Depth Pro 2（Core ML）
