# P-012：V1.0 发布前文档同步与仓库卫生收口

- **编号**：P-012
- **状态**：已关闭
- **当前责任人**：销卡侧
- **优先级**：P2
- **关联 Spec**：`SPEC-2026-12-16-r6`
- **开发铁律**：减法优先——过时、冗余、与现状冲突的文档和历史垃圾直接删除或重写，不留历史包袱。

---

## 1. 背景与目标

经过 `P-007`～`P-010` 的大瘦身与架构升级，代码和 Spec 已达到 V1.0 准发布水准，但外围文档和仓库文件仍有明显漂移与残留：
- `README.md` 仍提及已删除的旧文件（如 `u_persistence_codec` 等）；
- `report/GL_Tools_用户手册_V0.9Beta.md` 未同步 `GLT_getCacheDir`、`GLT_reg*` 与通用 KV 配置行为；
- `report/内部辅助函数记录.md` 仍残留已删除的 `enabled` 字段和旧模块划分；
- `report/detail/` 中提交了 20 个旧运行 `.log` 文件（含 165 KB `f_ext.log`），`test/bugs/未关闭/make_bug_cards.py` 已废弃（现行卡片一律手写）却仍留在未关闭目录中。

---

## 2. 必须完成的改动

### 2.1 文档与 `SPEC-2026-12-16-r6` 对齐
- **`README.md`**：删除所有已移除旧文件引用，更新模块清单（体现 `f_lite_plugin.il`、`f_plugin_storage.il` 与 `b_persistence.il` 通用 KV 引擎）以及零参 `GLT_init()` 启动说明。
- **用户手册与插件指南（`report/`）**：
  - 核对并同步 `report/GL_Tools_用户手册_V0.9Beta.md`（可顺手去 Beta 化或更新至当前版本），补齐零参 `GLT_init()`、工作目录锚定、通用 KV 配置（未知键保留）与 `Cache Dir` 说明；
  - 核对 `report/第三方插件开发指南_V1.0Alpha.md`、`report/轻量化插件开发指南_V1.0Alpha.md`、`report/轻量化注册用户手册.md`，合并或删除内容重复的碎片文档，确保与 `doc4`（`SPEC-2026-12-16-r6`）100% 一致；
  - 更新或清理 `report/内部辅助函数记录.md`，去除已删除的 `enabled` 与过时模块记录。

### 2.2 仓库卫生清理
- 删除废弃脚本：`git rm test/bugs/未关闭/make_bug_cards.py`（并确认 `test/bugs/README.md` 无失效引用）。
- 清理历史提交的临时运行日志：`git rm report/detail/*.log`（保留 `.gitkeep`），并在 `.gitignore` 中忽略 `report/detail/*.log`，避免后续每次跑测都把大体积 `.log` 刷进 Git 历史。
- 检查 `test/tb/nanotest/`：保留仍有价值的专项脚本或并入正式 TB，清理无意义的 18 行残留草稿（如 `nanotest_config_merge.il` 若已被正式 `b_persistence_tb.il` 完整覆盖则直接删除）。

---

## 3. 验收标准

1. 全仓文档（`README.md`、`report/`）零引用已删除源码文件（`u_persistence_codec`、`u_cmd_support`、`u_validation`）及已废弃字段 `enabled`。
2. `report/detail/` 下不再追踪 `.log` 文件，`.gitignore` 已配置忽略规则。
3. `test/bugs/未关闭/make_bug_cards.py` 已删除，`python3 tools/check_spec.py` 全绿。

---

## 4. 流转记录

- **2026-12-16（总指挥 / Spec 设计）**：随 `C001` 建卡，可与 `P-011` 并行推进，完成后交 `销卡侧` 复核归档。
- **2026-12-17（运维）**：仓库卫生清理完成：
  - 删除废弃脚本 `test/bugs/未关闭/make_bug_cards.py`，`test/bugs/README.md`、`test/README.md` 同步移除引用；Bug 卡改为手写流程。
  - 移除当前被跟踪的 20 个 `report/detail/*.log`（保留 `.gitkeep`），`.gitignore` 明确忽略 `report/detail/*.log`。
  - 删除 `test/tb/nanotest/nanotest_config_merge.il`（`GLTf_configMerge` 原型已被现行实现淘汰）；保留 `nanotest_build_plugin.il`（调研文档引用）与 `nanotest_hierarchical_menu.il`（层次化菜单专项脚本）。
  - 验证：`git ls-files 'report/detail/*.log'` 为空、`python tools/check_spec.py` 全绿。文档同步仍待主设计完成。
- **2026-12-17（C001 主设计，文档同步）**：
  - `README.md` 清理已删除的 `u_cmd_support` / `u_validation` 文件引用，模块树同步为 `f_lite_plugin.il`、`f_plugin_storage.il`、`b_persistence.il` 通用 KV 引擎与零参 `GLT_init()`；并去除不存在的 `GLT_env/` 目录项。
  - `report/GL_Tools_用户手册_V0.9Beta.md` 已同步零参启动、配置路径冻结、通用 KV（未知键/未知日志子键保留）、`Cache Dir` 与 `GLT_getCacheDir()` / `GLT_reg*`；用户侧内部 `GLTf_rebuildMenu()` 入口改为重复调用 `GLT_init()`。
  - `report/第三方插件开发指南_V1.0Alpha.md`、`report/轻量化插件开发指南_V1.0Alpha.md` 已对齐 r6，修正前置条件与示例插件数量；删除过时的重复文档 `report/轻量化注册用户手册.md` 与陈旧记录 `report/内部辅助函数记录.md`。
  - 现役 README/手册/指南已无已删除源码文件与废弃 `enabled` 字段引用；历史评审/调研报告（P-001/P-005/P-006 等）保留当时证据原文。`python tools/check_spec.py` 通过。

## 5. 销卡记录（销卡侧 · 2026-12-17）

**复核结论：通过，准予销卡归档。**

1. **验收 1（文档同步）**：`README.md` 已清除旧文件/目录项并同步 `f_lite_plugin.il`、`f_plugin_storage.il`、通用 KV 的 `b_persistence.il` 与零参 `GLT_init()`；当前 `report/` 的[用户手册](../../../report/GL_Tools_用户手册_V0.9Beta.md)、[第三方插件开发指南](../../../report/第三方插件开发指南_V1.0Alpha.md)、[轻量化插件开发指南](../../../report/轻量化插件开发指南_V1.0Alpha.md) 已对齐 `SPEC-2026-12-16-r6`，`report/轻量化注册用户手册.md` 与 `report/内部辅助函数记录.md` 已删除。复核现役 README/手册/指南无 `u_persistence_codec`/`u_cmd_support`/`u_validation` 与废弃菜单 `enabled` 字段引用；历史评审/调研报告（P-001/P-005/P-006 等）按本卡 2026-12-17 流转记录保留当时证据原文，不纳入现役文档复核。
2. **验收 2（仓库卫生）**：`report/detail/` 仅剩 `.gitkeep`，`git ls-files 'report/detail/*.log'` 为空；`.gitignore` 已包含 `report/detail/*.log`（同时有通用 `*.log`）。`test/bugs/未关闭/make_bug_cards.py` 已删除且 `test/bugs/README.md`、`test/README.md` 无引用；`test/tb/nanotest/nanotest_config_merge.il` 已删除，保留 `nanotest_build_plugin.il` 与 `nanotest_hierarchical_menu.il`。
3. **验收 3（校验）**：`python tools/check_spec.py` 通过（4 份 Normative 文件头有效、53 条相对链接、28 处跨文档章节引用，r6 哈希 `ce04f429…`）。
4. **归档**：卡片移入 `test/bugs/已关闭/`，`test/bugs/README.md` 当前卡索引已同步。
