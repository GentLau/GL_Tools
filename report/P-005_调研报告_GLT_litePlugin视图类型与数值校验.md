# P-005 调研报告：GLT_litePlugin 的 viewName 多视图支持与数值参数前置校验

> 关联卡片：[P-005](../test/bugs/未关闭/P-005-research-liteplugin-viewtypes-and-validation.md)
> 调研岗位：11 技术支持（只读调研）
> 调研日期：2026-12-16
> 环境：Cadence Virtuoso IC6.1.8-64b.500.34（WSL 测试机 `wsl-gent`，Xvfb `127.0.0.1:150`，`virtuoso -nographE`）
> 依据：`ref/skuiref`、`ref/sklangref`、当前工作区源码与实机探测（探针 P1–P11）
> 边界：本次只做只读检索和临时环境探测，未修改 `src/`、`test/`、`spec/` 与 `release/`。

---

## 一、结论摘要

### Q1：`viewName` 多视图支持

1. `ddHiCreateViewComboField` 的 `?viewTypes` 是可选参数。**省略、传 `nil` 或空列表时等于不做视图类型过滤**，该 cell 的所有视图都会出现在下拉列表里，不是“默认只保留 schematic”。只有显式传入非空列表才会启用过滤。
2. `?viewTypes` 传多类型列表是受支持的；实测 `'("schematic" "schematicSymbol" "maskLayout")` 同时列出了 `schematic`、`symbol`、`layout` 三种视图。
3. **过滤匹配的是 DFII view type，不是 view 名称**。`symbol` 视图的 view type 是 `schematicSymbol`，`layout` 视图的 view type 是 `maskLayout`；把视图名 `"layout"`、`"symbol"` 写进 `?viewTypes` 会被忽略并打印警告。
4. 所有传入的 view type 都未被注册时，HI 会忽略这些类型，过滤条件等于失效，下拉框回退为显示全部视图。也就是说：**拼错 view type 不会导致列表为空，而是会静默放宽到全部视图**，这是一个需要文档和测试重点覆盖的误配风险。
5. 过滤只约束下拉候选列表，不会清除字段已有的 `?value`。实测在 `?viewTypes '("schematic")` 下把 `?value` 设为 `"symbol"`，下拉列表只有 `schematic`，但字段值仍是 `"symbol"`，Run 会把它传给目标函数。
6. 当前 litePlugin 在 `f_ext_interface.il` 的两处代码都硬编码了 `?viewTypes '("schematic")`（`GLTf_litePlugin_buildField` 与 `GLTf_litePlugin_createForm`），因此版图/符号视图插件无法选择对应视图。
7. 建议用 **`paramSpecs` 第 4 项可选 options 关联表**扩展，格式为 `(promptLabel type [defaultValue [optionsAlist]])`；不传 options 或没有 `viewTypes` 键时保持旧的“仅 schematic”行为。`viewTypes` 取自定义列表时传给 `ddHiCreateViewComboField`，取显式“全部视图”标记时省略该关键字。详见 §3.4。

### Q2：数值参数前置校验

1. 当前 `'int`/`'float` 使用 `hiCreateStringField`，Run 时直接 `atoi(raw)` / `atof(raw)`（[f_ext_interface.il](../src/frontend/f_ext_interface.il) 第 420–429、667–668 行）。
2. 实机确认 SKILL `atoi`/`atof` 遇到完全非法字符串返回的是 **`nil`，不是 0**；但会接受数字前缀（`"12abc"`→12、`"3.14xyz"`→3.14）并对小数做截断（`"12.9"`→12），空串同样返回 `nil`。因此卡片中“静默转 0”的表述需要修正为：**非法输入会产生 `nil` 实参或发生静默前缀截断**；`nil` 经 `append1` 会保留为参数位。
3. HI 原生 `hiCreateIntField`/`hiCreateFloatField` 在本环境 `-nographE` 下可正常创建、可放入 `hiCreateAppForm`、可 `hiInstantiateForm`/`hiDisplayForm`，表单值与属性类型分别为 `fixnum`/`flonum`；现有布局的 `promptWidth=0` 也能工作。没有发现无头兼容性阻断。
4. 原生字段的 `?value` 必须是数值或 `nil`，传字符串会报类型错误；`?value nil` 在不配 `?acceptNil t` 时实际得到 0，配 `?acceptNil t` 得到 `nil`。要用原生字段保持当前“空串 → `atoi("")`/`atof("")` → nil”的语义，应使用 `?acceptNil t`。另外，通过 `->value` 程序化赋非法字符串或越界数值会绕过控件输入校验，Run 回调仍需防御性检查。
5. 结论倾向：**原生数值字段 + Run 回调对字符串回退使用严格 `atoi(raw t)`/`atof(raw t)` 并校验 nil/范围**。若本轮不改控件类型，最低限度的低风险修补是把转换改为带 `t` 的严格形式并拒绝 `nil`/非法值；这能修复前缀截断，但不提供输入时的即时拦阻与原生范围/格式能力。

### 交接结论

调研报告已完成，第一项验收（报告落盘）满足；是否进入下一版 Spec 迭代、选择 options 语法与 `'all` 语义、以及数值字段方案，交 `spec设计` 评审决定。实现与测试分别留给 `主设计`/`主测试`，技术支持不直接改代码或测试。

---

## 二、调研范围与取证方法

### 2.1 代码与文档

- [src/frontend/f_ext_interface.il](../src/frontend/f_ext_interface.il)：`GLTf_litePlugin_buildField`、`GLTf_litePlugin_createForm`、`GLTf_litePluginRunCB`。
- [ref/skuiref/chap8.html](../ref/skuiref/chap8.html)：`ddHiCreateViewComboField`（第 4532–4858 行）、`hiCreateFloatField`（第 9227 行起）、`hiCreateIntField`（第 10895 行起）。
- [ref/sklangref/arithmetic_re_atoi.html](../ref/sklangref/arithmetic_re_atoi.html)、[arithmetic_re_atof.html](../ref/sklangref/arithmetic_re_atof.html)。
- [spec/design-concepts/4-公开API与插件扩展规范.md](../spec/design-concepts/4-公开API与插件扩展规范.md) §3.1（第 61–75 行）。
- [report/轻量化插件开发指南_V1.0Alpha.md](轻量化插件开发指南_V1.0Alpha.md)（第 28–44 行）。
- [report/V0.9Beta用户测试问题记录.md](V0.9Beta用户测试问题记录.md) 第 11 项（关联历史结论）。

### 2.2 实机探测

在 `wsl-gent` 上用 Virtuoso `-nographE` 执行临时 SKILL 探针，临时库与脚本放在 `/tmp/p005_probe/`，未触碰仓库和 `/share/jtliu/GLT_env` 共享测试环境。临时库 `P005LIB/P005CELL` 中建立以下视图：

| 视图名 | viewType |
| --- | --- |
| `schematic` | `schematic` |
| `symbol` | `schematicSymbol` |
| `layout` | `maskLayout` |

探针 P1–P11 的用途：

| 探针 | 内容 |
| --- | --- |
| P1 | 无头下原生 int/float 字段创建、`?value` 类型、`?acceptNil`、程序化赋值、表单实例化/显示；ddHi combo 创建 |
| P2 | `?viewTypes` 省略/单值/多值/nil 时的 `filter` 属性；无头下 combo 表单创建、`hiInstantiateForm`、`ddHiLinkFields`、`hiDisplayForm` |
| P3 | 临时库与多视图；无过滤时 view combo 的 `items` |
| P4 | 多 viewType 过滤、值超出过滤列表的保留行为；普通 `atoi`/`atof` 边界 |
| P5 | 未注册 view type 的警告与“全部无效时过滤失效”行为 |
| P6 | 原生 int/float 字段在现有 `promptWidth=0` 布局下的兼容性 |
| P7 | `?acceptNil t`、`?defValue nil`、`?range` 与程序化赋值 |
| P8 | 严格 `atoi(s t)` / `atof(s t)` 的行为边界 |
| P9 | 当前 `sprintf("%d"/"%f")` 对错误默认值类型的报错（兼容性确认） |
| P10 | `append1(args nil)` 是否保留 nil 参数位 |
| P11 | float 字段 `?value nil` 不配/配 `?acceptNil t` 的值（补齐与 int 的对称实测） |

实机日志开头每次都会出现一条 `load: can't access file ... .virtuoso-bridge/smoketok001/setup/virtuoso_setup.il`，与本调研无关，以下输出摘录已忽略该行。

本次未做 GUI 键盘交互自动化；原生 int/float 字段“输入时限制”的依据是手册描述，实机验证覆盖了 API 创建、无头表单实例化/显示、属性值类型和程序化赋值行为。

---

## 三、Q1：`ddHiCreateViewComboField` 的 `?viewTypes`

### 3.1 手册事实

`ddHiCreateViewComboField` 的签名为：

```lisp
ddHiCreateViewComboField(
  ?name s_fieldName
  [?prompt t_fieldPrompt] [?value t_currentValue] [?defValue t_defaultValue]
  [?callback g_callback] [?editable g_editable] [?enabled g_enabled]
  [?invisible g_invisible] [?nextField g_nextField] [?toolTip t_toolTip]
  [?viewTypes l_viewTypes]
  [?validationType g_validationType] [?highlightType g_highlightType]
) => r_comboField
```

手册对 `?viewTypes` 的说明是“A list of DFII view types (string). The list is used for view-type based filtering in the view combo field. A view is made available for selection only if the view type associated with its master file is a member of the `l_viewTypes` list.”（[chap8.html](../ref/skuiref/chap8.html) 第 4722–4733 行）。

同一节的 Additional Information 还说明 combo field 的 `filter` 属性可用 `list('viewType "schematicSymbol" "schematic")` 设置，且“If you assign `nil` to the filter property, filtering gets turned off on the LCV combo box.”（同文件第 4823–4837 行）。实机也确认 `?viewTypes` 会被转换为 `field->filter = list('viewType ...)`。

补充：`?validationType` 默认为 `'allowExisting`，表示允许 DDPI generator 返回的已有数据。该参数的交互输入行为不在本卡片要求内，是否允许手输列表外视图名需 spec 另行明确。

### 3.2 实机结果

用 P005LIB/P005CELL 的三种视图测试，设置 lib/cell 联动后读取 view combo 的 `items`：

| 用例 | `?viewTypes` | `view->filter` | `items` |
| --- | --- | --- | --- |
| 省略关键字 | — | `nil` | `("layout" "schematic" "symbol")` |
| 传 `nil` | `nil` | `nil` | `("layout" "schematic" "symbol")` |
| 传空列表 | `list()`（即 `nil`） | `nil` | `("layout" "schematic" "symbol")` |
| 单类型 | `'("schematic")` | `((viewType "schematic"))` | `("schematic")` |
| 多类型 | `'("schematic" "schematicSymbol")` | `((viewType "schematic" "schematicSymbol"))` | `("schematic" "symbol")` |
| 三类型 | `'("schematic" "schematicSymbol" "maskLayout")` | `((viewType "schematic" "schematicSymbol" "maskLayout"))` | `("layout" "schematic" "symbol")` |
| 仅 layout view type | `'("maskLayout")` | `((viewType "maskLayout"))` | `("layout")` |
| 仅 view 名称 | `'("layout" "symbol")` | `((viewType "layout" "symbol"))` | 全部三种视图，且有两行警告 |
| 有效 + 无效 | `'("schematic" "bogus")` | `((viewType "schematic" "bogus"))` | `("schematic")` |
| 只有无效 | `'("bogus")` | `((viewType "bogus"))` | 全部三种视图，且有一行警告 |

未注册类型的警告原文（IC6.1.8 实机）：

```text
*WARNING* View-type layout is not registered, and ignored.
*WARNING* View-type symbol is not registered, and ignored.
*WARNING* View-type bogus is not registered, and ignored.
```

即：

- 只要至少有一个注册类型，过滤按有效类型生效，无效类型被忽略；
- 若列表为空或全部类型都没注册，过滤实际关闭，显示全部视图；
- `?viewTypes` 列表匹配的是 view type 字符串，不能用 view 名称替代。

字段值与过滤列表不一致的情况也做了测试：在 `?viewTypes '("schematic")` 下拉列表只有 `schematic` 时，把 `?value` 设为 `"symbol"`，字段 `value` 仍为 `"symbol"`，`items` 为 `("schematic")`。因此插件传入的默认视图若不在允许列表中，控件不会自动纠正。

### 3.3 无头环境观察

在 `virtuoso -nographE` 下（Xvfb 有效），`ddHiCreateViewComboField`/`ddHiCreateLibraryComboField`/`ddHiCreateCellComboField` 创建成功；随后 `hiCreateAppForm` → `hiInstantiateForm` → `ddHiLinkFields` → `hiDisplayForm` 均返回 `t`，读取 `lib->items`/`view->items` 也成功（无 cell 选中时 view items 为空，设置 lib/cell 后返回过滤结果）。

这与 [V0.9Beta问题记录第 11 项](V0.9Beta用户测试问题记录.md) 中“无头环境（-nographE）下 ddHi*ComboField 创建本身即失败”的记录不一致，至少在本环境、本 Xvfb 条件下未能复现。`test/tb/f_ext_interface_tb.il` 目前仍用 `TB_interactive` 门控 combo 相关用例（第 1626 行起的注释与 `TB_comboTestsEnabled`）。建议 `主测试` 复验组合表单在无头下的可用性后再决定是否保留该门控；技术支持未修改测试。

### 3.4 源码现状与影响

- `GLTf_litePlugin_buildField` 的 `'viewName` 分支：[f_ext_interface.il](../src/frontend/f_ext_interface.il) 第 438–441 行，固定 `?viewTypes '("schematic")`。
- `GLTf_litePlugin_createForm` 的内联 `'viewName` 分支：同文件第 555–562 行，同样固定 `?viewTypes '("schematic")`。
- 默认视图：同文件第 535 行当前为 `"schematic"`。
- 现行规范：[4-公开API与插件扩展规范.md](../spec/design-concepts/4-公开API与插件扩展规范.md) 第 75 行也明确写着“现行固定 `viewTypes='("schematic")`”，说明这是当前有意记录的限制，不是实现偶发偏差。

因此，对于需要 `layout`/`symbol` 视图的插件，当前只能拿到 schematic 过滤列表；即使把默认值写成 `"layout"`，下拉中也看不到 `layout`，而字段值又不会被过滤自动清除，存在提交错误视图的风险。

### 3.5 `paramSpecs` 扩展语法建议

#### 推荐形式

把每个参数项扩展为：

```lisp
list(promptLabel type [defaultValue [optionsAlist]])
```

第 4 项是可选的 options 关联表，键用符号，值按选项定义。对 `viewName` 增加 `viewTypes` 选项：

```lisp
;; 旧写法：完全不变，仍然只筛 schematic
list("View" 'viewName "schematic")

;; 全部视图：显式“不过滤”
list("View" 'viewName "layout" list(list('viewTypes 'all)))

;; 多视图类型：必须写 DFII view type，而不是 view 名称
list("View" 'viewName "layout"
     list(list('viewTypes list("maskLayout" "schematicSymbol"))))

;; 只允许 layout 视图
list("View" 'viewName "layout" list(list('viewTypes list("maskLayout"))))
```

解析规则建议：

| 输入形态 | 语义 |
| --- | --- |
| 2/3 元旧项（无第 4 项） | 保持旧行为：`'viewName` 仍传 `'("schematic")` |
| 有 options 但无 `viewTypes` 键 | 保持旧行为：`'viewName` 仍传 `'("schematic")` |
| `viewTypes` 值 `'all` | 明确“不要传 `?viewTypes`”，即关闭过滤，显示全部视图 |
| `viewTypes` 值为字符串列表 | 传入 `ddHiCreateViewComboField(?viewTypes <list>)` |
| `viewTypes` 值为 `nil` 或其他类型 | 建议在注册/建表时给出明确错误，或至少记录警告；不要静默升级为“全部视图” |

之所以建议用显式 `'all` 而不是用“省略/传 nil”表达全部视图，是因为**省略必须继续表示旧行为（仅 schematic）**，需要保留向后兼容；如果 spec 更希望用 `list('viewTypes nil)` 表示全部视图，则实现必须用 `assoc` 判断键是否存在，不能只用 `GLTi_assocGet`（它无法区分“未提供”与“显式 nil”）。

对现存的 2/3 元 `paramSpecs`，新代码应保持原有行为；对旧版 GL_Tools，第 4 项本来会被 `nth(0..2)` 忽略，因此不会因语法直接崩溃，但会按旧版规则只筛 schematic。文档应注明“使用 `viewTypes` 选项需要新版本”，避免插件降级时出现“没有报错但过滤没生效”的误会。

#### 兼容性、校验与默认值

- **旧插件零改动**：不传第 4 项时行为、字段类型、Run 传参均不变。
- **默认值规则**：当前 `viewName` 在不传 default 时回落 `"schematic"`。若插件提供了自定义 `viewTypes` 且其中不含 `schematic`，又没显式给 default，继续回落 `"schematic"` 会让字段初值落在列表之外。建议 spec 明确规则：自定义 `viewTypes` 且无 default 时，默认取 `""` 或当前编辑 cellView 的 viewName（仅当其 viewType 在允许列表中）；不要默认一个不在列表内的值。至少在指南示例中要求同时给出 default。
- **类型校验**：`viewTypes` 应是 `'all` 或字符串列表；list 中包含未注册 view type 时，HI 只会打印警告并在极端情况下关闭过滤。建议 GL_Tools 在表单创建/注册时对明显非法值给出日志警告，避免用户误以为过滤生效；若无法在 SKILL 侧查询注册表，则至少在文档和测试中固化常见误配。
- **错误表述**：文档中给出“视图名 → DFII view type”的常见映射，避免把 `layout`/`symbol` 当 view type：

| 目标视图 | 视图名 | 应填的 viewType |
| --- | --- | --- |
| 原理图 | `schematic` | `schematic` |
| 符号 | `symbol` | `schematicSymbol` |
| 版图 | `layout` | `maskLayout` |

- **可选后续选项**：同一 options 机制可继续承载数值字段的 `'range`、`'acceptNil`、`'format` 等，不需要再次改变 `paramSpecs` 的项数；本卡片暂只要求 `viewTypes`。

#### 备选方案评估（不推荐）

| 方案 | 优点 | 问题 |
| --- | --- | --- |
| 第 4 项直接放 viewTypes 列表 | 语法短 | 无扩展位；后续数值 range 等无法统一，且与 options 关联表语义不一致 |
| 新增独立 `GLT_litePlugin` 关键字参数 | 顶层可见 | 只能全局配置，无法为多个 `viewName` 参数分别指定；改变公开 API |
| 新增类似 `'viewNameAny` 的类型 | 向后兼容 | 只能表达“全部视图”，无法表达多视图类型组合；类型表膨胀 |
| 默认改为不过滤，不再传 `?viewTypes` | 对版图/符号最方便 | 现有插件从“只选 schematic”变为可选全部视图，行为变化，不满足向后兼容要求 |

### 3.6 需 `spec设计` 决策的点

1. 是否进入下一版 Spec 迭代（若进入，建议正式增加 `paramSpecs` 第 4 项 options 机制）。
2. “全部视图”用 `'all` 还是键存在但值为 `nil`；以及旧版忽略第 4 项时的兼容说明。
3. 自定义 `viewTypes` 且 `default=nil` 时的默认值规则。
4. 是否接受/提示“视图名当 viewType 用”的常见误配；是否提供视图名到 viewType 的别名（本报告建议不隐式改名，文档给映射表即可）。
5. 是否本轮就支持数值字段的 `range` 等 options（或只先解决 `viewTypes`）。

---

## 四、Q2：数值参数的 HI 原生字段 vs 字符串框前置校验

### 4.1 当前实现与实机行为

当前实现：

```lisp
;; GLTf_litePlugin_buildField
('int
  hiCreateStringField(?name fieldSym ?prompt label
    ?value if(default then sprintf(nil "%d" default) else "")
    ?editable t ?enabled t))

;; GLTf_litePluginRunCB
('int     if(stringp(raw) then atoi(raw) else raw))
('float   if(stringp(raw) then atof(raw) else raw))
```

（[f_ext_interface.il](../src/frontend/f_ext_interface.il) 第 420–429、667–668 行。）

SKILL 手册与实机一致：不带第二个参数的 `atoi`/`atof` 按 C 的 `strtol`/`strtod` 语义只解析数字前缀，不是整串严格校验；带第二个参数 `t` 时才拒绝尾随非数字字符（前导空白仍可能被接受）（[atoi 手册](../ref/sklangref/arithmetic_re_atoi.html) 第 61–93、123–134 行；[atof 手册](../ref/sklangref/arithmetic_re_atof.html) 第 61–93、123–134 行）。

实测结果：

| 输入 | `atoi(s)` | `atoi(s t)` | `atof(s)` | `atof(s t)` |
| --- | --- | --- | --- | --- |
| `""` | `nil` | `nil` | `nil` | `nil` |
| `"abc"` | `nil` | （未测；手册为 nil） | `nil` | （未测；手册为 nil） |
| `"12abc"` | `12` | `nil` | — | — |
| `"3.14xyz"` | — | — | `3.14` | `nil` |
| `"12.9"` | `12` | `nil` | — | — |
| `"12"` | `12` | `12` | — | — |
| `" 12"` | `12` | `12` | — | — |
| `"12 "` | — | `nil` | — | — |
| `"+5"` / `"-5"` | — | `5` / `-5` | — | — |
| `"0x10"` | — | `nil` | — | — |
| `"1e3"` | — | — | `1000.0` | `1000.0` |
| `".5"` | — | — | — | `0.5` |
| `" 2.5"` | — | — | `2.5` | `2.5` |
| `"2.5 "` | — | — | — | `nil` |
| `"nan"` | — | — | — | `nan` |
| `"inf"` | — | — | — | `inf` |

其中 “未测” 表示本组探针未覆盖；其余均为 P4/P8 的实机结果。值得注意的几点：

- 当前代码在非法输入时得到 `nil`，随后 `append1(args nil)` 会保留参数位（P10：`append1(nil nil)` 得到 `(nil)`，长度为 1），最终可能把 `nil` 传给本应接收整数的目标函数，触发目标函数自身的错误或静默错误行为。
- `atoi("12.9")` 会截断为 12，`atoi("12abc")` 会计为 12，`atof("3.14xyz")` 会计为 3.14；这些属于“没有报错但参数被悄悄改变”的情况。
- 严格模式 `t` 可拒绝尾随杂字符，但**前导空白仍被接受**，`atof` 还会接受 `nan`/`inf`；若业务要求整数或有限数，仍需额外检查。
- 原卡片中的“非法输入会静默转 0”在本环境不成立。建议在卡片复核时把该表述改为“非法输入得到 `nil`，合法前缀会被静默截断”，以免后续测试按错误预期编写。

### 4.2 HI 原生字段的实机行为

手册：`hiCreateIntField`/`hiCreateFloatField` 分别只接受整数/浮点输入，支持 `?acceptNil`、`?range`、`?format` 等（[chap8.html](../ref/skuiref/chap8.html) 第 10895–10921、9227–9265 行；`?range` 见第 11118–11130、9436–9450 行）。

实机探针结果：

| 操作 | 结果 |
| --- | --- |
| `hiCreateIntField(?value 2)` | 返回 `intStruct`，`->value` 为 `2`，`type` 为 `fixnum` |
| `hiCreateFloatField(?value 3.14)` | 返回 `floatStruct`，`->value` 为 `3.14`，`type` 为 `flonum` |
| `hiCreateIntField(?value "10")` | 报 `*Error* hiCreateIntField: Type error - value should be an integer or nil` |
| int/float `?value nil`，未配 `?acceptNil t` | `->value` 分别为 0 / 0.0（P1、P11 实测） |
| int/float `?value nil ?acceptNil t` | `->value` 为 `nil` |
| int/float 放进 `hiCreateAppForm`，`promptWidth=0` | 表单创建成功；`hiInstantiateForm`、`hiDisplayForm` 均成功；`->prompt` 保留 |
| 表单创建后读取字段值 | 分别是 `fixnum`/`flonum`，不是字符串 |
| 程序化 `intF->value = "abc"` | 值变成字符串 `"abc"`，控件不拦（仅用户输入受控件约束） |
| 程序化 `intF->value = 9`，字段 `?range list(0 5)` | 仍为 9；范围也不是程序化赋值时的强制器 |
| `if(0 ...)` | 在 SKILL 中 0 为 truthy，当前 `if(default ...)` 对默认值 0 不会误判为空 |
| `sprintf(nil "%f" 10)` | 报格式与数据类型不匹配（当前 `'float` 若收到整数默认值会在建表时报错）；`sprintf(nil "%d" "10")` 同样报错 |

`if(0 ...)` 与 `sprintf` 两条与“换原生字段”没有本质冲突，但提醒：**当前实现对默认值的类型假设已经比较严格**，新实现也应在建表前明确 `'int` 默认必须是整数、`'float` 默认必须是浮点（或先做规范化），并在文档中说明。

无头兼容性结论：**已实测可用**。在 `virtuoso -nographE` 下，原生 int/float 字段可以创建、放入表单、实例化并显示，且属性读取正常；现有 litePlugin 布局的 `promptWidth=0` 也不需要额外变更。相比 combo 字段，数值字段不依赖 DD 数据生成器，因此不存在应先探测环境再测试的硬阻断。

### 4.3 方案对比

| 维度 | HI 原生 `hiCreateIntField`/`hiCreateFloatField` | 字符串框 + 前置校验 |
| --- | --- | --- |
| 输入时校验 | 控件按整数/浮点类型限制输入，可设 `?range`、`?format`；由 HI 拦截（手册行为） | 用户可输入任意字符串，只能在 Run 时校验/报错 |
| 转化语义 | 属性值本身就是 `fixnum`/`flonum`（或 `nil`），无需解析文本 | 需要自己调用 `atoi`/`atof`（严格模式可更准确）并处理 `nil`/前缀/截断 |
| 空值语义 | `?acceptNil t` 时空输入为 `nil`；不配时 `?value nil` 会得到 0，需要注意与旧行为对齐 | 空串经 `atoi`/`atof` 得到 `nil`，与现状一致 |
| 范围/格式 | 原生支持 `?range`、`?format`，但仅对用户输入生效；程序化赋值不拦 | 需要自行实现范围与格式检查；错误提示可完全自定义 |
| 无头测试 | 已实测可用；创建快，值类型直接断言 | 天然可用；但需要通过“设字符串再调 Run 回调”来模拟非法输入，而且可能无法复现真实用户输入路径 |
| 兼容性 | 字段类型从字符串变为数值；已有测试若检查字符串值需同步更新；插件侧目标函数拿到的仍是数值/nil | 对现有表单/测试完全兼容；只需改转换逻辑 |
| 实现复杂度 | 低到中：改 2 个字段构造分支，Run 回调补齐类型/空值校验 | 中：需要实现解析、范围、错误反馈及对应测试 |
| 错误反馈 | 输入阶段由 HI 阻断，Run 阶段仍可能有 `nil`（空值/程序化赋值）需要处理 | 可在 Run 时弹窗/日志提示；项目已有 `GLTf_showWarningDialog` 可复用（[f_widget_wrappers.il](../src/frontend/f_widget_wrappers.il) 第 25–31 行，先于 `f_ext_interface.il` 装配） |
| 用户可见变化 | 非法输入被拒；float 默认显示格式可能更自然 | 与当前输入体验一致，但错误只在点 Run 时出现 |

### 4.4 推荐意见

**推荐：原生数值字段 + Run 回调防御性校验。**

建议最小实现语义：

1. `'int` 创建 `hiCreateIntField`，`'float` 创建 `hiCreateFloatField`；保留 `?prompt`、`?editable t`、`?enabled t`。
2. 默认值按现有规则解析后传给 `?value`；当列表项没有默认值（`nil`）时，用 `?acceptNil t ?value nil` 保持“空字段 → `nil`”的现状。若 spec 希望空字段报错，再通过 options 引入 `acceptNil`/`required` 之类的显式配置，不要静默改变默认。
3. `GLTf_litePluginRunCB` 继续让数值直接通过；若拿到字符串（例如测试直接设置值或旧代码路径），使用 `atoi(raw t)` / `atof(raw t)`，并在返回 `nil`、范围外或 `atof` 结果为 `nan`/`inf` 时按 spec 规定的错误路径处理，避免把非法值传给用户函数。
4. 默认值类型在建表前校验或规范化；`'float` 收到整数默认值时不要直接 `sprintf("%f")`（当前会报错），应该先 `float(...)` 或明确报“默认值类型不匹配”。

**低风险备选（若本轮不想改控件类型）**：保留字符串框，但把转换改为严格模式 `atoi(raw t)`/`atof(raw t)`，并检查返回 `nil` 后中止本次调用并给出提示。该方案改动小、不会改变已有控件和测试结构，但仍没有输入时的拦截和原生 `?range` 能力。建议作为过渡修补，方向仍推荐原生字段。

### 4.5 对测试的影响（供主测试参考）

- 采用原生字段后，现有 `TB_test_litePlugin_form_all_types` 等只检查字段存在性的用例预期不受影响；涉及字段值的用例应改为断言 `fixnum`/`flonum`，而不是字符串。
- 建议补充：
  - 原生 int/float 字段在 `-nographE` 下创建、实例化、显示及值类型断言；
  - `?value nil` 未配/配 `?acceptNil t` 两种语义；
  - 默认值类型不匹配（整数默认传给 float 等）时的行为；
  - Run 回调：空值、字符串回退、严格 `atoi/atof` 拒绝 `"12abc"`、截断拒绝、`nan/inf`、越界。
- combo 侧：建议按 §3.2 的用例建立无头 view items 断言（无过滤/单类型/多类型/无匹配类型），并复验当前 `TB_interactive` 门控是否仍然必要。测试脚本所有权在 `主测试`，本报告不提供修改后的 TB 文件。

---

## 五、改动落点建议（不由技术支持实施）

| 位置 | 建议改动 | 归属 |
| --- | --- | --- |
| `src/frontend/f_ext_interface.il` `GLTf_litePlugin_buildField` | `'int`/`'float` 改用原生字段；`'viewName` 从 options 取 `viewTypes` | 主设计 |
| 同文件 `GLTf_litePlugin_createForm` | 解析 `paramSpecs` 第 4 项 options；内联 `'viewName` 构造使用 options；自定义 `viewTypes` 且无 default 时按 spec 规则处理默认值 | 主设计 |
| 同文件 `GLTf_litePluginRunCB` | 非法/空值/范围检查；严格 `atoi(raw t)`/`atof(raw t)` 回退；数值直通 | 主设计 |
| `spec/design-concepts/4-公开API与插件扩展规范.md` §3.1 | 更新 `paramSpecs` 语法、viewTypes 语义与默认值规则；补充数值字段控件/转换口径 | spec设计 |
| `report/轻量化插件开发指南_V1.0Alpha.md`（及必要的用户手册） | 更新 `'int`/`'float`/`'viewName` 控件说明，加入 viewType 映射与 options 示例 | 文档维护方（`spec设计`/`运维` 按权限） |
| `test/tb/f_ext_interface_tb.il` | 增补/调整无头用例；评估 combo 门控 | 主测试 |
| `release/GL_Tools.il` | 源码合入后由构建发布责任方重新装配 | 运维/构建发布 |

> 技术支持仅提供以上落点建议，未修改任何源码、规范、测试或发布产物。

---

## 六、风险与开放问题

| 风险/问题 | 影响 | 建议 |
| --- | --- | --- |
| `?viewTypes` 写入视图名而非 view type | 过滤无效；全部无效时下拉变全部视图，且仅有警告 | 文档给出映射表；在 GL_Tools 侧尽可能校验/告警；测试覆盖 `layout`/`symbol` 误配 |
| 自定义 `viewTypes` 与默认 `"schematic"` 不匹配 | 字段初值不在列表内；Run 可能传入非法视图 | spec 明确默认值规则；示例要求同时提供 default |
| 旧版 GL_Tools 忽略 `paramSpecs` 第 4 项 | 新语法不报错但过滤不生效 | 文档标注最低版本；发布说明提示 |
| 卡片“非法输入转 0”与实际 `nil` 不一致 | 测试/复核预期偏差 | 修正卡片表述与测试断言 |
| 原生字段程序化赋值不受控件校验 | 测试或其他代码直接设非法值仍可能流入 Run | RunCB 防御性类型/范围校验 |
| `?range` 仅约束用户输入 | 程序化赋值越界不会报错 | 不依赖控件做最终安全边界；RunCB 补检查 |
| 无头 combo 门控可能掩盖覆盖 | 新增 viewTypes 行为缺少自动化保护 | 主测试复验无头可行性，再决定门控去留 |
| 数值默认类型严格性（如 int 默认值传给 float） | 建表阶段直接报错 | spec 定义类型约束或实现规范化并加测试 |

开放问题：

1. 原有 `viewName` 默认 `schematic` 在新 version 是否仍作为缺省（本报告建议保留，以兼容旧插件）。
2. 是否要对 `viewName` 支持“当前编辑 cellView 的视图”作为缺省。
3. 数值字段错误提示走 CIW 日志、弹窗还是保持 `apply` 失败；无头测试如何断言。
4. 是否把 `range`/`acceptNil`/`format` 纳入本轮 options，或仅预留扩展。

---

## 七、验收对照

- [x] 在 `report/` 提交调研报告（含实机/手册证据与向后兼容方案建议）
- [ ] 结论反馈给 `spec设计`，明确是否进入下一版 Spec 迭代 —— 已通过 P-005 卡片交接（状态改为待规范评审，当前责任人交 `spec设计`），待其给出结论。

---

## 附录 A：实机复现环境与关键命令

环境：`wsl-gent`，Cadence Virtuoso IC6.1.8-64b.500.34，Xvfb `127.0.0.1:150`。

```bash
ssh wsl-gent
export DISPLAY=127.0.0.1:150
mkdir -p /tmp/p005_probe
cd /tmp/p005_probe
printf 'DEFINE P005LIB /tmp/p005_probe/P005LIB\n' > cds.lib
virtuoso -nographE -replay probeN.il -log /tmp/p005_probe/probeN.log
```

临时库/视图由 SKILL 创建，核心逻辑如下（P3/P4）：

```lisp
(dbCreateLib "P005LIB" "/tmp/p005_probe/P005LIB")
(ddUpdateLibList)
(dbOpenCellViewByType "P005LIB" "P005CELL" "schematic" "schematic" "w")
(dbOpenCellViewByType "P005LIB" "P005CELL" "symbol" "schematicSymbol" "w")
(dbOpenCellViewByType "P005LIB" "P005CELL" "layout" "maskLayout" "w")
```

viewTypes 过滤的探针核心（P4/P5）：

```lisp
libF  = ddHiCreateLibraryComboField(?name libSym ?prompt "Library" ?value "" ?defValue "")
cellF = ddHiCreateCellComboField(?name cellSym ?prompt "Cell" ?value "" ?defValue "")
viewF = ddHiCreateViewComboField(?name viewSym ?prompt "View" ?value "" ?defValue ""
                                  ?viewTypes viewTypes)
form = hiCreateAppForm(?name formSym ?formTitle "P005"
         ?dialogStyle 'modeless ?dontBlock t ?buttonLayout 'Empty
         ?fields list(list(libF 20:20 700:30 60)
                      list(cellF 20:60 700:30 60)
                      list(viewF 20:100 700:30 60)))
hiInstantiateForm(form)
ddHiLinkFields(get(form libSym) get(form cellSym) get(form viewSym))
hiDisplayForm(form)
get(form libSym)->value  = "P005LIB"
get(form cellSym)->value = "P005CELL"
get(form viewSym)->items   ;; 读取实际过滤结果
```

数值字段探针核心（P1/P6/P7）：

```lisp
intF   = hiCreateIntField(?name 'i ?prompt "Int" ?value 2 ?acceptNil t)
floatF = hiCreateFloatField(?name 'f ?prompt "Float" ?value 3.14 ?acceptNil t)
intF->value    ;; => 2，type fixnum
floatF->value  ;; => 3.14，type flonum
;; 无头下可放入表单、hiInstantiateForm、hiDisplayForm
```

严格转换探针（P8）：

```lisp
atoi("12abc")      ;; => 12
atoi("12abc" t)    ;; => nil
atoi("12.9" t)     ;; => nil
atof("3.14xyz" t)  ;; => nil
atof("1e3" t)      ;; => 1000.0
```

> 探针 P1–P11 的完整脚本和日志位于测试机 `/tmp/p005_probe/`（临时留存，不属于仓库交付物）。上述摘录覆盖了报告引用的关键结论。
