# P-004 · 核定 GLT_addMenuItem 与 GLT_removeMenuItem 运行期是否自动重建菜单

| 字段 | 值 |
|---|---|
| 级别 | P2 |
| 归属 | 主设计 |
| 当前责任人 | 销卡侧 |
| 状态 | 已关闭 |
| 位置 | src/frontend/f_ext_interface.il（GLTf_registerNode、GLT_addMenuItem、GLT_removeMenuItem） |
| 首报 | 2026-12-16 |
| 最近更新 | 2026-12-16 |

## 现象

`GLT_removeMenuItem` 的函数头注释明确写明“删除后自动重建菜单”，但实际代码（第 722–737 行）仅写回 `GLTv_registry` 并返回 `(t "" "")`，并未调用 `GLTf_rebuildMenu()`；同时 `GLT_addMenuItem` 在 `GLT_init` 之后于运行期动态调用时，也不会自动重建 CIW 菜单，导致注释、预期行为与实际实现不一致。

## 复现步骤

1. 在已完成 `GLT_init` 的 CIW 会话中手动调用 `GLT_addMenuItem("Demo" ?callback 'GLTf_emptyCallback)` 或 `GLT_removeMenuItem(id)`。
2. 观察 CIW `GL_Tools` 菜单栏是否即时刷新。

## 证据

- `src/frontend/f_ext_interface.il` 第 720 行注释：`删除后自动重建菜单。`
- 第 722–737 行实现未调用 `GLTf_rebuildMenu()`；`GLTf_registerNode`（第 335–408 行）亦未调用 `GLTf_rebuildMenu()`。

## 根因与修复方向

1. 由 `主设计` 评估方案 A（在 `GLT_addMenuItem`/`GLT_removeMenuItem` 运行期自动触发重建，且注意初始化批量加载脚本期间避免重复抖动）与方案 B（保持仅更新注册表、由调用方或 `GLT_init` 刷新，修正函数注释）。
2. 定案后同步 `spec设计` 更新 `4-公开API与插件扩展规范.md` §2.3 备注，并补对应 TB 用例。

## 主设计定案（2026-12-16）

**定案：采用方案 B。** `GLT_addMenuItem`、`GLT_litePlugin` 与 `GLT_removeMenuItem` 只更新 `GLTv_registry.menuItems.plugins`，不自动调用 `GLTf_rebuildMenu()`；菜单由 `GLTf_rebuildMenu()` 在系统重建时机统一刷新。

理由：

1. 与现行对外文档一致：用户手册、第三方插件开发指南和轻量化插件开发指南均已说明“注册只更新注册表，菜单在下次重建时机更新”。
2. 与 V0.91Beta 为规避 `plugins` 栏被全量覆盖而收拢重建时机的历史定案一致（见 `report/V0.9Beta用户测试问题记录.md` 第 7 项）。
3. 避免在 `.cdsinit` 执行期或批量加载插件期间（HI/CIW 可能尚未就绪）逐项重建菜单造成抖动与副作用，无需引入加载期抑制标志及额外运行期全局状态。
4. 重建触发点保持确定性：`GLT_init` 末尾（`hiEnqueueCmd`）、重复 `GLT_init` 刷新、配置窗口 Submit 成功、手动调用 `GLTf_rebuildMenu()`；行为与 `2-前端UI与交互契约.md` §6.2 一致。

代码同步：

- 修正 `GLT_removeMenuItem` 函数头注释，移除“删除后自动重建菜单”，改为“仅更新注册表，不重建菜单；菜单刷新由 `GLTf_rebuildMenu()` 等系统重建时机统一完成”。
- 在 `GLTf_registerNode` 与公共 API 区块注释中补充“仅更新注册表，不自动重建菜单”的契约说明；函数行为未改变。

回归用例与结果：

- `test/tb/f_ext_interface_tb.il` 新增 `TB_test_menuApi_no_auto_rebuild`（7 个断言），以 `GLTf_rebuildMenu` 计数桩验证 `GLT_addMenuItem`、`GLT_litePlugin`、`GLT_removeMenuItem` 均不触发重建：7/7 PASS。
- 该 TB 整体：422 PASS / 0 FAIL（另有 1 条每模块均出现的环境级 `*Error* load: can't access file`，来自 `~/.cdsinit` 的 `virtuoso-bridge`，与本次无关）。
- 远程全量 20 个测试模块：**1529 PASS / 0 FAIL**（基线 1522 PASS，+7 为本卡新增断言）；`b_script` 的 4 条 `undefined function - this` 与 `b_cmd` 的 1 条 `tb_syntax_test` 为历史既有预期错误，其余为上述每模块 1 条环境错误。

## 规范同步记录（spec设计 · 2026-12-16 · SPEC-2026-12-16-r2）

- 已将方案 B 定案写入 `spec/design-concepts/4-公开API与插件扩展规范.md` §2.3（明确 `GLT_addMenuItem`、`GLT_litePlugin`、`GLT_removeMenuItem` 仅更新菜单注册表、不自动触发 CIW 菜单重建）。
- 已核对 `spec/design-concepts/2-前端UI与交互契约.md` §6.2 菜单重建触发点表述一致。
- 现流转 `主测试` 复验 `f_ext_interface_tb.il`（含 `TB_test_menuApi_no_auto_rebuild`）后移交 `销卡侧`。

## 主测试复验记录（2026-12-16）

1. **复验环境**：`ssh wsl-gent`，环境 `/share/jtliu/GLT_env`，`release/GL_Tools.il` 由当前 HEAD 重新装配（20 文件、5006 行）；`virtuoso -nographE` 运行于 Xvfb display `127.0.0.1:150`；20 个主测试模块 5 路并行全量复跑，日志已回收至 `report/detail/`。
2. **定向用例**：`test/tb/f_ext_interface_tb.il` 整体 **422 PASS / 0 FAIL**（基线 415 + 新增 7）；其中 `TB_test_menuApi_no_auto_rebuild` **7/7 PASS**，覆盖：
   - `GLT_addMenuItem` 成功（success），且重建计数 `TB_ext_rebuildMenu_callCount` 保持 0；
   - `GLT_litePlugin` 成功，且重建计数保持 0；
   - `GLT_removeMenuItem` 成功，且重建计数保持 0；
   - 重建标志 `TB_ext_rebuildMenu_called` 始终为 nil。
3. **全量回归**：20 个模块合计 **1529 PASS / 0 FAIL**（基线 1522 + 本卡新增 7），与主设计记录一致；`report/detail/f_ext.log` 中可见 `===== GLT_addMenuItem/GLT_removeMenuItem(no_auto_rebuild) ===== Total: 7 Passed: 7 Failed: 0`。
4. **代码与规范一致性**：`src/frontend/f_ext_interface.il` 中 `GLT_addMenuItem`、`GLT_litePlugin`、`GLT_removeMenuItem`/`GLTf_registerNode` 均无 `GLTf_rebuildMenu()` 调用；重建仅出现在 `f_bootstrap`（初始化/重复初始化）、`f_window_lifecycle`（Submit）与手动调用；函数头注释已改为“仅更新注册表，不重建菜单”；`4-公开API与插件扩展规范.md` §2.3 与 `2-前端UI与交互契约.md` §6.2 表述一致。
5. **既有环境误差**：每个模块仍有 1 条来自 `~/.cdsinit` 失效 `virtuoso-bridge` 的 `*Error* load: can't access file`；`b_script` 的 4 条 `undefined function - this` 与 `b_cmd` 的 `tb_syntax_test` 为既有负向测试预期输出，均非本卡回归。

**复验结论：通过，符合方案 B 定案，转销卡侧处理。**

## 交接待办

- [x] `spec设计`：将 `spec/design-concepts/4-公开API与插件扩展规范.md` §2.3 备注从“待核定（见 P-004）”更新为方案 B 定案，并核对 `2-前端UI与交互契约.md` §6.2 重建触发点表述。
- [x] `主测试`：复跑 `f_ext_interface_tb.il`（含 `TB_test_menuApi_no_auto_rebuild`）及相关回归，记录结论后流转销卡侧。

## 验收清单

- [x] `主设计` 明确行为定案并完成代码/注释同步
- [x] 回归用例已补入 `f_ext_interface_tb.il` 并通过（`TB_test_menuApi_no_auto_rebuild`，7/7 PASS）
- [x] `spec设计` 同步更新 `4-公开API与插件扩展规范.md` 对应条款（`SPEC-2026-12-16-r2`）
- [x] `主测试` 复验通过对应 `f_ext_interface_tb.il` 用例并给出回归结论
- [x] `销卡侧` 完成销卡门禁复核并归档（2026-12-16）

## 销卡记录（销卡侧 · 2026-12-16）

**复核结论：通过，准予销卡归档。**

1. **规范**：[4-公开API与插件扩展规范.md](../../../spec/design-concepts/4-公开API与插件扩展规范.md) 已按 `SPEC-2026-12-16-r3` 记录方案 B：`GLT_addMenuItem`、`GLT_litePlugin`、`GLT_removeMenuItem` 仅更新内存 `plugins` 注册表、不自动触发 CIW 菜单重建；与 [2-前端UI与交互契约.md](../../../spec/design-concepts/2-前端UI与交互契约.md) §6.2 的重建触发点唯一清单一致。
2. **实现**：以 HEAD `dc6f0f4` 的 `src/frontend/f_ext_interface.il` 为准，模块内无 `GLTf_rebuildMenu()` 调用；`GLT_removeMenuItem` 仅写回注册表，`GLTf_registerNode` 与公共 API 注释均已注明“仅更新注册表，不重建菜单”。
3. **测试**：`test/tb/f_ext_interface_tb.il` 已含 `TB_test_menuApi_no_auto_rebuild`（7 条断言，覆盖 add / litePlugin / remove 与 rebuild 标志）；`report/detail/f_ext.log` 该组 `Total: 7 Passed: 7 Failed: 0`。复核 `report/detail/` 20 个模块日志（2026-12-16 17:55 批次）均无 `Failed`，汇总 **1529 PASS / 0 FAIL**（前端 925、后端 342、工具 262）。日志中的历史预期错误（`b_script` 4 条 `undefined function - this`、`b_cmd` 的 `tb_syntax_test`、各模块 `~/.cdsinit` 环境级 load 错误）均非本卡引入。
4. **文档**：已核对 [用户手册](../../../report/GL_Tools_用户手册_V0.9Beta.md)、[第三方插件开发指南](../../../report/第三方插件开发指南_V1.0Alpha.md)、[轻量化插件开发指南](../../../report/轻量化插件开发指南_V1.0Alpha.md)，三处均已说明“注册只更新注册表，菜单在下次重建时机更新”，无需再同步；本卡不涉及 CHANGELOG 行为变更。
5. **归档**：卡片移入 `test/bugs/已关闭/`，`test/bugs/README.md` 当前卡索引已同步。

> 核对依据为已提交的 HEAD `dc6f0f4` 与对应 20 模块测试日志；核对时工作区的 `src/frontend/f_ext_interface.il` 未提交改动属 P-005 进行中，不纳入本卡证据，也不影响本卡结论。

---

> 本卡片是当前跟踪视图；已关闭卡由销卡侧移入 `已关闭/`（见 [README.md](../README.md)）。
> 状态变化请直接修改本卡片；卡片**可以手改**（补充现象、复现步骤、证据和验收清单）。
