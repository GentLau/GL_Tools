# P-003 · 修复 src/plugins/GLT_lib_swap.il 尾部重复注册代码块

| 字段 | 值 |
|---|---|
| 级别 | P2 |
| 归属 | 主设计 |
| 当前责任人 | 主测试 |
| 状态 | 待复验 |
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

## 验收清单

- [x] 删除 `GLT_lib_swap.il` 重复注册代码块
- [x] 实测单次 `loadi` 仅注册一次，`Tools > Lib Swap A->B` 菜单节点及回调挂载正常
- [x] 不涉及规范变更（已确认）
- [ ] 主测试复验并给出测试结论（交接）

---

> 本卡片是当前跟踪视图；已关闭卡由销卡侧移入 `已关闭/`（见 [README.md](../README.md)）。
> 状态变化请直接修改本卡片；卡片**可以手改**（补充现象、复现步骤、证据和验收清单）。
