# P-025：P-024 后活跃测试文档仍写 20 模块并残留旧 `src/plugins/` 引用

- **编号**：P-025
- **状态**：已关闭
- **当前责任人**：销卡侧
- **优先级**：P2
- **关联 Spec**：`SPEC-2026-12-29-r11`（`P-024` 文档/测试同步范围）
- **开发铁律**：活跃文档必须与当前代码、测试清单和目录结构一致；迁移后不得残留旧路径或旧模块数。

---

## 1. 背景与发现

`P-024` 将内置插件从 `src/plugins/` 迁移到 `src/builtin_plugins/`，并在测试运行器中加入第 21 个模块 `f_builtin_plugins_tb`。但是活跃测试文档未同步，属于迁移后的兼容残留/文档漂移：

1. `test/README.md:16` 仍写“当前 20 个模块”；
2. `test/docs/tb_dependency_matrix.md:3` 仍写“当前主测试模块 20 个”；
3. `test/docs/tb_dependency_matrix.md:44` 的 `plugins_tb` 依赖仍为已删除的 `src/plugins/*.il`；
4. 依赖矩阵没有 `f_builtin_plugins_tb` 条目，且未覆盖其 `f_builtin_plugins` / `f_basic_config` / `src/builtin_plugins/*.il` 依赖；
5. 依赖矩阵第 50 行仍称内置插件仅由 `plugins_tb` 覆盖，与新增的 `f_builtin_plugins_tb` 不一致。

## 2. 修复要求

1. `test/README.md` 的模块数更新为 21；
2. `test/docs/tb_dependency_matrix.md` 顶部模块数更新为 21，并按 `tools/wsl/_run20_ssh.sh` 的 `TBS` 对齐清单；
3. 将 `plugins_tb` 的插件路径依赖改为 `src/builtin_plugins/*.il`（或其实际加载方式），新增 `f_builtin_plugins_tb` 行并准确列出其源码/插件依赖；
4. 清理该矩阵中“内置插件由 plugins_tb 单独覆盖”等过时说明；
5. 同步复核 `test/README.md` 和 `test/docs/` 中其他活跃文档的模块数/旧目录引用（历史已关闭卡与历史 CHANGELOG 不在此列）。

## 3. 验收标准

1. 活跃测试文档中不再出现“当前 20 个模块”“当前主测试模块 20 个”或 `src/plugins/*.il`；
2. `test/README.md`、`test/docs/tb_dependency_matrix.md` 与 `tools/wsl/_run20_ssh.sh` 的 21 个模块清单一致，且包含 `f_builtin_plugins_tb`；
3. 相关文档通过基本链接/路径检查，不引入新断链。

## 4. 流转记录

- **2026-12-30（主测试 / P-024 复验）**：在 P-024 的代码洁净度审查中发现，已报卡；功能/21 模块 TB/IC618 E2E 均通过，此问题仅影响活跃测试文档准确性，待主设计修复后由销卡侧归档。
- **2026-12-30（主设计）**：活跃测试文档已同步并交 `主测试` 复核：
  - `test/README.md`：模块数 20 → 21；移除不存在的 `tb/plugins/` 目录描述。
  - `test/docs/tb_dependency_matrix.md`：顶部模块数 20 → 21；Frontend 分组 11 → 12，新增 `f_builtin_plugins_tb` 行并列出其 `f_builtin_plugins` / `f_basic_config` / 4 个 `src/builtin_plugins/*.il` 等实际依赖；`plugins_tb` 的旧 `src/plugins/*.il` 改为实际加载的 3 个 `src/builtin_plugins/` 文件并补齐 `b_persistence`、`f_plugin_storage`、`f_builtin_plugins` 等依赖；同步修正 `f_window_lifecycle_tb`、`f_bootstrap_tb` 依赖，更新“内置插件由 plugins_tb 单独覆盖”的过时说明。
  - 校验：`tools/wsl/_run20_ssh.sh` 的 `TBS` 21 个模块与矩阵 21 行完全一致（无缺失/多余）；`test/README.md` 与 `test/docs/` 无“当前 20 个模块”“当前主测试模块 20 个”或 `src/plugins` 残留；相关相对链接 0 断链；本次仅文档变更，不涉及源码与 TB，故沿用 P-024 的 IC618 21 模块全量通过结果。
- **2026-12-30（主测试复核）**：独立解析 `tools/wsl/_run20_ssh.sh` 与 `test/docs/tb_dependency_matrix.md`：运行器 21 项、矩阵 21 行，`missing_in_matrix=[]`、`extra_in_matrix=[]`，`f_builtin_plugins_tb` 在运行器与矩阵中均存在；`test/README.md`、`test/docs/` 无旧计数/旧 `src/plugins` 引用；相对 Markdown 链接检查 0 断链；`python tools/check_spec.py` PASS。`git diff c7746f2..HEAD` 仅包含 `test/README.md`、`test/docs/tb_dependency_matrix.md` 与 P-025 卡，无源码/TB 变更，故沿用 P-024 的 IC618 21 TB **1828 PASS / 0 FAIL** 结果。未创建 `v1.1.0` tag；本卡转 `销卡侧`。

## 5. 销卡记录（销卡侧 · 2026-12-30）

**复核结论：通过，准予销卡归档。**

1. **活跃测试文档**：`test/README.md` 已写“当前 21 个模块”；`test/docs/tb_dependency_matrix.md` 顶部为 21 个主测试模块，Frontend 12 项，新增 `f_builtin_plugins_tb` 行并列出其实际源码/内置插件依赖；`plugins_tb` 的旧 `src/plugins/*.il` 依赖已改为实际加载的 `src/builtin_plugins/` 文件；过时“内置插件由 plugins_tb 单独覆盖”说明已更新。
2. **一致性校验**：独立解析 `tools/wsl/_run20_ssh.sh` 的 `TBS` 与依赖矩阵：运行器 21 项、矩阵 21 行，无缺失、无多余、无重复；`test/README.md`、`test/docs/` 无“当前 20 个模块”“当前主测试模块 20 个”或 `src/plugins` 残留。
3. **链接与变更范围**：`test/README.md` 与 `test/docs/` 相对链接检查 0 断链；`c7746f2..HEAD` 的改动仅涉及 `test/README.md`、`test/docs/tb_dependency_matrix.md` 与卡片，无源码/TB 变更，沿用 P-024 的 IC618 21 模块 **1828 PASS / 0 FAIL** 结果。
4. **洁净度**：本次仅清理文档迁移残留，无兼容壳、旧路径或旧模块数保留；`python tools/check_spec.py` PASS。
5. **归档**：卡片移入 `test/bugs/已关闭/`，`test/bugs/README.md` 当前卡索引已同步。
