# GL_Tools 前端函数定义

> 日期：2026-06-05
> 版本：v13
> 基于：h_01_UI_design.md / h_02_backend_design.md / h_补充_add_button_execution_paths.md / 代码设计规范.md
> 说明：本文件只定义前端函数。**每个控件的全部响应（CB）和操作（写入、刷新、启用/禁用）只通过该控件专属函数完成，严禁跨控件共用。** 后端函数见 m_05_function_spec.md。

---

## 一、控件-操作-函数对照表

### Page1: Basic Config

| 控件 | 类型 | 操作与函数 |
|------|------|------|
| configFileField | StringField | 写入：`GLTf_configFileFieldFill` |
| configFileViewButton | Button | ClickCB：`GLTf_configFileViewButtonCB` |
| cacheDirField | StringField | 读取：`GLTf_cacheDirFieldRead`<br>写入：`GLTf_cacheDirFieldFill`<br>ChangedCB：`GLTf_cacheDirFieldChangedCB`<br>BlurCB：`GLTf_cacheDirFieldBlurCB` |
| cacheDirHintLabel | Label | 写入：`GLTf_cacheDirHintLabelFill`<br>刷新：`GLTf_cacheDirHintLabelRefresh` |
| logFileField | StringField | 读取：`GLTf_logFileFieldRead`<br>写入：`GLTf_logFileFieldFill`<br>ChangedCB：`GLTf_logFileFieldChangedCB`<br>BlurCB：`GLTf_logFileFieldBlurCB` |
| logViewButton | Button | ClickCB：`GLTf_logViewButtonCB` |
| logFileHintLabel | Label | 写入：`GLTf_logFileHintLabelFill`<br>刷新：`GLTf_logFileHintLabelRefresh` |
| logToFileCheck | BooleanButton | 读取：`GLTf_logToFileCheckRead`<br>写入：`GLTf_logToFileCheckFill` |
| logToCIWCheck | BooleanButton | 读取：`GLTf_logToCIWCheckRead`<br>写入：`GLTf_logToCIWCheckFill` |
| maxLogLinesField | StringField | 读取：`GLTf_maxLogLinesFieldRead`<br>写入：`GLTf_maxLogLinesFieldFill`<br>ChangedCB：`GLTf_maxLogLinesFieldChangedCB`<br>BlurCB：`GLTf_maxLogLinesFieldBlurCB` |

### Page2: Skill Management

| 控件 | 类型 | 操作与函数 |
|------|------|------|
| sourceDirInputField | StringField | 读取：`GLTf_sourceDirInputFieldRead`<br>写入：`GLTf_sourceDirInputFieldFill` |
| addSourceButton | Button | ClickCB：`GLTf_addSourceButtonCB` |
| removeSourceButton | Button | ClickCB：`GLTf_removeSourceButtonCB`<br>启用：`GLTf_removeSourceButtonSetEnabled` |
| sourceDirsReportField | ReportField | 读取选中项：`GLTf_sourceDirsReportFieldReadSelectedItems`<br>写入：`GLTf_sourceDirsReportFieldFill`<br>刷新：`GLTf_sourceDirsReportFieldRefresh`<br>SelectionCB：`GLTf_sourceDirsReportFieldSelectionCB`<br>DoubleClickCB：`GLTf_sourceDirsReportFieldDoubleClickCB` |
| scanButton | Button | ClickCB：`GLTf_scanButtonCB` |
| skillStatusLabel | Label | 写入：`GLTf_skillStatusLabelFill`<br>刷新：`GLTf_skillStatusLabelRefresh` |
| scriptPathField | StringField | 读取：`GLTf_scriptPathFieldRead`<br>写入：`GLTf_scriptPathFieldFill` |
| addScriptButton | Button | ClickCB：`GLTf_addScriptButtonCB` |
| removeScriptButton | Button | ClickCB：`GLTf_removeScriptButtonCB`<br>启用：`GLTf_removeScriptButtonSetEnabled` |
| skillReportField | ReportField | 读取选中项：`GLTf_skillReportFieldReadSelectedItems`<br>写入：`GLTf_skillReportFieldFill`<br>刷新：`GLTf_skillReportFieldRefresh`<br>SelectionCB：`GLTf_skillReportFieldSelectionCB`<br>DoubleClickCB：`GLTf_skillReportFieldDoubleClickCB` |
| skillApplyButton | Button | ClickCB：`GLTf_skillApplyButtonCB` |
| reloadAllButton | Button | ClickCB：`GLTf_reloadAllButtonCB` |

### Page3: CMD Management

| 控件 | 类型 | 操作与函数 |
|------|------|------|
| cmdSavePathField | StringField | 读取：`GLTf_cmdSavePathFieldRead`<br>写入：`GLTf_cmdSavePathFieldFill`<br>ChangedCB：`GLTf_cmdSavePathFieldChangedCB`<br>BlurCB：`GLTf_cmdSavePathFieldBlurCB` |
| cmdSavePathHintLabel | Label | 写入：`GLTf_cmdSavePathHintLabelFill`<br>刷新：`GLTf_cmdSavePathHintLabelRefresh` |
| cmdNameField | StringField | 读取：`GLTf_cmdNameFieldRead`<br>写入：`GLTf_cmdNameFieldFill`<br>ChangedCB：`GLTf_cmdNameFieldChangedCB` |
| cmdReminderCheck | BooleanButton | 读取：`GLTf_cmdReminderCheckRead`<br>写入：`GLTf_cmdReminderCheckFill` |
| cmdCommandField | MLTextField | 读取：`GLTf_cmdCommandFieldRead`<br>写入：`GLTf_cmdCommandFieldFill`<br>ChangedCB：`GLTf_cmdCommandFieldChangedCB` |
| cmdRunButton | Button | ClickCB：`GLTf_cmdRunButtonCB` |
| cmdHintLabel | Label | 写入：`GLTf_cmdHintLabelFill`<br>刷新：`GLTf_cmdHintLabelRefresh` |
| cmdAddButton | Button | ClickCB：`GLTf_cmdAddButtonCB` |
| cmdRemoveButton | Button | ClickCB：`GLTf_cmdRemoveButtonCB`<br>启用：`GLTf_cmdRemoveButtonSetEnabled` |
| cmdInsertToMenuButton | Button | ClickCB：`GLTf_cmdInsertToMenuButtonCB`<br>启用：`GLTf_cmdInsertToMenuButtonSetEnabled` |
| cmdRemoveFromMenuButton | Button | ClickCB：`GLTf_cmdRemoveFromMenuButtonCB`<br>启用：`GLTf_cmdRemoveFromMenuButtonSetEnabled` |
| cmdRefreshButton | Button | ClickCB：`GLTf_cmdRefreshButtonCB` |
| cmdPresetsReportField | ReportField | 读取选中项：`GLTf_cmdPresetsReportFieldReadSelectedItems`<br>读取choices：`GLTf_cmdPresetsReportFieldGetChoices`<br>写入：`GLTf_cmdPresetsReportFieldFill`<br>刷新：`GLTf_cmdPresetsReportFieldRefresh`<br>SelectionCB：`GLTf_cmdPresetsReportFieldSelectionCB`<br>DoubleClickCB：`GLTf_cmdPresetsReportFieldDoubleClickCB`<br>choices索引↦presets条目：`GLTf_cmdGetSelectedPresets` |
| cmdToggleAllButton | Button | ClickCB：`GLTf_cmdToggleAllButtonCB`<br>启用：`GLTf_cmdToggleAllButtonSetEnabled` |
| cmdTransferButton | Button | ClickCB：`GLTf_cmdTransferButtonCB`<br>启用：`GLTf_cmdTransferButtonSetEnabled` |

---

## 二、窗口级流程函数

#### `GLTf_openConfigForm()`

- **输入**：无（隐式读取 `GLTv_windowForm`、`GLTv_bootstrap`）
- **输出**：`t` / `nil`
- **功能**：若 `GLTv_windowForm` 为 `nil`，依次调用 `GLTf_createConfigForm` 创建窗口 → `GLTi_loadConfig` 从磁盘加载配置到 `GLTv_config`（失败则用 `GLTv_bootstrap.defaults` 回填）→ `GLTf_rebuildSkillScriptStatusFromLoadedPaths` 重建 `skillScripts[].status` → `GLTf_fillConfigForm` 回填三页全部控件和报表；若窗口已存在则复用已有窗口
- **被调用点**：Bootstrap 初始化、菜单 `"config"` 回调
- **调用点**：`GLTf_createConfigForm`、`GLTi_loadConfig`、`GLTf_rebuildSkillScriptStatusFromLoadedPaths`、`GLTf_fillConfigForm`

#### `GLTf_createConfigForm()`

- **输入**：无
- **输出**：`form` — SKILL form 对象
- **功能**：创建窗口（标题 `"GL_Tools Config"`、初始尺寸 800×560），创建三个 tab 页（"Basic Config" / "Skill Management" / "CMD Management"），在每个 tab 内创建所有控件（StringField、MLTextField、BooleanButton、Button、Label、ReportField）并绑定各自的回调函数（CB）。创建底部 OK / Cancel / Defaults / Apply 四个窗口级按钮并绑定回调。窗体实例写入 `GLTv_windowForm`
- **被调用点**：`GLTf_openConfigForm`
- **调用点**：所有控件的创建 API（`hiCreateStringField`、`hiCreateButton`、`hiCreateReportField` 等）

#### `GLTf_fillConfigForm()`

- **输入**：无（隐式读取 `GLTv_config`、`GLTv_bootstrap`、`GLTv_loadedPaths`）
- **输出**：`t` / `nil`
- **功能**：将 `GLTv_config` 和 `GLTv_bootstrap` 中的持久化数据回填到三页全部控件（逐个调用控件的 Fill 函数）、刷新全部报表（逐个调用报表的 Refresh 函数）、刷新全部依赖按钮状态。用于窗口首次打开、Defaults 回填、OK/Apply 后重载
- **被调用点**：`GLTf_openConfigForm`、`GLTf_defaultsCB`
- **调用点**：所有控件的 Fill 函数、所有报表的 Refresh 函数、所有按钮的 SetEnabled 函数

#### `GLTf_collectConfigData()`

- **输入**：无（隐式读取各输入控件和 `GLTv_config`）
- **输出**：`config` — 与 `GLTv_config` 同结构的 assoc-list
- **功能**：通过各控件 Read 函数读取当前值（cacheDirField、logFileField、logToFileCheck、logToCIWCheck、maxLogLinesField、cmdSavePathField），报表数据直接从 `GLTv_config` 中读取（skillSourceDirs、skillScripts、cmdPresets），组装为完整配置对象
- **被调用点**：`GLTf_submitCB`
- **调用点**：`GLTf_cacheDirFieldRead`、`GLTf_logFileFieldRead`、`GLTf_logToFileCheckRead`、`GLTf_logToCIWCheckRead`、`GLTf_maxLogLinesFieldRead`、`GLTf_cmdSavePathFieldRead`

#### `GLTf_validateConfigData()`

- **输入**：`config` — 待校验配置对象
- **输出**：`(t validatedConfig)` 或 `(nil nil)`
- **功能**：逐字段校验 config 对象。配置类字段（cacheDir、logFile、cmdSavePath、maxLogLines）非法时回退到 `GLTv_config` 中已保存值，不阻塞流程；填写类字段非法时返回 `(nil nil)` 并弹窗提示用户修正
- **被调用点**：`GLTf_submitCB`
- **调用点**：`GLTi_valConfigField`

#### `GLTf_submitCB(form)`

- **输入**：`form` — 窗口 form 对象
- **输出**：`t` / `nil`
- **功能**：窗口底部标准完成按钮统一回调（Apply / OK / Close / Quit 共用）。流程：1) 防重入检查（若 `GLTv_doneInProgress=t` 则静默忽略并返回 nil）；2) 置 `GLTv_doneInProgress=t`；3) 调用 `GLTf_collectConfigData` 采集；4) 调用 `GLTf_validateConfigData` 校验；5) 调用 `GLTi_loadScripts` 加载已启用但未 loaded 的脚本；6) 调用 `GLTf_registerLoadedPaths` 注册已加载路径；7) 调用 `GLTf_rebuildSkillScriptStatusFromLoadedPaths` 刷新 status；8) 调用 `GLTi_saveConfig` 写盘；9) 写盘失败→弹窗"重试/放弃"：重试→重新写盘；放弃→结束流程并清除 `GLTv_doneInProgress`；10) 写盘成功→调用 `GLTf_registerBuiltinMenuItems` 和 `GLTf_rebuildMenu` 重建菜单；11) 清除 `GLTv_doneInProgress`。窗口是否关闭由 HI 框架标准按钮语义决定，本函数不显式区分 OK 与 Apply。
- **被调用点**：窗口底部 Apply / OK / Close / Quit 按钮回调
- **调用点**：`GLTf_collectConfigData`、`GLTf_validateConfigData`、`GLTi_loadScripts`、`GLTf_registerLoadedPaths`、`GLTf_rebuildSkillScriptStatusFromLoadedPaths`、`GLTi_saveConfig`、`GLTf_registerBuiltinMenuItems`、`GLTf_rebuildMenu`

#### `GLTf_cancelCB(form)`

- **输入**：`form` — 窗口 form 对象
- **输出**：`nil`
- **功能**：关闭窗口，清空 `GLTv_windowForm` 和 `GLTv_doneInProgress`，放弃所有未保存修改
- **被调用点**：Cancel 按钮回调、X / Esc
- **调用点**：无

#### `GLTf_defaultsCB(form)`

- **输入**：`form` — 窗口 form 对象
- **输出**：`t` / `nil`
- **功能**：用 `GLTv_bootstrap.defaults` 覆盖 `GLTv_config`（报表数据 skillSourceDirs / skillScripts / cmdPresets 全部清空），调用 `GLTf_fillConfigForm` 刷新整窗。仅回填控件，不写盘
- **被调用点**：Defaults 按钮回调
- **调用点**：`GLTf_fillConfigForm`

---

## 三、Page1 — Basic Config

### 控件：`configFileViewButton`

#### `GLTf_configFileViewButtonCB()`
- 检查配置文件是否存在；存在则查看，不存在弹 Warning
- **调用**：`GLTi_fileExists`

### 控件：`configFileField`

#### `GLTf_configFileFieldFill(value)`
- 将值写入 configFileField

### 控件：`cacheDirField`

#### `GLTf_cacheDirFieldChangedCB()`
- 按键时读取当前值，校验路径并刷新 cacheDirHintLabel
- **调用**：`GLTf_cacheDirFieldRead`、`GLTi_pathIsValid`、`GLTf_cacheDirHintLabelRefresh`

#### `GLTf_cacheDirFieldBlurCB()`
- 失焦时读取当前值，合法补尾 `/`，非法回退
- **调用**：`GLTf_cacheDirFieldRead`、`GLTi_pathIsValid`、`GLTi_pathEnsureTrailingSlash`、`GLTf_cacheDirFieldFill`

#### `GLTf_cacheDirFieldRead()`
- 读取 cacheDirField 当前值

#### `GLTf_cacheDirFieldFill(value)`
- 将值写入 cacheDirField

### 控件：`cacheDirHintLabel`

#### `GLTf_cacheDirHintLabelFill(value)`
- 将值写入 cacheDirHintLabel

#### `GLTf_cacheDirHintLabelRefresh(value, savedValue)`
- 刷新 cacheDirHintLabel 显示（Empty / 正常 / Save required / Invalid path format）
- **调用**：`GLTf_cacheDirHintLabelFill`

### 控件：`logViewButton`

#### `GLTf_logViewButtonCB()`
- 检查日志文件是否存在；存在则查看，不存在弹 Warning
- **调用**：`GLTi_fileExists`

### 控件：`logFileField`

#### `GLTf_logFileFieldChangedCB()`
- 按键时读取当前值，校验路径并刷新 logFileHintLabel
- **调用**：`GLTf_logFileFieldRead`、`GLTi_pathIsValid`、`GLTf_logFileHintLabelRefresh`

#### `GLTf_logFileFieldBlurCB()`
- 失焦时读取当前值，合法规范化，非法回退
- **调用**：`GLTf_logFileFieldRead`、`GLTi_pathIsValid`、`GLTf_logFileFieldFill`

#### `GLTf_logFileFieldRead()`
- 读取 logFileField 当前值

#### `GLTf_logFileFieldFill(value)`
- 将值写入 logFileField

### 控件：`logFileHintLabel`

#### `GLTf_logFileHintLabelFill(value)`
- 将值写入 logFileHintLabel

#### `GLTf_logFileHintLabelRefresh(value, savedValue)`
- 刷新 logFileHintLabel 显示
- **调用**：`GLTf_logFileHintLabelFill`

### 控件：`logToFileCheck`

#### `GLTf_logToFileCheckRead()`
- 读取 logToFileCheck 当前勾选状态

#### `GLTf_logToFileCheckFill(value)`
- 设置 logToFileCheck 勾选值

### 控件：`logToCIWCheck`

#### `GLTf_logToCIWCheckRead()`
- 读取 logToCIWCheck 当前勾选状态

#### `GLTf_logToCIWCheckFill(value)`
- 设置 logToCIWCheck 勾选值

### 控件：`maxLogLinesField`

#### `GLTf_maxLogLinesFieldChangedCB()`
- 按键时读取当前值，拦截非数字字符，写回过滤值
- **调用**：`GLTf_maxLogLinesFieldRead`、`GLTf_maxLogLinesFieldFill`

#### `GLTf_maxLogLinesFieldBlurCB()`
- 失焦时读取当前值，空值/非法值重置为 `GLTv_bootstrap.defaults.logConfig.maxLogLines`
- **调用**：`GLTf_maxLogLinesFieldRead`、`GLTf_maxLogLinesFieldFill`

#### `GLTf_maxLogLinesFieldRead()`
- 读取 maxLogLinesField 当前值

#### `GLTf_maxLogLinesFieldFill(value)`
- 将值写入 maxLogLinesField

---

## 四、Page2 — Skill Management

### 控件：`sourceDirInputField`

#### `GLTf_sourceDirInputFieldRead()`
- 读取 sourceDirInputField 当前值

#### `GLTf_sourceDirInputFieldFill(value)`
- 将值写入 sourceDirInputField

### 控件：`addSourceButton`

#### `GLTf_addSourceButtonCB()`
- 读取输入框值 → 校验路径 → 查重 → 追加到 `GLTv_config.skillSourceDirs` → 刷新报表 → 清空输入框
- **调用**：`GLTf_sourceDirInputFieldRead`、`GLTi_pathIsValid`、`GLTi_pathEnsureTrailingSlash`、`GLTf_sourceDirsReportFieldRefresh`、`GLTf_sourceDirInputFieldFill`

### 控件：`removeSourceButton`

#### `GLTf_removeSourceButtonCB()`
- 移除选中源目录并刷新报表
- **调用**：`GLTf_sourceDirsReportFieldRefresh`

#### `GLTf_removeSourceButtonSetEnabled(t)`
- 启用/禁用 removeSourceButton

### 控件：`sourceDirsReportField`

#### `GLTf_sourceDirsReportFieldSelectionCB()`
- 选中变化时刷新 removeSourceButton 状态
- **调用**：`GLTf_removeSourceButtonSetEnabled`

#### `GLTf_sourceDirsReportFieldDoubleClickCB()`
- 双击切换 `skillSourceDirs[selected].enabled`
- **调用**：`GLTf_sourceDirsReportFieldRefresh`

#### `GLTf_sourceDirsReportFieldRefresh()`
- 刷新 sourceDirsReportField
- **调用**：`GLTf_sourceDirsReportFieldFill`、`GLTf_removeSourceButtonSetEnabled`

#### `GLTf_sourceDirsReportFieldFill(data)`
- 将数据写入 sourceDirsReportField

### 控件：`scanButton`

#### `GLTf_scanButtonCB()`
- 调后端扫描脚本，增量追加到 `GLTv_config.skillScripts`，刷新报表和统计标签
- **调用**：`GLTi_scanSkillScripts`、`GLTf_skillReportFieldRefresh`、`GLTf_skillStatusLabelRefresh`

### 控件：`skillStatusLabel`

#### `GLTf_skillStatusLabelRefresh()`
- 根据脚本数量刷新 skillStatusLabel
- **调用**：`GLTf_skillStatusLabelFill`

#### `GLTf_skillStatusLabelFill(value)`
- 将值写入 skillStatusLabel

### 控件：`scriptPathField`

#### `GLTf_scriptPathFieldRead()`
- 读取 scriptPathField 当前值

#### `GLTf_scriptPathFieldFill(value)`
- 将值写入 scriptPathField

### 控件：`addScriptButton`

#### `GLTf_addScriptButtonCB()`
- 读取输入框值 → 校验路径 → 查重 → 追加到 `GLTv_config.skillScripts` → 刷新报表 → 清空输入框
- **调用**：`GLTf_scriptPathFieldRead`、`GLTi_pathIsValid`、`GLTf_skillReportFieldRefresh`、`GLTf_scriptPathFieldFill`

### 控件：`removeScriptButton`

#### `GLTf_removeScriptButtonCB()`
- 移除选中脚本并刷新报表
- **调用**：`GLTf_skillReportFieldRefresh`

#### `GLTf_removeScriptButtonSetEnabled(t)`
- 启用/禁用 removeScriptButton

### 控件：`skillApplyButton`

#### `GLTf_skillApplyButtonCB()`
- 加载新启用脚本，写回 status，注册 loadedPaths，刷新报表
- **调用**：`GLTi_loadScripts`、`GLTf_registerLoadedPaths`、`GLTf_rebuildSkillScriptStatusFromLoadedPaths`、`GLTf_skillReportFieldRefresh`

### 控件：`reloadAllButton`

#### `GLTf_reloadAllButtonCB()`
- 强制加载所有已启用脚本，写回 status，注册 loadedPaths，刷新报表
- **调用**：`GLTi_loadScripts`、`GLTf_registerLoadedPaths`、`GLTf_rebuildSkillScriptStatusFromLoadedPaths`、`GLTf_skillReportFieldRefresh`

### 控件：`skillReportField`

#### `GLTf_skillReportFieldSelectionCB()`
- 选中变化时刷新 removeScriptButton 状态
- **调用**：`GLTf_removeScriptButtonSetEnabled`

#### `GLTf_skillReportFieldDoubleClickCB()`
- 双击切换 `skillScripts[selected].enabled`
- **调用**：`GLTf_skillReportFieldRefresh`

#### `GLTf_skillReportFieldRefresh()`
- 刷新 skillReportField
- **调用**：`GLTf_skillReportFieldFill`、`GLTf_removeScriptButtonSetEnabled`

#### `GLTf_skillReportFieldFill(data)`
- 将数据写入 skillReportField

---

## 五、Page3 — CMD Management

### 控件：`cmdSavePathField`

#### `GLTf_cmdSavePathFieldChangedCB()`
- 按键时读取当前值，校验路径并刷新 cmdSavePathHintLabel
- **调用**：`GLTf_cmdSavePathFieldRead`、`GLTi_pathIsValid`、`GLTf_cmdSavePathHintLabelRefresh`

#### `GLTf_cmdSavePathFieldBlurCB()`
- 失焦时读取当前值，合法补尾 `/`，非法回退
- **调用**：`GLTf_cmdSavePathFieldRead`、`GLTi_pathEnsureTrailingSlash`、`GLTi_pathIsValid`、`GLTf_cmdSavePathFieldFill`

#### `GLTf_cmdSavePathFieldRead()`
- 读取 cmdSavePathField 当前值

#### `GLTf_cmdSavePathFieldFill(value)`
- 将值写入 cmdSavePathField

### 控件：`cmdSavePathHintLabel`

#### `GLTf_cmdSavePathHintLabelRefresh(value, savedValue)`
- 刷新 cmdSavePathHintLabel 显示
- **调用**：`GLTf_cmdSavePathHintLabelFill`

#### `GLTf_cmdSavePathHintLabelFill(value)`
- 将值写入 cmdSavePathHintLabel

### 控件：`cmdNameField`

#### `GLTf_cmdNameFieldChangedCB()`
- 按键时读取当前值，拦截非法字符，写回过滤值
- **调用**：`GLTf_cmdNameFieldRead`、`GLTi_strIsValidName`、`GLTf_cmdNameFieldFill`

#### `GLTf_cmdNameFieldRead()`
- 读取 cmdNameField 当前值

#### `GLTf_cmdNameFieldFill(value)`
- 将值写入 cmdNameField

### 控件：`cmdReminderCheck`

#### `GLTf_cmdReminderCheckRead()`
- 读取 cmdReminderCheck 当前勾选状态

#### `GLTf_cmdReminderCheckFill(value)`
- 设置 cmdReminderCheck 勾选值

### 控件：`cmdCommandField`

#### `GLTf_cmdCommandFieldChangedCB()`
- 记录用户当前内容

#### `GLTf_cmdCommandFieldRead()`
- 读取 cmdCommandField 当前值

#### `GLTf_cmdCommandFieldFill(value)`
- 将值写入 cmdCommandField

### 控件：`cmdHintLabel`

#### `GLTf_cmdHintLabelRefresh(message)`
- 刷新 cmdHintLabel 文本
- **调用**：`GLTf_cmdHintLabelFill`

#### `GLTf_cmdHintLabelFill(value)`
- 将值写入 cmdHintLabel

### 控件：`cmdRunButton`

#### `GLTf_cmdRunButtonCB()`
- 读取 Command 当前内容 → 判定模式并执行 Run
- **调用**：`GLTf_cmdCommandFieldRead`、`GLTf_classifyCmdMode`、`GLTi_executeFile`、`GLTi_executeExpr`、`GLTf_cmdHintLabelRefresh`

### 控件：`cmdAddButton`

#### `GLTf_cmdAddButtonCB()`
- 前端校验 → 判定模式 → 构造 `cmdInput`/`opts` → 调 Add 后端函数 → 处理弹窗/重试 → 刷新报表/提示
- **调用**：`GLTf_classifyCmdMode`、`GLTf_buildCmdInput`、`GLTf_buildAddOpts`、`GLTi_addSingleFileCmd`、`GLTi_addMultiFileCmd`、`GLTi_addCommandCmd`、`GLTf_cmdPresetsReportFieldRefresh`、`GLTf_cmdHintLabelRefresh`

### 控件：`cmdRemoveButton`

#### `GLTf_cmdRemoveButtonCB()`
- 命令类删物理文件，文件类删引用，刷新报表
- **调用**：`GLTi_deleteCmdFile`、`GLTf_cmdPresetsReportFieldRefresh`

#### `GLTf_cmdRemoveButtonSetEnabled(t)`
- 启用/禁用 cmdRemoveButton

### 控件：`cmdPresetsReportField`

#### `GLTf_cmdPresetsReportFieldSelectionCB()`
- 选中变化时刷新依赖按钮状态
- **调用**：`GLTf_cmdRemoveButtonSetEnabled`、`GLTf_cmdTransferButtonSetEnabled`、`GLTf_cmdInsertToMenuButtonSetEnabled`、`GLTf_cmdRemoveFromMenuButtonSetEnabled`

#### `GLTf_cmdPresetsReportFieldDoubleClickCB()`
- 回填 Name / Reminder / Command 编辑区
- **调用**：`GLTi_readFileContent`、`GLTf_cmdNameFieldFill`、`GLTf_cmdReminderCheckFill`、`GLTf_cmdCommandFieldFill`

#### `GLTf_cmdPresetsReportFieldRefresh()`
- 刷新 cmdPresetsReportField
- **调用**：`GLTf_cmdPresetsReportFieldFill`、`GLTf_cmdRemoveButtonSetEnabled`、`GLTf_cmdTransferButtonSetEnabled`、`GLTf_cmdInsertToMenuButtonSetEnabled`、`GLTf_cmdRemoveFromMenuButtonSetEnabled`、`GLTf_cmdToggleAllButtonSetEnabled`

#### `GLTf_cmdPresetsReportFieldFill(data)`
- 将数据写入 cmdPresetsReportField

### 控件：`cmdRefreshButton`

#### `GLTf_cmdRefreshButtonCB()`
- 逐条检查修改时间，必要时清零计数并更新时间
- **调用**：`GLTi_getFileModifiedTime`、`GLTf_cmdPresetsReportFieldRefresh`

### 控件：`cmdInsertToMenuButton`

#### `GLTf_cmdInsertToMenuButtonCB()`
- 将选中行 `menuEnabled` 置为 true，刷新报表
- **调用**：`GLTf_cmdPresetsReportFieldRefresh`

#### `GLTf_cmdInsertToMenuButtonSetEnabled(t)`
- 启用/禁用 cmdInsertToMenuButton

### 控件：`cmdRemoveFromMenuButton`

#### `GLTf_cmdRemoveFromMenuButtonCB()`
- 将选中行 `menuEnabled` 置为 false，刷新报表
- **调用**：`GLTf_cmdPresetsReportFieldRefresh`

#### `GLTf_cmdRemoveFromMenuButtonSetEnabled(t)`
- 启用/禁用 cmdRemoveFromMenuButton

### 控件：`cmdToggleAllButton`

#### `GLTf_cmdToggleAllButtonCB()`
- 全部启用/全部禁用切换
- **调用**：`GLTf_cmdPresetsReportFieldRefresh`

#### `GLTf_cmdToggleAllButtonSetEnabled(t, label)`
- 设置 cmdToggleAllButton 的使能状态与文案

### 控件：`cmdTransferButton`

#### `GLTf_cmdTransferButtonCB()`
- 将选中 CMD 转移到 `skillScripts`，刷新双方报表
- **调用**：`GLTf_cmdPresetsReportFieldRefresh`、`GLTf_skillReportFieldRefresh`

#### `GLTf_cmdTransferButtonSetEnabled(t)`
- 启用/禁用 cmdTransferButton

---

## 六、Cmd Add 辅助函数

#### `GLTf_classifyCmdMode()`

- **输入**：`content` — `cmdCommandField` 原始文本
- **输出**：`'singleFile` / `'multiFile` / `'command`
- **功能**：对 content 做预处理（去首尾空白、按换行分割、丢弃空行），随后按三模式规则判定：仅 1 个非空行且该行以 `/` 或 `./` 开头并以 `.il`/`.ils` 结尾 → `'singleFile`；2 个及以上非空行且每行均满足文件路径条件 → `'multiFile`；不符合以上两条 → `'command`
- **被调用点**：`GLTf_cmdAddButtonCB`、`GLTf_cmdRunButtonCB`
- **调用点**：`GLTi_strTrim`、`GLTi_strSplitLines`、`GLTi_pathIsFileLine`

#### `GLTf_buildCmdInput()`

- **输入**：无（隐式读取 `cmdNameField`、`cmdCommandField`、`cmdReminderCheck` 控件值）
- **输出**：`cmdInput` — `(name "<name>" content "<content>" reminderEnabled t/nil)`
- **功能**：从 Name / Command / Reminder 三个控件读取当前值（通过各自 Read 函数），组装为统一 `cmdInput` 结构
- **被调用点**：`GLTf_cmdAddButtonCB`
- **调用点**：`GLTf_cmdNameFieldRead`、`GLTf_cmdCommandFieldRead`、`GLTf_cmdReminderCheckRead`

#### `GLTf_buildAddOpts()`

- **输入**：`mode` — 模式符号，`userAction` — 弹窗选择符号或 `nil`
- **输出**：`opts` — `(validateFileExistence t/nil action nil/overwrite/rename)`
- **功能**：根据当前模式（单行/多行/命令）和用户弹窗选择（首次调用 / 重试时的 action），构造后端 Add 函数所需的 `opts` 参数
- **被调用点**：`GLTf_cmdAddButtonCB`
- **调用点**：无

---

## 七、菜单函数

#### `GLTf_rebuildMenu()`

- **输入**：无（隐式读取 `GLTv_menuItems`）
- **输出**：`t` / `nil`
- **功能**：销毁旧 `GLTv_menu` 对象，按 `GLTv_menuItems` 中有序列表逐项构建 SKILL menu 对象（id → label → callback → style），写入 `GLTv_menu` 并插入 CIW banner 末尾。`type='separator` 的项渲染为分隔线，`type='submenu` 的项递归构建子菜单
- **被调用点**：Bootstrap 初始化、`GLTf_submitCB`、第三方 `GLT_*` 扩展接口
- **调用点**：SKILL menu API（`hiCreateMenuItem`、`hiInsertBannerMenu` 等）

#### `GLTf_registerBuiltinMenuItems()`

- **输入**：无（隐式读取 `GLTv_config.cmdPresets`）
- **输出**：`t` / `nil`
- **功能**：向 `GLTv_menuItems` 注册内置项——固定项 `"config"`（回调：`GLTf_openConfigForm`）和 `"sep:cmd"`（分隔线）始终存在；遍历 `cmdPresets` 中 `menuEnabled=t` 的条目，分别注册 `"cmd:<name>"` 项（回调：查询文件修改时间 → 检查提醒 → 调用 `GLTi_executeFile` 执行）和菜单启用标记变更
- **被调用点**：Bootstrap 初始化、`GLTf_submitCB`
- **调用点**：无

#### `GLTf_registerLoadedPaths()`

- **输入**：无（隐式读取 `GLTv_config.skillScripts`，读写 `GLTv_loadedPaths`）
- **输出**：`t` / `nil`
- **功能**：遍历 `skillScripts`，将 `status="loaded"` 的脚本路径同步到 `GLTv_loadedPaths`（去重追加）。注意：此函数只做追加，不做移除；已 loaded 后被禁用的脚本路径保留在 `GLTv_loadedPaths` 中
- **被调用点**：Bootstrap 初始化、`GLTf_submitCB`、`GLTf_skillApplyButtonCB`、`GLTf_reloadAllButtonCB`
- **调用点**：无

#### `GLTf_rebuildSkillScriptStatusFromLoadedPaths()`

- **输入**：无（隐式读取 `GLTv_loadedPaths`，读写 `GLTv_config.skillScripts`）
- **输出**：`t` / `nil`
- **功能**：遍历 `skillScripts`，逐条判定 `path` 是否在 `GLTv_loadedPaths` 中——在则 `status="loaded"`，不在则 `status="unloaded"`。写回 `GLTv_config.skillScripts[].status`。此函数是 skillReportField 中 Status 列的数据源
- **被调用点**：Bootstrap 初始化、`GLTf_openConfigForm`、`GLTf_skillApplyButtonCB`、`GLTf_reloadAllButtonCB`、`GLTf_submitCB`
- **调用点**：无

---

## 八、控件包装函数

> 本章只定义包装函数，不定义任何 CB。所有前端业务函数只能通过本章函数间接读写控件、启停控件、创建控件或进入 Cadence 原生交互 API，不得直接访问 `GLTv_windowForm->...`、`view()`、`hiDisplayAppDBox()`、`hiCreate*()`。

### 8.1 Read 包装

| 函数 | 包装对象 | 功能 |
| ------ | ------ | ------ |
| `GLTf_cacheDirFieldRead()` | `cacheDirField.value` | 读取 cacheDirField 当前值 |
| `GLTf_logFileFieldRead()` | `logFileField.value` | 读取 logFileField 当前值 |
| `GLTf_logToFileCheckRead()` | `logToFileCheck.value` | 读取 logToFileCheck 当前勾选状态 |
| `GLTf_logToCIWCheckRead()` | `logToCIWCheck.value` | 读取 logToCIWCheck 当前勾选状态 |
| `GLTf_maxLogLinesFieldRead()` | `maxLogLinesField.value` | 读取 maxLogLinesField 当前值 |
| `GLTf_sourceDirInputFieldRead()` | `sourceDirInputField.value` | 读取 sourceDirInputField 当前值 |
| `GLTf_sourceDirsReportFieldReadSelectedItems()` | `sourceDirsReportField.selectedItems` | 读取 sourceDirsReportField 当前选中项索引列表 |
| `GLTf_scriptPathFieldRead()` | `scriptPathField.value` | 读取 scriptPathField 当前值 |
| `GLTf_skillReportFieldReadSelectedItems()` | `skillReportField.selectedItems` | 读取 skillReportField 当前选中项索引列表 |
| `GLTf_cmdSavePathFieldRead()` | `cmdSavePathField.value` | 读取 cmdSavePathField 当前值 |
| `GLTf_cmdNameFieldRead()` | `cmdNameField.value` | 读取 cmdNameField 当前值 |
| `GLTf_cmdReminderCheckRead()` | `cmdReminderCheck.value` | 读取 cmdReminderCheck 当前勾选状态 |
| `GLTf_cmdCommandFieldRead()` | `cmdCommandField.value` | 读取 cmdCommandField 当前值 |
| `GLTf_cmdPresetsReportFieldReadSelectedItems()` | `cmdPresetsReportField.selectedItems` | 读取 cmdPresetsReportField 当前选中项索引列表 |

### 8.2 Fill 包装

| 函数 | 包装对象 | 功能 |
| ------ | ------ | ------ |
| `GLTf_configFileFieldFill(value)` | `configFileField.value = value` | 写入 configFileField |
| `GLTf_cacheDirFieldFill(value)` | `cacheDirField.value = value` | 写入 cacheDirField |
| `GLTf_cacheDirHintLabelFill(value)` | `cacheDirHintLabel.value = value` | 写入 cacheDirHintLabel |
| `GLTf_logFileFieldFill(value)` | `logFileField.value = value` | 写入 logFileField |
| `GLTf_logFileHintLabelFill(value)` | `logFileHintLabel.value = value` | 写入 logFileHintLabel |
| `GLTf_logToFileCheckFill(value)` | `logToFileCheck.value = value` | 设置 logToFileCheck 勾选值 |
| `GLTf_logToCIWCheckFill(value)` | `logToCIWCheck.value = value` | 设置 logToCIWCheck 勾选值 |
| `GLTf_maxLogLinesFieldFill(value)` | `maxLogLinesField.value = value` | 写入 maxLogLinesField |
| `GLTf_sourceDirInputFieldFill(value)` | `sourceDirInputField.value = value` | 写入 sourceDirInputField |
| `GLTf_sourceDirsReportFieldFill(data)` | `sourceDirsReportField.choices/value` | 写入 sourceDirsReportField 显示数据并清空选择 |
| `GLTf_skillStatusLabelFill(value)` | `skillStatusLabel.value = value` | 写入 skillStatusLabel |
| `GLTf_scriptPathFieldFill(value)` | `scriptPathField.value = value` | 写入 scriptPathField |
| `GLTf_skillReportFieldFill(data)` | `skillReportField.choices/value` | 写入 skillReportField 显示数据并清空选择 |
| `GLTf_cmdSavePathFieldFill(value)` | `cmdSavePathField.value = value` | 写入 cmdSavePathField |
| `GLTf_cmdSavePathHintLabelFill(value)` | `cmdSavePathHintLabel.value = value` | 写入 cmdSavePathHintLabel |
| `GLTf_cmdNameFieldFill(value)` | `cmdNameField.value = value` | 写入 cmdNameField |
| `GLTf_cmdReminderCheckFill(value)` | `cmdReminderCheck.value = value` | 设置 cmdReminderCheck 勾选值 |
| `GLTf_cmdCommandFieldFill(value)` | `cmdCommandField.value = value` | 写入 cmdCommandField |
| `GLTf_cmdHintLabelFill(value)` | `cmdHintLabel.value = value` | 写入 cmdHintLabel |
| `GLTf_cmdPresetsReportFieldFill(data)` | `cmdPresetsReportField.choices/value` | 写入 cmdPresetsReportField 显示数据并清空选择 |

### 8.3 SetEnabled 包装

| 函数 | 包装对象 | 功能 |
| ------ | ------ | ------ |
| `GLTf_removeSourceButtonSetEnabled(flag)` | `removeSourceButton.enabled = flag` | 设置 removeSourceButton 启用状态 |
| `GLTf_removeScriptButtonSetEnabled(flag)` | `removeScriptButton.enabled = flag` | 设置 removeScriptButton 启用状态 |
| `GLTf_cmdRemoveButtonSetEnabled(flag)` | `cmdRemoveButton.enabled = flag` | 设置 cmdRemoveButton 启用状态 |
| `GLTf_cmdInsertToMenuButtonSetEnabled(flag)` | `cmdInsertToMenuButton.enabled = flag` | 设置 cmdInsertToMenuButton 启用状态 |
| `GLTf_cmdRemoveFromMenuButtonSetEnabled(flag)` | `cmdRemoveFromMenuButton.enabled = flag` | 设置 cmdRemoveFromMenuButton 启用状态 |
| `GLTf_cmdToggleAllButtonSetEnabled(flag, label)` | `cmdToggleAllButton.enabled/label` | 设置 cmdToggleAllButton 启用状态，并在给定 `label` 时同步更新按钮文字 |
| `GLTf_cmdTransferButtonSetEnabled(flag)` | `cmdTransferButton.enabled = flag` | 设置 cmdTransferButton 启用状态 |

### 8.4 文件查看包装

#### `GLTf_openFileView(path)`

- **输入**：`path` — 目标文件路径
- **输出**：`t` / `nil`
- **功能**：统一包装 `view(path)` 调用。只负责执行文件查看动作；是否允许查看、查看失败时是否提示，由外层业务函数决定
- **被调用点**：`GLTf_configFileViewButtonCB`、`GLTf_logViewButtonCB`、后续其他文件查看入口
- **调用点**：Cadence 文件查看 API（`view`）

### 8.5 弹窗包装

#### `GLTf_showWarningDialog(title, message)`

- **输入**：`title` — 弹窗标题；`message` — 弹窗正文
- **输出**：`t` / `nil`
- **功能**：统一包装只读告警弹窗，固定为 warning 风格 + Close 按钮。用于“文件不存在”“路径非法”“重复添加”等只提示、不分支的场景
- **被调用点**：`GLTf_configFileViewButtonCB`、`GLTf_logViewButtonCB`、`GLTf_addSourceButtonCB`、`GLTf_addScriptButtonCB`、后续其他告警场景
- **调用点**：Cadence 弹窗 API（`hiDisplayAppDBox`）

#### `GLTf_showInfoDialog(title, message)`

- **输入**：`title` — 弹窗标题；`message` — 弹窗正文
- **输出**：`t` / `nil`
- **功能**：统一包装信息提示弹窗，固定为 information 风格 + Close 按钮。用于导入结果汇总、加载结果摘要等告知型场景
- **被调用点**：`GLTf_cmdAddShowConflictInfo`、后续其他信息提示场景
- **调用点**：Cadence 弹窗 API（`hiDisplayAppDBox`）

#### `GLTf_askYesNoDialog(title, message)`

- **输入**：`title` — 弹窗标题；`message` — 弹窗正文
- **输出**：`t` / `nil`（Yes 返回 `t`，No / 取消返回 `nil`）
- **功能**：统一包装 Yes / No 交互弹窗。用于“是否继续”“是否重试”“是否忽略缺失文件后继续”等二选一分支场景
- **被调用点**：`GLTf_cmdAddButtonCB`、`GLTf_cmdAddHandleSingleResult`、`GLTf_cmdAddMultiFileRound`、`GLTf_cmdAddHandleCommandResult`、`GLTf_submitCB`
- **调用点**：Cadence 弹窗 API（`hiDisplayAppDBox`）

#### `GLTf_askOkCancelDialog(title, message, okText)`

- **输入**：`title` — 弹窗标题；`message` — 弹窗正文；`okText` — OK 按钮文案
- **输出**：`t` / `nil`（OK 返回 `t`，Cancel 返回 `nil`）
- **功能**：统一包装 OK / Cancel 交互弹窗，并允许自定义确认按钮文案。用于 overwrite、rename 等“确认一次性动作”的场景
- **被调用点**：`GLTf_cmdAddHandleSingleResult`、`GLTf_cmdAddHandleCommandResult`、后续其他确认型场景
- **调用点**：Cadence 弹窗 API（`hiDisplayAppDBox`）
