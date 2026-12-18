;; ===================================================================
;; u_path_tb.il — u_path.il 模块 testbench
;; 用法：loadi("test/tb/u_path_tb.il")（需先加载 u_string.il 和 u_path.il）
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
unless(boundp('GLTi_assocGet)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_list_assoc.il"))
)
unless(boundp('GLTi_pathNormalizeDir)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_path.il"))
)

;; --- GLTi_pathNormalizeDir / File（r9 最小形态守卫）---
procedure(GLT_tb_test_pathNormalize()
  printf("=== GLTi_pathNormalizeDir / File ===\n")
  TB_assert(equal(GLTi_pathNormalizeDir("  /tmp/cache  ") "/tmp/cache/") "dir abs trim")
  TB_assert(equal(GLTi_pathNormalizeDir("cache") "cache/") "dir relative no ./ prefix")
  TB_assert(equal(GLTi_pathNormalizeDir("../cache/") "../cache/") "dir parent allowed")
  TB_assert(equal(GLTi_pathNormalizeDir("~/cache") "~/cache/") "dir tilde allowed")
  TB_assert(equal(GLTi_pathNormalizeDir("$HOME/cache") "$HOME/cache/") "dir env allowed")
  TB_assert(eq(GLTi_pathNormalizeDir("") nil) "dir empty rejected")
  TB_assert(eq(GLTi_pathNormalizeDir(nil) nil) "dir nil rejected")
  TB_assert(equal(GLTi_pathNormalizeFile(" ../log ") "../log") "file trim parent allowed")
  TB_assert(equal(GLTi_pathNormalizeFile("~/log") "~/log") "file tilde allowed")
  TB_assert(equal(GLTi_pathNormalizeFile("$HOME/log") "$HOME/log") "file env allowed")
  TB_assert(equal(GLTi_pathNormalizeFile("/tmp/log") "/tmp/log") "file abs allowed")
  TB_assert(equal(GLTi_pathNormalizeFile("file") "file") "file relative plain")
  TB_assert(eq(GLTi_pathNormalizeFile("log/") nil) "file trailing slash rejected")
  TB_assert(eq(GLTi_pathNormalizeFile("") nil) "file empty rejected")
  TB_assert(eq(GLTi_pathNormalizeFile(nil) nil) "file nil rejected")
  TB_report("GLT_tb_test_pathNormalize")
)

;; --- GLTi_pathEnsureTrailingSlash ---
procedure(GLT_tb_test_pathEnsureTrailingSlash()
  printf("=== GLTi_pathEnsureTrailingSlash ===\n")
  TB_assert(equal(GLTi_pathEnsureTrailingSlash("/home/user") "/home/user/") "no slash")
  TB_assert(equal(GLTi_pathEnsureTrailingSlash("/home/user/") "/home/user/") "has slash")
  TB_assert(equal(GLTi_pathEnsureTrailingSlash("") "") "empty")
  TB_assert(equal(GLTi_pathEnsureTrailingSlash("./dir") "./dir/") "relative dir no slash")
  TB_assert(equal(GLTi_pathEnsureTrailingSlash("./dir/") "./dir/") "relative dir has slash")
  TB_assert(equal(GLTi_pathEnsureTrailingSlash("/") "/") "root keep slash")
  TB_report("GLT_tb_test_pathEnsureTrailingSlash")
)

;; --- GLTi_pathIsFileLine（r9 文件行文法）---
procedure(GLT_tb_test_pathIsFileLine()
  printf("=== GLTi_pathIsFileLine ===\n")
  TB_assert(equal(GLTi_pathIsFileLine("/path/to/file.il") t) "abs .il file")
  TB_assert(equal(GLTi_pathIsFileLine("./path/file.ils") t) "rel .ils file")
  TB_assert(equal(GLTi_pathIsFileLine("file.il") t) "plain relative .il")
  TB_assert(equal(GLTi_pathIsFileLine("../file.il") t) "parent relative .il")
  TB_assert(equal(GLTi_pathIsFileLine("~/file.il") t) "tilde .il")
  TB_assert(equal(GLTi_pathIsFileLine("$HOME/file.il") t) "env .il")
  TB_assert(equal(GLTi_pathIsFileLine("  ./file.il  ") t) "trimmed .il")
  TB_assert(equal(GLTi_pathIsFileLine("/path/to/file.txt") nil) "not .il")
  TB_assert(equal(GLTi_pathIsFileLine("file with space.il") nil) "internal whitespace rejected")
  TB_assert(equal(GLTi_pathIsFileLine("file.il/") nil) "trailing slash rejected")
  TB_assert(equal(GLTi_pathIsFileLine("") nil) "empty rejected")
  TB_report("GLT_tb_test_pathIsFileLine")
)

;; --- GLTi_pathJoin ---
procedure(GLT_tb_test_pathJoin()
  printf("=== GLTi_pathJoin ===\n")
  TB_assert(equal(GLTi_pathJoin("/home/" "file.il") "/home/file.il") "dir with slash")
  TB_assert(equal(GLTi_pathJoin("/home" "file.il") "/home/file.il") "dir no slash")
  TB_assert(equal(GLTi_pathJoin("" "file.il") "file.il") "empty dir")
  TB_assert(equal(GLTi_pathJoin("/home/" "") "/home/") "empty name")
  TB_assert(equal(GLTi_pathJoin("/" "a.il") "/a.il") "root join")
  TB_assert(equal(GLTi_pathJoin("./dir" "a.il") "./dir/a.il") "relative join no slash")
  TB_assert(equal(GLTi_pathJoin("../dir/" "a.il") "../dir/a.il") "parent join has slash")
  TB_report("GLT_tb_test_pathJoin")
)

;; --- GLTi_pathBasename ---
procedure(GLT_tb_test_pathBasename()
  printf("=== GLTi_pathBasename ===\n")
  TB_assert(equal(GLTi_pathBasename("/home/user/file.il") "file.il") "file path")
  TB_assert(equal(GLTi_pathBasename("/home/user/") "") "trailing slash")
  TB_assert(equal(GLTi_pathBasename("file.il") "file.il") "no dir")
  TB_assert(equal(GLTi_pathBasename("/a.il") "a.il") "root file")
  TB_assert(equal(GLTi_pathBasename("../dir/a.il") "a.il") "parent relative file")
  TB_assert(equal(GLTi_pathBasename("/") "") "root only")
  TB_assert(equal(GLTi_pathBasename("") "") "empty basename")
  TB_report("GLT_tb_test_pathBasename")
)

;; --- GLTi_pathStripExt ---
procedure(GLT_tb_test_pathStripExt()
  printf("=== GLTi_pathStripExt ===\n")
  TB_assert(equal(GLTi_pathStripExt("file.il") "file") ".il ext")
  TB_assert(equal(GLTi_pathStripExt("file.ils") "file") ".ils ext")
  TB_assert(equal(GLTi_pathStripExt("file") "file") "no ext")
  TB_assert(equal(GLTi_pathStripExt("/path/to/script.il") "/path/to/script") "full path")
  TB_assert(equal(GLTi_pathStripExt("file.il.bak") "file.il.bak") "backup ext untouched")
  TB_assert(equal(GLTi_pathStripExt("file.il/") "file.il/") "trailing slash untouched")
  TB_assert(equal(GLTi_pathStripExt("file.IL") "file.IL") "upper case untouched")
  TB_report("GLT_tb_test_pathStripExt")
)

;; --- GLTi_pathParent ---
procedure(GLT_tb_test_pathParent()
  printf("=== GLTi_pathParent ===\n")
  TB_assert(equal(GLTi_pathParent("/a/b/file.il") "/a/b") "abs parent")
  TB_assert(equal(GLTi_pathParent("./dir/file.il") "./dir") "relative parent")
  TB_assert(equal(GLTi_pathParent("../dir/file.il") "../dir") "parent-relative parent")
  TB_assert(equal(GLTi_pathParent("file.il") "file.il") "no slash returns input")
  TB_assert(equal(GLTi_pathParent("/a/b/") "/a/b") "trailing slash stripped")
  TB_report("GLT_tb_test_pathParent")
)

;; --- GLTi_pathSame：CIW 原生 simplifyFilename 身份比较 ---
procedure(GLT_tb_test_pathSame()
  printf("=== GLTi_pathSame ===\n")
  let((cwd home)
    cwd = getWorkingDir()
    home = getShellEnvVar("HOME")
    TB_assert(GLTi_pathSame("./a.il" "a.il") "dot-slash vs plain relative")
    TB_assert(GLTi_pathSame("./a.il" strcat(cwd "/a.il")) "relative vs absolute")
    TB_assert(GLTi_pathSame("../a.il" simplifyFilename("../a.il")) "parent relative vs native")
    TB_assert(GLTi_pathSame("~/a.il" strcat(home "/a.il")) "tilde vs HOME absolute")
    TB_assert(GLTi_pathSame("$HOME/a.il" strcat(home "/a.il")) "env var vs HOME absolute")
    TB_assert(GLTi_pathSame("/tmp//x/../y.il" "/tmp/y.il") "native dot-dot collapse")
    TB_assert(not(GLTi_pathSame("a.il" "b.il")) "different paths")
    TB_assert(not(GLTi_pathSame(nil "a.il")) "nil path")
  )
  TB_report("GLT_tb_test_pathSame")
)

;; --- 主入口 ---
procedure(GLT_tb_run_path()
  GLT_tb_test_pathNormalize()
  GLT_tb_test_pathEnsureTrailingSlash()
  GLT_tb_test_pathIsFileLine()
  GLT_tb_test_pathJoin()
  GLT_tb_test_pathBasename()
  GLT_tb_test_pathStripExt()
  GLT_tb_test_pathParent()
  GLT_tb_test_pathSame()
  TB_report("u_path")
)

GLT_tb_run_path()
