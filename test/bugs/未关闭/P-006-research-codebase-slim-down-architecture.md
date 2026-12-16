# P-006 · 调研核心代码瘦身方案：数据结构升级、控件样板消除与模块重组

| 字段 | 值 |
|---|---|
| 级别 | P2 |
| 归属 | 技术支持 |
| 当前责任人 | 技术支持 |
| 状态 | 待调研 |
| 位置 | src/（frontend/backend/utils）、report/ |
| 首报 | 2026-12-16 |
| 最近更新 | 2026-12-16 |

## 现象

当前 `src/` 共 24 文件、5,760 行 / 222 个函数（核心 4,967 行 / 203 个函数），受历史厚重 Spec 约束存在明显样板膨胀：`f_widget_wrappers.il` 含 49 个单行包装函数、CMD 链路达 1,209 行、`cmdPresets`/`skillScripts` 遍布 `nth()` 魔法下标、`f_ext_interface.il`（771 行）双拼菜单树与轻量插件引擎。

## 复现步骤

1. 审查 `src/frontend/f_widget_wrappers.il`、`f_cmd_management.il`、`f_ext_interface.il`、`f_window_lifecycle.il` 及 `src/utils/`。
2. 对比 `v1.1` 纯设计概念 Spec，评估哪些内部实现可在不破坏外部契约前提下大幅瘦身。

## 证据

静态统计（`ac75e170`）：`f_widget_wrappers.il` 250 行 / 49 procs；`f_cmd_management.il` 774 行 + `b_cmd.il` 435 行 = 1,209 行；`f_ext_interface.il` 771 行；`u_persistence_codec.il` 33 行 / 2 procs、`u_validation.il` 48 行 / 1 proc。

## 根因与修复方向

请 `技术支持` 结合 `ref/sklangref`、`ref/skuiref` 与 Virtuoso 实机行为开展 3 项技术调研并产出报告写入 `report/`：
1. **数据结构**：`defstruct` / 具名 `plist` / `table` 替代 `nth()` 列表在 SKILL 中的序列化（`%L`/`read`）与旧配置文件向后兼容方案；
2. **控件访问与回调**：用通用控件读写原语替代 49 个单行包装函数的可行性，以及 `modifyCallback` 触发 `blur` 的最新实机规避方案评估；
3. **模块重组**：`f_ext_interface.il` 拆分（菜单注册 vs 轻量插件引擎）、CMD/Skill 公共列表逻辑抽离与微型 `u_*` 内聚对 `src/loader.il` 及 `tools/release.py` 装配顺序的影响。

## 验收清单

- [ ] 在 `report/` 提交可落地的代码瘦身技术调研报告（含风险点、兼容性分析与推荐拆分方案）
- [ ] 结论反馈给 `spec设计` 与 `主设计`，作为下一阶段代码重构的决策依据

---

> 本卡片是当前跟踪视图；已关闭卡由销卡侧移入 `已关闭/`（见 [README.md](../README.md)）。
> 状态变化请直接修改本卡片；卡片**可以手改**（补充现象、复现步骤、证据和验收清单）。
