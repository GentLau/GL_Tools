;; ===================================================================
;; f_ext_interface_tb.il — Ext Interface 测试（1 优）
;; ===================================================================

GLT_tb_envRoot = "/share/jtliu/GLT_env"

unless(boundp('TB_reset)
  loadi(strcat(GLT_tb_envRoot "/tb/tb_util.il"))
)
unless(boundp('GLTi_strEqual)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_string.il"))
)
unless(boundp('GLTi_assocGet)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_list_assoc.il"))
)
loadi(strcat(GLT_tb_envRoot "/src/frontend/f_globals.il"))
unless(boundp('GLT_debugOn)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_ext_interface.il"))
)
unless(boundp('GLTi_pathToAbsolute)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_path.il"))
)
unless(boundp('GLTi_writeLog)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_log.il"))
)
unless(boundp('GLTi_readFileContent)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_file_io.il"))
)
unless(boundp('GLTf_menuBuildNode)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_menu.il"))
)

GLT_tb_logPath = strcat(GLT_tb_envRoot "/temp/tb_ext_log.txt")

procedure(TB_test_addMenuItem_bad_id()
  TB_reset()
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  GLTv_logLineCount = nil
  GLTv_registry = list(list('menuItems nil) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug t) list('logFilePath GLT_tb_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0))))
  let((result)
    result = GLT_addMenuItem("bad_id" "Label" 'TB_dummy_cb)
    TB_assert(eq(result nil) "bad id should return nil")
  )
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "GLT_addMenuItem rejected: bad id bad_id") "log: addMenuItem rejected")
  )
  ;; 补7: registry 不变
  TB_assert(null(GLTi_assocGet('menuItems GLTv_registry)) "registry: menuItems为空")
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  TB_report("GLT_addMenuItem(bad_id)")
)

procedure(TB_test_removeMenuItem_bad_id()
  TB_reset()
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  GLTv_logLineCount = nil
  GLTv_registry = list(list('menuItems nil) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug t) list('logFilePath GLT_tb_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0))))
  let((result)
    result = GLT_removeMenuItem("bad_id")
    TB_assert(eq(result nil) "bad id should return nil")
  )
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "GLT_removeMenuItem rejected: bad id bad_id") "log: removeMenuItem rejected")
  )
  ;; 补7: registry 不变
  TB_assert(null(GLTi_assocGet('menuItems GLTv_registry)) "registry: menuItems为空")
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  TB_report("GLT_removeMenuItem(bad_id)")
)

;; ── 补5: addMenuItem 成功路径 ──

procedure(TB_test_addMenuItem_good()
  TB_reset()
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  GLTv_logLineCount = nil
  GLTv_registry = list(list('menuItems nil) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug t) list('logFilePath GLT_tb_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0))))
  let((result items)
    result = GLT_addMenuItem("GLT_Menu:test" "Test" 'TB_dummy_cb)
    TB_assert(eq(result t) "addMenuItem 返回t")
    items = GLTi_assocGet('menuItems GLTv_registry)
    TB_assert(eq(length(items) 1) "menuItems长度=1")
    TB_assert(GLTi_strEqual(GLTi_assocGet('id car(items)) "GLT_Menu:test") "id=GLT_Menu:test")
  )
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  TB_report("GLT_addMenuItem(good)")
)

;; ── 补6: removeMenuItem 成功路径 ──

procedure(TB_test_removeMenuItem_good()
  TB_reset()
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  GLTv_logLineCount = nil
  GLTv_registry = list(
    list('menuItems list(
      list(list('id "GLT_Menu:test") list('label "Test") list('callback 'TB_dummy_cb) list('type 'item) list('enabled t) list('children nil))
    ))
    list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug t) list('logFilePath GLT_tb_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0))))
  let((result items)
    result = GLT_removeMenuItem("GLT_Menu:test")
    TB_assert(eq(result t) "removeMenuItem 返回t")
    items = GLTi_assocGet('menuItems GLTv_registry)
    TB_assert(eq(length(items) 0) "menuItems长度=0")
  )
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  TB_report("GLT_removeMenuItem(good)")
)

procedure(TB_run_ext_interface()
  printf("\n########## f_ext_interface 测试 ##########\n")
  printf("TB_BUILD 2026-06-08 13:58:24\n")
  TB_test_extRemoveById_优()
  TB_test_addMenuItem_bad_id()
  TB_test_removeMenuItem_bad_id()
  TB_test_addMenuItem_good()
  TB_test_debugOn_debugOff()
  TB_test_removeMenuItem_good()
  printf("\n")
)

procedure(TB_test_debugOn_debugOff()
  TB_reset()
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logFilePath "") list('logToFile nil) list('logToCIW nil))))
  TB_assert(eq(GLT_debugOn() t) "debugOn returns t")
  TB_assert(cadr(assoc('GLT_debug cadr(assoc('logConfig GLTv_config)))) "debugOn sets debug=t")
  TB_assert(eq(GLT_debugOff() t) "debugOff returns t")
  TB_assert(null(cadr(assoc('GLT_debug cadr(assoc('logConfig GLTv_config))))) "debugOff sets debug=nil")
  TB_report("GLT_debugOn/GLT_debugOff")
)

procedure(TB_test_extRemoveById_优()
  TB_reset()
  let((items r)
    items = list(
      list(list('id "GLT_Menu:tool1") list('label "Tool1") list('callback 'cb1) list('type 'item))
      list(list('id "GLT_Menu:tool2") list('label "Tool2") list('callback 'cb2) list('type 'item))
      list(list('id "GLT_Menu:tool3") list('label "Tool3") list('callback 'cb3) list('type 'item)))
    r = GLTf_extRemoveById(items "GLT_Menu:tool2")
    TB_assert(eq(length(r) 2) "移除一项剩两项")
    TB_assert(GLTi_strEqual(GLTi_assocGet('id car(r)) "GLT_Menu:tool1") "tool1保留")
    TB_assert(GLTi_strEqual(GLTi_assocGet('id cadr(r)) "GLT_Menu:tool3") "tool3上移")
    r = GLTf_extRemoveById(items "GLT_Menu:tool1")
    TB_assert(eq(length(r) 2) "移除第一项剩两项")
    r = GLTf_extRemoveById(items "GLT_Menu:noexist")
    TB_assert(eq(length(r) 3) "不存在→全部保留")
    r = GLTf_extRemoveById(list() "GLT_Menu:x")
    TB_assert(eq(length(r) 0) "空列表→空")
    r = GLTf_extRemoveById(list(list(list('id "only") list('label "") list('callback 'cb))) "only")
    TB_assert(eq(length(r) 0) "单元素移除→空"))
  TB_report("GLTf_extRemoveById(优)")
)

TB_run_ext_interface()
