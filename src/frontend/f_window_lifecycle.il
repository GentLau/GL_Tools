;; ===================================================================
;; f_window_lifecycle.il — 配置窗口生命周期与整窗流程模块
;;
;; 职责：窗口创建、复用、关闭、整窗回填、整窗采集、整窗校验、OK/Apply/Cancel/Defaults、防重入
;; 依赖：u_string.il（GLTi_strEqual）, u_path.il（GLTi_pathIsValid）
;;       u_validation.il（GLTi_valConfigField）
;;       b_persistence.il（GLTi_loadConfig, GLTi_saveConfig）
;;       b_script.il（GLTi_loadScripts）
;;       f_basic_config.il, f_skill_management.il, f_cmd_management.il, f_menu.il
;; 持有变量：GLTv_windowForm, GLTv_doneInProgress
;; ===================================================================

;; 打开配置窗口（若不存在则创建，存在则复用并从磁盘重载）
procedure(GLTf_openConfigForm()
  let((loadResult preserveMask)
    loadResult = GLTi_loadConfig(GLTi_assocGet('configFilePath GLTv_bootstrap))
    preserveMask = list(list('cmdPresets 0 6) list('cmdPresets 0 7))   ; 保留executionCount + mtime
    if(GLTv_windowForm then
      ; 复用已有窗口：从磁盘重载配置（保留内存中的 cmdPresets 计数）
      if(car(loadResult) && caddr(loadResult) then
        GLTv_config = GLTf_configMerge(caddr(loadResult), GLTv_config, preserveMask)
        GLTi_writeLog('DEBUG "Config form reused, config reloaded from disk")
      else
        GLTi_writeLog('WARN "Config form reused, load failed, using cached")
      )
    else
      ; 首次打开：创建窗口
      GLTf_createConfigForm()
      GLTi_writeLog('DEBUG "Config form created")
      if(car(loadResult) then
        if(caddr(loadResult) then
          GLTv_config = GLTf_configMerge(caddr(loadResult), GLTv_config, preserveMask)
          GLTi_writeLog('DEBUG "Config form created, config loaded fresh")
        else
          GLTv_config = GLTi_assocGet('defaults GLTv_bootstrap)
          GLTi_writeLog('INFO "Config form created, using defaults")
        )
      else
        GLTi_writeLog('WARN "Config form created, load failed")
      )
    )
    GLTf_rebuildSkillScriptStatusFromLoadedPaths()
    GLTf_fillConfigForm()
    hiDisplayForm(GLTv_windowForm)
    t
  )
)


;; 以 newConfig 为底，mask 指定的行列从 oldConfig 保留
;; mask: list of (field row col) — row/col 均为 1-based, 0=全部
;;   (field 0 0) → 整字段; (field 0 N) → 所有行第N列; (field N 0) → 第N行; (field N M) → 第N行第M列
;; mask = nil 或 oldConfig = nil 时直接返回 newConfig
procedure(GLTf_configMerge(newConfig oldConfig mask)
  prog((merged field row col newList oldList mergedList i)
    unless(oldConfig return(newConfig))
    merged = newConfig
    foreach(entry mask
      field = nth(0 entry)
      row   = nth(1 entry)
      col   = nth(2 entry)
      newList = GLTi_assocGet(field merged)   ; 读累积结果,非原始new,保证多mask累加
      oldList = GLTi_assocGet(field oldConfig)
      cond(
        ; (field 0 0) 整字段替换
        (eq(row 0) && eq(col 0)
          merged = GLTi_assocSet(field GLTi_assocGet(field oldConfig) merged)
        )
        ; (field 0 col) 所有行第col列
        (eq(row 0) && newList && oldList
          mergedList = nil
          for(i 0 length(newList) - 1
            mergedList = append1(mergedList
              if(i < length(oldList) then
                GLTf_replaceCell(nth(i newList) nth(i oldList) col)
              else nth(i newList))
            )
          )
          merged = GLTi_assocSet(field mergedList merged)
        )
        ; (field row 0) 第row行全部
        (eq(col 0) && newList && oldList
          mergedList = nil
          for(i 0 length(newList) - 1
            mergedList = append1(mergedList
              if(eq(i + 1 row) && i < length(oldList) then nth(i oldList)
              else nth(i newList))
            )
          )
          merged = GLTi_assocSet(field mergedList merged)
        )
        ; (field row col) 第row行第col列
        (newList && oldList
          mergedList = nil
          for(i 0 length(newList) - 1
            mergedList = append1(mergedList
              if(eq(i + 1 row) && i < length(oldList) then
                GLTf_replaceCell(nth(i newList) nth(i oldList) col)
              else nth(i newList))
            )
          )
          merged = GLTi_assocSet(field mergedList merged)
        )
      )
    )
    return(merged)
  )
)

;; 以 newRow 为底，第 col 列取 oldRow 的值（col: 1-based）
procedure(GLTf_replaceCell(newRow oldRow col)
  let((result i)
    result = nil
    i = 0
    foreach(v newRow
      result = append1(result
        if(eq(i + 1 col) then nth(i oldRow) else v))
      i = i + 1
    )
    result
  )
)

;; 注意：各 StringField 的 ?callback（原 BlurCB）已移除。
;; 规避 modify→blur 联动 bug，改为 GLTf_submitCB 内手动触发。
;; 详见 report/已知问题_历史.md。
procedure(GLTf_createConfigForm()
  let((defaults logDefaults tabFields page1Fields page2Fields page3Fields)
    defaults = GLTi_assocGet('defaults GLTv_bootstrap)
    logDefaults = GLTi_assocGet('logConfig defaults)

    ; === Page1: Basic Config ===
    page1Fields = list(
      list(hiCreateFrameField(?name 'filePathsFrame ?labelText "File Paths") 10:10 740:125 16)
      list(hiCreateStringField(?name 'configFileField ?prompt "Config File:" ?value "" ?editable nil ?enabled t) 30:40 600:30 120)
      list(hiCreateButton(?name 'configFileViewButton ?buttonText "View"
        ?callback 'GLTf_configFileViewButtonCB) 640:40 70:30)
      list(hiCreateFileSelectorField(?name 'cacheDirField ?mode 'directoryOnly
        ?prompt "Cache Dir:" ?value ""
        ?editable t ?enabled t
        ?modifyCallback 'GLTf_cacheDirFieldChangedCB) 30:75 600:30 120)
      list(hiCreateLabel(?name 'cacheDirHintLabel ?labelText " ") 160:105 550:20)

      list(hiCreateFrameField(?name 'logSettingsFrame ?labelText "Log Settings") 10:145 740:170 16)
      list(hiCreateFileSelectorField(?name 'logFileField ?mode 'anyFile
        ?prompt "Log File:" ?value ""
        ?editable t ?enabled t
        ?modifyCallback 'GLTf_logFileFieldChangedCB) 30:175 600:30 120)
      list(hiCreateButton(?name 'logViewButton ?buttonText "View"
        ?callback 'GLTf_logViewButtonCB) 640:175 70:30)
      list(hiCreateLabel(?name 'logFileHintLabel ?labelText " ") 160:210 550:20)
      list(hiCreateBooleanButton(?name 'logToFileCheck ?buttonText "Log To File"
        ?buttonLocation 'left
        ?value GLTi_assocGet('logToFile logDefaults)
        ?defValue GLTi_assocGet('logToFile logDefaults)) 30:240 160:30)
      list(hiCreateBooleanButton(?name 'logToCIWCheck ?buttonText "Log To CIW"
        ?buttonLocation 'left
        ?value GLTi_assocGet('logToCIW logDefaults)
        ?defValue GLTi_assocGet('logToCIW logDefaults)) 210:240 160:30)
      list(hiCreateStringField(?name 'maxLogLinesField ?prompt "Max Log Lines:" ?value ""
        ?editable t ?enabled t
        ?modifyCallback 'GLTf_maxLogLinesFieldChangedCB) 30:275 320:30 120)
    )

    ; === Page2: Skill Management ===
    page2Fields = list(
      list(hiCreateFrameField(?name 'scriptScanFrame ?labelText "Script Scan") 10:10 740:260 16)
      list(hiCreateFileSelectorField(?name 'sourceDirInputField ?mode 'directoryOnly
        ?prompt "Source Dir:" ?value ""
        ?editable t ?enabled t) 30:40 600:30 120)
      list(hiCreateButton(?name 'addSourceButton ?buttonText "Add Source"
        ?callback 'GLTf_addSourceButtonCB) 30:75 100:30)
      list(hiCreateButton(?name 'removeSourceButton ?buttonText "Remove Source"
        ?callback 'GLTf_removeSourceButtonCB) 140:75 120:30)
      list(hiCreateReportField(?name 'sourceDirsReportField
        ?headers '(("Scan" 40 left string t) ("Source Dir" 480 left string t))
        ?selectMode 'extended
        ?callback 'GLTf_sourceDirsReportFieldSelectionCB
        ?doubleClickCB 'GLTf_sourceDirsReportFieldDoubleClickCB) 30:110 610:110)
      list(hiCreateButton(?name 'scanButton ?buttonText "Scan & Add"
        ?callback 'GLTf_scanButtonCB) 30:230 100:25)
      list(hiCreateLabel(?name 'skillStatusLabel ?labelText "Scripts found: 0") 140:230 220:25)

      list(hiCreateFrameField(?name 'scriptMgmtFrame ?labelText "Script Management") 10:290 740:310 16)
      list(hiCreateFileSelectorField(?name 'scriptPathField ?mode 'existingFile
        ?prompt "Script Path:" ?value ""
        ?editable t ?enabled t) 30:320 600:30 120)
      list(hiCreateButton(?name 'addScriptButton ?buttonText "Add Script"
        ?callback 'GLTf_addScriptButtonCB) 30:355 100:30)
      list(hiCreateButton(?name 'removeScriptButton ?buttonText "Remove Script"
        ?callback 'GLTf_removeScriptButtonCB) 140:355 120:30)
      list(hiCreateReportField(?name 'skillReportField
        ?headers '(("Use" 40 left string t) ("Name" 140 left string t) ("Status" 80 left string t) ("Path" 280 left string t))
        ?selectMode 'extended
        ?callback 'GLTf_skillReportFieldSelectionCB
        ?doubleClickCB 'GLTf_skillReportFieldDoubleClickCB) 30:390 610:180)
      list(hiCreateButton(?name 'skillApplyButton ?buttonText "Apply"
        ?callback 'GLTf_skillApplyButtonCB) 290:355 80:30)
      list(hiCreateButton(?name 'reloadAllButton ?buttonText "Reload All"
        ?callback 'GLTf_reloadAllButtonCB) 380:355 100:30)
    )

    ; === Page3: CMD Management ===
    page3Fields = list(
      list(hiCreateFrameField(?name 'cmdPathFrame ?labelText "Path Setting") 10:10 740:85 16)
      list(hiCreateFileSelectorField(?name 'cmdSavePathField ?mode 'directoryOnly
        ?prompt "IL Save Path:" ?value ""
        ?editable t ?enabled t
        ?modifyCallback 'GLTf_cmdSavePathFieldChangedCB) 30:40 600:30 120)
      list(hiCreateLabel(?name 'cmdSavePathHintLabel ?labelText " ") 160:70 550:20)

      list(hiCreateFrameField(?name 'cmdSettingFrame ?labelText "CMD Setting") 10:105 740:245 16)
      list(hiCreateStringField(?name 'cmdNameField ?prompt "Name:" ?value ""
        ?editable t ?enabled t
        ?modifyCallback 'GLTf_cmdNameFieldChangedCB) 30:135 320:30 120)
      list(hiCreateBooleanButton(?name 'cmdReminderCheck ?buttonText "Confirm on re-run"
        ?buttonLocation 'left
        ?value nil
        ?defValue nil) 370:135 180:30)
      list(hiCreateMLTextField(?name 'cmdCommandField ?prompt "Command:"
        ?value ""
        ?defValue ""
        ?changeCB 'GLTf_cmdCommandFieldChangedCB) 30:170 590:110 120)
      list(hiCreateButton(?name 'cmdRunButton ?buttonText "Run"
        ?callback 'GLTf_cmdRunButtonCB) 630:170 80:25)
      list(hiCreateLabel(?name 'cmdHintLabel ?labelText " ") 210:305 500:25)
      list(hiCreateButton(?name 'cmdAddButton ?buttonText "Add"
        ?callback 'GLTf_cmdAddButtonCB) 30:305 80:30)
      list(hiCreateButton(?name 'cmdRemoveButton ?buttonText "Remove"
        ?callback 'GLTf_cmdRemoveButtonCB) 120:305 80:30)

      list(hiCreateFrameField(?name 'cmdCommandsFrame ?labelText "Commands") 10:365 740:285 16)
      list(hiCreateButton(?name 'cmdInsertToMenuButton ?buttonText "Insert to Menu"
        ?callback 'GLTf_cmdInsertToMenuButtonCB) 30:395 120:30)
      list(hiCreateButton(?name 'cmdRemoveFromMenuButton ?buttonText "Remove from Menu"
        ?callback 'GLTf_cmdRemoveFromMenuButtonCB) 160:395 140:30)
      list(hiCreateButton(?name 'cmdRefreshButton ?buttonText "Refresh"
        ?callback 'GLTf_cmdRefreshButtonCB) 600:395 80:30)
      list(hiCreateButton(?name 'cmdToggleAllButton ?buttonText "Insert All to Menu"
        ?callback 'GLTf_cmdToggleAllButtonCB) 30:610 150:30)
      list(hiCreateButton(?name 'cmdTransferButton ?buttonText "Move to Skill"
        ?callback 'GLTf_cmdTransferButtonCB) 540:610 120:30)
      list(hiCreateReportField(?name 'cmdPresetsReportField
        ?headers '(("Menu" 55 left string t) ("Src" 45 left string t) ("Name" 130 left string t)
                   ("Path" 225 left string t) ("Cnt" 45 left int t) ("Modified" 115 left string t) ("Rem" 35 left string t))
        ?selectMode 'extended
        ?callback 'GLTf_cmdPresetsReportFieldSelectionCB
        ?doubleClickCB 'GLTf_cmdPresetsReportFieldDoubleClickCB) 30:440 680:155)
    )

    tabFields = hiCreateTabField(
      ?name 'configTab
      ?tabs list("Basic Config" "Skill Management" "CMD Management")
      ?pageBase 'tabPage
      ?tabPlacement 'top
      ?fields list(page1Fields page2Fields page3Fields)
    )

    GLTv_windowForm = hiCreateAppForm(
      ?name 'GLT_ConfigForm
      ?formTitle "GL_Tools Config"
      ?initialSize list(780 760)
      ?dialogStyle 'modeless
      ?dontBlock t
      ?buttonLayout '(OKCancelApply (Defaults GLTf_defaultsCB))
      ?callback list('GLTf_submitCB 'GLTf_cancelCB)
      ?fields list(list(tabFields 10:10 760:690))
    )

    ; -- Page1: cacheDirField --
    GLTv_windowForm->configTab->tabPage_Basic_Config->cacheDirField->hiSimplifyFilename = t
    GLTv_windowForm->configTab->tabPage_Basic_Config->cacheDirField->hiFileDialogCaption = "Select Cache Directory"

    ; -- Page1: logFileField --
    GLTv_windowForm->configTab->tabPage_Basic_Config->logFileField->hiSimplifyFilename = t
    GLTv_windowForm->configTab->tabPage_Basic_Config->logFileField->hiFileDialogCaption = "Select Log File"
    GLTv_windowForm->configTab->tabPage_Basic_Config->logFileField->hiFileDialogFilter = "Log File (*.log);;All Files (*)"

    ; -- Page2: sourceDirInputField --
    GLTv_windowForm->configTab->tabPage_Skill_Management->sourceDirInputField->hiSimplifyFilename = t
    GLTv_windowForm->configTab->tabPage_Skill_Management->sourceDirInputField->hiFileDialogCaption = "Select Source Directory"

    ; -- Page2: scriptPathField --
    GLTv_windowForm->configTab->tabPage_Skill_Management->scriptPathField->hiSimplifyFilename = t
    GLTv_windowForm->configTab->tabPage_Skill_Management->scriptPathField->hiFileDialogCaption = "Select SKILL Script"
    GLTv_windowForm->configTab->tabPage_Skill_Management->scriptPathField->hiFileDialogFilter = "SKILL Script (*.il *.ils);;All Files (*)"

    ; -- Page3: cmdSavePathField --
    GLTv_windowForm->configTab->tabPage_CMD_Management->cmdSavePathField->hiSimplifyFilename = t
    GLTv_windowForm->configTab->tabPage_CMD_Management->cmdSavePathField->hiFileDialogCaption = "Select CMD Save Directory"
  )
)
; ====== END OLD createConfigForm ======


;; 将 GLTv_config 中的数据回填到三页全部控件
procedure(GLTf_fillConfigForm()
  ; Page1
  GLTf_fieldSet('tabPage_Basic_Config 'configFileField GLTi_assocGet('configFilePath GLTv_bootstrap))
  GLTf_fieldSet('tabPage_Basic_Config 'cacheDirField GLTi_assocGet('cacheDir GLTv_config))
  let((logSub)
    logSub = GLTi_assocGet('logConfig GLTv_config)
    unless(logSub
      GLTi_writeLog('WARN "logConfig key missing during form fill"))
    when(logSub
      GLTf_fieldSet('tabPage_Basic_Config 'logFileField GLTi_assocGet('logFilePath logSub))
      GLTf_fieldSet('tabPage_Basic_Config 'logToFileCheck GLTi_assocGet('logToFile logSub))
      GLTf_fieldSet('tabPage_Basic_Config 'logToCIWCheck GLTi_assocGet('logToCIW logSub))
      GLTf_fieldSet('tabPage_Basic_Config 'maxLogLinesField GLTi_assocGet('maxLogLines logSub))
    )
  )
  ; Page2
  GLTf_sourceDirsReportFieldRefresh()
  GLTf_skillReportFieldRefresh()
  GLTf_fieldSet('tabPage_Skill_Management 'skillStatusLabel "")
  ; Page3
  GLTf_fieldSet('tabPage_CMD_Management 'cmdSavePathField GLTi_assocGet('cmdSavePath GLTv_config))
  GLTf_cmdPresetsReportFieldRefresh()
  ; 初始禁用按钮
  GLTf_fieldSetEnabled('tabPage_Skill_Management 'removeSourceButton nil)
  GLTf_fieldSetEnabled('tabPage_Skill_Management 'removeScriptButton nil)
  GLTf_fieldSetEnabled('tabPage_CMD_Management 'cmdRemoveButton nil)
  GLTf_fieldSetEnabled('tabPage_CMD_Management 'cmdTransferButton nil)
  GLTf_fieldSetEnabled('tabPage_CMD_Management 'cmdInsertToMenuButton nil)
  GLTf_fieldSetEnabled('tabPage_CMD_Management 'cmdRemoveFromMenuButton nil)
)

;; 从三页控件采集当前值，组装为 config 对象
procedure(GLTf_collectConfigData()
  let((logSub)
    logSub = GLTi_assocGet('logConfig GLTv_config)
    list(
      list('cacheDir GLTf_fieldRead('tabPage_Basic_Config 'cacheDirField))
      list('cmdSavePath GLTf_fieldRead('tabPage_CMD_Management 'cmdSavePathField))
      list('logConfig list(
        list('GLT_debug GLTi_assocGet('GLT_debug logSub))
        list('logFilePath GLTf_fieldRead('tabPage_Basic_Config 'logFileField))
        list('logToFile GLTf_fieldRead('tabPage_Basic_Config 'logToFileCheck))
        list('logToCIW GLTf_fieldRead('tabPage_Basic_Config 'logToCIWCheck))
        list('maxLogLines atoi(GLTf_fieldRead('tabPage_Basic_Config 'maxLogLinesField)))
      ))
      list('skillSourceDirs GLTi_assocGet('skillSourceDirs GLTv_config))
      list('skillScripts GLTi_assocGet('skillScripts GLTv_config))
      list('cmdPresets GLTi_assocGet('cmdPresets GLTv_config))
    )
  )
)

;; 校验 config 对象各字段
procedure(GLTf_validateConfigData(config)
  let((validatedConfig key val savedVal logSub)
    validatedConfig = nil
    foreach(entry config
      key = car(entry)
      val = cadr(entry)
      cond(
        ((key == 'cacheDir || key == 'cmdSavePath)
          savedVal = GLTi_assocGet(key GLTv_config)
          validatedConfig = cons(list(key GLTi_valConfigField(key val savedVal)) validatedConfig)
        )
        ((key == 'logConfig)
          logSub = val
          validatedConfig = cons(
            list(
              key
              list(
                list('GLT_debug GLTi_assocGet('GLT_debug logSub))
                list('logFilePath
                  GLTi_valConfigField(
                    'logFilePath
                    GLTi_assocGet('logFilePath logSub)
                    GLTi_assocGet('logFilePath GLTi_assocGet('logConfig GLTv_config))
                  )
                )
                list('logToFile GLTi_assocGet('logToFile logSub))
                list('logToCIW GLTi_assocGet('logToCIW logSub))
                list('maxLogLines
                  GLTi_valConfigField(
                    'maxLogLines
                    GLTi_assocGet('maxLogLines logSub)
                    GLTi_assocGet('maxLogLines GLTi_assocGet('logConfig GLTv_config))
                  )
                )
              )
            )
            validatedConfig
          )
        )
        (t
          validatedConfig = cons(entry validatedConfig)
        )
      )
    )
    list(t reverse(validatedConfig))
  )
)

;; 窗口底部标准完成按钮统一回调（Apply / OK / Close / Quit）
procedure(GLTf_submitCB(form)
  prog((config validated saveResult answer loadResult)
    if(GLTv_doneInProgress then
      GLTi_writeLog('WARN "Submit blocked: already in progress")
      return(nil))
    GLTv_doneInProgress = t
    unwindProtect(
      prog(nil
        GLTf_cacheDirFieldBlurCB(nil nil)
        GLTf_logFileFieldBlurCB(nil nil)
        GLTf_cmdSavePathFieldBlurCB(nil nil)
        ; ==== 以上 BlurCB 手动触发 ====
        ; 规避 modify→blur 联动 bug，不再通过字段 ?callback 绑定。
        ; 改为 Submit 时统一执行，确保合法值规范化、非法值回退在保存前完成。

        config = GLTf_collectConfigData()
        validated = GLTf_validateConfigData(config)
        unless(car(validated)
          GLTi_writeLog('WARN "Submit aborted: validation failed")
          return(nil))

        config = cadr(validated)
        GLTv_config = config

        loadResult = GLTi_loadScripts(GLTi_assocGet('skillScripts config) nil)
        when(car(loadResult)
          GLTv_config = GLTi_assocSet('skillScripts caddr(loadResult) GLTv_config)
        )
        GLTf_registerLoadedPaths()
        GLTf_rebuildSkillScriptStatusFromLoadedPaths()

        saveResult = GLTi_saveConfig(GLTi_assocGet('configFilePath GLTv_bootstrap) GLTv_config)
        unless(car(saveResult)
          GLTi_writeLog('ERROR sprintf(nil "Save failed: %s" cadr(saveResult)))
          answer = GLTf_askYesNoDialog("Save Failed" "Write failed. Retry?")
          unless(answer
            GLTi_writeLog('INFO "Save retry declined")
            return(nil))
          saveResult = GLTi_saveConfig(GLTi_assocGet('configFilePath GLTv_bootstrap) GLTv_config)
          unless(car(saveResult)
            GLTi_writeLog('ERROR sprintf(nil "Save failed on retry: %s, changes lost" cadr(saveResult)))
            return(nil))
        )

        GLTf_cacheDirHintLabelRefresh(GLTf_fieldRead('tabPage_Basic_Config 'cacheDirField), GLTi_assocGet('cacheDir config))
        let((logSub)
          logSub = GLTi_assocGet('logConfig config)
          GLTf_logFileHintLabelRefresh(GLTf_fieldRead('tabPage_Basic_Config 'logFileField), GLTi_assocGet('logFilePath logSub))
        )
        GLTf_cmdSavePathHintLabelRefresh(GLTf_fieldRead('tabPage_CMD_Management 'cmdSavePathField), GLTi_assocGet('cmdSavePath config))

        GLTf_refreshCmdItems()
        GLTf_rebuildMenu()
        GLTi_writeLog('INFO "Submit completed")
        return(t)
      )
      GLTv_doneInProgress = nil
    )
  )
)

;; Cancel 按钮回调
procedure(GLTf_cancelCB(form)
  GLTi_writeLog('DEBUG "Config form cancelled")
  GLTv_windowForm = nil
  GLTv_doneInProgress = nil
  t
)

;; Defaults 按钮回调
procedure(GLTf_defaultsCB(form)
  let((defaults logDefaults)
    GLTi_writeLog('DEBUG "Defaults reset")
    defaults = GLTi_assocGet('defaults GLTv_bootstrap)
    logDefaults = GLTi_assocGet('logConfig defaults)

    GLTf_fieldSet('tabPage_Basic_Config 'cacheDirField GLTi_assocGet('cacheDir defaults))
    GLTf_fieldSet('tabPage_Basic_Config 'logFileField GLTi_assocGet('logFilePath logDefaults))
    GLTf_fieldSet('tabPage_Basic_Config 'logToFileCheck GLTi_assocGet('logToFile logDefaults))
    GLTf_fieldSet('tabPage_Basic_Config 'logToCIWCheck GLTi_assocGet('logToCIW logDefaults))
    GLTf_fieldSet('tabPage_Basic_Config 'maxLogLinesField GLTi_assocGet('maxLogLines logDefaults))
    GLTf_fieldSet('tabPage_CMD_Management 'cmdSavePathField GLTi_assocGet('cmdSavePath defaults))

    GLTf_fieldSet('tabPage_Skill_Management 'sourceDirInputField "")
    GLTf_fieldSet('tabPage_Skill_Management 'scriptPathField "")
    GLTf_fieldSet('tabPage_CMD_Management 'cmdNameField "")
    GLTf_fieldSet('tabPage_CMD_Management 'cmdReminderCheck nil)
    GLTf_fieldSet('tabPage_CMD_Management 'cmdCommandField "")

    GLTf_cacheDirHintLabelRefresh(GLTf_fieldRead('tabPage_Basic_Config 'cacheDirField), GLTi_assocGet('cacheDir GLTv_config))
    GLTf_logFileHintLabelRefresh(GLTf_fieldRead('tabPage_Basic_Config 'logFileField), GLTi_assocGet('logFilePath GLTi_assocGet('logConfig GLTv_config)))
    GLTf_cmdSavePathHintLabelRefresh(GLTf_fieldRead('tabPage_CMD_Management 'cmdSavePathField), GLTi_assocGet('cmdSavePath GLTv_config))
    t
  )
)
