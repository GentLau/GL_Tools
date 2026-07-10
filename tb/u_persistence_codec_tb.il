;; ===================================================================
;; u_persistence_codec_tb.il — u_persistence_codec.il 模块 testbench
;; 用法：loadi("path/to/tb/u_persistence_codec_tb.il")（需先加载 u_persistence_codec.il）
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
unless(boundp('GLTi_decodeSkillScriptDiskEntry)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_persistence_codec.il"))
)

procedure(GLT_tb_test_decodeSkillScriptDiskEntry()
  printf("=== GLTi_decodeSkillScriptDiskEntry ===\n")
  let((result result2)
    ; 项目场景：磁盘 skillScripts 三元 -> 内存四元，统一补 status="unloaded"
    result = GLTi_decodeSkillScriptDiskEntry('(t "a.il" "/dir/a.il"))
    TB_assert(equal(car(result) t) "decode enabled t")
    TB_assert(equal(GLTi_strEqual(nth(1 result) "a.il") t) "decode name")
    TB_assert(equal(GLTi_strEqual(nth(2 result) "unloaded") t) "decode status default")
    TB_assert(equal(GLTi_strEqual(nth(3 result) "/dir/a.il") t) "decode path")
    TB_assert(equal(length(result) 4) "decode length")

    result2 = GLTi_decodeSkillScriptDiskEntry('(nil "b.il" "./dir/b.il"))
    TB_assert(equal(car(result2) nil) "decode enabled nil")
    TB_assert(equal(GLTi_strEqual(nth(3 result2) "./dir/b.il") t) "decode rel path")
    TB_assert(equal(GLTi_strEqual(nth(2 result2) "unloaded") t) "decode still unloaded")
  )
  TB_report("GLT_tb_test_decodeSkillScriptDiskEntry")
)

procedure(GLT_tb_test_encodeSkillScriptDiskEntry()
  printf("=== GLTi_encodeSkillScriptDiskEntry ===\n")
  let((result result2)
    ; 项目场景：内存四元 -> 磁盘三元，status 必须被剥离
    result = GLTi_encodeSkillScriptDiskEntry('(t "a.il" "loaded" "/dir/a.il"))
    TB_assert(equal(car(result) t) "encode enabled t")
    TB_assert(equal(GLTi_strEqual(nth(1 result) "a.il") t) "encode name")
    TB_assert(equal(length(result) 3) "encode length")
    TB_assert(equal(GLTi_strEqual(nth(2 result) "/dir/a.il") t) "encode path")

    result2 = GLTi_encodeSkillScriptDiskEntry('(nil "b.il" "unloaded" "./dir/b.il"))
    TB_assert(equal(car(result2) nil) "encode enabled nil")
    TB_assert(equal(GLTi_strEqual(nth(2 result2) "./dir/b.il") t) "encode rel path")
    TB_assert(equal(equal(result2 '(nil "b.il" "./dir/b.il")) t) "encode strips status regardless")
  )
  TB_report("GLT_tb_test_encodeSkillScriptDiskEntry")
)

procedure(GLT_tb_run_persistence_codec()
  GLT_tb_test_decodeSkillScriptDiskEntry()
  GLT_tb_test_encodeSkillScriptDiskEntry()
  TB_report("u_persistence_codec")
)

GLT_tb_run_persistence_codec()
