;; ===================================================================
;; f_skill_management_tb.il — Page2 全业务场景测试（新具名结构）
;;
;; 记录结构：
;;   skillSourceDirs: ((path s) (enabled b))
;;   skillScripts:    ((enabled b) (name s) (path s))
;;   运行期 status 由 loadedPaths / failedPaths 派生三态
;; ===================================================================

GLT_tb_envRoot = "/share/jtliu/GLT_env"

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
unless(boundp('GLTi_scanSkillScripts)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_script.il"))
)
unless(boundp('GLTi_writeLog)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_log.il"))
)
unless(boundp('GLTv_registry)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_globals.il"))
)
unless(boundp('GLTf_fieldRead)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_widget_wrappers.il"))
)
load(strcat(GLT_tb_envRoot "/tb/tb_util.il"))
unless(boundp('GLTf_scanButtonCB)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_skill_management.il"))
)

procedure(TB_source(path enabled)
  list(list('path path) list('enabled enabled))
)

procedure(TB_script(enabled name path)
  list(list('enabled enabled) list('name name) list('path path))
)

;; ---------- 扫描/加载后端 stub（UI 逻辑隔离测试） ----------
TB_scanResult = nil
TB_loadResult = nil

procedure(GLTi_scanSkillScripts(sourceDirs existingScripts selfPath)
  if(boundp('TB_scanResult) && TB_scanResult then
    TB_scanResult
  else
    list(t
      list(
        list('hint "") list('scannedCount 0) list('addedCount 0)
        list('skippedCount 0) list('skippedInfo nil)
      )
      nil)
  )
)

procedure(GLTi_loadScripts(scriptList forceReload loadedPaths)
  if(boundp('TB_loadResult) && TB_loadResult then
    TB_loadResult
  else
    list(t list(list('failures nil)) loadedPaths)
  )
)

procedure(TB_skillConfig()
  list(
    list('skillSourceDirs nil)
    list('skillScripts nil)
    list('logConfig list(
      list('GLT_debug nil)
      list('logFilePath strcat(GLT_tb_envRoot "/temp/tb_skill_log.txt"))
      list('logToFile nil)
      list('logToCIW t)
      list('maxLogLines 0)
    ))
  )
)

;; ===================================================================
;; 原子 helper
;; ===================================================================

procedure(TB_test_existsHelpers()
  TB_reset()
  GLTv_config = list(
    list('skillSourceDirs list(TB_source("/a/" t) TB_source("/b/" nil)))
    list('skillScripts list(TB_script(t "a.il" "/a.il") TB_script(nil "b.il" "/b.il")))
  )
  TB_assert(GLTf_skillSourceDirExists("/a/") "source dir exists")
  TB_assert(not(GLTf_skillSourceDirExists("/c/")) "source dir absent")
  TB_assert(GLTf_skillScriptPathExists("/a.il" GLTi_assocGet('skillScripts GLTv_config))
    "script path exists")
  TB_assert(not(GLTf_skillScriptPathExists("/c.il" GLTi_assocGet('skillScripts GLTv_config)))
    "script path absent")
  let((lst)
    lst = GLTf_skillUpdateListItem(list("a" "b" "c") 1 "B")
    TB_assert(equal(lst list("a" "B" "c")) "update list item in place")
  )
  TB_report("f_skill_management(helpers)")
)

procedure(TB_test_getStatus()
  TB_reset()
  GLTv_registry = GLTi_assocSet('loadedPaths list("/a.il" "/c.il") GLTv_registry)
  TB_assert(GLTi_strEqual(GLTf_skillGetStatus(TB_script(t "a.il" "/a.il")) "loaded")
    "path in loadedPaths -> loaded")
  TB_assert(GLTi_strEqual(GLTf_skillGetStatus(TB_script(nil "b.il" "/b.il")) "unloaded")
    "path not in loadedPaths -> unloaded")
  GLTv_registry = GLTi_assocSet('failedPaths list("/b.il") GLTv_registry)
  TB_assert(GLTi_strEqual(GLTf_skillGetStatus(TB_script(nil "b.il" "/b.il")) "failed")
    "path in failedPaths -> failed")
  TB_report("GLTf_skillGetStatus")
)

;; ===================================================================
;; 源目录操作
;; ===================================================================

procedure(TB_test_addSourceButtonCB()
  TB_reset()
  GLTv_config = TB_skillConfig()
  TB_sourceDirInputField_value = "/test/dir"
  GLTf_addSourceButtonCB(nil nil)
  TB_assert(equal(length(GLTi_assocGet('skillSourceDirs GLTv_config)) 1) "source added")
  let((d)
    d = car(GLTi_assocGet('skillSourceDirs GLTv_config))
    TB_assert(GLTi_strEqual(GLTi_assocGet('path d) "/test/dir/") "trailing slash normalized")
    TB_assert(equal(GLTi_assocGet('enabled d) t) "enabled by default")
  )
  TB_assert(GLTi_strEqual(TB_sourceDirInputField_value "") "input cleared")
  TB_assert(not(TB_removeSourceButton_enabled) "refresh disables remove")
  TB_assert(equal(car(TB_sourceDirsReportField_choices) list("v" "/test/dir/"))
    "report refreshed")
  ; duplicate
  TB_reset()
  GLTv_config = list(list('skillSourceDirs list(TB_source("/test/dir/" t))))
  TB_sourceDirInputField_value = "/test/dir"
  GLTf_addSourceButtonCB(nil nil)
  TB_assert(GLTi_strEqual(TB_lastDialogTitle('warning) "Duplicate") "duplicate warning")
  TB_assert(equal(length(GLTi_assocGet('skillSourceDirs GLTv_config)) 1) "duplicate not added")
  ; empty
  TB_reset()
  GLTv_config = list(list('skillSourceDirs list()))
  TB_sourceDirInputField_value = ""
  GLTf_addSourceButtonCB(nil nil)
  TB_assert(GLTi_strEqual(TB_lastDialogTitle('warning) "Empty") "empty warning")
  TB_assert(eq(GLTi_assocGet('skillSourceDirs GLTv_config) nil) "empty not added")
  ; parent relative path accepted by r9 (no cfg anchoring / no .. ban)
  TB_reset()
  GLTv_config = list(list('skillSourceDirs list()))
  TB_sourceDirInputField_value = "../bad"
  GLTf_addSourceButtonCB(nil nil)
  TB_assert(equal(length(GLTi_assocGet('skillSourceDirs GLTv_config)) 1)
    "parent relative source accepted")
  TB_assert(GLTi_strEqual(GLTi_assocGet('path car(GLTi_assocGet('skillSourceDirs GLTv_config)))
    "../bad/") "parent relative source normalized")
  TB_report("GLTf_addSourceButtonCB")
)

procedure(TB_test_removeSourceButtonCB()
  TB_reset()
  GLTv_config = list(
    list('skillSourceDirs list(TB_source("/a" t) TB_source("/b" t)))
    list('logConfig list(list('logFilePath strcat(GLT_tb_envRoot "/temp/tb_skill_log.txt"))
                        list('logToFile nil) list('logToCIW t) list('maxLogLines 0)))
  )
  TB_sourceDirsReportField_choices = list(list("v" "/a") list("v" "/b"))
  TB_selected_sourceDirs = list(0)
  GLTf_removeSourceButtonCB(nil nil)
  let((dirs)
    dirs = GLTi_assocGet('skillSourceDirs GLTv_config)
    TB_assert(equal(length(dirs) 1) "selected source removed")
    TB_assert(GLTi_strEqual(GLTi_assocGet('path car(dirs)) "/b") "B remains")
  )
  ; no selection
  TB_reset()
  GLTv_config = list(list('skillSourceDirs list(TB_source("/a" t))))
  TB_selected_sourceDirs = nil
  GLTf_removeSourceButtonCB(nil nil)
  TB_assert(equal(length(GLTi_assocGet('skillSourceDirs GLTv_config)) 1) "no selection -> unchanged")
  ; multi selection
  TB_reset()
  GLTv_config = list(list('skillSourceDirs list(
    TB_source("/a" t) TB_source("/b" t) TB_source("/c" t))))
  TB_sourceDirsReportField_choices = list(list("v" "/a") list("v" "/b") list("v" "/c"))
  TB_selected_sourceDirs = list(0 1)
  GLTf_removeSourceButtonCB(nil nil)
  let((dirs)
    dirs = GLTi_assocGet('skillSourceDirs GLTv_config)
    TB_assert(equal(length(dirs) 1) "two selected removed")
    TB_assert(GLTi_strEqual(GLTi_assocGet('path car(dirs)) "/c") "C remains")
  )
  TB_report("GLTf_removeSourceButtonCB")
)

procedure(TB_test_sourceSelectionAndToggle()
  TB_reset()
  GLTv_config = list(list('skillSourceDirs list(TB_source("/a" t) TB_source("/b" nil))))
  TB_selected_sourceDirs = list(0)
  GLTf_sourceDirsReportFieldSelectionCB(nil nil)
  TB_assert(TB_removeSourceButton_enabled "selection enables remove")
  TB_selected_sourceDirs = nil
  GLTf_sourceDirsReportFieldSelectionCB(nil nil)
  TB_assert(not(TB_removeSourceButton_enabled) "no selection disables remove")
  ; double click toggles
  TB_reset()
  GLTv_config = list(list('skillSourceDirs list(TB_source("/a" t) TB_source("/b" t))))
  TB_sourceDirsReportField_choices = list(list("v" "/a") list("v" "/b"))
  GLTf_sourceDirsReportFieldDoubleClickCB(nil 0)
  let((dirs)
    dirs = GLTi_assocGet('skillSourceDirs GLTv_config)
    TB_assert(not(GLTi_assocGet('enabled car(dirs))) "double click toggles enabled")
    TB_assert(GLTi_assocGet('enabled cadr(dirs)) "other entry unchanged")
  )
  TB_report("GLTf_sourceDirsReportFieldSelection/DoubleClick")
)

procedure(TB_test_sourceRefresh()
  TB_reset()
  GLTv_config = list(list('skillSourceDirs list(TB_source("/a/" t) TB_source("/b/" nil))))
  GLTf_sourceDirsReportFieldRefresh()
  TB_assert(equal(TB_sourceDirsReportField_choices
    list(list("v" "/a/") list("x" "/b/"))) "refresh rows match records")
  TB_assert(not(TB_removeSourceButton_enabled) "refresh disables remove")
  TB_reset()
  GLTv_config = list(list('skillSourceDirs list()))
  GLTf_sourceDirsReportFieldRefresh()
  TB_assert(eq(TB_sourceDirsReportField_choices nil) "empty -> nil choices")
  TB_report("GLTf_sourceDirsReportFieldRefresh")
)

;; ===================================================================
;; 扫描
;; ===================================================================

procedure(TB_test_scanButtonCB()
  TB_reset()
  GLTv_config = TB_skillConfig()
  let((newScript)
    newScript = TB_script(t "new.il" "/test/new.il")
    TB_scanResult = list(t
      list(
        list('hint "Scanned 2, Added 1, Skipped 1")
        list('scannedCount 2) list('addedCount 1) list('skippedCount 1)
        list('skippedInfo list(list("old.il" "already loaded")))
      )
      list(newScript))
    GLTf_scanButtonCB(nil nil)
    TB_assert(equal(length(GLTi_assocGet('skillScripts GLTv_config)) 1) "new script added")
    TB_assert(GLTi_strEqual(TB_skillStatusLabel_value "Scanned 2, Added 1, Skipped 1")
      "status label refreshed")
    TB_assert(TB_dialogCalled('info) "skipped > 0 -> info dialog")
  )
  ; no new, no skipped
  TB_reset()
  GLTv_config = list(
    list('skillSourceDirs nil)
    list('skillScripts list(TB_script(t "old.il" "/test/old.il")))
  )
  TB_scanResult = list(t
    list(
      list('hint "Scanned 1, Added 0, Skipped 0")
      list('scannedCount 1) list('addedCount 0) list('skippedCount 0)
      list('skippedInfo nil)
    )
    nil)
  GLTf_scanButtonCB(nil nil)
  TB_assert(equal(length(GLTi_assocGet('skillScripts GLTv_config)) 1) "no new -> unchanged")
  TB_assert(not(TB_dialogCalled('info)) "no skipped -> no dialog")
  ; scan failure
  TB_reset()
  GLTv_config = TB_skillConfig()
  TB_scanResult = list(nil "scan failed" nil)
  GLTf_scanButtonCB(nil nil)
  TB_assert(eq(GLTi_assocGet('skillScripts GLTv_config) nil) "scan failure leaves scripts")
  TB_report("GLTf_scanButtonCB")
)

procedure(TB_test_skillStatusLabelRefresh()
  TB_reset()
  GLTf_skillStatusLabelRefresh(list(list('hint "Scanned 3, Added 1, Skipped 0")))
  TB_assert(GLTi_strEqual(TB_skillStatusLabel_value "Scanned 3, Added 1, Skipped 0")
    "status label set")
  TB_report("GLTf_skillStatusLabelRefresh")
)

;; ===================================================================
;; 脚本操作
;; ===================================================================

procedure(TB_test_addScriptButtonCB()
  TB_reset()
  GLTv_config = TB_skillConfig()
  GLTv_registry = GLTi_assocSet('loadedPaths nil GLTv_registry)
  TB_scriptPathField_value = "/test/script.il"
  GLTf_addScriptButtonCB(nil nil)
  let((scripts)
    scripts = GLTi_assocGet('skillScripts GLTv_config)
    TB_assert(equal(length(scripts) 1) "script added")
    TB_assert(GLTi_strEqual(GLTi_assocGet('name car(scripts)) "script.il") "name extracted")
    TB_assert(GLTi_strEqual(GLTi_assocGet('path car(scripts)) "/test/script.il") "path stored")
    TB_assert(equal(GLTi_assocGet('enabled car(scripts)) t) "enabled by default")
  )
  TB_assert(GLTi_strEqual(TB_scriptPathField_value "") "input cleared")
  TB_assert(equal(car(TB_skillReportField_choices)
    list("v" "script.il" "unloaded" "/test/script.il")) "refresh shows unloaded")
  ; duplicate
  TB_reset()
  GLTv_config = list(
    list('skillScripts list(TB_script(t "script.il" "/test/script.il")))
    list('logConfig list(list('logFilePath strcat(GLT_tb_envRoot "/temp/tb_skill_log.txt"))
                        list('logToFile nil) list('logToCIW t) list('maxLogLines 0)))
  )
  TB_scriptPathField_value = "/test/script.il"
  GLTf_addScriptButtonCB(nil nil)
  TB_assert(GLTi_strEqual(TB_lastDialogTitle('warning) "Duplicate") "duplicate script warning")
  TB_assert(equal(length(GLTi_assocGet('skillScripts GLTv_config)) 1) "duplicate not added")
  ; invalid path
  TB_reset()
  GLTv_config = TB_skillConfig()
  TB_scriptPathField_value = "../bad/"
  GLTf_addScriptButtonCB(nil nil)
  TB_assert(GLTi_strEqual(TB_lastDialogTitle('warning) "Invalid Path") "invalid script warning")
  TB_assert(eq(GLTi_assocGet('skillScripts GLTv_config) nil) "invalid not added")
  TB_report("GLTf_addScriptButtonCB")
)

procedure(TB_test_removeScriptButtonCB()
  TB_reset()
  GLTv_config = list(
    list('skillScripts list(
      TB_script(t "a.il" "/a.il")
      TB_script(t "b.il" "/b.il")))
    list('logConfig list(list('logFilePath strcat(GLT_tb_envRoot "/temp/tb_skill_log.txt"))
                        list('logToFile nil) list('logToCIW t) list('maxLogLines 0)))
  )
  TB_skillReportField_choices = list(
    list("v" "a.il" "unloaded" "/a.il")
    list("v" "b.il" "unloaded" "/b.il"))
  TB_selected_skills = list(0)
  GLTf_removeScriptButtonCB(nil nil)
  let((scripts)
    scripts = GLTi_assocGet('skillScripts GLTv_config)
    TB_assert(equal(length(scripts) 1) "selected script removed")
    TB_assert(GLTi_strEqual(GLTi_assocGet('path car(scripts)) "/b.il") "b.il remains")
  )
  ; no selection
  TB_reset()
  GLTv_config = list(list('skillScripts list(TB_script(t "a.il" "/a.il"))))
  TB_selected_skills = nil
  GLTf_removeScriptButtonCB(nil nil)
  TB_assert(equal(length(GLTi_assocGet('skillScripts GLTv_config)) 1) "no selection -> unchanged")
  ; multi selection
  TB_reset()
  GLTv_config = list(list('skillScripts list(
    TB_script(t "a.il" "/a.il") TB_script(t "b.il" "/b.il") TB_script(t "c.il" "/c.il"))))
  TB_skillReportField_choices = list(
    list("v" "a.il" "unloaded" "/a.il")
    list("v" "b.il" "unloaded" "/b.il")
    list("v" "c.il" "unloaded" "/c.il"))
  TB_selected_skills = list(0 1)
  GLTf_removeScriptButtonCB(nil nil)
  let((scripts)
    scripts = GLTi_assocGet('skillScripts GLTv_config)
    TB_assert(equal(length(scripts) 1) "two selected removed")
    TB_assert(GLTi_strEqual(GLTi_assocGet('path car(scripts)) "/c.il") "c.il remains")
  )
  TB_report("GLTf_removeScriptButtonCB")
)

procedure(TB_test_scriptSelectionAndToggle()
  TB_reset()
  GLTv_config = list(list('skillScripts list(TB_script(t "a.il" "/a.il"))))
  TB_selected_skills = list(0)
  GLTf_skillReportFieldSelectionCB(nil nil)
  TB_assert(TB_removeScriptButton_enabled "selection enables remove")
  TB_selected_skills = nil
  GLTf_skillReportFieldSelectionCB(nil nil)
  TB_assert(not(TB_removeScriptButton_enabled) "no selection disables remove")
  ; double click toggles
  TB_reset()
  GLTv_config = list(
    list('skillScripts list(TB_script(t "a.il" "/a.il") TB_script(nil "b.il" "/b.il")))
    list('logConfig list(list('logFilePath strcat(GLT_tb_envRoot "/temp/tb_skill_log.txt"))
                        list('logToFile nil) list('logToCIW t) list('maxLogLines 0)))
  )
  TB_skillReportField_choices = list(
    list("v" "a.il" "loaded" "/a.il")
    list("x" "b.il" "unloaded" "/b.il"))
  GLTf_skillReportFieldDoubleClickCB(nil 0)
  let((scripts)
    scripts = GLTi_assocGet('skillScripts GLTv_config)
    TB_assert(not(GLTi_assocGet('enabled car(scripts))) "double click toggles first script")
    TB_assert(not(GLTi_assocGet('enabled cadr(scripts))) "other script unchanged")
  )
  TB_report("GLTf_skillReportFieldSelection/DoubleClick")
)

procedure(TB_test_skillReportRefresh()
  TB_reset()
  GLTv_config = list(list('skillScripts list(
    TB_script(t "a.il" "/a.il")
    TB_script(nil "b.il" "/b.il"))))
  GLTv_registry = GLTi_assocSet('loadedPaths list("/a.il") GLTv_registry)
  GLTv_registry = GLTi_assocSet('failedPaths nil GLTv_registry)
  GLTf_skillReportFieldRefresh()
  TB_assert(equal(TB_skillReportField_choices list(
    list("v" "a.il" "loaded" "/a.il")
    list("x" "b.il" "unloaded" "/b.il"))) "refresh rows include derived status")
  TB_assert(not(TB_removeScriptButton_enabled) "refresh disables remove")
  TB_assert(GLTi_strEqual(GLTf_skillGetStatus(TB_script(t "a.il" "/a.il")) "loaded")
    "status uses loadedPaths")
  TB_report("GLTf_skillReportFieldRefresh")
)

;; ===================================================================
;; 加载（Apply / Reload All）
;; ===================================================================

procedure(TB_test_skillLoadButtons()
  TB_reset()
  GLTv_config = list(
    list('skillScripts list(
      TB_script(t "a.il" "/a.il")
      TB_script(t "b.ils" "/b.ils")))
  )
  GLTv_registry = GLTi_assocSet('loadedPaths nil GLTv_registry)
  TB_loadResult = list(t list(list('failures nil)) list("/a.il" "/b.ils"))
  GLTf_skillApplyButtonCB(nil nil)
  TB_assert(member("/a.il" GLTi_assocGet('loadedPaths GLTv_registry)) "apply records loadedPaths")
  TB_assert(not(TB_dialogCalled('info)) "no failures -> no dialog")
  ; failures path
  TB_reset()
  GLTv_config = list(
    list('skillScripts list(TB_script(t "a.il" "/a.il") TB_script(t "b.il" "/b.il")))
  )
  GLTv_registry = GLTi_assocSet('loadedPaths nil GLTv_registry)
  TB_loadResult = list(t
    list(list('failures list(list("/a.il" "syntax error"))))
    list("/b.il"))
  GLTf_skillApplyButtonCB(nil nil)
  TB_assert(TB_dialogCalled('info) "failures -> info dialog")
  TB_assert(member("/b.il" GLTi_assocGet('loadedPaths GLTv_registry)) "success path recorded")
  TB_assert(not(member("/a.il" GLTi_assocGet('loadedPaths GLTv_registry))) "failure path not marked")
  TB_assert(member("/a.il" GLTi_assocGet('failedPaths GLTv_registry)) "failure path marked failed")
  TB_assert(GLTi_strEqual(GLTf_skillGetStatus(TB_script(t "a.il" "/a.il")) "failed")
    "failed status visible")
  ; empty scripts
  TB_reset()
  GLTv_config = list(list('skillScripts nil))
  GLTv_registry = GLTi_assocSet('loadedPaths nil GLTv_registry)
  TB_loadResult = list(t list(list('failures nil)) nil)
  GLTf_reloadAllButtonCB(nil nil)
  TB_assert(eq(GLTi_assocGet('loadedPaths GLTv_registry) nil) "empty scripts no loadedPaths")
  ; reload all success
  TB_reset()
  GLTv_config = list(
    list('skillScripts list(TB_script(t "a.il" "/a.il")))
  )
  GLTv_registry = GLTi_assocSet('loadedPaths list("/a.il") GLTv_registry)
  TB_loadResult = list(t list(list('failures nil)) list("/a.il"))
  GLTf_reloadAllButtonCB(nil nil)
  TB_assert(member("/a.il" GLTi_assocGet('loadedPaths GLTv_registry)) "reloadAll keeps loadedPaths")
  ; reload all failure marks failed while keeping loadedPaths
  TB_reset()
  GLTv_config = list(list('skillScripts list(TB_script(t "a.il" "/a.il"))))
  GLTv_registry = GLTi_assocSet('loadedPaths list("/a.il") GLTv_registry)
  TB_loadResult = list(t
    list(list('failures list(list("/a.il" "syntax error"))))
    list("/a.il"))
  GLTf_reloadAllButtonCB(nil nil)
  TB_assert(member("/a.il" GLTi_assocGet('failedPaths GLTv_registry)) "reload failure marked failed")
  TB_assert(GLTi_strEqual(GLTf_skillGetStatus(TB_script(t "a.il" "/a.il")) "failed")
    "reload failure overrides loaded status")
  TB_report("GLTf_skillApplyButtonCB/GLTf_reloadAllButtonCB")
)

procedure(TB_run_skill_management()
  printf("\n########## f_skill_management tests ##########\n")
  TB_test_existsHelpers()
  TB_test_getStatus()
  TB_test_addSourceButtonCB()
  TB_test_removeSourceButtonCB()
  TB_test_sourceSelectionAndToggle()
  TB_test_sourceRefresh()
  TB_test_scanButtonCB()
  TB_test_skillStatusLabelRefresh()
  TB_test_addScriptButtonCB()
  TB_test_removeScriptButtonCB()
  TB_test_scriptSelectionAndToggle()
  TB_test_skillReportRefresh()
  TB_test_skillLoadButtons()
  TB_report("f_skill_management")
)

TB_run_skill_management()
