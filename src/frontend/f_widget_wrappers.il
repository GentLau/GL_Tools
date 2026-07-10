;; ===================================================================
;; f_widget_wrappers.il — Frontend widget wrapper module
;;
;; Responsibility: centralize all widget Read / Fill / SetEnabled wrappers,
;; as well as file-view / dialog wrappers.
;; Dependency: f_globals.il (GLTv_windowForm), u_path.il (GLTi_pathToAbsolute)
;; Note: this file only contains wrappers, no business logic and no CB.
;; ===================================================================

;; ===== file view / dialog wrappers =====

procedure(GLTf_openFileView(path)
  let((result)
    path = GLTi_pathToAbsolute(path)
    result = errset(view(path) nil)
    if(result then
      result = car(result)
      nil
    else
      nil  ;; TODO: 日志点位 — view 打开文件失败
    )
  )
)

procedure(GLTf_showWarningDialog(title message)
  hiDisplayAppDBox(?name 'GLT_WarningDialog
    ?dialogType hicWarningDialog
    ?buttonLayout 'Close
    ?dboxBanner title
    ?dboxText message)
)

procedure(GLTf_showInfoDialog(title message)
  hiDisplayAppDBox(?name 'GLT_InfoDialog
    ?dialogType hicInformationDialog
    ?buttonLayout 'Close
    ?dboxBanner title
    ?dboxText message)
)

procedure(GLTf_askYesNoDialog(title message)
  hiDisplayAppDBox(?name 'GLT_YesNoDialog
    ?dialogType hicQuestionDialog
    ?buttonLayout 'YesNo
    ?dboxBanner title
    ?dboxText message)
)

procedure(GLTf_askOkCancelDialog(title message okText)
  eq(
    hiDisplayUserDBox(
      ?name 'GLT_OkCancelDialog
      ?dialogType hicQuestionDialog
      ?dialogStyle 'modal
      ?dboxBanner title
      ?dboxText message
      ?buttons list(okText "Cancel")
      ?defaultButton 1
    )
    1
  )
)

;; ===== Page1: Basic Config =====

procedure(GLTf_configFileFieldFill(value)
  GLTv_windowForm->configTab->tabPage_Basic_Config->configFileField->value = value
)

procedure(GLTf_cacheDirFieldRead()
  GLTv_windowForm->configTab->tabPage_Basic_Config->cacheDirField->value
)

procedure(GLTf_cacheDirFieldFill(value)
  GLTv_windowForm->configTab->tabPage_Basic_Config->cacheDirField->value = value
)

procedure(GLTf_cacheDirHintLabelFill(value)
  GLTv_windowForm->configTab->tabPage_Basic_Config->cacheDirHintLabel->value = value
)

procedure(GLTf_logFileFieldRead()
  GLTv_windowForm->configTab->tabPage_Basic_Config->logFileField->value
)

procedure(GLTf_logFileFieldFill(value)
  GLTv_windowForm->configTab->tabPage_Basic_Config->logFileField->value = value
)

procedure(GLTf_logFileHintLabelFill(value)
  GLTv_windowForm->configTab->tabPage_Basic_Config->logFileHintLabel->value = value
)

procedure(GLTf_logToFileCheckRead()
  GLTv_windowForm->configTab->tabPage_Basic_Config->logToFileCheck->value
)

procedure(GLTf_logToFileCheckFill(value)
  GLTv_windowForm->configTab->tabPage_Basic_Config->logToFileCheck->value = value
)

procedure(GLTf_logToCIWCheckRead()
  GLTv_windowForm->configTab->tabPage_Basic_Config->logToCIWCheck->value
)

procedure(GLTf_logToCIWCheckFill(value)
  GLTv_windowForm->configTab->tabPage_Basic_Config->logToCIWCheck->value = value
)

procedure(GLTf_maxLogLinesFieldRead()
  GLTv_windowForm->configTab->tabPage_Basic_Config->maxLogLinesField->value
)

procedure(GLTf_maxLogLinesFieldFill(value)
  GLTv_windowForm->configTab->tabPage_Basic_Config->maxLogLinesField->value = if(stringp(value) then value else sprintf(nil "%d" value))
)

;; ===== Page2: Skill Management =====

procedure(GLTf_sourceDirInputFieldRead()
  GLTv_windowForm->configTab->tabPage_Skill_Management->sourceDirInputField->value
)

procedure(GLTf_sourceDirInputFieldFill(value)
  GLTv_windowForm->configTab->tabPage_Skill_Management->sourceDirInputField->value = value
)

procedure(GLTf_removeSourceButtonSetEnabled(flag)
  GLTv_windowForm->configTab->tabPage_Skill_Management->removeSourceButton->enabled = flag
)

procedure(GLTf_sourceDirsReportFieldFill(data)
  GLTv_windowForm->configTab->tabPage_Skill_Management->sourceDirsReportField->choices = data
  GLTv_windowForm->configTab->tabPage_Skill_Management->sourceDirsReportField->value = nil
)

procedure(GLTf_sourceDirsReportFieldReadSelectedItems()
  hiReportGetSelectedItems(GLTv_windowForm->configTab->tabPage_Skill_Management->sourceDirsReportField)
)

procedure(GLTf_sourceDirsReportFieldGetChoices()
  GLTv_windowForm->configTab->tabPage_Skill_Management->sourceDirsReportField->choices
)

procedure(GLTf_skillStatusLabelFill(value)
  GLTv_windowForm->configTab->tabPage_Skill_Management->skillStatusLabel->value = value
)

procedure(GLTf_scriptPathFieldRead()
  GLTv_windowForm->configTab->tabPage_Skill_Management->scriptPathField->value
)

procedure(GLTf_scriptPathFieldFill(value)
  GLTv_windowForm->configTab->tabPage_Skill_Management->scriptPathField->value = value
)

procedure(GLTf_removeScriptButtonSetEnabled(flag)
  GLTv_windowForm->configTab->tabPage_Skill_Management->removeScriptButton->enabled = flag
)

procedure(GLTf_skillReportFieldFill(data)
  GLTv_windowForm->configTab->tabPage_Skill_Management->skillReportField->choices = data
  GLTv_windowForm->configTab->tabPage_Skill_Management->skillReportField->value = nil
)

procedure(GLTf_skillReportFieldReadSelectedItems()
  hiReportGetSelectedItems(GLTv_windowForm->configTab->tabPage_Skill_Management->skillReportField)
)

procedure(GLTf_skillReportFieldGetChoices()
  GLTv_windowForm->configTab->tabPage_Skill_Management->skillReportField->choices
)

;; ===== Page3: CMD Management =====

procedure(GLTf_cmdSavePathFieldRead()
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdSavePathField->value
)

procedure(GLTf_cmdSavePathFieldFill(value)
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdSavePathField->value = value
)

procedure(GLTf_cmdSavePathHintLabelFill(value)
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdSavePathHintLabel->value = value
)

procedure(GLTf_cmdNameFieldRead()
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdNameField->value
)

procedure(GLTf_cmdNameFieldFill(value)
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdNameField->value = value
)

procedure(GLTf_cmdReminderCheckRead()
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdReminderCheck->value
)

procedure(GLTf_cmdReminderCheckFill(value)
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdReminderCheck->value = value
)

procedure(GLTf_cmdCommandFieldRead()
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdCommandField->value
)

procedure(GLTf_cmdCommandFieldFill(value)
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdCommandField->value = value
)

procedure(GLTf_cmdHintLabelFill(value)
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdHintLabel->value = value
)

procedure(GLTf_cmdRemoveButtonSetEnabled(flag)
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdRemoveButton->enabled = flag
)

procedure(GLTf_cmdPresetsReportFieldFill(data)
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdPresetsReportField->choices = data
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdPresetsReportField->value = nil
)

procedure(GLTf_cmdPresetsReportFieldReadSelectedItems()
  hiReportGetSelectedItems(GLTv_windowForm->configTab->tabPage_CMD_Management->cmdPresetsReportField)
)

procedure(GLTf_cmdPresetsReportFieldGetChoices()
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdPresetsReportField->choices
)

procedure(GLTf_cmdInsertToMenuButtonSetEnabled(flag)
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdInsertToMenuButton->enabled = flag
)

procedure(GLTf_cmdRemoveFromMenuButtonSetEnabled(flag)
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdRemoveFromMenuButton->enabled = flag
)

procedure(GLTf_cmdToggleAllButtonSetEnabled(flag label)
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdToggleAllButton->enabled = flag
  when(label
    GLTv_windowForm->configTab->tabPage_CMD_Management->cmdToggleAllButton->buttonText = label
  )
)

procedure(GLTf_cmdTransferButtonSetEnabled(flag)
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdTransferButton->enabled = flag
)
