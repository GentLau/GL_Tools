;; f_window_lifecycle.il — 配置窗口生命周期与整窗流程模块
;;
;; 职责：窗口创建、复用、关闭、整窗回填、整窗采集、整窗校验、OK/Apply/Cancel/Defaults、防重入
;; 依赖：u_string.il（GLTi_strEqual）, u_path.il（路径规范化）, u_list_assoc.il（深拷贝）
;;       b_persistence.il（GLTi_loadConfig, GLTi_saveConfig）, b_file_io.il（GLTi_deleteCmdFile）
;;       b_script.il（GLTi_loadScripts）
;;       f_basic_config.il, f_skill_management.il, f_cmd_management.il, f_menu.il,
;;       f_builtin_plugins.il（GLTf_syncBuiltinPlugins）
;; 持有变量：GLTv_windowForm, GLTv_doneInProgress

;; 按 (name, path) 键用旧 cmdPresets 的运行期字段覆盖新列表
procedure(GLTf_mergeCmdPresets(newPresets oldPresets)
  let((result old)
    when(!listp(newPresets) newPresets = nil)
    when(!listp(oldPresets) oldPresets = nil)
    foreach(p newPresets
      when(listp(p)
        old = nil
        foreach(o oldPresets
          when(listp(o) &&
               GLTi_strEqual(GLTi_assocGet('name p) GLTi_assocGet('name o)) &&
               GLTi_pathSame(GLTi_assocGet('path p) GLTi_assocGet('path o))
            old = o
          )
        )
        result = append1(result
          if(old then
            GLTi_assocSet('lastModifiedTime GLTi_assocGet('lastModifiedTime old)
              GLTi_assocSet('executionCount GLTi_assocGet('executionCount old) p))
          else GLTf_initCmdPresetRuntime(p)))
      )
    )
    result
  )
)
procedure(GLTf_mergeDiskConfig(diskConfig oldConfig)
  let((oldRawLog diskLog)
    if(diskConfig && listp(diskConfig) then
      diskConfig = GLTi_assocSet('cmdPresets
        GLTf_mergeCmdPresets(GLTi_assocGet('cmdPresets diskConfig)
          if(oldConfig && listp(oldConfig) then
            GLTi_assocGet('cmdPresets oldConfig)
          else
            nil))
        diskConfig)
      when(oldConfig && listp(oldConfig)
        oldRawLog = GLTi_assocGet('logConfig oldConfig)
        when(listp(oldRawLog)
          diskLog = GLTi_assocGet('logConfig diskConfig)
          unless(listp(diskLog) diskLog = nil)
          diskLog = GLTi_assocSet('GLT_debug
            GLTi_assocGet('GLT_debug GLTi_logConfigEffective(oldRawLog))
            diskLog)
          diskConfig = GLTi_assocSet('logConfig diskLog diskConfig)
        )
      )
    )
    diskConfig
  )
)

;; 打开配置窗口：首次创建或复用已有窗口；加载成功且非空时以磁盘配置为准并按 (name,path) 保留运行期字段
procedure(GLTf_openConfigForm()
  prog((loadResult oldDebug)
    when(GLTv_windowForm && hiIsFormDisplayed(GLTv_windowForm)
      hiDisplayForm(GLTv_windowForm)
      return(t)
    )
    oldDebug = if(listp(GLTv_config) &&
                   listp(GLTi_assocGet('logConfig GLTv_config)) then
      GLTi_assocGet('GLT_debug
        GLTi_logConfigEffective(GLTi_assocGet('logConfig GLTv_config)))
    else
      nil
    )
    loadResult = GLTi_loadConfig(GLTi_assocGet('configFilePath GLTv_bootstrap))
    if(GLTv_windowForm then
      if(car(loadResult) && caddr(loadResult) then
        GLTv_config = GLTf_mergeDiskConfig(caddr(loadResult) GLTv_config)
        GLTi_writeLog('DEBUG "Config form reused, config reloaded from disk")
      else
        GLTi_writeLog('WARN "Config form reused, load failed/empty, keeping in-memory config")
      )
    else
      GLTf_createConfigForm()
      GLTi_writeLog('DEBUG "Config form created")
      if(car(loadResult) then
        if(caddr(loadResult) then
          GLTv_config = GLTf_mergeDiskConfig(caddr(loadResult) GLTv_config)
          GLTi_writeLog('DEBUG "Config form created, config loaded fresh")
        else
          GLTv_config = nil
          when(oldDebug
            GLTv_config = list(list('logConfig list(list('GLT_debug t))))
          )
          GLTi_writeLog('INFO "Config form created, using consumer defaults")
        )
      else
        GLTi_writeLog('WARN "Config form created, load failed")
      )
    )
    GLTv_configSnapshot = GLTi_deepCopy(GLTv_config)
    GLTv_pendingDeleteFiles = nil
    GLTf_fillConfigForm()
    hiDisplayForm(GLTv_windowForm)
    return(t)
  )
)

procedure(GLTf_createConfigForm()
  let((logDefaults tabFields page1Fields page2Fields page3Fields)
    logDefaults = GLTi_logConfigEffective(nil)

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
    page1Fields = append(page1Fields GLTf_builtinPluginsPageFields())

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
        ?headers '(("Scan" 40 left string nil) ("Source Dir" 480 left string nil))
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
        ?headers '(("Use" 40 left string nil) ("Name" 140 left string nil) ("Status" 80 left string nil) ("Path" 280 left string nil))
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
        ?defValue "") 30:170 590:110 120)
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
        ?headers '(("Menu" 55 left string nil) ("Src" 45 left string nil) ("Name" 130 left string nil)
                   ("Path" 225 left string nil) ("Cnt" 45 left int nil) ("Modified" 115 left string nil) ("Rem" 35 left string nil))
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
      ?unmapAfterCB t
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

;; 将 GLTv_config 中消费方关心的值回填到三页控件（缺键/类型错误由消费端回退默认）
procedure(GLTf_fillConfigForm()
  GLTf_fieldSet('tabPage_Basic_Config 'configFileField GLTi_assocGet('configFilePath GLTv_bootstrap))
  GLTf_fieldSet('tabPage_Basic_Config 'cacheDirField GLTf_cacheDirEffective())
  let((rawLog logSub)
    rawLog = GLTi_assocGet('logConfig GLTv_config)
    unless(listp(rawLog)
      GLTi_writeLog('WARN "logConfig missing or invalid during form fill, using defaults")
    )
    logSub = GLTi_logConfigEffective(rawLog)
    GLTf_fieldSet('tabPage_Basic_Config 'logFileField GLTi_assocGet('logFilePath logSub))
    GLTf_fieldSet('tabPage_Basic_Config 'logToFileCheck GLTi_assocGet('logToFile logSub))
    GLTf_fieldSet('tabPage_Basic_Config 'logToCIWCheck GLTi_assocGet('logToCIW logSub))
    GLTf_fieldSet('tabPage_Basic_Config 'maxLogLinesField
      sprintf(nil "%d" GLTi_assocGet('maxLogLines logSub)))
  )
  GLTf_fillBuiltinPluginFields(GLTv_config)
  GLTf_sourceDirsReportFieldRefresh()
  GLTf_skillReportFieldRefresh()
  GLTf_fieldSet('tabPage_Skill_Management 'skillStatusLabel "")
  GLTf_fieldSet('tabPage_CMD_Management 'cmdSavePathField GLTf_cmdSavePathEffective())
  GLTf_cmdPresetsReportFieldRefresh()
  GLTf_fieldSetEnabled('tabPage_Skill_Management 'removeSourceButton nil)
  GLTf_fieldSetEnabled('tabPage_Skill_Management 'removeScriptButton nil)
  GLTf_fieldSetEnabled('tabPage_CMD_Management 'cmdRemoveButton nil)
  GLTf_fieldSetEnabled('tabPage_CMD_Management 'cmdTransferButton nil)
  GLTf_fieldSetEnabled('tabPage_CMD_Management 'cmdInsertToMenuButton nil)
  GLTf_fieldSetEnabled('tabPage_CMD_Management 'cmdRemoveFromMenuButton nil)
)

;; 从三页控件采集当前值；以内存配置为底，保留未知顶层键与 logConfig 未知子键
procedure(GLTf_collectConfigData()
  let((config logNew maxRaw sources scripts presets)
    config = if(listp(GLTv_config) then GLTv_config else nil)
    logNew = GLTi_logConfigEffective(GLTi_assocGet('logConfig config))
    logNew = GLTi_assocSet('logFilePath GLTf_fieldRead('tabPage_Basic_Config 'logFileField) logNew)
    logNew = GLTi_assocSet('logToFile GLTf_fieldRead('tabPage_Basic_Config 'logToFileCheck) logNew)
    logNew = GLTi_assocSet('logToCIW GLTf_fieldRead('tabPage_Basic_Config 'logToCIWCheck) logNew)
    maxRaw = GLTf_fieldRead('tabPage_Basic_Config 'maxLogLinesField)
    logNew = GLTi_assocSet('maxLogLines
      if(stringp(maxRaw) && !GLTi_strEqual(GLTi_strTrim(maxRaw) "") then atoi(maxRaw) else maxRaw)
      logNew)
    sources = GLTi_assocGet('skillSourceDirs config)
    scripts = GLTi_assocGet('skillScripts config)
    presets = GLTi_assocGet('cmdPresets config)
    config = GLTi_assocSet('cacheDir GLTf_fieldRead('tabPage_Basic_Config 'cacheDirField) config)
    config = GLTi_assocSet('cmdSavePath GLTf_fieldRead('tabPage_CMD_Management 'cmdSavePathField) config)
    config = GLTi_assocSet('logConfig logNew config)
    config = GLTi_assocSet('skillSourceDirs if(listp(sources) then sources else nil) config)
    config = GLTi_assocSet('skillScripts if(listp(scripts) then scripts else nil) config)
    config = GLTi_assocSet('cmdPresets if(listp(presets) then presets else nil) config)
    config = GLTi_assocSet('builtinPlugins GLTf_collectBuiltinPluginSettings() config)
    config
  )
)

;; 路径字段校验：返回 nil 表示合法，否则返回 "字段: 原因"
procedure(GLTf_pathFieldError(label value isDir)
  let((str)
    str = if(stringp(value) then GLTi_strTrim(value) else "")
    cond(
      ((!stringp(value)) sprintf(nil "%s: must be a string" label))
      (GLTi_strEqual(str "") sprintf(nil "%s: value is empty" label))
      (isDir
        if(GLTi_pathNormalizeDir(str) then nil else
          sprintf(nil "%s: invalid directory path" label))
      )
      (t
        if(GLTi_pathNormalizeFile(str) then nil else
          sprintf(nil "%s: invalid file path" label))
      )
    )
  )
)

;; 校验 config 对象各消费字段并规范化路径；其余键原样保留
;; 返回 (t config) 或 (nil 错误信息)
procedure(GLTf_validateConfigData(config)
  let((validatedConfig errors key val logNew err message)
    validatedConfig = nil
    errors = nil
    foreach(entry config
      key = car(entry)
      val = cadr(entry)
      cond(
        ((key == 'cacheDir)
          err = GLTf_pathFieldError("Cache Dir" val t)
          if(err then errors = append1(errors err)
            else validatedConfig = cons(list(key GLTi_pathNormalizeDir(val)) validatedConfig)
          )
        )
        ((key == 'cmdSavePath)
          err = GLTf_pathFieldError("IL Save Path" val t)
          if(err then errors = append1(errors err)
            else validatedConfig = cons(list(key GLTi_pathNormalizeDir(val)) validatedConfig)
          )
        )
        ((key == 'logConfig)
          logNew = GLTi_logConfigEffective(val)
          err = GLTf_pathFieldError("Log File"
            GLTi_assocGet('logFilePath logNew) nil)
          if(err then errors = append1(errors err)
            else
              logNew = GLTi_assocSet('logFilePath
                GLTi_pathNormalizeFile(GLTi_assocGet('logFilePath logNew))
                logNew)
              validatedConfig = cons(list(key logNew) validatedConfig)
          )
        )
        (t
          validatedConfig = cons(entry validatedConfig)
        )
      )
    )
    if(errors then
      message = ""
      foreach(err errors
        message = if(GLTi_strEqual(message "") then err else strcat(message "\n" err))
      )
      list(nil message)
    else
      list(t reverse(validatedConfig))
    )
  )
)

;; 窗口底部标准完成按钮统一回调（Apply / OK / Close / Quit）
procedure(GLTf_submitCB(form)
  prog((config validated saveResult answer loadResult previousLoaded info
        path deleteResult)
    if(GLTv_doneInProgress then
      GLTi_writeLog('WARN "Submit blocked: already in progress")
      return(nil))
    when(hiIsForm(form) hiSetCallbackStatus(form nil))
    GLTv_doneInProgress = t
    unwindProtect(
      prog(nil
        config = GLTf_collectConfigData()
        validated = GLTf_validateConfigData(config)
        unless(car(validated)
          GLTi_writeLog('WARN sprintf(nil "Submit aborted: %s" cadr(validated)))
          GLTf_showWarningDialog("Invalid Configuration" cadr(validated))
          when(hiIsForm(form) hiSetCallbackStatus(form nil))
          return(nil))

        config = cadr(validated)
        GLTv_config = config
        GLTf_fieldSet('tabPage_Basic_Config 'cacheDirField GLTi_assocGet('cacheDir config))
        GLTf_fieldSet('tabPage_Basic_Config 'logFileField
          GLTi_assocGet('logFilePath GLTi_assocGet('logConfig config)))
        GLTf_fieldSet('tabPage_CMD_Management 'cmdSavePathField GLTi_assocGet('cmdSavePath config))

        previousLoaded = GLTi_assocGet('loadedPaths GLTv_registry)
        loadResult = GLTi_loadScripts(GLTi_assocGet('skillScripts config) nil previousLoaded)
        when(car(loadResult)
          info = cadr(loadResult)
          GLTf_skillRecordLoadResult(nil previousLoaded
            GLTi_assocGet('failures info) caddr(loadResult))
        )

        saveResult = GLTi_saveConfig(GLTi_assocGet('configFilePath GLTv_bootstrap) GLTv_config)
        unless(car(saveResult)
          GLTi_writeLog('ERROR sprintf(nil "Save failed: %s" cadr(saveResult)))
          answer = GLTf_askYesNoDialog("Save Failed" "Write failed. Retry?")
          unless(answer
            GLTi_writeLog('INFO "Save retry declined")
            when(hiIsForm(form) hiSetCallbackStatus(form nil))
            return(nil))
          saveResult = GLTi_saveConfig(GLTi_assocGet('configFilePath GLTv_bootstrap) GLTv_config)
          unless(car(saveResult)
            GLTi_writeLog('ERROR sprintf(nil "Save failed on retry: %s, changes lost" cadr(saveResult)))
            when(hiIsForm(form) hiSetCallbackStatus(form nil))
            return(nil))
        )

        foreach(path GLTv_pendingDeleteFiles
          unless(GLTf_cmdPresetPathReferenced(path)
            deleteResult = GLTi_deleteCmdFile(path)
            unless(car(deleteResult)
              GLTi_writeLog('WARN sprintf(nil "Delete pending CMD file failed: %s (%s)"
                path cadr(deleteResult)))
            )
          )
        )
        GLTv_pendingDeleteFiles = nil
        GLTv_configSnapshot = GLTi_deepCopy(GLTv_config)

        GLTf_pathHintRefresh('tabPage_Basic_Config 'cacheDirHintLabel
          GLTf_fieldRead('tabPage_Basic_Config 'cacheDirField)
          GLTf_cacheDirEffective() "Invalid path format")
        GLTf_pathHintRefresh('tabPage_Basic_Config 'logFileHintLabel
          GLTf_fieldRead('tabPage_Basic_Config 'logFileField)
          GLTf_logFilePathEffective() "Invalid path format")
        GLTf_pathHintRefresh('tabPage_CMD_Management 'cmdSavePathHintLabel
          GLTf_fieldRead('tabPage_CMD_Management 'cmdSavePathField)
          GLTf_cmdSavePathEffective() "Invalid dir path format")

        GLTf_skillReportFieldRefresh()
        GLTf_refreshCmdItems()
        GLTf_syncBuiltinPlugins(GLTv_config)
        GLTf_rebuildMenu()
        GLTi_writeLog('INFO "Submit completed")
        when(hiIsForm(form) hiSetCallbackStatus(form t))
        return(t)
      )
      GLTv_doneInProgress = nil
    )
  )
)

;; Cancel 按钮回调
procedure(GLTf_cancelCB(form)
  GLTi_writeLog('DEBUG "Config form cancelled")
  when(boundp('GLTv_configSnapshot)
    GLTv_config = GLTf_mergeDiskConfig(GLTi_deepCopy(GLTv_configSnapshot) GLTv_config)
    GLTv_configSnapshot = nil
  )
  GLTv_pendingDeleteFiles = nil
  GLTv_windowForm = nil
  GLTv_doneInProgress = nil
  t
)

;; Defaults 按钮回调
procedure(GLTf_defaultsCB(form)
  let((logDefaults)
    GLTi_writeLog('DEBUG "Defaults reset")
    logDefaults = GLTi_logConfigEffective(nil)

    GLTf_fieldSet('tabPage_Basic_Config 'cacheDirField GLTf_cacheDirDefault())
    GLTf_fieldSet('tabPage_Basic_Config 'logFileField GLTi_assocGet('logFilePath logDefaults))
    GLTf_fieldSet('tabPage_Basic_Config 'logToFileCheck GLTi_assocGet('logToFile logDefaults))
    GLTf_fieldSet('tabPage_Basic_Config 'logToCIWCheck GLTi_assocGet('logToCIW logDefaults))
    GLTf_fieldSet('tabPage_Basic_Config 'maxLogLinesField
      sprintf(nil "%d" GLTi_assocGet('maxLogLines logDefaults)))
    GLTf_fieldSet('tabPage_CMD_Management 'cmdSavePathField GLTi_cmdSavePathDefault())

    GLTf_fieldSet('tabPage_Skill_Management 'sourceDirInputField "")
    GLTf_fieldSet('tabPage_Skill_Management 'scriptPathField "")
    GLTf_fieldSet('tabPage_CMD_Management 'cmdNameField "")
    GLTf_fieldSet('tabPage_CMD_Management 'cmdReminderCheck nil)
    GLTf_fieldSet('tabPage_CMD_Management 'cmdCommandField "")
    GLTf_defaultsBuiltinPluginFields()

    GLTf_pathHintRefresh('tabPage_Basic_Config 'cacheDirHintLabel
      GLTf_fieldRead('tabPage_Basic_Config 'cacheDirField)
      GLTf_cacheDirEffective() "Invalid path format")
    GLTf_pathHintRefresh('tabPage_Basic_Config 'logFileHintLabel
      GLTf_fieldRead('tabPage_Basic_Config 'logFileField)
      GLTf_logFilePathEffective() "Invalid path format")
    GLTf_pathHintRefresh('tabPage_CMD_Management 'cmdSavePathHintLabel
      GLTf_fieldRead('tabPage_CMD_Management 'cmdSavePathField)
      GLTf_cmdSavePathEffective() "Invalid dir path format")
    t
  )
)
