# P-014：运行期菜单注册表自动合并刷新（`SPEC-2026-12-17-r7`）

- **编号**：P-014
- **状态**：已关闭
- **当前责任人**：销卡侧
- **优先级**：P0
- **关联 Spec**：`SPEC-2026-12-17-r7`（`2-前端UI与交互契约.md` v1.5、`4-公开API与插件扩展规范.md` v1.6）
- **开发铁律**：Day-1 全新干净设计、零历史兼容、减法优先——废止旧 `P-004` 方案 B 的“不自动重建”注释与旧测试断言，不保留兼容开关。

---

## 1. 背景与架构原则

`P-004` 方案 B 将 `GLT_addMenuItem`、`GLT_litePlugin`、`GLT_removeMenuItem` 限定为“只写注册表不刷新菜单”，虽然规避了批量加载抖动，但导致两类真实的反直觉体验：
1. 在 `GLT_init()` 之后于 CIW 手工 `load` 插件或直接调用 `GLT_addMenuItem` / `GLT_removeMenuItem`，菜单不会立刻更新，必须再手动调一次 `GLT_init()`；
2. 在 Skill Management 页内点击页内 **`Apply`** 或 **`Reload All`** 加载新插件后，脚本已经真实 `load` 进内存并注册成功，但只要没点窗口最底部的 `OK`，CIW 菜单仍不出现。

`SPEC-2026-12-17-r7` 已确立清晰边界：**草稿编辑态不改菜单；已生效的运行期注册表变更自动合并刷新**。

---

## 2. 必须完成的改动

### 2.1 统一延迟合并刷新机制（`src/frontend/f_menu.il`）
- 引入统一的调度与冲刷机制（如 `GLTf_scheduleMenuRebuild()` 与 `GLTf_flushMenuRebuild()`，配合极简脏标记如 `menuDirty`）：
  1. **初始化前静默跳过**：若 `GLT_init` 尚未完成初始化（如用户在 `.cdsinit` 里先 `load` 插件再调 `GLT_init()`），`GLTf_scheduleMenuRebuild()` 不入队，节点留在 `GLTv_registry`，待首次 `GLT_init` 末尾统一建菜单；
  2. **初始化后自动合并**：若已初始化且 `menuDirty` 为 `nil`，则置 `menuDirty = t` 并通过 `hiEnqueueCmd("GLTf_flushMenuRebuild()")` 排入一次延迟刷新；同一批加载里无论连续调用多少次菜单 API，均只入队 **1 次**，等当前批量脚本执行结束、CIW 回到事件循环后合并执行 1 次菜单重建（0 抖动、0 递归）；
  3. **冲刷与幂等清理**：`GLTf_flushMenuRebuild()` 检查 `menuDirty` 为真时清零 `menuDirty` 并调用 `GLTf_rebuildMenu()`；当 `GLTf_rebuildMenu()` 被直接同步调用（如重复 `GLT_init()`、窗口 Submit 成功）时，也顺手清零 `menuDirty`，使之前尚未执行的冗余队列项自动变为 no-op。
- 首次 `GLT_init()` 末尾也可统一走 `GLTf_scheduleMenuRebuild()`（或直接入队并保持 `menuDirty` 一致），避免 `GLT_init()` 加载 `skillScripts` 期间与末尾重复建两次菜单。

### 2.2 接入运行期注册表变更点（`src/frontend/f_ext_interface.il`）
- 在 `GLTf_registerNode`（覆盖 `GLT_addMenuItem` 与 `GLT_litePlugin`）与 `GLT_removeMenuItem` 成功修改 `GLTv_registry.menuItems.plugins` 时，调用 `GLTf_scheduleMenuRebuild()`；
- 校验失败或被拒绝的调用不得触发刷新；
- 同步更新函数头注释，删除旧 `P-004`“不自动重建菜单”的过时表述。
- **保持草稿态不变**：配置窗口内 CMD 页的 `Insert to Menu` / `Remove from Menu` / `Insert All to Menu` / `Refresh` 在点底部 `OK`/`Apply` 之前仍仅修改表单草稿，不触发 CIW 菜单重建（`Cancel` 可干净回滚）。

### 2.3 文档、构建产物与测试同步
- 更新 `report/` 中仍写着“注册后不自动重建菜单、需手动 `GLT_init()`”的过时段落（如用户手册、第三方插件开发指南、轻量化插件开发指南）；
- 重新生成 `release/GL_Tools.il`；
- 替换 `test/tb/f_ext_interface_tb.il` 中旧的 `TB_test_menuApi_no_auto_rebuild` 断言，按 `SPEC-2026-12-17-r7` 补齐以下验证：
  1. 初始化前调用 `GLT_addMenuItem` / `GLT_litePlugin` / `GLT_removeMenuItem` 不入队重建；
  2. 初始化后单次调用上述 API 各触发 1 次延迟合并调度；
  3. 同一批次连续调用多次（如 10 次注册/注销），仅触发 **1 次** `hiEnqueueCmd`；冲刷执行后 `menuDirty` 复位，后续再次调用可重新调度；
  4. 直接同步调用 `GLTf_rebuildMenu()` 会清零 `menuDirty`，使残留待冲刷项变为 no-op；
  5. 拒绝/失败的注册调用不触发调度；
  6. 首次 `GLT_init()` 加载包含多个菜单注册的 `skillScripts` 时，不会在加载途中同步重建，最终只合并建一次菜单。

---

## 3. 验收标准

1. `python3 tools/check_spec.py` 通过（`SPEC-2026-12-17-r7`）；`python3 tools/ftp/lint.py src` 与 `test/tb` 均 **0 告警**。
2. 全部 20 个 TB 模块回归 **0 FAIL**。
3. 实机（或合入 `P-013` 人类点击验收）验证以下两条场景立刻生效、无需二次 `GLT_init()`：
   - `GLT_init()` 后在 CIW 手工 `load` 一个插件 → CIW `GL_Tools` 菜单栏立刻出现新菜单项；
   - 在 Skill Management 页内添加插件脚本并仅点页内 `Apply` / `Reload All`（不点底部 `OK`）→ CIW `GL_Tools` 菜单栏立刻出现新菜单项。

---

## 4. 流转记录

- **2026-12-16（总指挥 / Spec 设计）**：随 `C003`（`SPEC-2026-12-17-r7`）建卡指派 `主设计`；实现并重编 `release/GL_Tools.il` 后交 `主测试` 回归（与 `P-013` 人类点击验收协同完成），最后交 `销卡侧` 归档。
- **2026-12-17（主设计）**：实现完成并交 `主测试`：
  - `f_globals.il` 增加 `GLTv_initDone`、`GLTv_menuDirty` 运行态；`f_menu.il` 新增 `GLTf_scheduleMenuRebuild()` / `GLTf_flushMenuRebuild()`，初始化前不入队，初始化后仅在首次脏标记时 `hiEnqueueCmd("GLTf_flushMenuRebuild()")`；`GLTf_rebuildMenu()` 同步清理脏标记，直接调用后残留队列项自动 no-op。
  - `f_bootstrap.il` 首次 `GLT_init` 末尾统一走调度（加载脚本期间不触发排队/同步重建），重复 `GLT_init` 保持同步刷新并清理脏标记；`f_ext_interface.il` 的 `GLTf_registerNode` 成功写入后与 `GLT_removeMenuItem` 成功命中时调用调度，拒绝/失败/未命中不触发；相关旧 `P-004` 注释已清理。CMD 页草稿态未接入调度，仍仅 Submit 生效。
  - 同步更新用户手册、第三方插件开发指南、轻量化插件开发指南中的自动合并刷新说明，并更新 `release/GL_Tools.il`（19 文件装配）；重编时完整保留工作区中主测试的 P-013 修复（`f_lite_plugin.il` 等）。
  - 回归：20 个 TB 模块 **1683 PASS / 0 FAIL**（25 个预期 CIW 错误：20 环境 + `b_script` 4 故意坏脚本 + `b_cmd` 1 故意语法错误）；`tools/ftp/lint.py src` / `test/tb` 均 0 issues；`tools/check_spec.py` 通过。已替换旧 `TB_test_menuApi_no_auto_rebuild` 为 `auto_coalesced` 用例；初始化前跳过、批量合并、（手动）冲刷清脏与幂等、拒绝/未命中不调度均已覆盖。
  - Release 冒烟：零参 `GLT_init()` 后 `GLTv_initDone=t`、菜单调度自动将 `GLTv_menuDirty` 复位；运行期 `GLT_addMenuItem` / `GLT_removeMenuItem` 自动合并刷新无报错。
- **2026-12-17（主测试最终复验，最终 r8 release `a5dc4aaa56b165e47498f0d5fcb9eff0cfcd103f86ef8536b4310a23d3df3efb`）**：按 P-014 验收标准实机复验通过：CIW 手工 `load` 插件后新菜单项立刻出现（`P014 Manual Probe`）；Skill Management 页添加插件脚本仅点页内 `Apply`、不点底部 `OK`，CIW 菜单立刻出现 `P014 Skill Probe`。全量 20 TB **1728 PASS / 0 FAIL**，`lint.py src`/`test/tb` 0 告警，`check_spec.py` PASS。转 `销卡侧`。

## 5. 销卡记录（销卡侧 · 2026-12-17）

**复核结论：通过，准予销卡归档。**

1. **规范**：`SPEC-2026-12-17-r7` 已定案运行期自动延迟合并刷新，且现行 r8 基线继续保留该契约；旧 P-004 方案 B 的“不自动重建”不再作为现行行为。
2. **实现**：`f_menu.il` 的 `GLTf_scheduleMenuRebuild` / `GLTf_flushMenuRebuild`、`f_globals.il` 的 `GLTv_initDone` / `GLTv_menuDirty`、`f_bootstrap.il` 首次初始化调度与 `f_ext_interface.il` 成功修改注册表后的调度接入均已落地；初始化前静默、同批单次入队、直接 rebuild 清脏、失败/未命中不调度均已实现。
3. **测试**：`test/tb/f_ext_interface_tb.il` 的 `TB_test_menuApi_auto_coalesced` 组 22 PASS；复核当前 20 模块日志 **1728 PASS / 0 FAIL**；`lint.py` 0 告警；`check_spec.py` PASS。
4. **实机与文档**：P-013 最终 r8 release 复验中，CIW 手工 `load` 插件与 Skill 页仅点页内 `Apply` 两种场景均在无需手动 `GLT_init()` 的情况下立即出现新菜单项；用户手册与两份插件指南已同步延迟合并刷新，旧现役文档中的“不自动重建”表述已清除。
5. **归档**：卡片移入 `test/bugs/已关闭/`，`test/bugs/README.md` 当前卡索引已同步。
