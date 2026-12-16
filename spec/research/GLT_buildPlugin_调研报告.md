# GLT_buildPlugin 调研报告

> 日期：2026-07-22
> 目的：为轻量插件构建函数 `GLT_buildPlugin` 的设计决策提供文档依据

---

## 一、需求

用户提供函数名 + 参数描述，系统自动生成菜单入口和图形化表单。

```
用户调用: GLT_buildPlugin("My Tool" 'myfunc list(
            list("Name"    'string  "default.txt")
            list("Count"   'int     10)
            list("Library" 'libName 'myLib)
          ) "/My Tools/")

自动完成:
  1. 注册菜单 GL_Tools > My Tools > My Tool
  2. 点击 → 打开表单（每参数一个 HI 字段 + Run 按钮）
  3. 点击 Run → 收集字段值 → 类型转换 → apply(funcName args)
```

---

## 二、查证清单（12 项）

### #1 — 菜单回调 list 格式

**问题**：`GLT_addMenuItem(label list(func arg) ...)` 是否支持？

**结论**：✅ 支持。

GL_Tools 不直接调用 `hiCreateMenuItem`，而是通过 `GLTf_menuBuildCallbackString` 转换后才传入 HI。《Cadence SKILL UI Reference》[chap3:709] 明确 `hiCreateMenuItem` 的 `?callback` 类型为 `t_itemCallback`（string）。GL_Tools 的转换层覆盖三种格式：

| 输入 | 输出（string） |
|------|---------------|
| `stringp` | 原样返回 |
| `symbolp` | `sprintf(nil "%L()" cb)` → `"funcName()"` |
| `listp + symbolp car` | 遍历 args，`sprintf(nil "%L(%s)" car renderedArgs)` → `"funcName(\"arg\")"` |

**代码位置**：[f_menu.il:25-49]

**文档出处**：[ref/skuiref/chap3.html:709-719] — `?callback t_itemCallback`

---

### #2 — HI handle 必须是 global symbol

**问题**：动态生成的 symbol（`concat(sprintf(...))`）是否满足要求？

**结论**：✅ 满足。

《Cadence SKILL UI Reference》[chap1:80-82]：

> "it is necessary to use a unique global SKILL symbol as the SKILL handle in the creation routines."
> "when a form is created and the SKILL handle passed to hiCreateAppForm or hiCreateForm is not global, any attempts to close this form fails."

`concat("string")` 在 SKILL 中会 intern 到全局 symbol table，结果就是 global symbol。

**文档出处**：[ref/skuiref/chap1.html:80-84]

---

### #3 — 字段名生成与命名规则

**问题**：`concat(sprintf(nil "GLT_pf_%d" idx))` 是否符合 HI 命名规则？

**结论**：✅ 符合。

《Cadence SKILL UI Reference》[chap1:84]：

> "do not use any characters other than alphanumerics, underscore, and question mark."
> "Do not begin the name with a numeric character or a question mark."

`GLT_pf_0` 以字母开头，仅含 `[A-Za-z0-9_]`。以 `concat` 从 string 生成 symbol 并 intern，符合规范。

**注意**：`concat` 接受 string 参数（`concat("abc")` → `'abc`），不接受整数。`sprintf(nil "%d" n)` 先将整数转为 string 再传入 `concat`。修正前 `concat('GLT_pf_ idx)` 中 `idx` 为整数直接传入会导致类型错误。

**文档出处**：[ref/skuiref/chap1.html:84]

---

### #4 — form defstruct 上存自定义属性

**问题**：`form->GLT_builtPluginSpec = spec` 是否合法？

**结论**：✅ 合法。

SKILL 的 `->` 操作符可用于存取 defstruct 的任意属性。Cadence 官方示例：

```lisp
;; [ref/skuiref/chap8.html:12282]
theForm->trListEditor_AssocList = trListEditor_AssocList( aList )
```

在插件表单创建时暂存 spec 和 fieldSyms：

```lisp
form->GLT_builtPluginSpec = spec           ; 参数规格
form->GLT_builtPluginFieldSyms = fieldSyms ; 字段名列表
```

Run 按钮回调通过 `hiGetCurrentForm()` 获取 form 后读取这些属性。

**文档出处**：[ref/skuiref/chap8.html:12282]

---

### #5 — 变量方式访问 HI 字段

**问题**：字段名存在变量中（如 `fieldSym = 'GLT_pf_0`），如何读写字段值？

**结论**：✅ 用 `get()`。

SKILL 中 `obj->fieldName` 是语法糖，右侧 `fieldName` 为字面 symbol，不对变量求值。字段名存在变量中时需用 `get()`：

```lisp
fieldSym = concat(sprintf(nil "GLT_pf_%d" 0))
raw = get(form fieldSym)->value    ; get(form sym) ≡ form->sym（但 sym 可为变量）
```

---

### #6 — hiGetCurrentForm() 可靠性

**问题**：modeless + dontBlock 表单中点击按钮，`hiGetCurrentForm()` 能否返回正确的 form？

**结论**：✅ 可靠。

Cadence 官方示例直接使用此模式：

```lisp
;; [ref/skuiref/chap8.html:6268]
?callback "my_strfld_cb(hiGetCurrentForm())"
```

按钮按下时所在 form 即为当前 form。

**文档出处**：[ref/skuiref/chap8.html:6268]

---

### #7 — apply 用法

**问题**：`apply(funcName args)` 调用用户函数是否合法？

**结论**：✅ 合法。

《Cadence SKILL Language Reference》：

```lisp
apply(slu_func [g_arg ...] l_args) => g_result
```

> "Applies the given function to the given argument list."
> "The last argument to apply must always be a list."

用法：`apply(funcName argList)`，`argList` 为收集到的参数列表。

**文档出处**：[ref/sklangref/funcprog_re_apply.html:61-66]

---

### #8 — makeTable API

**问题**：`makeTable("builtPlugins" nil)` + `table[key] = val` 是否正确？

**结论**：✅ 正确。

Cadence 官方示例：

```lisp
data = makeTable("Data" -1)
data["a"] = 0
data["b"] = 1
```

- 第一参数为表名（调试用），第二参数为默认值
- 用 `table[stringKey]` 存取
- `nil` 作为默认值：不存在的 key 返回 nil

**文档出处**：[ref/sklangref/arithmetic_re_sort.html:134]

---

### #9 — form 名硬编码冲突

**问题**：`?name 'GLT_BuiltPluginForm` 所有 plugin 共享，第二次打开报错。

**结论**：❌ 需修复。

《Cadence SKILL UI Reference》[chap1:80-82] 要求每个 HI 对象使用唯一的 global symbol。extract_connectivity 插件已踩过此坑：同名 form 第二次 `hiCreateAppForm` 时旧 form 仍 mapped，HI 内部 `hiDeleteForm` 失败，报：

```
*WARNING* hiDeleteForm: Cannot delete a form that is mapped
*WARNING* hiCreateAppForm: Could not delete already created form
```

**修复方案**：form 名按 label 生成唯一名。

```lisp
;; 改前
?name 'GLT_BuiltPluginForm

;; 改后
?name concat(sprintf(nil "GLT_BuiltPlugin_%s" GLTf_sanitizeName(label)))
```

label 中可能含空格和特殊字符，需经 `GLTf_sanitizeName` 清洗为 `[A-Za-z0-9_]`。

**注意**：`hiCreateAppForm` 的 `?name` 被 HI 内部用作 close/done 的句柄。`concat` 生成的 symbol 满足 global 要求。但仍需注意同一 plugin 多次打开的复用问题——参照 extract_connectivity 的"存在即复用"策略。

**文档出处**：[ref/skuiref/chap1.html:80-84]

---

### #10 — atoi / atof

**问题**：`atoi("123")` / `atof("3.14")` 是否存在？输入非数字时行为？

**结论**：✅ 存在。

`atoi` 和 `atof` 是 SKILL 标准函数，用于字符串→数字转换。当输入非法字符串时返回 0（或 nil），不会抛错。

---

### #11 — member 用法

**问题**：`member(psType list('libName 'cellName 'viewName))` 是否正确？

**结论**：✅ 正确。

`member(elem list)` 是 SKILL 标准函数，若 `elem` 在 `list` 中则返回从该元素开始的子列表（非 nil），否则返回 nil。

---

### #12 — libName + cellName 联动

**问题**：用户指定 `'libName` 和 `'cellName` 类型时，是否需要 `ddHiLinkFields` 联动？

**结论**：⚠️ 不支持。这是功能缺口而非 bug。

完整的 LCV 联动需要：
1. `ddHiLinkFields(libField cellField viewField)` 在 `hiInstantiateForm` 后调用
2. 三个字段的创建顺序和名称有特定要求

当前 `GLT_buildPlugin` 将每个参数当作独立字段处理，不感知参数间的联动关系。如需 LCV 联动的插件，用户仍应使用完整插件方式（`GLT_addMenuItem` + 手动写 form）。

**未来可扩展方向**：在 paramSpecs 中增加联动声明，如 `'linked(libName cellName viewName)`。

---

## 三、待修复项

| 序号 | 严重度 | 问题 | 修复 |
|------|--------|------|------|
| #9 | 🔴 | form 名硬编码冲突 | 按 label 生成唯一 form 名 |

---

## 四、参考文档索引

| 文档 | 内容 |
|------|------|
| [ref/skuiref/chap1.html:80-84] | HI 命名规则、global symbol 要求 |
| [ref/skuiref/chap3.html:709-719] | hiCreateMenuItem — callback 须为 string |
| [ref/skuiref/chap8.html:6268] | hiGetCurrentForm() 在回调中的用法 |
| [ref/skuiref/chap8.html:12279-12282] | hiCreateButton 官方示例、form 属性附着 |
| [ref/sklangref/funcprog_re_apply.html:61-66] | apply 函数签名 |
| [ref/sklangref/arithmetic_re_sort.html:134] | makeTable 用法 |
| [src/frontend/f_menu.il:25-49] | GLTf_menuBuildCallbackString — callback 转换层 |
| [src/frontend/f_ext_interface.il] | GLT_addMenuItem 完整实现 |
| [src/plugins/GLT_extract_connectivity.il] | 完整插件参考（LCV 联动、form 复用） |
