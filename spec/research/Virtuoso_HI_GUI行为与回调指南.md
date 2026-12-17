# Virtuoso HI GUI 行为与回调指南

> 性质：Research（背景参考，非 Normative；与 `spec/design-concepts/` 冲突时以规范为准）
> 版本：v1.0（调研稿） · 2026-12-16
> 面向：主设计、插件开发者
> 适用：Virtuoso IC618（IC6.1.8-64b.500.34）与 IC231（IC23.1-64b.ISR13.25）
> 手册依据：[skuiref chap1](../../ref/skuiref/chap1.html)（回调类型/函数对象）、[chap5](../../ref/skuiref/chap5.html)（对话框）、[chap8](../../ref/skuiref/chap8.html)（表单、字段、生命周期 API）
> 实机依据：IC618/IC231 `-nographE` 探针 + Xvfb + openbox + xdotool 交互探针；探针与原始日志暂存 `/tmp/p009_probe/`（非交付物）
> 关联卡片：[P-009](../../test/bugs/未关闭/P-009-research-virtuoso-hi-gui-callbacks-and-lifecycle.md)
> 前序证据：[P-006 调研报告](../../report/P-006_调研报告_src代码瘦身与重构可行性.md)（字段修改/回调级联、通用字段访问等探针）
> 未验证：IC617；本轮只覆盖 IC618/IC231。

**证据标记**：`[手册]` 表示仅依据官方文档、未单独做交互复测；`[IC618]` 表示只在 IC618 上实测。正文中的实机参数/行为主要来自本轮 IC618/IC231 探针；完整复测项见 §6.1，未在 IC231 复测项见 §6.2。

## 0. 一页结论（给实现者）

1. **回调格式优先用符号或函数对象**；不要依赖字符串回调接收自动参数。字符串表达式通常按 SKILL 直接求值，且某些字段/选项会把“不带括号的字符串”当函数名另行传参，行为不统一。
2. **不要给同一个 type-in 字段同时绑定 `?modifyCallback` 和 `?callback`**：实测敲一个键就会触发 `modifyCallback` 后立即触发 `callback`，不等失焦；如果 `callback` 再回写该字段，会形成事件级联。P-006 GUI1 曾记录到一次输入产生 **792 对 MOD/BLUR 事件**。本项目继续坚持“Submit 入口规范化、字段不挂失焦回调”。
3. **程序化赋值也会触发回调**：`hiInstantiateForm` 后，用 `form->field->value = ...` 会触发该字段的 `?callback`/`?modifyCallback`（即使表单尚未显示）。不能把回调当成纯用户事件；回调内不要写回自身或触发自身。
4. **程序化操作必须用实例化后的表单句柄**：`hiCreateStringField` 返回的 `stringStruct`/`hiCreateTabField` 返回的 `scrollRegionStruct` 不能当作实例化字段使用。实测给创建句柄的 `.value` 写值，要么不触发回调（StringField），要么根本不影响表单（TabField）。请用 `form->field` 或通用路径 helper。
5. **按钮/表单回调的参数并不统一**：`hiCreateButton` 的符号/函数对象回调收到 `(字段, 表单)`；表单级回调的符号只收到 `(表单)`；BooleanButton 符号只收到 `(值)`；TabField 符号回调不传参；ReportField 的符号回调收到字段名与数据。不能假定 `o_field` 永远在第一个参数。
6. **表单默认在回调前 unmapped**：默认 `?unmapAfterCB nil` 下，OK/Cancel 先 unmapped（Cancel 还会回滚字段到上次保存值）再调用回调；Apply 不 unmapped。`hiInFormApply(form)` 实测 Apply 为 `t`，OK/Cancel 为 `nil`。
7. **`?dontBlock t` 下单实例复用安全**：`hiDisplayForm` 立即返回 `t`；连续调用两次仍只有一个窗口。用 `hiIsForm` 判断对象有效、`hiIsFormDisplayed` 判断当前是否显示；不要用 `hiGetCurrentField` 判断显示状态。
8. **不要在回调里调用 `hiFormCancel`/`hiFormDone`，也不要在回调里删除表单**：已关闭表单再次调用 `hiFormCancel`/`hiFormDone` 会重新执行回调；在 modeless 表单取消回调里调用 `hiDeleteForm` 实测返回 `t` 并真正删除（与手册“回调内返回 nil”的说明不一致）。`hiDeleteForm` 只在表单未显示、回调栈已退出时由所有者调用。
9. **对话框返回值**：`hiDisplayAppDBox` 模态时，OK/Yes/Close 返回 `t`、No/Cancel 返回 `nil`、YesNoCancel 的 Cancel 返回 `'cancel`；UserDefined 模态按钮返回按钮序号（无回调时）。**没有内置 Retry 布局**；“重试”用 `UserDefined` + `"Retry"/"Cancel"`。`modeless` 对话框立即返回 `t`，后续选择必须用回调处理。
10. **弹窗不要放在 `modifyCallback` 里做逐键校验**：模态对话框会阻塞当前回调，且每次键入都可能再次弹出。Button callback 内弹窗可用；OK 的 Done callback 在默认 unmap 行为下发生在表单关闭之后，不能靠它阻止关闭。
11. **TabField 的页号从 1 开始**；禁用当前页会自动跳到其他可用页并触发 callback；页/字段的 `enabled` 是独立属性。
12. **IC618 与 IC231 在本轮实测范围内没有观察到版本差异**；未复测项与本轮发现的手册/实现差异见 §6。

## 1. 证据口径与术语

### 1.1 环境与方法

| 项目 | 内容 |
| --- | --- |
| IC618 | `IC6.1.8-64b.500.34` |
| IC231 | `IC23.1-64b.ISR13.25` |
| 主机 | `wsl-gent`；独立 Xvfb 显示 `:193` + openbox；交互用 xdotool |
| 手册 | `ref/skuiref/`（IC6.1.8，2023-05） |
| 探针类型 | `-nographE -replay` 程序化探针；Xvfb + xdotool 鼠标/键盘探针 |
| 未验证 | IC617；真实物理键盘的 `g_sourceOfChange` 行为；阻塞式 `hiDisplayForm` 的返回值 |

- 原始探针脚本与日志在 `/tmp/p009_probe/`，不纳入仓库；探针只创建临时表单，没有修改项目源码/测试。
- 本轮覆盖矩阵见 §6.1 与附表。
- 程序化记录的例值来自 `form->field->value = ...`；键盘输入来自鼠标点击后 `xdotool type`。
- 在 Xvfb + xdotool 环境中，键盘输入触发的 type-in `modifyCallback` 也记录为 `g_sourceOfChange=t`（手册语义是 `t`=程序改写、`nil`=用户动作）。这是自动化环境差异；不要把 `g_sourceOfChange` 当作区分真实用户/程序写入的可靠依据。

### 1.2 术语

- `F`：字段句柄。
- `S`：字段所在的 scope（表单、tab page 或 scroll region）。
- `T`：最新文本；`latest`：最新值（键入/程序写入时的值）。
- `src`：`g_sourceOfChange`。
- `V`：BooleanButton 的值。
- `name`：字段名符号（不是字段句柄）。
- `sel`：ReportField 被选中的行索引列表。
- `idx`：ReportField 被双击的行索引。
- `(F S)` 表示按位置传给回调的两个参数 `F`、`S`；不是列表构造。

## 2. 控件回调格式与触发时机

### 2.1 总则

- **符号回调**：`'fn`，在全局环境按固定参数调用。
- **函数对象回调**：`lambda(...)` / `nlambda(...)`（本轮用 `lambda((@rest args) ...)` 接受并记录实际参数）；同样按固定参数调用。
- **字符串回调**：字符串被作为 SKILL 表达式求值，**不会自动接收 `o_field`/`g_scope`**；少数字段会把不带括号的字符串解释为函数名并传参数（见矩阵）。需要参数时优先用符号/函数对象。
- 控件自带的回调签名不一致，尤其是 BooleanButton、TabField、ReportField；不要从其他字段类推。

### 2.2 控件矩阵

| 控件 / 选项 | 符号回调 | 函数对象回调 | 字符串回调 | 触发时机 |
| --- | --- | --- | --- | --- |
| `hiCreateStringField` / `hiCreateFileSelectorField` · `?callback` | `(F S)` | `(F S)` | 0 参数（`"fn"` 与 `"fn()"` 均实测为 0 参数） | 失去焦点；选择任一表单按钮时也触发[手册]；用实例化表单句柄程序化改值时也立即触发 |
| 同上 · `?modifyCallback` | `(F S T src)` | `(F S T src)` | 裸函数名 `"fn"`：`(name T src)`；表达式 `"fn()"`：函数实际被调用（0 参数）后出现 `*Error* eval: not a function - '<fieldName>`，赋值失败 | 每次键入（在改动显示前）；程序化改值 |
| `hiCreateIntField` / `hiCreateFloatField` · `?callback` | `(F S)` | `(F S)` | 0 参数 | 失去焦点；程序化改值 |
| 同上 · `?modifyCallback` | `(F S latest src)`（实测会触发） | `(F S latest src)`（实测会触发） | 未测；不要使用 | [手册] 明文建议不要在 Int/Float 上使用该选项；实测在键入和程序化改值时会触发，但不应依赖 |
| `hiCreateBooleanButton` · `?callback` | `(V)` | `(F S V)` | 裸函数名：`(V)`；带括号表达式：0 参数 | 点击；程序化改值 |
| `hiCreateButton` · `?callback` | `(F S)` | `(F S)` | 0 参数（裸名/带括号均实测） | 点击 |
| `hiCreateReportField` · `?callback` | `(name sel)` | `(F S sel)` | 裸函数名：`(name sel)`；带括号表达式：0 参数 | 选中；开启 `?enableDeselectCB t` 时取消选择也触发；程序化 `value` 赋值始终触发（手册并实测） |
| `hiCreateReportField` · `?doubleClickCB` | `(name idx)` | `(F S idx)` | 0 参数（手册；带括号表达式实测 0 参数） | 双击；若改变了选中行，先触发 `?callback`，再触发 `?doubleClickCB` |
| `hiCreateTabField` · `?callback` | `()`（0 参数） | `(F S)` | 0 参数（裸名/带括号均实测） | 切页：程序化 `value` 赋值；禁用当前页时自动切页；用户切页[手册] |
| `ddHiCreate*ComboField` · `?callback` | `(F S)` | `(F S)` | 裸函数名：0 参数 | 程序化改值（实测）；[手册] 键入值在失焦时触发、下拉选择立即触发 |
| `hiCreateStringField` · `?focusInCallback` | `(F S)` | 未测 | 未测 | 字段获得焦点时立即触发（IC618） |

补充：

- `ReportField` 的符号回调第一个参数是 `name`（字段名符号），不是字段句柄；`TabField` 的符号回调则完全没有参数。如果需要操作字段对象，请用函数对象回调或函数内自行解析。
- 本轮的 ReportField 双击符号回调实测第一个参数为符号 `name`；手册文字写的是 string。实现时把它当作“字段名”即可，不要依赖其具体类型。
- `hiCreateButton` 的旧工程注释（[test/tb/nanotest/nanotest_build_plugin.il](../../test/tb/nanotest/nanotest_build_plugin.il) 中“symbol → 仅 r_form 一个参数”）与实测不一致：IC618/IC231 下 `hiCreateButton` 的 `?callback` 符号/函数对象收到 `(F S)` 两个参数。表单级按钮（`?buttonLayout` 里的自定义按钮）仍按手册只收 `(form)`。
- `?focusInCallback` 手册列为 type-in 字段可用；本轮只对 StringField 做了符号回调复测，其他控件未逐一复测。

### 2.3 触发时机、程序化写入与事件顺序

1. **type-in 字段**：
   - `?modifyCallback` 在每次键入、内容尚未显示时触发；`?callback` 在失去焦点或点击按钮时触发。
   - 在 `hiInstantiateForm` 之后，用 `form->field->value = ...` 赋值会立即触发回调；在表单未显示时也会触发（实测 `?callback` 与 `?modifyCallback` 都可能触发）。在已显示表单上再次验证，同样触发。
   - 同时绑定 `?modifyCallback` 与 `?callback` 时，键入过程中 `callback` 被提前调用（每个键一次）。若 `callback` 内写回字段，会持续产生新事件；P-006 GUI1 记录到一次输入 792 对 MOD/BLUR（1,585 行日志）后才手工终止。
   - `?modifyCallback` 返回 `t`（允许）、`nil`（拒绝并保留旧值）或字符串（替换当前值）——[手册]；实测返回 `nil` 时，松开对话框后字段内容回退为旧值。
2. **BooleanButton**：点击即触发，不等待失焦；程序化 `value` 赋值也触发。符号回调只拿到 `V`，若多个按钮共用一个回调将无法区分来源。
3. **hiCreateButton**：点击即触发；没有重入或失焦等待。点击表单按钮也会触发 type-in 字段的 `?callback`[手册]（本轮未单独隔离它与按钮 callback 的先后顺序）。
4. **ReportField**：单击/选择、取消（需开启）、双击都会走 `?callback`；双击一个新行时先收到 `?callback (name (idx))`，再收到 `?doubleClickCB (name idx)`。对 `value` 属性赋值**总是**触发 `?callback`[手册，实测]；若要无回调地改选择，用 `hiReportSelectItem`/`SelectItems`/`SelectAllItems` 的 `g_notify = nil`[手册]。
5. **TabField**：程序化 `value` 赋值会触发；把当前页的 `enabled` 置为 `nil` 时，会自动切换到其他可用页并再次触发；禁用非当前页不会切换。见 §4.2。
6. **ComboField**：程序化改值立即触发；用户键入值/下拉选择的时机见上表 [手册]。本轮没有复测下拉交互。
7. **表单级回调**：`hiCreateAppForm` 的 `?callback` 在 Apply/OK 时调用第一个回调，在 Cancel 时调用第二个；显示/回调时机见 §3。注意 `?callback` 的符号回调只收到表单，不是字段/scope。

### 2.4 `sourceOfChange` 与自动化

- [手册] `g_sourceOfChange` 的语义：`t` = 通过程序改变字段值；`nil` = 用户动作。
- 实测在 Xvfb + xdotool 的键盘输入下，type-in 字段的 `g_sourceOfChange` 仍为 `t`。这可能是合成输入被 HI 视为程序写入；不要把该标志作为“是否真人输入”或“回调安全”的判断条件。
- 若要避免程序化赋值触发回调，不要依赖 `g_sourceOfChange`，而应改变调用路径（不要赋值）、用专用 API（如 ReportField 的 `notify=nil` 选择接口），或加显式重入保护。

### 2.5 已知雷区清单

- **同一字段混用 `?modifyCallback` 与 `?callback`**：严禁在同一个 type-in 字段上让二者都做会产生副作用的处理；callback 会在键入时提前触发。项目规范也要求不恢复字段级失焦规范化。
- **在回调内回写自身字段**：手册直接警告会递归；P-006 已实测形成事件级联。回调只读或只改其他字段，且要有重入保护。
- **字符串 modify 表达式**：`"fn()"` 在 type-in modify 上有实测错误；`?modifyCallback` 如需字符串形式，只使用裸函数名（并接受其参数不含 scope 的差异）；更好的选择是符号/函数对象。
- **程序化赋值 + 回调**：表单回填、Defaults、重置、程序化状态同步都可能触发回调；写值前检查该字段是否绑了回调、是否需要 guard。ReportField 的 `.value` 赋值尤其如此。
- **创建句柄与实例句柄混用**：详见 §3.4；用 `hiCreate*` 时拿到的句柄不等于 `form->field` 行为，不能据此断言回调不会触发。
- **Boolean/Tab 符号回调缺上下文**：BooleanButton 符号回调只有 `V`；TabField 符号回调 0 参数。多个同类控件共用一个符号回调时，无法知道是哪一个控件；用函数对象、按字段绑不同函数，或闭包/表查上下文。
- **`hiGetCurrentField` 不是显示检查**：IC618 在 `hiIsFormDisplayed=nil` 的 Done 回调中它仍返回了字段名；不要用它判断表单/焦点是否仍在。IC231 未单独复测。
- **控件回调与表单按钮回调不同**：`hiCreateButton` 的 `(F S)`、自定义布局按钮的 `(form)`、表单的 `(form)` 不要混用。

## 3. `hiCreateAppForm` 生命周期与按钮行为

### 3.1 按钮/关闭动作的实测映射

测试表单：`?dialogStyle 'modeless ?dontBlock t`，按钮布局 `'(OKCancelApply (Defaults P009_defaultsCB))`，`?callback list('P009_doneCB 'P009_cancelCB)`；OK/Apply/Cancel/Defaults/X 的按钮点击两版本均复测。

| 触发器 | 按钮机制 / 调用 [手册] | 实测回调与状态 |
| --- | --- | --- |
| `OK` | `hiFormDone` → unmaps/saves → 第一个 form callback（okAction） | 回调收到 1 个参数（form）；`hiIsFormDisplayed=nil`；`hiInFormApply=nil`；窗口关闭 |
| `Apply` | `hiFormApply` → 第一个 form callback，不 unmap | 回调收到 form；`hiIsFormDisplayed=t`；`hiInFormApply=t`；窗口保留 |
| `Cancel` | `hiFormCancel` → unmaps → 恢复字段上次值 → 第二个 form callback（cancelAction） | 回调收到 form；`hiIsFormDisplayed=nil`；修改过的字段值被恢复（IC618 实测回调中读到初始值）；窗口关闭 |
| 窗口右上角 `X`（存在 Cancel 按钮） | 窗口管理器关闭 | 触发的是 **cancelAction**（两版本均复测）；窗口关闭 |
| 窗口右上角 `X`（无 Cancel、只有 Close/Quit） | [手册] `hiFormCancel` 会调用 `hiFormClose`（即 done 路径） | 本轮未单独复测 |
| `Defaults`（自定义按钮，当前项目布局） | 调用布局对 `(Defaults P009_defaultsCB)` 的回调 | 回调收到 1 个参数（form）；表单保持显示；**不会自动重置字段**，重置逻辑由回调自己执行 |
| `Defaults`（预定义 `Def`，例如 `'OKCancelDefApply`） | [手册] `hiFormDefaults`：把字段改回 `defValue` 并触发值改变回调 | 本轮未对预定义布局做按钮点击复测 |

实测的另一个现象（仅 IC618 复测）：给表单的 `buttonLayout` 使用 `'Empty`（无 Cancel 按钮）并以程序化 `hiFormCancel` 关闭时，调用的是 **okAction**（`API-DONE`）而不是 cancelAction。不要在无 Cancel 的自定义布局上按预期推断取消回调；主路径请保留标准 Cancel 按钮。

### 3.2 回调链与返回/状态语义

- **form callback 参数**：符号回调实测只收到 `(form)`；自定义按钮回调也仅收到 `(form)`；字符串表达式按手册不接收自动参数。
- **Apply 与 OK 的区分**：在 done callback 中调用 `hiInFormApply(form)`，实测 Apply 返回 `t`，OK 返回 `nil`。不要仅凭 `hiIsFormDisplayed` 判断是哪一个动作（Apply 时仍显示，但 OK/Cancel 是 unmap 后的回调）。
- **默认 unmap 行为**：`?unmapAfterCB` 默认 `nil`，所以 OK/Cancel 先 unmap（并保存/恢复值）再回调；Apply 回调时仍显示。因此默认模式下，done callback 返回 `nil` 并不阻止已发生的关闭。
- **若要让回调决定是否关闭（验证失败时保持窗口）**：[手册] 使用 `?unmapAfterCB t`，并在回调中 `hiSetCallbackStatus(form t)`；只有该状态设置后才按成功关闭并保存。此模式本轮没有做交互探针，按手册说明列为设计选项。
- **Cancel 会回滚字段**：`hiFormCancel` 会把字段恢复到上次保存值并触发因值改变产生的字段回调[手册]；本轮确认了字段值回滚，未给字段绑定额外回调来复测该触发。
- **Defaults 语义**：当前项目在 `?buttonLayout` 中把 Defaults 作为自定义按钮传入；它只调用给定回调，不自动调用 `hiFormDefaults`。若改用预定义 `Def`，则按手册走默认值回填。
- **`hiDisplayForm` 返回值**：`?dontBlock t` 时立即返回 `t`（两版本实测），不能把它当成用户点了 OK 的结果。[手册] 阻塞表单在 OK/Close 后返回 `t`、Cancel 后返回 `nil`；表单本身仍由回调处理。本轮未单独复测阻塞模式。

### 3.3 `?dontBlock t` 与生命周期 API 实测

测试序列（`?dontBlock t` modeless 表单）：

```text
hiCreateAppForm 之后：hiIsForm=t, hiIsFormDisplayed=nil
hiInstantiateForm 后：同上
hiDisplayForm(form) 第 1 次：返回 t，hiIsFormDisplayed=t
hiDisplayForm(form) 第 2 次：返回 t，仍显示；X 窗口计数=1（两版本计数验证）
hiDeleteForm(form) 在显示中：返回 nil；表单仍显示
hiFormCancel(form)：返回 t，触发 cancelCallback，显示状态变为 nil
hiFormCancel(form) 再次调用（表单已关闭）：仍返回 t，cancelCallback 再次触发
hiFormDone(form) 对已关闭表单：返回 t，触发 doneCallback（内部走 hiFormApply 路径）
hiDisplayForm(form) 重新显示：返回 t，hiIsFormDisplayed=t
表单关闭后 hiDeleteForm(form)：返回 t
```

- **`hiIsForm`**：创建后即为 `t`；unmap 后仍为 `t`，直到真正删除（删除后实测 `hiIsForm(form)=nil`）。它只说明对象有效，不说明当前显示。
- **`hiIsFormDisplayed`**：创建/instantiate 后为 `nil`；`?dontBlock t` 的 `hiDisplayForm` 返回后为 `t`；关闭后为 `nil`。
- **单实例复用**：同一 form 句柄重复 `hiDisplayForm` 不会新建第二个窗口（两版本用 X 窗口计数均为 1）。可保留句柄重新显示；无需每次新建表单。
- **不要在回调内调用 `hiFormCancel`/`hiFormDone`/`hiDeleteForm`**：
  - 已关闭表单再调用 `hiFormCancel`/`hiFormDone` 会在两个版本重复触发回调；在回调中关闭自身也会增加重入/递归路径。
  - `hiDeleteForm` 在表单显示中返回 `nil`；但实测在 **modeless 表单的 cancel callback**（此时表单已 unmapped）内调用返回 `t` 并实际删除表单，随后 `hiIsForm` 为 `nil`。手册说“回调内应返回 nil”，不要依赖该返回值作为保护。
  - 推荐的删除时机：调用栈已退出回调、`hiIsFormDisplayed(form)=nil`、由表单所有者代码执行 `hiDeleteForm(form)` 并检查返回值。复用的表单通常不删除；仅在关闭插件/卸载时清理。
- **安全顺序**：
  1. 创建时 `hiInstantiateForm`，把 form 句柄保存为唯一所有者对象；
  2. 打开时检查 `hiIsForm(form)`，用 `hiIsFormDisplayed(form)` 判断是否已显示；单实例场景不要重复创建 form；
  3. 由用户或明确的程序化意图触发 `hiFormCancel`/`hiFormDone`；不要从回调里再次调用它们；
  4. 关闭后仅置自己的窗口状态/锁；不要马上删除可复用 form；
  5. 真正销毁时确认未显示、回调已结束，再 `hiDeleteForm`；
  6. 需要根据回调结果阻止关闭时，使用手册的 `?unmapAfterCB t` + `hiSetCallbackStatus(form t)` 模式。
- **`hiGetCurrentField` 不可作为焦点/显示判据**：IC618 在 Done 回调（表单已 unmapped）中它仍返回了字段名。焦点丢失/保留不能仅凭此函数确认；IC231 未单独复测。

### 3.4 创建句柄 vs 实例化句柄

IC618 与 IC231 的构造/实例化句柄实机对照：

- `hiCreateStringField` 返回 `stringStruct@...`；`form->field` 返回该表单中的字段对象（打印为字段名）。对创建句柄写 `.value`，`form->field->value` 会同步变化，但**不触发**该字段的 `?modifyCallback`；对 `form->field` 写值才触发（两版本均复测）。
- `hiCreateTabField` 返回 `scrollRegionStruct@...`；`form->tab` 才是实例化 tab field。对前者写 `.value` 不影响 `form->tab->value`（两版本均复测）。
- 因此：**任何动态赋值、属性修改、通用路径访问，都必须从实例化后的 `form` 句柄开始**。创建期的字段/tab 句柄只适合作为传给 `hiCreate*`/`hiCreateAppForm` 的模板，不要存储在回调里继续使用。

## 4. 动态字段、页与通用属性访问

### 4.1 ReportField

- `?choices` 是行的列表，每行是列值列表；第一行索引为 `0`。
- `value` 与 `defValue` 是选中行索引列表（升序）；支持列表内嵌范围，`?returnPackedValue t` 时可能包含范围；无 pack 时展开为整数列表[手册]。
- 初始 `value` 实测读出为 `(0)` 这类索引列表；`hiReportGetSelectedItems(field)` 返回当前选中索引列表（实测 `(1)`）。
- 设置 `.value = ...` **总是**触发 `?callback`[手册，实测]；如需无回调地修改选择，用 `hiReportSelectItem` / `hiReportSelectItems` / `hiReportSelectAllItems` / 对应的 deselect 接口并传 `g_notify = nil`[手册]。
- `?selectMode` 支持 `single / multiple / browse / extended / none`；默认 `extended`[手册]。本轮实测：
  - `single`：选择新行触发 `?callback (fieldName (newIndex))`；
  - `multiple`：选两行得到 `(0)`、`(0 1)`；开启 `?enableDeselectCB t` 后取消选择触发 `(1)`。
  - `browse`/`extended`/`none` 本轮未做交互矩阵。
- 选择回调在双击时先于 `?doubleClickCB` 触发（见 §2.2）。ReportField 的 fieldName 实参是符号；双击回调第一个参数实测也是符号（手册表述为 string）。
- `?enableDeselectCB` 默认 `nil`（仅选择时回调）；设为 `t` 后取消选择也会回调[手册，实测]。
- 其他 handler：手册还提供 `hiClickedCallback`（单次点击，字段/行/列参数）和 `?sortCallback`；本轮未做交互复测。

### 4.2 TabField

- `?value` 合法范围为 `1..页数`，1 是首页；用 `form->tab->value = n` 切页。本轮初始值实测为 1，设置 2 后为 2。
- 页面可用两种名字访问[手册]：
  - 位置名：`pageBase + 页号`，例如 `pageBase='p009tab` → `p009tab1`、`p009tab2`；
  - 标签别名：`pageBase + "_" + 标签名`（空白转下划线），例如 `p009tab_Page_A`。
  - 页面内字段：`form->tab->page->field` 或通用 `get` 路径；两条路径均已实测。
- 回调参数：符号回调 **0 参数**；函数对象回调 `(F S)`；字符串括号表达式 0 参数。需要知道哪个 tab field 变了，请按字段分别绑定函数或使用函数对象。
- 触发：程序化 `value` 赋值会触发；把**当前页**的 `enabled` 置为 `nil` 会自动切换到后面的可用页（实测从页 2 自动切到页 3）并触发回调；禁用非当前页不切换。全部页禁用时的行为本轮未测。
- 页/字段的 `enabled` 相互独立：禁用页后查询子字段 `->enabled` 仍返回它自己的值；手册说明禁用 tab field/页时，字段自身状态不会随之更新，且被父容器禁用的字段无法真正启用[手册，属性值实测]。动态启用子字段前应检查页/tab field 的 enabled。

### 4.3 `?enabled` 与 `?invisible` 动态切换

- 在已显示的表单上，对普通字段设置 `field->enabled = nil` 会立即灰显；`field->invisible = t` 会立即隐藏并把布局中的空间收起；恢复 `t`/`nil` 后恢复显示（IC618 截图实测；属性写入在 IC618/IC231 均有效）。
- 字段值和 `invisible/enabled` 是不同属性；隐藏/禁用不会清空 `.value`（实测仍读到原值）。
- 禁用/隐藏应在 `hiInstantiateForm` 之后的 `form->field` 上操作；不要在创建句柄上操作。
- 在显示期间改属性不需要先调用 `hiFormApply`；属性更改即时反映（实测）。
- TabField 的 `enabled`/页的 `enabled` 有层级语义（见 §4.2）；本轮只对普通字段的视觉更新做了截图验证，其他控件的视觉效果未逐一验证。

### 4.4 通用属性路径 helper（替代机械包装）

**最小形态**（IC618/IC231 初始探针均验证）：

```lisp
procedure(GLTf_fieldGetByPath(o_form l_path)
  let((cur)
    cur = o_form
    foreach(p l_path
      when(cur
        cur = get(cur p)
      )
    )
    cur
  )
)
```

示例（名称仅为示例；真实字段名以当前窗口结构为准）：

```lisp
;; 取字段对象；只有取得对象后才访问 ->value/->enabled 等
let((field)
  field = GLTf_fieldGetByPath(form
            list('configTab 'tabPage_Basic_Config 'cacheDirField))
  when(field
    field->value = "/tmp/cache/"
    field->enabled = t
    field->invisible = nil
  )
)

;; 读取选中项；ReportField 需要单独使用选择接口来避免回调副作用
let((report selected)
  report = GLTf_fieldGetByPath(form
             list('configTab 'tabPage_CMD_Management 'cmdPresetsReportField))
  when(report
    selected = hiReportGetSelectedItems(report)
  )
)
```

使用边界：

1. **起点必须是实例化后的 form**，不能是创建表单时保存的字段/tab 句柄；否则可能不触发回调（StringField 创建句柄）或根本不生效（TabField 创建句柄）。
2. **缺失路径返回 `nil`**：`get` 在中间对象为 `nil` 时不会自行报错，调用者必须检查；对 `nil` 访问属性会产生运行期错误。
3. **路径中应包含页名**：tab page 的字段不在 form 的平面命名空间中，需要 `tab -> page -> field`；字段名所在的层级要和 `form->tab->page->field` 访问一致。
4. **副作用必须由调用者明确**：通过 `form->field->value =` 写值可能触发字段回调；通用路径 helper 只解决“拿到对象”，不改变回调语义。回填/Defaults/重置等场景要在调用侧设计守卫。ReportField 的无回调选择应使用 `hiReportSelect*` 系列并传 `g_notify=nil`[手册]。
5. **属性 vs 动作**：该 helper 适合 `.value`、`.enabled`、`.invisible`、`.choices` 等属性访问；文件选择器的浏览按钮动作、文件对话框、表单级的 `?callback` 不是属性访问，不能以路径 helper 取代。若 `f_widget_wrappers.il` 中保留了动作触发包装（文件/对话框），它们应继续保留，而不是为了“消灭包装”改成通用属性 helper。
6. **不要用它替代表单生命周期检查**：`hiIsForm`/`hiIsFormDisplayed` 等仍应直接调用；路径解析前先确认 form 仍有效。
7. **路径别名依赖标签**：TabField 的标签别名会随标签文本变化（空白→下划线）；若标签会变，使用数字页名或在集中配置中维护路径，避免散落硬编码。
8. **字段不存在时不要静默跳过业务错误**：返回 `nil` 通常表示 UI 结构与代码不同步；在开发期应打印/报错或断言，而不是无条件忽略。

## 5. 弹窗与非阻塞对话框安全边界

### 5.1 `hiDisplayAppDBox` 的布局与返回值

`hiDisplayAppDBox` 的 `?dialogStyle` 默认 `modal`；`?buttonLayout` 默认 `'OKCancel`；`?dialogType` 默认 `hicWarningDialog`[手册]。实测（两版本一致）：

| 布局/场景 | 点击 | 返回值 |
| --- | --- | --- |
| `hicInformationDialog` + `'Close` | Close | `t` |
| `hicQuestionDialog` + `'YesNo` | No | `nil`（手册：Yes 返回 `t`） |
| `hicWarningDialog` + `'YesNoCancel` | Cancel | `'cancel`（符号） |
| `hicQuestionDialog` + `'UserDefined`，`?buttons '("Retry" "Cancel")` | Retry | `1`（模态、无回调时的按钮序号） |
| `'OKCancel`（默认） | OK/Cancel | [手册] OK=`t`，Cancel=`nil` |
| `'OKCancel` + `?dialogStyle 'modeless`（带 `?callback`） | 尚未点击 | 立即返回 `t`；最终按钮结果由 `?callback` 处理（IC618 实测） |

- **有/无 Retry 布局**：手册列出的按钮布局是 `'OKCancel`、`'YesNo`、`'YesNoCancel`、`'CloseHelp`、`'Close`、`'UserDefined`；**没有内置 Retry 按钮布局**。需要“重试/取消”时用 `?buttonLayout 'UserDefined ?buttons list("Retry" "Cancel")`，再按返回的按钮序号（或提供的回调返回值）分支处理。
- **标准布局的 Help**：手册说明 Help 按钮会自动加入所有标准布局，`'Close` 和 `'UserDefined` 除外；实测 YesNo/YesNoCancel 对话框都有 Help。
- **UserDefined 回调返回值**：模态且按钮有回调时，`hiDisplayAppDBox` 返回被点击按钮的回调返回值；按钮没有回调时返回按钮序号（1 起）[手册]。本轮 D4 没有提供按钮回调，实测 Retry 返回 1。
- **modeless**：立即返回 `t`，不会等待点击，也不可能通过返回值获取选择；必须在 `?callback` 中处理后续动作（标准布局的 callback 类型/字符串形式见手册）。本轮实测在 modeless 对话框中点击 OK 后，字符串回调 `"P009_mdDialogCB()"` 以 0 参数稍后执行。
- `?dialogType` 变体（Information/Question/Warning/Error/Message/Working）只改变图标/外观，不改变上述按钮返回值[手册]；本轮覆盖了 Information/Question/Warning。
- `?dboxBanner` 是窗口标题；`?name` 符号在对话框关闭后重置为 `nil`[手册]，可用于调试/避免重复创建。

**实测 modeless 交互**（IC618；两版本未单独复测）：打开 modeless 对话框的调用立即返回 `t`；对话框仍打开时，父表单的其他按钮回调仍能执行；点击对话框 OK 后，原 `?callback` 才被调用。不要用 modeless 对话框的返回值做同步确认/校验门。

### 5.2 在表单回调内弹窗

实测环境：`?dontBlock t` 的 modeless 表单；模态对话框使用默认 `dialogStyle`（modal）。本节交互序列只在 IC618 上复测，IC231 未单独复测（见 §6.2）。

| 弹窗位置 | 实测行为 |
| --- | --- |
| `modifyCallback` 内弹模态对话框 | 键入字符时弹窗，回调在对话框中阻塞；输入中的字符在弹窗期间已显示在字段；点击对话框后回调继续。本轮让回调返回 `nil`，弹窗关闭后字段内容回退为空。关闭后再次键入，会再次正常进入 modifyCallback（由下一次输入驱动），不会因弹窗自动重入。未观察到调用栈错误/崩溃。 |
| `buttonCB`（`hiCreateButton`）内弹模态对话框 | 点击按钮后弹窗；关闭弹窗后按钮回调继续返回；表单保持显示。在表单回调期间没有再次触发该按钮回调。 |
| `doneCB`（OK 的 form callback）内弹模态对话框 | 默认 unmap 行为下，done 回调进入时 `hiIsFormDisplayed=nil`（表单已关闭）；对话框显示在表单关闭之后。关闭对话框后 done 回调返回；无法借此阻止关闭。 |
| `Cancel`/窗口 X 的 cancel callback 内弹窗 | 本轮未单独测试；设计时应把取消视为“卸载窗口”事件，避免期望通过弹窗阻止取消。 |

- **焦点**：IC618 本轮用 `hiGetCurrentField` 无法可靠判断焦点是否保留——在表单已 unmapped 的 Done 回调里它仍返回字段名。因此不要用该函数作为“焦点仍在/表单仍可交互”的证据；需要焦点信息时应在实际运行环境用用户可见行为验证。
- **重入**：实测没有出现 HI 自动嵌套调用 modifyCallback 的崩溃；真正需要注意的是业务逻辑本身：每次键入都弹模态窗会阻塞编辑，若回调还回写字段会再触发 modifyCallback。用 guard 标志防止重复弹窗。
- **“重入风险”的实际来源**：在 `modifyCallback` 中弹窗时，字符仍可能被显示/处理；回调返回 `nil` 后可能回退，期间用户也可再次输入。校验逻辑不要放在这种半提交状态中，应在 Submit/独立按钮入口做。

### 5.3 安全写法建议

- **逐键提示**：只更新 Label/状态文本，不弹模态对话框；不做字段写回。
- **表单级警告/错误**：优先在用户触发的按钮回调（如 Apply/OK/自定义验证按钮）中显示；如果需要在关闭前做校验并依据结果阻止关闭，使用手册的 `?unmapAfterCB t` + `hiSetCallbackStatus(form t)` 模式（本轮未单独做交互复测）。
- **不要在 `doneCB` 里弹模态框来“阻止关闭”**：默认 `?unmapAfterCB nil` 时表单已关闭。
- **modeless 对话框**：返回 `t` 只表示“已显示”，不代表用户选择；在按钮回调中处理结果；避免同一事件重复创建多个 modeless 对话框。
- **避免在回调内改变触发回调的字段**；需要重置时用显式回调入口并加标志位/锁；项目已有的窗口级防重入保护应保留。
- **删除/关闭**：不要在弹窗回调或 form callback 中 `hiDeleteForm`/`hiFormCancel`/`hiFormDone` 自调用；按 §3.3 的顺序处理。
- 对重试场景：让 `UserDefined` 的 Retry 返回 1，按 1 重试，再对“取消”按钮按返回序号退出；如果使用按钮回调，则以回调返回值为准[手册]。

## 6. IC618 vs IC231 对照与覆盖

### 6.1 已复测的一致性

在以下全部项目中，IC231 的实测结果与 IC618 相同（未观察到版本差异）：

| 范围 | 复测内容 | 结果 |
| --- | --- | --- |
| 字段回调格式 | StringField/FileSelector/Int/Float/Boolean 的符号/函数对象/字符串参数；程序化赋值触发；modify 字符串雷区 | 相同 |
| 按钮 | BooleanButton、hiCreateButton 的符号/函数对象/字符串点击回调及参数 | 相同 |
| ReportField | 单选/多选、点击/双击、取消选择、value/selected 读写、符号/函数对象/字符串参数 | 相同 |
| TabField | 页名/标签别名、value 1-based、回调签名、禁用当前页自动切换 | 相同 |
| ComboField | L/C/V combo 的符号/函数对象/字符串参数与程序化改值 | 相同 |
| 表单按钮与状态 | OK/Apply/Cancel/Defaults/窗口 X 的回调；`hiIsFormDisplayed`/`hiInFormApply` 状态；两版 `?dontBlock t` 重复显示 | 相同 |
| 生命周期 API | `hiIsForm`、`hiIsFormDisplayed`、`hiDisplayForm`、`hiFormCancel`、`hiFormDone`、`hiDeleteForm` 的状态与返回值；回调内 `hiDeleteForm` 的异常行为 | 相同 |
| 弹窗返回值 | Information/Close、Question/YesNo/No、Warning/YesNoCancel/Cancel、Question/UserDefined/Retry | 相同 |
| 通用访问 | `get` 路径取字段/页、`enabled`/`invisible` 属性、Tab 页切换与子字段访问 | 相同（GUI 视觉增强仅在 IC618 截图验证） |
| 文本 GUI 关键交互 | S1/S3/I2/F2/S5 的用户键入/失焦时序、source 标志、回调顺序 | 相同 |

### 6.2 本轮未在 IC231 单独复测的项目

以下项目要么仅在 IC618 GUI 上验证，要么只依据手册；不应据此声称 IC231 已验证一致：

- 在 `modifyCallback` / `buttonCB` / `doneCB` 内部弹窗的完整交互序列（模态与 modeless 回调上下文）。
- modeless 对话框（含“对话框打开时操作父表单”）的交互。
- 普通字段 `enabled/invisible` 的 GUI 视觉更新；TabField 的用户点击切页；combo 的键入/下拉触发时机。
- FileSelector 的用户键入/失焦时序、文件对话框选择/浏览按钮时序；以及 `'Empty` 布局下程序化 `hiFormCancel` 触发 okAction 的行为。
- 阻塞式 `hiDisplayForm`（`?dontBlock nil`）的返回值。
- `?unmapAfterCB t` 与 `hiSetCallbackStatus` 的交互效果。
- `Def` 预定义默认按钮的 `hiFormDefaults` 行为与本轮自定义 Defaults 的对照。
- ReportField 的 `browse/extended/none` 选择模式、排序回调、`hiClickedCallback`、`hiReportSelect*` 的 `notify=nil` 行为。
- `?focusInCallback` 在 StringField 之外的其他控件。
- 真实物理键盘的 `g_sourceOfChange` 行为（本轮键盘输入来自 xdotool；在 618/231 上都显示为 `t`）。

### 6.3 手册与实现不一致/手册未明确的点

以下第 1–5 项在 IC618 与 IC231 均复现；第 6 项只在 IC618 复测。它们都是手册与实测之间的差异或手册未明确点，**不是 IC618/IC231 之间的版本差异**：

1. **`hiDeleteForm` 在回调内**：手册说明在回调内调用应返回 `nil`；在 `?dontBlock t` 表单的取消回调中（表单已 unmapped）实测返回 `t` 并实际删除表单。建议独立代码层完全禁止在回调中调用。
2. **字符串 modify 回调**：带括号的字符串表达式 `"fn()"` 对 `?modifyCallback` 实测产生 `*Error* eval: not a function - '<fieldName>` 并拒绝赋值；需要的回调参数也不同于符号/函数对象。手册对通用字符串回调与字段 modify 字符串参数的文字存在张力；以实测结果为准，并避免在 modify 上使用表达式字符串。
3. **ReportField 双击回调第一个参数类型**：手册文字称 string；实测为符号。请按字段名语义使用，不要依赖类型。
4. **Int/Float 的 `?modifyCallback`**：手册建议不要使用；实测会触发（包括用户键入）。不要因“实测能跑”而依赖它。
5. **`hiCreateButton` 回调参数**：工程内旧 nanotest 注释写 symbol 只传 `r_form`；实测符号/函数对象都收到 `(F S)` 两参。若插件生成器/测试仍按旧注释假设单参，需要同步修正。
6. **`hiGetCurrentField`**（IC618；IC231 未单独复测）：在表单已 unmapped 的 Done 回调中仍返回字段名；它不能被当作显示/焦点有效性的判据。

## 7. 给 P-008 的落地检查表

- [ ] 替换 `f_widget_wrappers.il` 机械读写包装时，用“先解析实例 form 的字段对象，再读写属性”的 helper；不要用 `hiCreate*` 返回的创建句柄作为运行时字段对象。
- [ ] 程序化回填/Defaults/重置会触发字段回调；检查每个被写字段的回调绑定并加 guard，避免在回调里回写触发源。
- [ ] 不再同时绑定 `?modifyCallback` 与字段级 `?callback`；不要恢复被 P-006 证伪的字段级失焦规范化。
- [ ] 只把弹窗放在用户触发的按钮/显式验证入口；不要在 `modifyCallback` 中逐键弹模态框；不使用 modeless 对话框的返回值作为同步选择。
- [ ] 表单句柄保持单实例；打开前检查 `hiIsFormDisplayed`；不要对已关闭表单调用 `hiFormCancel`/`hiFormDone`；不要在回调中 `hiDeleteForm`。
- [ ] 保留布局中的 Cancel 按钮（至少当前交互）；自定义 Defaults 回调自己实现重置；不要假定自定义按钮会自动调用 `hiFormDefaults`。
- [ ] ReportField 的 `.value` 赋值的回调副作用要显式处理；无回调的选中变更用 `hiReportSelect*` + `g_notify=nil`。
- [ ] 任何新 GUI 代码在 IC618 与 IC231 上都跑一次最小验收；发现手册与实测冲突时，以实机行为为准并回写本文。

## 附：本轮探针覆盖（摘要）

| 探针组 | 内容 | IC618 | IC231 |
| --- | --- | --- | --- |
| H1/H2 | String/File/Int/Float/Boolean 的回调与 modify 参数、程序化改值、字符串雷区 | 实测 | 实测，结果相同 |
| H3 | ReportField 的 callback 参数、value/selectedItems、字符串形式 | 实测 | 实测，结果相同 |
| H4/H5 | TabField 页名/回调，ddHi*Combo 回调 | 实测 | 实测，结果相同 |
| H6 | 通用 get 路径、enabled/invisible、页禁用自动切换、缺失路径返回 nil | 实测 | 实测，结果相同 |
| H7 | 创建句柄 vs 实例化 form 句柄 | 实测 | 实测，结果相同 |
| G1 | String/Int/Float 用户键入、失焦、`sourceOfChange`；FileSelector 与 focusIn 仅 IC618 | 实测 | S1/S3/I2/F2/S5 复测，结果相同；FileSelector/focusIn 未复测 |
| G2 | BooleanButton/hiCreateButton 点击回调参数 | 实测 | 实测，结果相同 |
| G3 | ReportField 点击/双击/多选/取消回调 | 实测 | 实测，结果相同 |
| G4 | AppForm 的 OK/Apply/Cancel/X/自定义 Defaults 与显示状态 | 实测 | 实测，结果相同 |
| G5 | 生命周期 API 顺序、重复关闭、显示中/关闭后删除 | 实测 | 实测，结果相同 |
| G6 | `hiDisplayAppDBox` 四种返回与 modeless 行为 | 实测 | 模态返回复测，结果相同；modeless 未复测 |
| G7 | 回调内模态弹窗（modify/button/done） | 实测 | 未单独复测 |
| G8 | 已显示表单的 enabled/invisible 视觉切换与恢复 | 实测（截图） | 属性写入已复测，视觉未复测 |
