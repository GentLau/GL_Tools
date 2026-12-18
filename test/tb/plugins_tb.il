;; ===================================================================
;; plugins_tb.il — 内置插件轻量测试
;; 覆盖：加载无报错、菜单注册幂等、解析/状态/参数守卫
;; ===================================================================

GLT_tb_envRoot = "/share/jtliu/GLT_env"
GLT_tb_pluginLog = strcat(GLT_tb_envRoot "/temp/tb_plugins_log.txt")
GLT_tb_pluginConfig = strcat(GLT_tb_envRoot "/temp/tb_plugins_config.dat")

unless(boundp('TB_reset)
  loadi(strcat(GLT_tb_envRoot "/tb/tb_util.il"))
)
unless(boundp('GLTi_strEqual)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_string.il"))
)
unless(boundp('GLTi_assocGet)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_list_assoc.il"))
)
unless(boundp('GLTi_pathNormalizeDir)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_path.il"))
)
unless(boundp('GLTi_writeLog)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_log.il"))
)
unless(boundp('GLTi_readFileContent)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_file_io.il"))
)
unless(boundp('GLTv_version)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_globals.il"))
)
unless(boundp('GLTf_menuBuildNode)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_menu.il"))
)
unless(boundp('GLT_addMenuItem)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_ext_interface.il"))
)
unless(boundp('GLT_litePlugin)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_lite_plugin.il"))
)

procedure(TB_pluginEnvSetup()
  TB_reset()
  when(isFile(GLT_tb_pluginLog) deleteFile(GLT_tb_pluginLog))
  GLTv_bootstrap = list(
    list('configFilePath GLT_tb_pluginConfig)
    list('loaderFilePath strcat(GLT_tb_envRoot "/src/loader.il"))
  )
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil)
    list('logFilePath GLT_tb_pluginLog)
    list('logToFile nil)
    list('logToCIW nil)
    list('maxLogLines 0)
  )))
  GLTv_registry = list(
    list('menuItems list(
      list('system nil)
      list('cmd nil)
      list('plugins nil)
    ))
    list('loadedPaths nil)
  )
)

procedure(TB_pluginNodes()
  GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
)

procedure(TB_pluginCountLabel(nodes label)
  let((count)
    count = 0
    foreach(node nodes
      when(GLTi_strEqual(GLTi_assocGet('label node) label)
        count = count + 1
      )
      let((children)
        children = GLTi_assocGet('children node)
        ; litePlugin 节点的 children 是 (funcName paramSpecs) 元数据 alist，不是子菜单节点
        when(listp(children) && children && listp(car(children)) && listp(car(car(children)))
          count = count + TB_pluginCountLabel(children label)
        )
      )
    )
    count
  )
)

procedure(TB_pluginLoad(name)
  let((path result)
    path = strcat(GLT_tb_envRoot "/src/plugins/" name)
    result = errset(loadi(path) nil)
    TB_assert(neq(result nil) sprintf(nil "load %s without error" name))
    TB_assert(eq(car(result) t) sprintf(nil "load %s returns t" name))
  )
)

;; ===================================================================
;; 加载与菜单注册幂等
;; ===================================================================

procedure(TB_test_pluginLoadAndMenuIdempotent()
  printf("--- TB_test_pluginLoadAndMenuIdempotent ---\n")
  TB_pluginEnvSetup()
  TB_assert(eq(length(TB_pluginNodes()) 0) "fresh registry has no plugins")

  TB_pluginLoad("GLT_debug_tools.il")
  TB_assert(eq(length(TB_pluginNodes()) 1) "debug tools registers one node")
  TB_pluginLoad("GLT_extract_connectivity.il")
  TB_assert(eq(length(TB_pluginNodes()) 2) "extract connectivity registers one node")
  TB_pluginLoad("GLT_lib_swap.il")
  TB_assert(eq(length(TB_pluginNodes()) 3) "lib swap registers one node")

  let((nodes)
    nodes = TB_pluginNodes()
    TB_assert(eq(TB_pluginCountLabel(nodes "debug panel") 1) "debug panel label present once")
    TB_assert(eq(TB_pluginCountLabel(nodes "connectivity") 1) "connectivity label present once")
    TB_assert(eq(TB_pluginCountLabel(nodes "Lib Swap A->B") 1) "lib swap label present once")
  )

  TB_pluginLoad("GLT_debug_tools.il")
  TB_pluginLoad("GLT_extract_connectivity.il")
  TB_pluginLoad("GLT_lib_swap.il")
  TB_assert(eq(length(TB_pluginNodes()) 3) "reloading all plugins keeps node count")
  let((nodes)
    nodes = TB_pluginNodes()
    TB_assert(eq(TB_pluginCountLabel(nodes "debug panel") 1) "debug panel still once")
    TB_assert(eq(TB_pluginCountLabel(nodes "connectivity") 1) "connectivity still once")
    TB_assert(eq(TB_pluginCountLabel(nodes "Lib Swap A->B") 1) "lib swap still once")
  )

  TB_assert(GLTi_strEqual(GLT_debugTools_version "V1.0Alpha") "debug tools version loaded")
  TB_assert(GLTi_strEqual(GLT_extConn_version "V1.0Alpha") "extract connectivity version loaded")
  TB_assert(GLTi_strEqual(GLT_libSwap_version "V1.0") "lib swap version loaded")
  TB_report("plugins load/idempotent registry")
)

;; ===================================================================
;; 纯逻辑与参数守卫
;; ===================================================================

procedure(TB_test_pluginPureLogic()
  printf("--- TB_test_pluginPureLogic ---\n")
  TB_reset()

  TB_assert(eq(GLT_extConn_parseFilterList(nil) nil) "filter nil -> nil")
  TB_assert(eq(GLT_extConn_parseFilterList(42) nil) "filter non-string -> nil")
  TB_assert(eq(GLT_extConn_parseFilterList("") nil) "filter empty -> nil")
  TB_assert(equal(GLT_extConn_parseFilterList("VDD VSS") list("VDD" "VSS"))
    "filter plain words")
  TB_assert(equal(GLT_extConn_parseFilterList("  VDD   VSS\tVNW ")
    list("VDD" "VSS" "VNW")) "filter trims multi-space/tab runs")
  TB_assert(GLT_extConn_strInList("VDD" list("VDD" "VSS")) "strInList exact hit")
  TB_assert(not(GLT_extConn_strInList("vdd" list("VDD" "VSS"))) "strInList exact case")
  TB_assert(GLT_extConn_strInListNoCase("vdd" list("VDD" "VSS")) "strInListNoCase hit")
  TB_assert(not(GLT_extConn_strInListNoCase(nil list("VDD"))) "strInListNoCase nil -> nil")
  TB_assert(not(GLT_extConn_strInListNoCase(42 list("VDD"))) "strInListNoCase non-string -> nil")

  GLTv_config = list(list('logConfig list(list('GLT_debug t))))
  TB_assert(GLT_debugTools_readDebugState() "debug state reads true")
  GLT_debugTools_debugToggleCB(nil)
  TB_assert(not(GLT_debugTools_readDebugState()) "debug toggle nil reads false")
  GLT_debugTools_debugToggleCB(t)
  TB_assert(GLT_debugTools_readDebugState() "debug toggle t reads true")
  GLTv_config = list(list('logConfig list(list('GLT_debug nil))))
  TB_assert(not(GLT_debugTools_readDebugState()) "debug state reads false")

  TB_assert(GLTi_strEqual(GLT_debugTools_mkPad(2) "    ") "mkPad")
  let((pp listText)
    pp = GLT_debugTools_pprint(list(list('a 1) list('b list(2 3))))
    TB_assert(stringp(pp) "pprint returns string")
    TB_assert(index(pp "(a 1)") "pprint renders key/value")
    listText = GLT_debugTools_listPlugins()
    TB_assert(index(listText "debug_tools") "plugin list includes debug tools")
    TB_assert(index(listText "extract_connectivity") "plugin list includes extract connectivity")
  )

  let((result)
    result = errset(GLT_libSwap_run(nil nil nil nil nil) nil)
    TB_assert(neq(result nil) "libSwap nil args no error")
    TB_assert(eq(car(result) nil) "libSwap nil args returns nil")
    result = errset(GLT_libSwap_run("" "" "" "" "") nil)
    TB_assert(neq(result nil) "libSwap empty args no error")
    TB_assert(eq(car(result) nil) "libSwap empty args returns nil")
    result = errset(GLT_libSwap_run("NoLib" "NoCell" "schematic" "A" "B") nil)
    TB_assert(neq(result nil) "libSwap missing cellview no error")
    TB_assert(eq(car(result) nil) "libSwap missing cellview returns nil")
    result = errset(GLT_libSwap_run("NoLib" nil "schematic" "A" "B") nil)
    TB_assert(neq(result nil) "libSwap partial args no error")
    TB_assert(eq(car(result) nil) "libSwap partial args returns nil")
  )
  TB_report("plugins pure logic/guards")
)

procedure(TB_run_plugins()
  printf("\n########## plugins tests ##########\n")
  TB_test_pluginLoadAndMenuIdempotent()
  TB_test_pluginPureLogic()
  when(isFile(GLT_tb_pluginLog) deleteFile(GLT_tb_pluginLog))
  printf("\n")
)

TB_run_plugins()
