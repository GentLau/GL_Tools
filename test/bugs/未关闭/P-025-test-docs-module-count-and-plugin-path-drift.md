# P-025：P-024 后活跃测试文档仍写 20 模块并残留旧 `src/plugins/` 引用

- **编号**：P-025
- **状态**：待处理
- **当前责任人**：主设计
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
