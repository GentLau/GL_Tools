# CMD Add 按钮 — 执行路径全程梳理

> 日期：2026-06-01
> 版本：v6
> 范围：仅 Page3 → CMD Setting → `cmdAddButton`（"Add" 按钮）。
> 说明：本稿按当前变更口径执行。Command 文本框的内容模式由原先两类，调整为三类：`命令` / `单行文件` / `多行文件`。

---

## 零、涉及控件

| 控件 | 类型 | Add 流程中的角色 |
|------| ------ | ----------------- |
| `cmdNameField` | StringField | 命令名称。**命令模式必填**；**单行文件模式可空**；**多行文件模式可填写，但不会生效** |
| `cmdCommandField` | MLTextField (3行) | 命令内容。三种模式均不能为空 |
| `cmdReminderCheck` | BooleanButton | 提醒开关，Add 时作为 `reminderEnabled` 传入后端 |
| `cmdHintLabel` | Label | 实时反馈，状态见附录 |
| `cmdAddButton` | Button("Add") | **主角** |

**后端函数**：

| 模式 | 函数 | 写物理文件？ |
| ------ | ------ | :---: |
| 单行文件模式 | `GLTi_addSingleFileCmd` | 否（仅引用已有文件） |
| 多行文件模式 | `GLTi_addMultiFileCmd` | 否（仅引用已有文件） |
| 命令模式 | `GLTi_addCommandCmd` | 是（写 `cmdSavePath/<name>.il`） |

---

## 第一章、前端校验

用户点击 Add 后，前端按序校验。**任一步不通过立即终止，不调后端**。

### 1.1 模式判定规则

前端先对 `cmdCommandField` 做按行预处理：

- 去掉首尾全空白
- 按行分割
- 忽略空行，仅保留非空行参与模式判定

随后按以下规则判定：

- **单行文件模式**：仅有 1 个非空行，且该行以 `/` 或 `./` 开头，并以 `.il` 或 `.ils` 结尾
- **多行文件模式**：有 2 个及以上非空行，且每一行都以 `/` 或 `./` 开头，并以 `.il` 或 `.ils` 结尾
- **命令模式**：不符合以上两条时，整体按 SKILL 命令内容处理

### 1.2 前端校验总流程

```text
cmdAddButton 点击:
│
├─ 1. Command 为空
│   └─ cmdHintLabel ← "Command is required" → 终止
│
└─ 2. Command 非空 → 判定模式:
    │
    ├─ 单行文件模式
    │   └─ Name 可为空
    │       └─ 首次调用 GLTi_addSingleFileCmd(existingPresets, cmdInput, '(t nil)) → 进入第二章
    │
    ├─ 多行文件模式
    │   │
    │   ├─ Name 非空
    │   │   ├─ 弹窗: "Name will be ignored in multi-line import. Names will be auto-generated from file names. Continue?"
    │   │   ├─ 用户选取消 → 终止
    │   │   └─ 用户选继续 → 前端仅将本次发给后端的 cmdInput.name 置空，Name 控件内容保持不变，再调用 GLTi_addMultiFileCmd(existingPresets, cmdInput, '(t nil)) → 进入第三章
    │   │
    │   └─ Name 为空
    │       └─ GLTi_addMultiFileCmd(existingPresets, cmdInput, '(t nil)) → 进入第三章
    │
    └─ 命令模式
        │
        ├─ Name 为空
        │   └─ cmdHintLabel ← "Name is required" → 终止
        │
        └─ Name 非空
            └─ GLTi_addCommandCmd(cmdSavePath, existingPresets, cmdInput, '(nil nil)) → 进入第四章
```

> 多行文件模式下若 `Name` 非空，前端不直接报错，而是先弹窗确认。用户选择继续时，前端应仅将本次发给后端的 `cmdInput.name` 改为 `""`，Name 输入控件本身不改动，后端仍按每行文件名自动生成 preset 名称。

---

## 第二章、单行文件模式

### 2.1 入参

调用：`GLTi_addSingleFileCmd(existingPresets, cmdInput, opts)`

| 参数 | 结构 / 值 |
| ------ | ---- |
| `existingPresets` | `GLTv_config.cmdPresets` |
| `cmdInput` | `(name "<name>" content "<file-path>" reminderEnabled t/nil)`<br>`name` = `cmdNameField`（可为 `""`）<br>`content` = `cmdCommandField`（仅 1 个非空文件路径）<br>`reminderEnabled` = `cmdReminderCheck` |
| `opts` | `(validateFileExistence t/nil action nil/overwrite/rename)`<br>首次调用固定传 `(t nil)`；用户确认忽略文件不存在后重试时传 `(nil nil)`；overwrite/rename 传 `(nil overwrite)` / `(nil rename)` |

### 2.2 输入场景枚举

返回值 `(success info presets)`：

- `success`：`t` 或 `nil`
- `info`：始终存在，包含 hint 文本和弹窗信息，结构如下
- `presets`：成功时返回**修改后的完整** `cmdPresets` 列表，前端直接替换 `GLTv_config.cmdPresets`；否则为 `nil`

```lisp
info =
'(
  (mode
    (opts                         ; echo back of opts
      (validateFileExistence t)
      (action nil)
    )
  )
  (hint "hint text")             ; display string shown by frontend
  (popupMessage "popup text")    ; empty string `""` when no popup
  (popupType yes)                ; 弹窗模式：yes / overwrite / rename / nil
)
```

| info 字段 | 说明 |
| --------- | ---- |
| `mode.opts.validateFileExistence` | 回传 opts 中的文件校验开关 |
| `mode.opts.action` | 回传 opts 中的 action |
| `hint` | 前端直接展示的提示字符串 |
| `popupMessage` | 前端弹窗文案，无弹窗时为空字符串 `""` |
| `popupType` | `yes` → yes/no 弹窗；`overwrite` → overwrite/cancel 弹窗；`rename` → rename/cancel 弹窗；`nil` → 不弹窗，仅展示 hint |

| # | name | 文件存在 | 冲突类型 | 返回值 | 建议 |
| --- | ------ | -------- | -------- | ------ | ------ |
| 1 | 任意 | 不存在 | 任意 | `(nil info nil)` | hint: `File does not exist`<br>Popup: `File does not exist. Continue adding?`<br>Buttons: `yes / no` |
| 2 | 非空 | 存在 | 都不冲突 | `(t info presets)` | hint: `CMD <name> added successfully`<br>弹窗: 无<br>按键: 无 |
| 3 | 非空 | 存在 | 名称冲突 | `(nil info nil)` | hint: `Name already exists`<br>Popup: `Name already exists. Overwrite existing CMD?`<br>Buttons: `overwrite / cancel` |
| 4 | 非空 | 存在 | 路径冲突 | `(nil info nil)` | hint: `Path already exists`<br>Popup: `File path already exists. Rename this CMD?`<br>Buttons: `rename / cancel` |
| 5 | 非空 | 存在 | 名称+路径冲突 | `(nil info nil)` | hint: `CMD <name> already exists`<br>弹窗: 无<br>按键: 无 |
| 6 | 为空 | 存在 | 都不冲突 | `(t info presets)` | hint: `CMD added successfully, auto-named as <name>`<br>弹窗: 无<br>按键: 无 |
| 7 | 为空 | 存在 | 路径冲突 | `(nil info nil)` | hint: `Path already exists`<br>Popup: `File path already exists. Rename this CMD?`<br>Buttons: `rename / cancel` |
| 8 | 为空 | 存在 | 生成名称冲突 | `(nil info nil)` | hint: `Auto-generated name is already taken: <name>`<br>弹窗: 无<br>按键: 无 |

> 成功时 `presets` 是**已有 presets + 新增 preset 的合并结果**，前端直接整体替换。失败时 `presets` 为 `nil`。

### 2.3 前后端交互路径

```text
GLTi_addSingleFileCmd(existingPresets, cmdInput, '(t nil))
│
├─ (nil info nil: popupType=yes, hint="File does not exist")
│   ├─ 前端弹窗: [yes] [no]
│   └─ yes → GLTi_addSingleFileCmd(existingPresets, cmdInput, '(nil nil)) → 回到本节点
│
└─ 否则进入主流程:
    │
    ├─ success=t (t info presets)
    │   ├─ GLTv_config.cmdPresets ← presets（整体替换）
    │   ├─ 刷新 cmdPresetsReportField
    │   └─ cmdHintLabel ← info.hint
    │
    ├─ info.popupType=overwrite → 前端弹窗 overwrite/cancel
    ├─ info.popupType=rename   → 前端弹窗 rename/cancel
    │   └─ 用户选择:
    │       ├─ cancel → 终止
    │       ├─ overwrite → GLTi_addSingleFileCmd(existingPresets, cmdInput, '(nil overwrite)) → 回到本节点
    │       └─ rename → GLTi_addSingleFileCmd(existingPresets, cmdInput, '(nil rename)) → 回到本节点
    │
    └─ info.popupType=nil
        └─ cmdHintLabel ← info.hint → 终止
```

### 2.4 后端内部职责

```text
1. 文件存在校验:
   ├─ opts.validateFileExistence=t 时，先检查 cmdInput.content 指向的文件是否存在
   ├─ 文件不存在 → 返回 (nil info nil; popupType=yes, hint="File does not exist")
   └─ 文件存在，或 opts.validateFileExistence=nil → 进入步骤 2

2. 名称处理:
   ├─ cmdInput.name 为空 → 从文件路径提取文件名（去 .il/.ils 后缀，非法字符换 _，全非法→"untitled"）
   └─ cmdInput.name 非空 → 沿用

3. 冲突检测 (名称 + 路径):
   ├─ 无冲突 → 继续步骤 4a
   └─ 有冲突:
       ├─ opts.action=nil → 按冲突类型返回 (nil info nil; popupType 见表格)
       ├─ opts.action='overwrite → 继续步骤 4b
       └─ opts.action='rename → 继续步骤 4c

4a. (新增 — 无冲突) 获取文件修改时间，构造 1 个新 preset:
   { name, path, type=file, menuEnabled=t, reminderEnabled=cmdInput.reminderEnabled, executionCount=0, lastModifiedTime }
   → 追加到 existingPresets，返回完整列表

4b. (overwrite — 名称冲突) 找到名称冲突的已有条目，原地修改：
   替换 path → cmdInput.content 对应的文件路径。
   刷新 type → 'file。
   刷新 reminderEnabled → cmdInput.reminderEnabled。
   刷新 lastModifiedTime → 当前文件时间。
   清零 executionCount → 0。
   列表顺序、menuEnabled 不变。返回 (t info existingPresets)

4c. (rename — 路径冲突) 找到路径冲突的已有条目，原地修改：
   替换 name → 生成的不重复新名称。
   刷新 type → 'file。
   刷新 reminderEnabled → cmdInput.reminderEnabled。
   刷新 lastModifiedTime → 当前文件时间。
   清零 executionCount → 0。
   列表顺序、menuEnabled 不变。返回 (t info existingPresets)
```

---

## 第三章、多行文件模式

### 3.1 入参

调用：`GLTi_addMultiFileCmd(existingPresets, cmdInput, opts)`

| 参数 | 结构 / 值 |
| ------ | ---- |
| `existingPresets` | `GLTv_config.cmdPresets` |
| `cmdInput` | `(name "" content "<file-paths>" reminderEnabled t/nil)`<br>`name` = 前端固定传 `""`（若用户填写了 Name 且确认继续，仅本次提交清空，UI 不变）<br>`content` = `cmdCommandField`（2 行及以上非空文件路径）<br>`reminderEnabled` = `cmdReminderCheck` |
| `opts` | `(validateFileExistence t/nil action nil/overwrite/rename)`<br>首次调用传 `(t nil)`；重试时传 `(nil nil)`；`action` 当前未使用，保留为拓展接口 |

### 3.2 输入场景枚举

返回值 `(success info presets)`：

- `success`：`t` 或 `nil`。只要有一个条目成功即为 `t`；全部失败才为 `nil`
- `info`：始终存在，包含 hint、弹窗信息、以及本次未处理成功的剩余条目，结构如下
- `presets`：成功时返回**修改后的完整** `cmdPresets` 列表，前端直接替换 `GLTv_config.cmdPresets`；全部失败时为 `nil`

```lisp
info =
'(
  (mode
    (opts                         ; echo back of opts
      (validateFileExistence t)
      (action nil)
    )
  )
  (hint "hint text")             ; `<m> succeeded[, <k1> file not found][, <k2> name occupied][, <k3> already exist]`, zero segments omitted
  (popupMessage "popup text")    ; empty string `""` when no popup
  (popupType yes)                ; yes / info / nil
  (remaining
    (fileNotFound ("/path1.il"))       ; file not found
    (nameConflict ("/path2.il"))       ; auto-name failed (name occupied)
    (pathConflict ("/path3.il"))       ; path conflict (incl. path-only + path-and-name; cmd already exists)
  )
)
```

| info 字段 | 说明 |
| --------- | ---- |
| `mode.opts.validateFileExistence` | 回传 opts 中的文件校验开关 |
| `mode.opts.action` | 回传 opts 中的 action |
| `hint` | 四段式，零值段省略：`<m> succeeded[, <k1> file not found][, <k2> name occupied][, <k3> already exist]`<br>`succeeded` 始终展示（含 `0 succeeded`），其余三段仅 >0 时出现 |
| `popupMessage` | 有弹窗时提供详情文案，无弹窗时为空 `""` |
| `popupType` | `fileNotFound` 非空 → `yes`（文件不存在弹窗，yes/no 按键）<br>`fileNotFound` 为空但 `nameConflict` 或 `pathConflict` 非空 → `info`（冲突详情弹窗，OK 按键）<br>全部为空 → `nil` |
| `remaining.fileNotFound` | 文件不存在的路径列表 |
| `remaining.nameConflict` | 自动命名失败（名称被占用）的路径列表 |
| `remaining.pathConflict` | 路径冲突（命令已存在）的路径列表，含路径冲突 + 路径和名称同时冲突 |

> `fileNotFound` 和 `nameConflict` 为 ERROR 级别；`pathConflict` 为 WARN 级别（路径冲突视为命令已存在）。三个子列表全部回填到前端的 `cmdCommandField`。

> 多行文件模式下，后端**逐条处理**每个文件路径。成功的直接合并到 presets，失败的（文件不存在、冲突等）收集到 `remaining`。只要至少有一条成功，`success` 即为 `t` 并返回完整 presets。

| # | fileNotFound | error+warn | succeeded | success | return | popupType | hint | Popup | Buttons |
| --- | :---: | :---: | :---: | :---: | ------ | :---: | ------ | -------- | ------ |
| 1 | v | v | v | `t` | `(t info presets)` | `yes` | `<m> succeeded, <k1> file not found, <k2> name occupied, <k3> already exist` | `<m> succeeded, but some files do not exist. Continue adding?` | `[yes] [no]` |
| 2 | v | v | x | `nil` | `(nil info nil)` | `yes` | `0 succeeded, <k1> file not found, <k2> name occupied, <k3> already exist` | `0 succeeded, but some files do not exist. Continue adding?` | `[yes] [no]` |
| 3 | v | x | v | `t` | `(t info presets)` | `yes` | `<m> succeeded, <k1> file not found` | `<m> succeeded, but some files do not exist. Continue adding?` | `[yes] [no]` |
| 4 | v | x | x | `nil` | `(nil info nil)` | `yes` | `0 succeeded, <k1> file not found` | `0 succeeded, but some files do not exist. Continue adding?` | `[yes] [no]` |
| 5 | x | v | v | `t` | `(t info presets)` | `info` | `<m> succeeded, <k2> name occupied, <k3> already exist` | `<m> succeeded, <k2> name occupied, <k3> already exist.` | `[OK]` |
| 6 | x | v | x | `nil` | `(nil info nil)` | `info` | `0 succeeded, <k2> name occupied, <k3> already exist` | `0 succeeded, <k2> name occupied, <k3> already exist.` | `[OK]` |
| 7 | x | x | v | `t` | `(t info presets)` | `nil` | `<n> succeeded` | none | none |
| 8 | x | x | x | — | — | — | — | — | — |

> `fileNotFound` = 有文件不存在，`error+warn` = `nameConflict` 或 `pathConflict` 任一非空。弹窗规则：`fileNotFound` 非空 → `yes`；仅 `error+warn` → `info`；全空 → `nil`。

> 成功时 `presets` 是**已有 presets + 成功条目的合并结果**，前端直接整体替换。失败时 `presets` 为 `nil`，`remaining` 的对应子列表保留输入路径供前端重试。

### 3.3 前后端交互路径

首次调用 `GLTi_addMultiFileCmd(existingPresets, cmdInput, '(t nil))`：

```text
首次调用返回
│
├─ 第一轮结束（成功部分先行落定）:
│   ├─ GLTv_config.cmdPresets ← presets（整体替换，全部失败时为原值不变）
│   ├─ 刷新报表
│   └─ cmdHintLabel ← info.hint
│
├─ remaining 全部为空 → 结束
│
├─ fileNotFound 非空
│   │                                    ← 从弹窗1开始进入第二轮决策
│   ├─ 弹窗1 "<m> succeeded, but some files do not exist. Continue?" [yes] [no]
│   │
│   ├─ no
│   │   ├─ cmdCommandField ← remaining（全部三类合并还原）
│   │   └─ 弹窗2 "<m> succeeded, <k2> name occupied, <k3> already exist. Reasons: <details>" [OK]
│   │
│   └─ yes
│       ├─ 以 remaining 中的全部路径构造新 cmdInput
│       └─ 第二次调用 GLTi_addMultiFileCmd(GLTv_config.cmdPresets, 新cmdInput, '(nil nil))
│           │
│           ├─ 第二轮结束:
│           │   ├─ GLTv_config.cmdPresets ← presets（整体替换）
│           │   ├─ 刷新报表
│           │   ├─ cmdHintLabel ← info.hint
│           │   ├─ cmdCommandField ← remaining（第二轮失败的条目还原）
│           │   └─ 弹窗2 "<m> succeeded, <k2> name occupied, <k3> already exist. Reasons: <details>" [OK]
│           │
│           └─ 全部失败
│               ├─ cmdHintLabel ← info.hint
│               └─ cmdCommandField ← remaining（全部还原）
│
└─ fileNotFound 为空，nameConflict 或 pathConflict 非空
    ├─ cmdCommandField ← remaining（冲突条目还原）
    └─ 弹窗2 "<m> succeeded, <k2> name occupied, <k3> already exist. Reasons: <details>" [OK]
```

### 3.4 后端内部职责

```text
for each line in content:

1. 文件存在校验:
   ├─ opts.validateFileExistence=t 时，检查该文件是否存在
   ├─ 不存在 → 记入 remaining.fileNotFound，跳过本条
   └─ 存在（或 opts.validateFileExistence=nil）→ 进入步骤 2

2. 名称处理:
   └─ 从文件路径提取文件名（去 .il/.ils 后缀，非法字符换 _，全非法→"untitled"）

3. 冲突检测 (名称 + 路径):
   ├─ 无冲突 → 继续步骤 4
   └─ 有冲突:
       ├─ 仅有路径冲突（path 已在 existingPresets 中）:
       │   └─ 记入 remaining.pathConflict（WARN：命令已存在，忽略即可）
       │
       ├─ 仅有名称冲突（生成的 name 已被占用）:
       │   └─ 记入 remaining.nameConflict（ERROR：生成名称冲突）
       │
       ├─ 路径+名称同时冲突（同一文件 path 和 name 都已存在）:
       │   └─ 记入 remaining.pathConflict（命令已存在）
       │
       └─ （opts.action 当前未使用，冲突直接归入 remaining；保留分支以备后续扩展）

4. 创建 preset:
   ├─ GLTi_getFileModifiedTime(path) → 失败使用 `""` 作为 lastModifiedTime
   └─ 构造条目: { name, path, type=file, menuEnabled=t, reminderEnabled=cmdInput.reminderEnabled, executionCount=0, lastModifiedTime }
   └─ 将该 preset 合并到 working presets 中（后续条目的冲突检测能看到本条）

结束后:
   ├─ 至少 1 条成功 → 将 working presets 合并到 existingPresets，返回 (t info presets)
   └─ 0 条成功 → 返回 (nil info nil)
```

> 三级分类：`fileNotFound` + `nameConflict`（ERROR，保留在输入框）| `pathConflict`（WARN，弹窗提示命令已存在，同样保留在输入框）。全部回填到 `cmdCommandField`。

---

## 第四章、命令模式

### 4.1 入参

调用：`GLTi_addCommandCmd(cmdSavePath, existingPresets, cmdInput, opts)`

| 参数 | 结构 / 值 |
| ------ | ---- |
| `cmdSavePath` | `GLTv_config.cmdSavePath` |
| `existingPresets` | `GLTv_config.cmdPresets` |
| `cmdInput` | `(name "<name>" content "<code>" reminderEnabled t/nil)`<br>`name` = `cmdNameField`（必填）<br>`content` = `cmdCommandField`（整体作为 SKILL 命令文本）<br>`reminderEnabled` = `cmdReminderCheck` |
| `opts` | `(validateFileExistence nil action nil/overwrite)`<br>命令模式不涉及文件校验，`validateFileExistence` 固定 `nil`；`action` 在名称冲突时用于 overwrite 重试 |

### 4.2 输入场景枚举

返回值 `(success info presets)`：

- `success`：`t` 或 `nil`
- `info`：始终存在，包含 hint 文本和弹窗信息，结构如下
- `presets`：成功时返回**修改后的完整** `cmdPresets` 列表，前端直接替换 `GLTv_config.cmdPresets`；否则为 `nil`

```lisp
info =
'(
  (mode
    (opts                         ; echo back of opts
      (validateFileExistence nil) ; always nil for command mode
      (action nil)
    )
  )
  (hint "hint text")             ; display string shown by frontend
  (popupMessage "popup text")    ; empty string `""` when no popup
  (popupType overwrite)          ; overwrite / yes / nil
)
```

| info 字段 | 说明 |
| --------- | ---- |
| `mode.opts` | 回传本次调用传入的 opts |
| `hint` | 前端直接展示的提示字符串 |
| `popupMessage` | 前端弹窗文案，无弹窗时为空字符串 `""` |
| `popupType` | `overwrite` → overwrite/cancel 弹窗；`yes` → yes/no 弹窗（写文件失败重试）；`nil` → 不弹窗，仅展示 hint |

| # | Scenario | success | return | popupType | hint | Popup | Buttons |
| --- | ---- | :---: | ------ | :---: | ------ | -------- | ------ |
| 1 | 无冲突 | `t` | `(t info presets)` | `nil` | `CMD <name> added successfully` | none | none |
| 2 | 名称冲突 | `nil` | `(nil info nil)` | `overwrite` | `Name already exists` | `Name already exists. Overwrite existing CMD?` | `[overwrite] [cancel]` |
| 3 | 写文件失败 | `nil` | `(nil info nil)` | `yes` | `<reason>` | `Write failed: <reason>. Retry?` | `[yes] [no]` |

> 成功时 `presets` 是**已有 presets + 新增 preset 的合并结果**，前端直接整体替换。失败时 `presets` 为 `nil`。

### 4.3 前后端交互路径

```text
GLTi_addCommandCmd(cmdSavePath, existingPresets, cmdInput, '(nil nil))
│
├─ 成功 (t info presets: popupType=nil)
│   ├─ GLTv_config.cmdPresets ← presets（整体替换）
│   ├─ 刷新 cmdPresetsReportField
│   └─ cmdHintLabel ← info.hint
│
├─ 名称冲突 (nil info nil: popupType=overwrite)
│   ├─ 前端弹窗: info.popupMessage [overwrite] [cancel]
│   └─ 用户选择:
│       ├─ cancel → cmdHintLabel ← info.hint → 终止
│       └─ overwrite → GLTi_addCommandCmd(cmdSavePath, existingPresets, cmdInput, '(nil overwrite)) → 回到本节点
│
└─ 写文件失败 (nil info nil: popupType=yes)
    ├─ 前端弹窗: info.popupMessage [yes] [no]
    ├─ yes → GLTi_addCommandCmd(cmdSavePath, existingPresets, cmdInput, '(nil nil)) → 回到本节点
    └─ no → cmdHintLabel ← info.hint → 终止
```

### 4.4 后端内部职责

```text
1. 冲突检测 (仅名称，路径由 cmdSavePath+cmdInput.name 唯一确定):
   ├─ 无冲突 → 继续步骤 2
   └─ 有冲突:
       ├─ opts.action=nil → 返回 (nil info nil; popupType=overwrite)
       └─ opts.action='overwrite → 继续步骤 2

2. GLTi_writeCmdFile(cmdSavePath, cmdInput.name, cmdInput.content) — 无论新增还是覆盖，均写物理文件
   ├─ 成功 → 继续步骤 3
   └─ 失败 → 返回 (nil info nil; popupType=yes, hint="<reason>")

3. GLTi_getFileModifiedTime(cmdSavePath/<cmdInput.name>.il)

4a. (新增 — 步骤 1 无冲突) 构造新 preset 并追加到 existingPresets，返回完整列表

4b. (overwrite — 步骤 1 名称冲突) 找到名称冲突的已有条目，原地修改：
   刷新 type → 'cmd。
   刷新 reminderEnabled → cmdInput.reminderEnabled。
   刷新 lastModifiedTime → 步骤 3 的时间。
   清零 executionCount → 0。
   列表顺序、menuEnabled 不变。返回 (t info existingPresets)
```

---

## 第五章、三种模式对比

| 维度 | 单行文件模式 | 多行文件模式 | 命令模式 |
| ------ | ------------- | ------------- | -------- |
| 返回值 | `(success info presets)` | `(success info presets)` | `(success info presets)` |
| 判定条件 | 恰好 1 个非空文件路径行 | 2 个及以上非空文件路径行，且每行都合法 | 不符合前两者 |
| Name 必填？ | 否 | 否（填写后会弹窗确认，继续则忽略） | 是 |
| 后端函数 | `GLTi_addSingleFileCmd` | `GLTi_addMultiFileCmd` | `GLTi_addCommandCmd` |
| 传 `cmdSavePath`？ | 否 | 否 | 是 |
| 冲突检测 | 名称 + 路径 | 名称 + 路径 | 仅名称 |
| 冲突选项 | overwrite / rename / cancel | 不适用（冲突归入 remaining） | overwrite / cancel |
| 写物理文件？ | 否 | 否 | 是 |
| 产出 preset 数量 | 1 | 每行 1 个 | 1 |
| Name 来源 | 用户输入或文件名自动生成 | 每行文件名自动生成 | 用户输入 |
| 部分失败 | 不涉及部分成功 | 可能 | 不会 |

---

## 第六章、成功后影响链

Add 成功后的内存变更（仅内存，不落盘。落盘和菜单重建在 OK/Apply 时统一执行）：

1. `GLTv_config.cmdPresets` ← presets（后端返回的完整列表，整体替换）
2. `cmdPresetsReportField` ← 刷新报表
3. `cmdHintLabel` ← info.hint

> 菜单项注册和菜单重建延迟到 OK/Apply 时统一执行。多行文件模式同理，新增的所有 preset 已在 presets 中。

---

## 附录、cmdHintLabel 实时状态

| 触发条件 | 显示 | 触发源 |
|---------|------|--------|
| Command 为空 | `"Command is required"` | `cmdAddButton` 点击后校验 |
| 命令模式且 Name 为空 | `"Name is required"` | `cmdAddButton` 点击后校验 |
| 多行文件模式且 Name 非空 | 弹窗 `"Name will be ignored in multi-line import. Names will be auto-generated from file names. Continue?"` | `cmdAddButton` 点击后校验 |
| Add 流程结束 | `info.hint` 的值 | `cmdAddButton` 点击 → 后端返回 |
