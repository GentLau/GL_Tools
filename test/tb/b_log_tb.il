;; ===================================================================
;; b_log_tb.il — b_log.il 模块 testbench
;;
;; 测试条件：
;; 1. 需先加载 u_string.il、u_list_assoc.il、b_log.il
;; 2. 需提供全局变量 GLTv_config，且其中含 logConfig
;; 3. 使用 /share/jtliu/GLT_env/temp/tb_log.log 作为临时日志文件
;; 4. 覆盖：基本写、debug 门控、轮转、maxLines=0、开关组合、
;;          ERROR/INFO/WARN/DEBUG 四级、首次惰性计数、CIW 人工确认
;; ===================================================================

GLT_tb_envRoot = "/share/jtliu/GLT_env"
GLT_tb_logFile = strcat(GLT_tb_envRoot "/temp/tb_log.log")
GLT_tb_logBak  = strcat(GLT_tb_logFile ".bak")
GLT_tb_oldConfig = nil

unless(boundp('GLTi_strEqual)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_string.il"))
)
unless(boundp('GLTi_assocGet)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_list_assoc.il"))
)
unless(boundp('GLTi_pathToAbsolute)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_path.il"))
)
unless(boundp('GLTi_writeLog)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_log.il"))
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

;; ===================================================================
;; 辅助函数
;; ===================================================================

procedure(GLT_tb_log_setup(logToFile logToCIW maxLines @optional debugOn)
  unless(GLT_tb_oldConfig
    if(boundp('GLTv_config) then
      GLT_tb_oldConfig = GLTv_config
    else
      GLT_tb_oldConfig = nil
    )
  )
  GLTv_config = list(
    list('logConfig list(
      list('GLT_debug if(debugOn then t else nil))
      list('logFilePath GLT_tb_logFile)
      list('logToFile logToFile)
      list('logToCIW logToCIW)
      list('maxLogLines maxLines)
    ))
  )
  ; 每次 setup 重置计数器，避免测试间污染
  GLTv_logLineCount = nil
  when(isFile(GLT_tb_logFile) deleteFile(GLT_tb_logFile))
  when(isFile(GLT_tb_logBak) deleteFile(GLT_tb_logBak))
)

procedure(GLT_tb_log_count_lines(path)
  let((port line count)
    count = 0
    port = infile(path)
    if(port then
      while(gets(line port)
        count = count + 1
      )
      close(port)
      count
    else
      0
    )
  )
)

procedure(GLT_tb_log_read_text(path)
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

procedure(GLT_tb_log_restore()
  GLTv_config = GLT_tb_oldConfig
  GLTv_logLineCount = nil
  when(isFile(GLT_tb_logFile) deleteFile(GLT_tb_logFile))
  when(isFile(GLT_tb_logBak) deleteFile(GLT_tb_logBak))
)

;; ===================================================================
;; 1. 基本写 — 四级日志
;; ===================================================================

procedure(GLT_tb_test_writeLog_basic()
  printf("=== GLTi_writeLog basic ===\n")
  GLT_tb_log_setup(t nil 0 t)  ; debug=t
  let((result text)
    result = GLTi_writeLog('ERROR "error msg")
    TB_assert(equal(car(result) t) "writeLog ERROR success")
    text = GLT_tb_log_read_text(GLT_tb_logFile)
    TB_assert(equal(pcreMatchp("\\[ERROR\\]" text) t) "line has ERROR")

    GLTi_writeLog('WARN "warn msg")
    text = GLT_tb_log_read_text(GLT_tb_logFile)
    TB_assert(equal(pcreMatchp("\\[WARN\\]" text) t) "line has WARN")

    GLTi_writeLog('INFO "info msg")
    text = GLT_tb_log_read_text(GLT_tb_logFile)
    TB_assert(equal(pcreMatchp("\\[INFO\\]" text) t) "line has INFO")

    GLTi_writeLog('DEBUG "debug msg")
    text = GLT_tb_log_read_text(GLT_tb_logFile)
    TB_assert(equal(pcreMatchp("\\[DEBUG\\]" text) t) "line has DEBUG")

    TB_assert(equal(GLT_tb_log_count_lines(GLT_tb_logFile) 4) "all 4 levels written")
  )
  TB_report("GLT_tb_test_writeLog_basic")
)

;; ===================================================================
;; 2. DEBUG 门控 — debug=nil 时 DEBUG 静默跳过
;; ===================================================================

procedure(GLT_tb_test_writeLog_debug_gate_off()
  printf("=== GLTi_writeLog debug gate OFF ===\n")
  GLT_tb_log_setup(t nil 0)  ; debug=nil（默认）
  GLTi_writeLog('ERROR "e")
  GLTi_writeLog('WARN  "w")
  GLTi_writeLog('INFO  "i")
  GLTi_writeLog('DEBUG "d")
  let((text)
    text = GLT_tb_log_read_text(GLT_tb_logFile)
    TB_assert(equal(pcreMatchp("\\[ERROR\\]" text) t) "ERROR present")
    TB_assert(equal(pcreMatchp("\\[WARN\\]"  text) t) "WARN present")
    TB_assert(equal(pcreMatchp("\\[INFO\\]"  text) t) "INFO present")
    TB_assert(equal(pcreMatchp("\\[DEBUG\\]" text) nil) "DEBUG absent")
    TB_assert(equal(GLT_tb_log_count_lines(GLT_tb_logFile) 3) "3 lines total")
  )
  TB_report("GLT_tb_test_writeLog_debug_gate_off")
)

procedure(GLT_tb_test_writeLog_debug_gate_on()
  printf("=== GLTi_writeLog debug gate ON ===\n")
  GLT_tb_log_setup(t nil 0 t)  ; debug=t
  GLTi_writeLog('ERROR "e")
  GLTi_writeLog('DEBUG "d")
  TB_assert(equal(GLT_tb_log_count_lines(GLT_tb_logFile) 2) "2 lines written")
  TB_report("GLT_tb_test_writeLog_debug_gate_on")
)

;; ===================================================================
;; 3. 轮转 — maxLines 满后 rename → .bak
;; ===================================================================

procedure(GLT_tb_test_writeLog_rotate()
  printf("=== GLTi_writeLog rotate ===\n")
  GLT_tb_log_setup(t nil 3 t)  ; maxLines=3
  GLTi_writeLog('INFO "line1")
  GLTi_writeLog('INFO "line2")
  GLTi_writeLog('INFO "line3")  ; count=3 >= 3 → 触发轮转，旧内容→.bak
  GLTi_writeLog('INFO "line4")  ; count=1（轮转后归零+1），不触发
  GLTi_writeLog('INFO "line5")  ; count=2，验证新文件持续追加

  let((bakLines curLines)
    bakLines = GLT_tb_log_count_lines(GLT_tb_logBak)
    curLines = GLT_tb_log_count_lines(GLT_tb_logFile)
    TB_assert(equal((bakLines >= 3) t) ".bak has old lines")
    TB_assert(equal((curLines >= 1) t) "current has new content")
  )
  TB_report("GLT_tb_test_writeLog_rotate")
)

;; ===================================================================
;; 4. maxLines=0 — 不轮转
;; ===================================================================

procedure(GLT_tb_test_writeLog_no_rotate()
  printf("=== GLTi_writeLog maxLines=0 (no rotate) ===\n")
  GLT_tb_log_setup(t nil 0 t)
  GLTi_writeLog('INFO "line1")
  GLTi_writeLog('INFO "line2")
  GLTi_writeLog('INFO "line3")
  TB_assert(equal(GLT_tb_log_count_lines(GLT_tb_logFile) 3) "3 lines, no rotation")
  TB_assert(equal(GLT_tb_log_count_lines(GLT_tb_logBak) 0) "no bak file")
  TB_report("GLT_tb_test_writeLog_no_rotate")
)

;; ===================================================================
;; 5. 开关组合 — file/CIW/both/neither
;; ===================================================================

procedure(GLT_tb_test_writeLog_switch_matrix()
  printf("=== GLTi_writeLog switch matrix ===\n")

  ; file only
  GLT_tb_log_setup(t nil 0 t)
  GLTi_writeLog('WARN "file only")
  TB_assert(equal(GLT_tb_log_count_lines(GLT_tb_logFile) 1) "file only -> file")

  ; CIW only
  GLT_tb_log_setup(nil t 0 t)
  GLTi_writeLog('INFO "ciw only")
  TB_assert(equal(GLT_tb_log_count_lines(GLT_tb_logFile) 0) "ciw only -> no file")

  ; both off
  GLT_tb_log_setup(nil nil 0 t)
  GLTi_writeLog('INFO "silent")
  TB_assert(equal(GLT_tb_log_count_lines(GLT_tb_logFile) 0) "both off -> no file")
  TB_report("GLT_tb_test_writeLog_switch_matrix")
)

;; ===================================================================
;; 6. ERROR 级别 — debug 开关不影响
;; ===================================================================

procedure(GLT_tb_test_writeLog_error_always()
  printf("=== GLTi_writeLog ERROR always passes ===\n")
  GLT_tb_log_setup(t nil 0)  ; debug=nil
  GLTi_writeLog('ERROR "critical")
  let((text)
    text = GLT_tb_log_read_text(GLT_tb_logFile)
    TB_assert(equal(pcreMatchp("\\[ERROR\\]" text) t) "ERROR written even with debug=off")
  )
  TB_report("GLT_tb_test_writeLog_error_always")
)

;; ===================================================================
;; 7. 首次惰性计数 — 预热已有日志文件
;; ===================================================================

procedure(GLT_tb_test_writeLog_lazy_count()
  printf("=== GLTi_writeLog lazy count ===\n")
  GLT_tb_log_setup(t nil 10 t)
  ; 手动写 3 行到文件（绕过 GLTi_writeLog）
  let((p)
    p = outfile(GLT_tb_logFile "w")
    fprintf(p "preexisting line1\n")
    fprintf(p "preexisting line2\n")
    fprintf(p "preexisting line3\n")
    close(p)
  )
  ; 计数器应为 nil
  GLTv_logLineCount = nil
  ; 第一次 writeLog → 惰性计数 3 行 → 追加
  GLTi_writeLog('INFO "new line")
  TB_assert(equal(GLT_tb_log_count_lines(GLT_tb_logFile) 4) "counted 3 + 1 new = 4 lines")
  TB_report("GLT_tb_test_writeLog_lazy_count")
)

;; ===================================================================
;; 8. debug 快速路径 — 返回 (t "") 不碰 IO
;; ===================================================================

procedure(GLT_tb_test_writeLog_debug_fastpath()
  printf("=== GLTi_writeLog debug fastpath ===\n")
  GLT_tb_log_setup(t t 0)  ; debug=nil
  let((result)
    result = GLTi_writeLog('DEBUG "should be skipped")
    TB_assert(equal(car(result) t) "fastpath returns success")
    TB_assert(equal(GLTi_strEqual(cadr(result) "") t) "fastpath returns empty info")
    TB_assert(equal(GLT_tb_log_count_lines(GLT_tb_logFile) 0) "fastpath no file write")
  )
  TB_report("GLT_tb_test_writeLog_debug_fastpath")
)

;; ===================================================================
;; 9. CIW only 模式 — 不写文件但计数器正常累加
;; ===================================================================

procedure(GLT_tb_test_writeLog_ciw_only()
  printf("=== GLTi_writeLog CIW only ===\n")
  GLT_tb_log_setup(nil t 0 t)  ; logToFile=nil, logToCIW=t, debug=t
  GLTi_writeLog('ERROR "e")
  GLTi_writeLog('WARN  "w")
  GLTi_writeLog('INFO  "i")
  GLTi_writeLog('DEBUG "d")
  ; CIW 输出无法在 TB 中自动截获，但可验证副作用
  TB_assert(equal(GLT_tb_log_count_lines(GLT_tb_logFile) 0) "ciw only -> no file")
  TB_assert(equal(GLT_tb_log_count_lines(GLT_tb_logBak) 0) "ciw only -> no bak")
  TB_report("GLT_tb_test_writeLog_ciw_only")
)

;; ===================================================================
;; 10. 双通道 — logToFile=t + logToCIW=t 同时输出非 DEBUG
;; ===================================================================

procedure(GLT_tb_test_writeLog_dual_channel()
  printf("=== GLTi_writeLog dual channel ===\n")
  GLT_tb_log_setup(t t 0 t)  ; both=true, debug=t, maxLines=0
  let((result)
    result = GLTi_writeLog('INFO "dual channel")
    TB_assert(equal(car(result) t) "dual: success")
    TB_assert(equal(GLT_tb_log_count_lines(GLT_tb_logFile) 1) "dual: file written")
  )
  TB_report("GLT_tb_test_writeLog_dual_channel")
)

;; ===================================================================
;; 11. logConfig 缺失 — 使用消费端默认值
;; ===================================================================

procedure(GLT_tb_test_writeLog_no_logConfig()
  printf("=== GLTi_writeLog no logConfig ===\n")
  let((result defaultLog)
    defaultLog = strcat(GLT_tb_envRoot "/temp/GLT.log")
    when(isFile(defaultLog) deleteFile(defaultLog))
    GLTv_bootstrap = list(list('configFilePath strcat(GLT_tb_envRoot "/temp/tb_log_default.cfg")))
    GLTv_config = nil
    GLTv_logLineCount = nil
    result = GLTi_writeLog('INFO "no config")
    TB_assert(equal(car(result) t) "no config: defaults allow logging")
    TB_assert(equal(GLTi_strEqual(cadr(result) "") t) "no config: empty info")
    TB_assert(isFile(defaultLog) "no config: default relative log path written under config dir")
    when(isFile(defaultLog) deleteFile(defaultLog))
  )
  TB_report("GLT_tb_test_writeLog_no_logConfig")
)

;; ===================================================================
;; 12. maxLogLines 键缺失 — 默认 0
;; ===================================================================

procedure(GLT_tb_test_writeLog_maxLines_absent()
  printf("=== GLTi_writeLog maxLines absent ===\n")
  when(isFile(GLT_tb_logFile) deleteFile(GLT_tb_logFile))
  GLTv_logLineCount = nil
  GLTv_config = list(
    list('logConfig list(
      list('GLT_debug t)
      list('logFilePath GLT_tb_logFile)
      list('logToFile t)
      list('logToCIW nil)
      ; 故意不写 maxLogLines
    ))
  )
  GLTi_writeLog('INFO "line1")
  GLTi_writeLog('INFO "line2")
  GLTi_writeLog('INFO "line3")
  TB_assert(equal(GLT_tb_log_count_lines(GLT_tb_logFile) 3) "absent maxLines -> no rotation")
  TB_assert(equal(GLT_tb_log_count_lines(GLT_tb_logBak) 0) "absent maxLines -> no bak")
  TB_report("GLT_tb_test_writeLog_maxLines_absent")
)

;; ===================================================================
;; 14. 相对路径 — logFilePath="./rel.log" → 写入 config 目录
;; ===================================================================

procedure(GLT_tb_test_writeLog_relPath()
  printf("=== GLTi_writeLog relative path ===\n")
  GLT_tb_log_setup(t nil 0 t)
  let((absLogFile absLogBak text)
    ; bootstrap 指向 temp 下的虚拟 cfg，log "./rel.log" 应落入同目录
    GLTv_bootstrap = list(
      list('configFilePath strcat(GLT_tb_envRoot "/temp/tb_cfg_test.cfg"))
    )
    GLTv_config = list(
      list('logConfig list(
        list('GLT_debug t)
        list('logFilePath "./rel.log")
        list('logToFile t)
        list('logToCIW nil)
        list('maxLogLines 3)
      ))
    )
    GLTv_logLineCount = nil
    absLogFile = strcat(GLT_tb_envRoot "/temp/rel.log")
    absLogBak  = strcat(absLogFile ".bak")
    when(isFile(absLogFile) deleteFile(absLogFile))
    when(isFile(absLogBak) deleteFile(absLogBak))

    ; 写 3 行触发轮转
    GLTi_writeLog('INFO "r1")
    GLTi_writeLog('INFO "r2")
    GLTi_writeLog('INFO "r3")
    GLTi_writeLog('INFO "r4")

    text = GLT_tb_log_read_text(absLogFile)
    TB_assert(equal(neq(text "") t) "rel path file created")
    TB_assert(equal(neq(index(text "r4") nil) t) "rel path log has r4")
    TB_assert(equal(GLT_tb_log_count_lines(absLogBak) >= 3 t) "rel path bak created")

    when(isFile(absLogFile) deleteFile(absLogFile))
    when(isFile(absLogBak) deleteFile(absLogBak))
  )
  TB_report("GLT_tb_test_writeLog_relPath")
)

;; ===================================================================
;; 15. logFilePath="" 且 logToFile=t — 文件输出静默跳过
;; ===================================================================

procedure(GLT_tb_test_writeLog_empty_path()
  printf("=== GLTi_writeLog empty path ===\n")
  GLTv_logLineCount = nil
  GLTv_config = list(
    list('logConfig list(
      list('GLT_debug t)
      list('logFilePath "")
      list('logToFile t)
      list('logToCIW nil)
      list('maxLogLines 500)
    ))
  )
  let((result)
    result = GLTi_writeLog('INFO "empty path")
    TB_assert(equal(car(result) t) "empty path: returns success")
  )
  TB_report("GLT_tb_test_writeLog_empty_path")
)

;; ===================================================================
;; 运行入口
;; ===================================================================

procedure(GLT_tb_run_log()
  GLT_tb_test_writeLog_basic()
  GLT_tb_test_writeLog_debug_gate_off()
  GLT_tb_test_writeLog_debug_gate_on()
  GLT_tb_test_writeLog_rotate()
  GLT_tb_test_writeLog_no_rotate()
  GLT_tb_test_writeLog_switch_matrix()
  GLT_tb_test_writeLog_error_always()
  GLT_tb_test_writeLog_lazy_count()
  GLT_tb_test_writeLog_debug_fastpath()
  GLT_tb_test_writeLog_ciw_only()
  GLT_tb_test_writeLog_dual_channel()
  GLT_tb_test_writeLog_no_logConfig()
  GLT_tb_test_writeLog_maxLines_absent()
  GLT_tb_test_writeLog_empty_path()
  GLT_tb_test_writeLog_relPath()
  GLT_tb_log_restore()
  TB_report("b_log")
)

GLT_tb_run_log()
