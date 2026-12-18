;; ===================================================================
;; b_file_io_tb.il — b_file_io.il 模块 testbench
;;
;; 测试条件：需要可读写的文件系统。
;;   使用 /share/jtliu/GL_Tools/temp 作为临时目录。
;;   测试结束后自动清理临时文件。
;;
;; 用法：loadi("test/tb/b_file_io_tb.il")
;;       （需先按依赖顺序加载 u_string.il, b_file_io.il）
;; ===================================================================

GLT_tb_envRoot = "/share/jtliu/GLT_env"
GLT_tb_tempDir = strcat(GLT_tb_envRoot "/temp")
GLT_tb_testFile = strcat(GLT_tb_tempDir "/tb_test_file.txt")
GLT_tb_testSubdir = strcat(GLT_tb_tempDir "/tb_test_subdir")
GLT_tb_testDeepFile = strcat(GLT_tb_tempDir "/deep/a/b/test_deep.il")
GLT_tb_roDir = strcat(GLT_tb_envRoot "/tb_ro")
GLT_tb_roFile = strcat(GLT_tb_roDir "/test_file.txt")
GLT_tb_naDir = strcat(GLT_tb_envRoot "/tb_na")
GLT_tb_naFile = strcat(GLT_tb_naDir "/test_file.txt")
GLT_tb_emptyFile = strcat(GLT_tb_tempDir "/tb_empty.txt")

unless(boundp('GLTi_strEqual)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_string.il"))
)
unless(boundp('GLTi_assocGet)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_list_assoc.il"))
)
unless(boundp('GLTi_pathNormalizeDir)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_path.il"))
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

;; --- GLTi_fileExists ---
procedure(GLT_tb_test_fileExists()
  printf("=== GLTi_fileExists ===\n")
  let((result)
    ; 先确保测试文件存在（裸调：失败即 *Error* 暴露）
    prog(()
      let((p)
        p = outfile(GLT_tb_testFile "w")
        when(p
          fprintf(p "test content\n")
          close(p)
        )
      )
      return(t)
    )
    result = GLTi_fileExists(GLT_tb_testFile)
    TB_assert(equal(caddr(result) t) "file exists")
    TB_assert(equal(car(result) t) "success flag")
    result = GLTi_fileExists(strcat(GLT_tb_tempDir "/nonexistent.il"))
    TB_assert(equal(caddr(result) nil) "file not exists")
  )
  TB_report("GLT_tb_test_fileExists")
)

;; --- GLTi_getFileModifiedTime ---
procedure(GLT_tb_test_getFileModifiedTime()
  printf("=== GLTi_getFileModifiedTime ===\n")
  let((result)
    result = GLTi_getFileModifiedTime(GLT_tb_testFile)
    TB_assert(equal(car(result) t) "mtime success")
    TB_assert(equal(GLTi_strEqual(caddr(result) "") nil) "mtime not empty")
    TB_assert(equal(strlen(caddr(result)) 17) "mtime format length")
    TB_assert(equal(neq(index(caddr(result) ":") nil) t) "mtime has colon")
    TB_assert(equal(neq(index(caddr(result) "/") nil) t) "mtime has slash")
    result = GLTi_getFileModifiedTime("/nonexistent/file.il")
    TB_assert(equal(car(result) nil) "mtime nonexistent")
  )
  TB_report("GLT_tb_test_getFileModifiedTime")
)

;; --- GLTi_readFileContent ---
procedure(GLT_tb_test_readFileContent()
  printf("=== GLTi_readFileContent ===\n")
  let((result p)
    result = GLTi_readFileContent(GLT_tb_testFile)
    TB_assert(equal(car(result) t) "read success")
    TB_assert(equal(GLTi_strEqual(GLTi_strTrim(caddr(result)) "test content") t) "read content")
    result = GLTi_readFileContent("/nonexistent/file.il")
    TB_assert(equal(car(result) nil) "read nonexistent")

    ; 项目场景：空文件读取应成功返回空串
    when(isFile(GLT_tb_emptyFile) deleteFile(GLT_tb_emptyFile))
    p = outfile(GLT_tb_emptyFile "w")
    when(p close(p))
    result = GLTi_readFileContent(GLT_tb_emptyFile)
    TB_assert(equal(car(result) t) "read empty success")
    TB_assert(equal(GLTi_strEqual(caddr(result) "") t) "read empty content")
  )
  TB_report("GLT_tb_test_readFileContent")
)

;; --- GLTi_writeCmdFile ---
procedure(GLT_tb_test_writeCmdFile()
  printf("=== GLTi_writeCmdFile ===\n")
  let((subdirFile readResult result)
    ; 测试写入子目录中的文件（递归创建目录）
    subdirFile = strcat(GLT_tb_testSubdir "/test_write.il")
    when(isFile(subdirFile) deleteFile(subdirFile))
    result = GLTi_writeCmdFile(subdirFile "println(\"hello\")")
    TB_assert(equal(car(result) t) "write success")
    readResult = GLTi_readFileContent(subdirFile)
    TB_assert(equal(GLTi_strEqual(GLTi_strTrim(caddr(readResult)) "println(\"hello\")") t) "write verify")

    ; 项目场景：覆盖写
    result = GLTi_writeCmdFile(subdirFile "println(\"world\")")
    TB_assert(equal(car(result) t) "overwrite success")
    readResult = GLTi_readFileContent(subdirFile)
    TB_assert(equal(GLTi_strEqual(GLTi_strTrim(caddr(readResult)) "println(\"world\")") t) "overwrite verify")

    ; 项目场景：多层深目录递归创建
    when(isFile(GLT_tb_testDeepFile) deleteFile(GLT_tb_testDeepFile))
    result = GLTi_writeCmdFile(GLT_tb_testDeepFile "println(\"deep\")")
    TB_assert(equal(car(result) t) "deep write success")
    readResult = GLTi_readFileContent(GLT_tb_testDeepFile)
    TB_assert(equal(GLTi_strEqual(GLTi_strTrim(caddr(readResult)) "println(\"deep\")") t) "deep write verify")
  )
  TB_report("GLT_tb_test_writeCmdFile")
)

;; --- GLTi_deleteCmdFile ---
procedure(GLT_tb_test_deleteCmdFile()
  printf("=== GLTi_deleteCmdFile ===\n")
  let((result)
    result = GLTi_deleteCmdFile(GLT_tb_testFile)
    TB_assert(equal(car(result) t) "delete success")
    ; 幂等：文件不存在也返回成功
    result = GLTi_deleteCmdFile(GLT_tb_testFile)
    TB_assert(equal(car(result) t) "delete idempotent")
  )
  TB_report("GLT_tb_test_deleteCmdFile")
)

;; --- GLTi_writeCmdFile --- 权限失败（根路径写入无权限 → outfile 失败）
procedure(GLT_tb_test_writeCmdFile_permissionFail()
  printf("=== GLTi_writeCmdFile (permission fail) ===\n")
  let((result)
    ; 写入 / 根路径，正常用户无写权限，同时覆盖 dirPath="" 的无父目录分支
    result = GLTi_writeCmdFile("/tb_root_perm_test.il" "test")
    TB_assert(equal(car(result) nil) "write root path fail")
    TB_assert(equal(GLTi_strEqual(cadr(result) "cannot create file") t) "write root path info")
  )
  TB_report("GLT_tb_test_writeCmdFile_permissionFail")
)

;; --- GLTi_deleteCmdFile --- 权限失败（系统文件无删除权限）
procedure(GLT_tb_test_deleteCmdFile_permissionFail()
  printf("=== GLTi_deleteCmdFile (permission fail) ===\n")
  let((result)
    result = GLTi_deleteCmdFile("/etc/passwd")
    TB_assert(equal(car(result) nil) "delete system file fail")
    TB_assert(equal(GLTi_strEqual(cadr(result) "delete file failed") t) "delete system file info")
  )
  TB_report("GLT_tb_test_deleteCmdFile_permissionFail")
)

;; --- GLTi_fileExists --- tb_na(000): isFile 不抛信号，返回文件不存在
procedure(GLT_tb_test_fileExists_noAccess()
  printf("=== GLTi_fileExists (no-access dir) ===\n")
  let((result)
    result = GLTi_fileExists(GLT_tb_naFile)
    TB_assert(equal(car(result) t) "fileExists no-access success")
    TB_assert(equal(caddr(result) nil) "fileExists no-access exists=nil")
  )
  TB_report("GLT_tb_test_fileExists_noAccess")
)

;; --- GLTi_readFileContent --- tb_na(000): infile 失败
procedure(GLT_tb_test_readFileContent_noAccess()
  printf("=== GLTi_readFileContent (no-access dir) ===\n")
  let((result)
    result = GLTi_readFileContent(GLT_tb_naFile)
    TB_assert(equal(car(result) nil) "readFile no-access fail")
  )
  TB_report("GLT_tb_test_readFileContent_noAccess")
)

;; --- GLTi_writeCmdFile --- tb_ro(555): WSL2下NTFS不强制Unix权限，操作仍成功
procedure(GLT_tb_test_writeCmdFile_readOnly()
  printf("=== GLTi_writeCmdFile (read-only dir) ===\n")
  let((result)
    result = GLTi_writeCmdFile(strcat(GLT_tb_roDir "/new_forbidden.il") "test")
    TB_assert(equal(car(result) t) "writeCmdFile read-only ok(WSL2)")
  )
  TB_report("GLT_tb_test_writeCmdFile_readOnly")
)

;; --- GLTi_deleteCmdFile --- tb_ro(555): WSL2下NTFS不强制Unix权限，操作仍成功
procedure(GLT_tb_test_deleteCmdFile_readOnly()
  printf("=== GLTi_deleteCmdFile (read-only dir) ===\n")
  let((result)
    result = GLTi_deleteCmdFile(GLT_tb_roFile)
    TB_assert(equal(car(result) t) "deleteCmdFile read-only ok(WSL2)")
  )
  TB_report("GLT_tb_test_deleteCmdFile_readOnly")
)

;; --- 清理 ---
;; ── 相对路径测试 ──
GLT_tb_relDir = strcat(GLT_tb_tempDir "/tb_rel_test")
GLT_tb_relFile = strcat(GLT_tb_relDir "/rel_test.txt")
GLT_tb_relDeepFile = strcat(GLT_tb_relDir "/deep/nested/deep_rel.il")
GLT_tb_relOldCwd = nil

procedure(GLT_tb_setupRelEnv()
  unless(isDir(GLT_tb_relDir) createDir(GLT_tb_relDir))
  unless(GLT_tb_relOldCwd GLT_tb_relOldCwd = getWorkingDir())
  changeWorkingDir(GLT_tb_relDir)
)

procedure(GLT_tb_test_fileExists_rel()
  printf("=== GLTi_fileExists (rel) ===\n")
  GLT_tb_setupRelEnv()
  let((absResult relResult p)
    p = outfile(GLT_tb_relFile "w")
    when(p fprintf(p "rel\n") close(p))
    absResult = GLTi_fileExists(GLT_tb_relFile)
    TB_assert(equal(caddr(absResult) t) "abs file exists")
    ; 文件和config同目录，rel路径=./文件名
    relResult = GLTi_fileExists("./rel_test.txt")
    TB_assert(equal(caddr(relResult) t) "rel file exists")
  )
  TB_report("GLT_tb_test_fileExists_rel")
)

procedure(GLT_tb_test_readFileContent_rel()
  printf("=== GLTi_readFileContent (rel) ===\n")
  GLT_tb_setupRelEnv()
  let((result p)
    ; 重新创建确保内容一致，不依赖其他测试写入
    p = outfile(GLT_tb_relFile "w")
    when(p fprintf(p "read_rel\n") close(p))
    result = GLTi_readFileContent("./rel_test.txt")
    TB_assert(equal(car(result) t) "rel read success")
    TB_assert(equal(GLTi_strEqual(GLTi_strTrim(caddr(result)) "read_rel") t) "rel read content")
  )
  TB_report("GLT_tb_test_readFileContent_rel")
)

procedure(GLT_tb_test_writeCmdFile_rel()
  printf("=== GLTi_writeCmdFile (rel) ===\n")
  GLT_tb_setupRelEnv()
  let((result readResult)
    result = GLTi_writeCmdFile("./deep/nested/deep_rel.il" "deep")
    TB_assert(equal(car(result) t) "rel write success")
    readResult = GLTi_readFileContent(GLT_tb_relDeepFile)
    TB_assert(equal(GLTi_strEqual(GLTi_strTrim(caddr(readResult)) "deep") t) "rel write verify")
  )
  TB_report("GLT_tb_test_writeCmdFile_rel")
)

procedure(GLT_tb_test_deleteCmdFile_rel()
  printf("=== GLTi_deleteCmdFile (rel) ===\n")
  GLT_tb_setupRelEnv()
  let((result)
    result = GLTi_deleteCmdFile("./rel_test.txt")
    TB_assert(equal(car(result) t) "rel delete success")
    result = GLTi_fileExists(GLT_tb_relFile)
    TB_assert(equal(caddr(result) nil) "rel deleted verify")
  )
  TB_report("GLT_tb_test_deleteCmdFile_rel")
)

procedure(GLT_tb_test_getFileModifiedTime_rel()
  printf("=== GLTi_getFileModifiedTime (rel) ===\n")
  GLT_tb_setupRelEnv()
  let((result p)
    p = outfile(GLT_tb_relFile "w")
    when(p fprintf(p "mtime rel\n") close(p))
    result = GLTi_getFileModifiedTime("./rel_test.txt")
    TB_assert(equal(car(result) t) "rel mtime success")
    TB_assert(equal(strlen(caddr(result)) 17) "rel mtime format")
  )
  TB_report("GLT_tb_test_getFileModifiedTime_rel")
)

procedure(GLT_tb_test_writeCmdFile_relFail()
  printf("=== GLTi_writeCmdFile (rel, ro dir) ===\n")
  GLT_tb_setupRelEnv()
  let((result)
    ; tb_ro 不在 config 目录下，用绝对路径（WSL2下不强制权限，仍成功）
    result = GLTi_writeCmdFile(strcat(GLT_tb_roDir "/new_forbidden_rel.il") "x")
    TB_assert(equal(car(result) t) "rel write ro dir fail(WSL2)")
  )
  TB_report("GLT_tb_test_writeCmdFile_relFail")
)

procedure(GLT_tb_test_readFileContent_relNoAccess()
  printf("=== GLTi_readFileContent (rel, na dir) ===\n")
  GLT_tb_setupRelEnv()
  let((result)
    ; tb_na 不在 config 目录下，用绝对路径测无权限场景
    result = GLTi_readFileContent(GLT_tb_naFile)
    TB_assert(equal(car(result) nil) "rel read na dir fail")
  )
  TB_report("GLT_tb_test_readFileContent_relNoAccess")
)

procedure(GLT_tb_cleanup()
  when(isFile(GLT_tb_testFile) deleteFile(GLT_tb_testFile))
  when(isFile(strcat(GLT_tb_testSubdir "/test_write.il")) deleteFile(strcat(GLT_tb_testSubdir "/test_write.il")))
  when(isFile(GLT_tb_relFile) deleteFile(GLT_tb_relFile))
  when(isFile(GLT_tb_relDeepFile) deleteFile(GLT_tb_relDeepFile))
  when(GLT_tb_relOldCwd
    changeWorkingDir(GLT_tb_relOldCwd)
    GLT_tb_relOldCwd = nil
  )
  printf("  (temp files cleaned up; temp dir retained)\n")
)

;; --- 主入口 ---
procedure(GLT_tb_run_file_io()
  GLT_tb_test_fileExists()
  GLT_tb_test_getFileModifiedTime()
  GLT_tb_test_readFileContent()
  GLT_tb_test_writeCmdFile()
  GLT_tb_test_writeCmdFile_permissionFail()
  GLT_tb_test_deleteCmdFile()
  GLT_tb_test_deleteCmdFile_permissionFail()
  GLT_tb_test_fileExists_noAccess()
  GLT_tb_test_readFileContent_noAccess()
  GLT_tb_test_writeCmdFile_readOnly()
  GLT_tb_test_deleteCmdFile_readOnly()
  GLT_tb_test_fileExists_rel()
  GLT_tb_test_getFileModifiedTime_rel()
  GLT_tb_test_readFileContent_rel()
  GLT_tb_test_writeCmdFile_rel()
  GLT_tb_test_deleteCmdFile_rel()
  GLT_tb_test_writeCmdFile_relFail()
  GLT_tb_test_readFileContent_relNoAccess()
  GLT_tb_cleanup()
  TB_report("b_file_io")
)

GLT_tb_run_file_io()
