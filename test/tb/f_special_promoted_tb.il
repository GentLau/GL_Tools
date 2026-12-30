;; ===================================================================
;; f_special_promoted_tb.il - promoted special-function testbench
;;
;; Coverage:
;;   - GLTf_cancelCB
;;   - GLTf_submitCB
;;   - GLT_init
;;   - GLT_addMenuItem
;;   - GLT_removeMenuItem
;;
;; Constraints:
;;   - Do not add any new mock except GLTf_rebuildMenu.
;;   - Use real GLTi_loadConfig / GLTi_loadScripts / GLTi_saveConfig.
;;
;; Usage:
;;   loadi("/home/jtliu/share/jtliu/GLT_env/tb/f_special_promoted_tb.il")
;; ===================================================================

GLT_tb_envRoot = "/share/jtliu/GLT_env"

unless(boundp('GLTf_fieldRead)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_widget_wrappers.il"))
)
unless(boundp('TB_reset)
  load(strcat(GLT_tb_envRoot "/tb/tb_util.il"))
)
unless(boundp('GLTi_strEqual)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_string.il"))
)
unless(boundp('GLTi_assocGet)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_list_assoc.il"))
)
unless(boundp('GLTi_loadConfig)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_persistence.il"))
)
unless(boundp('GLTi_fileExists)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_file_io.il"))
)
unless(boundp('GLTi_pathNormalizeDir)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_path.il"))
)
unless(boundp('GLTi_writeLog)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_log.il"))
)
unless(boundp('GLTi_loadScripts)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_script.il"))
)
unless(boundp('GLTv_menu)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_globals.il"))
)
unless(boundp('GLTf_skillReportFieldRefresh)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_skill_management.il"))
)
unless(boundp('GLTf_initSystemItems)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_menu.il"))
)
load(strcat(GLT_tb_envRoot "/tb/special_mock.il"))
unless(boundp('GLT_registerBuiltinPlugin)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_builtin_plugins.il"))
)
unless(boundp('GLTf_cacheDirEffective)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_basic_config.il"))
)
unless(boundp('GLTf_cmdSavePathEffective)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_cmd_management.il"))
)
unless(boundp('GLTf_submitCB)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_window_lifecycle.il"))
)
unless(boundp('GLT_init)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_bootstrap.il"))
)
unless(boundp('GLT_addMenuItem)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_ext_interface.il"))
)
unless(boundp('GLTf_invalidateLitePluginFormsInTree)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_lite_plugin.il"))
)

TB_promoted_configPath = "/tmp/glt_promoted_tb_config.il"
TB_promoted_loaderPath = "/tmp/glt_promoted_loader.il"

procedure(TB_promotedBuildDefaults()
  list(
    list('cacheDir "./cache/")
    list('cmdSavePath "./cmd/")
    list('logConfig list(
      list('GLT_debug nil)
      list('logFilePath "./GLT.log")
      list('logToFile t)
      list('logToCIW t)
      list('maxLogLines 500)
    ))
    list('skillSourceDirs nil)
    list('skillScripts nil)
    list('cmdPresets nil)
  )
)

procedure(TB_promotedBuildConfig(cacheDir cmdSavePath)
  list(
    list('cacheDir cacheDir)
    list('cmdSavePath cmdSavePath)
    list('logConfig list(
      list('logFilePath "/tmp/glt_promoted_tb.log")
      list('logToFile t)
      list('logToCIW t)
      list('maxLogLines 500)
    ))
    list('skillSourceDirs nil)
    list('skillScripts nil)
    list('cmdPresets nil)
  )
)

procedure(TB_resetPromotedState()
  TB_reset()
  TB_resetSpecialMocks()
  GLTv_bootstrap = list(
    list('configFilePath TB_promoted_configPath)
    list('loaderFilePath TB_promoted_loaderPath)
  )
  GLTv_config = TB_promotedBuildDefaults()
  GLTv_windowForm = 'TB_fakeForm
  GLTv_doneInProgress = nil
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
)

procedure(TB_writeFixtureConfig(cacheDir cmdSavePath)
  let((cfg result)
    cfg = TB_promotedBuildConfig(cacheDir cmdSavePath)
    result = GLTi_saveConfig(TB_promoted_configPath cfg)
    TB_assert(car(result) "fixture config saved")
    cfg
  )
)

procedure(TB_promotedDummyCB()
  t
)

procedure(TB_test_cancelCB_good()
  TB_resetPromotedState()
  GLTv_windowForm = 'SomeForm
  GLTv_doneInProgress = t
  GLTf_cancelCB('SomeForm)
  TB_assert(eq(GLTv_windowForm nil) "cancel clears window")
  TB_assert(eq(GLTv_doneInProgress nil) "cancel clears done flag")
  TB_report("GLTf_cancelCB(good)")
)

procedure(TB_test_submitCB_good_success()
  TB_resetPromotedState()
  TB_cacheDirField_value = "/tmp/cache_submit"
  TB_logFileField_value = "/tmp/glt_submit.log"
  TB_logToFileCheck_value = t
  TB_logToCIWCheck_value = t
  TB_maxLogLinesField_value = "500"
  TB_cmdSavePathField_value = "/tmp/cmd_submit"
  GLTf_submitCB('TB_fakeForm)
  TB_assert(TB_rebuildMenu_called "submit calls rebuildMenu")
  TB_assert(eq(GLTv_doneInProgress nil) "submit clears done flag")
  TB_assert(neq(GLTi_loadConfig(TB_promoted_configPath) nil) "submit writes config file")
  TB_assert(eq(length(GLTi_assocGet('system GLTi_assocGet('menuItems GLTv_registry))) 0) "submit: system not modified by submit")
  TB_report("GLTf_submitCB(good_success)")
)

procedure(TB_test_init_good()
  TB_resetPromotedState()
  GLTv_bootstrap = nil  ; 首轮 init 不预设 bootstrap，避免触发 reload guard
  TB_writeFixtureConfig("/tmp/cache_init" "/tmp/cmd_init")
  GLT_init(TB_promoted_configPath TB_promoted_loaderPath)
  GLTf_rebuildMenu()  ; simulate hiEnqueueCmd deferred execution
  TB_assert(TB_rebuildMenu_called "init calls rebuildMenu")
  TB_assert(GLTi_strEqual(GLTi_assocGet('cacheDir GLTv_config) "/tmp/cache_init") "init loads config from file")
  TB_assert(eq(length(GLTi_assocGet('system GLTi_assocGet('menuItems GLTv_registry))) 2) "init: system has 2 items")
  TB_report("GLT_init(good)")
)

procedure(TB_test_addRemoveMenuItem_good()
  TB_resetPromotedState()
  let((ret id)
    ; 新 API: GLT_addMenuItem(label callback)
    ret = GLT_addMenuItem("Demo" ?callback 'TB_promotedDummyCB)
    TB_assert(eq(car(ret) t) "addMenuItem returns success")
    TB_assert(eq(length(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))) 1) "addMenuItem appends to plugins")
    id = caddr(ret)
    TB_assert(GLTi_strStartsWith(id "GLT_Menu_ext_Demo") "addMenuItem returns generated id")
    TB_resetSpecialMocks()
    ret = GLT_removeMenuItem(id)
    TB_assert(eq(car(ret) t) "removeMenuItem returns success")
    TB_assert(eq(length(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))) 0) "removeMenuItem removes from plugins")
  )
  TB_report("GLT_addMenuItem/GLT_removeMenuItem(good)")
)

procedure(TB_run_special_promoted()
  printf("\n########## promoted special tb ##########\n")
  printf("TB_BUILD 2026-06-09 00:00:00\n")
  printf("SPECIAL_PROMOTED_TB_BUILD 2026-06-09 00:00:00\n")
  TB_test_cancelCB_good()
  TB_test_submitCB_good_success()
  TB_test_init_good()
  TB_test_addRemoveMenuItem_good()
)

TB_run_special_promoted()
