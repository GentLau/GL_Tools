;; ===================================================================
;; u_list_assoc_tb.il — u_list_assoc.il 模块 testbench
;; 用法：loadi("path/to/tb/u_list_assoc_tb.il")（需先加载 u_list_assoc.il）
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

unless(boundp('GLTi_listAppend)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_list_assoc.il"))
)

procedure(GLT_tb_test_listAppend()
  printf("=== GLTi_listAppend ===\n")
  ; 基本行为
  TB_assert(equal(equal(GLTi_listAppend(nil "a") '("a")) t) "append to empty")
  TB_assert(equal(equal(GLTi_listAppend('("a") "b") '("a" "b")) t) "append to list")
  ; 项目场景：保持顺序、追加复杂元素
  TB_assert(equal(equal(GLTi_listAppend('(1 2) 3) '(1 2 3)) t) "append preserves order")
  TB_assert(equal(equal(GLTi_listAppend('((a 1)) '(b 2)) '((a 1) (b 2))) t) "append list item")
  TB_report("GLT_tb_test_listAppend")
)

procedure(GLT_tb_is_gt_two(x)
  x > 2
)

procedure(GLT_tb_is_even(x)
  fix(x / 2) * 2 == x
)

procedure(GLT_tb_test_listFilter()
  printf("=== GLTi_listFilter ===\n")
  ; 基本行为
  TB_assert(equal(length(GLTi_listFilter('(1 2 3 4 5) 'GLT_tb_is_gt_two)) 3) "filter >2 count")
  TB_assert(equal(length(GLTi_listFilter('(1 2) 'GLT_tb_is_gt_two)) 0) "filter >2 none")
  ; 项目场景：部分保留 / 全保留 / 全过滤 / 空输入
  TB_assert(equal(equal(GLTi_listFilter('(1 2 3 4) 'GLT_tb_is_even) '(2 4)) t) "filter even values")
  TB_assert(equal(equal(GLTi_listFilter('(3 4 5) 'GLT_tb_is_gt_two) '(3 4 5)) t) "filter all kept")
  TB_assert(equal(equal(GLTi_listFilter('(1 1 1) 'GLT_tb_is_gt_two) nil) t) "filter all removed")
  TB_assert(equal(equal(GLTi_listFilter(nil 'GLT_tb_is_gt_two) nil) t) "filter empty list")
  TB_report("GLT_tb_test_listFilter")
)

procedure(GLT_tb_test_listUniqueBy()
  printf("=== GLTi_listUniqueBy ===\n")
  ; 基本行为
  TB_assert(equal(length(GLTi_listUniqueBy('((1 a) (2 b) (1 c)) 'car)) 2) "unique by car count")
  TB_assert(equal(length(GLTi_listUniqueBy(nil 'car)) 0) "empty list")
  ; 项目场景：保留首次出现、保持顺序
  TB_assert(equal(equal(GLTi_listUniqueBy('((1 a) (2 b) (1 c) (3 d)) 'car) '((1 a) (2 b) (3 d))) t) "unique keeps first")
  TB_assert(equal(equal(GLTi_listUniqueBy('((1 a) (2 b)) 'car) '((1 a) (2 b))) t) "unique no duplicates")
  TB_report("GLT_tb_test_listUniqueBy")
)

procedure(GLT_tb_test_assocGet()
  printf("=== GLTi_assocGet ===\n")
  let((al nested)
    al = '((name "test") (age 25) (active t) (empty nil))
    nested = '((logConfig ((logFilePath "/tmp/a.log") (maxLogLines 500))))
    ; 基本行为
    TB_assert(equal(GLTi_assocGet('name al) "test") "get name")
    TB_assert(equal(GLTi_assocGet('age al) 25) "get age")
    TB_assert(equal(GLTi_assocGet('active al) t) "get active")
    TB_assert(equal(GLTi_assocGet('missing al) nil) "missing key")
    ; 项目场景：value 为 nil / list / 嵌套
    TB_assert(equal(GLTi_assocGet('empty al) nil) "get nil value")
    TB_assert(equal(listp(GLTi_assocGet('logConfig nested)) t) "get nested list exists")
    TB_assert(equal(GLTi_assocGet('maxLogLines GLTi_assocGet('logConfig nested)) 500) "nested child read")
  )
  TB_report("GLT_tb_test_assocGet")
)

procedure(GLT_tb_test_assocSet()
  printf("=== GLTi_assocSet ===\n")
  let((al updated added)
    al = '((name "test") (age 25))
    ; 基本行为
    updated = GLTi_assocSet('name "new" al)
    added = GLTi_assocSet('active t al)
    TB_assert(equal(GLTi_assocGet('name updated) "new") "update existing")
    TB_assert(equal(GLTi_assocGet('active added) t) "add new")
    ; 项目场景：不丢其它 key、保持顺序、追加到尾部
    TB_assert(equal(GLTi_assocGet('age updated) 25) "update keeps other key")
    TB_assert(equal(equal(updated '((name "new") (age 25))) t) "update order preserved")
    TB_assert(equal(equal(added '((name "test") (age 25) (active t))) t) "add order append tail")
  )
  TB_report("GLT_tb_test_assocSet")
)

procedure(GLT_tb_run_list_assoc()
  GLT_tb_test_listAppend()
  GLT_tb_test_listFilter()
  GLT_tb_test_listUniqueBy()
  GLT_tb_test_assocGet()
  GLT_tb_test_assocSet()
  TB_report("u_list_assoc")
)

GLT_tb_run_list_assoc()
