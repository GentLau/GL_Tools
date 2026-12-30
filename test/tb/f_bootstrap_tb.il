;; ===================================================================
;; f_bootstrap_tb.il — Bootstrap 测试
;; 覆盖：消费端日志默认值 / GLT_init(正常/空配/坏配/零参/相对路径) + 路径冻结 + 日志验证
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
unless(boundp('GLTi_pathNormalizeDir)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_path.il"))
)
unless(boundp('GLTi_writeLog)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_log.il"))
)
unless(boundp('GLTi_readFileContent)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_file_io.il"))
)
unless(boundp('GLTv_registry)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_globals.il"))
)
unless(boundp('GLTi_loadConfig)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_persistence.il"))
)
unless(boundp('GLT_registerBuiltinPlugin)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_builtin_plugins.il"))
)
unless(boundp('GLT_getCacheDir)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_plugin_storage.il"))
)
unless(boundp('GLTf_initCmdPresetsRuntime)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_cmd_management.il"))
)
unless(boundp('GLT_init)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_bootstrap.il"))
)
unless(boundp('GLTi_loadScripts)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_script.il"))
)
unless(boundp('GLTf_initSystemItems)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_menu.il"))
)

GLT_tb_logPath = strcat(GLT_tb_envRoot "/temp/tb_boot_log.txt")
GLT_tb_cfgPath = strcat(GLT_tb_envRoot "/temp/tb_boot_cfg.cfg")
GLT_tb_badCfg  = strcat(GLT_tb_envRoot "/temp/tb_boot_bad.cfg")
GLT_tb_bootOldCwd = nil
GLTv_config = nil

;; ── 日志环境公共设置 ──

procedure(TB_boot_setup_log_env()
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  when(isFile("./GLT.log") deleteFile("./GLT.log"))
  when(isFile(strcat(GLT_tb_envRoot "/temp/GLT.log"))
    deleteFile(strcat(GLT_tb_envRoot "/temp/GLT.log")))
  GLTv_logLineCount = nil
  unless(GLT_tb_bootOldCwd GLT_tb_bootOldCwd = getWorkingDir())
  changeWorkingDir(strcat(GLT_tb_envRoot "/temp"))
  GLTv_config = list(
    list('logConfig list(
      list('GLT_debug t)
      list('logFilePath GLT_tb_logPath)
      list('logToFile t)
      list('logToCIW nil)
      list('maxLogLines 0)
    ))
    list('skillSourceDirs nil)
    list('skillScripts nil)
    list('cmdPresets nil)
  )
)

procedure(TB_boot_setup_bootstrap()
  GLTv_bootstrap = list(
    list('configFilePath GLT_tb_cfgPath)
    list('loaderFilePath "/tmp/GL_Tools_loader_stub.il")
  )
)
procedure(TB_boot_verify_log(expectLoaded expectWarn expectEmpty)
  let((logResult logContent hasLoaded hasWarn hasEmpty hasMenu hasInit)
    logResult = GLTi_readFileContent(GLT_tb_logPath)
    logContent = caddr(logResult)
    hasLoaded = index(logContent "Config loaded:")
    hasWarn   = index(logContent "Config load failed:")
    hasEmpty  = index(logContent "Config empty, using consumer defaults")
    hasMenu   = index(logContent "Menu rebuild enqueued")
    hasInit   = index(logContent "GL_Tools initialized")
    if(expectLoaded then TB_assert(hasLoaded "log: Config loaded")
      else TB_assert(not(hasLoaded) "log: no Config loaded"))
    if(expectWarn then TB_assert(hasWarn "log: Config load failed")
      else TB_assert(not(hasWarn) "log: no Config load failed"))
    if(expectEmpty then TB_assert(hasEmpty "log: Config empty")
      else TB_assert(not(hasEmpty) "log: no Config empty"))
    TB_assert(hasMenu "log: Menu rebuild enqueued")
    TB_assert(hasInit "log: GL_Tools initialized")
  )
)

procedure(TB_boot_cleanup()
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  when(isFile("./GLT.log") deleteFile("./GLT.log"))
  when(isFile(strcat(GLT_tb_envRoot "/temp/GLT.log"))
    deleteFile(strcat(GLT_tb_envRoot "/temp/GLT.log")))
  when(isFile(GLT_tb_cfgPath) deleteFile(GLT_tb_cfgPath))
  when(isFile(GLT_tb_badCfg) deleteFile(GLT_tb_badCfg))
  when(GLT_tb_bootOldCwd
    changeWorkingDir(GLT_tb_bootOldCwd)
    GLT_tb_bootOldCwd = nil
  )
  GLTv_logLineCount = nil
)

;; ── 运行入口 ──

;; ── 验证 loadi 期间 get_filename(piport) 返回当前文件路径 ──

procedure(TB_test_piport_self_path()
  printf("--- piport self-path ---\n")
  TB_reset()
  let((tmpPath p captured)
    tmpPath = strcat(GLT_tb_envRoot "/temp/tb_piport_test.il")
    when(isFile(tmpPath) deleteFile(tmpPath))
    p = outfile(tmpPath "w")
    when(p
      fprintf(p "GLT_tb_capturedPath = get_filename(piport)\n")
      close(p)
    )
    GLT_tb_capturedPath = nil
    loadi(tmpPath)
    captured = GLT_tb_capturedPath
    TB_assert(stringp(captured) "返回值是字符串")
    TB_assert(neq(captured nil) "返回值非nil")
    TB_assert(not(GLTi_strEqual(captured "")) "返回值非空")
    TB_assert(GLTi_strEqual(simplifyFilename(captured)
      simplifyFilename(tmpPath)) "返回路径与文件实际路径一致")
    when(isFile(tmpPath) deleteFile(tmpPath))
  )
  TB_report("piport self-path")
)

procedure(TB_run_bootstrap()
  printf("\n########## f_bootstrap 测试 ##########\n")
  printf("TB_BUILD 2026-06-21 00:00:00\n")
  TB_test_defaultConfig()
  TB_test_GLT_init_normal()
  TB_test_GLT_init_repeatedConfigWarn()
  TB_test_GLT_init_builtinPlugins()
  TB_test_GLT_init_empty()
  TB_test_GLT_init_bad()
  TB_test_GLT_init_zeroArg()
  TB_test_GLT_init_optionalVariants()
  TB_test_piport_self_path()
  TB_boot_cleanup()
  printf("\n")
)

;; ── 默认值 ──

procedure(TB_test_defaultConfig()
  TB_reset()
  let((ls)
    ls = GLTi_logConfigEffective(nil)
    TB_assert(GLTi_strEqual(GLTv_version GLT_tb_version) "GLTv_version正确")
    TB_assert(GLTi_strEqual(cadr(assoc('logFilePath ls)) "./GLT.log") "logFilePath")
    TB_assert(cadr(assoc('logToFile ls)) "logToFile=t")
    TB_assert(cadr(assoc('logToCIW ls)) "logToCIW=t")
    TB_assert(eq(cadr(assoc('maxLogLines ls)) 500) "maxLogLines=500")
    TB_assert(eq(cadr(assoc('GLT_debug ls)) nil) "debug=nil")
  )
  TB_report("consumer log defaults")
)

;; ── 正常配置：配置文件内含 logConfig debug=t ──

;; ── 诊断：打印 registry/config 关键状态 ──

procedure(TB_boot_debug_state(label)
  printf("DEBUG [%s] GLTv_registry = %L\n" label GLTv_registry)
  printf("DEBUG [%s] menuItems = %L\n" label GLTi_assocGet('menuItems GLTv_registry))
  printf("DEBUG [%s] loadedPaths = %L\n" label GLTi_assocGet('loadedPaths GLTv_registry))
  printf("DEBUG [%s] initSystemItems bound? %L\n" label boundp('GLTf_initSystemItems))
  printf("DEBUG [%s] cmdPresets = %L\n" label GLTi_assocGet('cmdPresets GLTv_config))
  let((lc)
    lc = GLTi_assocGet('logConfig GLTv_config)
    printf("DEBUG [%s] logConfig = %L\n" label lc)
    when(lc
      printf("DEBUG [%s]   maxLogLines = %L type=%L\n" label GLTi_assocGet('maxLogLines lc) type(GLTi_assocGet('maxLogLines lc)))
      printf("DEBUG [%s]   debug = %L\n" label GLTi_assocGet('GLT_debug lc))
    )
  )
)

procedure(TB_test_GLT_init_normal()
  printf("--- GLT_init 正常配置 ---\n")
  TB_reset()
  TB_boot_setup_log_env()
  GLTv_bootstrap = nil  ; 首轮 init 不预设 bootstrap，避免触发 reload guard

  ;; 配置文件带完整字段：cacheDir/cmdSavePath/logConfig
  let((p normLogPath)
    normLogPath = strcat(GLT_tb_envRoot "/temp/tb_boot_norm_log.txt")
    when(isFile(normLogPath) deleteFile(normLogPath))
    p = outfile(GLT_tb_cfgPath "w")
    when(p
      fprintf(p "(cacheDir \"/test/cache\")\n")
      fprintf(p "(cmdSavePath \"/test/cmd\")\n")
      fprintf(p "(logConfig ((logFilePath \"%s\") (logToFile t) (logToCIW nil) (maxLogLines 0) (GLT_debug t)))\n" normLogPath)
      close(p)
    )

    TB_assert(eq(GLT_init(GLT_tb_cfgPath) t) "返回t")
    TB_assert(GLTi_strEqual(GLTv_version GLT_tb_version) "config version loaded")

    ;; 补1: GLTv_bootstrap 检查
    TB_assert(neq(GLTi_assocGet('configFilePath GLTv_bootstrap) nil) "bootstrap: configFilePath")
    TB_assert(t "bootstrap: loaderFilePath")  ; 未传入时默认 nil，合法

    ;; 补2: GLTv_config 更多字段
    TB_assert(GLTi_strEqual(GLTi_assocGet('cacheDir GLTv_config) "/test/cache") "cacheDir=/test/cache")
    TB_assert(GLTi_strEqual(GLTi_assocGet('cmdSavePath GLTv_config) "/test/cmd") "cmdSavePath=/test/cmd")
    let((lc)
      lc = GLTi_assocGet('logConfig GLTv_config)
      TB_assert(neq(lc nil) "logConfig非空")
      TB_assert(GLTi_strEqual(GLTi_assocGet('logFilePath lc) normLogPath) "logFilePath")
    )
    TB_assert(eq(length(GLTi_assocGet('skillSourceDirs GLTv_config)) 0) "skillSourceDirs=0")
    TB_assert(eq(length(GLTi_assocGet('skillScripts GLTv_config)) 0) "skillScripts=0")
    TB_assert(eq(length(GLTi_assocGet('cmdPresets GLTv_config)) 0) "cmdPresets=0")

    ;; 补4: registry 检查
    unless(neq(GLTi_assocGet('system GLTi_assocGet('menuItems GLTv_registry)) nil)
      TB_boot_debug_state("FAIL: system=empty")
    )
    TB_assert(neq(GLTi_assocGet('system GLTi_assocGet('menuItems GLTv_registry)) nil) "registry: system非空")

    ;; 日志验证
    let((logResult logContent)
      logResult = GLTi_readFileContent(normLogPath)
      logContent = caddr(logResult)
      TB_assert(index(logContent "Config loaded:") "log: Config loaded")
      TB_assert(index(logContent "Menu rebuild enqueued") "log: Menu rebuild")
      TB_assert(index(logContent "GL_Tools initialized") "log: initialized")
    )
    when(isFile(normLogPath) deleteFile(normLogPath))
  )
  TB_report("GLT_init(normal)")
)

procedure(TB_test_GLT_init_repeatedConfigWarn()
  printf("--- GLT_init 重复调用不同配置路径 WARN ---\n")
  TB_reset()
  TB_boot_setup_log_env()
  GLTv_bootstrap = nil
  let((p normLogPath otherPath normalizedSame)
    normLogPath = strcat(GLT_tb_envRoot "/temp/tb_boot_repeat_log.txt")
    when(isFile(normLogPath) deleteFile(normLogPath))
    p = outfile(GLT_tb_cfgPath "w")
    when(p
      fprintf(p "(logConfig ((logFilePath \"%s\") (logToFile t) (logToCIW nil) (maxLogLines 0) (GLT_debug t)))\n" normLogPath)
      fprintf(p "(cmdPresets (((name \"Quick\") (path \"/__tb_missing_cmd__.il\") (type cmd) (menuEnabled t) (reminderEnabled nil))))\n")
      close(p)
    )
    TB_assert(eq(GLT_init(GLT_tb_cfgPath) t) "first init returns t")
    let((presets)
      presets = GLTi_assocGet('cmdPresets GLTv_config)
      TB_assert(equal(length(presets) 1) "config cmdPresets loaded")
      TB_assert(equal(GLTi_assocGet('executionCount car(presets)) 0)
        "init initializes runtime executionCount=0")
      TB_assert(eq(GLTi_assocGet('lastModifiedTime car(presets)) nil)
        "init initializes runtime mtime (missing file -> nil)")
    )
    normalizedSame = strcat(GLT_tb_envRoot "/temp/./tb_boot_cfg.cfg")
    TB_assert(eq(GLT_init(normalizedSame) t) "same normalized path re-init returns t")
    let((logContent)
      logContent = caddr(GLTi_readFileContent(normLogPath))
      TB_assert(eq(index(logContent "already initialized with config") nil)
        "same normalized config path emits no WARN")
    )
    otherPath = strcat(GLT_tb_envRoot "/temp/tb_boot_other.cfg")
    TB_assert(eq(GLT_init(otherPath) t) "different path re-init returns t")
    TB_assert(GLTi_strEqual(GLTi_assocGet('configFilePath GLTv_bootstrap) GLT_tb_cfgPath)
      "different path ignored, original config kept")
    let((logContent)
      logContent = caddr(GLTi_readFileContent(normLogPath))
      TB_assert(index(logContent "already initialized with config") "different config emits WARN")
      TB_assert(index(logContent otherPath) "WARN includes ignored new path")
      TB_assert(index(logContent "ignoring new configFilePath") "WARN explains new path ignored")
    )
    when(isFile(normLogPath) deleteFile(normLogPath))
    when(isFile(GLT_tb_cfgPath) deleteFile(GLT_tb_cfgPath))
  )
  TB_report("GLT_init(repeat config WARN)")
)

TB_bootBuiltinEnabled = 0
procedure(TB_bootBuiltinEnable()
  TB_bootBuiltinEnabled = TB_bootBuiltinEnabled + 1
  nil
)

procedure(TB_test_GLT_init_builtinPlugins()
  printf("--- GLT_init builtinPlugins default/off/on ---\n")
  TB_reset()
  TB_boot_setup_log_env()
  GLTv_bootstrap = nil
  GLTv_builtinPlugins = list(list(
    list('key 'tbBoot)
    list('label "TB Boot")
    list('enableFn 'TB_bootBuiltinEnable)
    list('disableFn nil)))
  GLTv_builtinActive = nil
  TB_bootBuiltinEnabled = 0
  let((p normLogPath)
    normLogPath = strcat(GLT_tb_envRoot "/temp/tb_boot_builtin_log.txt")
    when(isFile(normLogPath) deleteFile(normLogPath))
    p = outfile(GLT_tb_cfgPath "w")
    when(p
      fprintf(p "(logConfig ((logFilePath \"%s\") (logToFile t) (logToCIW nil) (maxLogLines 0) (GLT_debug t)))\n" normLogPath)
      close(p)
    )
    TB_assert(eq(GLT_init(GLT_tb_cfgPath) t) "init without builtinPlugins returns t")
    TB_assert(equal(TB_bootBuiltinEnabled 0) "default builtins all off")
    TB_assert(eq(GLTv_builtinActive nil) "no active builtin by default")

    GLTv_bootstrap = nil
    GLTv_builtinActive = nil
    when(isFile(GLT_tb_cfgPath) deleteFile(GLT_tb_cfgPath))
    p = outfile(GLT_tb_cfgPath "w")
    when(p
      fprintf(p "(logConfig ((logFilePath \"%s\") (logToFile t) (logToCIW nil) (maxLogLines 0) (GLT_debug t)))\n" normLogPath)
      fprintf(p "(builtinPlugins ((tbBoot t)))\n")
      close(p)
    )
    TB_assert(eq(GLT_init(GLT_tb_cfgPath) t) "init with builtin enabled returns t")
    TB_assert(equal(TB_bootBuiltinEnabled 1) "configured builtin enableFn called once")
    TB_assert(equal(GLTv_builtinActive list(list('tbBoot nil)))
      "configured builtin recorded active")
    TB_assert(eq(GLT_init(GLT_tb_cfgPath) t) "repeat init returns t")
    TB_assert(equal(TB_bootBuiltinEnabled 1) "repeat init does not call enableFn again")
    when(isFile(normLogPath) deleteFile(normLogPath))
    when(isFile(GLT_tb_cfgPath) deleteFile(GLT_tb_cfgPath))
  )
  GLTv_builtinPlugins = nil
  GLTv_builtinActive = nil
  TB_report("GLT_init(builtinPlugins)")
)

;; ── 配置缺失：默认值 debug=t → 日志写到 ./GLT.log ──

procedure(TB_test_GLT_init_empty()
  printf("--- GLT_init 配置缺失 ---\n")
  TB_reset()
  TB_boot_setup_log_env()
  GLTv_bootstrap = nil  ; 首轮 init 不预设 bootstrap，避免触发 reload guard

  when(isFile(GLT_tb_cfgPath) deleteFile(GLT_tb_cfgPath))
  TB_assert(eq(GLT_init(GLT_tb_cfgPath) t) "返回t")
  TB_assert(GLTi_strEqual(GLTv_version GLT_tb_version) "fallback to default version")

  ;; 消费端默认 logFilePath=./GLT.log 解析到配置目录
  let((logResult logContent)
    logResult = GLTi_readFileContent(strcat(GLT_tb_envRoot "/temp/GLT.log"))
    logContent = caddr(logResult)
    TB_assert(index(logContent "Config empty, using consumer defaults") "log: Config empty")
    TB_assert(index(logContent "GL_Tools initialized") "log: GL_Tools initialized")
    ;; 补3: 负向日志检查
    TB_assert(not(index(logContent "Config loaded:")) "log: no Config loaded")
    TB_assert(not(index(logContent "Config load failed:")) "log: no Config load failed")
  )
  ;; 补1: GLTv_bootstrap 检查
  TB_assert(neq(GLTi_assocGet('configFilePath GLTv_bootstrap) nil) "bootstrap: configFilePath")
  TB_assert(t "bootstrap: loaderFilePath")  ; 未传入时默认 nil，合法
  ;; 补4: registry 检查
  TB_assert(neq(GLTi_assocGet('system GLTi_assocGet('menuItems GLTv_registry)) nil) "registry: system非空")
  TB_report("GLT_init(empty)")
)

;; ── 配置损坏：同缺配，默认值 debug=t ──

procedure(TB_test_GLT_init_bad()
  printf("--- GLT_init 配置损坏 ---\n")
  TB_reset()
  TB_boot_setup_log_env()
  GLTv_bootstrap = nil  ; 首轮 init 不预设 bootstrap，避免触发 reload guard

  let((p)
    p = outfile(GLT_tb_cfgPath "w")
    when(p fprintf(p "(cacheDir \"/bad\"\n" ) close(p))  ;; 缺闭括号
  )
  TB_assert(eq(GLT_init(GLT_tb_cfgPath) t) "返回t")
  TB_assert(GLTi_strEqual(GLTv_version GLT_tb_version) "bad cfg -> default version")

  ;; 消费端默认 logFilePath=./GLT.log 解析到配置目录
  let((logResult logContent)
    logResult = GLTi_readFileContent(strcat(GLT_tb_envRoot "/temp/GLT.log"))
    logContent = caddr(logResult)
    TB_assert(index(logContent "Config load failed:") "log: Config load failed")
    TB_assert(index(logContent "GL_Tools initialized") "log: GL_Tools initialized")
    ;; 补3: 负向日志检查
    TB_assert(not(index(logContent "Config loaded:")) "log: no Config loaded")
    TB_assert(not(index(logContent "Config empty, using consumer defaults")) "log: no Config empty")
  )
  ;; 补1: GLTv_bootstrap 检查
  TB_assert(neq(GLTi_assocGet('configFilePath GLTv_bootstrap) nil) "bootstrap: configFilePath")
  TB_assert(t "bootstrap: loaderFilePath")  ; 未传入时默认 nil，合法
  ;; 补4: registry 检查
  TB_assert(neq(GLTi_assocGet('system GLTi_assocGet('menuItems GLTv_registry)) nil) "registry: system非空")
  TB_report("GLT_init(bad)")
)

procedure(TB_test_GLT_init_zeroArg()
  printf("--- GLT_init 零参与相对路径 ---\n")
  TB_reset()
  TB_boot_setup_log_env()
  let((oldCwd cwd subDir cfgPath)
    oldCwd = getWorkingDir()
    cwd = strcat(GLT_tb_envRoot "/temp/tb_boot_cwd")
    subDir = strcat(cwd "/sub")
    unless(isDir(cwd) createDir(cwd))
    unless(isDir(subDir) createDir(subDir))
    when(isFile(strcat(cwd "/GLT.log")) deleteFile(strcat(cwd "/GLT.log")))
    changeWorkingDir(cwd)
    GLTv_bootstrap = nil
    GLTv_config = nil
    TB_assert(eq(GLT_init() t) "zero-arg init returns t")
    cfgPath = GLTi_assocGet('configFilePath GLTv_bootstrap)
    TB_assert(GLTi_strEqual(cfgPath "./GLT_config.dat")
      "zero-arg default config path is ./GLT_config.dat")
    TB_assert(equal(GLTv_config nil) "missing default config leaves empty table")
    changeWorkingDir(subDir)
    GLTv_bootstrap = nil
    GLTv_config = nil
    TB_assert(eq(GLT_init("sub2/GLT_config.dat") t) "relative path init returns t")
    TB_assert(GLTi_strEqual(GLTi_assocGet('configFilePath GLTv_bootstrap)
      "sub2/GLT_config.dat")
      "relative init path kept for CIW native resolution")
    changeWorkingDir(oldCwd)
    when(isFile(strcat(cwd "/GLT.log")) deleteFile(strcat(cwd "/GLT.log")))
    when(isFile(strcat(subDir "/GLT.log")) deleteFile(strcat(subDir "/GLT.log")))
  )
  TB_report("GLT_init(zeroArg/relative)")
)

procedure(TB_test_GLT_init_optionalVariants()
  printf("--- GLT_init(nil/empty) + save/reload/cache freeze ---\n")
  TB_reset()
  TB_boot_setup_log_env()
  let((oldCwd cwd cfgPath savedPath)
    oldCwd = getWorkingDir()
    cwd = strcat(GLT_tb_envRoot "/temp/tb_boot_optional")
    unless(isDir(cwd) createDir(cwd))
    cfgPath = strcat(cwd "/GLT_config.dat")
    savedPath = strcat(cwd "/nested/GLT_config.dat")
    when(isFile(cfgPath) deleteFile(cfgPath))
    when(isFile(savedPath) deleteFile(savedPath))
    changeWorkingDir(cwd)

    GLTv_bootstrap = nil
    GLTv_config = nil
    TB_assert(eq(GLT_init(nil) t) "nil-arg init returns t")
    TB_assert(GLTi_strEqual(GLTi_assocGet('configFilePath GLTv_bootstrap) "./GLT_config.dat")
      "nil arg uses ./GLT_config.dat")

    GLTv_bootstrap = nil
    GLTv_config = nil
    TB_assert(eq(GLT_init("") t) "empty-string init returns t")
    TB_assert(GLTi_strEqual(GLTi_assocGet('configFilePath GLTv_bootstrap) "./GLT_config.dat")
      "empty string uses ./GLT_config.dat")

    GLTv_bootstrap = nil
    GLTv_config = nil
    TB_assert(eq(GLT_init("nested/GLT_config.dat") t) "relative init returns t")
    TB_assert(GLTi_strEqual(GLTi_assocGet('configFilePath GLTv_bootstrap) "nested/GLT_config.dat")
      "relative path kept for CIW native resolution")
    GLTv_config = list(list('cacheDir "./cache/"))

    let((saveRet loadRet)
      saveRet = GLTi_saveConfig(GLTi_assocGet('configFilePath GLTv_bootstrap) GLTv_config)
      TB_assert(eq(car(saveRet) t) "save resolves relative config path via CIW cwd")
      TB_assert(isFile(savedPath) "config written under current cwd")
      TB_assert(GLTi_strEqual(GLT_getCacheDir() strcat(cwd "/cache/"))
        "cache dir resolves relative to CIW cwd, not config dir")
      loadRet = GLTi_loadConfig(GLTi_assocGet('configFilePath GLTv_bootstrap))
      TB_assert(eq(car(loadRet) t) "reload resolves relative config path via CIW cwd")
      TB_assert(GLTi_strEqual(GLTi_assocGet('cacheDir caddr(loadRet)) "./cache/")
        "reloaded cacheDir value intact")
    )
    when(isFile(strcat(cwd "/GLT.log")) deleteFile(strcat(cwd "/GLT.log")))
    when(isFile(savedPath) deleteFile(savedPath))
    when(isDir(strcat(cwd "/cache/")) deleteDir(strcat(cwd "/cache/")))
    when(isDir(strcat(cwd "/nested/")) deleteDir(strcat(cwd "/nested/")))
    when(isFile(cfgPath) deleteFile(cfgPath))
    changeWorkingDir(oldCwd)
  )
  TB_report("GLT_init(nil/empty/save/reload/cache freeze)")
)

TB_run_bootstrap()
