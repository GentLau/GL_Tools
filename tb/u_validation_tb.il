;; ===================================================================
;; u_validation_tb.il — u_validation.il 模块 testbench
;; 用法：先 load u_string.il、u_validation.il，再 load 本文件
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
unless(boundp('GLTi_valConfigField)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_validation.il"))
)

procedure(GLT_tb_test_valConfigField()
  printf("=== GLTi_valConfigField ===\n")
  ; cacheDir / cmdSavePath / logFilePath：配置类路径字段
  TB_assert(equal(GLTi_valConfigField('cacheDir "/tmp/cache/" "/saved/") "/tmp/cache/") "cacheDir valid abs")
  TB_assert(equal(GLTi_valConfigField('cacheDir "./cache/" "/saved/") "./cache/") "cacheDir valid rel")
  TB_assert(equal(GLTi_valConfigField('cacheDir "cache" "/saved/") "/saved/") "cacheDir invalid bare")
  TB_assert(equal(GLTi_valConfigField('cacheDir "" "/saved/") "/saved/") "cacheDir empty")
  TB_assert(equal(GLTi_valConfigField('cacheDir nil "/saved/") "/saved/") "cacheDir nil")
  TB_assert(equal(GLTi_valConfigField('cacheDir "  /tmp/cache/  " "/saved/") "/tmp/cache/") "cacheDir trim valid")
  TB_assert(equal(GLTi_valConfigField('logFilePath "/tmp/app.log" "/saved.log") "/tmp/app.log") "logFilePath valid")
  TB_assert(equal(GLTi_valConfigField('logFilePath "app.log" "/saved.log") "/saved.log") "logFilePath invalid bare")
  TB_assert(equal(GLTi_valConfigField('cmdSavePath "../tmp" "/saved/") "/saved/") "cmdSavePath invalid parent")
  TB_assert(equal(GLTi_valConfigField('cmdSavePath "./cmd/" "/saved/") "./cmd/") "cmdSavePath valid rel")

  ; maxLogLines：配置类数字文本
  TB_assert(equal(GLTi_valConfigField('maxLogLines "0" "500") "0") "maxLogLines valid 0")
  TB_assert(equal(GLTi_valConfigField('maxLogLines "123" "500") "123") "maxLogLines valid int")
  TB_assert(equal(GLTi_valConfigField('maxLogLines "-1" "500") "500") "maxLogLines invalid neg")
  TB_assert(equal(GLTi_valConfigField('maxLogLines "abc" "500") "500") "maxLogLines invalid text")
  TB_assert(equal(GLTi_valConfigField('maxLogLines "" "500") "500") "maxLogLines empty")
  TB_assert(equal(GLTi_valConfigField('maxLogLines nil "500") "500") "maxLogLines nil")
  TB_assert(equal(GLTi_valConfigField('maxLogLines " 42 " "500") "42") "maxLogLines trim valid")
  TB_assert(equal(GLTi_valConfigField('maxLogLines "007" "500") "500") "maxLogLines leading zero invalid")

  ; maxLogLines：整数输入（collectConfigData 用 atoi 产整数）
  TB_assert(equal(GLTi_valConfigField('maxLogLines 10 500) 10) "maxLogLines int valid")
  TB_assert(equal(GLTi_valConfigField('maxLogLines 0 500) 0) "maxLogLines int valid 0")
  TB_assert(equal(GLTi_valConfigField('maxLogLines -1 500) 500) "maxLogLines int invalid neg")
  TB_assert(equal(GLTi_valConfigField('maxLogLines 500 500) 500) "maxLogLines int unchanged")

  ; 其它字段：默认 trim 后透传
  TB_assert(equal(GLTi_valConfigField('other "  x  " "y") "x") "unknown field trims")
  TB_assert(equal(GLTi_valConfigField('other nil "y") "") "unknown field nil")
  TB_report("GLT_tb_test_valConfigField")
)

procedure(GLT_tb_run_validation()
  GLT_tb_test_valConfigField()
  TB_report("u_validation")
)

GLT_tb_run_validation()
