# P-005 · 调研 GLT_litePlugin 的 viewName 多视图支持与数值参数前置校验

| 字段 | 值 |
|---|---|
| 级别 | P3 |
| 归属 | 技术支持 |
| 当前责任人 | 销卡侧 |
| 状态 | 已关闭 |
| 位置 | src/frontend/f_ext_interface.il；调研报告：report/P-005_调研报告_GLT_litePlugin视图类型与数值校验.md |
| 首报 | 2026-12-16 |
| 最近更新 | 2026-12-16 |

## 现象

当前 `GLT_litePlugin` 存在两项已知能力边界：(1) `'viewName` 类型硬编码了 `?viewTypes '("schematic")`，无法通用于版图（`layout`）或符号（`symbol`）等视图插件；(2) `'int`/`'float` 字段使用普通字符串框并在 `Run` 时直接 `atoi`/`atof`，缺少前置格式校验。实机复核显示，非法输入实际返回 `nil` 或发生数字前缀截断（原“静默转 0”表述不准确，见下方调研记录）。

## 复现步骤

1. 查看 `src/frontend/f_ext_interface.il` 中 `GLTf_litePlugin_createForm` 与 `GLTf_litePluginRunCB`。
2. 尝试用 `GLT_litePlugin` 注册需要选择 `layout` 视图或需要严格整数校验的插件。

## 证据

- `f_ext_interface.il` 中 `ddHiCreateViewComboField` 固定传 `?viewTypes '("schematic")`。
- `GLTf_litePluginRunCB` 直接对字符串调用 `atoi(raw)` / `atof(raw)`，无前置校验。

## 根因与修复方向

请 `技术支持` 在 Virtuoso 实机及 `ref/skuiref` 中调研：
1. `ddHiCreateViewComboField` 省略 `?viewTypes` 或传入多视图列表时的筛选行为，以及 `paramSpecs` 扩展语法建议（保持向后兼容）；
2. HI 原生 `hiCreateIntField`/`hiCreateFloatField` 与字符串框前置校验的利弊对比（含 headless 测试兼容性）。
产出调研报告写入 `report/`，供后续 Spec 演进评审。

## 验收清单

- [x] 在 `report/` 提交调研报告（含实机/手册证据与向后兼容方案建议）
- [x] 结论反馈给 `spec设计`，并已定案并入 `SPEC-2026-12-16-r3`（`4-公开API与插件扩展规范.md` §3.1）
- [x] `主设计` 按 `SPEC-2026-12-16-r3` 完成 `f_ext_interface.il` 实现（含表单缓存失效同步）
- [x] `主测试` 补齐 `f_ext_interface_tb.il` 用例并回归通过后交 `销卡侧`
- [x] `销卡侧` 完成销卡门禁复核并归档（2026-12-16）

## 调研记录（2026-12-16，技术支持）

完整报告：[P-005_调研报告_GLT_litePlugin视图类型与数值校验.md](../../../report/P-005_调研报告_GLT_litePlugin视图类型与数值校验.md)

环境：Virtuoso IC6.1.8-64b.500.34（`wsl-gent`，`-nographE` + Xvfb）。

核心结论：

1. `?viewTypes` 省略、传 `nil` 或空列表时等于不过滤，会显示全部视图；传多类型列表可用。过滤匹配的是 **DFII view type**（如 `schematicSymbol`、`maskLayout`），不是 view 名称；未注册类型会被忽略，全部无效时过滤失效并回退显示全部视图。显式 `?value` 不会被过滤列表清除。
2. 现行 litePlugin 两处 `ddHiCreateViewComboField` 均硬编码 `'("schematic")`。建议 `paramSpecs` 第 4 项增加可选 options 关联表：不提供时保持旧行为（仅 schematic），`viewTypes` 支持自定义列表或显式全开标记（推荐 `'all`）；详见报告 §3.5。
3. 数值路径：`atoi`/`atof` 对非法字符串返回 `nil`，对 `"12abc"`/`"3.14xyz"` 会静默取前缀，`"12.9"` 会截断为 12；`append1` 会保留 `nil` 参数位。建议改用 HI 原生 `hiCreateIntField`/`hiCreateFloatField`（无头可用），以 `?acceptNil t` 保持空字段→`nil`，并在 Run 回调保留严格 `atoi(raw t)`/`atof(raw t)` 与范围/nil 防御；详见报告 §4.4。
4. 本环境无头下 combo 创建、表单实例化、`ddHiLinkFields`、`hiDisplayForm` 及 items 读取均成功，与 `report/V0.9Beta用户测试问题记录.md` 第 11 项的旧判断不一致，建议主测试复验 `TB_interactive` 门控。

## 规范定案记录（spec设计 · 2026-12-16 · `SPEC-2026-12-16-r3`）

- **已正式采纳并写入 `spec/design-concepts/4-公开API与插件扩展规范.md` §3.1（`v1.2`）**：
  1. `paramSpecs` 扩展为 `(promptLabel type [defaultValue [optionsAlist]])`（向后兼容旧 2/3 元声明）；
  2. `'viewName` 默认仍过滤 `'("schematic")`，支持 `(viewTypes l_viewTypes)` 与 `(viewTypes 'all)`；
  3. `'int`/`'float` 冻结严格数值校验契约（拒绝非法串与前缀截断，支持可选 `(acceptNil t)` 与 `(range (min max))`，校验失败中止 `Run` 并报错）；实现层推荐按调研结论采用原生数值字段 + Run 回调严格解析防御。
- 现流转 `主设计` 排期实现，实现后交 `主测试` 回归。

## 主设计实现记录（2026-12-16）

实现范围：仅 `src/frontend/f_ext_interface.il`；未修改 `spec/`、`test/tb/`、`release/`。

1. `paramSpecs` 第 4 项 optionsAlist 已解析：`'viewName` 支持 `(viewTypes 'all)`（省略 `?viewTypes` 关闭过滤）与字符串列表（传给 `?viewTypes`）；未提供 options 或未提供 `viewTypes` 时保持 `'("schematic")` 旧行为。注册阶段新增 `paramSpecs` 结构、未知 `type`、`viewTypes`/`acceptNil`/`range` 及数值默认值校验，非法声明直接返回可读错误。
2. `'int`/`'float` 字段改为 HI 原生 `hiCreateIntField` / `hiCreateFloatField`（字段级 `?acceptNil t` 保留空值 `nil`），可选 `range` 传给原生字段；`Run` 回调使用严格 `atoi(raw t)` / `atof(raw t)` 回退解析并补充 `nil`、范围、`nan`/`inf` 防御，失败时中止 `Run`、写日志并弹警告框，不向目标函数传意外 `nil` 或截断值。
3. `Run` 阶段先用 `isCallable` 检查目标 `funcName`，未定义/不可调用时报告可读错误并中止。
4. 节点覆盖（包括同 label 不同 id 的覆盖、reload）及 `GLT_removeMenuItem` 删除（含 submenu 级联子树）时，清理对应 `GLTv_litePluginForms` 缓存，使新 `paramSpecs`/`funcName` 立即生效。

主设计自测（Virtuoso IC6.1.8，`wsl-gent`，`-nographE` + Xvfb）：

- 未知类型：`GLT_litePlugin` 返回 `nil`，错误信息为 `Unknown litePlugin param type 'badType' at index 0`，注册表不变。
- `viewTypes`：`'all` 时字段 `filter=nil`；`'("maskLayout" "schematicSymbol")` 时字段 `filter=(viewType "maskLayout" "schematicSymbol")`；缺省时 `filter=(viewType "schematic")`。
- 原生数值字段：int 默认 42 为 `fixnum`，float 默认 3.14 为 `flonum`，空默认值为 `nil`。
- `Run` 校验：`"12abc"`、`"12.9"`、越界值 9（range `[0,5]`）、未设 `acceptNil` 的空值、`nan`、`"3.14xyz"` 均被拦截且目标函数未被调用；`acceptNil` 允许空值通过 `nil`；合法整数/浮点正常调用；未定义目标函数提示 `Function Not Found`。
- 表单缓存：reload、`GLT_removeMenuItem`、`GLT_addMenuItem` 覆盖同 label 轻量节点、submenu 级联删除后缓存均失效。
- 回归：`f_ext_interface_tb.il` **422 PASS / 0 FAIL**（另 1 条环境级 `virtuoso-bridge` 缺失错误）；远程全量 20 模块 **1529 PASS / 0 FAIL**，错误项与改动前一致（`b_script` 4 条、`b_cmd` 1 条历史既有错误，其余为每模块 1 条环境错误）。

## 主测试复验记录（2026-12-16）

1. **复验基线**：用 `git archive HEAD` 取干净快照，仅叠加本次 `test/tb/f_ext_interface_tb.il` 改动；`ssh wsl-gent`、`/share/jtliu/GLT_env`、`virtuoso -nographE` + Xvfb `127.0.0.1:150`。复验时工作区另有并行任务（P-007 数据注册表）的未完成改动，未纳入本次快照，避免污染结论。
2. **无头 combo 复验（结论：移除门控）**：
   - 设 `TB_interactive=t` 在 `-nographE` + Xvfb 下运行原 `f_ext_interface_tb.il`：**453 PASS / 0 FAIL**；原先被 `TB_comboTestsEnabled()` 跳过的 `combo_kw_probe` 4/4、`form_all_types` 38/38、`combo_linking` 13/13 全部通过。
   - 与技术支持调研报告 §3.3 一致，旧“GUI/DD 会话必需”的判断在本环境未复现。已删除 `TB_comboTestsEnabled` 门控及相关 `NOTE` 跳过分支，三个 combo 用例改为无条件执行（失败直接以 Error/FAIL 暴露），避免再次把环境不可用与代码错误混为一谈（V0.9Beta 问题记录 #11）。
3. **新增用例（5 个测试过程，共 121 断言，全部 PASS）**：
   - `TB_test_litePlugin_registration_validation`（35）：未知 type、非法 paramSpecs/options/entry、viewTypes 非列表/空表/非字符串项、acceptNil/range 非法、int/float 默认值非法均在注册阶段拒绝并返回可读错误；非法声明不写入注册表；合法扩展声明（`viewTypes 'all` + `acceptNil` + `range`）可注册。
   - `TB_test_litePlugin_viewTypes`（12）：缺省与旧 3 元声明过滤 `'("schematic")`；`(viewTypes 'all)` 关闭过滤（`filter=nil`）；自定义 `(viewTypes '("maskLayout" "schematicSymbol"))` 正确传入；显式默认值保留；viewName 自动补齐 lib/cell 字段。
   - `TB_test_litePlugin_numeric_validation`（33）：`GLTf_litePlugin_parseIntValue`/`parseFloatValue` 拒绝 `12abc`、`12.9`、`3.14xyz`、`nan`、`inf`；`acceptNil` 空值→nil；闭区间边界通过/越界拒绝；原始数值类型转换（int→fixnum、float→flonum）。
   - `TB_test_litePlugin_run_validation`（30）：通过 `hiSetCurrentForm(form t t)` 在无头下模拟 Run；非法整数字符串、越界值、非法浮点串、未定义目标函数均中止 `Run`、不调用目标函数并弹出可读警告框（`Invalid Parameter` / `Function Not Found`）；合法值、区间边界、`acceptNil` 传 nil、数字字符串转 flonum 正常传参。
   - `TB_test_litePlugin_cache_invalidation`（11）：同 label reload、`GLT_removeMenuItem`、submenu 级联删除、同 label 不同 id 覆盖后 `GLTv_litePluginForms` 缓存均失效，新 paramSpec 立即生效。
4. **回归结果**：
   - 定向 `f_ext_interface_tb.il`：**574 PASS / 0 FAIL**（改动前 422：移除门控释放 31 + 新增 121）。
   - 全量 20 模块：**1681 PASS / 0 FAIL**（前一基线 1529 + 152）；日志已回收至 `report/detail/`。
   - 错误项与基线一致：每模块 1 条 `~/.cdsinit` 的 `virtuoso-bridge` 环境错误（20 条）；`b_script` 4 条预期 `undefined function - this`；`b_cmd` 1 条预期 `tb_syntax_test`；`f_cmd` 1 条基线已有的 `lineread/read` 语法错误输出。
5. **规范一致性**：用例逐项对应 `4-公开API与插件扩展规范.md` §3/§3.1（v1.2）：`paramSpecs` 4 元扩展、viewName 默认/自定义/`all` 过滤、int/float 严格校验与 `acceptNil`/`range`、未知 type 注册期拒绝、目标函数不可调用拦截、表单缓存失效。未修改实现代码与规范。
6. **r5 基线复核（2026-12-16）**：在 `SPEC-2026-12-16-r5` 封板的当前 HEAD 上重新用干净快照装配，并在隔离环境 `/tmp/glt_p005_iso`（HEAD 源码 + P-005-only TB，不含并行 P-007 追加用例；TB 的 envRoot 仅做路径重定位、无逻辑改动）重跑：`f_ext_interface_tb.il` **574 PASS / 0 FAIL**，全量 20 模块 **1681 PASS / 0 FAIL**，错误项与基线一致。共享环境与 `report/detail` 在复验期间曾被并行 P-007 任务覆盖（出现其 623/1 结果），本卡结论以隔离环境复核为准；隔离日志已重新回收至 `report/detail/`。

**复验结论：通过，转销卡侧处理。**

## 交接待办

- [x] `spec设计`：评审调研报告并定案写入 `SPEC-2026-12-16-r3`。
- [x] `主设计`：按 `4-公开API与插件扩展规范.md` §3.1 更新表单字段与 Run 回调，并处理节点重载/删除时的表单缓存失效。
- [x] `主测试`：补齐 `f_ext_interface_tb.il` 用例、复验无头 combo 可用性并给出回归结论，通过后交 `销卡侧`。

## 销卡记录（销卡侧 · 2026-12-16）

**复核结论：通过，准予销卡归档。**

1. **规范**：现行 `SPEC-2026-12-16-r5` 的 [4-公开API与插件扩展规范.md](../../../spec/design-concepts/4-公开API与插件扩展规范.md) §3.1（`v1.4`）已冻结 P-005 契约：`paramSpecs` 为 `(promptLabel type [defaultValue [optionsAlist]])`，`'viewName` 支持默认 `'("schematic")`、自定义 `(viewTypes l_viewTypes)` 与 `(viewTypes 'all)`，`'int`/`'float` 严格校验并支持 `acceptNil`/`range`，校验失败中止 `Run`。实现与测试按该现行契约收口，无需再改规范。
2. **实现**：`src/frontend/f_ext_interface.il` 已含 `GLTf_litePlugin_validateParamSpecs`、`GLTf_litePlugin_validateViewTypes`、`GLTf_litePlugin_parseIntValue`/`parseFloatValue`、`hiCreateIntField`/`hiCreateFloatField` 原生数值字段、`isNaN`/`isInfinity` 防御、`isCallable` 目标函数检查，以及节点覆盖/删除时的 `GLTf_invalidateLitePluginFormsInTree` 表单缓存失效；与卡内实现记录一致。
3. **测试**：`test/tb/f_ext_interface_tb.il` 已接入 5 个新增测试过程：`registration_validation` 35、`viewTypes` 12、`numeric_validation` 33、`run_validation` 30、`cache_invalidation` 11，共 121 断言。复核 `report/detail/` 当前批次（19:40 启动）日志：该 5 组全部 PASS；20 个模块合计 **1681 PASS / 0 FAIL**（`f_ext` 574 PASS；前端 1077、后端 342、工具 262），所有模块日志无 `Failed` 行。该批次为隔离的 P-005 测试集，不含并行 P-007 用例，与主测试卡内说明一致。
4. **文档**：[第三方插件开发指南](../../../report/第三方插件开发指南_V1.0Alpha.md) 与 [轻量化插件开发指南](../../../report/轻量化插件开发指南_V1.0Alpha.md) 已同步 `viewTypes`、`acceptNil`、`range` 与严格校验说明，与实现和规范一致。
5. **归档**：卡片移入 `test/bugs/已关闭/`，`test/bugs/README.md` 当前卡索引已同步。

> 文档同步提示（非阻塞，需报告维护岗位后续处理）：[P-005 调研报告](../../../report/P-005_调研报告_GLT_litePlugin视图类型与数值校验.md) 首部仍以相对链接指向 `test/bugs/未关闭/P-005-research-liteplugin-viewtypes-and-validation.md`，卡片归档后需改为 `已关闭/` 路径；销卡侧不修改 `report/`，请 `技术支持` 在后续文档提交中同步。

---

> 本卡片是当前跟踪视图；已关闭卡由销卡侧移入 `已关闭/`（见 [README.md](../README.md)）。
> 状态变化请直接修改本卡片；卡片**可以手改**（补充现象、复现步骤、证据和验收清单）。
