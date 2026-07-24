;; ===================================================================
;; f_window_lifecycle_tb.il - window lifecycle tests
;; 1 excellent + 4 good functions
;; ===================================================================

GLT_tb_envRoot = "/share/jtliu/GLT_env"

load(strcat(GLT_tb_envRoot "/tb/tb_util.il"))

unless(boundp('GLTi_strEqual)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_string.il"))
)
unless(boundp('GLTi_pathToAbsolute)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_path.il"))
)
unless(boundp('GLTi_assocGet)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_list_assoc.il"))
)
unless(boundp('GLTi_assocSet)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_list_assoc.il"))
)
unless(boundp('GLTi_valConfigField)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_validation.il"))
)

unless(boundp('GLTv_doneInProgress)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_globals.il"))
)
loadi(strcat(GLT_tb_envRoot "/src/frontend/f_widget_wrappers.il"))
load(strcat(GLT_tb_envRoot "/tb/tb_util.il"))
loadi(strcat(GLT_tb_envRoot "/src/frontend/f_window_lifecycle.il"))
unless(boundp('GLTi_writeLog)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_log.il"))
)
unless(boundp('GLTf_cacheDirHintLabelRefresh)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_basic_config.il"))
)
unless(boundp('GLTf_cmdSavePathHintLabelRefresh)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_cmd_management.il"))
)

GLT_tb_logPath = strcat(GLT_tb_envRoot "/temp/tb_win_log.txt")
GLT_tb_configPath = strcat(GLT_tb_envRoot "/temp/tb_lifecycle_config.cfg")

TB_called_sourceDirsRefresh = nil
TB_called_skillReportRefresh = nil
TB_called_skillStatusRefresh = nil
TB_called_skillStatusFill = nil
TB_called_cmdPresetsRefresh = nil
TB_dispatchMarker = nil
TB_rebuildMenu_called = nil

procedure(TB_makeStringFieldStub(fieldName)
  putprop('TB_fakeStringField fieldName 'fieldName)
  'TB_fakeStringField
)

procedure(TB_reset_window_lifecycle_flags()
  TB_called_sourceDirsRefresh = nil
  TB_called_skillReportRefresh = nil
  TB_called_skillStatusRefresh = nil
  TB_called_skillStatusFill = nil
  TB_called_cmdPresetsRefresh = nil
  TB_dispatchMarker = nil
  TB_rebuildMenu_called = nil
)

procedure(GLTf_skillStatusLabelFill(value)
  TB_called_skillStatusFill = t
)

procedure(GLTf_sourceDirsReportFieldRefresh()
  TB_called_sourceDirsRefresh = t
)

procedure(GLTf_skillReportFieldRefresh()
  TB_called_skillReportRefresh = t
)

procedure(GLTf_skillStatusLabelRefresh(info)
  TB_called_skillStatusRefresh = t
)

procedure(GLTf_cmdPresetsReportFieldRefresh()
  TB_called_cmdPresetsRefresh = t
)

procedure(GLTf_cacheDirFieldChangedCB()
  TB_dispatchMarker = 'cacheDirField
)
procedure(GLTf_logFileFieldChangedCB()
  TB_dispatchMarker = 'logFileField
)
procedure(GLTf_maxLogLinesFieldChangedCB()
  TB_dispatchMarker = 'maxLogLinesField
)
procedure(GLTf_sourceDirInputFieldChangedCB()
  TB_dispatchMarker = 'sourceDirInputField
)
procedure(GLTf_scriptPathFieldChangedCB()
  TB_dispatchMarker = 'scriptPathField
)
procedure(GLTf_cmdSavePathFieldChangedCB()
  TB_dispatchMarker = 'cmdSavePathField
)
procedure(GLTf_cmdNameFieldChangedCB()
  TB_dispatchMarker = 'cmdNameField
)
procedure(GLTf_cmdCommandFieldChangedCB()
  TB_dispatchMarker = 'cmdCommandField
)

;; ---- submitCB / cancelCB mock ----
procedure(GLTf_rebuildMenu()
  TB_rebuildMenu_called = t
  t
)
procedure(GLTi_saveConfig(configFilePath config)
  list(t "")
)
procedure(GLTi_loadScripts(scripts forceReload)
  list(nil nil nil)
)
procedure(GLTf_registerLoadedPaths()
  t
)
procedure(GLTf_rebuildSkillScriptStatusFromLoadedPaths()
  t
)
procedure(GLTf_initSystemItems()
  t
)
procedure(GLTf_refreshCmdItems()
  t
)

procedure(TB_run_window_lifecycle()
  printf("\n########## f_window_lifecycle tests ##########\n")
  printf("TB_BUILD 2026-06-08 13:58:24\n")

  printf("\n--- excellent ---\n")
  TB_test_validateConfigData()

  ; printf("\n--- stringFieldModifyCB ---\n")
  ; TB_test_stringFieldModifyCB_cacheDir()
  ; TB_test_stringFieldModifyCB_logFile()
  ; TB_test_stringFieldModifyCB_maxLogLines()
  ; TB_test_stringFieldModifyCB_sourceDir()
  ; TB_test_stringFieldModifyCB_scriptPath()
  ; TB_test_stringFieldModifyCB_cmdSavePath()
  ; TB_test_stringFieldModifyCB_cmdName()
  ; TB_test_stringFieldModifyCB_cmdCommand()
  ; ⬆ GLTf_stringFieldModifyCB 已从源码移除（规避 modify→blur bug），测试暂挂

  printf("\n--- fillConfigForm ---\n")
  TB_test_fillConfigForm_full()
  TB_test_fillConfigForm_noLogConfig()

  printf("\n--- collectConfigData ---\n")
  TB_test_collectConfigData()

  printf("\n--- defaultsCB ---\n")
  TB_test_defaultsCB()

  printf("\n--- submitCB ---\n")
  TB_test_submitCB_good()

  printf("\n--- cancelCB ---\n")
  TB_test_cancelCB_good()

  printf("\n--- configMerge ---\n")
  TB_test_configMerge_colAllRows()
  TB_test_configMerge_row()
  TB_test_configMerge_cell()
  TB_test_configMerge_wholeField()
  TB_test_configMerge_multiMask()
  TB_test_configMerge_noOld()
  TB_test_configMerge_noMask()
  TB_test_configMerge_oldShorter()
  TB_test_configMerge_oldLonger()
  TB_test_configMerge_fieldNotInOld()
  TB_test_configMerge_rowOutOfRange()
  TB_test_configMerge_colOutOfRange()
  printf("\n")
)

procedure(TB_test_validateConfigData()
  TB_reset()
  GLTv_config = list(
    list('cacheDir "/saved/cache")
    list('cmdSavePath "/saved/cmd")
    list('logConfig list(
      list('logFilePath "/saved/log")
      list('logToFile t)
      list('logToCIW t)
      list('maxLogLines 500)
    ))
  )

  let((cfg r v ls)
    cfg = list(
      list('cacheDir "/test/cache")
      list('cmdSavePath "/test/cmd")
      list('logConfig list(
        list('logFilePath "/test/log")
        list('logToFile t)
        list('logToCIW t)
        list('maxLogLines "100")
        list('GLT_debug t)
      ))
      list('skillSourceDirs list())
      list('skillScripts list())
      list('cmdPresets list())
    )
    r = GLTf_validateConfigData(cfg)
    TB_assert(car(r) "all valid returns t")
    v = cadr(r)
    TB_assert(GLTi_strEqual(cadr(assoc('cacheDir v)) "/test/cache") "valid cacheDir kept")
    TB_assert(GLTi_strEqual(cadr(assoc('cmdSavePath v)) "/test/cmd") "valid cmdSavePath kept")
    ls = cadr(assoc('logConfig v))
    TB_assert(GLTi_strEqual(cadr(assoc('logFilePath ls)) "/test/log") "valid logFilePath kept")
    TB_assert(GLTi_strEqual(cadr(assoc('maxLogLines ls)) "100") "valid maxLogLines kept")
    TB_assert(cadr(assoc('GLT_debug ls)) "debug=t preserved")
  )

  let((cfg r v)
    cfg = list(
      list('cacheDir "../bad")
      list('cmdSavePath "/test/cmd")
      list('logConfig list(
        list('logFilePath "/test/log")
        list('logToFile t)
        list('logToCIW t)
        list('maxLogLines "100")
      ))
      list('skillSourceDirs list())
      list('skillScripts list())
      list('cmdPresets list())
    )
    r = GLTf_validateConfigData(cfg)
    v = cadr(r)
    TB_assert(GLTi_strEqual(cadr(assoc('cacheDir v)) "/saved/cache") "invalid cacheDir falls back")
  )

  let((cfg r v)
    cfg = list(
      list('cacheDir "/test/cache")
      list('cmdSavePath "../bad")
      list('logConfig list(
        list('logFilePath "/test/log")
        list('logToFile t)
        list('logToCIW t)
        list('maxLogLines "100")
      ))
      list('skillSourceDirs list())
      list('skillScripts list())
      list('cmdPresets list())
    )
    r = GLTf_validateConfigData(cfg)
    v = cadr(r)
    TB_assert(GLTi_strEqual(cadr(assoc('cmdSavePath v)) "/saved/cmd") "invalid cmdSavePath falls back")
  )

  let((cfg r v ls)
    cfg = list(
      list('cacheDir "/test/cache")
      list('cmdSavePath "/test/cmd")
      list('logConfig list(
        list('logFilePath "../bad")
        list('logToFile t)
        list('logToCIW t)
        list('maxLogLines "100")
      ))
      list('skillSourceDirs list())
      list('skillScripts list())
      list('cmdPresets list())
    )
    r = GLTf_validateConfigData(cfg)
    v = cadr(r)
    ls = cadr(assoc('logConfig v))
    TB_assert(GLTi_strEqual(cadr(assoc('logFilePath ls)) "/saved/log") "invalid logFilePath falls back")
  )

  TB_report("GLTf_validateConfigData")
)

; ;; ═══════════════════════════════════════════════════════
; ;; stringFieldModifyCB 测试组 — 已移除
; ;; GLTf_stringFieldModifyCB 从源码删除（规避 modify→blur bug）
; ;; =========================================================
; procedure(TB_test_stringFieldModifyCB_cacheDir()
;   TB_reset()
;   TB_reset_window_lifecycle_flags()
;   TB_assert(GLTf_stringFieldModifyCB(TB_makeStringFieldStub('cacheDirField) "/x") "returns t")
;   TB_assert(eq(TB_dispatchMarker 'cacheDirField) "dispatch cacheDirField")
;   TB_report("GLTf_stringFieldModifyCB(cacheDir)")
; )
;
; procedure(TB_test_stringFieldModifyCB_logFile()
;   TB_reset()
;   TB_reset_window_lifecycle_flags()
;   TB_assert(GLTf_stringFieldModifyCB(TB_makeStringFieldStub('logFileField) "/x") "returns t")
;   TB_assert(eq(TB_dispatchMarker 'logFileField) "dispatch logFileField")
;   TB_report("GLTf_stringFieldModifyCB(logFile)")
; )
;
; procedure(TB_test_stringFieldModifyCB_maxLogLines()
;   TB_reset()
;   TB_reset_window_lifecycle_flags()
;   TB_assert(GLTf_stringFieldModifyCB(TB_makeStringFieldStub('maxLogLinesField) "10") "returns t")
;   TB_assert(eq(TB_dispatchMarker 'maxLogLinesField) "dispatch maxLogLinesField")
;   TB_report("GLTf_stringFieldModifyCB(maxLogLines)")
; )
;
; procedure(TB_test_stringFieldModifyCB_sourceDir()
;   TB_reset()
;   TB_reset_window_lifecycle_flags()
;   TB_assert(GLTf_stringFieldModifyCB(TB_makeStringFieldStub('sourceDirInputField) "/x") "returns t")
;   TB_assert(eq(TB_dispatchMarker 'sourceDirInputField) "dispatch sourceDirInputField")
;   TB_report("GLTf_stringFieldModifyCB(sourceDir)")
; )
;
; procedure(TB_test_stringFieldModifyCB_scriptPath()
;   TB_reset()
;   TB_reset_window_lifecycle_flags()
;   TB_assert(GLTf_stringFieldModifyCB(TB_makeStringFieldStub('scriptPathField) "/x") "returns t")
;   TB_assert(eq(TB_dispatchMarker 'scriptPathField) "dispatch scriptPathField")
;   TB_report("GLTf_stringFieldModifyCB(scriptPath)")
; )
;
; procedure(TB_test_stringFieldModifyCB_cmdSavePath()
;   TB_reset()
;   TB_reset_window_lifecycle_flags()
;   TB_assert(GLTf_stringFieldModifyCB(TB_makeStringFieldStub('cmdSavePathField) "/x") "returns t")
;   TB_assert(eq(TB_dispatchMarker 'cmdSavePathField) "dispatch cmdSavePathField")
;   TB_report("GLTf_stringFieldModifyCB(cmdSavePath)")
; )
;
; procedure(TB_test_stringFieldModifyCB_cmdName()
;   TB_reset()
;   TB_reset_window_lifecycle_flags()
;   TB_assert(GLTf_stringFieldModifyCB(TB_makeStringFieldStub('cmdNameField) "x") "returns t")
;   TB_assert(eq(TB_dispatchMarker 'cmdNameField) "dispatch cmdNameField")
;   TB_report("GLTf_stringFieldModifyCB(cmdName)")
; )
;
; procedure(TB_test_stringFieldModifyCB_cmdCommand()
;   TB_reset()
;   TB_reset_window_lifecycle_flags()
;   TB_assert(GLTf_stringFieldModifyCB(TB_makeStringFieldStub('cmdCommandField) "x") "returns t")
;   TB_assert(eq(TB_dispatchMarker 'cmdCommandField) "dispatch cmdCommandField")
;   TB_report("GLTf_stringFieldModifyCB(cmdCommand)")
; )

procedure(TB_test_fillConfigForm_full()
  TB_reset()
  TB_reset_window_lifecycle_flags()
  GLTv_bootstrap = list(list('configFilePath "/cfg/test.cfg"))
  GLTv_config = list(
    list('cacheDir "/test/cache")
    list('cmdSavePath "/test/cmd")
    list('logConfig list(
      list('logFilePath "/test/log")
      list('logToFile t)
      list('logToCIW nil)
      list('maxLogLines 500)
    ))
  )
  GLTf_fillConfigForm()
  TB_assert(GLTi_strEqual(TB_configFileField_value "/cfg/test.cfg") "configFile filled")
  TB_assert(GLTi_strEqual(TB_cacheDirField_value "/test/cache") "cacheDir filled")
  TB_assert(GLTi_strEqual(TB_logFileField_value "/test/log") "logFile filled")
  TB_assert(TB_logToFileCheck_value "logToFile filled")
  TB_assert(not(TB_logToCIWCheck_value) "logToCIW filled")
  TB_assert(GLTi_strEqual(TB_maxLogLinesField_value "500") "maxLogLines filled")
  TB_assert(GLTi_strEqual(TB_cmdSavePathField_value "/test/cmd") "cmdSavePath filled")
  TB_assert(TB_called_sourceDirsRefresh "sourceDirsRefresh called")
  TB_assert(TB_called_skillReportRefresh "skillReportRefresh called")
  TB_assert(TB_called_skillStatusFill "skillStatusFill called")
  TB_assert(TB_called_cmdPresetsRefresh "cmdPresetsRefresh called")
  TB_assert(not(TB_removeSourceButton_enabled) "removeSource disabled")
  TB_assert(not(TB_removeScriptButton_enabled) "removeScript disabled")
  TB_assert(not(TB_cmdRemoveButton_enabled) "cmdRemove disabled")
  TB_assert(not(TB_cmdTransferButton_enabled) "cmdTransfer disabled")
  TB_assert(not(TB_cmdInsertToMenuButton_enabled) "cmdInsert disabled")
  TB_assert(not(TB_cmdRemoveFromMenuButton_enabled) "cmdRemoveMenu disabled")
  TB_report("GLTf_fillConfigForm(full)")
)

procedure(TB_test_fillConfigForm_noLogConfig()
  TB_reset()
  TB_reset_window_lifecycle_flags()
  GLTv_bootstrap = list(list('configFilePath "/cfg/test.cfg"))
  GLTv_config = list(list('cacheDir "/c") list('cmdSavePath "/s"))
  GLTf_fillConfigForm()
  TB_assert(GLTi_strEqual(TB_configFileField_value "/cfg/test.cfg") "configFile filled")
  TB_assert(GLTi_strEqual(TB_cacheDirField_value "/c") "cacheDir filled")
  TB_assert(GLTi_strEqual(TB_logFileField_value "") "no logConfig -> skip log fill")
  TB_report("GLTf_fillConfigForm(noLogConfig)")
)

procedure(TB_test_collectConfigData()
  TB_reset()
  TB_cacheDirField_value = "/test/cache"
  TB_cmdSavePathField_value = "/test/cmd"
  TB_logFileField_value = "/test/log"
  TB_logToFileCheck_value = t
  TB_logToCIWCheck_value = nil
  TB_maxLogLinesField_value = "500"
  GLTv_config = list(
    list('logConfig list(
      list('logFilePath "") list('logToFile t) list('logToCIW t) list('GLT_debug t)
    ))
    list('skillSourceDirs list(list("/a" t)))
    list('skillScripts list(list(t "a.il" "unloaded" "/a.il")))
    list('cmdPresets list(list("Test" "/t.il" 'file t nil 0 "")))
  )
  let((cfg ls)
    cfg = GLTf_collectConfigData()
    TB_assert(GLTi_strEqual(cadr(assoc('cacheDir cfg)) "/test/cache") "collect cacheDir")
    TB_assert(GLTi_strEqual(cadr(assoc('cmdSavePath cfg)) "/test/cmd") "collect cmdSavePath")
    ls = cadr(assoc('logConfig cfg))
    TB_assert(GLTi_strEqual(cadr(assoc('logFilePath ls)) "/test/log") "collect logFilePath")
    TB_assert(cadr(assoc('logToFile ls)) "collect logToFile")
    TB_assert(not(cadr(assoc('logToCIW ls))) "collect logToCIW")
    TB_assert(eq(cadr(assoc('maxLogLines ls)) 500) "collect maxLogLines")
    TB_assert(cadr(assoc('GLT_debug ls)) "collect debug=t")
    TB_assert(eq(length(GLTi_assocGet('skillSourceDirs cfg)) 1) "collect sourceDirs")
    TB_assert(eq(length(GLTi_assocGet('skillScripts cfg)) 1) "collect scripts")
    TB_assert(eq(length(GLTi_assocGet('cmdPresets cfg)) 1) "collect cmdPresets")
  )
  TB_report("GLTf_collectConfigData")
)

procedure(TB_test_defaultsCB()
  TB_reset()
  GLTv_bootstrap = list(list('defaults list(
    list('cacheDir "/default/cache")
    list('cmdSavePath "/default/cmd")
    list('logConfig list(
      list('logFilePath "/default/log")
      list('logToFile t)
      list('logToCIW t)
      list('maxLogLines 500)
    ))
    list('skillSourceDirs list())
    list('skillScripts list())
    list('cmdPresets list())
  )))
  GLTv_config = list(
    list('cacheDir "/user/cache")
    list('cmdSavePath "/user/cmd")
    list('logConfig list(
      list('logFilePath "/user/log")
      list('logToFile nil)
      list('logToCIW nil)
      list('maxLogLines 123)
    ))
    list('skillSourceDirs list(list("/keep/" t)))
    list('skillScripts list(list(t "keep" "loaded" "/keep.il")))
    list('cmdPresets list(list("Keep" "/keep.il" 'file t nil 1 "same")))
  )
  TB_makeFullWindowForm()
  GLTf_defaultsCB(nil)
  TB_assert(GLTi_strEqual(GLTi_assocGet('cacheDir GLTv_config) "/user/cache") "defaults do not overwrite config")
  TB_assert(GLTi_strEqual(TB_cacheDirField_value "/default/cache") "defaults fill cacheDir field")
  TB_assert(GLTi_strEqual(TB_cmdSavePathField_value "/default/cmd") "defaults fill cmdSavePath field")
  TB_assert(GLTi_strEqual(TB_logFileField_value "/default/log") "defaults fill logFile field")
  TB_assert(TB_logToFileCheck_value "defaults fill logToFile")
  TB_assert(TB_logToCIWCheck_value "defaults fill logToCIW")
  TB_assert(GLTi_strEqual(TB_maxLogLinesField_value "500") "defaults fill maxLogLines")
  TB_assert(GLTi_strEqual(TB_sourceDirInputField_value "") "defaults clear sourceDir input")
  TB_assert(GLTi_strEqual(TB_scriptPathField_value "") "defaults clear scriptPath input")
  TB_assert(GLTi_strEqual(TB_cmdNameField_value "") "defaults clear cmd name")
  TB_assert(not(TB_cmdReminderCheck_value) "defaults clear reminder check")
  TB_assert(GLTi_strEqual(TB_cmdCommandField_value "") "defaults clear cmd content")
  TB_assert(GLTi_strEqual(TB_cacheDirHintLabel_value "Save required") "defaults fill cacheDir hint")
  TB_assert(GLTi_strEqual(TB_logFileHintLabel_value "Save required") "defaults fill logFile hint")
  TB_assert(GLTi_strEqual(TB_cmdSavePathHintLabel_value "Save required") "defaults fill cmdSavePath hint")
  TB_report("GLTf_defaultsCB")
)

procedure(TB_test_submitCB_good()
  TB_reset()
  TB_reset_window_lifecycle_flags()
  GLTv_logLineCount = nil
  GLTv_bootstrap = list(list('configFilePath GLT_tb_configPath))
  GLTv_config = list(
    list('cacheDir "/saved/cache")
    list('cmdSavePath "/saved/cmd")
    list('logConfig list(
      list('logFilePath strcat(GLT_tb_envRoot "/temp/tb_submit_log.log"))
      list('logToFile t)
      list('logToCIW t)
      list('maxLogLines 500)
    ))
    list('skillSourceDirs list())
    list('skillScripts list())
    list('cmdPresets list(list("TestCmd" "/t.il" 'file t nil 0 "")))
  )
  TB_cacheDirField_value = "/sub/cache"
  TB_cmdSavePathField_value = "/sub/cmd"
  TB_logFileField_value = strcat(GLT_tb_envRoot "/temp/tb_submit_log.log")
  TB_logToFileCheck_value = t
  TB_logToCIWCheck_value = nil
  TB_maxLogLinesField_value = "200"
  GLTf_submitCB('TB_fakeForm)
  TB_assert(GLTi_strEqual(TB_cacheDirHintLabel_value "") "submit clears cacheDir hint")
  TB_assert(GLTi_strEqual(TB_logFileHintLabel_value "") "submit clears logFile hint")
  TB_assert(GLTi_strEqual(TB_cmdSavePathHintLabel_value "") "submit clears cmdSavePath hint")
  TB_assert(eq(GLTv_doneInProgress nil) "submit clears done flag")
  TB_assert(not(TB_called_sourceDirsRefresh) "submit does NOT call sourceDirsRefresh")
  TB_assert(not(TB_called_skillReportRefresh) "submit does NOT call skillReportRefresh")
  TB_assert(not(TB_called_cmdPresetsRefresh) "submit does NOT call cmdPresetsRefresh")
  TB_assert(TB_rebuildMenu_called "submit calls rebuildMenu")
  TB_report("GLTf_submitCB(good)")
)

procedure(TB_test_cancelCB_good()
  TB_reset()
  TB_reset_window_lifecycle_flags()
  GLTv_windowForm = 'SomeForm
  GLTv_doneInProgress = t
  GLTf_cancelCB('SomeForm)
  TB_assert(eq(GLTv_windowForm nil) "cancel clears window")
  TB_assert(eq(GLTv_doneInProgress nil) "cancel clears done flag")
  TB_report("GLTf_cancelCB(good)")
)

;; ===== GLTf_configMerge 单元测试 =====

;; (field 0 col) — 所有行第col列从old保留
procedure(TB_test_configMerge_colAllRows()
  TB_reset()
  let((newCfg oldCfg result)
    newCfg = list(
      list('cacheDir "/new")
      list('cmdPresets list(
        list("CmdA" "/a.il" "cmd" t nil 0 "m1")
        list("CmdB" "/b.il" "cmd" t nil 0 "m2")
      ))
    )
    oldCfg = list(
      list('cacheDir "/old")
      list('cmdPresets list(
        list("CmdA" "/a.il" "cmd" t nil 3 "m1")
        list("CmdB" "/b.il" "cmd" t nil 7 "m2")
      ))
    )
    result = GLTf_configMerge(newCfg oldCfg list(list('cmdPresets 0 6)))
    TB_assert(GLTi_strEqual(GLTi_assocGet('cacheDir result) "/new") "col0: cacheDir from new")
    TB_assert(eq(nth(5 car(GLTi_assocGet('cmdPresets result))) 3) "col0: CmdA count=3 from old")
    TB_assert(eq(nth(5 cadr(GLTi_assocGet('cmdPresets result))) 7) "col0: CmdB count=7 from old")
  )
  TB_report("GLTf_configMerge(col all rows)")
)

;; (field row 0) — 第row行全部列从old保留
procedure(TB_test_configMerge_row()
  TB_reset()
  let((newCfg oldCfg result)
    newCfg = list(
      list('cmdPresets list(
        list("CmdA_NEW" "/a.il" "cmd" t nil 0)
        list("CmdB"     "/b.il" "cmd" t nil 0)
      ))
    )
    oldCfg = list(
      list('cmdPresets list(
        list("CmdA_OLD" "/old_a.il" "file" nil t 5)
        list("CmdB"     "/b.il"     "cmd"   t   nil 7)
      ))
    )
    result = GLTf_configMerge(newCfg oldCfg list(list('cmdPresets 1 0)))
    TB_assert(GLTi_strEqual(nth(0 car(GLTi_assocGet('cmdPresets result))) "CmdA_OLD") "row: name from old")
    TB_assert(eq(nth(5 car(GLTi_assocGet('cmdPresets result))) 5) "row: count from old")
    ; 第2行不变
    TB_assert(GLTi_strEqual(nth(0 cadr(GLTi_assocGet('cmdPresets result))) "CmdB") "row: row2 from new")
  )
  TB_report("GLTf_configMerge(row)")
)

;; (field row col) — 第row行第col列从old保留
procedure(TB_test_configMerge_cell()
  TB_reset()
  let((newCfg oldCfg result)
    newCfg = list(
      list('cmdPresets list(
        list("CmdA" "/a.il" "cmd" t nil 0)
      ))
    )
    oldCfg = list(
      list('cmdPresets list(
        list("CmdA" "/a.il" "cmd" t nil 5)
      ))
    )
    result = GLTf_configMerge(newCfg oldCfg list(list('cmdPresets 1 6)))
    TB_assert(eq(nth(5 car(GLTi_assocGet('cmdPresets result))) 5) "cell: count from old")
    TB_assert(GLTi_strEqual(nth(0 car(GLTi_assocGet('cmdPresets result))) "CmdA") "cell: name from new")
  )
  TB_report("GLTf_configMerge(cell)")
)

;; (field 0 0) — 整字段替换
procedure(TB_test_configMerge_wholeField()
  TB_reset()
  let((newCfg oldCfg result)
    newCfg = list(
      list('cacheDir "/new")
      list('cmdPresets list(list("NEW" "/n.il" "cmd" t nil 0)))
    )
    oldCfg = list(
      list('cacheDir "/old")
      list('cmdPresets list(list("OLD" "/o.il" "file" nil t 5)))
    )
    result = GLTf_configMerge(newCfg oldCfg list(list('cmdPresets 0 0)))
    TB_assert(GLTi_strEqual(nth(0 car(GLTi_assocGet('cmdPresets result))) "OLD") "whole: name from old")
    TB_assert(eq(nth(5 car(GLTi_assocGet('cmdPresets result))) 5) "whole: count from old")
  )
  TB_report("GLTf_configMerge(whole field)")
)

;; 多个三元组 — 同时保留 count(col6) + mtime(col7) + cmdSavePath(0 0)
procedure(TB_test_configMerge_multiMask()
  TB_reset()
  let((newCfg oldCfg result)
    newCfg = list(
      list('cacheDir "/new")
      list('cmdSavePath "/new_save")
      list('cmdPresets list(
        list("CmdA" "/a.il" "cmd" t nil 0 "2026-01-01")
      ))
    )
    oldCfg = list(
      list('cacheDir "/old")
      list('cmdSavePath "/old_save")
      list('cmdPresets list(
        list("CmdA" "/a.il" "cmd" t nil 5 "2025-12-31")
      ))
    )
    result = GLTf_configMerge(newCfg oldCfg
      list(list('cmdSavePath 0 0) list('cmdPresets 0 6) list('cmdPresets 0 7)))
    TB_assert(GLTi_strEqual(GLTi_assocGet('cacheDir result) "/new") "multi: cacheDir from new")
    TB_assert(GLTi_strEqual(GLTi_assocGet('cmdSavePath result) "/old_save") "multi: cmdSavePath from old")
    TB_assert(eq(nth(5 car(GLTi_assocGet('cmdPresets result))) 5) "multi: count from old")
    TB_assert(GLTi_strEqual(nth(6 car(GLTi_assocGet('cmdPresets result))) "2025-12-31") "multi: mtime from old")
  )
  TB_report("GLTf_configMerge(multiMask)")
)

procedure(TB_test_configMerge_noOld()
  TB_reset()
  let((newCfg result)
    newCfg = list(
      list('cacheDir "/new")
      list('cmdPresets list(list("CmdA" "/a.il" "cmd" t nil 0 "")))
    )
    result = GLTf_configMerge(newCfg nil list(list('cmdPresets 0 6)))
    TB_assert(GLTi_strEqual(GLTi_assocGet('cacheDir result) "/new") "nil old: returns new")
  )
  TB_report("GLTf_configMerge(nil old)")
)

procedure(TB_test_configMerge_noMask()
  TB_reset()
  let((newCfg oldCfg result)
    newCfg = list(
      list('cacheDir "/new")
      list('cmdPresets list(list("CmdA" "/a.il" "cmd" t nil 0 "")))
    )
    oldCfg = list(
      list('cmdPresets list(list("CmdA" "/a.il" "cmd" t nil 5 "")))
    )
    result = GLTf_configMerge(newCfg oldCfg nil)
    TB_assert(eq(nth(5 car(GLTi_assocGet('cmdPresets result))) 0) "nil mask: count from new")
  )
  TB_report("GLTf_configMerge(nil mask)")
)

;; colAllRows: old list 比 new 短（另一 session 新增 CMD）→ 超出部分取 new
procedure(TB_test_configMerge_oldShorter()
  TB_reset()
  let((newCfg oldCfg result)
    newCfg = list(
      list('cacheDir "/new")
      list('cmdPresets list(
        list("CmdA" "/a.il" "cmd" t nil 0)
        list("CmdB" "/b.il" "cmd" t nil 0)
        list("CmdC" "/c.il" "cmd" t nil 0)  ; 新增
      ))
    )
    oldCfg = list(
      list('cmdPresets list(
        list("CmdA" "/a.il" "cmd" t nil 3)
      ))
    )
    result = GLTf_configMerge(newCfg oldCfg list(list('cmdPresets 0 6)))
    TB_assert(eq(length(GLTi_assocGet('cmdPresets result)) 3) "shortOld: 3 entries from new")
    TB_assert(eq(nth(5 car(GLTi_assocGet('cmdPresets result))) 3) "shortOld: CmdA count=3 from old")
    TB_assert(eq(nth(5 nth(1 GLTi_assocGet('cmdPresets result))) 0) "shortOld: CmdB count=0 from new")
    TB_assert(eq(nth(5 nth(2 GLTi_assocGet('cmdPresets result))) 0) "shortOld: CmdC count=0 from new")
  )
  TB_report("GLTf_configMerge(old shorter)")
)

;; colAllRows: old list 比 new 长（另一 session 删除 CMD）→ 多余 old 忽略
procedure(TB_test_configMerge_oldLonger()
  TB_reset()
  let((newCfg oldCfg result)
    newCfg = list(
      list('cacheDir "/new")
      list('cmdPresets list(
        list("CmdA" "/a.il" "cmd" t nil 0)
      ))
    )
    oldCfg = list(
      list('cmdPresets list(
        list("CmdA" "/a.il" "cmd" t nil 3)
        list("CmdB" "/b.il" "cmd" t nil 5)  ; 已删除
      ))
    )
    result = GLTf_configMerge(newCfg oldCfg list(list('cmdPresets 0 6)))
    TB_assert(eq(length(GLTi_assocGet('cmdPresets result)) 1) "longerOld: 1 entry from new")
    TB_assert(eq(nth(5 car(GLTi_assocGet('cmdPresets result))) 3) "longerOld: CmdA count=3 from old")
  )
  TB_report("GLTf_configMerge(old longer)")
)

;; mask 的 field 在 old 中不存在 → new 不变
procedure(TB_test_configMerge_fieldNotInOld()
  TB_reset()
  let((newCfg oldCfg result)
    newCfg = list(
      list('cacheDir "/new")
      list('other list(list("a" "b" "c")))
    )
    oldCfg = list(
      list('cacheDir "/old")
    )
    result = GLTf_configMerge(newCfg oldCfg list(list('other 0 2)))
    TB_assert(GLTi_strEqual(GLTi_assocGet('cacheDir result) "/new") "noOldField: cacheDir from new")
  )
  TB_report("GLTf_configMerge(field not in old)")
)

;; row 索引超出 new list 范围 → new 不变
procedure(TB_test_configMerge_rowOutOfRange()
  TB_reset()
  let((newCfg oldCfg result)
    newCfg = list(
      list('cmdPresets list(
        list("CmdA" "/a.il" "cmd" t nil 0)
      ))
    )
    oldCfg = list(
      list('cmdPresets list(
        list("CmdA" "/a.il" "cmd" t nil 5)
      ))
    )
    result = GLTf_configMerge(newCfg oldCfg list(list('cmdPresets 99 0)))
    TB_assert(eq(length(GLTi_assocGet('cmdPresets result)) 1) "outRange: 1 entry")
    TB_assert(eq(nth(5 car(GLTi_assocGet('cmdPresets result))) 0) "outRange: count from new")
  )
  TB_report("GLTf_configMerge(row out of range)")
)

;; col 超出 newRow 长度 → replaceCell 返回 nil，覆盖后该列为 nil
procedure(TB_test_configMerge_colOutOfRange()
  TB_reset()
  let((newCfg oldCfg result)
    newCfg = list(
      list('cmdPresets list(
        list("CmdA" "/a.il" "cmd" t nil 0 "m1")
      ))
    )
    oldCfg = list(
      list('cmdPresets list(
        list("CmdA" "/a.il" "cmd" t nil 5 "m2")
      ))
    )
    result = GLTf_configMerge(newCfg oldCfg list(list('cmdPresets 0 99)))
    TB_assert(eq(length(GLTi_assocGet('cmdPresets result)) 1) "colOOB: still 1 entry")
  )
  TB_report("GLTf_configMerge(col out of range)")
)

TB_run_window_lifecycle()
