;; ===================================================================
;; f_builtin_plugins_tb.il — 声明式内置插件登记/调度测试
;; 覆盖：登记校验、重复 key 幂等、零自启、差量同步/错误隔离、
;;       四个内置插件启停闭环、Page 1 动态字段与配置读写。
;; ===================================================================

GLT_tb_envRoot = "/share/jtliu/GLT_env"
GLT_tb_bplLog = strcat(GLT_tb_envRoot "/temp/tb_builtin_log.txt")
GLT_tb_bplConfig = strcat(GLT_tb_envRoot "/temp/tb_builtin_config.dat")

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
unless(boundp('GLTi_fileExists)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_file_io.il"))
)
unless(boundp('GLTi_loadConfig)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_persistence.il"))
)
unless(boundp('GLTv_version)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_globals.il"))
)
unless(boundp('GLTf_fieldRead)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_widget_wrappers.il"))
)
load(strcat(GLT_tb_envRoot "/tb/tb_util.il"))
unless(boundp('GLTf_menuBuildNode)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_menu.il"))
)
unless(boundp('GLT_addMenuItem)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_ext_interface.il"))
)
unless(boundp('GLT_registerBuiltinPlugin)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_builtin_plugins.il"))
)
unless(boundp('GLTf_builtinPluginsPageFields)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_basic_config.il"))
)
unless(boundp('GLT_litePlugin)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_lite_plugin.il"))
)
unless(boundp('GLT_getCacheDir)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_plugin_storage.il"))
)

TB_bplEnA = 0
TB_bplDisA = 0
TB_bplEnB = 0
TB_bplDisB = 0
TB_bplEnC = 0
TB_bplEnD = 0
TB_bplDisD = 0

procedure(TB_bplResetCounts()
  TB_bplEnA = 0
  TB_bplDisA = 0
  TB_bplEnB = 0
  TB_bplDisB = 0
  TB_bplEnC = 0
  TB_bplEnD = 0
  TB_bplDisD = 0
)

procedure(TB_bplEnableA()
  TB_bplEnA = TB_bplEnA + 1
  "GLT_Menu_ext_TB_A"
)
procedure(TB_bplDisableA()
  TB_bplDisA = TB_bplDisA + 1
  t
)
procedure(TB_bplEnableB()
  TB_bplEnB = TB_bplEnB + 1
  list("GLT_Menu_ext_TB_B1" "GLT_Menu_ext_TB_B2" 42 'bad)
)
procedure(TB_bplDisableB()
  TB_bplDisB = TB_bplDisB + 1
  t
)
procedure(TB_bplEnableC()
  TB_bplEnC = TB_bplEnC + 1
  error("TB builtin enable failure")
)
procedure(TB_bplEnableD()
  TB_bplEnD = TB_bplEnD + 1
  nil
)
procedure(TB_bplDisableD()
  TB_bplDisD = TB_bplDisD + 1
  t
)

procedure(TB_bplNodes()
  GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
)

procedure(TB_bplCountLabel(nodes label)
  let((count)
    count = 0
    foreach(node nodes
      when(GLTi_strEqual(GLTi_assocGet('label node) label)
        count = count + 1
      )
      let((children)
        children = GLTi_assocGet('children node)
        when(listp(children) && children &&
             listp(car(children)) && listp(car(car(children)))
          count = count + TB_bplCountLabel(children label)
        )
      )
    )
    count
  )
)

procedure(TB_bplEnvSetup()
  TB_reset()
  TB_bplResetCounts()
  when(isFile(GLT_tb_bplLog) deleteFile(GLT_tb_bplLog))
  GLTv_bootstrap = list(list('configFilePath GLT_tb_bplConfig))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug t)
    list('logFilePath GLT_tb_bplLog)
    list('logToFile t)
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
  GLTv_initDone = nil
  GLTv_builtinPlugins = nil
  GLTv_builtinActive = nil
  when(boundp('VBGLStatusHook) VBGLStatusHook = nil)
)

procedure(TB_bplReadLog()
  let((r)
    r = GLTi_readFileContent(GLT_tb_bplLog)
    if(car(r) then caddr(r) else "")
  )
)

;; ===================================================================
;; 登记校验 / 重复 key / 零自启
;; ===================================================================

procedure(TB_test_builtinRegisterAndZeroStart()
  printf("--- TB_test_builtinRegisterAndZeroStart ---\n")
  TB_bplEnvSetup()
  TB_assert(eq(car(GLT_registerBuiltinPlugin(nil "X" 'TB_bplEnableA)) nil)
    "nil key rejected")
  TB_assert(eq(car(GLT_registerBuiltinPlugin('x "" 'TB_bplEnableA)) nil)
    "empty label rejected")
  TB_assert(eq(car(GLT_registerBuiltinPlugin('x "X" nil)) nil)
    "nil enableFn rejected")
  TB_assert(eq(car(GLT_registerBuiltinPlugin('x "X" 'TB_bplEnableA 42)) nil)
    "invalid disableFn rejected")
  TB_assert(eq(GLTv_builtinPlugins nil) "rejected registrations leave metadata empty")

  TB_assert(equal(GLT_registerBuiltinPlugin('alpha "Alpha" 'TB_bplEnableA 'TB_bplDisableA)
    list(t "")) "valid registration returns (t \"\")")
  TB_assert(eq(length(GLTv_builtinPlugins) 1) "first builtin registered")
  TB_assert(eq(GLTi_assocGet('key car(GLTv_builtinPlugins)) 'alpha) "metadata key stored")
  TB_assert(GLTi_strEqual(GLTi_assocGet('label car(GLTv_builtinPlugins)) "Alpha")
    "metadata label stored")
  TB_assert(equal(TB_bplNodes() nil) "registration does not create menus")
  TB_assert(eq(TB_bplEnA 0) "registration never invokes enableFn")

  TB_assert(equal(GLT_registerBuiltinPlugin('alpha "Alpha2" 'TB_bplEnableB)
    list(t "")) "duplicate key update accepted")
  TB_assert(eq(length(GLTv_builtinPlugins) 1) "duplicate key updates in place")
  TB_assert(GLTi_strEqual(GLTi_assocGet('label car(GLTv_builtinPlugins)) "Alpha2")
    "duplicate key label updated")
  TB_assert(eq(GLTi_assocGet('enableFn car(GLTv_builtinPlugins)) 'TB_bplEnableB)
    "duplicate key enableFn updated")
  TB_assert(eq(GLTi_assocGet('disableFn car(GLTv_builtinPlugins)) nil)
    "duplicate key optional disableFn updated")
  TB_assert(equal(TB_bplNodes() nil) "metadata update does not create menus")
  TB_assert(eq(TB_bplEnB 0) "metadata update never invokes enableFn")

  GLT_registerBuiltinPlugin('beta "Beta" 'TB_bplEnableD)
  TB_assert(eq(length(GLTv_builtinPlugins) 2) "second key appended")
  TB_assert(eq(GLTi_assocGet('key car(cdr(GLTv_builtinPlugins))) 'beta)
    "declaration order preserved")
  TB_assert(equal(GLTf_builtinConfigMap(nil) nil) "missing config -> nil map")
  TB_assert(equal(GLTf_builtinConfigMap(list(list('builtinPlugins list(
    list('alpha t) list('beta nil)))))
    list(list('alpha t) list('beta nil))) "config map returns declared pairs")
  TB_assert(equal(cadr(assoc('alpha GLTf_builtinConfigMap(
    list(list('builtinPlugins list(list('alpha t))))))) t)
    "map target t resolves true")
  TB_assert(equal(cadr(assoc('alpha GLTf_builtinConfigMap(
    list(list('builtinPlugins list(list('alpha nil))))))) nil)
    "map target nil resolves false")
  TB_report("builtin registration / zero self-start")
)

;; ===================================================================
;; 差量同步 / 错误隔离
;; ===================================================================

procedure(TB_test_builtinSyncDiff()
  printf("--- TB_test_builtinSyncDiff ---\n")
  TB_bplEnvSetup()
  GLT_registerBuiltinPlugin('a "Plugin A" 'TB_bplEnableA 'TB_bplDisableA)
  GLT_registerBuiltinPlugin('b "Plugin B" 'TB_bplEnableB 'TB_bplDisableB)
  GLT_registerBuiltinPlugin('c "Plugin C" 'TB_bplEnableC)
  GLT_registerBuiltinPlugin('d "Plugin D" 'TB_bplEnableD 'TB_bplDisableD)
  let((config active aEntry bEntry dEntry cEntry)
    config = list(list('logConfig list(
      list('GLT_debug t)
      list('logFilePath GLT_tb_bplLog)
      list('logToFile t)
      list('logToCIW nil)
      list('maxLogLines 0)
    )) list('builtinPlugins list(
      list('a t) list('b t) list('c t) list('d t)
    )))
    GLTf_syncBuiltinPlugins(config)
    active = GLTv_builtinActive
    TB_assert(eq(length(active) 3) "failed plugin not active; others active")
    aEntry = assoc('a active)
    bEntry = assoc('b active)
    cEntry = assoc('c active)
    dEntry = assoc('d active)
    TB_assert(neq(aEntry nil) "a active")
    TB_assert(equal(cadr(aEntry) list("GLT_Menu_ext_TB_A"))
      "single-string enable return normalized to list")
    TB_assert(neq(bEntry nil) "b active")
    TB_assert(equal(cadr(bEntry) list("GLT_Menu_ext_TB_B1" "GLT_Menu_ext_TB_B2"))
      "list enable return keeps only strings")
    TB_assert(eq(cEntry nil) "enable exception isolated from active list")
    TB_assert(neq(dEntry nil) "nil-return enable still marked active")
    TB_assert(eq(cadr(dEntry) nil) "nil-return enable records empty id list")
    TB_assert(equal(TB_bplEnA 1) "enable a called once")
    TB_assert(equal(TB_bplEnB 1) "enable b called once")
    TB_assert(equal(TB_bplEnC 1) "enable c attempted once")
    TB_assert(equal(TB_bplEnD 1) "enable d called once")
    TB_assert(index(TB_bplReadLog() "Built-in plugin enable failed: Plugin C")
      "enable exception logged as ERROR")
    ; same config -> no duplicate activation; failed C retries
    GLTf_syncBuiltinPlugins(config)
    TB_assert(equal(TB_bplEnA 1) "unchanged active a not re-enabled")
    TB_assert(equal(TB_bplEnB 1) "unchanged active b not re-enabled")
    TB_assert(equal(TB_bplEnD 1) "active d with nil ids not re-enabled")
    TB_assert(equal(TB_bplEnC 2) "failed plugin retried on next sync")
    ; turn everything off
    GLTf_syncBuiltinPlugins(list(list('builtinPlugins nil)))
    TB_assert(eq(GLTv_builtinActive nil) "all plugins inactive after disable")
    TB_assert(equal(TB_bplDisA 1) "disable a called")
    TB_assert(equal(TB_bplDisB 1) "disable b called")
    TB_assert(equal(TB_bplDisD 1) "disable d called")
    TB_assert(eq(length(TB_bplNodes()) 0) "fake menus remain clean")
  )
  TB_report("builtin diff sync / error isolation")
)

;; ===================================================================
;; 首批 4 个内置插件闭环
;; ===================================================================

procedure(TB_test_fourBuiltinsLifecycle()
  printf("--- TB_test_fourBuiltinsLifecycle ---\n")
  TB_bplEnvSetup()
  loadi(strcat(GLT_tb_envRoot "/src/builtin_plugins/GLT_debug_tools.il"))
  loadi(strcat(GLT_tb_envRoot "/src/builtin_plugins/GLT_extract_connectivity.il"))
  loadi(strcat(GLT_tb_envRoot "/src/builtin_plugins/GLT_lib_swap.il"))
  loadi(strcat(GLT_tb_envRoot "/src/builtin_plugins/GLT_setup_manager.il"))
  TB_assert(eq(length(GLTv_builtinPlugins) 4) "four builtin plugins registered")
  TB_assert(GLTi_strEqual(GLT_setupMgr_version "V1.1.0") "setup manager version loaded")
  TB_assert(eq(length(TB_bplNodes()) 0) "loading four builtins creates zero menus")
  TB_assert(not(boundp('VBGLStatusHook)) "VBGLStatusHook untouched before enable")
  TB_assert(equal(length(GLTf_builtinPluginsPageFields()) 5)
    "four builtins render Built-in Plugins frame plus four checkboxes")

  let((cfg nodes active)
    cfg = list(
      list('cacheDir strcat(GLT_tb_envRoot "/temp/tb_builtin_cache/"))
      list('builtinPlugins list(
        list('debugTools t)
        list('extractConn t)
        list('libSwap t)
        list('setupManager t)
      ))
    )
    GLTf_syncBuiltinPlugins(cfg)
    TB_assert(eq(length(GLTv_builtinActive) 4) "four builtin plugins active")
    nodes = TB_bplNodes()
    TB_assert(eq(TB_bplCountLabel(nodes "debug panel") 1) "debug panel menu enabled")
    TB_assert(eq(TB_bplCountLabel(nodes "connectivity") 1) "connectivity menu enabled")
    TB_assert(eq(TB_bplCountLabel(nodes "Lib Swap A->B") 1) "lib swap menu enabled")
    TB_assert(eq(TB_bplCountLabel(nodes "Setup Manager") 1) "setup manager menu enabled")
    TB_assert(equal(VBGLStatusHook 'GLT_setupMgr_refresh)
      "setup manager hook installed on enable")
    foreach(active GLTv_builtinActive
      TB_assert(neq(cadr(active) nil) "every builtin returned a menu id")
    )
    ; repeat sync is idempotent
    GLTf_syncBuiltinPlugins(cfg)
    nodes = TB_bplNodes()
    TB_assert(eq(TB_bplCountLabel(nodes "debug panel") 1)
      "repeat sync keeps debug menu single")
    TB_assert(eq(TB_bplCountLabel(nodes "Setup Manager") 1)
      "repeat sync keeps setup manager menu single")
    ; disable all
    GLTf_syncBuiltinPlugins(list(list('builtinPlugins nil)))
    TB_assert(eq(GLTv_builtinActive nil) "all four builtins inactive")
    nodes = TB_bplNodes()
    TB_assert(eq(TB_bplCountLabel(nodes "debug panel") 0) "debug menu removed")
    TB_assert(eq(TB_bplCountLabel(nodes "connectivity") 0) "connectivity menu removed")
    TB_assert(eq(TB_bplCountLabel(nodes "Lib Swap A->B") 0) "lib swap menu removed")
    TB_assert(eq(TB_bplCountLabel(nodes "Setup Manager") 0) "setup manager menu removed")
    TB_assert(not(boundp('VBGLStatusHook) && VBGLStatusHook)
      "setup manager hook cleared on disable")
  )
  TB_report("four builtin plugin lifecycle")
)

;; ===================================================================
;; Page 1 动态字段与配置采集
;; ===================================================================

procedure(TB_test_builtinDynamicUiFields()
  printf("--- TB_test_builtinDynamicUiFields ---\n")
  TB_bplEnvSetup()
  GLT_registerBuiltinPlugin('alpha "Alpha" 'TB_bplEnableA 'TB_bplDisableA)
  GLT_registerBuiltinPlugin('beta "Beta" 'TB_bplEnableB)
  let((fields f1 f2 cfg collected)
    fields = GLTf_builtinPluginsPageFields()
    TB_assert(equal(length(fields) 3) "frame + two dynamic checkbox fields")
    f1 = GLTf_builtinPluginFieldSym('alpha)
    f2 = GLTf_builtinPluginFieldSym('beta)
    TB_assert(symbolp(f1) && symbolp(f2) && !equal(f1 f2)
      "dynamic field symbols are distinct")
    GLTv_config = list(list('builtinPlugins list(list('alpha t) list('unknownKey t))))
    GLTf_fillBuiltinPluginFields(GLTv_config)
    TB_assert(GLTf_fieldRead('tabPage_Basic_Config f1) "fill reads configured t")
    TB_assert(not(GLTf_fieldRead('tabPage_Basic_Config f2)) "fill missing key as nil")
    GLTf_fieldSet('tabPage_Basic_Config f2 t)
    cfg = GLTf_collectBuiltinPluginSettings()
    TB_assert(equal(length(cfg) 3) "collect declared + unknown preserved")
    TB_assert(equal(cadr(assoc('alpha cfg)) t) "collect declared alpha")
    TB_assert(equal(cadr(assoc('beta cfg)) t) "collect declared beta")
    TB_assert(equal(cadr(assoc('unknownKey cfg)) t) "unknown builtin key preserved")
    GLTf_defaultsBuiltinPluginFields()
    TB_assert(not(GLTf_fieldRead('tabPage_Basic_Config f1)) "defaults clears alpha")
    TB_assert(not(GLTf_fieldRead('tabPage_Basic_Config f2)) "defaults clears beta")
    TB_assert(equal(length(GLTv_builtinPlugins) 2) "defaults does not change metadata")
    TB_assert(eq(GLTv_builtinActive nil) "UI helpers do not activate plugins")
  )
  TB_report("builtin Page 1 dynamic fields")
)

procedure(TB_run_builtin_plugins()
  printf("\n########## f_builtin_plugins tests ##########\n")
  TB_test_builtinRegisterAndZeroStart()
  TB_test_builtinSyncDiff()
  TB_test_fourBuiltinsLifecycle()
  TB_test_builtinDynamicUiFields()
  when(isFile(GLT_tb_bplLog) deleteFile(GLT_tb_bplLog))
  printf("\n")
)

TB_run_builtin_plugins()
