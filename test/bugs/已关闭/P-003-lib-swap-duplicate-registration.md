# P-003 · 修复 src/plugins/GLT_lib_swap.il 尾部重复注册代码块

| 字段 | 值 |
|---|---|
| 级别 | P2 |
| 归属 | 主设计 |
| 当前责任人 | 销卡侧 |
| 状态 | 已关闭 |
| 位置 | src/plugins/GLT_lib_swap.il（第 37–53 行） |
| 首报 | 2026-12-16 |
| 最近更新 | 2026-12-16 |

## 现象

静态代码审计发现 `src/plugins/GLT_lib_swap.il` 文件末尾存在两段完全相同的 `GLT_litePlugin("Lib Swap A->B" ...)` 注册代码，加载该插件时会重复注册两次并在 CIW 打印两次 `Loaded: GLT_lib_swap.il`。

## 复现步骤

1. 查看 `src/plugins/GLT_lib_swap.il` 第 39–55 行与第 57–71 行。
2. 在 Virtuoso CIW 执行 `loadi("src/plugins/GLT_lib_swap.il")`，观察重复输出与二次注册日志。

## 证据

commit `ac75e170` 中 `src/plugins/GLT_lib_swap.il` 第 39–71 行包含两个一模一样的 `let((ret) ret = GLT_litePlugin(...))` 块。

## 根因与修复方向

由 `主设计` 删除尾部重复的注册代码块，保留单次注册，并在实机/回归测试中验证加载与菜单挂载正常。本项属实现缺陷修复，不涉及规范变更。

## 修复与自测记录

- 2026-12-16 主设计：删除原第 55–71 行重复的 `GLT_litePlugin("Lib Swap A->B" ...)` 注册块，只保留原第 37–53 行的单次注册；文件由 71 行变为 53 行。
- 实机单次加载自测（Virtuoso `-nographE`，远程 `GLT_env`，仅执行一次 `loadi`）：
  - CIW 仅输出 1 次 `Loaded: GLT_lib_swap.il (V1.0)  id: GLT_Menu_ext_Tools_Lib_Swap_A__B`；
  - `GLTv_registry.menuItems.plugins` 长度为 1；
  - 菜单树中存在 `Tools` submenu → `Lib Swap A->B`（`type=litePlugin`），回调为 `GLTf_litePluginCB("GLT_Menu_ext_Tools_Lib_Swap_A__B")`。
- 影响范围：仅修改 `src/plugins/GLT_lib_swap.il`；不涉及规范变更。`release/GL_Tools.il` 装配体不含 `src/plugins/`，未改动发布产物。

## 主测试复验记录（2026-12-16）

1. **复验环境**：`ssh wsl-gent`，Virtuoso IC6.1.8-64b `-nographE` + Xvfb `127.0.0.1:150`。为避开共享 `/share/jtliu/GLT_env` 在复验期间被并行任务覆盖，使用私有干净环境 `/tmp/glt_p003/env`（HEAD 装配体 `GL_Tools.il` 副本 + HEAD 的 `src/plugins/GLT_lib_swap.il`）。
2. **静态核对**：`src/plugins/GLT_lib_swap.il`（53 行）仅剩 1 处 `GLT_litePlugin("Lib Swap A->B" ...)` 注册调用；commit `aa87b98` 已删除原重复注册块（-18 行）。
3. **单次加载实测**（探针 A：`GLT_init` 后仅 `loadi` 一次插件）：
   - CIW 中 `Loaded: GLT_lib_swap.il (V1.0)  id: GLT_Menu_ext_Tools_Lib_Swap_A__B` **出现 1 次**；
   - `GLTv_registry.menuItems.plugins` 长度 **0 → 1**；
   - 菜单树只有 1 个 `Tools` submenu，其下唯一子节点为 `Lib Swap A->B`（`type=litePlugin`），回调 `GLTf_litePluginCB("GLT_Menu_ext_Tools_Lib_Swap_A__B")`，`funcName=GLT_libSwap_run`，5 个 `paramSpecs` 完整；
   - `GLTf_rebuildMenu()` 返回 `t`，`GLTv_menu` 非 nil，菜单重建/挂载正常。
4. **重复加载实测**（探针 B：连续 `loadi` 两次）：每次加载各输出 1 次 `Loaded`（共 2 次，属预期）；`plugins` 长度保持 1，节点 id 保持 `GLT_Menu_ext_Tools_Lib_Swap_A__B`，`Tools` 子节点数保持 1，无重复累加或重复节点。
5. **其他**：仅 1 条每模块必现的 `~/.cdsinit` 环境级 `virtuoso-bridge` 缺失错误，无解析警告、无新增错误。本修复仅涉及 `src/plugins/GLT_lib_swap.il`，不在 20 个主测试模块加载范围内，本次以实机加载探针作为验收证据。
6. **r5 基线复核（2026-12-16）**：在 `SPEC-2026-12-16-r5` 封板的当前 HEAD 上，用干净快照重新装配 `release/GL_Tools.il`（20 文件、5325 行）并重跑探针 A/B，结果与上述一致；修复不涉及兼容分支或旧测试桩依赖。

**复验结论：通过，修复有效，转销卡侧处理。**

## 验收清单

- [x] 删除 `GLT_lib_swap.il` 重复注册代码块
- [x] 实测单次 `loadi` 仅注册一次，`Tools > Lib Swap A->B` 菜单节点及回调挂载正常
- [x] 不涉及规范变更（已确认）
- [x] 主测试复验并给出测试结论（交接）
- [x] `销卡侧` 完成销卡门禁复核并归档（2026-12-16）

## 销卡记录（销卡侧 · 2026-12-16）

**复核结论：通过，准予销卡归档。**

1. **规范**：本卡属实现缺陷修复，不涉及规范变更；现行 `SPEC-2026-12-16-r5` 未改变插件扩展契约。
2. **实现**：`src/plugins/GLT_lib_swap.il` 现为 53 行，仅第 41 行保留 1 处 `GLT_litePlugin("Lib Swap A->B" ...)` 注册；修复提交 `aa87b98` 删除了尾部重复的 18 行注册块。`release/GL_Tools.il` 不装配 `src/plugins/`，不受影响。
3. **测试**：复核卡内主测试探针记录：在隔离环境 `/tmp/glt_p003/env`（HEAD 装配体 + HEAD 插件）以 Virtuoso IC6.1.8 `-nographE` + Xvfb 复测；探针 A 单次 `loadi` 仅输出 1 次 `Loaded`，`plugins` 长度 0→1，`Tools > Lib Swap A->B` 节点回调及 5 个 `paramSpecs` 完整，`GLTf_rebuildMenu()` 返回 `t`；探针 B 连续两次 `loadi` 后仍保持单节点、单子节点，无重复累加；r5 基线复核结果一致。该插件不在 20 个主测试模块加载范围内，本卡以实机加载探针为验收证据，无新增测试文件。
4. **文档**：不涉及 `report/` 用户手册、开发指南或 CHANGELOG 同步（无对外行为/接口契约变化）。
5. **归档**：卡片移入 `test/bugs/已关闭/`，`test/bugs/README.md` 当前卡索引已同步。

---

> 本卡片是当前跟踪视图；已关闭卡由销卡侧移入 `已关闭/`（见 [README.md](../README.md)）。
> 状态变化请直接修改本卡片；卡片**可以手改**（补充现象、复现步骤、证据和验收清单）。
