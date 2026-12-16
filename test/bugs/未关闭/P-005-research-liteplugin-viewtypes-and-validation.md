# P-005 · 调研 GLT_litePlugin 的 viewName 多视图支持与数值参数前置校验

| 字段 | 值 |
|---|---|
| 级别 | P3 |
| 归属 | 技术支持 |
| 当前责任人 | 主测试 |
| 状态 | 待复验 |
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
- [ ] `主测试` 补齐 `f_ext_interface_tb.il` 用例并回归通过后交 `销卡侧`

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

## 交接待办

- [x] `spec设计`：评审调研报告并定案写入 `SPEC-2026-12-16-r3`。
- [x] `主设计`：按 `4-公开API与插件扩展规范.md` §3.1 更新表单字段与 Run 回调，并处理节点重载/删除时的表单缓存失效。
- [ ] `主测试`：补齐 `f_ext_interface_tb.il` 用例、复验无头 combo 可用性并给出回归结论，通过后交 `销卡侧`。

---

> 本卡片是当前跟踪视图；已关闭卡由销卡侧移入 `已关闭/`（见 [README.md](../README.md)）。
> 状态变化请直接修改本卡片；卡片**可以手改**（补充现象、复现步骤、证据和验收清单）。
