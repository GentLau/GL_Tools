;; ===================================================================
;; f_cmd_management_tb.il — Page3 全业务场景测试（新具名结构）
;; ===================================================================

GLT_tb_envRoot = "/share/jtliu/GLT_env"
GLT_tb_tempDir = strcat(GLT_tb_envRoot "/temp")
GLT_tb_cmdFile1 = strcat(GLT_tb_tempDir "/tb_fcmd_1.il")
GLT_tb_cmdFile2 = strcat(GLT_tb_tempDir "/tb_fcmd_2.il")
GLT_tb_missing = strcat(GLT_tb_tempDir "/tb_fcmd_missing.il")

let((p)
  p = outfile(GLT_tb_cmdFile1 "w")
  when(p fprintf(p "println(\"fcmd1\")\n") close(p))
  p = outfile(GLT_tb_cmdFile2 "w")
  when(p fprintf(p "println(\"fcmd2\")\n") close(p))
  when(isFile(GLT_tb_missing) deleteFile(GLT_tb_missing))
)

unless(boundp('GLTi_strEqual)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_string.il"))
)
unless(boundp('GLTi_pathNormalizeDir)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_path.il"))
)
unless(boundp('GLTi_assocGet)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_list_assoc.il"))
)
unless(boundp('GLTi_getFileModifiedTime)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_file_io.il"))
)
unless(boundp('GLTi_addCommandCmd)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_cmd.il"))
)
unless(boundp('GLTi_writeLog)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_log.il"))
)
unless(boundp('GLTv_doneInProgress)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_globals.il"))
)
unless(boundp('GLTf_fieldRead)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_widget_wrappers.il"))
)
load(strcat(GLT_tb_envRoot "/tb/tb_util.il"))
unless(boundp('GLTf_cmdAddButtonCB)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_cmd_management.il"))
)

;; 本 TB 不加载完整 skill 模块；transfer/refresh 中的 skill 报表刷新以桩记录
TB_skillRefresh_called = nil
procedure(GLTf_skillReportFieldRefresh()
  TB_skillRefresh_called = t
)

GLT_tb_cmd_logPath = strcat(GLT_tb_tempDir "/tb_fcmd_log.txt")
GLTv_logLineCount = nil

procedure(TB_fcmdConfig()
  list(
    list('cmdSavePath GLT_tb_tempDir)
    list('cmdPresets nil)
    list('skillScripts nil)
    list('logConfig list(
      list('GLT_debug nil)
      list('logFilePath GLT_tb_cmd_logPath)
      list('logToFile nil)
      list('logToCIW nil)
      list('maxLogLines 0)
    ))
  )
)

procedure(TB_fcmdPreset(name path type menuEnabled reminder count mtime)
  list(
    list('name name)
    list('path path)
    list('type type)
    list('menuEnabled menuEnabled)
    list('reminderEnabled reminder)
    list('executionCount count)
    list('lastModifiedTime mtime)
  )
)

;; ===================================================================
;; Page3 字段回调
;; ===================================================================

procedure(TB_test_cmdSavePathCallbacks()
  TB_reset()
  GLTv_config = list(list('cmdSavePath "/saved/cmd/"))
  GLTf_cmdSavePathFieldChangedCB(nil nil "" nil)
  TB_assert(GLTi_strEqual(TB_cmdSavePathHintLabel_value "Empty") "empty -> Empty")
  GLTf_cmdSavePathFieldChangedCB(nil nil "/saved/cmd/" nil)
  TB_assert(GLTi_strEqual(TB_cmdSavePathHintLabel_value "") "same valid -> blank")
  GLTf_cmdSavePathFieldChangedCB(nil nil "/test/cmd" nil)
  TB_assert(GLTi_strEqual(TB_cmdSavePathHintLabel_value "Save required") "diff valid -> Save required")
  GLTf_cmdSavePathFieldChangedCB(nil nil "../bad" nil)
  TB_assert(GLTi_strEqual(TB_cmdSavePathHintLabel_value "Save required") "parent relative accepted")
  ; blur normalize / fallback
  TB_reset()
  GLTv_config = list(list('cmdSavePath "/saved/cmd/"))
  TB_cmdSavePathField_value = "/test/cmd"
  GLTf_cmdSavePathFieldBlurCB(nil nil)
  TB_assert(GLTi_strEqual(TB_cmdSavePathField_value "/test/cmd/") "valid path gets trailing slash")
  TB_assert(GLTi_strEqual(TB_cmdSavePathHintLabel_value "Save required") "blur updates hint")
  TB_reset()
  GLTv_config = list(list('cmdSavePath "/saved/cmd/"))
  TB_cmdSavePathField_value = ""
  GLTf_cmdSavePathFieldBlurCB(nil nil)
  TB_assert(GLTi_strEqual(TB_cmdSavePathField_value "") "empty input preserved")
  TB_assert(GLTi_strEqual(TB_cmdSavePathHintLabel_value "Empty") "empty hint")
  TB_report("GLTf_cmdSavePathFieldCallbacks")
)

procedure(TB_test_nameAndCommandCallbacks()
  TB_reset()
  TB_assert(GLTf_cmdNameFieldChangedCB(nil nil "Valid_Name-1" nil) "valid name accepted")
  TB_assert(GLTf_cmdNameFieldChangedCB(nil nil "" nil) "empty name accepted")
  TB_assert(eq(GLTf_cmdNameFieldChangedCB(nil nil "bad name" nil) nil) "invalid name rejected")
  TB_assert(GLTf_cmdCommandFieldChangedCB() "command field changed returns t")
  TB_report("GLTf_cmdNameFieldChangedCB/GLTf_cmdCommandFieldChangedCB")
)

procedure(TB_test_classifyAndBuildHelpers()
  TB_assert(eq(GLTf_classifyCmdMode(GLT_tb_cmdFile1) 'singleFile) "single file path")
  TB_assert(eq(GLTf_classifyCmdMode(strcat(GLT_tb_cmdFile1 "\n" GLT_tb_cmdFile2)) 'multiFile)
    "multi file paths")
  TB_assert(eq(GLTf_classifyCmdMode("println(1)") 'command) "expression -> command mode")
  TB_assert(eq(GLTf_classifyCmdMode("") 'command) "empty -> command mode")
  TB_assert(eq(GLTf_classifyCmdMode(strcat(GLT_tb_cmdFile1 "\nprintln(1)")) 'command)
    "mixed file/expr -> command mode")
  TB_assert(GLTi_strEqual(GLTf_buildRemainingContent(list("a") list("b") list("c"))
    "a\nb\nc\n") "remaining content joins lines")
  TB_assert(GLTi_strEqual(GLTf_buildRemainingContent(nil nil nil) "") "empty remaining -> empty")
  TB_reset()
  TB_cmdNameField_value = "N"
  TB_cmdCommandField_value = "C"
  TB_cmdReminderCheck_value = t
  let((input opts)
    input = GLTf_buildCmdInput()
    TB_assert(GLTi_strEqual(GLTi_assocGet('name input) "N") "buildCmdInput name")
    TB_assert(GLTi_strEqual(GLTi_assocGet('content input) "C") "buildCmdInput content")
    TB_assert(equal(GLTi_assocGet('reminderEnabled input) t) "buildCmdInput reminder")
    opts = GLTf_buildAddOpts(t 'overwrite)
    TB_assert(equal(GLTi_assocGet('validateFileExistence opts) t) "buildAddOpts validate")
    TB_assert(eq(GLTi_assocGet('action opts) 'overwrite) "buildAddOpts action")
  )
  TB_report("CLT_classifyCmdMode/buildHelpers")
)

;; ===================================================================
;; Run 按钮
;; ===================================================================

procedure(TB_test_cmdRunButtonCB()
  TB_reset()
  GLTv_config = TB_fcmdConfig()
  TB_cmdCommandField_value = ""
  GLTf_cmdRunButtonCB(nil nil)
  TB_assert(GLTi_strEqual(TB_cmdHintLabel_value "Command is required") "empty run -> hint")
  TB_cmdCommandField_value = "3"
  GLTf_cmdRunButtonCB(nil nil)
  TB_assert(GLTi_strEqual(TB_cmdHintLabel_value "Execution completed, check CIW for result")
    "expr run success hint")
  TB_cmdCommandField_value = "<bad syntax"
  GLTf_cmdRunButtonCB(nil nil)
  TB_assert(GLTi_strEqual(TB_cmdHintLabel_value "Execution failed, check CIW for details")
    "expr run failure hint")
  TB_cmdCommandField_value = GLT_tb_cmdFile1
  GLTf_cmdRunButtonCB(nil nil)
  TB_assert(GLTi_strEqual(TB_cmdHintLabel_value "1 succeeded, 0 failed")
    "file run success hint")
  TB_report("GLTf_cmdRunButtonCB")
)

;; ===================================================================
;; 报表 / 选择 / 菜单开关
;; ===================================================================

procedure(TB_test_reportSelectionRefresh()
  TB_reset()
  GLTv_config = list(
    list('cmdPresets list(
      TB_fcmdPreset("A" GLT_tb_cmdFile1 'file t nil 0 "x")
      TB_fcmdPreset("B" "/b.il" 'cmd nil t 3 "y")
    ))
  )
  GLTf_cmdPresetsReportFieldSelectionCB(nil nil)
  TB_assert(not(TB_cmdRemoveButton_enabled) "no selection disables remove")
  TB_selected_cmdPresets = list(0)
  GLTf_cmdPresetsReportFieldSelectionCB(nil nil)
  TB_assert(TB_cmdRemoveButton_enabled "selection enables remove")
  TB_assert(TB_cmdTransferButton_enabled "selection enables transfer")
  TB_assert(TB_cmdInsertToMenuButton_enabled "selection enables insert")
  TB_assert(TB_cmdRemoveFromMenuButton_enabled "selection enables remove-from-menu")
  TB_reset()
  GLTv_config = list(
    list('cmdPresets list(
      TB_fcmdPreset("A" GLT_tb_cmdFile1 'file t nil 0 "x")
      TB_fcmdPreset("B" "/b.il" 'cmd nil t 3 "y")
    ))
  )
  GLTf_cmdPresetsReportFieldRefresh()
  TB_assert(equal(length(TB_cmdPresetsReportField_choices) 2) "two rows")
  TB_assert(equal(car(TB_cmdPresetsReportField_choices)
    list("v" "file" "A" GLT_tb_cmdFile1 "0" "x" "x")) "row values and reminder flag")
  TB_assert(TB_cmdToggleAllButton_enabled "non-empty enables toggle all")
  TB_assert(GLTi_strEqual(TB_cmdToggleAllButton_label "Insert All to Menu")
    "not all enabled -> Insert All label")
  TB_assert(not(TB_cmdRemoveButton_enabled) "refresh clears remove")
  TB_assert(not(TB_cmdTransferButton_enabled) "refresh clears transfer")
  TB_assert(not(TB_cmdInsertToMenuButton_enabled) "refresh clears insert")
  TB_assert(not(TB_cmdRemoveFromMenuButton_enabled) "refresh clears remove-from-menu")
  ; empty presets
  TB_reset()
  GLTv_config = list(list('cmdPresets nil))
  GLTf_cmdPresetsReportFieldRefresh()
  TB_assert(eq(TB_cmdPresetsReportField_choices nil) "empty -> nil choices")
  TB_assert(not(TB_cmdToggleAllButton_enabled) "empty disables toggle all")
  TB_report("GLTf_cmdPresetsReportFieldReportSelection/Refresh")
)

procedure(TB_test_allMenuEnabled()
  let((presets)
    presets = list(
      TB_fcmdPreset("A" "/a" 'file t nil 0 "")
      TB_fcmdPreset("B" "/b" 'file t nil 0 "")
    )
    TB_assert(GLTf_cmdAllMenuEnabled(presets) "all enabled -> t")
    TB_assert(not(GLTf_cmdAllMenuEnabled(
      list(TB_fcmdPreset("A" "/a" 'file nil nil 0 "")))) "one disabled -> nil")
    TB_assert(GLTf_cmdAllMenuEnabled(nil) "empty -> t")
  )
  TB_report("GLTf_cmdAllMenuEnabled")
)

procedure(TB_test_doubleClick()
  TB_reset()
  GLTv_config = list(
    list('cmdPresets list(
      TB_fcmdPreset("T" GLT_tb_cmdFile1 'file t t 2 "same")
    ))
  )
  TB_cmdPresetsReportField_choices = list(
    list("v" "file" "T" GLT_tb_cmdFile1 "2" "same" "v"))
  GLTf_cmdPresetsReportFieldDoubleClickCB(nil 0)
  TB_assert(GLTi_strEqual(TB_cmdNameField_value "T") "doubleClick fills name")
  TB_assert(equal(TB_cmdReminderCheck_value t) "doubleClick fills reminder")
  TB_assert(GLTi_strEqual(TB_cmdCommandField_value GLT_tb_cmdFile1)
    "file type fills path")
  TB_assert(not(TB_dialogCalled('warning)) "no warning for valid row")
  TB_report("GLTf_cmdPresetsReportFieldDoubleClickCB")
)

procedure(TB_test_menuToggles()
  TB_reset()
  GLTv_config = list(
    list('cmdPresets list(
      TB_fcmdPreset("A" "/a.il" 'file nil nil 0 "")
      TB_fcmdPreset("B" "/b.il" 'file nil nil 0 "")
    ))
  )
  GLTf_cmdPresetsReportFieldRefresh()
  TB_selected_cmdPresets = list(0)
  GLTf_cmdInsertToMenuButtonCB(nil nil)
  TB_assert(GLTi_assocGet('menuEnabled car(GLTi_assocGet('cmdPresets GLTv_config)))
    "insert to menu sets selected menuEnabled")
  TB_assert(not(GLTi_assocGet('menuEnabled cadr(GLTi_assocGet('cmdPresets GLTv_config))))
    "non-selected preset unchanged")
  GLTf_cmdPresetsReportFieldRefresh()
  TB_selected_cmdPresets = list(0)
  GLTf_cmdRemoveFromMenuButtonCB(nil nil)
  TB_assert(not(GLTi_assocGet('menuEnabled car(GLTi_assocGet('cmdPresets GLTv_config))))
    "remove from menu clears selected menuEnabled")
  ; toggle all: all disabled -> all enabled, label flips
  GLTf_cmdToggleAllButtonCB(nil nil)
  let((presets)
    presets = GLTi_assocGet('cmdPresets GLTv_config)
    TB_assert(GLTi_assocGet('menuEnabled car(presets)) "toggle all enables first")
    TB_assert(GLTi_assocGet('menuEnabled cadr(presets)) "toggle all enables second")
    TB_assert(GLTi_strEqual(TB_cmdToggleAllButton_label "Remove All from Menu")
      "all enabled -> Remove All label")
  )
  GLTf_cmdToggleAllButtonCB(nil nil)
  let((presets)
    presets = GLTi_assocGet('cmdPresets GLTv_config)
    TB_assert(not(GLTi_assocGet('menuEnabled car(presets))) "toggle all disables first")
    TB_assert(not(GLTi_assocGet('menuEnabled cadr(presets))) "toggle all disables second")
    TB_assert(GLTi_strEqual(TB_cmdToggleAllButton_label "Insert All to Menu")
      "all disabled -> Insert All label")
  )
  TB_report("GLTf_cmdInsert/Remove/ToggleAll")
)

procedure(TB_test_removePreset()
  TB_reset()
  let((cmdPath)
    cmdPath = strcat(GLT_tb_tempDir "/tb_fcmd_RemoveMe.il")
    let((p) p = outfile(cmdPath "w") when(p fprintf(p "println(1)\n") close(p)))
    GLTv_config = list(
      list('cmdPresets list(
        TB_fcmdPreset("RemoveMe" cmdPath 'cmd t nil 0 "")
        TB_fcmdPreset("Keep" "/keep.il" 'file t nil 0 "")
      ))
    )
    TB_cmdPresetsReportField_choices = list(
      list("v" "cmd" "RemoveMe" cmdPath "0" "" "x")
      list("v" "file" "Keep" "/keep.il" "0" "" "x"))
    TB_selected_cmdPresets = list(0)
    GLTf_cmdRemoveButtonCB(nil nil)
    let((presets)
      presets = GLTi_assocGet('cmdPresets GLTv_config)
      TB_assert(equal(length(presets) 1) "selected preset removed")
      TB_assert(GLTi_strEqual(GLTi_assocGet('name car(presets)) "Keep") "other preset kept")
      TB_assert(isFile(cmdPath) "cmd-type preset file retained until Submit")
      TB_assert(member(cmdPath GLTv_pendingDeleteFiles) "removed cmd path queued for Submit")
    )
    GLTv_pendingDeleteFiles = nil
    when(isFile(cmdPath) deleteFile(cmdPath))
  )
  TB_report("GLTf_cmdRemoveButtonCB")
)

procedure(TB_test_transferToSkill()
  TB_reset()
  GLTv_config = list(
    list('cmdPresets list(
      TB_fcmdPreset("T" GLT_tb_cmdFile1 'file t nil 0 "")
      TB_fcmdPreset("U" "/u.il" 'file t nil 0 "")
    ))
    list('skillScripts nil)
  )
  TB_cmdPresetsReportField_choices = list(
    list("v" "file" "T" GLT_tb_cmdFile1 "0" "" "x")
    list("v" "file" "U" "/u.il" "0" "" "x"))
  TB_selected_cmdPresets = list(0)
  TB_skillRefresh_called = nil
  GLTf_cmdTransferButtonCB(nil nil)
  let((scripts presets)
    scripts = GLTi_assocGet('skillScripts GLTv_config)
    presets = GLTi_assocGet('cmdPresets GLTv_config)
    TB_assert(equal(length(scripts) 1) "selected path copied to skillScripts")
    TB_assert(GLTi_strEqual(GLTi_assocGet('path car(scripts)) GLT_tb_cmdFile1)
      "transferred path correct")
    TB_assert(equal(GLTi_assocGet('enabled car(scripts)) t) "transferred script enabled")
    TB_assert(equal(length(presets) 2) "original CMD preset kept (SPEC r5)")
    TB_assert(equal(length(GLTi_assocGet('cmdPresets GLTv_config)) 2) "cmdPresets kept")
    TB_assert(TB_skillRefresh_called "skill report refreshed")
  )
  ; duplicate transfer: existing skillScripts has same path → skipped and dialog
  TB_reset()
  GLTv_config = list(
    list('cmdPresets list(TB_fcmdPreset("T" GLT_tb_cmdFile1 'file t nil 0 "")))
    list('skillScripts list(list(list('enabled t) list('name "tb_fcmd_1.il") list('path GLT_tb_cmdFile1))))
  )
  TB_cmdPresetsReportField_choices = list(
    list("v" "file" "T" GLT_tb_cmdFile1 "0" "" "x"))
  TB_selected_cmdPresets = list(0)
  GLTf_cmdTransferButtonCB(nil nil)
  TB_assert(GLTi_strEqual(TB_lastDialogTitle('info) "Move to Skill") "duplicate -> info dialog")
  TB_assert(equal(length(GLTi_assocGet('skillScripts GLTv_config)) 1) "duplicate not added")
  TB_assert(equal(length(GLTi_assocGet('cmdPresets GLTv_config)) 1) "preset kept on duplicate")
  TB_report("GLTf_cmdTransferButtonCB")
)

procedure(TB_test_pendingPathIdentity()
  printf("--- TB_test_pendingPathIdentity ---\n")
  TB_reset()
  GLTv_config = list(
    list('cmdPresets list(
      TB_fcmdPreset("foo" "./foo.il" 'cmd t nil 0 "")
    ))
  )
  TB_assert(GLTf_cmdPresetPathReferenced("./foo.il") "pending path ./foo.il referenced")
  TB_assert(GLTf_cmdPresetPathReferenced("foo.il") "pending path foo.il referenced")
  GLTv_pendingDeleteFiles = list("foo.il")
  GLTf_cmdPrunePendingDeleteFiles()
  TB_assert(eq(GLTv_pendingDeleteFiles nil) "identity compare prunes ./a.il vs a.il")
  TB_report("f_cmd_management(pending identity)")
)

procedure(TB_test_refreshButton()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  let((mtimeResult curMtime)
    mtimeResult = GLTi_getFileModifiedTime(GLT_tb_cmdFile1)
    curMtime = if(car(mtimeResult) then caddr(mtimeResult) else "")
    TB_assert(neq(curMtime "") "fixture file has mtime")
    GLTv_config = list(
      list('cmdPresets list(
        TB_fcmdPreset("A" GLT_tb_cmdFile1 'file t nil 5 "old-mtime")
      ))
    )
    GLTf_cmdRefreshButtonCB(nil nil)
    let((preset)
      preset = car(GLTi_assocGet('cmdPresets GLTv_config))
      TB_assert(equal(GLTi_assocGet('executionCount preset) 0) "mtime change resets count")
      TB_assert(GLTi_strEqual(GLTi_assocGet('lastModifiedTime preset) curMtime) "mtime updated")
    )
    ; mtime unchanged -> count preserved
    GLTv_config = list(
      list('cmdPresets list(
        TB_fcmdPreset("A" GLT_tb_cmdFile1 'file t nil 7 curMtime)
      ))
    )
    GLTf_cmdRefreshButtonCB(nil nil)
    TB_assert(equal(GLTi_assocGet('executionCount car(GLTi_assocGet('cmdPresets GLTv_config))) 7)
      "unchanged mtime preserves count")
  )
  TB_report("GLTf_cmdRefreshButtonCB")
)

;; ===================================================================
;; Add 三种模式
;; ===================================================================

procedure(TB_test_addButtonModes()
  ; single file
  TB_reset()
  GLTv_config = TB_fcmdConfig()
  TB_cmdCommandField_value = GLT_tb_cmdFile1
  TB_cmdNameField_value = "SingleA"
  GLTf_cmdAddButtonCB(nil nil)
  let((presets)
    presets = GLTi_assocGet('cmdPresets GLTv_config)
    TB_assert(equal(length(presets) 1) "single-file add creates preset")
    TB_assert(GLTi_strEqual(GLTi_assocGet('name car(presets)) "SingleA") "single-file name")
    TB_assert(eq(GLTi_assocGet('type car(presets)) 'file) "single-file type")
  )
  TB_assert(neq(TB_cmdHintLabel_value "") "single-file add sets hint")
  ; command mode
  TB_reset()
  GLTv_config = TB_fcmdConfig()
  GLTv_config = GLTi_assocSet('cmdSavePath "/saved/cmd/" GLTv_config)
  TB_cmdSavePathField_value = GLT_tb_tempDir
  TB_cmdCommandField_value = "println(1)"
  TB_cmdNameField_value = "TBFCmdA"
  GLTf_cmdAddButtonCB(nil nil)
  let((presets)
    presets = GLTi_assocGet('cmdPresets GLTv_config)
    TB_assert(equal(length(presets) 1) "command add creates preset")
    TB_assert(eq(GLTi_assocGet('type car(presets)) 'cmd) "command type=cmd")
    TB_assert(GLTi_strEqual(GLTi_assocGet('name car(presets)) "TBFCmdA") "command name")
    TB_assert(GLTi_strEqual(GLTi_assocGet('path car(presets))
      strcat(GLT_tb_tempDir "/TBFCmdA.il")) "command uses current IL Save Path field")
  )
  when(isFile(strcat(GLT_tb_tempDir "/TBFCmdA.il")) deleteFile(strcat(GLT_tb_tempDir "/TBFCmdA.il")))
  ; multi-file with empty name
  TB_reset()
  GLTv_config = TB_fcmdConfig()
  TB_cmdCommandField_value = strcat(GLT_tb_cmdFile1 "\n" GLT_tb_cmdFile2)
  TB_cmdNameField_value = ""
  GLTf_cmdAddButtonCB(nil nil)
  TB_assert(equal(length(GLTi_assocGet('cmdPresets GLTv_config)) 2) "multi-file adds 2 presets")
  ; multi-file with non-empty name declares prompt; decline cancels
  TB_reset()
  GLTv_config = TB_fcmdConfig()
  TB_cmdCommandField_value = strcat(GLT_tb_cmdFile1 "\n" GLT_tb_cmdFile2)
  TB_cmdNameField_value = "ShouldIgnore"
  TB_setDialogAnswer(nil)
  GLTf_cmdAddButtonCB(nil nil)
  TB_assert(GLTi_strEqual(TB_lastDialogTitle('yesno) "Name Will Be Ignored") "multi-file name prompt")
  TB_assert(eq(GLTi_assocGet('cmdPresets GLTv_config) nil) "declined multi-file adds none")
  ; empty content
  TB_reset()
  GLTv_config = TB_fcmdConfig()
  TB_cmdCommandField_value = ""
  GLTf_cmdAddButtonCB(nil nil)
  TB_assert(GLTi_strEqual(TB_cmdHintLabel_value "Command is required") "empty content rejected")
  ; command mode with empty name
  TB_reset()
  GLTv_config = TB_fcmdConfig()
  TB_cmdSavePathField_value = GLT_tb_tempDir
  TB_cmdCommandField_value = "println(2)"
  TB_cmdNameField_value = ""
  GLTf_cmdAddButtonCB(nil nil)
  TB_assert(GLTi_strEqual(TB_cmdHintLabel_value "Name is required") "command mode requires name")
  TB_report("GLTf_cmdAddButtonCB")
)

procedure(TB_run_cmd_management()
  printf("\n########## f_cmd_management tests ##########\n")
  TB_test_cmdSavePathCallbacks()
  TB_test_nameAndCommandCallbacks()
  TB_test_classifyAndBuildHelpers()
  TB_test_cmdRunButtonCB()
  TB_test_reportSelectionRefresh()
  TB_test_allMenuEnabled()
  TB_test_doubleClick()
  TB_test_menuToggles()
  TB_test_removePreset()
  TB_test_pendingPathIdentity()
  TB_test_transferToSkill()
  TB_test_refreshButton()
  TB_test_addButtonModes()
  TB_report("f_cmd_management")
)

TB_run_cmd_management()
