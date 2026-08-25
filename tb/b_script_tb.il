;; ===================================================================
;; b_script_tb.il — b_script.il 模块 testbench
;;
;; 测试条件：
;; 1. 需先加载 u_string.il、u_path.il、b_script.il
;; 2. 需要 /share/jtliu/GLT_env/temp 可读写
;; 3. 本 tb 覆盖：扫描、去重、disabled 跳过、selfPath 排除、同名不同路径、load 成功、load 失败、forceReload、skip loaded
;; ===================================================================

GLT_tb_envRoot = "/share/jtliu/GLT_env"
GLT_tb_script_dir = strcat(GLT_tb_envRoot "/temp/tb_script_scan")
GLT_tb_script_a = strcat(GLT_tb_script_dir "/a.il")
GLT_tb_script_b = strcat(GLT_tb_script_dir "/b.ils")
GLT_tb_script_self = strcat(GLT_tb_script_dir "/self.il")
GLT_tb_script_bad = strcat(GLT_tb_script_dir "/bad.il")
GLT_tb_script_txt = strcat(GLT_tb_script_dir "/c.txt")
GLT_tb_script_disabled_dir = strcat(GLT_tb_envRoot "/temp/tb_script_disabled")
GLT_tb_script_disabled = strcat(GLT_tb_script_disabled_dir "/disabled.il")
GLT_tb_script_second_dir = strcat(GLT_tb_envRoot "/temp/tb_script_second")
GLT_tb_script_same_name = strcat(GLT_tb_script_second_dir "/a.il")
GLT_tb_script_empty_dir = strcat(GLT_tb_envRoot "/temp/tb_script_empty")

unless(boundp('GLTi_strEqual)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_string.il"))
)
unless(boundp('GLTi_pathToAbsolute)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_path.il"))
)
unless(boundp('GLTi_scanSkillScripts)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_script.il"))
)
unless(boundp('GLTi_assocGet)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_list_assoc.il"))
)
unless(boundp('GLTi_writeLog)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_log.il"))
)
unless(boundp('GLTi_readFileContent)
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

;; ── 日志测试环境 ──
GLT_tb_logPath = strcat(GLT_tb_envRoot "/temp/tb_script_log.txt")
GLTv_config = list(
  list('logConfig list(
    list('GLT_debug t)
    list('logFilePath GLT_tb_logPath)
    list('logToFile t)
    list('logToCIW nil)
    list('maxLogLines 0)
  ))
)
GLTv_logLineCount = nil

procedure(GLT_tb_script_setup()
  unless(isDir(GLT_tb_script_dir) createDir(GLT_tb_script_dir))
  unless(isDir(GLT_tb_script_disabled_dir) createDir(GLT_tb_script_disabled_dir))
  unless(isDir(GLT_tb_script_second_dir) createDir(GLT_tb_script_second_dir))
  unless(isDir(GLT_tb_script_empty_dir) createDir(GLT_tb_script_empty_dir))
  let((p)
    p = outfile(GLT_tb_script_a "w")
    when(p fprintf(p ";; a\n") close(p))

    p = outfile(GLT_tb_script_b "w")
    when(p fprintf(p ";; b\n") close(p))

    p = outfile(GLT_tb_script_self "w")
    when(p fprintf(p ";; self\n") close(p))

    p = outfile(GLT_tb_script_bad "w")
    when(p fprintf(p "(this is invalid skill syntax\n") close(p))

    p = outfile(GLT_tb_script_txt "w")
    when(p fprintf(p "ignore\n") close(p))

    p = outfile(GLT_tb_script_disabled "w")
    when(p fprintf(p ";; disabled\n") close(p))

    p = outfile(GLT_tb_script_same_name "w")
    when(p fprintf(p ";; same name, different path\n") close(p))
  )
)

procedure(GLT_tb_script_cleanup()
  when(isFile(GLT_tb_script_a) deleteFile(GLT_tb_script_a))
  when(isFile(GLT_tb_script_b) deleteFile(GLT_tb_script_b))
  when(isFile(GLT_tb_script_self) deleteFile(GLT_tb_script_self))
  when(isFile(GLT_tb_script_bad) deleteFile(GLT_tb_script_bad))
  when(isFile(GLT_tb_script_txt) deleteFile(GLT_tb_script_txt))
  when(isFile(GLT_tb_script_disabled) deleteFile(GLT_tb_script_disabled))
  when(isFile(GLT_tb_script_same_name) deleteFile(GLT_tb_script_same_name))
  when(isDir(GLT_tb_script_empty_dir) deleteDir(GLT_tb_script_empty_dir))
)

procedure(GLT_tb_test_scanSkillScripts()
  printf("=== GLTi_scanSkillScripts ===\n")
  GLT_tb_script_setup()
  let((sourceDirs existingScripts result info scripts paths)
    sourceDirs = list(
      list(GLT_tb_script_dir t)
      list(GLT_tb_script_disabled_dir nil)
      list(GLT_tb_script_second_dir t)
    )
    existingScripts = list(list(t "a.il" "unloaded" GLT_tb_script_a))
    result = GLTi_scanSkillScripts(sourceDirs existingScripts GLT_tb_script_self)
    info = cadr(result)
    scripts = caddr(result)
    TB_assert(equal(car(result) t) "scan success")
    ; a.il, b.ils, self.il, bad.il, second_dir/a.il -> 5 script files; selfPath excluded => scannedCount 4
    TB_assert(equal(GLTi_assocGet('scannedCount info) 4) "scanned count")
    ; existingScripts 已有 path=a.il，被 path 去重；b.ils、bad.il、second_dir/a.il 保留 => added 3
    TB_assert(equal(GLTi_assocGet('addedCount info) 3) "added count")
    TB_assert(equal(GLTi_assocGet('skippedCount info) 1) "skipped count")
    TB_assert(equal(GLTi_strEqual(car(car(GLTi_assocGet('skippedInfo info))) "a.il") t) "skipped a.il")
    TB_assert(equal(GLTi_strEqual(GLTi_assocGet('hint info) "Scanned 4, Added 3, Skipped 1") t) "hint matches")
    TB_assert(equal(length(scripts) 3) "new script length")
    when(scripts
      paths = list(nth(3 nth(0 scripts)) nth(3 nth(1 scripts)) nth(3 nth(2 scripts)))
      TB_assert(equal(if(member(GLT_tb_script_b paths) then t else nil) t) "contains b.ils")
      TB_assert(equal(if(member(GLT_tb_script_bad paths) then t else nil) t) "contains bad.il")
      TB_assert(equal(if(member(GLT_tb_script_same_name paths) then t else nil) t) "contains same name different path")
    )
  )
  TB_report("GLT_tb_test_scanSkillScripts")
)

procedure(GLT_tb_test_loadScripts_skip_loaded()
  printf("=== GLTi_loadScripts skip loaded ===\n")
  let((scriptList result updated)
    scriptList = list(
      list(t "a.il" "loaded" GLT_tb_script_a)
      list(nil "b.ils" "unloaded" GLT_tb_script_b)
    )
    result = GLTi_loadScripts(scriptList nil)
    updated = caddr(result)
    TB_assert(equal(car(result) t) "loadScripts success")
    TB_assert(equal(length(updated) 2) "updated length")
    TB_assert(equal(GLTi_strEqual(nth(2 car(updated)) "loaded") t) "already loaded preserved")
    TB_assert(equal(GLTi_strEqual(nth(2 nth(1 updated)) "unloaded") t) "disabled untouched")
  )
  TB_report("GLT_tb_test_loadScripts_skip_loaded")
)

procedure(GLT_tb_test_loadScripts_success_and_failure()
  printf("=== GLTi_loadScripts success/failure ===\n")
  let((scriptList result info failures updated)
    scriptList = list(
      list(t "a.il" "unloaded" GLT_tb_script_a)
      list(t "bad.il" "unloaded" GLT_tb_script_bad)
      list(nil "b.ils" "unloaded" GLT_tb_script_b)
    )
    result = GLTi_loadScripts(scriptList nil)
    info = cadr(result)
    failures = cadr(info)
    updated = caddr(result)
    TB_assert(equal(car(result) t) "mixed load success wrapper")
    TB_assert(equal(length(updated) 3) "updated count")
    TB_assert(equal(GLTi_strEqual(nth(2 nth(0 updated)) "loaded") t) "success item loaded")
    TB_assert(equal(GLTi_strEqual(nth(2 nth(1 updated)) "unloaded") t) "failure item stays unloaded")
    TB_assert(equal(GLTi_strEqual(nth(2 nth(2 updated)) "unloaded") t) "disabled item untouched")
    TB_assert(equal(length(failures) 1) "failures count")
    when(failures
      TB_assert(equal(GLTi_strEqual(car(car(failures)) GLT_tb_script_bad) t) "failure path recorded")
    )
  )
  TB_report("GLT_tb_test_loadScripts_success_and_failure")
)

procedure(GLT_tb_test_loadScripts_forceReload()
  printf("=== GLTi_loadScripts forceReload ===\n")
  let((scriptList result updated)
    scriptList = list(
      list(t "a.il" "loaded" GLT_tb_script_a)
    )
    result = GLTi_loadScripts(scriptList t)
    updated = caddr(result)
    TB_assert(equal(car(result) t) "forceReload wrapper success")
    TB_assert(equal(length(updated) 1) "forceReload count")
    when(updated
      TB_assert(equal(GLTi_strEqual(nth(2 car(updated)) "loaded") t) "forceReload keeps loaded")
    )
  )
  TB_report("GLT_tb_test_loadScripts_forceReload")
)

;; ===================================================================
;; scanSkillScripts: 边界 — 空 sourceDirs
;; ===================================================================

procedure(GLT_tb_test_scanSkillScripts_emptyDirs()
  printf("=== GLTi_scanSkillScripts empty sourceDirs ===\n")
  let((result info scripts)
    result = GLTi_scanSkillScripts(list() list() GLT_tb_script_self)
    info = cadr(result)
    scripts = caddr(result)
    TB_assert(equal(car(result) t) "empty dirs success flag")
    TB_assert(equal(GLTi_assocGet('scannedCount info) 0) "empty dirs scannedCount")
    TB_assert(equal(GLTi_assocGet('addedCount info) 0) "empty dirs addedCount")
    TB_assert(equal(GLTi_assocGet('skippedCount info) 0) "empty dirs skippedCount")
    TB_assert(equal(eq(GLTi_assocGet('skippedInfo info) nil) t) "empty dirs skippedInfo nil")
    TB_assert(equal(eq(scripts nil) t) "empty dirs scripts nil")
  )
  TB_report("GLT_tb_test_scanSkillScripts_emptyDirs")
)

;; ===================================================================
;; scanSkillScripts: 边界 — 全部 disabled
;; ===================================================================

procedure(GLT_tb_test_scanSkillScripts_allDisabled()
  printf("=== GLTi_scanSkillScripts all disabled ===\n")
  let((sourceDirs result info scripts)
    sourceDirs = list(
      list(GLT_tb_script_dir nil)
      list(GLT_tb_script_disabled_dir nil)
    )
    result = GLTi_scanSkillScripts(sourceDirs list() GLT_tb_script_self)
    info = cadr(result)
    scripts = caddr(result)
    TB_assert(equal(car(result) t) "all disabled success flag")
    TB_assert(equal(GLTi_assocGet('scannedCount info) 0) "all disabled scannedCount")
    TB_assert(equal(GLTi_assocGet('addedCount info) 0) "all disabled addedCount")
    TB_assert(equal(GLTi_assocGet('skippedCount info) 0) "all disabled skippedCount")
    TB_assert(equal(eq(GLTi_assocGet('skippedInfo info) nil) t) "all disabled skippedInfo nil")
    TB_assert(equal(eq(scripts nil) t) "all disabled scripts nil")
  )
  TB_report("GLT_tb_test_scanSkillScripts_allDisabled")
)

;; ===================================================================
;; scanSkillScripts: 相对路径 — ./temp/tb_script_scan 相对 config=temp
;; ===================================================================

procedure(GLT_tb_test_scanSkillScripts_rel()
  printf("=== GLTi_scanSkillScripts relative path ===\n")
  GLT_tb_script_setup()
  let((sourceDirs result info scripts)
    GLTv_bootstrap = list(
      list('configFilePath strcat(GLT_tb_envRoot "/temp/tb_cfg_test.cfg"))
    )
    sourceDirs = list(list("./tb_script_scan" t))
    result = GLTi_scanSkillScripts(sourceDirs list() GLT_tb_script_self)
    info = cadr(result)
    scripts = caddr(result)
    TB_assert(equal(car(result) t) "rel scan success")
    TB_assert(equal(GLTi_assocGet('scannedCount info) >= 3 t) "rel scannedCount")
    when(scripts
      TB_assert(equal(neq(scripts nil) t) "rel scripts non-nil")
    )
  )
  TB_report("GLT_tb_test_scanSkillScripts_rel")
)

;; ===================================================================
;; loadScripts: 相对路径 — 脚本路径为 ./ 相对
;; ===================================================================

procedure(GLT_tb_test_loadScripts_rel()
  printf("=== GLTi_loadScripts relative path ===\n")
  GLT_tb_script_setup()
  let((scriptList result updated)
    GLTv_bootstrap = list(
      list('configFilePath strcat(GLT_tb_envRoot "/temp/tb_cfg_test.cfg"))
    )
    ; a.il 相对路径：./tb_script_scan/a.il（相对于 temp/）
    scriptList = list(
      list(t "a.il" "unloaded" strcat("./tb_script_scan/a.il"))
      list(t "b.ils" "unloaded" strcat("./tb_script_scan/b.ils"))
    )
    result = GLTi_loadScripts(scriptList nil)
    updated = caddr(result)
    TB_assert(equal(car(result) t) "rel load success")
    when(updated
      TB_assert(equal(GLTi_strEqual(nth(2 nth(0 updated)) "loaded") t) "rel a.il loaded")
      TB_assert(equal(GLTi_strEqual(nth(2 nth(1 updated)) "loaded") t) "rel b.ils loaded")
    )
  )
  TB_report("GLT_tb_test_loadScripts_rel")
)

;; ===================================================================
;; scanSkillScripts: 边界 — 启用目录但无 .il/.ils 文件
;; ===================================================================

procedure(GLT_tb_test_scanSkillScripts_noMatchingFiles()
  printf("=== GLTi_scanSkillScripts empty dir ===\n")
  let((sourceDirs result info scripts)
    sourceDirs = list(list(GLT_tb_script_empty_dir t))
    result = GLTi_scanSkillScripts(sourceDirs list() GLT_tb_script_self)
    info = cadr(result)
    scripts = caddr(result)
    TB_assert(equal(car(result) t) "empty dir success flag")
    TB_assert(equal(GLTi_assocGet('scannedCount info) 0) "empty dir scannedCount")
    TB_assert(equal(GLTi_assocGet('addedCount info) 0) "empty dir addedCount")
    TB_assert(equal(GLTi_assocGet('skippedCount info) 0) "empty dir skippedCount")
    TB_assert(equal(eq(GLTi_assocGet('skippedInfo info) nil) t) "empty dir skippedInfo nil")
    TB_assert(equal(eq(scripts nil) t) "empty dir scripts nil")
  )
  TB_report("GLT_tb_test_scanSkillScripts_noMatchingFiles")
)

;; ===================================================================
;; loadScripts: 边界 — 全部成功（无 failures）
;; ===================================================================

procedure(GLT_tb_test_loadScripts_allSuccess()
  printf("=== GLTi_loadScripts all success ===\n")
  GLT_tb_script_setup()
  let((scriptList result info failures updated)
    scriptList = list(
      list(t "a.il" "unloaded" GLT_tb_script_a)
      list(t "b.ils" "unloaded" GLT_tb_script_b)
    )
    result = GLTi_loadScripts(scriptList nil)
    info = cadr(result)
    failures = cadr(info)
    updated = caddr(result)
    TB_assert(equal(car(result) t) "all success wrapper")
    TB_assert(equal(length(updated) 2) "all success updated count")
    TB_assert(equal(GLTi_strEqual(nth(2 nth(0 updated)) "loaded") t) "first loaded")
    TB_assert(equal(GLTi_strEqual(nth(2 nth(1 updated)) "loaded") t) "second loaded")
    TB_assert(equal(eq(failures nil) t) "failures empty")
  )
  TB_report("GLT_tb_test_loadScripts_allSuccess")
)

;; ===================================================================
;; loadScripts: 边界 — 全部失败
;; ===================================================================

procedure(GLT_tb_test_loadScripts_allFail()
  printf("=== GLTi_loadScripts all fail ===\n")
  let((scriptList result info failures updated)
    scriptList = list(
      list(t "bad1.il" "unloaded" GLT_tb_script_bad)
    )
    ; 第二个坏文件临时创建一个
    let((bad2 p)
      bad2 = strcat(GLT_tb_script_dir "/bad2.il")
      p = outfile(bad2 "w")
      when(p fprintf(p "(this is also invalid\n") close(p))
      scriptList = list(
        list(t "bad.il" "unloaded" GLT_tb_script_bad)
        list(t "bad2.il" "unloaded" bad2)
      )
      result = GLTi_loadScripts(scriptList nil)
      info = cadr(result)
      failures = cadr(info)
      updated = caddr(result)
      TB_assert(equal(car(result) t) "all fail wrapper success")
      TB_assert(equal(length(updated) 2) "all fail updated count")
      TB_assert(equal(GLTi_strEqual(nth(2 nth(0 updated)) "unloaded") t) "first stays unloaded")
      TB_assert(equal(GLTi_strEqual(nth(2 nth(1 updated)) "unloaded") t) "second stays unloaded")
      TB_assert(equal(length(failures) 2) "all fail failures count")
      when(failures
        TB_assert(equal(GLTi_strEqual(car(car(failures)) GLT_tb_script_bad) t) "first failure path")
        TB_assert(equal(GLTi_strEqual(car(cadr(failures)) bad2) t) "second failure path")
      )
      when(isFile(bad2) deleteFile(bad2))
    )
  )
  TB_report("GLT_tb_test_loadScripts_allFail")
)


procedure(GLT_tb_run_script()
  GLT_tb_test_scanSkillScripts()
  GLT_tb_test_scanSkillScripts_emptyDirs()
  GLT_tb_test_scanSkillScripts_allDisabled()
  GLT_tb_test_scanSkillScripts_noMatchingFiles()
  GLT_tb_test_loadScripts_skip_loaded()
  GLT_tb_test_loadScripts_success_and_failure()
  GLT_tb_test_loadScripts_allSuccess()
  GLT_tb_test_loadScripts_allFail()
  GLT_tb_test_loadScripts_forceReload()
  GLT_tb_test_scanSkillScripts_rel()
  GLT_tb_test_loadScripts_rel()
  printf("=== Log Output Verification ===\n")
  GLTv_logLineCount = nil

  ; ── B4 正向：不存在的目录 → getDirFiles 失败 ──
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  let((sourceDirs result logResult logContent)
    sourceDirs = list(list("/__tb_nosuch_dir__/" t))
    GLTi_scanSkillScripts(sourceDirs list() GLT_tb_script_self)
    logResult = GLTi_readFileContent(GLT_tb_logPath)
    logContent = caddr(logResult)
    TB_assert(equal(if(index(logContent "getDirFiles failed") then t else nil) t) "log: B4 getDirFiles failed")
    when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  )

  ; ── B1/B2/B3：混合 load → Loaded / Load failed / Skipping ──
  GLT_tb_script_setup()
  let((sourceDirs result)
    sourceDirs = list(list(GLT_tb_script_dir t))
    GLTi_scanSkillScripts(sourceDirs list() GLT_tb_script_self)
  )
  let((scriptList)
    scriptList = list(
      list(t "a.il" "unloaded" GLT_tb_script_a)
      list(t "bad.il" "unloaded" GLT_tb_script_bad)
      list(t "a_loaded.il" "loaded" GLT_tb_script_a)
    )
    GLTi_loadScripts(scriptList nil)
  )
  let((logResult logContent)
    logResult = GLTi_readFileContent(GLT_tb_logPath)
    logContent = caddr(logResult)
    TB_assert(equal(if(index(logContent "Loaded:") then t else nil) t) "log: B1 Loaded")
    TB_assert(equal(if(index(logContent "Load failed:") then t else nil) t) "log: B2 Load failed")
    TB_assert(equal(if(index(logContent "Skipping:") then t else nil) t) "log: B3 Skipping")
    TB_assert(equal(if(index(logContent "Executed:") then t else nil) nil) "log: no Executed cross-talk")
    TB_assert(equal(if(index(logContent "getDirFiles failed") then t else nil) nil) "log: no getDirFiles from normal dir")
  )
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  GLTv_logLineCount = nil
  GLT_tb_script_cleanup()
  TB_report("b_script")
)

GLT_tb_run_script()
