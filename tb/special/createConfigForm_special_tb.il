;; ===================================================================
;; createConfigForm_special_tb.il — GLTf_createConfigForm 专项集成测试
;;
;; 测试目标：
;;   1. 创建的窗口结构正确（37个控件全部存在）
;;   2. 全部 wrapper 函数正常工作（Fill=写后眼见, Read=用户改值后读出核对）
;;   3. 全部32个回调函数绑定且可触发（mock壳，人工交互观测 CIW [CALLBACK]）
;;
;; 用法：
;;   loadi("/home/jtliu/share/jtliu/GLT_env/tb/special/createConfigForm_special_tb.il")
;; ===================================================================

GLT_tb_envRoot = "/share/jtliu/GLT_env"

;; ---- 加载依赖 ----
unless(boundp('GLTi_assocGet)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_list_assoc.il"))
)
unless(boundp('GLTi_strEqual)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_string.il"))
)
unless(boundp('GLTv_menu)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_globals.il"))
)
unless(boundp('GLTf_createConfigForm)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_window_lifecycle.il"))
)
unless(boundp('GLTf_cacheDirFieldChangedCB)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_basic_config.il"))
)
unless(boundp('GLTf_sourceDirsReportFieldSelectionCB)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_skill_management.il"))
)
unless(boundp('GLTf_cmdSavePathFieldChangedCB)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_cmd_management.il"))
)
unless(boundp('GLTf_cacheDirFieldRead)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_widget_wrappers.il"))
)

;; ===================================================================
;; Mock: 全部 32 个回调函数（打印参数，返回值 t）
;; ===================================================================

;; -- Page1 Button (2) --
procedure(GLTf_configFileViewButtonCB(o_field g_scope)
  printf("[CB] configFileViewButtonCB  o_field=%L  g_scope=%L\n" o_field g_scope)
  t
)
procedure(GLTf_logViewButtonCB(o_field g_scope)
  printf("[CB] logViewButtonCB  o_field=%L  g_scope=%L\n" o_field g_scope)
  t
)

;; -- Page1 modifyCallback (3) --
procedure(GLTf_cacheDirFieldChangedCB(o_field g_scope t_latestTextValue g_sourceOfChange)
  printf("[CB] cacheDirFieldChangedCB  o_field=%L  g_scope=%L  val=%L  src=%L\n" o_field g_scope t_latestTextValue g_sourceOfChange)
  t
)
procedure(GLTf_logFileFieldChangedCB(o_field g_scope t_latestTextValue g_sourceOfChange)
  printf("[CB] logFileFieldChangedCB  o_field=%L  g_scope=%L  val=%L  src=%L\n" o_field g_scope t_latestTextValue g_sourceOfChange)
  t
)
procedure(GLTf_maxLogLinesFieldChangedCB(o_field g_scope t_latestTextValue g_sourceOfChange)
  printf("[CB] maxLogLinesFieldChangedCB  o_field=%L  g_scope=%L  val=%L  src=%L\n" o_field g_scope t_latestTextValue g_sourceOfChange)
  t
)

;; -- Page2 Button (7) --
procedure(GLTf_addSourceButtonCB(o_field g_scope)
  printf("[CB] addSourceButtonCB  o_field=%L  g_scope=%L\n" o_field g_scope)
  t
)
procedure(GLTf_removeSourceButtonCB(o_field g_scope)
  printf("[CB] removeSourceButtonCB  o_field=%L  g_scope=%L\n" o_field g_scope)
  t
)
procedure(GLTf_scanButtonCB(o_field g_scope)
  printf("[CB] scanButtonCB  o_field=%L  g_scope=%L\n" o_field g_scope)
  t
)
procedure(GLTf_addScriptButtonCB(o_field g_scope)
  printf("[CB] addScriptButtonCB  o_field=%L  g_scope=%L\n" o_field g_scope)
  t
)
procedure(GLTf_removeScriptButtonCB(o_field g_scope)
  printf("[CB] removeScriptButtonCB  o_field=%L  g_scope=%L\n" o_field g_scope)
  t
)
procedure(GLTf_skillApplyButtonCB(o_field g_scope)
  printf("[CB] skillApplyButtonCB  o_field=%L  g_scope=%L\n" o_field g_scope)
  t
)
procedure(GLTf_reloadAllButtonCB(o_field g_scope)
  printf("[CB] reloadAllButtonCB  o_field=%L  g_scope=%L\n" o_field g_scope)
  t
)

;; -- Page2 ReportField callback + doubleClickCB (4) --
procedure(GLTf_sourceDirsReportFieldSelectionCB(fieldName selectedItems)
  printf("[CB] sourceDirsReportFieldSelectionCB  field=%L  selected=%L\n" fieldName selectedItems)
  t
)
procedure(GLTf_sourceDirsReportFieldDoubleClickCB(fieldName itemIndex)
  printf("[CB] sourceDirsReportFieldDoubleClickCB  field=%L  index=%L\n" fieldName itemIndex)
  t
)
procedure(GLTf_skillReportFieldSelectionCB(fieldName selectedItems)
  printf("[CB] skillReportFieldSelectionCB  field=%L  selected=%L\n" fieldName selectedItems)
  t
)
procedure(GLTf_skillReportFieldDoubleClickCB(fieldName itemIndex)
  printf("[CB] skillReportFieldDoubleClickCB  field=%L  index=%L\n" fieldName itemIndex)
  t
)

;; -- Page3 modifyCallback (2) --
procedure(GLTf_cmdSavePathFieldChangedCB(o_field g_scope t_latestTextValue g_sourceOfChange)
  printf("[CB] cmdSavePathFieldChangedCB  o_field=%L  g_scope=%L  val=%L  src=%L\n" o_field g_scope t_latestTextValue g_sourceOfChange)
  t
)
procedure(GLTf_cmdNameFieldChangedCB(o_field g_scope t_latestTextValue g_sourceOfChange)
  printf("[CB] cmdNameFieldChangedCB  o_field=%L  g_scope=%L  val=%L  src=%L\n" o_field g_scope t_latestTextValue g_sourceOfChange)
  t
)

;; -- Page3 changeCB (1) --
procedure(GLTf_cmdCommandFieldChangedCB()
  printf("[CB] cmdCommandFieldChangedCB  (0 args)\n")
  t
)

;; -- Page3 Button (8) --
procedure(GLTf_cmdRunButtonCB(o_field g_scope)
  printf("[CB] cmdRunButtonCB  o_field=%L  g_scope=%L\n" o_field g_scope)
  t
)
procedure(GLTf_cmdAddButtonCB(o_field g_scope)
  printf("[CB] cmdAddButtonCB  o_field=%L  g_scope=%L\n" o_field g_scope)
  t
)
procedure(GLTf_cmdRemoveButtonCB(o_field g_scope)
  printf("[CB] cmdRemoveButtonCB  o_field=%L  g_scope=%L\n" o_field g_scope)
  t
)
procedure(GLTf_cmdInsertToMenuButtonCB(o_field g_scope)
  printf("[CB] cmdInsertToMenuButtonCB  o_field=%L  g_scope=%L\n" o_field g_scope)
  t
)
procedure(GLTf_cmdRemoveFromMenuButtonCB(o_field g_scope)
  printf("[CB] cmdRemoveFromMenuButtonCB  o_field=%L  g_scope=%L\n" o_field g_scope)
  t
)
procedure(GLTf_cmdRefreshButtonCB(o_field g_scope)
  printf("[CB] cmdRefreshButtonCB  o_field=%L  g_scope=%L\n" o_field g_scope)
  t
)
procedure(GLTf_cmdToggleAllButtonCB(o_field g_scope)
  printf("[CB] cmdToggleAllButtonCB  o_field=%L  g_scope=%L\n" o_field g_scope)
  t
)
procedure(GLTf_cmdTransferButtonCB(o_field g_scope)
  printf("[CB] cmdTransferButtonCB  o_field=%L  g_scope=%L\n" o_field g_scope)
  t
)

;; -- Page3 ReportField callback + doubleClickCB (2) --
procedure(GLTf_cmdPresetsReportFieldSelectionCB(fieldName selectedItems)
  printf("[CB] cmdPresetsReportFieldSelectionCB  field=%L  selected=%L\n" fieldName selectedItems)
  t
)
procedure(GLTf_cmdPresetsReportFieldDoubleClickCB(fieldName itemIndex)
  printf("[CB] cmdPresetsReportFieldDoubleClickCB  field=%L  index=%L\n" fieldName itemIndex)
  t
)

;; -- Form-level (3) --
procedure(GLTf_submitCB(form)
  printf("[CB] submitCB  form=%L\n" form)
  t
)
procedure(GLTf_cancelCB(form)
  printf("[CB] cancelCB  form=%L\n" form)
  t
)
procedure(GLTf_defaultsCB(form)
  printf("[CB] defaultsCB  form=%L\n" form)
  t
)

;; ===================================================================
;; 环境准备 & 清理
;; ===================================================================

procedure(TB_setBootstrap()
  GLTv_bootstrap = list(
    list('configFilePath "/tmp/create_config_tb.cfg")
    list('loaderFilePath "/tmp/create_config_tb_loader.il")
    list('defaults list(
      list('cacheDir "/tmp/cache")
      list('cmdSavePath "/tmp/cmd")
      list('logConfig list(
        list('logFilePath "/tmp/create_config_tb.log")
        list('logToFile t)
        list('logToCIW t)
        list('maxLogLines 500)
      ))
      list('skillSourceDirs nil)
      list('skillScripts nil)
      list('cmdPresets nil)
    ))
  )
)

procedure(TB_cleanup()
  when(GLTv_windowForm
    hiFormCancel(GLTv_windowForm)
  )
  GLTv_windowForm = nil
  GLTv_doneInProgress = nil
  printf("TB_cleanup done.\n")
  t
)

;; ===================================================================
;; Phase1: 创建窗口 + Fill 全量填入 + 显示 → 截图给AI判断布局
;; ===================================================================

procedure(TB_phase1()
  printf("\n########## Phase1: Create + Display + Fill ##########\n")
  printf("TB_BUILD 2026-06-11 00:00:00\n")

  TB_cleanup()
  TB_setBootstrap()
  GLTf_createConfigForm()
  hiDisplayForm(GLTv_windowForm)

  ; === Page1 填入 ===
  printf("[FILL] Page1 ...\n")
  GLTf_configFileFieldFill("/GLT_TB/config_fill_test.cfg")
  GLTf_cacheDirFieldFill("/GLT_TB/cache_fill_test")
  GLTf_cacheDirHintLabelFill("FILL_CACHE_HINT_OK")
  GLTf_logFileFieldFill("/GLT_TB/log_fill_test.log")
  GLTf_logFileHintLabelFill("FILL_LOG_HINT_OK")
  GLTf_logToFileCheckFill(t)
  GLTf_logToCIWCheckFill(nil)
  GLTf_maxLogLinesFieldFill("999")

  ; === Page2 填入 ===
  printf("[FILL] Page2 ...\n")
  GLTf_sourceDirInputFieldFill("/GLT_TB/src_fill_test")
  GLTf_sourceDirsReportFieldFill(list(list("v" "/GLT_TB/d1") list("x" "/GLT_TB/d2")))
  GLTf_skillStatusLabelFill("Fill_test: scripts found 5")
  GLTf_scriptPathFieldFill("/GLT_TB/script_fill_test.il")
  GLTf_skillReportFieldFill(list(list("v" "test.il" "loaded" "/GLT_TB/test.il")))
  GLTf_removeSourceButtonSetEnabled(t)
  GLTf_removeScriptButtonSetEnabled(t)

  ; === Page3 填入 ===
  printf("[FILL] Page3 ...\n")
  GLTf_cmdSavePathFieldFill("/GLT_TB/cmd_fill_test")
  GLTf_cmdSavePathHintLabelFill("FILL_CMDSAVEPATH_HINT")
  GLTf_cmdNameFieldFill("FillTestCmd")
  GLTf_cmdReminderCheckFill(t)
  GLTf_cmdCommandFieldFill("println(\"fill_ok\")")
  GLTf_cmdHintLabelFill("FILL_CMD_HINT")
  GLTf_cmdPresetsReportFieldFill(list(list("v" "cmd" "FillCmd" "/GLT_TB/fc.il" "3" "2026-01-01" "v")))
  GLTf_cmdRemoveButtonSetEnabled(t)
  GLTf_cmdInsertToMenuButtonSetEnabled(t)
  GLTf_cmdRemoveFromMenuButtonSetEnabled(t)
  GLTf_cmdToggleAllButtonSetEnabled(t "Remove All from Menu")
  GLTf_cmdTransferButtonSetEnabled(t)

  printf("\n窗口已显示，所有可填字段已写入测试值。\n")
  printf("[MANUAL] 请截取三个 tab 的完整窗口截图，发给 AI 判断布局和 Fill 值。\n")
  printf("[NEXT] 截图完成后，请在 CIW 输入：TB_phase2()\n")
  t
)

;; ===================================================================
;; Phase2: Read 测试 — 用户改值，程序读出给用户核对
;; ===================================================================

procedure(TB_phase2()
  printf("\n########## Phase2: Read Test (你改值 → 程序读出 → 你对) ##########\n")
  printf("请在每个字段中手工输入指定的测试值，全部输入完毕后执行 TB_phase2_check()\n\n")

  printf("=== Page1: Basic Config ===\n")
  printf("  1. cacheDirField:     清空后输入  /GLT_TB/read_cache_test\n")
  printf("  2. logFileField:      清空后输入  /GLT_TB/read_log_test.log\n")
  printf("  3. logToFileCheck:    切换为 未选中 状态\n")
  printf("  4. logToCIWCheck:     切换为 选中 状态\n")
  printf("  5. maxLogLinesField:  清空后输入  777\n")
  printf("     (configFileField 是只读字段，跳过)\n")

  printf("\n=== Page2: Skill Management ===\n")
  printf("  6. sourceDirInputField:  清空后输入  /GLT_TB/read_src_test\n")
  printf("  7. scriptPathField:      清空后输入  /GLT_TB/read_script_test.il\n")

  printf("\n=== Page3: CMD Management ===\n")
  printf("  8. cmdSavePathField:  清空后输入  /GLT_TB/read_cmd_test\n")
  printf("  9. cmdNameField:      清空后输入  ReadTestName\n")
  printf(" 10. cmdReminderCheck:  切换为 未选中 状态\n")
  printf(" 11. cmdCommandField:   清空后输入  println(\"read_ok\")\n")

  printf("\n=== ReadSelectedItems: 三张表中各选中若干行 ===\n")
  printf(" 12. sourceDirsReportField:   点击选中第1行和第2行\n")
  printf(" 13. skillReportField:        点击选中表中的行\n")
  printf(" 14. cmdPresetsReportField:   点击选中表中的行\n")

  printf("\n全部改完后，请在 CIW 输入：TB_phase2_check()\n")
  t
)

procedure(TB_phase2_check()
  printf("\n--- Phase2: Read Check ---\n")

  printf("cacheDirField    read => %L\n" GLTf_cacheDirFieldRead())
  printf("  (你应输入了 /GLT_TB/read_cache_test)\n")

  printf("logFileField     read => %L\n" GLTf_logFileFieldRead())
  printf("  (你应输入了 /GLT_TB/read_log_test.log)\n")

  printf("logToFileCheck   read => %L\n" GLTf_logToFileCheckRead())
  printf("  (你应切换为未选中 nil)\n")

  printf("logToCIWCheck    read => %L\n" GLTf_logToCIWCheckRead())
  printf("  (你应切换为选中 t)\n")

  printf("maxLogLinesField read => %L\n" GLTf_maxLogLinesFieldRead())
  printf("  (你应输入了 777)\n")

  printf("sourceDirInput   read => %L\n" GLTf_sourceDirInputFieldRead())
  printf("  (你应输入了 /GLT_TB/read_src_test)\n")

  printf("scriptPathField  read => %L\n" GLTf_scriptPathFieldRead())
  printf("  (你应输入了 /GLT_TB/read_script_test.il)\n")

  printf("cmdSavePathField read => %L\n" GLTf_cmdSavePathFieldRead())
  printf("  (你应输入了 /GLT_TB/read_cmd_test)\n")

  printf("cmdNameField     read => %L\n" GLTf_cmdNameFieldRead())
  printf("  (你应输入了 ReadTestName)\n")

  printf("cmdReminderCheck read => %L\n" GLTf_cmdReminderCheckRead())
  printf("  (你应切换为未选中 nil)\n")

  printf("cmdCommandField  read => %L\n" GLTf_cmdCommandFieldRead())
  printf("  (你应输入了 println(\"read_ok\"))\n")

  printf("sourceDirsReportField  selected => %L\n" GLTf_sourceDirsReportFieldReadSelectedItems())
  printf("  (你应选中了2行)\n")

  printf("skillReportField       selected => %L\n" GLTf_skillReportFieldReadSelectedItems())
  printf("  (你应至少选中了1行)\n")

  printf("cmdPresetsReportField  selected => %L\n" GLTf_cmdPresetsReportFieldReadSelectedItems())
  printf("  (你应至少选中了1行)\n")

  printf("\n请截取 CIW 输出，核对每个 read/selected 值与你的操作一致。\n")
  printf("[NEXT] 请在 CIW 输入：TB_phase3()\n")
  t
)

;; ===================================================================
;; Phase3: 回调触发测试 — 人工交互看 CIW [CALLBACK]
;; ===================================================================

procedure(TB_phase3()
  printf("\n########## Phase3: Callback Fire Test (你操作 → 看CIW [CALLBACK]) ##########\n")
  printf("对每个控件执行操作，观察 CIW 中是否出现对应的 [CALLBACK] 输出。\n")
  printf("凡出现 [CALLBACK] 即说明该回调已正确绑定并成功触发。\n\n")

  printf("=== Page1: Basic Config (5个回调) ===\n")
  printf("  1. cacheDirField:     输入任意字符 → [CALLBACK] GLTf_cacheDirFieldChangedCB\n")
  printf("  2. logFileField:      输入任意字符 → [CALLBACK] GLTf_logFileFieldChangedCB\n")
  printf("  3. maxLogLinesField:  输入数字       → [CALLBACK] GLTf_maxLogLinesFieldChangedCB\n")
  printf("  4. configFileView:    点击 View 按钮 → [CALLBACK] GLTf_configFileViewButtonCB\n")
  printf("  5. logView:           点击 View 按钮 → [CALLBACK] GLTf_logViewButtonCB\n")

  printf("\n=== Page2: Skill Management (11个回调) ===\n")
  printf("  6. addSourceButton:       点击 → [CALLBACK] GLTf_addSourceButtonCB\n")
  printf("  7. removeSourceButton:    点击 → [CALLBACK] GLTf_removeSourceButtonCB\n")
  printf("  8. sourceDirsReportField: 点击某行 → [CALLBACK] GLTf_sourceDirsReportFieldSelectionCB\n")
  printf("  9. sourceDirsReportField: 双击某行 → [CALLBACK] GLTf_sourceDirsReportFieldDoubleClickCB\n")
  printf(" 10. scanButton:            点击 → [CALLBACK] GLTf_scanButtonCB\n")
  printf(" 11. addScriptButton:       点击 → [CALLBACK] GLTf_addScriptButtonCB\n")
  printf(" 12. removeScriptButton:    点击 → [CALLBACK] GLTf_removeScriptButtonCB\n")
  printf(" 13. skillReportField:      点击某行 → [CALLBACK] GLTf_skillReportFieldSelectionCB\n")
  printf(" 14. skillReportField:      双击某行 → [CALLBACK] GLTf_skillReportFieldDoubleClickCB\n")
  printf(" 15. skillApplyButton:      点击 → [CALLBACK] GLTf_skillApplyButtonCB\n")
  printf(" 16. reloadAllButton:       点击 → [CALLBACK] GLTf_reloadAllButtonCB\n")

  printf("\n=== Page3: CMD Management (13个回调) ===\n")
  printf(" 17. cmdSavePathField:      输入任意字符 → [CALLBACK] GLTf_cmdSavePathFieldChangedCB\n")
  printf(" 18. cmdNameField:          输入合法字符 → [CALLBACK] GLTf_cmdNameFieldChangedCB\n")
  printf(" 19. cmdCommandField:       输入任意字符 → [CALLBACK] GLTf_cmdCommandFieldChangedCB\n")
  printf(" 20. cmdRunButton:          点击 → [CALLBACK] GLTf_cmdRunButtonCB\n")
  printf(" 21. cmdAddButton:          点击 → [CALLBACK] GLTf_cmdAddButtonCB\n")
  printf(" 22. cmdRemoveButton:       点击 → [CALLBACK] GLTf_cmdRemoveButtonCB\n")
  printf(" 23. cmdInsertToMenuButton: 点击 → [CALLBACK] GLTf_cmdInsertToMenuButtonCB\n")
  printf(" 24. cmdRemoveFromMenuBtn:  点击 → [CALLBACK] GLTf_cmdRemoveFromMenuButtonCB\n")
  printf(" 25. cmdRefreshButton:      点击 → [CALLBACK] GLTf_cmdRefreshButtonCB\n")
  printf(" 26. cmdToggleAllButton:    点击 → [CALLBACK] GLTf_cmdToggleAllButtonCB\n")
  printf(" 27. cmdTransferButton:     点击 → [CALLBACK] GLTf_cmdTransferButtonCB\n")
  printf(" 28. cmdPresetsReportField: 点击某行 → [CALLBACK] GLTf_cmdPresetsReportFieldSelectionCB\n")
  printf(" 29. cmdPresetsReportField: 双击某行 → [CALLBACK] GLTf_cmdPresetsReportFieldDoubleClickCB\n")

  printf("\n=== 底部按钮 (3个回调) ===\n")
  printf(" 30. 点击 Defaults 按钮 → [CALLBACK] GLTf_defaultsCB\n")
  printf(" 31. 点击 OK 按钮       → [CALLBACK] GLTf_submitCB (注意：OK会关窗，需重新load)\n")
  printf(" 32. 重新打开后点击 Cancel → [CALLBACK] GLTf_cancelCB\n")

  printf("\n完成后请截取 CIW 中全部 [CALLBACK] 输出的截图。\n")
  printf("[DONE] 全部测试完成后，请在 CIW 输入：TB_phase4()\n")
  t
)

;; ===================================================================
;; Phase4: 清理
;; ===================================================================

procedure(TB_phase4()
  printf("\n########## Phase4: Cleanup ##########\n")
  TB_cleanup()
  printf("[DONE] createConfigForm 专项测试完成。\n")
  t
)

;; ===================================================================
;; 入口
;; ===================================================================

TB_phase1()
