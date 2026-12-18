;; ===================================================================
;; f_menu_tb.il — Menu 测试（3 优 + 1 良）
;; ===================================================================

GLT_tb_envRoot = "/share/jtliu/GLT_env"

unless(boundp('TB_reset)
  load(strcat(GLT_tb_envRoot "/tb/tb_util.il"))
)
unless(boundp('GLTi_strEqual)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_string.il"))
)
unless(boundp('GLTi_assocGet)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_list_assoc.il"))
)
loadi(strcat(GLT_tb_envRoot "/src/frontend/f_globals.il"))
unless(boundp('GLTi_pathNormalizeDir)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_path.il"))
)
unless(boundp('GLTi_getFileModifiedTime)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_file_io.il"))
)
unless(boundp('GLTf_selectedRecords)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_widget_wrappers.il"))
)
load(strcat(GLT_tb_envRoot "/tb/tb_util.il"))

unless(boundp('GLTf_initSystemItems)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_menu.il"))
)
unless(boundp('GLTi_writeLog)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_log.il"))
)

GLT_tb_logPath = strcat(GLT_tb_envRoot "/temp/tb_menu_log.txt")

procedure(GLTi_executeFile(content)
  if(boundp('TB_execFileResult) && TB_execFileResult then TB_execFileResult
  else list(t "1 succeeded, 0 failed" list(list(content t t)))
)
)

procedure(GLTi_getFileModifiedTime(path)
  if(boundp('TB_mtimeResult) && TB_mtimeResult then TB_mtimeResult
  else list(t nil "00:00:00 01/01/26")
)
)

;; ===================================================================
procedure(TB_run_menu()
  printf("\n########## f_menu tests ##########\n")
  printf("TB_BUILD 2026-06-08 13:58:24\n")
  printf("MENU_TB_BUILD 2026-06-08 15:05:00\n")
  printf("--- excellent ---\n")
  TB_test_menuBuildNode_good()
  TB_test_menuBuildNode_edges()
  TB_test_menuBuildCallbackString_good()
  TB_test_menuBuildCallbackString_edges()
  TB_test_menuBuildRenderableItems_item()
  TB_test_menuBuildRenderableItems_separator()
  TB_test_menuBuildRenderableItems_submenu()
  TB_test_menuBuildRenderableItems_empty_submenu()
  TB_test_menuBuildRenderableItems_mixed()
  TB_test_initSystemItems_优()
  TB_test_refreshCmdItems_优()
  TB_test_menuFindCmdEntry_优()
  TB_test_menuUpdateCmdEntry_优()

  printf("--- menuCmdCallback (good) ---\n")
  TB_test_menuCmdCallback_success()
  TB_test_menuCmdCallback_withReminder_yes()
  TB_test_menuCmdCallback_withReminder_no()
  TB_test_menuCmdCallback_fail()
  TB_test_menuCmdCallback_failNonString()
  TB_test_menuCmdCallback_mtimeChange()
  TB_test_menuCmdCallback_mtimeNoChange()
  printf("\n")
)

;; ===================================================================
;; menuBuildNode / menuBuildCallbackString (excellent)
;; ===================================================================

procedure(TB_test_menuBuildNode_good()
  let((node)
    TB_reset()
    node = GLTf_menuBuildNode("tool" "Tool" 'submenu nil list(
      GLTf_menuBuildNode("tool:a" "A" 'item 'GLTf_openConfigForm nil)
    ))
    TB_assert(GLTi_strEqual(GLTi_assocGet('id node) "tool") "node keeps id")
    TB_assert(GLTi_strEqual(GLTi_assocGet('label node) "Tool") "node keeps label")
    TB_assert(eq(GLTi_assocGet('type node) 'submenu) "node keeps type")
    TB_assert(eq(length(GLTi_assocGet('children node)) 1) "node keeps children")
    TB_report("GLTf_menuBuildNode(good)")
  )
)

procedure(TB_test_menuBuildNode_edges()
  let((node)
    TB_reset()
    ; nil callback + nil children
    node = GLTf_menuBuildNode("e" "Edge" 'item nil nil)
    TB_assert(eq(GLTi_assocGet('callback node) nil) "nil callback kept")
    TB_assert(eq(GLTi_assocGet('children node) nil) "nil children kept")
    node = GLTf_menuBuildNode("e2" "Edge2" 'item 'cb nil)
    TB_assert(eq(GLTi_assocGet('type node) 'item) "item type kept")
    ; separator type
    node = GLTf_menuBuildNode("sep" "" 'separator nil nil)
    TB_assert(eq(GLTi_assocGet('type node) 'separator) "separator type kept")
    TB_report("GLTf_menuBuildNode(edges)")
  )
)

procedure(TB_test_menuBuildCallbackString_edges()
  let((s)
    TB_reset()
    ; nil callback
    s = GLTf_menuBuildCallbackString(nil)
    TB_assert(eq(s nil) "nil callback → nil")
    ; empty list callback
    s = GLTf_menuBuildCallbackString(list())
    TB_assert(eq(s nil) "empty list → nil")
    TB_report("GLTf_menuBuildCallbackString(edges)")
  )
)

;; ===================================================================
;; menuBuildRenderableItems — 渲染分支覆盖
;; ===================================================================

procedure(TB_test_menuBuildRenderableItems_item()
  let((nodes items)
    TB_reset()
    nodes = list(
      GLTf_menuBuildNode("a" "Alpha" 'item 'cb nil)
      GLTf_menuBuildNode("b" "Beta" 'item 'cb2 nil))
    items = GLTf_menuBuildRenderableItems(nodes)
    TB_assert(eq(length(items) 2) "2 items → 2 rendered")
    TB_report("GLTf_menuBuildRenderableItems(item)")
  )
)

procedure(TB_test_menuBuildRenderableItems_separator()
  let((nodes items)
    TB_reset()
    nodes = list(
      GLTf_menuBuildNode("a" "A" 'item 'cb nil)
      GLTf_menuBuildNode("s" "" 'separator nil nil)
      GLTf_menuBuildNode("b" "B" 'item 'cb nil))
    items = GLTf_menuBuildRenderableItems(nodes)
    TB_assert(eq(length(items) 3) "item+sep+item → 3 rendered")
    TB_report("GLTf_menuBuildRenderableItems(separator)")
  )
)

procedure(TB_test_menuBuildRenderableItems_submenu()
  let((nodes items)
    TB_reset()
    nodes = list(
      GLTf_menuBuildNode("a" "A" 'item 'cb nil)
      GLTf_menuBuildNode("sub" "Sub" 'submenu nil list(
          GLTf_menuBuildNode("x" "X" 'item 'cbX nil)
          GLTf_menuBuildNode("y" "Y" 'item 'cbY nil))))
    items = GLTf_menuBuildRenderableItems(nodes)
    TB_assert(eq(length(items) 2) "item+submenu → 2 at root (submenu is 1 slider)")
    TB_report("GLTf_menuBuildRenderableItems(submenu)")
  )
)

procedure(TB_test_menuBuildRenderableItems_empty_submenu()
  let((nodes items)
    TB_reset()
    ; submenu with nil children — fix: should be skipped, not crash
    nodes = list(
      GLTf_menuBuildNode("a" "A" 'item 'cb nil)
      GLTf_menuBuildNode("empty" "Empty" 'submenu nil nil))
    items = GLTf_menuBuildRenderableItems(nodes)
    TB_assert(eq(length(items) 1) "empty submenu skipped → only item rendered")
    TB_report("GLTf_menuBuildRenderableItems(empty_submenu)")
  )
)

procedure(TB_test_menuBuildRenderableItems_mixed()
  let((nodes items)
    TB_reset()
    nodes = list(
      GLTf_menuBuildNode("a" "A" 'item 'cb nil)
      GLTf_menuBuildNode("s" "" 'separator nil nil)
      GLTf_menuBuildNode("sub" "Sub" 'submenu nil list(GLTf_menuBuildNode("x" "X" 'item 'cbX nil)))
      GLTf_menuBuildNode("b" "B" 'item 'cb nil))
    items = GLTf_menuBuildRenderableItems(nodes)
    TB_assert(eq(length(items) 4) "item+sep+submenu+item → 4 at root")
    TB_report("GLTf_menuBuildRenderableItems(mixed)")
  )
)

procedure(TB_test_menuBuildCallbackString_good()
  let((s)
    TB_reset()
    s = GLTf_menuBuildCallbackString('GLTf_openConfigForm)
    TB_assert(GLTi_strEqual(s "GLTf_openConfigForm()") "symbol callback rendered")
    s = GLTf_menuBuildCallbackString(list('GLTf_menuCmdCallback "/tmp/a.il"))
    TB_assert(GLTi_strEqual(s "GLTf_menuCmdCallback(\"/tmp/a.il\")") "list callback rendered")
    s = GLTf_menuBuildCallbackString("TB_rebuildMenu_dummyCB()")
    TB_assert(GLTi_strEqual(s "TB_rebuildMenu_dummyCB()") "string callback kept")
    TB_report("GLTf_menuBuildCallbackString(good)")
  )
)

;; ===================================================================
;; initSystemItems (优)
;; ===================================================================

procedure(TB_test_initSystemItems_优()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTf_initSystemItems()
  let((items) items = GLTi_assocGet('system GLTi_assocGet('menuItems GLTv_registry))
    TB_assert(eq(length(items) 2) "system 栏 2 项")
    TB_assert(GLTi_strEqual(GLTi_assocGet('id car(items)) "config") "首项=config")
    TB_assert(GLTi_strEqual(GLTi_assocGet('id cadr(items)) "sep_cmd") "第二项=sep_cmd")
  )
  ; 幂等：再次调用不重复写入
  GLTf_initSystemItems()
  let((items) items = GLTi_assocGet('system GLTi_assocGet('menuItems GLTv_registry))
    TB_assert(eq(length(items) 2) "idempotent: still 2 items")
  )
  TB_report("GLTf_initSystemItems(优)")
)

;; refreshCmdItems (优)
;; ===================================================================

procedure(TB_test_refreshCmdItems_优()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(
    list('cmdPresets list(
      list(list('name "Cmd1") list('path "/s/c1.il") list('type 'cmd) list('menuEnabled t) list('reminderEnabled nil) list('executionCount 0) list('lastModifiedTime ""))
      list(list('name "Cmd2") list('path "/s/c2.il") list('type 'file) list('menuEnabled nil) list('reminderEnabled t) list('executionCount 5) list('lastModifiedTime "2026-01-01"))
      list(list('name "Cmd3") list('path "/s/c3.il") list('type 'file) list('menuEnabled t) list('reminderEnabled nil) list('executionCount 0) list('lastModifiedTime ""))))
    list('logConfig list(
      list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  GLTf_refreshCmdItems()
  let((items) items = GLTi_assocGet('cmd GLTi_assocGet('menuItems GLTv_registry))
    TB_assert(eq(length(items) 2) "仅注册 menuEnabled=t 的 cmd 项")
    TB_assert(GLTi_strEqual(GLTi_assocGet('id car(items)) "cmd_Cmd1") "cmd_Cmd1")
    TB_assert(GLTi_strEqual(GLTi_assocGet('id cadr(items)) "cmd_Cmd3") "cmd_Cmd3")
  )
  TB_report("GLTf_refreshCmdItems(优)")
)

;; ===================================================================
;; menuFindCmdEntry (优)
;; ===================================================================

procedure(TB_test_menuFindCmdEntry_优()
  TB_reset()
  GLTv_config = list(list('cmdPresets list(
    list(list('name "Test") list('path "/test.il") list('type 'file) list('menuEnabled t) list('reminderEnabled nil) list('executionCount 0) list('lastModifiedTime "")) list(list('name "Other") list('path "/other.il") list('type 'cmd) list('menuEnabled nil) list('reminderEnabled nil) list('executionCount 0) list('lastModifiedTime "")))))
  let((f) f = GLTf_menuFindCmdEntry("/test.il")
    TB_assert(neq(f nil) "找到")
    TB_assert(GLTi_strEqual(GLTi_assocGet('name f) "Test") "名称正确")
    f = GLTf_menuFindCmdEntry("/noexist.il")
    TB_assert(eq(f nil) "不存在→nil"))
  GLTv_config = list(list('cmdPresets list()))
  TB_assert(eq(GLTf_menuFindCmdEntry("/test.il") nil) "空presets→nil")
  TB_report("GLTf_menuFindCmdEntry(优)")
)

;; ===================================================================
;; menuUpdateCmdEntry (优)
;; ===================================================================

procedure(TB_test_menuUpdateCmdEntry_优()
  TB_reset()
  GLTv_config = list(list('cmdPresets list(list(list('name "Test") list('path "/test.il") list('type 'file) list('menuEnabled t) list('reminderEnabled nil) list('executionCount 3) list('lastModifiedTime "2026-01-01")))))
  GLTf_menuUpdateCmdEntry("/test.il" t "2026-06-01")
  let((p e)
    p = GLTi_assocGet('cmdPresets GLTv_config)
    e = car(p)
    TB_assert(eq(GLTi_assocGet('executionCount e) 4) "count+1")
    TB_assert(GLTi_strEqual(GLTi_assocGet('lastModifiedTime e) "2026-06-01") "mtime更新")
  )
  GLTf_menuUpdateCmdEntry("/test.il" t nil)
  let((p e)
    p = GLTi_assocGet('cmdPresets GLTv_config)
    e = car(p)
    TB_assert(eq(GLTi_assocGet('executionCount e) 5) "count再+1")
    TB_assert(GLTi_strEqual(GLTi_assocGet('lastModifiedTime e) "2026-06-01") "mtime不变")
  )
  GLTf_menuUpdateCmdEntry("/test.il" nil "2026-07-01")
  let((p e)
    p = GLTi_assocGet('cmdPresets GLTv_config)
    e = car(p)
    TB_assert(eq(GLTi_assocGet('executionCount e) 0) "不增→清零")
    TB_assert(GLTi_strEqual(GLTi_assocGet('lastModifiedTime e) "2026-07-01") "mtime更新")
  )
  ;; 裸调：不存在路径应原样返回不崩溃——若崩则报 Error 信号直接暴露（tb 禁止 errset 保护）
  GLTf_menuUpdateCmdEntry("/noexist.il" t "now")
  TB_assert(t "不存在→不崩溃")
  TB_report("GLTf_menuUpdateCmdEntry")
)

;; ===================================================================
;; menuCmdCallback (良)
;; ===================================================================

procedure(TB_test_menuCmdCallback_success()
  TB_reset()
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  GLTv_logLineCount = nil
  GLTv_config = list(
    list('cmdPresets list(list(list('name "Test") list('path "/test.il") list('type 'file) list('menuEnabled nil) list('reminderEnabled nil) list('executionCount 0) list('lastModifiedTime ""))))
    list('logConfig list(
      list('logFilePath GLT_tb_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0) list('GLT_debug t))))
  TB_execFileResult = list(t "1 succeeded, 0 failed" list(list("/test.il" t t)))
  GLTf_menuCmdCallback("/test.il")
  let((e) e = GLTf_menuFindCmdEntry("/test.il")
    TB_assert(eq(GLTi_assocGet('executionCount e) 1) "执行成功→计数+1"))
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "CMD executed: /test.il") "log: CMD executed")
  )
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  TB_report("GLTf_menuCmdCallback(success)")
)

procedure(TB_test_menuCmdCallback_withReminder_yes()
  TB_reset()
  GLTv_config = list(list('cmdPresets list(list(list('name "Test") list('path "/test.il") list('type 'file) list('menuEnabled t) list('reminderEnabled t) list('executionCount 3) list('lastModifiedTime "same")))))
  TB_mtimeResult = list(t nil "same")
  TB_execFileResult = list(t "1 succeeded, 0 failed" list(list("/test.il" t t)))
  TB_setDialogAnswer(t)
  GLTf_menuCmdCallback("/test.il")
  TB_assert(TB_dialogCalled('yesno) "有提醒→确认弹窗")
  let((e) e = GLTf_menuFindCmdEntry("/test.il")
    TB_assert(eq(GLTi_assocGet('executionCount e) 4) "确认→计数+1"))
  TB_report("GLTf_menuCmdCallback(withReminder_yes)")
)

procedure(TB_test_menuCmdCallback_withReminder_no()
  TB_reset()
  GLTv_config = list(list('cmdPresets list(list(list('name "Test") list('path "/test.il") list('type 'file) list('menuEnabled t) list('reminderEnabled t) list('executionCount 3) list('lastModifiedTime "same")))))
  TB_mtimeResult = list(t nil "same")
  TB_setDialogAnswer(nil)
  GLTf_menuCmdCallback("/test.il")
  TB_assert(TB_dialogCalled('yesno) "有提醒→确认弹窗")
  let((e) e = GLTf_menuFindCmdEntry("/test.il")
    TB_assert(eq(GLTi_assocGet('executionCount e) 3) "取消→计数不变"))
  TB_report("GLTf_menuCmdCallback(withReminder_no)")
)

procedure(TB_test_menuCmdCallback_fail()
  TB_reset()
  GLTv_config = list(list('cmdPresets list(list(list('name "Test") list('path "/test.il") list('type 'file) list('menuEnabled nil) list('reminderEnabled nil) list('executionCount 0) list('lastModifiedTime "")))))
  TB_execFileResult = list(nil "0 succeeded, 1 failed, check CIW for details" list(list("/test.il" nil "exec error")))
  GLTf_menuCmdCallback("/test.il")
  TB_assert(TB_dialogCalled('warning) "失败→warning")
  TB_assert(GLTi_strStartsWith(TB_lastDialogMessage('warning) "/test.il") "warning含文件路径")
  TB_assert(GLTi_strStartsWith(TB_lastDialogTitle('warning) "Cannot Load") "warning title=Cannot Load")
  TB_assert(index(TB_lastDialogMessage('warning) "exec error") "warning含错误详情")
  TB_report("GLTf_menuCmdCallback(fail)")
)

;; 失败但 caddr(r) 是符号(非字符串) → %L 序列化兜底
procedure(TB_test_menuCmdCallback_failNonString()
  TB_reset()
  GLTv_config = list(list('cmdPresets list(list(list('name "Test") list('path "/test.il") list('type 'file) list('menuEnabled nil) list('reminderEnabled nil) list('executionCount 0) list('lastModifiedTime "")))))
  TB_execFileResult = list(nil "0 succeeded, 1 failed, check CIW for details" list(list("/test.il" nil 'syntaxError)))
  GLTf_menuCmdCallback("/test.il")
  TB_assert(TB_dialogCalled('warning) "失败→warning")
  TB_assert(GLTi_strStartsWith(TB_lastDialogMessage('warning) "/test.il") "warning含文件路径")
  TB_assert(index(TB_lastDialogMessage('warning) "syntaxError") "warning含符号错误详情")
  TB_report("GLTf_menuCmdCallback(failNonString)")
)

;; mtime 有变化 → 清零计数 + 更新 mtime → 执行 → 计数变 1
procedure(TB_test_menuCmdCallback_mtimeChange()
  TB_reset()
  GLTv_config = list(list('cmdPresets list(list(list('name "Test") list('path "/test.il") list('type 'file) list('menuEnabled nil) list('reminderEnabled nil) list('executionCount 5) list('lastModifiedTime "old")))))
  TB_mtimeResult = list(t nil "new")
  TB_execFileResult = list(t "1 succeeded, 0 failed" list(list("/test.il" t t)))
  GLTf_menuCmdCallback("/test.il")
  let((e) e = GLTf_menuFindCmdEntry("/test.il")
    TB_assert(eq(GLTi_assocGet('executionCount e) 1) "mtime 变化→count 清零→执行→count=1")
    TB_assert(GLTi_strEqual(GLTi_assocGet('lastModifiedTime e) "new") "mtime 已更新为 new"))
  TB_report("GLTf_menuCmdCallback(mtimeChange)")
)

;; mtime 不变 → 保留原计数 → 执行 → 计数 +1
procedure(TB_test_menuCmdCallback_mtimeNoChange()
  TB_reset()
  GLTv_config = list(list('cmdPresets list(list(list('name "Test") list('path "/test.il") list('type 'file) list('menuEnabled nil) list('reminderEnabled nil) list('executionCount 5) list('lastModifiedTime "same")))))
  TB_mtimeResult = list(t nil "same")
  TB_execFileResult = list(t "1 succeeded, 0 failed" list(list("/test.il" t t)))
  GLTf_menuCmdCallback("/test.il")
  let((e) e = GLTf_menuFindCmdEntry("/test.il")
    TB_assert(eq(GLTi_assocGet('executionCount e) 6) "mtime 不变→count 保留→执行→count=6")
    TB_assert(GLTi_strEqual(GLTi_assocGet('lastModifiedTime e) "same") "mtime 不变"))
  TB_report("GLTf_menuCmdCallback(mtimeNoChange)")
)

TB_run_menu()
