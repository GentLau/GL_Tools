;; ===================================================================
;; f_basic_config_tb.il - Page1 tests (10 good functions)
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
unless(boundp('GLTi_fileExists)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_file_io.il"))
)

loadi(strcat(GLT_tb_envRoot "/src/frontend/f_widget_wrappers.il"))
load(strcat(GLT_tb_envRoot "/tb/tb_util.il"))

loadi(strcat(GLT_tb_envRoot "/src/frontend/f_basic_config.il"))
unless(boundp('GLTi_writeLog)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_log.il"))
)

GLT_tb_logPath = strcat(GLT_tb_envRoot "/temp/tb_basic_log.txt")

procedure(TB_run_basic_config()
  printf("\n########## f_basic_config tests ##########\n")
  printf("TB_BUILD 2026-06-08 13:58:24\n")

  printf("\n--- configFileViewButton ---\n")
  TB_test_configFileViewButtonCB_exists()
  TB_test_configFileViewButtonCB_missing()

  printf("\n--- cacheDirField ---\n")
  TB_test_cacheDirFieldChangedCB()
  TB_test_cacheDirFieldBlurCB_valid()
  TB_test_cacheDirFieldBlurCB_invalid()

  printf("\n--- cacheDirHintLabel ---\n")
  TB_test_cacheDirHintLabelRefresh_all()

  printf("\n--- logFileField ---\n")
  TB_test_logFileFieldChangedCB()
  TB_test_logFileFieldBlurCB_valid()
  TB_test_logFileFieldBlurCB_invalid()

  printf("\n--- logFileHintLabel ---\n")
  TB_test_logFileHintLabelRefresh_all()

  printf("\n--- logViewButton ---\n")
  TB_test_logViewButtonCB_exists()
  TB_test_logViewButtonCB_missing()

  printf("\n--- maxLogLinesField ---\n")
  TB_test_maxLogLinesFieldChangedCB_filter()
  TB_test_maxLogLinesFieldChangedCB_valid()
  TB_test_maxLogLinesFieldChangedCB_empty()
  ; TB_test_maxLogLinesFieldBlurCB_valid()    ; 源码已废弃
  ; TB_test_maxLogLinesFieldBlurCB_zero()
  ; TB_test_maxLogLinesFieldBlurCB_invalid()
  ; TB_test_maxLogLinesFieldBlurCB_empty()
  printf("\n")
)

;; ===================================================================
;; configFileViewButton
;; ===================================================================

procedure(TB_test_configFileViewButtonCB_exists()
  TB_reset()
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  GLTv_logLineCount = nil
  GLTv_config = list(list('logConfig list(
    list('GLT_debug t) list('logFilePath GLT_tb_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0))))
  GLTv_bootstrap = list(list('configFilePath strcat(GLT_tb_envRoot "/tb/tb_util.il")))
  GLTf_configFileViewButtonCB(nil nil)
  TB_assert(TB_dialogCalled('view) "exists -> view called")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "Config file viewed:") "log: Config file viewed")
  )
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  TB_report("GLTf_configFileViewButtonCB(exists)")
)

procedure(TB_test_configFileViewButtonCB_missing()
  TB_reset()
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  GLTv_logLineCount = nil
  GLTv_config = list(list('logConfig list(
    list('GLT_debug t) list('logFilePath GLT_tb_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0))))
  GLTv_bootstrap = list(list('configFilePath "/__tb_nosuch__/x.cfg"))
  GLTf_configFileViewButtonCB(nil nil)
  TB_assert(TB_dialogCalled('warning) "missing -> warning called")
  TB_assert(GLTi_strStartsWith(TB_lastDialogTitle('warning) "File Not Found") "warning title=File Not Found")
  TB_assert(index(TB_lastDialogMessage('warning) "/__tb_nosuch__/x.cfg") "warning msg含文件路径")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "Config file not found:") "log: Config file not found")
  )
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  TB_report("GLTf_configFileViewButtonCB(missing)")
)

;; ===================================================================
;; cacheDirField
;; ===================================================================

procedure(TB_test_cacheDirFieldChangedCB()
  TB_reset()
  TB_cacheDirField_value = "/test/cache"
  GLTv_config = list(list('cacheDir "/saved/cache"))
  GLTf_cacheDirFieldChangedCB(nil nil TB_cacheDirField_value nil)
  TB_assert(GLTi_strEqual(TB_cacheDirHintLabel_value "Save required") "current != saved -> Save required")
  TB_report("GLTf_cacheDirFieldChangedCB")
)

procedure(TB_test_cacheDirFieldBlurCB_valid()
  TB_reset()
  TB_cacheDirField_value = "/test/cache"
  GLTv_config = list(list('cacheDir "/saved/cache"))
  GLTf_cacheDirFieldBlurCB(nil nil)
  TB_assert(GLTi_strEqual(TB_cacheDirField_value "/test/cache/") "valid -> append trailing slash")
  TB_assert(GLTi_strEqual(TB_cacheDirHintLabel_value "Save required") "hint: Save required")
  TB_report("GLTf_cacheDirFieldBlurCB(valid)")
)

procedure(TB_test_cacheDirFieldBlurCB_invalid()
  TB_reset()
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  GLTv_logLineCount = nil
  GLTv_config = list(
    list('cacheDir "/saved/cache")
    list('logConfig list(
      list('GLT_debug t) list('logFilePath GLT_tb_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0))))
  TB_cacheDirField_value = "bad"
  GLTf_cacheDirFieldBlurCB(nil nil)
  TB_assert(GLTi_strEqual(TB_cacheDirField_value "/saved/cache") "invalid -> fallback to saved")
  TB_assert(GLTi_strEqual(TB_cacheDirHintLabel_value "") "hint: empty after fallback")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "Cache dir invalid, reverted to saved:") "log: Cache dir invalid")
  )
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  TB_report("GLTf_cacheDirFieldBlurCB(invalid)")
)

;; ===================================================================
;; cacheDirHintLabel
;; ===================================================================

procedure(TB_test_cacheDirHintLabelRefresh_all()
  TB_reset()
  GLTf_pathHintRefresh('tabPage_Basic_Config 'cacheDirField 'cacheDirHintLabel "" "/saved" "Invalid path format")
  TB_assert(GLTi_strEqual(TB_cacheDirHintLabel_value "Empty") "empty -> Empty")
  GLTf_pathHintRefresh('tabPage_Basic_Config 'cacheDirField 'cacheDirHintLabel "/same" "/same" "Invalid path format")
  TB_assert(GLTi_strEqual(TB_cacheDirHintLabel_value "") "same valid -> empty")
  GLTf_pathHintRefresh('tabPage_Basic_Config 'cacheDirField 'cacheDirHintLabel "/new" "/old" "Invalid path format")
  TB_assert(GLTi_strEqual(TB_cacheDirHintLabel_value "Save required") "diff valid -> Save required")
  GLTf_pathHintRefresh('tabPage_Basic_Config 'cacheDirField 'cacheDirHintLabel "bad" "/saved" "Invalid path format")
  TB_assert(GLTi_strEqual(TB_cacheDirHintLabel_value "Invalid path format") "bad path -> Invalid")
  TB_report("GLTf_cacheDirHintLabelRefresh(all)")
)

;; ===================================================================
;; logFileField
;; ===================================================================

procedure(TB_test_logFileFieldChangedCB()
  TB_reset()
  TB_logFileField_value = "/test/log"
  GLTv_config = list(list('logConfig list(list('logFilePath "/saved/log"))))
  GLTf_logFileFieldChangedCB(nil nil TB_logFileField_value nil)
  TB_assert(GLTi_strEqual(TB_logFileHintLabel_value "Save required") "current != saved -> Save required")
  TB_report("GLTf_logFileFieldChangedCB")
)

procedure(TB_test_logFileFieldBlurCB_valid()
  TB_reset()
  TB_logFileField_value = "/test/log"
  GLTv_config = list(list('logConfig list(list('logFilePath "/saved/log"))))
  GLTf_logFileFieldBlurCB(nil nil)
  TB_assert(GLTi_strEqual(TB_logFileField_value "/test/log") "valid -> keep")
  TB_assert(GLTi_strEqual(TB_logFileHintLabel_value "Save required") "hint: Save required")
  TB_report("GLTf_logFileFieldBlurCB(valid)")
)

procedure(TB_test_logFileFieldBlurCB_invalid()
  TB_reset()
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  GLTv_logLineCount = nil
  GLTv_config = list(list('logConfig list(
    list('GLT_debug t) list('logFilePath GLT_tb_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0))))
  TB_logFileField_value = "bad"
  GLTf_logFileFieldBlurCB(nil nil)
  TB_assert(GLTi_strEqual(TB_logFileField_value GLT_tb_logPath) "invalid -> fallback to saved")
  TB_assert(GLTi_strEqual(TB_logFileHintLabel_value "") "hint: empty after fallback")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "Log file path invalid, reverted to saved:") "log: Log file path invalid")
  )
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  TB_report("GLTf_logFileFieldBlurCB(invalid)")
)

;; ===================================================================
;; logFileHintLabel
;; ===================================================================

procedure(TB_test_logFileHintLabelRefresh_all()
  TB_reset()
  GLTf_pathHintRefresh('tabPage_Basic_Config 'logFileField 'logFileHintLabel "" "/saved" "Invalid path format")
  TB_assert(GLTi_strEqual(TB_logFileHintLabel_value "Empty") "empty -> Empty")
  GLTf_pathHintRefresh('tabPage_Basic_Config 'logFileField 'logFileHintLabel "/same" "/same" "Invalid path format")
  TB_assert(GLTi_strEqual(TB_logFileHintLabel_value "") "same valid -> empty")
  GLTf_pathHintRefresh('tabPage_Basic_Config 'logFileField 'logFileHintLabel "/new" "/old" "Invalid path format")
  TB_assert(GLTi_strEqual(TB_logFileHintLabel_value "Save required") "diff valid -> Save required")
  GLTf_pathHintRefresh('tabPage_Basic_Config 'logFileField 'logFileHintLabel "bad" "/saved" "Invalid path format")
  TB_assert(GLTi_strEqual(TB_logFileHintLabel_value "Invalid path format") "bad path -> Invalid")
  TB_report("GLTf_logFileHintLabelRefresh(all)")
)

;; ===================================================================
;; logViewButton
;; ===================================================================

procedure(TB_test_logViewButtonCB_exists()
  TB_reset()
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  GLTv_logLineCount = nil
  ;; 先创建日志文件，使 exists 分支命中
  let((p) p = outfile(GLT_tb_logPath "w") when(p close(p)))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug t) list('logFilePath GLT_tb_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0))))
  GLTf_logViewButtonCB(nil nil)
  TB_assert(TB_dialogCalled('view) "exists -> view called")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "Log file viewed:") "log: Log file viewed")
  )
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  TB_report("GLTf_logViewButtonCB(exists)")
)

procedure(TB_test_logViewButtonCB_missing()
  TB_reset()
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  GLTv_logLineCount = nil
  GLTv_config = list(list('logConfig list(
    list('GLT_debug t) list('logFilePath GLT_tb_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0))))
  GLTf_logViewButtonCB(nil nil)
  TB_assert(TB_dialogCalled('warning) "missing -> warning called")
  TB_assert(GLTi_strStartsWith(TB_lastDialogTitle('warning) "File Not Found") "warning title=File Not Found")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "Log file not found:") "log: Log file not found")
  )
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  TB_report("GLTf_logViewButtonCB(missing)")
)

;; ===================================================================
;; maxLogLinesField
;; ===================================================================

procedure(TB_test_maxLogLinesFieldChangedCB_filter()
  TB_reset()
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  GLTv_logLineCount = nil
  GLTv_config = list(list('logConfig list(
    list('GLT_debug t) list('logFilePath GLT_tb_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0))))
  let((result)
    result = GLTf_maxLogLinesFieldChangedCB(nil nil "12a3" nil)
    TB_assert(eq(result nil) "non-digits rejected (returns nil)")
  )
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "Invalid maxLogLines input rejected: 12a3") "log: Invalid maxLogLines input rejected")
  )
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  TB_report("GLTf_maxLogLinesFieldChangedCB(filter)")
)

procedure(TB_test_maxLogLinesFieldChangedCB_valid()
  TB_reset()
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  GLTv_logLineCount = nil
  GLTv_config = list(list('logConfig list(
    list('GLT_debug t) list('logFilePath GLT_tb_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0))))
  let((result)
    result = GLTf_maxLogLinesFieldChangedCB(nil nil "500" nil)
    TB_assert(eq(result t) "all digits accepted (returns t)")
  )
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_logPath)
    logContent = caddr(logResult)
    TB_assert(not(index(logContent "Invalid maxLogLines")) "log: no warn for valid input")
  )
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  TB_report("GLTf_maxLogLinesFieldChangedCB(valid)")
)

procedure(TB_test_maxLogLinesFieldChangedCB_empty()
  TB_reset()
  GLTv_bootstrap = list(list('defaults list(list('logConfig list(list('maxLogLines 500))))))
  let((result)
    result = GLTf_maxLogLinesFieldChangedCB(nil nil "" nil)
    TB_assert(eq(result 500) "empty -> returns default maxLogLines")
  )
  TB_report("GLTf_maxLogLinesFieldChangedCB(empty)")
)

; ;; maxLogLinesFieldBlurCB 已在源码中废弃（规避 modify→blur bug），测试移除
; procedure(TB_test_maxLogLinesFieldBlurCB_valid()
;   TB_reset()
;   TB_maxLogLinesField_value = "50"
;   GLTv_bootstrap = list(list('defaults list(list('logConfig list(list('maxLogLines 500))))))
;   errset(GLTf_maxLogLinesFieldBlurCB() nil)
;   TB_assert(GLTi_strEqual(TB_maxLogLinesField_value "50") "valid -> keep")
;   TB_report("GLTf_maxLogLinesFieldBlurCB(valid)")
; )
;
; procedure(TB_test_maxLogLinesFieldBlurCB_zero()
;   TB_reset()
;   TB_maxLogLinesField_value = "0"
;   GLTv_bootstrap = list(list('defaults list(list('logConfig list(list('maxLogLines 500))))))
;   errset(GLTf_maxLogLinesFieldBlurCB() nil)
;   TB_assert(GLTi_strEqual(TB_maxLogLinesField_value "0") "zero -> valid, keep")
;   TB_report("GLTf_maxLogLinesFieldBlurCB(zero)")
; )
;
; procedure(TB_test_maxLogLinesFieldBlurCB_invalid()
;   TB_reset()
;   TB_maxLogLinesField_value = "abc"
;   GLTv_bootstrap = list(list('defaults list(list('logConfig list(list('maxLogLines 500))))))
;   errset(GLTf_maxLogLinesFieldBlurCB() nil)
;   TB_assert(GLTi_strEqual(TB_maxLogLinesField_value "500") "invalid -> defaults")
;   TB_report("GLTf_maxLogLinesFieldBlurCB(invalid)")
; )
;
; procedure(TB_test_maxLogLinesFieldBlurCB_empty()
;   TB_reset()
;   TB_maxLogLinesField_value = ""
;   GLTv_bootstrap = list(list('defaults list(list('logConfig list(list('maxLogLines 500))))))
;   errset(GLTf_maxLogLinesFieldBlurCB() nil)
;   TB_assert(GLTi_strEqual(TB_maxLogLinesField_value "500") "empty -> defaults")
;   TB_report("GLTf_maxLogLinesFieldBlurCB(empty)")
; )

TB_run_basic_config()
