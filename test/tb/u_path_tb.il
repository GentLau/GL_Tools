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
unless(boundp('GLTi_pathToAbsolute)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_path.il"))
)

;; --- GLTi_pathIsValid ---
procedure(GLT_tb_test_pathIsValid()
  printf("=== GLTi_pathIsValid ===\n")
  ; 基本规则
  TB_assert(equal(GLTi_pathIsValid("/home/user/file.il") t) "absolute path")
  TB_assert(equal(GLTi_pathIsValid("./subdir/file.il") t) "relative path")
  TB_assert(equal(GLTi_pathIsValid("/") t) "root path")
  TB_assert(equal(GLTi_pathIsValid("./dir/") t) "relative dir")
  TB_assert(equal(GLTi_pathIsValid(".") nil) "dot only")
  TB_assert(equal(GLTi_pathIsValid("./") nil) "dot slash only")
  TB_assert(equal(GLTi_pathIsValid("..") nil) "dot dot")
  TB_assert(equal(GLTi_pathIsValid("../file.il") nil) "parent relative")
  TB_assert(equal(GLTi_pathIsValid("/foo/../bar.il") nil) "dot dot in middle")
  TB_assert(equal(GLTi_pathIsValid("file.il") t) "ordinary relative file")
  TB_assert(equal(GLTi_pathIsValid("cache/") t) "ordinary relative dir")
  TB_assert(equal(GLTi_pathIsValid("scripts/a.il") t) "ordinary relative nested file")
  TB_assert(equal(GLTi_pathIsValid("  GLT.log  ") t) "trimmed relative file")
  TB_assert(equal(GLTi_pathIsValid("") nil) "empty")
  ; 项目场景补充
  TB_assert(equal(GLTi_pathIsValid("/tmp/dir/") t) "abs dir path")
  TB_assert(equal(GLTi_pathIsValid("./a/b/") t) "rel multi dir")
  TB_assert(equal(GLTi_pathIsValid("./a") t) "rel file no slash end")
  TB_assert(equal(GLTi_pathIsValid("./a/b") t) "rel nested file")
  TB_assert(equal(GLTi_pathIsValid("./../x") nil) "embedded parent in rel")
  TB_assert(equal(GLTi_pathIsValid("/../x") nil) "embedded parent at root")
  TB_report("GLT_tb_test_pathIsValid")
)

;; --- GLTi_pathEnsureTrailingSlash ---
procedure(GLT_tb_test_pathEnsureTrailingSlash()
  printf("=== GLTi_pathEnsureTrailingSlash ===\n")
  TB_assert(equal(GLTi_pathEnsureTrailingSlash("/home/user") "/home/user/") "no slash")
  TB_assert(equal(GLTi_pathEnsureTrailingSlash("/home/user/") "/home/user/") "has slash")
  TB_assert(equal(GLTi_pathEnsureTrailingSlash("") "") "empty")
  ; 项目场景补充
  TB_assert(equal(GLTi_pathEnsureTrailingSlash("./dir") "./dir/") "relative dir no slash")
  TB_assert(equal(GLTi_pathEnsureTrailingSlash("./dir/") "./dir/") "relative dir has slash")
  TB_assert(equal(GLTi_pathEnsureTrailingSlash("/") "/") "root keep slash")
  TB_report("GLT_tb_test_pathEnsureTrailingSlash")
)

;; --- GLTi_pathIsFileLine ---
procedure(GLT_tb_test_pathIsFileLine()
  printf("=== GLTi_pathIsFileLine ===\n")
  TB_assert(equal(GLTi_pathIsFileLine("/path/to/file.il") t) "abs .il file")
  TB_assert(equal(GLTi_pathIsFileLine("./path/file.ils") t) "rel .ils file")
  TB_assert(equal(GLTi_pathIsFileLine("/path/to/file.txt") nil) "not .il")
  TB_assert(equal(GLTi_pathIsFileLine("file.il") t) "ordinary relative .il")
  TB_assert(equal(GLTi_pathIsFileLine("../file.il") nil) "invalid path")
  ; 项目场景补充
  TB_assert(equal(GLTi_pathIsFileLine("./file.il") t) "rel .il simple")
  TB_assert(equal(GLTi_pathIsFileLine("./a/b/c.il") t) "rel nested .il")
  TB_assert(equal(GLTi_pathIsFileLine("/dir/file.il/") nil) "trailing slash invalid")
  TB_assert(equal(GLTi_pathIsFileLine("/dir/file.il.bak") nil) "backup suffix invalid")
  TB_report("GLT_tb_test_pathIsFileLine")
)

;; --- GLTi_pathJoin ---
procedure(GLT_tb_test_pathJoin()
  printf("=== GLTi_pathJoin ===\n")
  TB_assert(equal(GLTi_pathJoin("/home/" "file.il") "/home/file.il") "dir with slash")
  TB_assert(equal(GLTi_pathJoin("/home" "file.il") "/home/file.il") "dir no slash")
  TB_assert(equal(GLTi_pathJoin("" "file.il") "file.il") "empty dir")
  TB_assert(equal(GLTi_pathJoin("/home/" "") "/home/") "empty name")
  ; 项目场景补充
  TB_assert(equal(GLTi_pathJoin("/" "a.il") "/a.il") "root join")
  TB_assert(equal(GLTi_pathJoin("./dir" "a.il") "./dir/a.il") "relative join no slash")
  TB_assert(equal(GLTi_pathJoin("./dir/" "a.il") "./dir/a.il") "relative join has slash")
  TB_report("GLT_tb_test_pathJoin")
)

;; --- GLTi_pathBasename ---
procedure(GLT_tb_test_pathBasename()
  printf("=== GLTi_pathBasename ===\n")
  TB_assert(equal(GLTi_pathBasename("/home/user/file.il") "file.il") "file path")
  TB_assert(equal(GLTi_pathBasename("/home/user/") "") "trailing slash")
  TB_assert(equal(GLTi_pathBasename("file.il") "file.il") "no dir")
  ; 项目场景补充
  TB_assert(equal(GLTi_pathBasename("/a.il") "a.il") "root file")
  TB_assert(equal(GLTi_pathBasename("./dir/a.il") "a.il") "relative file")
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
  ; 项目场景补充
  TB_assert(equal(GLTi_pathStripExt("file.il.bak") "file.il.bak") "backup ext untouched")
  TB_assert(equal(GLTi_pathStripExt("file.il/") "file.il/") "trailing slash untouched")
  TB_assert(equal(GLTi_pathStripExt("file.IL") "file.IL") "upper case untouched")
  TB_report("GLT_tb_test_pathStripExt")
)

;; --- GLTi_pathToAbsolute ---
procedure(GLT_tb_test_pathToAbsolute()
  printf("=== GLTi_pathToAbsolute ===\n")
  let((baseDir)
    ; 设置 bootstrap 提供 config 目录基准
    GLTv_bootstrap = list(
      list('configFilePath "/share/jtliu/GLT_env/temp/tb_abs_cfg.cfg")
    )
    baseDir = "/share/jtliu/GLT_env/temp/"

    ; 相对路径 → 绝对
    TB_assert(equal(GLTi_pathToAbsolute("./foo.il")
        strcat(baseDir "foo.il")) "./ basic")
    TB_assert(equal(GLTi_pathToAbsolute("./sub/dir/file.il")
        strcat(baseDir "sub/dir/file.il")) "./ subdir")
    TB_assert(equal(GLTi_pathToAbsolute("./GLT.log")
        strcat(baseDir "GLT.log")) "./GLT.log default")
    TB_assert(equal(GLTi_pathToAbsolute("./cmd/")
        strcat(baseDir "cmd/")) "./cmd/ default")
    TB_assert(equal(GLTi_pathToAbsolute("./cache/")
        strcat(baseDir "cache/")) "./cache/ default")
    ; ./ 单独（bare dot-slash）→ 尾部保留 /
    TB_assert(equal(GLTi_pathToAbsolute("./")
        baseDir) "./ bare")

    ; 绝对路径 → 原样
    TB_assert(equal(GLTi_pathToAbsolute("/home/user/file.il")
        "/home/user/file.il") "absolute unchanged")
    TB_assert(equal(GLTi_pathToAbsolute("/root.il")
        "/root.il") "root path")

    ; 普通相对路径 → 按配置目录解析
    TB_assert(equal(GLTi_pathToAbsolute("file.il")
        strcat(baseDir "file.il")) "ordinary relative")
    TB_assert(equal(GLTi_pathToAbsolute("../file.il")
        "../file.il") "parent relative")

    ; 边界
    TB_assert(equal(GLTi_pathToAbsolute("")
        "") "empty string")
    TB_assert(equal(GLTi_pathToAbsolute(".")
        ".") "dot only")
    TB_assert(equal(GLTi_pathToAbsolute("..")
        "..") "dot dot only")
    TB_assert(equal(GLTi_pathToAbsolute("../")
        "../") "parent relative slash")
    ; ./ 开头但后面也是 ./ — 不递归
    TB_assert(equal(GLTi_pathToAbsolute("././foo.il")
        strcat(baseDir "./foo.il")) "././foo")
    ; r8：普通相对路径同样按配置目录解析
    TB_assert(equal(GLTi_pathToAbsolute("file.il")
        strcat(baseDir "file.il")) "ordinary relative")
    TB_assert(equal(GLTi_pathToAbsolute("  cache/  ")
        strcat(baseDir "cache/")) "trimmed ordinary relative dir")
  )
  TB_report("GLT_tb_test_pathToAbsolute")
)

;; --- P-015 路径规范化 ---
procedure(GLT_tb_test_pathNormalize()
  printf("=== GLTi_pathNormalize* ===\n")
  TB_assert(equal(GLTi_pathNormalize("cache/") "./cache/") "plain relative -> ./")
  TB_assert(equal(GLTi_pathNormalize(" GLT.log ") "./GLT.log") "trim + ./")
  TB_assert(equal(GLTi_pathNormalize("/tmp/a") "/tmp/a") "absolute untouched")
  TB_assert(equal(GLTi_pathNormalize("../a") nil) "parent relative rejected")
  TB_assert(equal(GLTi_pathNormalizeDir("cache") "./cache/") "dir trailing slash")
  TB_assert(equal(GLTi_pathNormalizeFile("cache") "./cache") "file no trailing slash")
  TB_assert(equal(GLTi_pathNormalizeFile("cache/") nil) "file rejects trailing slash")
  TB_report("GLT_tb_test_pathNormalize")
)

;; --- 主入口 ---
procedure(GLT_tb_run_path()
  GLT_tb_test_pathIsValid()
  GLT_tb_test_pathEnsureTrailingSlash()
  GLT_tb_test_pathIsFileLine()
  GLT_tb_test_pathJoin()
  GLT_tb_test_pathBasename()
  GLT_tb_test_pathStripExt()
  GLT_tb_test_pathToAbsolute()
  GLT_tb_test_pathNormalize()
  TB_report("u_path")
)

GLT_tb_run_path()
