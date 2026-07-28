;; ===================================================================
;; tb_util.il - frontend tb shell
;;
;; Widget globals + full wrapper overrides + dialog recording + test infra.
;; One file, loaded after f_widget_wrappers.il. Each tb just loads this.
;; ===================================================================

printf("TB_SHELL_BUILD 2026-06-08 14:18:00\n")

;; ---- version ----
GLT_tb_version = "V0.92Beta"

;; ---- counters ----
TB_total = 0
TB_passed = 0
TB_failed = 0

;; ---- Page1 widget globals ----
TB_configFileField_value = ""
TB_cacheDirField_value = ""
TB_cacheDirHintLabel_value = ""
TB_logFileField_value = ""
TB_logFileHintLabel_value = ""
TB_logToFileCheck_value = t
TB_logToCIWCheck_value = t
TB_maxLogLinesField_value = ""

;; ---- Page2 widget globals ----
TB_sourceDirInputField_value = ""
TB_sourceDirsReportField_choices = nil
TB_removeSourceButton_enabled = nil
TB_skillStatusLabel_value = ""
TB_scriptPathField_value = ""
TB_skillReportField_choices = nil
TB_removeScriptButton_enabled = nil

;; ---- Page3 widget globals ----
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
;; dialog / view wrappers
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
;; Page1 Read
;; ===================================================================

procedure(GLTf_cacheDirFieldRead()
  TB_cacheDirField_value
)

procedure(GLTf_logFileFieldRead()
  TB_logFileField_value
)

procedure(GLTf_logToFileCheckRead()
  TB_logToFileCheck_value
)

procedure(GLTf_logToCIWCheckRead()
  TB_logToCIWCheck_value
)

procedure(GLTf_maxLogLinesFieldRead()
  TB_maxLogLinesField_value
)

;; ===================================================================
;; Page1 Fill
;; ===================================================================

procedure(GLTf_configFileFieldFill(value)
  TB_configFileField_value = value
)

procedure(GLTf_cacheDirFieldFill(value)
  TB_cacheDirField_value = value
)

procedure(GLTf_cacheDirHintLabelFill(value)
  TB_cacheDirHintLabel_value = value
)

procedure(GLTf_logFileFieldFill(value)
  TB_logFileField_value = value
)

procedure(GLTf_logFileHintLabelFill(value)
  TB_logFileHintLabel_value = value
)

procedure(GLTf_logToFileCheckFill(value)
  TB_logToFileCheck_value = value
)

procedure(GLTf_logToCIWCheckFill(value)
  TB_logToCIWCheck_value = value
)

procedure(GLTf_maxLogLinesFieldFill(value)
  TB_maxLogLinesField_value = if(stringp(value) then value else sprintf(nil "%d" value))
)

;; ===================================================================
;; Page2 Read
;; ===================================================================

procedure(GLTf_sourceDirInputFieldRead()
  TB_sourceDirInputField_value
)

procedure(GLTf_scriptPathFieldRead()
  TB_scriptPathField_value
)

;; ===================================================================
;; Page2 Fill
;; ===================================================================

procedure(GLTf_sourceDirInputFieldFill(value)
  TB_sourceDirInputField_value = value
)

procedure(GLTf_sourceDirsReportFieldFill(data)
  TB_sourceDirsReportField_choices = data
)

procedure(GLTf_skillStatusLabelFill(value)
  TB_skillStatusLabel_value = value
)

procedure(GLTf_scriptPathFieldFill(value)
  TB_scriptPathField_value = value
)

procedure(GLTf_skillReportFieldFill(data)
  TB_skillReportField_choices = data
)

;; ===================================================================
;; Page2 SetEnabled
;; ===================================================================

procedure(GLTf_removeSourceButtonSetEnabled(flag)
  TB_removeSourceButton_enabled = flag
)

procedure(GLTf_removeScriptButtonSetEnabled(flag)
  TB_removeScriptButton_enabled = flag
)

;; ===================================================================
;; Page2 ReadSelectedItems
;; ===================================================================

procedure(GLTf_sourceDirsReportFieldReadSelectedItems()
  TB_selected_sourceDirs
)

procedure(GLTf_skillReportFieldReadSelectedItems()
  TB_selected_skills
)

;; ===================================================================
;; Page3 Read
;; ===================================================================

procedure(GLTf_cmdSavePathFieldRead()
  TB_cmdSavePathField_value
)

procedure(GLTf_cmdNameFieldRead()
  TB_cmdNameField_value
)

procedure(GLTf_cmdReminderCheckRead()
  TB_cmdReminderCheck_value
)

procedure(GLTf_cmdCommandFieldRead()
  TB_cmdCommandField_value
)

;; ===================================================================
;; Page3 Fill
;; ===================================================================

procedure(GLTf_cmdSavePathFieldFill(value)
  TB_cmdSavePathField_value = value
)

procedure(GLTf_cmdSavePathHintLabelFill(value)
  TB_cmdSavePathHintLabel_value = value
)

procedure(GLTf_cmdNameFieldFill(value)
  TB_cmdNameField_value = value
)

procedure(GLTf_cmdReminderCheckFill(value)
  TB_cmdReminderCheck_value = value
)

procedure(GLTf_cmdCommandFieldFill(value)
  TB_cmdCommandField_value = value
)

procedure(GLTf_cmdHintLabelFill(value)
  TB_cmdHintLabel_value = value
)

procedure(GLTf_cmdPresetsReportFieldFill(data)
  TB_cmdPresetsReportField_choices = data
)

;; ===================================================================
;; Page3 SetEnabled
;; ===================================================================

procedure(GLTf_cmdRemoveButtonSetEnabled(flag)
  TB_cmdRemoveButton_enabled = flag
)

procedure(GLTf_cmdInsertToMenuButtonSetEnabled(flag)
  TB_cmdInsertToMenuButton_enabled = flag
)

procedure(GLTf_cmdRemoveFromMenuButtonSetEnabled(flag)
  TB_cmdRemoveFromMenuButton_enabled = flag
)

procedure(GLTf_cmdToggleAllButtonSetEnabled(flag label)
  TB_cmdToggleAllButton_enabled = flag
  when(label
    TB_cmdToggleAllButton_label = label
  )
)

procedure(GLTf_cmdTransferButtonSetEnabled(flag)
  TB_cmdTransferButton_enabled = flag
)

;; ===================================================================
;; Page3 ReadSelectedItems
;; ===================================================================

procedure(GLTf_cmdPresetsReportFieldReadSelectedItems()
  TB_selected_cmdPresets
)

;; ===================================================================
;; 辅助桩：为 defaultsCB 测试创建最小 form 环境
;; ===================================================================

procedure(TB_makeFullWindowForm()
  t
)
