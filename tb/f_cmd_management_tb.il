;; ===================================================================
;; f_cmd_management_tb.il — Page3 全业务场景测试
;; 覆盖 26 个 active 函数。后端函数不 mock，使用真实文件和磁盘操作。
;; ===================================================================

GLT_tb_envRoot = "/share/jtliu/GLT_env"
GLT_tb_tempDir = strcat(GLT_tb_envRoot "/temp")
GLT_tb_cmdFile1 = strcat(GLT_tb_tempDir "/tb_cmd_1.il")
GLT_tb_cmdFile2 = strcat(GLT_tb_tempDir "/tb_cmd_2.il")
GLT_tb_missing = strcat(GLT_tb_tempDir "/tb_missing_XZ3QK.il")

; 创建测试文件
let((p)
  p = outfile(GLT_tb_cmdFile1 "w")
  when(p fprintf(p "println(\"cmd1\")\n") close(p))
  p = outfile(GLT_tb_cmdFile2 "w")
  when(p fprintf(p "println(\"cmd2\")\n") close(p))
  when(isFile(GLT_tb_missing) deleteFile(GLT_tb_missing))
)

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
unless(boundp('GLTi_getFileModifiedTime)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_file_io.il"))
)
unless(boundp('GLTi_buildAutoName)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_cmd_support.il"))
)
unless(boundp('GLTi_addSingleFileCmd)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_cmd.il"))
)
unless(boundp('GLTi_writeLog)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_log.il"))
)

;; 日志环境（b_cmd.il 中 executeFile 新增 writeLog 调用所需）
GLT_tb_cmd_logPath = strcat(GLT_tb_tempDir "/tb_cmd_log.txt")
when(boundp('GLTv_config)
  GLTv_config = GLTi_assocSet('logConfig
    list(
      list('logFilePath strcat(GLT_tb_envRoot "/temp/tb_fcmd_log.txt"))
      list('logToFile t)
      list('logToCIW nil)
      list('maxLogLines 0)
      list('GLT_debug t)
    )
    GLTv_config
  )
)
GLTv_logLineCount = nil

loadi(strcat(GLT_tb_envRoot "/src/frontend/f_widget_wrappers.il"))
load(strcat(GLT_tb_envRoot "/tb/tb_util.il"))
loadi(strcat(GLT_tb_envRoot "/src/frontend/f_cmd_management.il"))

;; stub: choices 读取 — TB 环境无真实 ReportField widget
procedure(GLTf_cmdPresetsReportFieldGetChoices()
  if(boundp('TB_cmdChoices) && TB_cmdChoices then TB_cmdChoices
  else
    let((presets data)
      presets = GLTi_assocGet('cmdPresets GLTv_config)
      data = nil
      foreach(p presets
        data = append1(data list(
          if(nth(3 p) then "v" else "x")
          if(nth(2 p) == 'cmd then "cmd" else "file")
          nth(0 p) nth(1 p)
          sprintf(nil "%d" nth(5 p)) nth(6 p)
          if(nth(4 p) then "v" else "x"))))
      data
    )
  )
)

;; stub: cmdTransferButton 会调 f_skill_management 的报表刷新，本 TB 不加载完整 skill 模块
unless(boundp('GLTf_skillReportFieldRefresh)
  procedure(GLTf_skillReportFieldRefresh()
    t
  )
)

;; ===================================================================
;; 入口
;; ===================================================================

procedure(TB_run_cmd_management()
  printf("\n########## f_cmd_management tests ##########\n")
  printf("TB_BUILD 2026-06-12 00:00:00\n")

  printf("\n--- 优 functions ---\n")
  TB_test_cmdCommandFieldChangedCB()
  TB_test_buildRemainingContent()
  TB_test_cmdAllMenuEnabled()
  TB_test_classifyCmdMode()
  TB_test_buildAddOpts()

  printf("\n--- cmdGetSelectedPresets ---\n")
  TB_test_cmdGetSelectedPresets_normal()
  TB_test_cmdGetSelectedPresets_sorted()

  printf("\n--- cmdSavePathField ---\n")
  TB_test_cmdSavePathFieldChangedCB()
  TB_test_cmdSavePathFieldBlurCB_valid()
  TB_test_cmdSavePathFieldBlurCB_invalid()

  printf("\n--- cmdSavePathHintLabel ---\n")
  TB_test_cmdSavePathHintLabelRefresh_all()

  printf("\n--- cmdNameField ---\n")
  TB_test_cmdNameFieldChangedCB_valid()
  TB_test_cmdNameFieldChangedCB_filter()

  printf("\n--- cmdHintLabel ---\n")
  TB_test_cmdHintLabelRefresh()

  printf("\n--- cmdRunButton ---\n")
  TB_test_cmdRunButtonCB_empty()
  TB_test_cmdRunButtonCB_expr_ok()
  TB_test_cmdRunButtonCB_expr_fail()
  TB_test_cmdRunButtonCB_file_ok()
  TB_test_cmdRunButtonCB_file_fail()
  TB_test_cmdRunButtonCB_file_mixed()

  printf("\n--- cmdAddButton: singleFile ---\n")
  TB_test_singleFile_success()
  TB_test_singleFile_missing_yes()
  TB_test_singleFile_missing_no()
  TB_test_singleFile_nameConflict_overwrite()
  TB_test_singleFile_pathConflict_rename()

  printf("\n--- cmdAddButton: multiFile ---\n")
  TB_test_multiFile_allSuccess()
  TB_test_multiFile_partialSuccess()
  TB_test_multiFile_allFail()

  printf("\n--- cmdAddButton: command ---\n")
  TB_test_command_noName()
  TB_test_command_success()
  TB_test_command_nameConflict_overwrite()

  printf("\n--- cmdRemoveButton ---\n")
  TB_test_cmdRemoveButtonCB_selected()
  TB_test_cmdRemoveButtonCB_none()
  TB_test_cmdRemoveButtonCB_sorted()

  printf("\n--- cmdPresetsReportField ---\n")
  TB_test_cmdPresetsReportFieldSelectionCB()
  TB_test_cmdPresetsReportFieldDoubleClickCB()
  TB_test_cmdPresetsReportFieldRefresh()
  TB_test_cmdPresetsReportFieldRefresh_empty()

  printf("\n--- cmdRefreshButton ---\n")
  TB_test_cmdRefreshButtonCB()

  printf("\n--- menu buttons ---\n")
  TB_test_cmdInsertToMenuButtonCB()
  TB_test_cmdRemoveFromMenuButtonCB()
  TB_test_cmdToggleAllButtonCB()

  printf("\n--- cmdTransferButton ---\n")
  TB_test_cmdTransferButtonCB()
  printf("\n")
)

;; ===================================================================
;; 优 functions
;; ===================================================================

procedure(TB_test_cmdCommandFieldChangedCB()
  TB_reset()
  TB_assert(eq(GLTf_cmdCommandFieldChangedCB() t) "empty callback -> t")
  TB_report("GLTf_cmdCommandFieldChangedCB")
)

procedure(TB_test_buildRemainingContent()
  TB_reset()
  let((r)
    r = GLTf_buildRemainingContent(list("f1") list("n1") list("p1"))
    TB_assert(neq(pcreMatchp("f1" r) nil) "fileNotFound contains f1")
    TB_assert(neq(pcreMatchp("n1" r) nil) "nameConflict contains n1")
    TB_assert(neq(pcreMatchp("p1" r) nil) "pathConflict contains p1")
  )
  TB_assert(GLTi_strEqual(GLTf_buildRemainingContent(nil nil nil) "") "all nil -> empty")
  TB_report("GLTf_buildRemainingContent")
)

procedure(TB_test_cmdAllMenuEnabled()
  TB_reset()
  let((presets)
    presets = list(list("A" "/a" 'file t nil 0 "") list("B" "/b" 'file t nil 0 ""))
    TB_assert(GLTf_cmdAllMenuEnabled(presets) "all t -> t")
    presets = list(list("A" "/a" 'file nil nil 0 "") list("B" "/b" 'file t nil 0 ""))
    TB_assert(not(GLTf_cmdAllMenuEnabled(presets)) "one nil -> nil")
  )
  TB_report("GLTf_cmdAllMenuEnabled")
)

procedure(TB_test_classifyCmdMode()
  TB_reset()
  TB_assert(eq(GLTf_classifyCmdMode("/test/file.il") 'singleFile) "one line .il -> singleFile")
  TB_assert(eq(GLTf_classifyCmdMode("println(\"hello\")") 'command) "code -> command")
  TB_assert(eq(GLTf_classifyCmdMode(strcat(GLT_tb_cmdFile1 "\n" GLT_tb_cmdFile2)) 'multiFile) "two lines .il -> multiFile")
  TB_report("GLTf_classifyCmdMode")
)

procedure(TB_test_buildAddOpts()
  TB_reset()
  let((opts)
    opts = GLTf_buildAddOpts(t nil)
    TB_assert(cadr(assoc('validateFileExistence opts)) "validate=t passed")
    TB_assert(eq(cadr(assoc('action opts)) nil) "action=nil passed")
    opts = GLTf_buildAddOpts(nil 'overwrite)
    TB_assert(not(cadr(assoc('validateFileExistence opts))) "validate=nil passed")
    TB_assert(eq(cadr(assoc('action opts)) 'overwrite) "action=overwrite passed")
  )
  TB_report("GLTf_buildAddOpts")
)

;; ===================================================================
;; cmdSavePathField
;; ===================================================================

procedure(TB_test_cmdSavePathFieldChangedCB()
  TB_reset()
  TB_cmdSavePathField_value = "/test/cmd"
  GLTv_config = list(list('cmdSavePath "/saved/cmd"))
  GLTf_cmdSavePathFieldChangedCB(nil nil "/test/cmd" nil)
  TB_assert(neq(TB_cmdSavePathHintLabel_value "") "changedCB set hint label")
  TB_report("GLTf_cmdSavePathFieldChangedCB")
)

procedure(TB_test_cmdSavePathFieldBlurCB_valid()
  TB_reset()
  TB_cmdSavePathField_value = "/test/cmd"
  GLTv_config = list(list('cmdSavePath "/saved/cmd"))
  GLTf_cmdSavePathFieldBlurCB(nil nil)
  TB_assert(GLTi_strEqual(TB_cmdSavePathField_value "/test/cmd/") "valid -> append trailing slash")
  TB_report("GLTf_cmdSavePathFieldBlurCB(valid)")
)

procedure(TB_test_cmdSavePathFieldBlurCB_invalid()
  TB_reset()
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  GLTv_logLineCount = nil
  GLTv_config = list(
    list('cmdSavePath "/saved/cmd")
    list('logConfig list(
      list('logFilePath GLT_tb_cmd_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0) list('GLT_debug t))))
  TB_cmdSavePathField_value = "bad"
  GLTf_cmdSavePathFieldBlurCB(nil nil)
  TB_assert(GLTi_strEqual(TB_cmdSavePathField_value "/saved/cmd") "invalid -> fallback to saved")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_cmd_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "CMD save path invalid, reverted to saved:") "log: CMD save path invalid")
  )
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  TB_report("GLTf_cmdSavePathFieldBlurCB(invalid)")
)

;; ===================================================================
;; cmdSavePathHintLabel
;; ===================================================================

procedure(TB_test_cmdSavePathHintLabelRefresh_all()
  TB_reset()
  GLTf_cmdSavePathHintLabelRefresh("" "/saved")
  TB_assert(GLTi_strEqual(TB_cmdSavePathHintLabel_value "Empty") "empty -> Empty")
  GLTf_cmdSavePathHintLabelRefresh("/same" "/same")
  TB_assert(GLTi_strEqual(TB_cmdSavePathHintLabel_value "") "same valid -> blank")
  GLTf_cmdSavePathHintLabelRefresh("/new" "/old")
  TB_assert(GLTi_strEqual(TB_cmdSavePathHintLabel_value "Save required") "diff valid -> Save required")
  TB_report("GLTf_cmdSavePathHintLabelRefresh(all)")
)

;; ===================================================================
;; cmdNameField
;; ===================================================================

procedure(TB_test_cmdNameFieldChangedCB_valid()
  TB_reset()
  TB_cmdNameField_value = "validName"
  TB_assert(eq(GLTf_cmdNameFieldChangedCB(nil nil "validName" nil) t) "valid name returns t")
  TB_report("GLTf_cmdNameFieldChangedCB(valid)")
)

procedure(TB_test_cmdNameFieldChangedCB_filter()
  TB_reset()
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  GLTv_logLineCount = nil
  GLTv_config = list(list('logConfig list(
    list('logFilePath GLT_tb_cmd_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0) list('GLT_debug t))))
  TB_assert(eq(GLTf_cmdNameFieldChangedCB(nil nil "bad$name" nil) nil) "invalid chars rejected -> nil")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_cmd_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "Invalid CMD name rejected: bad$name") "log: Invalid CMD name rejected")
  )
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  TB_report("GLTf_cmdNameFieldChangedCB(invalid)")
)

;; ===================================================================
;; cmdHintLabel
;; ===================================================================

procedure(TB_test_cmdHintLabelRefresh()
  TB_reset()
  GLTf_cmdHintLabelRefresh("test hint")
  TB_assert(GLTi_strEqual(TB_cmdHintLabel_value "test hint") "hint set")
  TB_report("GLTf_cmdHintLabelRefresh")
)

;; ===================================================================
;; cmdRunButton: 真实 executeExpr / executeFile
;; ===================================================================

procedure(TB_test_cmdRunButtonCB_empty()
  TB_reset()
  TB_cmdCommandField_value = ""
  GLTf_cmdRunButtonCB(nil nil)
  TB_assert(GLTi_strEqual(TB_cmdHintLabel_value "Command is required") "empty -> hint")
  TB_report("GLTf_cmdRunButtonCB(empty)")
)

procedure(TB_test_cmdRunButtonCB_expr_ok()
  TB_reset()
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  GLTv_logLineCount = nil
  GLTv_config = list(list('logConfig list(
    list('logFilePath GLT_tb_cmd_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0) list('GLT_debug t))))
  TB_cmdCommandField_value = "3"
  GLTf_cmdRunButtonCB(nil nil)
  TB_assert(GLTi_strEqual(TB_cmdHintLabel_value "Execution completed, check CIW for result") "expr ok -> hint")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_cmd_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "CMD Run (command) =>") "log: CMD Run (command) =>")
  )
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  TB_report("GLTf_cmdRunButtonCB(expr_ok)")
)

procedure(TB_test_cmdRunButtonCB_expr_fail()
  TB_reset()
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  GLTv_logLineCount = nil
  GLTv_config = list(list('logConfig list(
    list('logFilePath GLT_tb_cmd_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0) list('GLT_debug t))))
  TB_cmdCommandField_value = "<<<bad syntax>>>"
  GLTf_cmdRunButtonCB(nil nil)
  TB_assert(GLTi_strEqual(TB_cmdHintLabel_value "Execution failed, check CIW for details") "expr fail -> hint")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_cmd_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "CMD Run (command) failed:") "log: CMD Run (command) failed")
  )
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  TB_report("GLTf_cmdRunButtonCB(expr_fail)")
)

procedure(TB_test_cmdRunButtonCB_file_ok()
  TB_reset()
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  GLTv_logLineCount = nil
  GLTv_config = list(list('logConfig list(
    list('logFilePath GLT_tb_cmd_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0) list('GLT_debug t))))
  TB_cmdCommandField_value = GLT_tb_cmdFile1
  GLTf_cmdRunButtonCB(nil nil)
  TB_assert(GLTi_strEqual(TB_cmdHintLabel_value "1 succeeded, 0 failed") "file ok -> hint")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_cmd_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "CMD Run (file):") "log: CMD Run (file)")
  )
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  TB_report("GLTf_cmdRunButtonCB(file_ok)")
)

procedure(TB_test_cmdRunButtonCB_file_fail()
  TB_reset()
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  GLTv_logLineCount = nil
  GLTv_config = list(list('logConfig list(
    list('logFilePath GLT_tb_cmd_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0) list('GLT_debug t))))
  TB_cmdCommandField_value = GLT_tb_missing
  GLTf_cmdRunButtonCB(nil nil)
  TB_assert(GLTi_strEqual(TB_cmdHintLabel_value "0 succeeded, 1 failed, check CIW for details") "file fail -> hint")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_cmd_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "CMD Run (file):") "log: CMD Run (file)")
  )
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  TB_report("GLTf_cmdRunButtonCB(file_fail)")
)

procedure(TB_test_cmdRunButtonCB_file_mixed()
  TB_reset()
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  GLTv_logLineCount = nil
  GLTv_config = list(list('logConfig list(
    list('logFilePath GLT_tb_cmd_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0) list('GLT_debug t))))
  TB_cmdCommandField_value = strcat(GLT_tb_cmdFile1 "\n" GLT_tb_missing)
  GLTf_cmdRunButtonCB(nil nil)
  TB_assert(GLTi_strEqual(TB_cmdHintLabel_value "1 succeeded, 1 failed, check CIW for details") "mixed -> hint")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_cmd_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "CMD Run (file):") "log: CMD Run (file)")
  )
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  TB_report("GLTf_cmdRunButtonCB(file_mixed)")
)

;; ===================================================================
;; cmdAddButton: 单行文件 — 走真实 GLTi_addSingleFileCmd
;; ===================================================================

procedure(TB_test_singleFile_success()
  TB_reset()
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  GLTv_logLineCount = nil
  TB_cmdCommandField_value = GLT_tb_cmdFile1
  TB_cmdNameField_value = "TestCmd"
  TB_cmdReminderCheck_value = t
  GLTv_config = list(
    list('cmdPresets list())
    list('logConfig list(
      list('logFilePath GLT_tb_cmd_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0) list('GLT_debug t))))
  GLTf_cmdAddButtonCB(nil nil)
  TB_assert(eq(length(GLTi_assocGet('cmdPresets GLTv_config)) 1) "singleFile -> presets updated")
  TB_assert(neq(TB_cmdHintLabel_value "") "singleFile -> hint non-empty")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_cmd_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "CMD add (singleFile) ok") "log: CMD add (singleFile) ok")
    TB_assert(index(logContent "CMD added:") "log: CMD added")
  )
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  TB_report("GLTf_cmdAddButtonCB(singleFile_success)")
)

procedure(TB_test_singleFile_missing_yes()
  TB_reset()
  TB_cmdCommandField_value = GLT_tb_missing
  GLTv_config = list(list('cmdPresets list()))
  TB_setDialogAnswer(t)  ; click yes -> should add preset (retry with validate=nil)
  GLTf_cmdAddButtonCB(nil nil)
  TB_assert(TB_dialogCalled('yesno) "missing file -> yesno dialog")
  TB_assert(GLTi_strEqual(TB_lastDialogTitle('yesno) "File Not Found") "yesno title=File Not Found")
  TB_assert(GLTi_strStartsWith(TB_lastDialogMessage('yesno) "File does not exist") "yesno msg含原因")
  TB_assert(eq(length(GLTi_assocGet('cmdPresets GLTv_config)) 1) "yes -> preset actually added")
  TB_report("GLTf_cmdAddButtonCB(singleFile_missing_yes)")
)

procedure(TB_test_singleFile_missing_no()
  TB_reset()
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  GLTv_logLineCount = nil
  TB_cmdCommandField_value = GLT_tb_missing
  GLTv_config = list(
    list('cmdPresets list())
    list('logConfig list(
      list('logFilePath GLT_tb_cmd_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0) list('GLT_debug t))))
  TB_setDialogAnswer(nil)
  GLTf_cmdAddButtonCB(nil nil)
  TB_assert(TB_dialogCalled('yesno) "missing file -> yesno dialog")
  TB_assert(GLTi_strEqual(TB_lastDialogTitle('yesno) "File Not Found") "yesno title=File Not Found")
  TB_assert(eq(length(GLTi_assocGet('cmdPresets GLTv_config)) 0) "no -> unchanged")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_cmd_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "CMD add (singleFile) failed") "log: CMD add (singleFile) failed")
  )
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  TB_report("GLTf_cmdAddButtonCB(singleFile_missing_no)")
)

procedure(TB_test_singleFile_nameConflict_overwrite()
  TB_reset()
  ; 先加一个，再同 name 加另一个 → 名称冲突
  TB_cmdCommandField_value = GLT_tb_cmdFile1
  TB_cmdNameField_value = "SameName"
  GLTv_config = list(list('cmdPresets list()))
  GLTf_cmdAddButtonCB(nil nil)  ; first add succeeds
  TB_cmdCommandField_value = GLT_tb_cmdFile2
  TB_cmdNameField_value = "SameName"
  TB_setDialogAnswer(t)  ; click overwrite
  GLTf_cmdAddButtonCB(nil nil)
  TB_assert(TB_dialogCalled('okcancel) "name conflict -> okcancel dialog")
  TB_assert(eq(length(GLTi_assocGet('cmdPresets GLTv_config)) 1) "overwrite -> still 1 preset")
  TB_report("GLTf_cmdAddButtonCB(singleFile_nameConflict_overwrite)")
)

procedure(TB_test_singleFile_pathConflict_rename()
  TB_reset()
  TB_cmdCommandField_value = GLT_tb_cmdFile1
  TB_cmdNameField_value = "Name1"
  GLTv_config = list(list('cmdPresets list()))
  GLTf_cmdAddButtonCB(nil nil)
  ; 同一文件，不同名字 → 路径冲突
  TB_cmdCommandField_value = GLT_tb_cmdFile1
  TB_cmdNameField_value = "Name2"
  TB_setDialogAnswer(t)  ; click rename
  GLTf_cmdAddButtonCB(nil nil)
  TB_assert(TB_dialogCalled('okcancel) "path conflict -> okcancel dialog")
  TB_report("GLTf_cmdAddButtonCB(singleFile_pathConflict_rename)")
)

;; ===================================================================
;; cmdAddButton: 多行文件
;; ===================================================================

procedure(TB_test_multiFile_allSuccess()
  TB_reset()
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  GLTv_logLineCount = nil
  TB_cmdCommandField_value = strcat(GLT_tb_cmdFile1 "\n" GLT_tb_cmdFile2)
  GLTv_config = list(
    list('cmdPresets list())
    list('logConfig list(
      list('logFilePath GLT_tb_cmd_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0) list('GLT_debug t))))
  GLTf_cmdAddButtonCB(nil nil)
  TB_assert(eq(length(GLTi_assocGet('cmdPresets GLTv_config)) 2) "two files -> two presets")
  TB_assert(neq(TB_cmdHintLabel_value "") "multiFile -> hint non-empty")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_cmd_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "CMD add (multiFile): 2 lines") "log: CMD add (multiFile) 2 lines")
    TB_assert(index(logContent "Multi-file add:") "log: Multi-file add")
  )
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  TB_report("GLTf_cmdAddButtonCB(multiFile_allSuccess)")
)

procedure(TB_test_multiFile_partialSuccess()
  TB_reset()
  TB_cmdCommandField_value = strcat(GLT_tb_cmdFile1 "\n" GLT_tb_missing)
  GLTv_config = list(list('cmdPresets list()))
  GLTf_cmdAddButtonCB(nil nil)
  TB_assert(eq(length(GLTi_assocGet('cmdPresets GLTv_config)) 1) "one found, one missing -> 1 added")
  TB_report("GLTf_cmdAddButtonCB(multiFile_partialSuccess)")
)

procedure(TB_test_multiFile_allFail()
  TB_reset()
  TB_cmdCommandField_value = strcat(GLT_tb_missing "\n" strcat(GLT_tb_tempDir "/also_missing.il"))
  GLTv_config = list(list('cmdPresets list()))
  GLTf_cmdAddButtonCB(nil nil)
  TB_assert(eq(length(GLTi_assocGet('cmdPresets GLTv_config)) 0) "all missing -> 0 added")
  TB_report("GLTf_cmdAddButtonCB(multiFile_allFail)")
)

;; ===================================================================
;; cmdAddButton: 命令模式
;; ===================================================================

procedure(TB_test_command_noName()
  TB_reset()
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  GLTv_logLineCount = nil
  TB_cmdCommandField_value = "println(1)"
  TB_cmdNameField_value = ""
  GLTv_config = list(
    list('cmdPresets list()) list('cmdSavePath GLT_tb_tempDir)
    list('logConfig list(
      list('logFilePath GLT_tb_cmd_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0) list('GLT_debug t))))
  GLTf_cmdAddButtonCB(nil nil)
  TB_assert(GLTi_strEqual(TB_cmdHintLabel_value "Name is required") "no name -> hint")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_cmd_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "CMD add (command) rejected: name required") "log: command rejected")
  )
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  TB_report("GLTf_cmdAddButtonCB(command_noName)")
)

procedure(TB_test_command_success()
  TB_reset()
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  GLTv_logLineCount = nil
  TB_cmdCommandField_value = "println(123)"
  TB_cmdNameField_value = "MyCmd"
  GLTv_config = list(
    list('cmdPresets list()) list('cmdSavePath GLT_tb_tempDir)
    list('logConfig list(
      list('logFilePath GLT_tb_cmd_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0) list('GLT_debug t))))
  GLTf_cmdAddButtonCB(nil nil)
  TB_assert(eq(length(GLTi_assocGet('cmdPresets GLTv_config)) 1) "command -> presets updated")
  TB_assert(neq(TB_cmdHintLabel_value "") "command -> hint non-empty")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_cmd_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "CMD add (command) ok") "log: CMD add (command) ok")
    TB_assert(index(logContent "Command CMD added:") "log: Command CMD added")
  )
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  TB_report("GLTf_cmdAddButtonCB(command_success)")
)

procedure(TB_test_command_nameConflict_overwrite()
  TB_reset()
  TB_cmdCommandField_value = "println(1)"
  TB_cmdNameField_value = "DupCmd"
  GLTv_config = list(list('cmdPresets list()) list('cmdSavePath GLT_tb_tempDir))
  GLTf_cmdAddButtonCB(nil nil)
  ; 同名再添加 → 名称冲突
  TB_cmdCommandField_value = "println(2)"
  TB_cmdNameField_value = "DupCmd"
  TB_setDialogAnswer(t)  ; click overwrite
  GLTf_cmdAddButtonCB(nil nil)
  TB_assert(TB_dialogCalled('okcancel) "name conflict -> okcancel")
  TB_assert(eq(length(GLTi_assocGet('cmdPresets GLTv_config)) 1) "overwrite -> still 1")
  TB_report("GLTf_cmdAddButtonCB(command_nameConflict_overwrite)")
)

;; ===================================================================
;; removeButton
;; ===================================================================

procedure(TB_test_cmdRemoveButtonCB_selected()
  TB_reset()
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  GLTv_logLineCount = nil
  TB_selected_cmdPresets = list(0)
  GLTv_config = list(
    list('cmdPresets list(list("T" GLT_tb_cmdFile1 'file t nil 0 "") list("B" GLT_tb_cmdFile2 'file t nil 0 "")))
    list('logConfig list(
      list('logFilePath GLT_tb_cmd_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0) list('GLT_debug t))))
  GLTf_cmdRemoveButtonCB(nil nil)
  TB_assert(eq(length(GLTi_assocGet('cmdPresets GLTv_config)) 1) "selected -> removed")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_cmd_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "CMD removed: 1") "log: CMD removed: 1")
  )
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  TB_report("GLTf_cmdRemoveButtonCB(selected)")
)

procedure(TB_test_cmdRemoveButtonCB_none()
  TB_reset()
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  GLTv_logLineCount = nil
  TB_selected_cmdPresets = nil
  GLTv_config = list(
    list('cmdPresets list(list("T" GLT_tb_cmdFile1 'file t nil 0 "")))
    list('logConfig list(
      list('logFilePath GLT_tb_cmd_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0) list('GLT_debug t))))
  GLTf_cmdRemoveButtonCB(nil nil)
  TB_assert(eq(length(GLTi_assocGet('cmdPresets GLTv_config)) 1) "none -> unchanged")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_cmd_logPath)
    logContent = caddr(logResult)
    TB_assert(not(index(logContent "CMD removed")) "log: no CMD removed when none selected")
  )
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  TB_report("GLTf_cmdRemoveButtonCB(none)")
)

;; ===================================================================
;; cmdPresetsReportField
;; ===================================================================

procedure(TB_test_cmdPresetsReportFieldSelectionCB()
  TB_reset()
  TB_selected_cmdPresets = list(0)
  GLTf_cmdPresetsReportFieldSelectionCB(nil nil)
  TB_assert(TB_cmdRemoveButton_enabled "selected -> enable remove")
  TB_assert(TB_cmdTransferButton_enabled "selected -> enable transfer")
  TB_assert(TB_cmdInsertToMenuButton_enabled "selected -> enable insert to menu")
  TB_assert(TB_cmdRemoveFromMenuButton_enabled "selected -> enable remove from menu")
  TB_selected_cmdPresets = nil
  GLTf_cmdPresetsReportFieldSelectionCB(nil nil)
  TB_assert(not(TB_cmdRemoveButton_enabled) "none -> disable remove")
  TB_assert(not(TB_cmdTransferButton_enabled) "none -> disable transfer")
  TB_assert(not(TB_cmdInsertToMenuButton_enabled) "none -> disable insert to menu")
  TB_assert(not(TB_cmdRemoveFromMenuButton_enabled) "none -> disable remove from menu")
  TB_report("GLTf_cmdPresetsReportFieldSelectionCB")
)

procedure(TB_test_cmdPresetsReportFieldDoubleClickCB()
  TB_reset()
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  GLTv_logLineCount = nil
  TB_selected_cmdPresets = list(0)
  GLTv_config = list(
    list('cmdPresets list(list("T" GLT_tb_cmdFile1 'file t nil 0 "")))
    list('logConfig list(
      list('logFilePath GLT_tb_cmd_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0) list('GLT_debug t))))
  GLTf_cmdPresetsReportFieldDoubleClickCB(nil car(TB_selected_cmdPresets))
  TB_assert(GLTi_strEqual(TB_cmdNameField_value "T") "doubleClick -> name filled")
  TB_assert(not(TB_cmdReminderCheck_value) "doubleClick -> reminder cleared")
  TB_assert(GLTi_strEqual(TB_cmdCommandField_value GLT_tb_cmdFile1) "doubleClick -> command filled with file path")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_cmd_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "CMD preset loaded: T") "log: CMD preset loaded")
  )
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  TB_report("GLTf_cmdPresetsReportFieldDoubleClickCB")
)

procedure(TB_test_cmdPresetsReportFieldRefresh()
  TB_reset()
  GLTv_config = list(list('cmdPresets list(list("A" "/a.il" 'file t nil 0 "") list("B" "/b.il" 'cmd t nil 0 ""))))
  GLTf_cmdPresetsReportFieldRefresh()
  TB_assert(eq(length(TB_cmdPresetsReportField_choices) 2) "two rows")
  TB_assert(not(TB_cmdRemoveButton_enabled) "refresh clears remove")
  TB_assert(not(TB_cmdTransferButton_enabled) "refresh clears transfer")
  TB_assert(not(TB_cmdInsertToMenuButton_enabled) "refresh clears insert")
  TB_assert(not(TB_cmdRemoveFromMenuButton_enabled) "refresh clears remove-from-menu")
  TB_assert(TB_cmdToggleAllButton_enabled "refresh enables toggle-all")
  TB_assert(neq(TB_cmdToggleAllButton_label "") "toggle label non-empty")
  TB_report("GLTf_cmdPresetsReportFieldRefresh")
)

procedure(TB_test_cmdPresetsReportFieldRefresh_empty()
  TB_reset()
  GLTv_config = list(list('cmdPresets list()))
  GLTf_cmdPresetsReportFieldRefresh()
  TB_assert(eq(TB_cmdPresetsReportField_choices nil) "empty -> nil")
  TB_assert(not(TB_cmdToggleAllButton_enabled) "empty -> disable toggle-all")
  TB_report("GLTf_cmdPresetsReportFieldRefresh(empty)")
)

;; ===================================================================
;; cmdRefreshButton
;; ===================================================================

procedure(TB_test_cmdRefreshButtonCB()
  TB_reset()
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  GLTv_logLineCount = nil
  GLTv_config = list(
    list('cmdPresets list(list("T" GLT_tb_cmdFile1 'file t nil 0 "")))
    list('logConfig list(
      list('logFilePath GLT_tb_cmd_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0) list('GLT_debug t))))
  let((before)
    before = length(GLTi_assocGet('cmdPresets GLTv_config))
    GLTf_cmdRefreshButtonCB(nil nil)
    TB_assert(eq(length(GLTi_assocGet('cmdPresets GLTv_config)) before) "preset count unchanged")
  )
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_cmd_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "CMD refreshed:") "log: CMD refreshed")
  )
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  TB_report("GLTf_cmdRefreshButtonCB")
)

;; ===================================================================
;; menu buttons
;; ===================================================================

procedure(TB_test_cmdInsertToMenuButtonCB()
  TB_reset()
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  GLTv_logLineCount = nil
  TB_selected_cmdPresets = list(0)
  GLTv_config = list(
    list('cmdPresets list(list("T" GLT_tb_cmdFile1 'file nil nil 0 "")))
    list('logConfig list(
      list('logFilePath GLT_tb_cmd_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0) list('GLT_debug t))))
  GLTf_cmdInsertToMenuButtonCB(nil nil)
  TB_assert(nth(3 car(GLTi_assocGet('cmdPresets GLTv_config))) "menuEnabled now t")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_cmd_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "CMD inserted to menu: 1") "log: CMD inserted to menu: 1")
  )
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  TB_report("GLTf_cmdInsertToMenuButtonCB")
)

procedure(TB_test_cmdRemoveFromMenuButtonCB()
  TB_reset()
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  GLTv_logLineCount = nil
  TB_selected_cmdPresets = list(0)
  GLTv_config = list(
    list('cmdPresets list(list("T" GLT_tb_cmdFile1 'file t nil 0 "")))
    list('logConfig list(
      list('logFilePath GLT_tb_cmd_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0) list('GLT_debug t))))
  GLTf_cmdRemoveFromMenuButtonCB(nil nil)
  TB_assert(not(nth(3 car(GLTi_assocGet('cmdPresets GLTv_config)))) "menuEnabled now nil")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_cmd_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "CMD removed from menu: 1") "log: CMD removed from menu: 1")
  )
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  TB_report("GLTf_cmdRemoveFromMenuButtonCB")
)

procedure(TB_test_cmdToggleAllButtonCB()
  TB_reset()
  GLTv_config = list(list('cmdPresets list(list("A" "/a" 'file t nil 0 "") list("B" "/b" 'file t nil 0 ""))))
  GLTf_cmdToggleAllButtonCB(nil nil)
  TB_assert(not(nth(3 car(GLTi_assocGet('cmdPresets GLTv_config)))) "toggle all -> first disabled")
  TB_assert(not(nth(3 cadr(GLTi_assocGet('cmdPresets GLTv_config)))) "toggle all -> second disabled")
  TB_report("GLTf_cmdToggleAllButtonCB")
)

;; ===================================================================
;; cmdTransferButton
;; ===================================================================

procedure(TB_test_cmdTransferButtonCB()
  TB_reset()
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  GLTv_logLineCount = nil
  TB_selected_cmdPresets = list(0)
  GLTv_config = list(
    list('cmdPresets list(list("T" GLT_tb_cmdFile1 'file t nil 0 ""))) list('skillScripts list())
    list('logConfig list(
      list('logFilePath GLT_tb_cmd_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0) list('GLT_debug t))))
  GLTf_cmdTransferButtonCB(nil nil)
  TB_assert(not(TB_dialogCalled('info)) "transfer -> no info dialog")
  TB_assert(not(TB_dialogCalled('warning)) "transfer -> not warning dialog")
  TB_assert(eq(length(GLTi_assocGet('cmdPresets GLTv_config)) 0) "preset removed")
  TB_assert(eq(length(GLTi_assocGet('skillScripts GLTv_config)) 1) "script added")
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_cmd_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "CMD transfer: 1 moved, 0 skipped") "log: CMD transfer")
  )
  when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
  TB_report("GLTf_cmdTransferButtonCB")
)

;; ===================================================================
;; GLTf_cmdGetSelectedPresets — 排序安全索引映射（优函数,纯数据）
;; ===================================================================

procedure(TB_test_cmdGetSelectedPresets_normal()
  TB_reset()
  let((presets choices result)
    presets = list(
      list("A" "/a.il" 'file t nil 0 "")
      list("B" "/b.il" 'file t nil 0 "")
      list("C" "/c.il" 'file t nil 0 ""))
    choices = list(
      list("v" "file" "A" "/a.il" "0" "" "x")
      list("v" "file" "B" "/b.il" "0" "" "x")
      list("v" "file" "C" "/c.il" "0" "" "x"))
    result = GLTf_cmdGetSelectedPresets(list(0 2) presets choices)
    TB_assert(eq(length(result) 2) "two selected")
    TB_assert(GLTi_strEqual(nth(0 car(result)) "A") "first A")
    TB_assert(GLTi_strEqual(nth(0 cadr(result)) "C") "second C")
  )
  TB_report("GLTf_cmdGetSelectedPresets(normal)")
)

procedure(TB_test_cmdGetSelectedPresets_sorted()
  TB_reset()
  let((presets choices result)
    presets = list(
      list("A" "/a.il" 'file t nil 0 "")
      list("B" "/b.il" 'file t nil 0 "")
      list("C" "/c.il" 'file t nil 0 ""))
    ; choices reversed = sorted descending by name
    choices = list(
      list("v" "file" "C" "/c.il" "0" "" "x")
      list("v" "file" "B" "/b.il" "0" "" "x")
      list("v" "file" "A" "/a.il" "0" "" "x"))
    result = GLTf_cmdGetSelectedPresets(list(0) presets choices)
    ; choices[0]=C, 修复前 nth(0 presets)=A（错）, 修复后拿到C（对）
    TB_assert(eq(length(result) 1) "one selected")
    TB_assert(GLTi_strEqual(nth(0 car(result)) "C") "sorted: got C not A")
    TB_assert(GLTi_strEqual(nth(1 car(result)) "/c.il") "path C")
  )
  TB_report("GLTf_cmdGetSelectedPresets(sorted)")
)

procedure(TB_test_cmdRemoveButtonCB_sorted()
  TB_reset()
  ; presets=[A,B,C], choices=[C,B,A] (sorted), select idx 2 (A)
  GLTv_config = list(list('cmdPresets list(
    list("A" "/a.il" 'file t nil 0 "")
    list("B" "/b.il" 'file t nil 0 "")
    list("C" "/c.il" 'file t nil 0 ""))))
  TB_cmdChoices = list(
    list("v" "file" "C" "/c.il" "0" "" "x")
    list("v" "file" "B" "/b.il" "0" "" "x")
    list("v" "file" "A" "/a.il" "0" "" "x"))
  TB_selected_cmdPresets = list(2)  ; choices[2]=A
  GLTf_cmdRemoveButtonCB(nil nil)
  let((presets)
    presets = GLTi_assocGet('cmdPresets GLTv_config)
    TB_assert(eq(length(presets) 2) "two remain")
    TB_assert(GLTi_strEqual(nth(0 nth(0 presets)) "B") "B remains")
    TB_assert(GLTi_strEqual(nth(0 nth(1 presets)) "C") "C remains")
  )
  ; 清理：恢复默认 choices 构造
  TB_cmdChoices = nil
  TB_report("GLTf_cmdRemoveButtonCB(sorted)")
)

TB_run_cmd_management()
