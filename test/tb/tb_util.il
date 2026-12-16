;; ===================================================================
;; tb_util.il - frontend tb shell
;;
;; 职责：无头表单 mock（按 page/field 存状态）、对话框记录、断言与报表。
;; 用法：各前端 TB 在加载 f_widget_wrappers.il 之后加载本文件；
;;       本文件覆盖 f_widget_wrappers 的通用字段 helper，不覆盖具体业务函数。
;; ===================================================================

printf("TB_SHELL_BUILD 2026-12-16\n")

;; ---- version ----
GLT_tb_version = "V0.94Beta"

;; ---- counters ----
TB_total = 0
TB_passed = 0
TB_failed = 0

;; ---- Page1 widget state ----
TB_configFileField_value = ""
TB_cacheDirField_value = ""
TB_cacheDirHintLabel_value = ""
TB_logFileField_value = ""
TB_logFileHintLabel_value = ""
TB_logToFileCheck_value = t
TB_logToCIWCheck_value = t
TB_maxLogLinesField_value = ""

;; ---- Page2 widget state ----
TB_sourceDirInputField_value = ""
TB_sourceDirsReportField_choices = nil
TB_removeSourceButton_enabled = nil
TB_skillStatusLabel_value = ""
TB_scriptPathField_value = ""
TB_skillReportField_choices = nil
TB_removeScriptButton_enabled = nil

;; ---- Page3 widget state ----
TB_cmdSavePathField_value = ""
TB_cmdSavePathHintLabel_value = ""
TB_cmdNameField_value = ""
TB_cmdReminderCheck_value = nil
TB_cmdCommandField_value = ""
TB_cmdHintLabel_value = ""
TB_cmdPresetsReportField_choices = nil
TB_cmdRemoveButton_enabled = nil
TB_cmdInsertToMenuButton_enabled = nil
TB_cmdRemoveFromMenuButton_enabled = nil
TB_cmdToggleAllButton_enabled = nil
TB_cmdToggleAllButton_label = ""
TB_cmdTransferButton_enabled = nil

;; ---- dialog recording ----
TB_dialogCalls = nil
TB_dialogAnswerQueue = nil

;; ---- ReportField selections ----
TB_selected_sourceDirs = nil
TB_selected_skills = nil
TB_selected_cmdPresets = nil

;; ===================================================================
;; reset
;; ===================================================================

procedure(TB_reset()
  TB_total = 0
  TB_passed = 0
  TB_failed = 0

  TB_configFileField_value = ""
  TB_cacheDirField_value = ""
  TB_cacheDirHintLabel_value = ""
  TB_logFileField_value = ""
  TB_logFileHintLabel_value = ""
  TB_logToFileCheck_value = t
  TB_logToCIWCheck_value = t
  TB_maxLogLinesField_value = ""

  TB_sourceDirInputField_value = ""
  TB_sourceDirsReportField_choices = nil
  TB_removeSourceButton_enabled = nil
  TB_skillStatusLabel_value = ""
  TB_scriptPathField_value = ""
  TB_skillReportField_choices = nil
  TB_removeScriptButton_enabled = nil

  TB_cmdSavePathField_value = ""
  TB_cmdSavePathHintLabel_value = ""
  TB_cmdNameField_value = ""
  TB_cmdReminderCheck_value = nil
  TB_cmdCommandField_value = ""
  TB_cmdHintLabel_value = ""
  TB_cmdPresetsReportField_choices = nil
  TB_cmdRemoveButton_enabled = nil
  TB_cmdInsertToMenuButton_enabled = nil
  TB_cmdRemoveFromMenuButton_enabled = nil
  TB_cmdToggleAllButton_enabled = nil
  TB_cmdToggleAllButton_label = ""
  TB_cmdTransferButton_enabled = nil

  TB_dialogCalls = nil
  TB_dialogAnswerQueue = nil

  TB_selected_sourceDirs = nil
  TB_selected_skills = nil
  TB_selected_cmdPresets = nil
)

;; ===================================================================
;; assert / report
;; ===================================================================

procedure(TB_assert(condition message)
  TB_total = TB_total + 1
  if(condition then
    TB_passed = TB_passed + 1
    printf("  [PASS] %s\n" message)
  else
    TB_failed = TB_failed + 1
    printf("  [FAIL] %s\n" message)
  )
)

procedure(TB_report(testName)
  printf("\n===== %s =====\n" testName)
  printf("Total: %d  Passed: %d  Failed: %d\n" TB_total TB_passed TB_failed)
)

;; ===================================================================
;; dialog answer helpers
;; ===================================================================

procedure(TB_setDialogAnswer(answer)
  TB_dialogAnswerQueue = cons(answer TB_dialogAnswerQueue)
)

procedure(TB_popDialogAnswer()
  let((a)
    if(TB_dialogAnswerQueue then
      a = car(TB_dialogAnswerQueue)
      TB_dialogAnswerQueue = cdr(TB_dialogAnswerQueue)
      a
    else
      nil
    )
  )
)

procedure(TB_dialogCalled(type)
  let((found)
    found = nil
    foreach(c TB_dialogCalls
      when(eq(car(c) type) found = t)
    )
    found
  )
)

;; 返回最近一次指定类型弹窗的完整记录 (type title message ...)
procedure(TB_lastDialog(type)
  let((found)
    found = nil
    foreach(c TB_dialogCalls
      when(eq(car(c) type) && !found
        found = c
      )
    )
    found
  )
)

;; 返回最近一次指定类型弹窗的 title
procedure(TB_lastDialogTitle(type)
  let((d)
    d = TB_lastDialog(type)
    if(d then cadr(d) else "")
  )
)

;; 返回最近一次指定类型弹窗的 message
procedure(TB_lastDialogMessage(type)
  let((d)
    d = TB_lastDialog(type)
    if(d then caddr(d) else "")
  )
)

;; ===================================================================
;; 对话框 / 文件查看薄封装（无头 mock）
;; ===================================================================

procedure(GLTf_openFileView(path)
  TB_dialogCalls = cons(list('view path) TB_dialogCalls)
  t
)

procedure(GLTf_showWarningDialog(title message)
  TB_dialogCalls = cons(list('warning title message) TB_dialogCalls)
  t
)

procedure(GLTf_showInfoDialog(title message)
  TB_dialogCalls = cons(list('info title message) TB_dialogCalls)
  t
)

procedure(GLTf_askYesNoDialog(title message)
  TB_dialogCalls = cons(list('yesno title message) TB_dialogCalls)
  TB_popDialogAnswer()
)

procedure(GLTf_askOkCancelDialog(title message okText)
  TB_dialogCalls = cons(list('okcancel title message okText) TB_dialogCalls)
  TB_popDialogAnswer()
)

;; ===================================================================
;; 表单字段 mock（新通用 helper 接口）
;; ===================================================================

procedure(TB_textValue(value)
  cond(
    (stringp(value) value)
    (integerp(value) sprintf(nil "%d" value))
    (numberp(value) sprintf(nil "%L" value))
    (value sprintf(nil "%L" value))
    (t "")
  )
)

procedure(GLTf_fieldRead(page field)
  cond(
    ((eq page 'tabPage_Basic_Config)
      cond(
        ((eq field 'configFileField) TB_configFileField_value)
        ((eq field 'cacheDirField) TB_cacheDirField_value)
        ((eq field 'cacheDirHintLabel) TB_cacheDirHintLabel_value)
        ((eq field 'logFileField) TB_logFileField_value)
        ((eq field 'logFileHintLabel) TB_logFileHintLabel_value)
        ((eq field 'logToFileCheck) TB_logToFileCheck_value)
        ((eq field 'logToCIWCheck) TB_logToCIWCheck_value)
        ((eq field 'maxLogLinesField) TB_maxLogLinesField_value)
        (t nil)
      )
    )
    ((eq page 'tabPage_Skill_Management)
      cond(
        ((eq field 'sourceDirInputField) TB_sourceDirInputField_value)
        ((eq field 'skillStatusLabel) TB_skillStatusLabel_value)
        ((eq field 'scriptPathField) TB_scriptPathField_value)
        (t nil)
      )
    )
    ((eq page 'tabPage_CMD_Management)
      cond(
        ((eq field 'cmdSavePathField) TB_cmdSavePathField_value)
        ((eq field 'cmdSavePathHintLabel) TB_cmdSavePathHintLabel_value)
        ((eq field 'cmdNameField) TB_cmdNameField_value)
        ((eq field 'cmdReminderCheck) TB_cmdReminderCheck_value)
        ((eq field 'cmdCommandField) TB_cmdCommandField_value)
        ((eq field 'cmdHintLabel) TB_cmdHintLabel_value)
        (t nil)
      )
    )
    (t nil)
  )
)

procedure(GLTf_fieldSet(page field value)
  cond(
    ((eq page 'tabPage_Basic_Config)
      cond(
        ((eq field 'configFileField) TB_configFileField_value = value)
        ((eq field 'cacheDirField) TB_cacheDirField_value = value)
        ((eq field 'cacheDirHintLabel) TB_cacheDirHintLabel_value = value)
        ((eq field 'logFileField) TB_logFileField_value = value)
        ((eq field 'logFileHintLabel) TB_logFileHintLabel_value = value)
        ((eq field 'logToFileCheck) TB_logToFileCheck_value = value)
        ((eq field 'logToCIWCheck) TB_logToCIWCheck_value = value)
        ((eq field 'maxLogLinesField) TB_maxLogLinesField_value = TB_textValue(value))
        (t nil)
      )
    )
    ((eq page 'tabPage_Skill_Management)
      cond(
        ((eq field 'sourceDirInputField) TB_sourceDirInputField_value = value)
        ((eq field 'skillStatusLabel) TB_skillStatusLabel_value = value)
        ((eq field 'scriptPathField) TB_scriptPathField_value = value)
        (t nil)
      )
    )
    ((eq page 'tabPage_CMD_Management)
      cond(
        ((eq field 'cmdSavePathField) TB_cmdSavePathField_value = value)
        ((eq field 'cmdSavePathHintLabel) TB_cmdSavePathHintLabel_value = value)
        ((eq field 'cmdNameField) TB_cmdNameField_value = value)
        ((eq field 'cmdReminderCheck) TB_cmdReminderCheck_value = value)
        ((eq field 'cmdCommandField) TB_cmdCommandField_value = value)
        ((eq field 'cmdHintLabel) TB_cmdHintLabel_value = value)
        (t nil)
      )
    )
    (t nil)
  )
  t
)

procedure(GLTf_fieldSetEnabled(page field flag)
  cond(
    ((eq page 'tabPage_Skill_Management)
      cond(
        ((eq field 'removeSourceButton) TB_removeSourceButton_enabled = flag)
        ((eq field 'removeScriptButton) TB_removeScriptButton_enabled = flag)
        (t nil)
      )
    )
    ((eq page 'tabPage_CMD_Management)
      cond(
        ((eq field 'cmdRemoveButton) TB_cmdRemoveButton_enabled = flag)
        ((eq field 'cmdInsertToMenuButton) TB_cmdInsertToMenuButton_enabled = flag)
        ((eq field 'cmdRemoveFromMenuButton) TB_cmdRemoveFromMenuButton_enabled = flag)
        ((eq field 'cmdToggleAllButton) TB_cmdToggleAllButton_enabled = flag)
        ((eq field 'cmdTransferButton) TB_cmdTransferButton_enabled = flag)
        (t nil)
      )
    )
    (t nil)
  )
  t
)

procedure(GLTf_fieldSetText(page field text)
  when(eq(field 'cmdToggleAllButton)
    TB_cmdToggleAllButton_label = text
  )
  t
)

procedure(GLTf_reportFill(page field data)
  cond(
    ((eq page 'tabPage_Skill_Management)
      cond(
        ((eq field 'sourceDirsReportField)
          let(()
            TB_sourceDirsReportField_choices = data
            TB_selected_sourceDirs = nil
          )
        )
        ((eq field 'skillReportField)
          let(()
            TB_skillReportField_choices = data
            TB_selected_skills = nil
          )
        )
        (t nil)
      )
    )
    ((eq page 'tabPage_CMD_Management)
      cond(
        ((eq field 'cmdPresetsReportField)
          let(()
            TB_cmdPresetsReportField_choices = data
            TB_selected_cmdPresets = nil
          )
        )
        (t nil)
      )
    )
    (t nil)
  )
  t
)

procedure(GLTf_reportSelected(page field)
  cond(
    ((eq field 'sourceDirsReportField) TB_selected_sourceDirs)
    ((eq field 'skillReportField) TB_selected_skills)
    ((eq field 'cmdPresetsReportField) TB_selected_cmdPresets)
    (t nil)
  )
)

procedure(GLTf_reportChoices(page field)
  cond(
    ((eq field 'sourceDirsReportField) TB_sourceDirsReportField_choices)
    ((eq field 'skillReportField) TB_skillReportField_choices)
    ((eq field 'cmdPresetsReportField) TB_cmdPresetsReportField_choices)
    (t nil)
  )
)

;; ===================================================================
;; 兼容旧 TB：整窗环境占位（新 helper 不依赖 GLTv_windowForm）
;; ===================================================================

procedure(TB_makeFullWindowForm()
  t
)
