;; ===================================================================
;; u_string_tb.il — u_string.il 模块 testbench
;;
;; 用法：
;;   1. 确保已 loadi("path/to/src/utils/u_string.il")
;;   2. loadi("path/to/tb/u_string_tb.il")
;;   3. 观察 CIW 输出的测试结果
;;
;; 测试条件：无需特殊环境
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

;; --- GLTi_strEqual 测试 ---

procedure(GLT_tb_test_strEqual()
  printf("=== GLTi_strEqual ===\n")
  ; 通用比较
  TB_assert(equal(GLTi_strEqual("hello" "hello") t) "equal same strings")
  TB_assert(equal(GLTi_strEqual("hello" "world") nil) "different strings")
  TB_assert(equal(GLTi_strEqual("" "") t) "both empty")
  TB_assert(equal(GLTi_strEqual(nil "") t) "nil vs empty")
  TB_assert(equal(GLTi_strEqual("" nil) t) "empty vs nil")
  TB_assert(equal(GLTi_strEqual(123 "123") nil) "number vs string")
  TB_assert(equal(GLTi_strEqual('abc 'abc) t) "same symbols")
  ; 项目场景：路径/状态/menu id 比较
  TB_assert(equal(GLTi_strEqual("/tmp/a.il" "/tmp/a.il") t) "path equal")
  TB_assert(equal(GLTi_strEqual("/tmp/a" "/tmp/a/") nil) "path slash diff")
  TB_assert(equal(GLTi_strEqual("loaded" "loaded") t) "status equal")
  TB_assert(equal(GLTi_strEqual("loaded" "unloaded") nil) "status diff")
  TB_assert(equal(GLTi_strEqual("GLT_Menu_x" "GLT_Menu_x") t) "menu id equal")
  TB_assert(equal(GLTi_strEqual(" " "") nil) "space vs empty")
  TB_report("GLT_tb_test_strEqual")
)

;; --- GLTi_strTrim 测试 ---

procedure(GLT_tb_test_strTrim()
  printf("=== GLTi_strTrim ===\n")
  ; 通用 trim
  TB_assert(equal(GLTi_strTrim("  hello") "hello") "leading spaces")
  TB_assert(equal(GLTi_strTrim("hello  ") "hello") "trailing spaces")
  TB_assert(equal(GLTi_strTrim("  hello  ") "hello") "both sides")
  TB_assert(equal(GLTi_strTrim("\thello\t") "hello") "tabs")
  TB_assert(equal(GLTi_strTrim("hello") "hello") "no whitespace")
  TB_assert(equal(GLTi_strTrim("   ") "") "only spaces")
  TB_assert(equal(GLTi_strTrim("") "") "empty string")
  TB_assert(equal(GLTi_strTrim(nil) "") "nil input")
  ; 项目场景：配置/路径输入清洗
  TB_assert(equal(GLTi_strTrim("  /tmp/a.il  ") "/tmp/a.il") "path abs trim")
  TB_assert(equal(GLTi_strTrim("  ./cache/  ") "./cache/") "path rel trim")
  TB_assert(equal(GLTi_strTrim("  \n\t  ") "") "blank mixed whitespace")
  TB_assert(equal(GLTi_strTrim("  a\nb  ") "a\nb") "multiline outer trim")
  TB_report("GLT_tb_test_strTrim")
)

;; --- GLTi_strSplitLines 测试 ---

procedure(GLT_tb_test_strSplitLines()
  printf("=== GLTi_strSplitLines ===\n")
  ; 通用分行
  TB_assert(equal(length(GLTi_strSplitLines("hello")) 1) "single line")
  TB_assert(equal(length(GLTi_strSplitLines("hello\nworld")) 2) "two lines")
  TB_assert(equal(length(GLTi_strSplitLines("hello\n")) 1) "trailing newline")
  TB_assert(equal(length(GLTi_strSplitLines("")) 0) "empty string")
  TB_assert(equal(length(GLTi_strSplitLines(nil)) 0) "nil input")
  TB_assert(equal(length(GLTi_strSplitLines("hello\r\nworld")) 2) "CRLF")
  TB_assert(equal(length(GLTi_strSplitLines("a\n\nb")) 2) "blank lines skipped")
  TB_assert(equal(GLTi_strEqual(car(GLTi_strSplitLines("a\nb")) "a") t) "content check")
  ; 项目场景：CMD 多行文件模式
  TB_assert(equal(length(GLTi_strSplitLines("/a.il\n\n/b.ils\n")) 2) "cmd multiline count")
  TB_assert(equal(GLTi_strEqual(car(GLTi_strSplitLines("/a.il\n\n/b.ils\n")) "/a.il") t) "cmd multiline first")
  TB_assert(equal(length(GLTi_strSplitLines("\n\n")) 0) "only blank lines")
  TB_assert(equal(length(GLTi_strSplitLines("x\n\n\n y \n\n z")) 3) "multiple blank groups")
  TB_report("GLT_tb_test_strSplitLines")
)

;; --- GLTi_strStartsWith 测试 ---

procedure(GLT_tb_test_strStartsWith()
  printf("=== GLTi_strStartsWith ===\n")
  ; 通用前缀判断
  TB_assert(equal(GLTi_strStartsWith("hello world" "hello") t) "starts with")
  TB_assert(equal(GLTi_strStartsWith("hello world" "world") nil) "not starts with")
  TB_assert(equal(GLTi_strStartsWith("hello" "") t) "empty prefix")
  TB_assert(equal(GLTi_strStartsWith("" "hello") nil) "empty text")
  TB_assert(equal(GLTi_strStartsWith("hello" "hello") t) "exact match")
  TB_assert(equal(GLTi_strStartsWith("hi" "hello") nil) "longer prefix")
  ; 项目场景：路径合法性 + 菜单 id
  TB_assert(equal(GLTi_strStartsWith("/tmp/a.il" "/") t) "abs path prefix")
  TB_assert(equal(GLTi_strStartsWith("./tmp/a.il" "./") t) "rel path prefix")
  TB_assert(equal(GLTi_strStartsWith("../tmp/a.il" "../") t) "parent path prefix")
  TB_assert(equal(GLTi_strStartsWith("a.il" "/") nil) "bare path prefix")
  TB_assert(equal(GLTi_strStartsWith("GLT_Menu_item" "GLT_Menu") t) "menu prefix")
  TB_assert(equal(GLTi_strStartsWith("cmd:test" "GLT_Menu") nil) "menu prefix miss")
  TB_report("GLT_tb_test_strStartsWith")
)

;; --- GLTi_strEndsWith 测试 ---

procedure(GLT_tb_test_strEndsWith()
  printf("=== GLTi_strEndsWith ===\n")
  ; 通用后缀判断
  TB_assert(equal(GLTi_strEndsWith("hello world" "world") t) "ends with")
  TB_assert(equal(GLTi_strEndsWith("hello world" "hello") nil) "not ends with")
  TB_assert(equal(GLTi_strEndsWith("hello" "") t) "empty suffix")
  TB_assert(equal(GLTi_strEndsWith("" "hello") nil) "empty text")
  TB_assert(equal(GLTi_strEndsWith("hello" "hello") t) "exact match")
  ; 项目场景：目录尾 / 与脚本后缀
  TB_assert(equal(GLTi_strEndsWith("/tmp/" "/") t) "dir ends slash")
  TB_assert(equal(GLTi_strEndsWith("/tmp" "/") nil) "dir no slash")
  TB_assert(equal(GLTi_strEndsWith("a.il" ".il") t) "il suffix")
  TB_assert(equal(GLTi_strEndsWith("a.ils" ".ils") t) "ils suffix")
  TB_assert(equal(GLTi_strEndsWith("a.txt" ".il") nil) "txt not il")
  TB_assert(equal(GLTi_strEndsWith("a.ils" ".il") nil) "ils not il")
  TB_report("GLT_tb_test_strEndsWith")
)

;; --- GLTi_strIsValidName 测试 ---

procedure(GLT_tb_test_strIsValidName()
  printf("=== GLTi_strIsValidName ===\n")
  ; 通用字符串合法性
  TB_assert(equal(GLTi_strIsValidName("myCmd") t) "simple name")
  TB_assert(equal(GLTi_strIsValidName("my_cmd") t) "with underscore")
  TB_assert(equal(GLTi_strIsValidName("my-cmd") t) "with hyphen")
  TB_assert(equal(GLTi_strIsValidName("cmd123") t) "with numbers")
  TB_assert(equal(GLTi_strIsValidName("") nil) "empty string")
  TB_assert(equal(GLTi_strIsValidName("my cmd") nil) "with space")
  TB_assert(equal(GLTi_strIsValidName("my/cmd") nil) "with slash")
  TB_assert(equal(GLTi_strIsValidName("my.cmd") nil) "with dot")
  ; 项目场景：单字符合法性（GLTi_buildAutoName 依赖）
  TB_assert(equal(GLTi_strIsValidName("a") t) "single char alpha")
  TB_assert(equal(GLTi_strIsValidName("_") t) "single char underscore")
  TB_assert(equal(GLTi_strIsValidName("-") t) "single char hyphen")
  TB_assert(equal(GLTi_strIsValidName("1") t) "single char digit")
  TB_assert(equal(GLTi_strIsValidName(" ") nil) "single char space")
  TB_assert(equal(GLTi_strIsValidName(".") nil) "single char dot")
  TB_assert(equal(GLTi_strIsValidName("/") nil) "single char slash")
  TB_assert(equal(GLTi_strIsValidName("@") nil) "single char at")
  TB_assert(equal(GLTi_strIsValidName("A_b-1") t) "mixed valid")
  TB_assert(equal(GLTi_strIsValidName("A b") nil) "mixed invalid")
  TB_report("GLT_tb_test_strIsValidName")
)

;; --- GLTi_strSplitBy 测试 ---

procedure(GLT_tb_test_strSplitBy()
  printf("=== GLTi_strSplitBy ===\n")
  ; 基础拆分
  let((r)
    r = GLTi_strSplitBy("A/B/C" "/")
    TB_assert(eq(length(r) 3) "split A/B/C → 3")
    TB_assert(GLTi_strEqual(car(r) "A") "segment[0] = A")
    TB_assert(GLTi_strEqual(cadr(r) "B") "segment[1] = B")
    TB_assert(GLTi_strEqual(caddr(r) "C") "segment[2] = C")
  )
  ; 单段（无分隔符）
  let((r)
    r = GLTi_strSplitBy("hello" "/")
    TB_assert(eq(length(r) 1) "no sep → 1 segment")
    TB_assert(GLTi_strEqual(car(r) "hello") "segment = hello")
  )
  ; 多字符分隔符
  let((r)
    r = GLTi_strSplitBy("a::b::c" "::")
    TB_assert(eq(length(r) 3) "multi-char sep → 3")
    TB_assert(GLTi_strEqual(car(r) "a") "segment[0] = a")
    TB_assert(GLTi_strEqual(cadr(r) "b") "segment[1] = b")
    TB_assert(GLTi_strEqual(caddr(r) "c") "segment[2] = c")
  )
  ; 连续分隔符产生空段
  let((r)
    r = GLTi_strSplitBy("A//B" "/")
    TB_assert(eq(length(r) 3) "double sep → 3 (含空段)")
    TB_assert(GLTi_strEqual(car(r) "A") "segment[0] = A")
    TB_assert(GLTi_strEqual(cadr(r) "") "segment[1] = ''")
    TB_assert(GLTi_strEqual(caddr(r) "B") "segment[2] = B")
  )
  ; 尾部有分隔符
  let((r)
    r = GLTi_strSplitBy("A/B/" "/")
    TB_assert(eq(length(r) 3) "trailing sep → 3")
    TB_assert(GLTi_strEqual(caddr(r) "") "last segment = ''")
  )
  ; 首部有分隔符
  let((r)
    r = GLTi_strSplitBy("/A/B" "/")
    TB_assert(eq(length(r) 3) "leading sep → 3")
    TB_assert(GLTi_strEqual(car(r) "") "first segment = ''")
  )
  ; 空字符串
  TB_assert(eq(GLTi_strSplitBy("" "/") nil) "empty text → nil")
  ; nil 输入
  TB_assert(eq(GLTi_strSplitBy(nil "/") nil) "nil text → nil")
  ; 空分隔符 → 原样返回
  let((r)
    r = GLTi_strSplitBy("hello" "")
    TB_assert(eq(length(r) 1) "empty sep → 1 segment")
    TB_assert(GLTi_strEqual(car(r) "hello") "segment = hello")
  )
  ; 项目场景：parent 路径解析
  let((r)
    r = GLTi_strSplitBy("Tools" "/")
    TB_assert(eq(length(r) 1) "single Tool → 1")
    TB_assert(GLTi_strEqual(car(r) "Tools") "segment = Tools")
  )
  let((r)
    r = GLTi_strSplitBy("Tools/Import/GDSII" "/")
    TB_assert(eq(length(r) 3) "deep path → 3")
    TB_assert(GLTi_strEqual(caddr(r) "GDSII") "last = GDSII")
  )
  TB_report("GLT_tb_test_strSplitBy")
)

;; --- 主入口 ---

procedure(GLT_tb_run_string()
  GLT_tb_test_strEqual()
  GLT_tb_test_strTrim()
  GLT_tb_test_strSplitLines()
  GLT_tb_test_strStartsWith()
  GLT_tb_test_strEndsWith()
  GLT_tb_test_strIsValidName()
  GLT_tb_test_strSplitBy()
  TB_report("u_string")
)

GLT_tb_run_string()
