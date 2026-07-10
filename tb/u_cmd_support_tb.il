;; ===================================================================
;; u_cmd_support_tb.il — u_cmd_support.il 模块 testbench
;; 用法：loadi("path/to/tb/u_cmd_support_tb.il")（需先加载 u_*.il 和 u_cmd_support.il）
;; ===================================================================

GLT_tb_envRoot = "/share/jtliu/GLT_env"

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

unless(boundp('GLTi_strEqual)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_string.il"))
)
unless(boundp('GLTi_pathToAbsolute)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_path.il"))
)
unless(boundp('GLTi_buildAutoName)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_cmd_support.il"))
)

procedure(GLT_tb_test_buildAutoName()
  printf("=== GLTi_buildAutoName ===\n")
  ; 项目场景：单行/多行文件模式从合法 .il/.ils 路径自动提名
  TB_assert(equal(GLTi_strEqual(GLTi_buildAutoName("/path/to/myCmd.il") "myCmd") t) "simple abs path")
  TB_assert(equal(GLTi_strEqual(GLTi_buildAutoName("./path/to/myCmd.il") "myCmd") t) "simple rel path")
  TB_assert(equal(GLTi_strEqual(GLTi_buildAutoName("/path/script.ils") "script") t) "ils ext")
  TB_assert(equal(GLTi_strEqual(GLTi_buildAutoName("/path/A_1-b.il") "A_1-b") t) "keep legal underscore hyphen digits")
  TB_assert(equal(GLTi_strEqual(GLTi_buildAutoName("/path/my cmd@1.il") "my_cmd_1") t) "mixed special chars")
  TB_assert(equal(GLTi_strEqual(GLTi_buildAutoName("/path/@#$%.il") "untitled") t) "all special fallback")
  TB_report("GLT_tb_test_buildAutoName")
)

procedure(GLT_tb_test_detectCmdConflict()
  printf("=== GLTi_detectCmdConflict ===\n")
  let((presets)
    presets = '(
      ("cmd1" "/path/cmd1.il" cmd t nil 0 "")
      ("cmd2" "/path/cmd2.il" file t t 3 "2026-01-01")
    )
    ; 项目场景：按 name/path 判断，type 不影响冲突类别
    TB_assert(equal(GLTi_detectCmdConflict(presets "cmd3" "/path/cmd3.il") nil) "no conflict")
    TB_assert(equal(GLTi_detectCmdConflict(presets "cmd1" "/path/new.il") 'nameConflict) "name conflict only")
    TB_assert(equal(GLTi_detectCmdConflict(presets "new" "/path/cmd1.il") 'pathConflict) "path conflict only")
    TB_assert(equal(GLTi_detectCmdConflict(presets "cmd1" "/path/cmd1.il") 'bothConflict) "both conflict")
    TB_assert(equal(GLTi_detectCmdConflict(presets "cmd2" "/another/path.il") 'nameConflict) "type independent conflict")
  )
  TB_report("GLT_tb_test_detectCmdConflict")
)

procedure(GLT_tb_test_buildCmdPreset()
  printf("=== GLTi_buildCmdPreset ===\n")
  let((filePreset cmdPreset)
    ; 项目约束：menuEnabled 固定 t，executionCount 固定 0
    filePreset = GLTi_buildCmdPreset("testFile" "/path/test.il" 'file t "2026-01-01")
    TB_assert(equal(GLTi_strEqual(nth(0 filePreset) "testFile") t) "file name")
    TB_assert(equal(GLTi_strEqual(nth(1 filePreset) "/path/test.il") t) "file path")
    TB_assert(equal(nth(2 filePreset) 'file) "file type")
    TB_assert(equal(nth(3 filePreset) t) "file menuEnabled")
    TB_assert(equal(nth(4 filePreset) t) "file reminderEnabled")
    TB_assert(equal(nth(5 filePreset) 0) "file executionCount")
    TB_assert(equal(GLTi_strEqual(nth(6 filePreset) "2026-01-01") t) "file lastModifiedTime")

    cmdPreset = GLTi_buildCmdPreset("testCmd" "/path/testCmd.il" 'cmd nil "")
    TB_assert(equal(GLTi_strEqual(nth(0 cmdPreset) "testCmd") t) "cmd name")
    TB_assert(equal(GLTi_strEqual(nth(1 cmdPreset) "/path/testCmd.il") t) "cmd path")
    TB_assert(equal(nth(2 cmdPreset) 'cmd) "cmd type")
    TB_assert(equal(nth(3 cmdPreset) t) "cmd menuEnabled")
    TB_assert(equal(nth(4 cmdPreset) nil) "cmd reminderEnabled nil")
    TB_assert(equal(nth(5 cmdPreset) 0) "cmd executionCount")
    TB_assert(equal(GLTi_strEqual(nth(6 cmdPreset) "") t) "cmd empty mtime")
  )
  TB_report("GLT_tb_test_buildCmdPreset")
)

procedure(GLT_tb_run_cmd_support()
  GLT_tb_test_buildAutoName()
  GLT_tb_test_detectCmdConflict()
  GLT_tb_test_buildCmdPreset()
  TB_report("u_cmd_support")
)

GLT_tb_run_cmd_support()
