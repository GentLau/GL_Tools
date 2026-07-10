;; ===================================================================
;; f_skill_management_tb.il — Page2 全业务场景测试
;; 覆盖 21 个 active 函数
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

loadi(strcat(GLT_tb_envRoot "/src/frontend/f_globals.il"))
loadi(strcat(GLT_tb_envRoot "/src/frontend/f_widget_wrappers.il"))
load(strcat(GLT_tb_envRoot "/tb/tb_util.il"))
loadi(strcat(GLT_tb_envRoot "/src/frontend/f_skill_management.il"))
unless(boundp('GLTi_writeLog)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_log.il"))
)
unless(boundp('GLTi_readFileContent)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_file_io.il"))
)

GLT_tb_logPath = strcat(GLT_tb_envRoot "/temp/tb_skill_log.txt")

;; ===================================================================
;; Backend mock — 匹配真实函数签n名和返回格式
;; ===================================================================

procedure(GLTi_scanSkillScripts(sourceDirs existingScripts selfPath)
  if(boundp('TB_scanResult) && TB_scanResult then
    TB_scanResult
  else
    list(nil "scan not configured" nil)
  )
)

; info 格式与真实 GLTi_loadScripts 一致: list("" failures)
procedure(GLTi_loadScripts(scripts forceReload)
  if(boundp('TB_loadResult) && TB_loadResult then
    TB_loadResult
  else
    list(nil "load not configured" nil)
  )
)

;; ===================================================================
;; 入口
;; ===================================================================

procedure(TB_run_skill_management()
  printf("\n########## f_skill_management tests ##########\n")
  printf("TB_BUILD 2026-06-12 00:00:00\n")

  printf("\n--- 优 functions ---\n")
  TB_test_skillSourceDirExists()
  TB_test_skillScriptPathExists()
  TB_test_skillGetStatus()
  TB_test_skillUpdateListItem()
  TB_test_registerLoadedPaths()
  TB_test_registerLoadedPaths_duplicateGuard()
  TB_test_rebuildSkillScriptStatusFromLoadedPaths()

  printf("\n--- addSourceButton ---\n")
  TB_test_addSourceButtonCB_valid()
  TB_test_addSourceButtonCB_empty()
  TB_test_addSourceButtonCB_duplicate()
  TB_test_addSourceButtonCB_invalid()

  printf("\n--- removeSourceButton ---\n")
  TB_test_removeSourceButtonCB_selected()
  TB_test_removeSourceButtonCB_multiSelected()
  TB_test_removeSourceButtonCB_none()
  TB_test_removeSourceButtonCB_sorted()

  printf("\n--- sourceDirsReportField ---\n")
  TB_test_sourceDirsReportFieldSelectionCB_selected()
  TB_test_sourceDirsReportFieldSelectionCB_none()
  TB_test_sourceDirsReportFieldDoubleClickCB_toggle()
  TB_test_sourceDirsReportFieldDoubleClickCB_none()
  TB_test_sourceDirsReportFieldDoubleClickCB_outOfRange()
  TB_test_sourceDirsReportFieldDoubleClickCB_sorted()
  TB_test_sourceDirsReportFieldRefresh()
  TB_test_sourceDirsReportFieldRefresh_empty()

  printf("\n--- scanButton ---\n")
  TB_test_scanButtonCB_new()
  TB_test_scanButtonCB_noNew()
  TB_test_scanButtonCB_noSkip()
  TB_test_scanButtonCB_fail()

  printf("\n--- skillStatusLabel ---\n")
  TB_test_skillStatusLabelRefresh()
  TB_test_skillStatusLabelRefresh_nil()

  printf("\n--- addScriptButton ---\n")
  TB_test_addScriptButtonCB_valid()
  TB_test_addScriptButtonCB_empty()
  TB_test_addScriptButtonCB_duplicate()
  TB_test_addScriptButtonCB_invalid()

  printf("\n--- removeScriptButton ---\n")
  TB_test_removeScriptButtonCB_selected()
  TB_test_removeScriptButtonCB_multiSelected()
  TB_test_removeScriptButtonCB_none()
  TB_test_removeScriptButtonCB_sorted()

  printf("\n--- skillApplyButton / reloadAllButton ---\n")
  TB_test_skillApplyButtonCB_allSuccess()
  TB_test_skillApplyButtonCB_withFailures()
  TB_test_skillApplyButtonCB_emptyScripts()
  TB_test_skillApplyButtonCB_loadFail()
  TB_test_reloadAllButtonCB_allSuccess()
  TB_test_reloadAllButtonCB_withFailures()
  TB_test_reloadAllButtonCB_emptyScripts()
  TB_test_reloadAllButtonCB_loadFail()

  printf("\n--- skillShowLoadResult ---\n")
  TB_test_skillShowLoadResult()

  printf("\n--- skillReportField ---\n")
  TB_test_skillReportFieldSelectionCB_selected()
  TB_test_skillReportFieldSelectionCB_none()
  TB_test_skillReportFieldDoubleClickCB_toggle()
  TB_test_skillReportFieldDoubleClickCB_none()
  TB_test_skillReportFieldDoubleClickCB_outOfRange()
  TB_test_skillReportFieldDoubleClickCB_sorted()
  TB_test_skillReportFieldRefresh()
  TB_test_skillReportFieldRefresh_empty()
  printf("\n")
)

;; ===================================================================
;; 优 functions
;; ===================================================================

procedure(TB_test_skillSourceDirExists()
  TB_reset()
  GLTv_config = list(list('skillSourceDirs list(list("/a" t) list("/b" nil))))
  TB_assert(GLTf_skillSourceDirExists("/a") "finds existing")
  TB_assert(not(GLTf_skillSourceDirExists("/c")) "missing -> nil")
  GLTv_config = list(list('skillSourceDirs list()))
  TB_assert(not(GLTf_skillSourceDirExists("/a")) "empty list -> nil")
  TB_report("GLTf_skillSourceDirExists")
)

procedure(TB_test_skillScriptPathExists()
  TB_reset()
  let((scripts)
    scripts = list(list(t "a.il" "unloaded" "/a.il") list(nil "b.il" "loaded" "/b.il"))
    TB_assert(GLTf_skillScriptPathExists("/a.il" scripts) "finds existing")
    TB_assert(not(GLTf_skillScriptPathExists("/c.il" scripts)) "missing -> nil")
    TB_assert(not(GLTf_skillScriptPathExists("/a.il" list())) "empty list -> nil")
  )
  TB_report("GLTf_skillScriptPathExists")
)

procedure(TB_test_skillGetStatus()
  TB_reset()
  GLTv_registry = GLTi_assocSet('loadedPaths list("/a.il" "/b.il") GLTv_registry)
  TB_assert(GLTi_strEqual(GLTf_skillGetStatus(list(t "a.il" "unloaded" "/a.il")) "loaded") "loaded")
  TB_assert(GLTi_strEqual(GLTf_skillGetStatus(list(t "c.il" "unloaded" "/c.il")) "unloaded") "unloaded")
  TB_report("GLTf_skillGetStatus")
)

procedure(TB_test_skillUpdateListItem()
  TB_reset()
  let((r)
    r = GLTf_skillUpdateListItem(list("a" "b" "c" "d") 1 "X")
    TB_assert(eq(length(r) 4) "length preserved")
    TB_assert(GLTi_strEqual(cadr(r) "X") "middle replaced")
    r = GLTf_skillUpdateListItem(list("a" "b") 0 "Z")
    TB_assert(GLTi_strEqual(car(r) "Z") "first replaced")
    r = GLTf_skillUpdateListItem(list("a" "b") 1 "Y")
    TB_assert(GLTi_strEqual(cadr(r) "Y") "last replaced")
  )
  TB_report("GLTf_skillUpdateListItem")
)

procedure(TB_test_registerLoadedPaths()
  TB_reset()
  GLTv_registry = GLTi_assocSet('loadedPaths list("/old.il") GLTv_registry)
  GLTv_config = list(list('skillScripts list(
    list(t "a.il" "loaded" "/a.il")
    list(t "b.il" "unloaded" "/b.il")
    list(nil "c.il" "loaded" "/c.il"))))
  GLTf_registerLoadedPaths()
  TB_assert(member("/a.il" GLTi_assocGet('loadedPaths GLTv_registry)) "loaded -> added")
  TB_assert(not(member("/b.il" GLTi_assocGet('loadedPaths GLTv_registry))) "unloaded -> not added")
  TB_assert(member("/c.il" GLTi_assocGet('loadedPaths GLTv_registry)) "disabled but loaded -> added")
  TB_assert(member("/old.il" GLTi_assocGet('loadedPaths GLTv_registry)) "old preserved")
  TB_report("GLTf_registerLoadedPaths")
)

procedure(TB_test_registerLoadedPaths_duplicateGuard()
  TB_reset()
  GLTv_registry = GLTi_assocSet('loadedPaths list("/a.il") GLTv_registry)
  GLTv_config = list(list('skillScripts list(list(t "a.il" "loaded" "/a.il"))))
  GLTf_registerLoadedPaths()
  TB_assert(eq(length(GLTi_assocGet('loadedPaths GLTv_registry)) 1) "already in loadedPaths -> not re-added")
  TB_report("GLTf_registerLoadedPaths(duplicateGuard)")
)

procedure(TB_test_rebuildSkillScriptStatusFromLoadedPaths()
  TB_reset()
  GLTv_registry = GLTi_assocSet('loadedPaths list("/a.il" "/c.il") GLTv_registry)
  GLTv_config = list(list('skillScripts list(
    list(t "a.il" "unloaded" "/a.il")
    list(nil "b.il" "loaded" "/b.il")
    list(t "c.il" "unloaded" "/c.il"))))
  GLTf_rebuildSkillScriptStatusFromLoadedPaths()
  let((s)
    s = GLTi_assocGet('skillScripts GLTv_config)
    TB_assert(GLTi_strEqual(nth(2 car(s)) "loaded") "path in loadedPaths -> loaded")
    TB_assert(GLTi_strEqual(nth(2 cadr(s)) "unloaded") "path not in -> unloaded")
    TB_assert(GLTi_strEqual(nth(2 caddr(s)) "loaded") "path in loadedPaths -> loaded")
  )
  TB_report("GLTf_rebuildSkillScriptStatusFromLoadedPaths")
)

;; ===================================================================
;; addSourceButton
;; ===================================================================

procedure(TB_test_addSourceButtonCB_valid()
  TB_reset()
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  GLTv_logLineCount = nil
  TB_sourceDirInputField_value = "/test/dir"
  GLTv_config = list(list('skillSourceDirs list()) list('logConfig list(
    list('logFilePath GLT_tb_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0) list('GLT_debug t))))
  GLTf_addSourceButtonCB(nil nil)
  let((dirs)
    dirs = GLTi_assocGet('skillSourceDirs GLTv_config)
    TB_assert(eq(length(dirs) 1) "one dir added")
    TB_assert(GLTi_strEqual(car(car(dirs)) "/test/dir/") "trailing slash added")
    TB_assert(cadr(car(dirs)) "enabled=t by default")
  )
  TB_assert(GLTi_strEqual(TB_sourceDirInputField_value "") "input cleared")
  TB_assert(not(TB_removeSourceButton_enabled) "refresh disables remove")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "Source dir added: /test/dir/") "log: Source dir added")
  )
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  TB_report("GLTf_addSourceButtonCB(valid)")
)

procedure(TB_test_addSourceButtonCB_empty()
  TB_reset()
  TB_sourceDirInputField_value = ""
  GLTv_config = list(list('skillSourceDirs list()))
  GLTf_addSourceButtonCB(nil nil)
  TB_assert(TB_dialogCalled('warning) "empty -> warning")
  TB_assert(GLTi_strEqual(TB_lastDialogTitle('warning) "Empty") "warning title=Empty")
  TB_assert(GLTi_strEqual(TB_lastDialogMessage('warning) "Source directory path is empty.") "warning msg=empty提示")
  TB_assert(eq(length(GLTi_assocGet('skillSourceDirs GLTv_config)) 0) "count unchanged")
  TB_assert(GLTi_strEqual(TB_sourceDirInputField_value "") "input not cleared")
  TB_report("GLTf_addSourceButtonCB(empty)")
)

procedure(TB_test_addSourceButtonCB_duplicate()
  TB_reset()
  TB_sourceDirInputField_value = "/test/dir"
  GLTv_config = list(list('skillSourceDirs list(list("/test/dir/" t))))
  GLTf_addSourceButtonCB(nil nil)
  TB_assert(TB_dialogCalled('warning) "duplicate -> warning")
  TB_assert(GLTi_strEqual(TB_lastDialogTitle('warning) "Duplicate") "warning title=Duplicate")
  TB_assert(GLTi_strEqual(TB_lastDialogMessage('warning) "Source directory already exists.") "warning msg=duplicate提示")
  TB_assert(eq(length(GLTi_assocGet('skillSourceDirs GLTv_config)) 1) "count unchanged")
  TB_assert(GLTi_strEqual(TB_sourceDirInputField_value "/test/dir") "input not cleared")
  TB_report("GLTf_addSourceButtonCB(duplicate)")
)

procedure(TB_test_addSourceButtonCB_invalid()
  TB_reset()
  TB_sourceDirInputField_value = "../bad"
  GLTv_config = list(list('skillSourceDirs list()))
  GLTf_addSourceButtonCB(nil nil)
  TB_assert(TB_dialogCalled('warning) "invalid -> warning")
  TB_assert(GLTi_strEqual(TB_lastDialogTitle('warning) "Invalid Path") "warning title=Invalid Path")
  TB_assert(GLTi_strEqual(TB_lastDialogMessage('warning) "Invalid directory path format.") "warning msg=invalid提示")
  TB_assert(eq(length(GLTi_assocGet('skillSourceDirs GLTv_config)) 0) "count unchanged")
  TB_assert(GLTi_strEqual(TB_sourceDirInputField_value "../bad") "input not cleared")
  TB_report("GLTf_addSourceButtonCB(invalid)")
)

;; ===================================================================
;; removeSourceButton
;; ===================================================================

procedure(TB_test_removeSourceButtonCB_selected()
  TB_reset()
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  GLTv_logLineCount = nil
  TB_selected_sourceDirs = list(0)
  GLTv_config = list(list('skillSourceDirs list(list("/a" t) list("/b" t))) list('logConfig list(
    list('logFilePath GLT_tb_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0) list('GLT_debug t))))
  GLTf_removeSourceButtonCB(nil nil)
  let((dirs) dirs = GLTi_assocGet('skillSourceDirs GLTv_config)
    TB_assert(eq(length(dirs) 1) "one removed")
    TB_assert(GLTi_strEqual(car(car(dirs)) "/b") "remaining dir")
  )
  TB_assert(not(TB_removeSourceButton_enabled) "refresh disables remove")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "Source dirs removed: 1") "log: Source dirs removed: 1")
  )
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  TB_report("GLTf_removeSourceButtonCB(selected)")
)

procedure(TB_test_removeSourceButtonCB_multiSelected()
  TB_reset()
  TB_selected_sourceDirs = list(0 1)
  GLTv_config = list(list('skillSourceDirs list(list("/a" t) list("/b" t) list("/c" t))))
  GLTf_removeSourceButtonCB(nil nil)
  TB_assert(eq(length(GLTi_assocGet('skillSourceDirs GLTv_config)) 1) "two removed, one left")
  TB_assert(not(TB_removeSourceButton_enabled) "refresh disables remove")
  TB_report("GLTf_removeSourceButtonCB(multi-selected)")
)

procedure(TB_test_removeSourceButtonCB_none()
  TB_reset()
  TB_selected_sourceDirs = nil
  GLTv_config = list(list('skillSourceDirs list(list("/a" t))))
  GLTf_removeSourceButtonCB(nil nil)
  TB_assert(eq(length(GLTi_assocGet('skillSourceDirs GLTv_config)) 1) "none -> unchanged")
  TB_report("GLTf_removeSourceButtonCB(none)")
)

;; ===================================================================
;; sourceDirsReportField
;; ===================================================================

procedure(TB_test_sourceDirsReportFieldSelectionCB_selected()
  TB_reset()
  TB_selected_sourceDirs = list(0)
  GLTf_sourceDirsReportFieldSelectionCB(nil nil)
  TB_assert(TB_removeSourceButton_enabled "selected -> enable remove")
  TB_report("GLTf_sourceDirsReportFieldSelectionCB(selected)")
)

procedure(TB_test_sourceDirsReportFieldSelectionCB_none()
  TB_reset()
  TB_selected_sourceDirs = nil
  GLTf_sourceDirsReportFieldSelectionCB(nil nil)
  TB_assert(not(TB_removeSourceButton_enabled) "none -> disable remove")
  TB_report("GLTf_sourceDirsReportFieldSelectionCB(none)")
)

procedure(TB_test_sourceDirsReportFieldDoubleClickCB_toggle()
  TB_reset()
  TB_selected_sourceDirs = list(0)
  GLTv_config = list(list('skillSourceDirs list(list("/a" t))))
  GLTf_sourceDirsReportFieldDoubleClickCB(nil car(TB_selected_sourceDirs))
  TB_assert(not(cadr(car(GLTi_assocGet('skillSourceDirs GLTv_config)))) "t -> nil")
  TB_report("GLTf_sourceDirsReportFieldDoubleClickCB(toggle)")
)

procedure(TB_test_sourceDirsReportFieldDoubleClickCB_none()
  TB_reset()
  TB_selected_sourceDirs = nil
  GLTv_config = list(list('skillSourceDirs list(list("/a" t))))
  GLTf_sourceDirsReportFieldDoubleClickCB(nil 0)
  TB_assert(not(cadr(car(GLTi_assocGet('skillSourceDirs GLTv_config)))) "double-click toggled")
  TB_assert(t "no crash on valid itemIndex")
  TB_report("GLTf_sourceDirsReportFieldDoubleClickCB(none)")
)

procedure(TB_test_sourceDirsReportFieldDoubleClickCB_outOfRange()
  TB_reset()
  TB_selected_sourceDirs = list(99)
  GLTv_config = list(list('skillSourceDirs list(list("/a" t))))
  GLTf_sourceDirsReportFieldDoubleClickCB(nil car(TB_selected_sourceDirs))
  TB_assert(cadr(car(GLTi_assocGet('skillSourceDirs GLTv_config))) "entry nil -> unchanged")
  TB_report("GLTf_sourceDirsReportFieldDoubleClickCB(outOfRange)")
)

procedure(TB_test_sourceDirsReportFieldRefresh()
  TB_reset()
  GLTv_config = list(list('skillSourceDirs list(list("/a" t) list("/b" nil))))
  GLTf_sourceDirsReportFieldRefresh()
  TB_assert(eq(length(TB_sourceDirsReportField_choices) 2) "two rows")
  TB_assert(not(TB_removeSourceButton_enabled) "refresh disables remove")
  TB_report("GLTf_sourceDirsReportFieldRefresh")
)

procedure(TB_test_sourceDirsReportFieldRefresh_empty()
  TB_reset()
  GLTv_config = list(list('skillSourceDirs list()))
  GLTf_sourceDirsReportFieldRefresh()
  TB_assert(eq(TB_sourceDirsReportField_choices nil) "empty -> nil")
  TB_report("GLTf_sourceDirsReportFieldRefresh(empty)")
)

;; ===================================================================
;; scanButton
;; ===================================================================

procedure(TB_test_scanButtonCB_new()
  TB_reset()
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  GLTv_logLineCount = nil
  GLTv_config = list(
    list('skillSourceDirs list(list("/test" t))) list('skillScripts list())
    list('logConfig list(
      list('logFilePath GLT_tb_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0) list('GLT_debug t))))
  GLTv_bootstrap = list(list('loaderFilePath "/self.il"))
  TB_scanResult = list(t
    list(list('hint "Scanned 2, Added 1, Skipped 1") list('scannedCount 2) list('addedCount 1)
         list('skippedCount 1) list('skippedInfo list(list("old.il" "already loaded"))))
    list(list(t "new.il" "unloaded" "/test/new.il")))
  GLTf_scanButtonCB(nil nil)
  TB_assert(eq(length(GLTi_assocGet('skillScripts GLTv_config)) 1) "new script added")
  TB_assert(TB_dialogCalled('info) "skipped > 0 -> dialog")
  TB_assert(GLTi_strEqual(TB_skillStatusLabel_value "Scanned 2, Added 1, Skipped 1") "statusLabel shows hint")
  TB_assert(eq(length(TB_skillReportField_choices) 1) "reportField has 1 entry")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "Scan: scanned 2, added 1, skipped 1") "log: Scan")
  )
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  TB_report("GLTf_scanButtonCB(new)")
)

procedure(TB_test_scanButtonCB_noNew()
  TB_reset()
  GLTv_config = list(list('skillSourceDirs list(list("/test" t))) list('skillScripts list(list(t "old.il" "unloaded" "/test/old.il"))))
  GLTv_bootstrap = list(list('loaderFilePath "/self.il"))
  TB_scanResult = list(t
    list(list('hint "Scanned 1, Added 0, Skipped 1") list('scannedCount 1) list('addedCount 0)
         list('skippedCount 1) list('skippedInfo list(list("old.il" "already loaded"))))
    nil)
  GLTf_scanButtonCB(nil nil)
  TB_assert(eq(length(GLTi_assocGet('skillScripts GLTv_config)) 1) "no new -> unchanged")
  TB_assert(TB_dialogCalled('info) "skipped > 0 -> dialog")
  TB_assert(GLTi_strEqual(TB_skillStatusLabel_value "Scanned 1, Added 0, Skipped 1") "statusLabel shows hint")
  TB_assert(eq(length(TB_skillReportField_choices) 1) "reportField has existing entry")
  TB_report("GLTf_scanButtonCB(noNew)")
)

procedure(TB_test_scanButtonCB_noSkip()
  TB_reset()
  GLTv_config = list(list('skillSourceDirs list(list("/test" t))) list('skillScripts list()))
  GLTv_bootstrap = list(list('loaderFilePath "/self.il"))
  TB_scanResult = list(t
    list(list('hint "Scanned 2, Added 2, Skipped 0") list('scannedCount 2) list('addedCount 2)
         list('skippedCount 0) list('skippedInfo nil))
    list(list(t "a.il" "unloaded" "/test/a.il") list(t "b.il" "unloaded" "/test/b.il")))
  GLTf_scanButtonCB(nil nil)
  TB_assert(eq(length(GLTi_assocGet('skillScripts GLTv_config)) 2) "two new scripts added")
  TB_assert(not(TB_dialogCalled('info)) "skipped=0 -> no dialog")
  TB_assert(GLTi_strEqual(TB_skillStatusLabel_value "Scanned 2, Added 2, Skipped 0") "statusLabel shows hint")
  TB_assert(eq(length(TB_skillReportField_choices) 2) "reportField has 2 entries")
  TB_report("GLTf_scanButtonCB(noSkip)")
)

procedure(TB_test_scanButtonCB_fail()
  TB_reset()
  GLTv_config = list(
    list('skillSourceDirs list(list("/test" t)))
    list('skillScripts list())
    list('logConfig list(
      list('logFilePath GLT_tb_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0) list('GLT_debug t))))
  GLTv_bootstrap = list(list('loaderFilePath "/self.il"))
  TB_scanResult = list(nil "scan error" nil)
  GLTf_scanButtonCB(nil nil)
  TB_assert(t "scan fail -> no crash")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "Scan failed: scan error") "log: Scan failed")
  )
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  TB_report("GLTf_scanButtonCB(fail)")
)

;; ===================================================================
;; skillStatusLabel
;; ===================================================================

procedure(TB_test_skillStatusLabelRefresh()
  TB_reset()
  GLTv_config = list(list('skillScripts list(list(t "a.il" "unloaded" "/a.il") list(t "b.il" "loaded" "/b.il"))))
  GLTf_skillStatusLabelRefresh(list(
    list('hint "Scanned 3, Added 1, Skipped 0") list('scannedCount 3) list('addedCount 1)
    list('skippedCount 0) list('skippedInfo nil)))
  TB_assert(GLTi_strEqual(TB_skillStatusLabel_value "Scanned 3, Added 1, Skipped 0") "shows scan stats")
  TB_report("GLTf_skillStatusLabelRefresh")
)

procedure(TB_test_skillStatusLabelRefresh_nil()
  TB_reset()
  GLTf_skillStatusLabelRefresh(nil)
  TB_assert(eq(TB_skillStatusLabel_value nil) "nil info -> nil label")
  TB_report("GLTf_skillStatusLabelRefresh(nil)")
)


;; ===================================================================
;; addScriptButton
;; ===================================================================

procedure(TB_test_addScriptButtonCB_valid()
  TB_reset()
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  GLTv_logLineCount = nil
  TB_scriptPathField_value = "/test/script.il"
  GLTv_config = list(list('skillScripts list()) list('logConfig list(
    list('logFilePath GLT_tb_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0) list('GLT_debug t))))
  GLTf_addScriptButtonCB(nil nil)
  let((scripts)
    scripts = GLTi_assocGet('skillScripts GLTv_config)
    TB_assert(eq(length(scripts) 1) "one script added")
    TB_assert(GLTi_strEqual(nth(3 car(scripts)) "/test/script.il") "path correct")
    TB_assert(GLTi_strEqual(nth(1 car(scripts)) "script.il") "name extracted")
    TB_assert(GLTi_strEqual(nth(2 car(scripts)) "unloaded") "status = unloaded")
  )
  TB_assert(GLTi_strEqual(TB_scriptPathField_value "") "input cleared")
  TB_assert(not(TB_removeScriptButton_enabled) "refresh disables remove")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "Script added: /test/script.il") "log: Script added")
  )
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  TB_report("GLTf_addScriptButtonCB(valid)")
)

procedure(TB_test_addScriptButtonCB_empty()
  TB_reset()
  TB_scriptPathField_value = ""
  GLTv_config = list(list('skillScripts list()))
  GLTf_addScriptButtonCB(nil nil)
  TB_assert(TB_dialogCalled('warning) "empty -> warning")
  TB_assert(GLTi_strEqual(TB_lastDialogTitle('warning) "Invalid Path") "warning title=Invalid Path")
  TB_assert(GLTi_strEqual(TB_lastDialogMessage('warning) "Invalid file path format.") "warning msg=invalid提示")
  TB_assert(eq(length(GLTi_assocGet('skillScripts GLTv_config)) 0) "count unchanged")
  TB_assert(GLTi_strEqual(TB_scriptPathField_value "") "input not cleared")
  TB_report("GLTf_addScriptButtonCB(empty)")
)

procedure(TB_test_addScriptButtonCB_duplicate()
  TB_reset()
  TB_scriptPathField_value = "/test/script.il"
  GLTv_config = list(list('skillScripts list(list(t "script.il" "unloaded" "/test/script.il"))))
  GLTf_addScriptButtonCB(nil nil)
  TB_assert(TB_dialogCalled('warning) "duplicate -> warning")
  TB_assert(GLTi_strEqual(TB_lastDialogTitle('warning) "Duplicate") "warning title=Duplicate")
  TB_assert(GLTi_strEqual(TB_lastDialogMessage('warning) "Script path already exists.") "warning msg=duplicate提示")
  TB_assert(eq(length(GLTi_assocGet('skillScripts GLTv_config)) 1) "count unchanged")
  TB_assert(GLTi_strEqual(TB_scriptPathField_value "/test/script.il") "input not cleared")
  TB_report("GLTf_addScriptButtonCB(duplicate)")
)

procedure(TB_test_addScriptButtonCB_invalid()
  TB_reset()
  TB_scriptPathField_value = "../bad"
  GLTv_config = list(list('skillScripts list()))
  GLTf_addScriptButtonCB(nil nil)
  TB_assert(TB_dialogCalled('warning) "invalid -> warning")
  TB_assert(GLTi_strEqual(TB_lastDialogTitle('warning) "Invalid Path") "warning title=Invalid Path")
  TB_assert(GLTi_strEqual(TB_lastDialogMessage('warning) "Invalid file path format.") "warning msg=invalid提示")
  TB_assert(eq(length(GLTi_assocGet('skillScripts GLTv_config)) 0) "count unchanged")
  TB_assert(GLTi_strEqual(TB_scriptPathField_value "../bad") "input not cleared")
  TB_report("GLTf_addScriptButtonCB(invalid)")
)

;; ===================================================================
;; removeScriptButton
;; ===================================================================

procedure(TB_test_removeScriptButtonCB_selected()
  TB_reset()
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  GLTv_logLineCount = nil
  TB_selected_skills = list(0)
  GLTv_config = list(list('skillScripts list(list(t "a.il" "unloaded" "/a.il") list(t "b.il" "unloaded" "/b.il"))) list('logConfig list(
    list('logFilePath GLT_tb_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0) list('GLT_debug t))))
  GLTf_removeScriptButtonCB(nil nil)
  TB_assert(eq(length(GLTi_assocGet('skillScripts GLTv_config)) 1) "selected -> removed")
  TB_assert(not(TB_removeScriptButton_enabled) "refresh disables remove")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "Scripts removed: 1") "log: Scripts removed: 1")
  )
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  TB_report("GLTf_removeScriptButtonCB(selected)")
)

procedure(TB_test_removeScriptButtonCB_none()
  TB_reset()
  TB_selected_skills = nil
  GLTv_config = list(list('skillScripts list(list(t "a.il" "unloaded" "/a.il"))))
  GLTf_removeScriptButtonCB(nil nil)
  TB_assert(eq(length(GLTi_assocGet('skillScripts GLTv_config)) 1) "none -> unchanged")
  TB_report("GLTf_removeScriptButtonCB(none)")
)

procedure(TB_test_removeScriptButtonCB_multiSelected()
  TB_reset()
  TB_selected_skills = list(0 1)
  GLTv_config = list(list('skillScripts list(list(t "a.il" "unloaded" "/a.il") list(t "b.il" "unloaded" "/b.il") list(t "c.il" "unloaded" "/c.il"))))
  GLTf_removeScriptButtonCB(nil nil)
  TB_assert(eq(length(GLTi_assocGet('skillScripts GLTv_config)) 1) "two removed, one left")
  TB_assert(not(TB_removeScriptButton_enabled) "refresh disables remove")
  TB_report("GLTf_removeScriptButtonCB(multi-selected)")
)

;; ===================================================================
;; skillApplyButton / reloadAllButton
;; GLTi_loadScripts mock 返回格式与真实函数一致:
;;   list(t list("" failures) updatedList)
;; 无失败时 info=("" nil), 有失败时 info=("" ((path reason) ...))
;; ===================================================================

procedure(TB_test_skillApplyButtonCB_allSuccess()
  TB_reset()
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  GLTv_logLineCount = nil
  GLTv_config = list(
    list('skillScripts list(list(t "a.il" "unloaded" "/a.il") list(t "b.ils" "unloaded" "/b.ils")))
    list('logConfig list(
      list('logFilePath GLT_tb_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0) list('GLT_debug t))))
  GLTv_registry = GLTi_assocSet('loadedPaths nil GLTv_registry)
  TB_loadResult = list(t list("" nil) list(list(t "a.il" "loaded" "/a.il") list(t "b.ils" "loaded" "/b.ils")))
  GLTf_skillApplyButtonCB(nil nil)
  TB_assert(eq(length(GLTi_assocGet('skillScripts GLTv_config)) 2) "scripts preserved")
  TB_assert(not(TB_dialogCalled('info)) "no failures -> no dialog")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "Apply: 2 scripts, 0 failed") "log: Apply")
  )
  TB_assert(member("/a.il" GLTi_assocGet('loadedPaths GLTv_registry)) "loadedPaths contains /a.il")
  TB_assert(member("/b.ils" GLTi_assocGet('loadedPaths GLTv_registry)) "loadedPaths contains /b.ils")
  let((scripts)
    scripts = GLTi_assocGet('skillScripts GLTv_config)
    TB_assert(GLTi_strEqual(nth(2 car(scripts)) "loaded") "/a.il status = loaded")
    TB_assert(GLTi_strEqual(nth(2 cadr(scripts)) "loaded") "/b.ils status = loaded")
  )
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  TB_report("GLTf_skillApplyButtonCB(allSuccess)")
)

procedure(TB_test_skillApplyButtonCB_withFailures()
  TB_reset()
  GLTv_config = list(list('skillScripts list(
    list(t "a.il" "unloaded" "/a.il") list(t "b.ils" "unloaded" "/b.ils"))))
  GLTv_registry = GLTi_assocSet('loadedPaths nil GLTv_registry)
  TB_loadResult = list(t list("" list(list("/a.il" "syntax error")))
    list(list(t "a.il" "unloaded" "/a.il") list(t "b.ils" "loaded" "/b.ils")))
  GLTf_skillApplyButtonCB(nil nil)
  TB_assert(TB_dialogCalled('info) "has failures -> info dialog")
  let((scripts)
    scripts = GLTi_assocGet('skillScripts GLTv_config)
    TB_assert(GLTi_strEqual(nth(2 car(scripts)) "unloaded") "failed /a.il status = unloaded")
    TB_assert(GLTi_strEqual(nth(2 cadr(scripts)) "loaded") "successful /b.ils status = loaded")
  )
  TB_report("GLTf_skillApplyButtonCB(withFailures)")
)

procedure(TB_test_skillApplyButtonCB_emptyScripts()
  TB_reset()
  GLTv_config = list(list('skillScripts list()))
  GLTv_registry = GLTi_assocSet('loadedPaths nil GLTv_registry)
  TB_loadResult = list(t list("" nil) nil)
  GLTf_skillApplyButtonCB(nil nil)
  TB_assert(eq(length(GLTi_assocGet('skillScripts GLTv_config)) 0) "empty stays empty")
  TB_report("GLTf_skillApplyButtonCB(emptyScripts)")
)

procedure(TB_test_skillApplyButtonCB_loadFail()
  TB_reset()
  GLTv_config = list(list('skillScripts list(list(t "a.il" "unloaded" "/a.il"))))
  GLTv_registry = GLTi_assocSet('loadedPaths nil GLTv_registry)
  TB_loadResult = list(nil "load engine error" nil)
  GLTf_skillApplyButtonCB(nil nil)
  TB_assert(eq(length(GLTi_assocGet('skillScripts GLTv_config)) 1) "load fail -> scripts unchanged")
  TB_report("GLTf_skillApplyButtonCB(loadFail)")
)

procedure(TB_test_reloadAllButtonCB_allSuccess()
  TB_reset()
  GLTv_config = list(list('skillScripts list(list(t "a.il" "unloaded" "/a.il") list(t "b.ils" "unloaded" "/b.ils"))))
  GLTv_registry = GLTi_assocSet('loadedPaths nil GLTv_registry)
  TB_loadResult = list(t list("" nil) list(list(t "a.il" "loaded" "/a.il") list(t "b.ils" "loaded" "/b.ils")))
  GLTf_reloadAllButtonCB(nil nil)
  TB_assert(not(TB_dialogCalled('info)) "no failures -> no dialog")
  TB_assert(member("/a.il" GLTi_assocGet('loadedPaths GLTv_registry)) "loadedPaths contains /a.il")
  TB_assert(member("/b.ils" GLTi_assocGet('loadedPaths GLTv_registry)) "loadedPaths contains /b.ils")
  let((scripts)
    scripts = GLTi_assocGet('skillScripts GLTv_config)
    TB_assert(GLTi_strEqual(nth(2 car(scripts)) "loaded") "/a.il status = loaded")
    TB_assert(GLTi_strEqual(nth(2 cadr(scripts)) "loaded") "/b.ils status = loaded")
  )
  TB_report("GLTf_reloadAllButtonCB(allSuccess)")
)

procedure(TB_test_reloadAllButtonCB_withFailures()
  TB_reset()
  GLTv_config = list(list('skillScripts list(
    list(t "a.il" "unloaded" "/a.il") list(t "b.ils" "unloaded" "/b.ils"))))
  GLTv_registry = GLTi_assocSet('loadedPaths nil GLTv_registry)
  TB_loadResult = list(t list("" list(list("/a.il" "load error")))
    list(list(t "a.il" "unloaded" "/a.il") list(t "b.ils" "loaded" "/b.ils")))
  GLTf_reloadAllButtonCB(nil nil)
  TB_assert(TB_dialogCalled('info) "has failures -> info dialog")
  let((scripts)
    scripts = GLTi_assocGet('skillScripts GLTv_config)
    TB_assert(GLTi_strEqual(nth(2 car(scripts)) "unloaded") "failed /a.il status = unloaded")
    TB_assert(GLTi_strEqual(nth(2 cadr(scripts)) "loaded") "successful /b.ils status = loaded")
  )
  TB_report("GLTf_reloadAllButtonCB(withFailures)")
)

procedure(TB_test_reloadAllButtonCB_emptyScripts()
  TB_reset()
  GLTv_config = list(list('skillScripts list()))
  GLTv_registry = GLTi_assocSet('loadedPaths nil GLTv_registry)
  TB_loadResult = list(t list("" nil) nil)
  GLTf_reloadAllButtonCB(nil nil)
  TB_assert(eq(length(GLTi_assocGet('skillScripts GLTv_config)) 0) "empty stays empty")
  TB_report("GLTf_reloadAllButtonCB(emptyScripts)")
)

procedure(TB_test_reloadAllButtonCB_loadFail()
  TB_reset()
  GLTv_config = list(list('skillScripts list(list(t "a.il" "unloaded" "/a.il"))))
  GLTv_registry = GLTi_assocSet('loadedPaths nil GLTv_registry)
  TB_loadResult = list(nil "reload engine error" nil)
  GLTf_reloadAllButtonCB(nil nil)
  TB_assert(eq(length(GLTi_assocGet('skillScripts GLTv_config)) 1) "load fail -> scripts unchanged")
  TB_report("GLTf_reloadAllButtonCB(loadFail)")
)

;; ===================================================================
;; skillShowLoadResult
;; ===================================================================

procedure(TB_test_skillShowLoadResult()
  TB_reset()
  GLTf_skillShowLoadResult("Apply" list(list("a.il" "syntax error")))
  TB_assert(TB_dialogCalled('info) "shows info dialog")
  TB_report("GLTf_skillShowLoadResult")
)

;; ===================================================================
;; skillReportField
;; ===================================================================

procedure(TB_test_skillReportFieldSelectionCB_selected()
  TB_reset()
  TB_selected_skills = list(0)
  GLTf_skillReportFieldSelectionCB(nil nil)
  TB_assert(TB_removeScriptButton_enabled "selected -> enable remove")
  TB_report("GLTf_skillReportFieldSelectionCB(selected)")
)

procedure(TB_test_skillReportFieldSelectionCB_none()
  TB_reset()
  TB_selected_skills = nil
  GLTf_skillReportFieldSelectionCB(nil nil)
  TB_assert(not(TB_removeScriptButton_enabled) "none -> disable remove")
  TB_report("GLTf_skillReportFieldSelectionCB(none)")
)

procedure(TB_test_skillReportFieldDoubleClickCB_toggle()
  TB_reset()
  TB_selected_skills = list(0)
  GLTv_config = list(list('skillScripts list(list(t "a.il" "unloaded" "/a.il"))))
  GLTf_skillReportFieldDoubleClickCB(nil car(TB_selected_skills))
  TB_assert(not(car(car(GLTi_assocGet('skillScripts GLTv_config)))) "t -> nil")
  TB_report("GLTf_skillReportFieldDoubleClickCB(toggle)")
)

procedure(TB_test_skillReportFieldDoubleClickCB_none()
  TB_reset()
  TB_selected_skills = nil
  GLTv_config = list(list('skillScripts list(list(t "a.il" "unloaded" "/a.il"))))
  GLTf_skillReportFieldDoubleClickCB(nil 0)
  TB_assert(not(car(car(GLTi_assocGet('skillScripts GLTv_config)))) "double-click toggled")
  TB_assert(t "no crash on valid itemIndex")
  TB_report("GLTf_skillReportFieldDoubleClickCB(none)")
)

procedure(TB_test_skillReportFieldDoubleClickCB_outOfRange()
  TB_reset()
  TB_selected_skills = list(99)
  GLTv_config = list(list('skillScripts list(list(t "a.il" "unloaded" "/a.il"))))
  GLTf_skillReportFieldDoubleClickCB(nil car(TB_selected_skills))
  TB_assert(car(car(GLTi_assocGet('skillScripts GLTv_config))) "entry nil -> unchanged")
  TB_report("GLTf_skillReportFieldDoubleClickCB(outOfRange)")
)

procedure(TB_test_skillReportFieldRefresh()
  TB_reset()
  GLTv_registry = GLTi_assocSet('loadedPaths list("/a.il") GLTv_registry)
  GLTv_config = list(list('skillScripts list(list(t "a.il" "unloaded" "/a.il") list(nil "b.il" "unloaded" "/b.il"))))
  GLTf_skillReportFieldRefresh()
  TB_assert(eq(length(TB_skillReportField_choices) 2) "two rows")
  TB_assert(not(TB_removeScriptButton_enabled) "refresh disables remove")
  TB_report("GLTf_skillReportFieldRefresh")
)

procedure(TB_test_skillReportFieldRefresh_empty()
  TB_reset()
  GLTv_config = list(list('skillScripts list()))
  GLTf_skillReportFieldRefresh()
  TB_assert(eq(TB_skillReportField_choices nil) "empty -> nil")
  TB_report("GLTf_skillReportFieldRefresh(empty)")
)

;; ===================================================================
;; Stubs for choices reading
;; ===================================================================

procedure(GLTf_sourceDirsReportFieldGetChoices()
  if(boundp('TB_srcChoices) && TB_srcChoices then TB_srcChoices
  else
    let((dirs data)
      dirs = GLTi_assocGet('skillSourceDirs GLTv_config)
      data = nil
      foreach(d dirs
        data = append1(data list(if(cadr(d) then "v" else "x") car(d))))
      data
    )
  )
)

procedure(GLTf_skillReportFieldGetChoices()
  if(boundp('TB_skChoices) && TB_skChoices then TB_skChoices
  else
    let((scripts data)
      scripts = GLTi_assocGet('skillScripts GLTv_config)
      data = nil
      foreach(s scripts
        data = append1(data list(if(car(s) then "v" else "x") nth(1 s) GLTf_skillGetStatus(s) nth(3 s))))
      data
    )
  )
)

;; ===================================================================
;; 排序安全测试
;; ===================================================================

procedure(TB_test_removeSourceButtonCB_sorted()
  TB_reset()
  GLTv_config = list(list('skillSourceDirs list(list("/a" t) list("/b" t) list("/c" t))))
  TB_srcChoices = list(list("v" "/c") list("v" "/b") list("v" "/a"))
  TB_selected_sourceDirs = list(2)
  GLTf_removeSourceButtonCB(nil nil)
  let((dirs)
    dirs = GLTi_assocGet('skillSourceDirs GLTv_config)
    TB_assert(eq(length(dirs) 2) "two remain")
    TB_assert(GLTi_strEqual(nth(0 nth(0 dirs)) "/b") "B remains")
    TB_assert(GLTi_strEqual(nth(0 nth(1 dirs)) "/c") "C remains")
  )
  TB_srcChoices = nil
  TB_report("GLTf_removeSourceButtonCB(sorted)")
)

procedure(TB_test_sourceDirsReportFieldDoubleClickCB_sorted()
  TB_reset()
  GLTv_config = list(list('skillSourceDirs list(list("/a" t) list("/b" t) list("/c" t))))
  TB_srcChoices = list(list("v" "/c") list("v" "/b") list("v" "/a"))
  TB_selected_sourceDirs = list(0)
  GLTf_sourceDirsReportFieldDoubleClickCB(nil car(TB_selected_sourceDirs))
  let((dirs)
    dirs = GLTi_assocGet('skillSourceDirs GLTv_config)
    TB_assert(not(cadr(nth(2 dirs))) "/c disabled")
    TB_assert(cadr(nth(1 dirs)) "/b unchanged")
    TB_assert(cadr(nth(0 dirs)) "/a unchanged")
  )
  TB_srcChoices = nil
  TB_report("GLTf_sourceDirsReportFieldDoubleClickCB(sorted)")
)

procedure(TB_test_removeScriptButtonCB_sorted()
  TB_reset()
  GLTv_config = list(list('skillScripts list(
    list(t "A" "unloaded" "/a.il") list(t "B" "unloaded" "/b.il") list(t "C" "unloaded" "/c.il"))))
  TB_skChoices = list(
    list("v" "C" "unloaded" "/c.il") list("v" "B" "unloaded" "/b.il") list("v" "A" "unloaded" "/a.il"))
  TB_selected_skills = list(2)
  GLTf_removeScriptButtonCB(nil nil)
  let((scripts)
    scripts = GLTi_assocGet('skillScripts GLTv_config)
    TB_assert(eq(length(scripts) 2) "two remain")
    TB_assert(GLTi_strEqual(nth(1 nth(0 scripts)) "B") "B remains")
    TB_assert(GLTi_strEqual(nth(1 nth(1 scripts)) "C") "C remains")
  )
  TB_skChoices = nil
  TB_report("GLTf_removeScriptButtonCB(sorted)")
)

procedure(TB_test_skillReportFieldDoubleClickCB_sorted()
  TB_reset()
  GLTv_config = list(list('skillScripts list(
    list(t "A" "unloaded" "/a.il") list(t "B" "unloaded" "/b.il") list(t "C" "unloaded" "/c.il"))))
  TB_skChoices = list(
    list("v" "C" "unloaded" "/c.il") list("v" "B" "unloaded" "/b.il") list("v" "A" "unloaded" "/a.il"))
  TB_selected_skills = list(0)
  GLTf_skillReportFieldDoubleClickCB(nil car(TB_selected_skills))
  let((scripts)
    scripts = GLTi_assocGet('skillScripts GLTv_config)
    TB_assert(not(car(nth(2 scripts))) "C disabled")
    TB_assert(car(nth(1 scripts)) "B unchanged")
    TB_assert(car(nth(0 scripts)) "A unchanged")
  )
  TB_skChoices = nil
  TB_report("GLTf_skillReportFieldDoubleClickCB(sorted)")
)

TB_run_skill_management()
