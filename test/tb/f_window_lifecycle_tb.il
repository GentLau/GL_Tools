;; ===================================================================
;; f_window_lifecycle_tb.il — 配置窗口生命周期测试（新具名结构）
;;
;; 覆盖：cmdPresets 按 (name,path) 合并运行期字段、磁盘配置合并、字段校验、
;;       整窗采集/回填、Defaults、Submit、Cancel。
;; ===================================================================

GLT_tb_envRoot = "/share/jtliu/GLT_env"
GLT_tb_configPath = strcat(GLT_tb_envRoot "/temp/tb_lifecycle_config.cfg")
GLT_tb_pendingDeletePath = strcat(GLT_tb_envRoot "/temp/tb_lifecycle_pending.il")
GLT_tb_reuseCmdPath = strcat(GLT_tb_envRoot "/temp/foo.il")
GLT_tb_reuseConfigPath = strcat(GLT_tb_envRoot "/temp/tb_lifecycle_reuse.cfg")

unless(boundp('GLTi_strEqual)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_string.il"))
)
unless(boundp('GLTi_pathNormalizeDir)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_path.il"))
)
unless(boundp('GLTi_assocGet)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_list_assoc.il"))
)
unless(boundp('GLTi_fileExists)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_file_io.il"))
)
unless(boundp('GLTi_writeLog)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_log.il"))
)
unless(boundp('GLTi_loadScripts)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_script.il"))
)
unless(boundp('GLTi_loadConfig)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_persistence.il"))
)
unless(boundp('GLTi_addCommandCmd)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_cmd.il"))
)
unless(boundp('GLTv_doneInProgress)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_globals.il"))
)
unless(boundp('GLTf_fieldRead)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_widget_wrappers.il"))
)
load(strcat(GLT_tb_envRoot "/tb/tb_util.il"))
unless(boundp('GLT_registerBuiltinPlugin)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_builtin_plugins.il"))
)
unless(boundp('GLTf_cacheDirEffective)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_basic_config.il"))
)
unless(boundp('GLTf_cmdSavePathEffective)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_cmd_management.il"))
)
unless(boundp('GLTf_submitCB)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_window_lifecycle.il"))
)
unless(boundp('GLT_debugOn)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_ext_interface.il"))
)

TB_called_sourceDirsRefresh = nil
TB_called_skillReportRefresh = nil
TB_called_cmdPresetsRefresh = nil
TB_rebuildMenu_called = nil
TB_refreshCmdItems_called = nil

procedure(TB_reset_lifecycle_flags()
  TB_called_sourceDirsRefresh = nil
  TB_called_skillReportRefresh = nil
  TB_called_cmdPresetsRefresh = nil
  TB_rebuildMenu_called = nil
  TB_refreshCmdItems_called = nil
)

procedure(GLTf_rebuildMenu()
  TB_rebuildMenu_called = t
  t
)

procedure(GLTf_refreshCmdItems()
  TB_refreshCmdItems_called = t
  t
)

procedure(GLTf_sourceDirsReportFieldRefresh()
  TB_called_sourceDirsRefresh = t
)

procedure(GLTf_skillReportFieldRefresh()
  TB_called_skillReportRefresh = t
)

procedure(GLTf_skillRecordLoadResult(force previousLoaded failures loaded)
  GLTv_registry = GLTi_assocSet('loadedPaths loaded GLTv_registry)
  t
)

procedure(GLTf_cmdPresetsReportFieldRefresh()
  TB_called_cmdPresetsRefresh = t
)

procedure(TB_preset(name path count mtime menuEnabled)
  list(
    list('name name)
    list('path path)
    list('type 'file)
    list('menuEnabled menuEnabled)
    list('reminderEnabled nil)
    list('executionCount count)
    list('lastModifiedTime mtime)
  )
)

procedure(TB_baseConfig()
  list(
    list('cacheDir "./cache/")
    list('cmdSavePath "./cmd/")
    list('logConfig list(
      list('GLT_debug nil)
      list('logFilePath "./GLT.log")
      list('logToFile t)
      list('logToCIW t)
      list('maxLogLines 500)
    ))
    list('skillSourceDirs nil)
    list('skillScripts nil)
    list('cmdPresets nil)
  )
)

procedure(TB_test_mergeCmdPresets()
  printf("\n=== GLTf_mergeCmdPresets ===\n")
  TB_reset()
  let((newPresets oldPresets merged a1 a2 b)
    newPresets = list(
      TB_preset("A" "/a.il" 0 "diskA" t)
      TB_preset("A" "/a2.il" 0 "diskA2" t)
      TB_preset("B" "/b.il" 0 "diskB" t)
      TB_preset("C" "/c.il" 0 "diskC" t)
    )
    oldPresets = list(
      TB_preset("B" "/b.il" 1 "oldB" nil)
      TB_preset("A" "/a2.il" 7 "oldA2" t)
      TB_preset("D" "/d.il" 9 "oldD" t)
      TB_preset("A" "/a.il" 5 "oldA" nil)
    )
    merged = GLTf_mergeCmdPresets(newPresets oldPresets)
    TB_assert(equal(length(merged) 4) "merged list keeps disk order/entries")
    a1 = nth(0 merged)
    a2 = nth(1 merged)
    b = nth(2 merged)
    TB_assert(equal(GLTi_assocGet('executionCount a1) 5) "same name+path keeps count")
    TB_assert(equal(GLTi_assocGet('lastModifiedTime a1) "oldA") "same name+path keeps mtime")
    TB_assert(equal(GLTi_assocGet('menuEnabled a1) t) "disk menuEnabled preserved")
    TB_assert(equal(GLTi_assocGet('executionCount a2) 7) "same name different path matched by path too")
    TB_assert(equal(GLTi_assocGet('executionCount b) 1) "different name matched")
    TB_assert(equal(GLTi_assocGet('executionCount nth(3 merged)) 0)
      "new preset runtime count initialized to 0")
    TB_assert(eq(GLTi_assocGet('lastModifiedTime nth(3 merged)) nil)
      "new preset runtime mtime initialized from file (missing file -> nil)")
  )
  let((tmpPath p mtimeResult merged)
    tmpPath = strcat(GLT_tb_envRoot "/temp/tb_merge_mtime.il")
    p = outfile(tmpPath "w")
    when(p fprintf(p ";; mtime seed\n") close(p))
    mtimeResult = GLTi_getFileModifiedTime(tmpPath)
    merged = GLTf_mergeCmdPresets(list(TB_preset("M" tmpPath 99 "diskM" t)) nil)
    TB_assert(equal(GLTi_assocGet('executionCount car(merged)) 0)
      "unmatched preset runtime count initialized to 0")
    TB_assert(GLTi_strEqual(GLTi_assocGet('lastModifiedTime car(merged)) caddr(mtimeResult))
      "unmatched preset runtime mtime initialized from file mtime")
    when(isFile(tmpPath) deleteFile(tmpPath))
  )
  TB_report("GLTf_mergeCmdPresets")
)

procedure(TB_test_mergeDiskConfig()
  printf("\n=== GLTf_mergeDiskConfig ===\n")
  TB_reset()
  let((disk old merged)
    disk = list(
      list('cacheDir "/disk/cache/")
      list('logConfig list(list('GLT_debug nil) list('logFilePath "/disk/app.log")))
      list('cmdPresets list(
        TB_preset("A" "/a.il" 0 "diskA" t)
        TB_preset("C" "/c.il" 0 "diskC" t)
      ))
    )
    old = list(
      list('cacheDir "/old/cache/")
      list('logConfig list(list('GLT_debug t) list('logFilePath "/old/app.log")))
      list('cmdPresets list(
        TB_preset("A" "/a.il" 3 "oldA" t)
        TB_preset("B" "/b.il" 4 "oldB" t)
      ))
    )
    merged = GLTf_mergeDiskConfig(disk old)
    TB_assert(GLTi_strEqual(GLTi_assocGet('cacheDir merged) "/disk/cache/") "disk fields win")
    TB_assert(equal(length(GLTi_assocGet('cmdPresets merged)) 2) "disk preset list drives result")
    TB_assert(equal(GLTi_assocGet('executionCount car(GLTi_assocGet('cmdPresets merged))) 3)
      "runtime count preserved by name+path")
    TB_assert(equal(GLTi_assocGet('lastModifiedTime car(GLTi_assocGet('cmdPresets merged))) "oldA")
      "runtime mtime preserved by name+path")
    let((noOld noOldPresets)
      noOld = GLTf_mergeDiskConfig(disk nil)
      noOldPresets = GLTi_assocGet('cmdPresets noOld)
      TB_assert(equal(length(noOldPresets) 2) "no old config initializes disk presets")
      TB_assert(equal(GLTi_assocGet('executionCount car(noOldPresets)) 0)
        "no old config runtime count initialized")
      TB_assert(eq(GLTi_assocGet('lastModifiedTime car(noOldPresets)) nil)
        "no old config runtime mtime initialized (missing file)")
    )
    TB_assert(equal(GLTi_assocGet('GLT_debug GLTi_assocGet('logConfig merged)) t)
      "session GLT_debug preserved across disk reload")
    TB_assert(GLTi_strEqual(GLTi_assocGet('logFilePath GLTi_assocGet('logConfig merged))
      "/disk/app.log") "other disk log fields win")
  )
  TB_report("GLTf_mergeDiskConfig")
)

procedure(TB_test_pathFieldError()
  printf("\n=== GLTf_pathFieldError ===\n")
  TB_reset()
  TB_assert(eq(GLTf_pathFieldError("Cache Dir" "/tmp/cache/" t) nil) "dir valid")
  TB_assert(eq(GLTf_pathFieldError("Cache Dir" "cache" t) nil) "ordinary relative dir valid")
  TB_assert(eq(GLTf_pathFieldError("Cache Dir" "../cache" t) nil) "parent relative dir valid")
  TB_assert(index(GLTf_pathFieldError("Cache Dir" "" t) "empty") "empty dir")
  TB_assert(index(GLTf_pathFieldError("Log File" "" nil) "empty") "empty file")
  TB_assert(index(GLTf_pathFieldError("Log File" "app.log/" nil) "invalid file") "trailing slash file")
  TB_assert(eq(GLTf_pathFieldError("Log File" "app.log" nil) nil) "ordinary relative file valid")
  TB_report("GLTf_pathFieldError")
)

procedure(TB_test_validateConfigData()
  printf("\n=== GLTf_validateConfigData ===\n")
  TB_reset()
  let((result cfg logSub)
    cfg = list(
      list('cacheDir "cache")
      list('cmdSavePath "/new/cmd")
      list('logConfig list(
        list('GLT_debug t)
        list('logFilePath "app.log")
        list('logToFile nil)
        list('logToCIW t)
        list('maxLogLines 500)
        list('customLogState "keep")
      ))
      list('customWidgetState "keep")
    )
    result = GLTf_validateConfigData(cfg)
    TB_assert(equal(car(result) t) "validation returns success")
    cfg = cadr(result)
    TB_assert(GLTi_strEqual(GLTi_assocGet('cacheDir cfg) "cache/") "relative cacheDir normalized")
    TB_assert(GLTi_strEqual(GLTi_assocGet('cmdSavePath cfg) "/new/cmd/") "absolute dir gets trailing slash")
    logSub = GLTi_assocGet('logConfig cfg)
    TB_assert(GLTi_strEqual(GLTi_assocGet('logFilePath logSub) "app.log") "relative logFilePath normalized")
    TB_assert(equal(GLTi_assocGet('logToFile logSub) nil) "boolean fields pass through")
    TB_assert(equal(GLTi_assocGet('GLT_debug logSub) t) "GLT_debug passes through")
    TB_assert(GLTi_strEqual(GLTi_assocGet('customLogState logSub) "keep") "unknown log subkey preserved")
    TB_assert(GLTi_strEqual(GLTi_assocGet('customWidgetState cfg) "keep") "unknown top key preserved")
    ; invalid path must fail with explicit message
    result = GLTf_validateConfigData(list(
      list('cacheDir "")
      list('cmdSavePath "")
      list('logConfig list(list('logFilePath "app.log/")))
    ))
    TB_assert(eq(car(result) nil) "invalid paths rejected")
    TB_assert(index(cadr(result) "Cache Dir") "error names Cache Dir")
    TB_assert(index(cadr(result) "IL Save Path") "error names IL Save Path")
    TB_assert(index(cadr(result) "Log File") "error names Log File")
  )
  TB_report("GLTf_validateConfigData")
)

procedure(TB_test_collectAndFillConfigData()
  printf("\n=== GLTf_collectConfigData / GLTf_fillConfigForm ===\n")
  TB_reset()
  TB_reset_lifecycle_flags()
  TB_cacheDirField_value = "/test/cache"
  TB_cmdSavePathField_value = "/test/cmd"
  TB_logFileField_value = "/test/log"
  TB_logToFileCheck_value = t
  TB_logToCIWCheck_value = nil
  TB_maxLogLinesField_value = "500"
  GLTv_config = list(
    list('logConfig list(
      list('GLT_debug t)
      list('logFilePath "/saved/log")
      list('logToFile t)
      list('logToCIW t)
      list('maxLogLines 500)
    ))
    list('skillSourceDirs list(list(list('path "/a/") list('enabled t))))
    list('skillScripts list(list(list('enabled t) list('name "a.il") list('path "/a.il"))))
    list('cmdPresets list(
      TB_preset("P" "/p.il" 0 "" t)
    ))
  )
  let((cfg ls)
    cfg = GLTf_collectConfigData()
    TB_assert(GLTi_strEqual(GLTi_assocGet('cacheDir cfg) "/test/cache") "collect cacheDir")
    TB_assert(GLTi_strEqual(GLTi_assocGet('cmdSavePath cfg) "/test/cmd") "collect cmdSavePath")
    ls = GLTi_assocGet('logConfig cfg)
    TB_assert(GLTi_strEqual(GLTi_assocGet('logFilePath ls) "/test/log") "collect logFilePath")
    TB_assert(equal(GLTi_assocGet('logToFile ls) t) "collect logToFile")
    TB_assert(equal(GLTi_assocGet('logToCIW ls) nil) "collect logToCIW")
    TB_assert(equal(GLTi_assocGet('maxLogLines ls) 500) "collect maxLogLines as int")
    TB_assert(equal(GLTi_assocGet('GLT_debug ls) t) "collect debug from existing config")
    TB_assert(equal(length(GLTi_assocGet('skillSourceDirs cfg)) 1) "collect skillSourceDirs")
    TB_assert(equal(length(GLTi_assocGet('skillScripts cfg)) 1) "collect skillScripts")
    TB_assert(equal(length(GLTi_assocGet('cmdPresets cfg)) 1) "collect cmdPresets")
  )
  ; fillConfigForm
  TB_reset()
  TB_reset_lifecycle_flags()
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
  TB_assert(GLTi_strEqual(TB_configFileField_value "/cfg/test.cfg") "fill configFile")
  TB_assert(GLTi_strEqual(TB_cacheDirField_value "/test/cache/") "fill cacheDir")
  TB_assert(GLTi_strEqual(TB_logFileField_value "/test/log") "fill logFile")
  TB_assert(TB_logToFileCheck_value "fill logToFile")
  TB_assert(not(TB_logToCIWCheck_value) "fill logToCIW")
  TB_assert(GLTi_strEqual(TB_maxLogLinesField_value "500") "fill maxLogLines")
  TB_assert(GLTi_strEqual(TB_cmdSavePathField_value "/test/cmd/") "fill cmdSavePath")
  TB_assert(TB_called_sourceDirsRefresh "fill calls sourceDirs refresh")
  TB_assert(TB_called_skillReportRefresh "fill calls skill report refresh")
  TB_assert(TB_called_cmdPresetsRefresh "fill calls cmd preset refresh")
  TB_assert(GLTi_strEqual(TB_skillStatusLabel_value "") "fill clears status label")
  TB_assert(not(TB_removeSourceButton_enabled) "fill disables removeSource")
  TB_assert(not(TB_removeScriptButton_enabled) "fill disables removeScript")
  TB_assert(not(TB_cmdRemoveButton_enabled) "fill disables cmdRemove")
  TB_assert(not(TB_cmdTransferButton_enabled) "fill disables cmdTransfer")
  TB_assert(not(TB_cmdInsertToMenuButton_enabled) "fill disables cmdInsert")
  TB_assert(not(TB_cmdRemoveFromMenuButton_enabled) "fill disables cmdRemoveMenu")
  ; 无 logConfig：消费端回退默认日志字段
  TB_reset()
  GLTv_bootstrap = list(list('configFilePath "/cfg/test.cfg"))
  GLTv_config = list(list('cacheDir "/c") list('cmdSavePath "/s"))
  GLTf_fillConfigForm()
  TB_assert(GLTi_strEqual(TB_logFileField_value "./GLT.log") "no logConfig fills default logFile")
  TB_assert(TB_logToFileCheck_value "no logConfig fills default logToFile")
  TB_assert(TB_logToCIWCheck_value "no logConfig fills default logToCIW")
  TB_assert(GLTi_strEqual(TB_maxLogLinesField_value "500") "no logConfig fills default maxLogLines")
  TB_report("GLTf_collectConfigData/GLTf_fillConfigForm")
)

procedure(TB_test_defaultsCB()
  printf("\n=== GLTf_defaultsCB ===\n")
  TB_reset()
  GLTv_bootstrap = list(
    list('configFilePath "/cfg/test.cfg")
    list('loaderFilePath "/cfg/loader.il")
  )
  GLTv_config = list(
    list('cacheDir "/user/cache")
    list('cmdSavePath "/user/cmd")
    list('logConfig list(
      list('logFilePath "/user/log")
      list('logToFile nil)
      list('logToCIW nil)
      list('maxLogLines 123)
    ))
    list('skillSourceDirs list(list(list('path "/keep/") list('enabled t))))
    list('skillScripts list(list(list('enabled t) list('name "keep") list('path "/keep.il"))))
    list('cmdPresets list(TB_preset("Keep" "/keep.il" 1 "same" t)))
  )
  GLTf_defaultsCB(nil)
  TB_assert(GLTi_strEqual(GLTi_assocGet('cacheDir GLTv_config) "/user/cache")
    "defaults does not modify GLTv_config")
  TB_assert(GLTi_strEqual(TB_cacheDirField_value "./cache/") "defaults fills cacheDir")
  TB_assert(GLTi_strEqual(TB_cmdSavePathField_value "./cmd/") "defaults fills cmdSavePath")
  TB_assert(GLTi_strEqual(TB_logFileField_value "./GLT.log") "defaults fills logFile")
  TB_assert(TB_logToFileCheck_value "defaults fills logToFile")
  TB_assert(TB_logToCIWCheck_value "defaults fills logToCIW")
  TB_assert(GLTi_strEqual(TB_maxLogLinesField_value "500") "defaults fills maxLogLines")
  TB_assert(GLTi_strEqual(TB_sourceDirInputField_value "") "defaults clears source input")
  TB_assert(GLTi_strEqual(TB_scriptPathField_value "") "defaults clears script input")
  TB_assert(GLTi_strEqual(TB_cmdNameField_value "") "defaults clears cmd name")
  TB_assert(not(TB_cmdReminderCheck_value) "defaults clears reminder check")
  TB_assert(GLTi_strEqual(TB_cmdCommandField_value "") "defaults clears command input")
  TB_assert(GLTi_strEqual(TB_cacheDirHintLabel_value "Save required") "defaults sets cache hint")
  TB_assert(GLTi_strEqual(TB_cmdSavePathHintLabel_value "Save required") "defaults sets cmd hint")
  TB_report("GLTf_defaultsCB")
)

procedure(TB_test_badTypeFallback()
  printf("\n=== consumer fallback on wrong config types ===\n")
  TB_reset()
  GLTv_bootstrap = list(list('configFilePath "/cfg/test.cfg"))
  GLTv_config = list(
    list('cacheDir 123)
    list('cmdSavePath 456)
    list('logConfig "bad")
    list('skillSourceDirs 42)
    list('skillScripts 42)
    list('cmdPresets 42)
    list('customWidgetState "keep")
  )
  GLTf_fillConfigForm()
  TB_assert(GLTi_strEqual(TB_cacheDirField_value "./cache/") "bad cacheDir falls back to default")
  TB_assert(GLTi_strEqual(TB_logFileField_value "./GLT.log") "bad logConfig falls back to defaults")
  TB_assert(GLTi_strEqual(TB_cmdSavePathField_value "./cmd/") "bad cmdSavePath falls back to default")
  let((cfg)
    cfg = GLTf_collectConfigData()
    TB_assert(equal(GLTi_assocGet('skillSourceDirs cfg) nil) "bad skillSourceDirs normalized")
    TB_assert(equal(GLTi_assocGet('skillScripts cfg) nil) "bad skillScripts normalized")
    TB_assert(equal(GLTi_assocGet('cmdPresets cfg) nil) "bad cmdPresets normalized")
    TB_assert(GLTi_strEqual(GLTi_assocGet('customWidgetState cfg) "keep")
      "unknown key survives fallback collection")
  )
  TB_report("consumer type fallback")
)

procedure(TB_test_submitCB()
  printf("\n=== GLTf_submitCB ===\n")
  TB_reset()
  TB_reset_lifecycle_flags()
  when(isFile(GLT_tb_configPath) deleteFile(GLT_tb_configPath))
  GLTv_bootstrap = list(list('configFilePath GLT_tb_configPath))
  GLTv_config = list(
    list('cacheDir "/saved/cache")
    list('cmdSavePath "/saved/cmd")
    list('logConfig list(
      list('GLT_debug nil)
      list('logFilePath strcat(GLT_tb_envRoot "/temp/tb_lifecycle.log"))
      list('logToFile nil)
      list('logToCIW t)
      list('maxLogLines 300)
      list('customLogState "keep-log")
    ))
    list('skillSourceDirs list(list(list('path "/src/") list('enabled t))))
    list('skillScripts list(list(list('enabled nil) list('name "x") list('path "/x.il"))))
    list('cmdPresets list(TB_preset("P" "/p.il" 0 "" t)))
    list('customWidgetState "preserve-me")
    list('futureFlag t)
  )
  TB_cacheDirField_value = "/sub/cache"
  TB_cmdSavePathField_value = "/sub/cmd"
  TB_logFileField_value = strcat(GLT_tb_envRoot "/temp/tb_lifecycle.log")
  TB_logToFileCheck_value = nil
  TB_logToCIWCheck_value = t
  TB_maxLogLinesField_value = "200"
  let((p)
    p = outfile(GLT_tb_pendingDeletePath "w")
    when(p fprintf(p "println(1)\n") close(p))
  )
  GLTv_pendingDeleteFiles = list(GLT_tb_pendingDeletePath)
  GLTf_submitCB('TB_fakeForm)
  TB_assert(eq(GLTv_doneInProgress nil) "submit clears done flag")
  TB_assert(TB_rebuildMenu_called "submit rebuilds menu")
  TB_assert(TB_refreshCmdItems_called "submit refreshes cmd menu items")
  TB_assert(isFile(GLT_tb_configPath) "submit writes config file")
  let((loadResult cfg)
    loadResult = GLTi_loadConfig(GLT_tb_configPath)
    TB_assert(equal(car(loadResult) t) "saved config loadable")
    cfg = caddr(loadResult)
    TB_assert(GLTi_strEqual(GLTi_assocGet('cacheDir cfg) "/sub/cache/") "submitted cacheDir saved")
    TB_assert(GLTi_strEqual(GLTi_assocGet('cmdSavePath cfg) "/sub/cmd/") "submitted cmdSavePath saved")
    TB_assert(equal(GLTi_assocGet('maxLogLines GLTi_assocGet('logConfig cfg)) 200)
      "submitted maxLogLines saved")
    TB_assert(equal(length(GLTi_assocGet('cmdPresets cfg)) 1) "cmdPresets saved")
    TB_assert(GLTi_strEqual(GLTi_assocGet('customLogState GLTi_assocGet('logConfig cfg)) "keep-log")
      "unknown logConfig subkey preserved after submit")
    TB_assert(GLTi_strEqual(GLTi_assocGet('customWidgetState cfg) "preserve-me")
      "unknown top-level string key preserved after submit")
    TB_assert(eq(GLTi_assocGet('futureFlag cfg) t) "unknown top-level bool key preserved after submit")
  )
  TB_assert(GLTi_strEqual(TB_cacheDirHintLabel_value "") "submit refreshes cache hint")
  TB_assert(GLTi_strEqual(TB_logFileHintLabel_value "") "submit refreshes log hint")
  TB_assert(GLTi_strEqual(TB_cmdSavePathHintLabel_value "") "submit refreshes cmd hint")
  TB_assert(not(isFile(GLT_tb_pendingDeletePath)) "submit executes pending delete queue")
  TB_assert(eq(GLTv_pendingDeleteFiles nil) "submit clears pending delete queue")
  TB_assert(neq(GLTv_configSnapshot nil) "submit updates config snapshot")
  when(isFile(GLT_tb_configPath) deleteFile(GLT_tb_configPath))
  TB_report("GLTf_submitCB")
)

procedure(TB_test_submitInvalidPathBlocked()
  printf("\n=== GLTf_submitCB(invalid path) ===\n")
  TB_reset()
  TB_reset_lifecycle_flags()
  when(isFile(GLT_tb_configPath) deleteFile(GLT_tb_configPath))
  GLTv_bootstrap = list(list('configFilePath GLT_tb_configPath))
  GLTv_config = list(
    list('cacheDir "/saved/cache/")
    list('cmdSavePath "/saved/cmd/")
    list('logConfig list(
      list('GLT_debug nil)
      list('logFilePath "/saved/log")
      list('logToFile nil)
      list('logToCIW t)
      list('maxLogLines 500)
    ))
  )
  TB_cacheDirField_value = ""
  TB_cmdSavePathField_value = "/saved/cmd"
  TB_logFileField_value = "/saved/log"
  TB_maxLogLinesField_value = "500"
  GLTf_submitCB('TB_fakeForm)
  TB_assert(GLTi_strEqual(TB_lastDialogTitle('warning) "Invalid Configuration")
    "invalid submit shows warning dialog")
  TB_assert(not(isFile(GLT_tb_configPath)) "invalid submit does not write config")
  TB_assert(eq(GLTv_doneInProgress nil) "invalid submit clears done flag")
  TB_assert(GLTi_strEqual(GLTi_assocGet('cacheDir GLTv_config) "/saved/cache/")
    "invalid submit leaves memory config unchanged")
  TB_report("GLTf_submitCB(invalid path)")
)

procedure(TB_test_cancelCB()
  printf("\n=== GLTf_cancelCB ===\n")
  TB_reset()
  GLTv_windowForm = 'SomeForm
  GLTv_doneInProgress = t
  GLTv_config = list(list('cacheDir "./edited/"))
  GLTv_configSnapshot = list(list('cacheDir "./snapshot/"))
  GLTv_pendingDeleteFiles = list("/tmp/fake_pending.il")
  GLTf_cancelCB('SomeForm)
  TB_assert(eq(GLTv_windowForm nil) "cancel clears window")
  TB_assert(eq(GLTv_doneInProgress nil) "cancel clears done flag")
  TB_assert(GLTi_strEqual(GLTi_assocGet('cacheDir GLTv_config) "./snapshot/")
    "cancel restores snapshot")
  TB_assert(eq(GLTv_pendingDeleteFiles nil) "cancel clears pending delete queue")
  TB_report("GLTf_cancelCB")
)

procedure(TB_test_cancelPreservesRuntimeState()
  printf("\n=== GLTf_cancelCB(runtime state) ===\n")
  TB_reset()
  GLTv_config = list(
    list('cacheDir "./cache/")
    list('cmdSavePath "./cmd/")
    list('logConfig list(
      list('GLT_debug nil)
      list('logFilePath "/saved/log")
      list('logToFile nil)
      list('logToCIW t)
      list('maxLogLines 500)
    ))
    list('cmdPresets list(TB_preset("Keep" "/keep.il" 0 "" t)))
  )
  GLTv_configSnapshot = GLTi_deepCopy(GLTv_config)
  ; 开窗期间外部切换 debug 与累加执行计数，同时窗口草稿新增预设
  GLT_debugOn()
  GLTv_config = GLTi_assocSet('cmdPresets
    list(
      GLTi_assocSet('executionCount 5
        car(GLTi_assocGet('cmdPresets GLTv_config)))
      TB_preset("Draft" "/draft.il" 0 "" t)
    )
    GLTv_config)
  GLTv_windowForm = 'SomeForm
  GLTv_doneInProgress = t
  GLTf_cancelCB('SomeForm)
  TB_assert(eq(GLTi_assocGet('GLT_debug
      GLTi_assocGet('logConfig GLTv_config)) t)
    "cancel preserves external GLT_debug")
  let((presets)
    presets = GLTi_assocGet('cmdPresets GLTv_config)
    TB_assert(equal(length(presets) 1) "cancel rolls back draft preset")
    TB_assert(GLTi_strEqual(GLTi_assocGet('name car(presets)) "Keep")
      "snapshot preset kept")
    TB_assert(equal(GLTi_assocGet('executionCount car(presets)) 5)
      "cancel preserves external executionCount")
  )
  TB_report("GLTf_cancelCB(runtime state)")
)

procedure(TB_test_removeReaddPreservesFile()
  printf("\n=== Remove -> command Add -> Submit keeps file ===\n")
  TB_reset()
  TB_reset_lifecycle_flags()
  when(isFile(GLT_tb_reuseCmdPath) deleteFile(GLT_tb_reuseCmdPath))
  when(isFile(GLT_tb_reuseConfigPath) deleteFile(GLT_tb_reuseConfigPath))
  let((p readResult presets)
    p = outfile(GLT_tb_reuseCmdPath "w")
    when(p fprintf(p "println(1)\n") close(p))
    GLTv_bootstrap = list(list('configFilePath GLT_tb_reuseConfigPath))
    GLTv_config = list(
      list('cacheDir "./cache/")
      list('cmdSavePath strcat(GLT_tb_envRoot "/temp"))
      list('logConfig list(
        list('GLT_debug nil)
        list('logFilePath strcat(GLT_tb_envRoot "/temp/tb_lifecycle_reuse.log"))
        list('logToFile nil)
        list('logToCIW t)
        list('maxLogLines 500)
      ))
      list('cmdPresets list(
        list(
          list('name "foo")
          list('path GLT_tb_reuseCmdPath)
          list('type 'cmd)
          list('menuEnabled t)
          list('reminderEnabled nil)
          list('executionCount 0)
          list('lastModifiedTime "")
        )
      ))
    )
    GLTv_pendingDeleteFiles = nil
    TB_cmdPresetsReportField_choices = list(
      list("v" "cmd" "foo" GLT_tb_reuseCmdPath "0" "" "x"))
    TB_selected_cmdPresets = list(0)
    GLTf_cmdRemoveButtonCB(nil nil)
    TB_assert(member(GLT_tb_reuseCmdPath GLTv_pendingDeleteFiles)
      "Remove queues command file")
    TB_assert(isFile(GLT_tb_reuseCmdPath) "Remove keeps command file")

    TB_cmdSavePathField_value = strcat(GLT_tb_envRoot "/temp")
    TB_cmdNameField_value = "foo"
    TB_cmdCommandField_value = "println(2)"
    TB_cmdReminderCheck_value = nil
    TB_cacheDirField_value = "./cache/"
    TB_logFileField_value = strcat(GLT_tb_envRoot "/temp/tb_lifecycle_reuse.log")
    TB_logToFileCheck_value = nil
    TB_logToCIWCheck_value = t
    TB_maxLogLinesField_value = "500"
    GLTf_cmdAddButtonCB(nil nil)
    readResult = GLTi_readFileContent(GLT_tb_reuseCmdPath)
    TB_assert(index(caddr(readResult) "println(2)") "Add rewrites re-added file")
    presets = GLTi_assocGet('cmdPresets GLTv_config)
    TB_assert(equal(length(presets) 1) "re-added preset present")
    TB_assert(not(member(GLT_tb_reuseCmdPath GLTv_pendingDeleteFiles))
      "Add prunes re-referenced pending path")

    ; 重注入陈旧待删项，确保 Submit 也按当前引用保护
    GLTv_pendingDeleteFiles = list(GLT_tb_reuseCmdPath)
    GLTf_submitCB('TB_fakeForm)
    TB_assert(eq(GLTv_pendingDeleteFiles nil) "Submit clears pending queue")
    TB_assert(isFile(GLT_tb_reuseCmdPath) "Submit keeps referenced command file")
    readResult = GLTi_readFileContent(GLT_tb_reuseCmdPath)
    TB_assert(index(caddr(readResult) "println(2)") "Submit preserves new command content")
  )
  when(isFile(GLT_tb_reuseCmdPath) deleteFile(GLT_tb_reuseCmdPath))
  when(isFile(GLT_tb_reuseConfigPath) deleteFile(GLT_tb_reuseConfigPath))
  TB_report("f_window_lifecycle(remove-readd-submit)")
)

TB_winBuiltinEnA = 0
TB_winBuiltinDisA = 0
TB_winBuiltinEnB = 0
procedure(TB_winBuiltinEnableA()
  TB_winBuiltinEnA = TB_winBuiltinEnA + 1
  "GLT_Menu_ext_TB_WIN_A"
)
procedure(TB_winBuiltinDisableA()
  TB_winBuiltinDisA = TB_winBuiltinDisA + 1
  t
)
procedure(TB_winBuiltinEnableB()
  TB_winBuiltinEnB = TB_winBuiltinEnB + 1
  list("GLT_Menu_ext_TB_WIN_B")
)

procedure(TB_test_builtinConfigWindowFlow()
  printf("\n=== Built-in Plugins config window flow ===\n")
  TB_reset()
  TB_reset_lifecycle_flags()
  TB_winBuiltinEnA = 0
  TB_winBuiltinDisA = 0
  TB_winBuiltinEnB = 0
  TB_builtinPluginFieldValues = makeTable("TB_builtinPluginFieldValues" nil)
  GLTv_builtinPlugins = list(
    list(list('key 'winA) list('label "Win A") list('enableFn 'TB_winBuiltinEnableA)
      list('disableFn 'TB_winBuiltinDisableA))
    list(list('key 'winB) list('label "Win B") list('enableFn 'TB_winBuiltinEnableB)
      list('disableFn nil))
  )
  GLTv_builtinActive = nil
  let((config fA fB cfgPath loadResult saved)
    config = append(TB_baseConfig() list(
      list('builtinPlugins list(list('winA t) list('winB nil)))
    ))
    GLTv_bootstrap = list(list('configFilePath "/cfg/test.cfg"))
    GLTv_config = config
    fA = GLTf_builtinPluginFieldSym('winA)
    fB = GLTf_builtinPluginFieldSym('winB)
    GLTf_fillConfigForm()
    TB_assert(GLTf_fieldRead('tabPage_Basic_Config fA) "fill winA t")
    TB_assert(not(GLTf_fieldRead('tabPage_Basic_Config fB)) "fill winB nil")

    GLTf_defaultsCB(nil)
    TB_assert(not(GLTf_fieldRead('tabPage_Basic_Config fA)) "defaults clears winA checkbox")
    TB_assert(not(GLTf_fieldRead('tabPage_Basic_Config fB)) "defaults clears winB checkbox")
    TB_assert(equal(GLTi_assocGet('builtinPlugins GLTv_config)
      list(list('winA t) list('winB nil))) "defaults leaves memory config unchanged")
    TB_assert(eq(GLTv_builtinActive nil) "defaults does not activate plugins")

    ; Cancel rolls back window draft without changing active plugins
    GLTv_configSnapshot = GLTi_deepCopy(GLTv_config)
    GLTf_fieldSet('tabPage_Basic_Config fA nil)
    GLTf_fieldSet('tabPage_Basic_Config fB t)
    GLTf_cancelCB('TB_fakeForm)
    TB_assert(equal(GLTi_assocGet('builtinPlugins GLTv_config)
      list(list('winA t) list('winB nil))) "cancel restores builtin snapshot")
    TB_assert(eq(GLTv_builtinActive nil) "cancel keeps active state")
    TB_assert(equal(TB_winBuiltinEnA 0) "cancel does not call enableFn")

    ; Submit/Apply: enable winA, save builtinPlugins, then switch to winB
    cfgPath = strcat(GLT_tb_envRoot "/temp/tb_lifecycle_builtin.cfg")
    when(isFile(cfgPath) deleteFile(cfgPath))
    GLTv_bootstrap = list(list('configFilePath cfgPath))
    GLTv_config = append(TB_baseConfig() list(
      list('builtinPlugins list(list('winA t) list('winB nil)))
    ))
    GLTv_configSnapshot = GLTi_deepCopy(GLTv_config)
    GLTf_fieldSet('tabPage_Basic_Config fA t)
    GLTf_fieldSet('tabPage_Basic_Config fB nil)
    GLTf_submitCB('TB_fakeForm)
    TB_assert(equal(TB_winBuiltinEnA 1) "Submit enableFn called once")
    TB_assert(equal(GLTv_builtinActive list(list('winA list("GLT_Menu_ext_TB_WIN_A"))))
      "Submit activates winA")
    loadResult = GLTi_loadConfig(cfgPath)
    saved = caddr(loadResult)
    TB_assert(equal(GLTi_assocGet('builtinPlugins saved)
      list(list('winA t) list('winB nil))) "Submit persists builtinPlugins")

    GLTf_fieldSet('tabPage_Basic_Config fA nil)
    GLTf_fieldSet('tabPage_Basic_Config fB t)
    GLTf_submitCB('TB_fakeForm)
    TB_assert(equal(TB_winBuiltinDisA 1) "Apply disableFn called for winA")
    TB_assert(equal(TB_winBuiltinEnB 1) "Apply enableFn called for winB")
    TB_assert(equal(GLTv_builtinActive list(list('winB list("GLT_Menu_ext_TB_WIN_B"))))
      "Apply swaps active builtin")
    TB_assert(eq(assoc('winA GLTv_builtinActive) nil) "no stale active entry")
    when(isFile(cfgPath) deleteFile(cfgPath))
  )
  GLTv_builtinPlugins = nil
  GLTv_builtinActive = nil
  TB_report("f_window_lifecycle(builtin plugins)")
)

procedure(TB_assertReportHeadersNotSortable(headers label expectedColumns)
  TB_assert(equal(length(headers) expectedColumns)
    sprintf(nil "%s header column count" label))
  foreach(h headers
    TB_assert(eq(nth(4 h) nil)
      sprintf(nil "%s column sortable=nil: %L" label car(h)))
  )
)

procedure(TB_test_reportHeadersNotSortable()
  printf("\n=== Core report headers non-sortable ===\n")
  TB_reset()
  GLTv_builtinPlugins = nil
  GLTv_builtinActive = nil
  GLTv_windowForm = nil
  GLTf_createConfigForm()
  TB_assert(neq(GLTv_windowForm nil) "config form created for header inspection")
  TB_assertReportHeadersNotSortable(
    GLTv_windowForm->configTab->tabPage_Skill_Management->sourceDirsReportField->headers
    "sourceDirsReportField" 2)
  TB_assertReportHeadersNotSortable(
    GLTv_windowForm->configTab->tabPage_Skill_Management->skillReportField->headers
    "skillReportField" 4)
  TB_assertReportHeadersNotSortable(
    GLTv_windowForm->configTab->tabPage_CMD_Management->cmdPresetsReportField->headers
    "cmdPresetsReportField" 7)
  GLTv_windowForm = nil
  TB_report("f_window_lifecycle(report headers non-sortable)")
)

procedure(TB_run_window_lifecycle()
  printf("\n########## f_window_lifecycle tests ##########\n")
  TB_test_mergeCmdPresets()
  TB_test_mergeDiskConfig()
  TB_test_pathFieldError()
  TB_test_validateConfigData()
  TB_test_collectAndFillConfigData()
  TB_test_defaultsCB()
  TB_test_badTypeFallback()
  TB_test_submitCB()
  TB_test_submitInvalidPathBlocked()
  TB_test_cancelCB()
  TB_test_cancelPreservesRuntimeState()
  TB_test_removeReaddPreservesFile()
  TB_test_builtinConfigWindowFlow()
  TB_test_reportHeadersNotSortable()
  TB_report("f_window_lifecycle")
)

TB_run_window_lifecycle()
