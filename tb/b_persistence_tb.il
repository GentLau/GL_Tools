;; ===================================================================
;; b_persistence_tb.il — b_persistence.il 模块 testbench
;;
;; 测试条件：
;; 1. 需先加载 u_string.il、u_list_assoc.il、u_persistence_codec.il、b_persistence.il
;; 2. 使用 /share/jtliu/GLT_env/temp/tb_config.cfg 作为临时配置文件
;; 3. 覆盖：round-trip、status 剥离/恢复、空列表、缺失文件、错误文件
;; ===================================================================

GLT_tb_envRoot = "/share/jtliu/GLT_env"
GLT_tb_configFile = strcat(GLT_tb_envRoot "/temp/tb_config.cfg")
GLT_tb_roDir = strcat(GLT_tb_envRoot "/tb_ro")
GLT_tb_roConfig = strcat(GLT_tb_roDir "/tb_save_test.cfg")
GLT_tb_naDir = strcat(GLT_tb_envRoot "/tb_na")
GLT_tb_naConfig = strcat(GLT_tb_naDir "/test_config.cfg")

unless(boundp('GLTi_strEqual)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_string.il"))
)
unless(boundp('GLTi_assocGet)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_list_assoc.il"))
)
unless(boundp('GLTi_pathToAbsolute)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_path.il"))
)
unless(boundp('GLTi_decodeSkillScriptDiskEntry)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_persistence_codec.il"))
)
unless(boundp('GLTi_loadConfig)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_persistence.il"))
)
unless(boundp('GLTi_fileExists)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_file_io.il"))
)

TB_total = 0
TB_passed = 0
TB_failed = 0

procedure(TB_assert(condition message)
  TB_total = TB_total + 1
  if(condition then
    TB_passed = TB_passed + 1
    printf("  [PASS] %s\n" message)
  else
    TB_failed = TB_failed + 1
    printf("  [FAIL] %s\n" message)
  )
)

procedure(TB_report(testName)
  printf("\n===== %s =====\n" testName)
  printf("Total: %d  Passed: %d  Failed: %d\n" TB_total TB_passed TB_failed)
)

procedure(GLT_tb_read_file_text(path)
  let((port line text)
    text = ""
    port = infile(path)
    if(port then
      while(gets(line port)
        text = strcat(text line)
      )
      close(port)
      text
    else
      ""
    )
  )
)

procedure(GLT_tb_build_sample_config()
  list(
    list('cacheDir "/tmp/cache/")
    list('cmdSavePath "/tmp/cmd/")
    list('logConfig list(
      list('logFilePath "/tmp/log.log")
      list('logToFile t)
      list('logToCIW nil)
      list('maxLogLines 123)
    ))
    list('skillSourceDirs list(list("/dir1/" t) list("/dir2/" nil)))
    list('skillScripts list(
      list(t "a.il" "loaded" "/dir1/a.il")
      list(nil "b.il" "unloaded" "/dir2/b.il")
    ))
    list('cmdPresets list(
      list("Cmd1" "/tmp/cmd/Cmd1.il" 'cmd t nil 0 "2026-01-01")
    ))
  )
)

procedure(GLT_tb_build_minimal_config()
  list(
    list('cacheDir "/tmp/min-cache/")
    list('cmdSavePath "/tmp/min-cmd/")
    list('logConfig list(
      list('logFilePath "/tmp/min.log")
      list('logToFile nil)
      list('logToCIW t)
      list('maxLogLines 0)
    ))
    list('skillSourceDirs nil)
    list('skillScripts nil)
    list('cmdPresets nil)
  )
)

procedure(GLT_tb_test_save_and_load_config()
  printf("=== GLTi_saveConfig + GLTi_loadConfig ===\n")
  when(isFile(GLT_tb_configFile) deleteFile(GLT_tb_configFile))
  let((config saveResult loadResult loaded rawText skillScripts)
    config = GLT_tb_build_sample_config()
    saveResult = GLTi_saveConfig(GLT_tb_configFile config)
    TB_assert(equal(car(saveResult) t) "save success")

    rawText = GLT_tb_read_file_text(GLT_tb_configFile)
    TB_assert(equal(GLTi_strEqual(rawText "") nil) "written file not empty")
    TB_assert(equal(pcreMatchp("\"loaded\"" rawText) nil) "disk strips loaded status")
    TB_assert(equal(pcreMatchp("\"unloaded\"" rawText) nil) "disk strips unloaded status")

    loadResult = GLTi_loadConfig(GLT_tb_configFile)
    TB_assert(equal(car(loadResult) t) "load success")
    loaded = caddr(loadResult)
    TB_assert(equal(GLTi_strEqual(GLTi_assocGet('cacheDir loaded) "/tmp/cache/") t) "cacheDir preserved")
    TB_assert(equal(GLTi_strEqual(GLTi_assocGet('cmdSavePath loaded) "/tmp/cmd/") t) "cmdSavePath preserved")
    TB_assert(equal(length(GLTi_assocGet('skillSourceDirs loaded)) 2) "skillSourceDirs count")
    TB_assert(equal(length(GLTi_assocGet('cmdPresets loaded)) 1) "cmdPresets count")

    skillScripts = GLTi_assocGet('skillScripts loaded)
    TB_assert(equal(length(skillScripts) 2) "skillScripts count")
    when(skillScripts
      TB_assert(equal(GLTi_strEqual(nth(2 nth(0 skillScripts)) "unloaded") t) "decoded first status unloaded")
      TB_assert(equal(GLTi_strEqual(nth(2 nth(1 skillScripts)) "unloaded") t) "decoded second status unloaded")
      TB_assert(equal(GLTi_strEqual(nth(3 nth(0 skillScripts)) "/dir1/a.il") t) "decoded path preserved")
    )
  )
  TB_report("GLT_tb_test_save_and_load_config")
)

procedure(GLT_tb_test_save_and_load_minimal_config()
  printf("=== GLTi_saveConfig + GLTi_loadConfig minimal/empty lists ===\n")
  when(isFile(GLT_tb_configFile) deleteFile(GLT_tb_configFile))
  let((config saveResult loadResult loaded)
    config = GLT_tb_build_minimal_config()
    saveResult = GLTi_saveConfig(GLT_tb_configFile config)
    TB_assert(equal(car(saveResult) t) "minimal save success")
    loadResult = GLTi_loadConfig(GLT_tb_configFile)
    TB_assert(equal(car(loadResult) t) "minimal load success")
    loaded = caddr(loadResult)
    TB_assert(equal(GLTi_strEqual(GLTi_assocGet('cacheDir loaded) "/tmp/min-cache/") t) "minimal cacheDir")
    TB_assert(equal(GLTi_strEqual(GLTi_assocGet('cmdSavePath loaded) "/tmp/min-cmd/") t) "minimal cmdSavePath")
    TB_assert(equal(GLTi_assocGet('skillSourceDirs loaded) nil) "minimal skillSourceDirs empty")
    TB_assert(equal(GLTi_assocGet('skillScripts loaded) nil) "minimal skillScripts empty")
    TB_assert(equal(GLTi_assocGet('cmdPresets loaded) nil) "minimal cmdPresets empty")
  )
  TB_report("GLT_tb_test_save_and_load_minimal_config")
)

procedure(GLT_tb_test_loadConfig_missing_file()
  printf("=== GLTi_loadConfig missing file ===\n")
  when(isFile(GLT_tb_configFile) deleteFile(GLT_tb_configFile))
  let((result)
    result = GLTi_loadConfig(GLT_tb_configFile)
    TB_assert(equal(car(result) t) "missing file success flag")
    TB_assert(equal(caddr(result) nil) "missing file nil config")
  )
  TB_report("GLT_tb_test_loadConfig_missing_file")
)

procedure(GLT_tb_test_loadConfig_syntax_error()
  printf("=== GLTi_loadConfig syntax error ===\n")
  when(isFile(GLT_tb_configFile) deleteFile(GLT_tb_configFile))
  let((p result)
    p = outfile(GLT_tb_configFile "w")
    when(p
      fprintf(p "(version 4\n")
      close(p)
    )
    result = GLTi_loadConfig(GLT_tb_configFile)
    TB_assert(equal(car(result) nil) "syntax error returns failure")
    TB_assert(equal(GLTi_strEqual(cadr(result) "config syntax error") t) "syntax error message")
  )
  TB_report("GLT_tb_test_loadConfig_syntax_error")
)

procedure(GLT_tb_test_loadConfig_extra_close_paren()
  printf("=== GLTi_loadConfig extra close paren ===\n")
  when(isFile(GLT_tb_configFile) deleteFile(GLT_tb_configFile))
  let((p result)
    p = outfile(GLT_tb_configFile "w")
    when(p
      fprintf(p ")))\n")
      close(p)
    )
    ; parenDepth 从 0 开始，第一个 ) → -1 → 触发 return(list(nil "config syntax error"))
    result = GLTi_loadConfig(GLT_tb_configFile)
    TB_assert(equal(car(result) nil) "extra close paren returns failure")
    TB_assert(equal(GLTi_strEqual(cadr(result) "config syntax error") t) "extra close paren error msg")
  )
  TB_report("GLT_tb_test_loadConfig_extra_close_paren")
)

procedure(GLT_tb_test_saveConfig_unwritable()
  printf("=== GLTi_saveConfig unwritable path ===\n")
  let((result)
    result = GLTi_saveConfig("/root/__glt_tb_no_permission__.cfg" GLT_tb_build_minimal_config())
    TB_assert(equal(car(result) nil) "unwritable returns failure")
    TB_assert(equal(GLTi_strEqual(cadr(result) "cannot create config file") t) "unwritable error msg")
  )
  TB_report("GLT_tb_test_saveConfig_unwritable")
)

;; GLTi_loadConfig --- tb_na(000): isFile 不抛信号 → 视为文件不存在 → 空配置
procedure(GLT_tb_test_loadConfig_noAccess()
  printf("=== GLTi_loadConfig no-access dir ===\n")
  let((result)
    result = GLTi_loadConfig(GLT_tb_naConfig)
    TB_assert(equal(car(result) t) "loadConfig no-access success")
    TB_assert(equal(caddr(result) nil) "loadConfig no-access nil config")
  )
  TB_report("GLT_tb_test_loadConfig_noAccess")
)

;; GLTi_saveConfig --- tb_ro(555): WSL2下NTFS不强制Unix权限，操作仍成功
procedure(GLT_tb_test_saveConfig_readOnly()
  printf("=== GLTi_saveConfig read-only dir ===\n")
  let((result)
    result = GLTi_saveConfig(GLT_tb_roConfig GLT_tb_build_minimal_config())
    TB_assert(equal(car(result) t) "saveConfig read-only ok(WSL2)")
    TB_assert(equal(GLTi_strEqual(cadr(result) "") t) "saveConfig read-only ok(WSL2)")
  )
  TB_report("GLT_tb_test_saveConfig_readOnly")
)

procedure(GLT_tb_persistence_cleanup()
  when(isFile(GLT_tb_configFile) deleteFile(GLT_tb_configFile))
)

procedure(GLT_tb_run_persistence()
  GLT_tb_test_save_and_load_config()
  GLT_tb_test_save_and_load_minimal_config()
  GLT_tb_test_loadConfig_missing_file()
  GLT_tb_test_loadConfig_syntax_error()
  GLT_tb_test_loadConfig_extra_close_paren()
  GLT_tb_test_saveConfig_unwritable()
  GLT_tb_test_loadConfig_noAccess()
  GLT_tb_test_saveConfig_readOnly()
  GLT_tb_persistence_cleanup()
  TB_report("b_persistence")
)

GLT_tb_run_persistence()
