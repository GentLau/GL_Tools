# GL_Tools 控件-操作-函数对照表

---

## Page1: Basic Config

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

---

## Page2: Skill Management

| 控件 | 类型 | 操作与函数 |
|------|------|------|
| sourceDirInputField | StringField | 读取：`GLTf_sourceDirInputFieldRead`<br>写入：`GLTf_sourceDirInputFieldFill`<br>ChangedCB：`GLTf_sourceDirInputFieldChangedCB`<br>BlurCB：`GLTf_sourceDirInputFieldBlurCB` |
| addSourceButton | Button | ClickCB：`GLTf_addSourceButtonCB` |
| removeSourceButton | Button | ClickCB：`GLTf_removeSourceButtonCB`<br>启用：`GLTf_removeSourceButtonSetEnabled` |
| sourceDirsReportField | ReportField | 写入：`GLTf_sourceDirsReportFieldFill`<br>刷新：`GLTf_sourceDirsReportFieldRefresh`<br>SelectionCB：`GLTf_sourceDirsReportFieldSelectionCB`<br>DoubleClickCB：`GLTf_sourceDirsReportFieldDoubleClickCB` |
| scanButton | Button | ClickCB：`GLTf_scanButtonCB` |
| skillStatusLabel | Label | 写入：`GLTf_skillStatusLabelFill`<br>刷新：`GLTf_skillStatusLabelRefresh` |
| scriptPathField | StringField | 读取：`GLTf_scriptPathFieldRead`<br>写入：`GLTf_scriptPathFieldFill`<br>ChangedCB：`GLTf_scriptPathFieldChangedCB`<br>BlurCB：`GLTf_scriptPathFieldBlurCB` |
| addScriptButton | Button | ClickCB：`GLTf_addScriptButtonCB` |
| removeScriptButton | Button | ClickCB：`GLTf_removeScriptButtonCB`<br>启用：`GLTf_removeScriptButtonSetEnabled` |
| skillReportField | ReportField | 写入：`GLTf_skillReportFieldFill`<br>刷新：`GLTf_skillReportFieldRefresh`<br>SelectionCB：`GLTf_skillReportFieldSelectionCB`<br>DoubleClickCB：`GLTf_skillReportFieldDoubleClickCB` |
| skillApplyButton | Button | ClickCB：`GLTf_skillApplyButtonCB` |
| reloadAllButton | Button | ClickCB：`GLTf_reloadAllButtonCB` |

---

## Page3: CMD Management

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
| cmdPresetsReportField | ReportField | 写入：`GLTf_cmdPresetsReportFieldFill`<br>刷新：`GLTf_cmdPresetsReportFieldRefresh`<br>SelectionCB：`GLTf_cmdPresetsReportFieldSelectionCB`<br>DoubleClickCB：`GLTf_cmdPresetsReportFieldDoubleClickCB` |
| cmdToggleAllButton | Button | ClickCB：`GLTf_cmdToggleAllButtonCB`<br>启用：`GLTf_cmdToggleAllButtonSetEnabled` |
| cmdTransferButton | Button | ClickCB：`GLTf_cmdTransferButtonCB`<br>启用：`GLTf_cmdTransferButtonSetEnabled` |

---

## 汇总

| 指标 | 数量 |
|------|:---:|
| 控件总数 | 37 |
| 操作-函数对（已有） | 99 |
| 操作-函数对（❌ 缺失） | 0 |
