;; ===================================================================
;; b_cmd_tb.il — b_cmd.il 全业务场景测试
;;
;; 覆盖：GLTi_presetReplace, GLTi_addSingleFileCmd, GLTi_addMultiFileCmd,
;;        GLTi_addCommandCmd, GLTi_executeFile, GLTi_executeExpr
;; overwrite/rename 验证：原地替换、列表顺序不变、menuEnabled 保留
;; ===================================================================

GLT_tb_envRoot = "/share/jtliu/GLT_env"
GLT_tb_tempDir = strcat(GLT_tb_envRoot "/temp")
GLT_tb_existingFile = strcat(GLT_tb_tempDir "/existing.il")
GLT_tb_existingFile2 = strcat(GLT_tb_tempDir "/existing2.il")
GLT_tb_missingFile = strcat(GLT_tb_tempDir "/missing.il")
GLT_tb_missingFile2 = strcat(GLT_tb_tempDir "/missing2.il")
GLT_tb_badSyntaxFile = strcat(GLT_tb_tempDir "/bad_syntax.il")
GLT_tb_cmdSaveDir = strcat(GLT_tb_tempDir "/cmd_save")

unless(boundp('GLTi_strEqual)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_string.il"))
)
unless(boundp('GLTi_pathToAbsolute)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_path.il"))
)
unless(boundp('GLTi_assocGet)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_list_assoc.il"))
)
unless(boundp('GLTi_readFileContent)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_file_io.il"))
)
unless(boundp('GLTi_buildAutoName)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_cmd_support.il"))
)
unless(boundp('GLTi_addCommandCmd)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_cmd.il"))
)
unless(boundp('GLTi_writeLog)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_log.il"))
)

;; ── 日志测试环境 ──
GLT_tb_cmd_logPath = strcat(GLT_tb_tempDir "/tb_cmd_log.txt")
GLTv_config = list(
  list('logConfig list(
    list('GLT_debug t)
    list('logFilePath GLT_tb_cmd_logPath)
    list('logToFile t)
    list('logToCIW nil)
    list('maxLogLines 0)
  ))
)
GLTv_logLineCount = nil

;; ===================================================================
;; 简单断言
;; ===================================================================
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
;; 环境准备
;; ===================================================================

let((p)
  p = outfile(GLT_tb_existingFile "w")
  when(p fprintf(p "println(\"existing\")\n") close(p))
  p = outfile(GLT_tb_existingFile2 "w")
  when(p fprintf(p "println(\"existing2\")\n") close(p))
  when(isFile(GLT_tb_missingFile) deleteFile(GLT_tb_missingFile))
  when(isFile(GLT_tb_missingFile2) deleteFile(GLT_tb_missingFile2))
  p = outfile(GLT_tb_badSyntaxFile "w")
  when(p fprintf(p "error(\"tb_syntax_test\")\n") close(p))
)

;; ===================================================================
;; 入口
;; ===================================================================

procedure(TB_run_b_cmd()
  printf("\n########## b_cmd tests ##########\n")
  printf("TB_BUILD 2026-06-12 00:00:00\n")

  printf("\n--- GLTi_presetReplace ---\n")
  TB_test_presetReplace_byName()
  TB_test_presetReplace_byPath()
  TB_test_presetReplace_noMatch()
  TB_test_presetReplace_single()

  TB_test_presetReplace_emptyList()

  printf("\n--- GLTi_generateUniqueName ---\n")
  TB_test_generateUniqueName_chain()

  printf("\n--- GLTi_addSingleFileCmd: success ---\n")
  TB_test_singleFile_success()
  TB_test_singleFile_autoName()

  printf("\n--- GLTi_addSingleFileCmd: missing ---\n")
  TB_test_singleFile_missing()
  TB_test_singleFile_emptyName_missing()

  printf("\n--- GLTi_addSingleFileCmd: overwrite ---\n")
  TB_test_singleFile_overwrite_menuEnabled()
  TB_test_singleFile_overwrite_order()
  TB_test_singleFile_overwrite_noAction()

  printf("\n--- GLTi_addSingleFileCmd: rename ---\n")
  TB_test_singleFile_rename_menuEnabled()
  TB_test_singleFile_rename_order()
  TB_test_singleFile_rename_noAction()

  printf("\n--- GLTi_addSingleFileCmd: bothConflict ---\n")
  TB_test_singleFile_bothConflict()
  TB_test_singleFile_bothConflictWithAction()

  printf("\n--- GLTi_addMultiFileCmd ---\n")
  TB_test_multiFile_allSuccess()
  TB_test_multiFile_partialSuccess()
  TB_test_multiFile_allFail()
  TB_test_multiFile_allFileNotFound()

  printf("\n--- GLTi_addMultiFileCmd: conflicts ---\n")
  TB_test_multiFile_nameConflict()
  TB_test_multiFile_pathConflict()
  TB_test_multiFile_fileNotFoundAndNameConflict()
  TB_test_multiFile_conflictOnly_popupInfo()
  TB_test_multiFile_allFailWithConflict()

  printf("\n--- GLTi_addMultiFileCmd: zero-succeeded info ---\n")
  TB_test_multiFile_conflictOnly_allFail_popupInfo()
  TB_test_multiFile_retryMixed()
  printf("\n--- GLTi_addSingleFileCmd: spec edge ---\n")
  TB_test_singleFile_emptyName_pathConflict()
  TB_test_singleFile_emptyName_nameConflict()
  TB_test_singleFile_emptyName_rename()

  printf("\n--- GLTi_executeFile: edge ---\n")
  TB_test_executeFile_emptyContent()

  printf("\n--- GLTi_addCommandCmd: success ---\n")
  TB_test_command_success()
  TB_test_command_relPath()

  printf("\n--- GLTi_addCommandCmd: overwrite ---\n")
  TB_test_command_overwrite_menuEnabled()
  TB_test_command_overwrite_order()
  TB_test_command_overwrite_bothConflict()
  TB_test_command_overwrite_noAction()
  TB_test_command_writeFail()
  TB_test_command_pathConflict_noAction()

  printf("\n--- GLTi_executeExpr ---\n")
  TB_test_executeExpr_success()
  TB_test_executeExpr_fail()

  printf("\n--- GLTi_executeFile ---\n")
  TB_test_executeFile_allSuccess()
  TB_test_executeFile_partialFail()
  TB_test_executeFile_allFail()
  TB_test_executeFile_syntaxError()
  TB_test_executeFile_relPath()
  printf("\n")
)

;; ===================================================================
;; GLTi_presetReplace
;; ===================================================================

procedure(TB_test_presetReplace_byName()
  let((presets r)
    presets = list(
      list("A" "/a.il" 'file t nil 0 "")
      list("B" "/b.il" 'file t nil 0 "")
      list("C" "/c.il" 'file t nil 0 ""))
    r = GLTi_presetReplace(presets 0 "B" list("B2" "/b2.il" 'file t nil 1 "now"))
    TB_assert(eq(length(r) 3) "length preserved")
    TB_assert(GLTi_strEqual(nth(0 nth(1 r)) "B2") "B replaced by B2")
    TB_assert(GLTi_strEqual(nth(1 nth(1 r)) "/b2.il") "path updated")
    TB_assert(GLTi_strEqual(nth(0 car(r)) "A") "A unchanged")
    TB_assert(GLTi_strEqual(nth(0 nth(2 r)) "C") "C unchanged")
  )
  TB_report("GLTi_presetReplace(byName)")
)

procedure(TB_test_presetReplace_byPath()
  let((presets r)
    presets = list(
      list("A" "/a.il" 'file t nil 0 "")
      list("B" "/b.il" 'file t nil 0 "")
      list("C" "/c.il" 'file t nil 0 ""))
    r = GLTi_presetReplace(presets 1 "/b.il" list("B2" "/b.il" 'file t nil 2 "now"))
    TB_assert(eq(length(r) 3) "length preserved")
    TB_assert(GLTi_strEqual(nth(0 nth(1 r)) "B2") "B name updated")
    TB_assert(GLTi_strEqual(nth(1 nth(1 r)) "/b.il") "path same")
    TB_assert(eq(nth(5 nth(1 r)) 2) "count updated")
  )
  TB_report("GLTi_presetReplace(byPath)")
)

procedure(TB_test_presetReplace_noMatch()
  let((presets r)
    presets = list(list("A" "/a.il" 'file t nil 0 ""))
    r = GLTi_presetReplace(presets 0 "NOEXIST" list("X" "/x.il" 'file t nil 0 ""))
    TB_assert(eq(length(r) 1) "no match -> length same")
    TB_assert(GLTi_strEqual(nth(0 car(r)) "A") "no match -> unchanged")
  )
  TB_report("GLTi_presetReplace(noMatch)")
)

procedure(TB_test_presetReplace_single()
  let((presets r)
    presets = list(list("ONLY" "/only.il" 'file t nil 0 ""))
    r = GLTi_presetReplace(presets 0 "ONLY" list("ONLY2" "/only2.il" 'file t nil 0 ""))
    TB_assert(eq(length(r) 1) "single element replaced")
    TB_assert(GLTi_strEqual(nth(0 car(r)) "ONLY2") "name replaced")
  )
  TB_report("GLTi_presetReplace(single)")
)

;; ===================================================================
;; GLTi_addSingleFileCmd: success
;; ===================================================================

procedure(TB_test_singleFile_success()
  let((result presets)
    result = GLTi_addSingleFileCmd(list() list(list('name "TestCmd") list('content GLT_tb_existingFile) list('reminderEnabled nil))
      list(list('validateFileExistence t) list('action nil)))
    TB_assert(car(result) "success=t")
    presets = caddr(result)
    TB_assert(eq(length(presets) 1) "one preset added")
    TB_assert(GLTi_strEqual(nth(0 car(presets)) "TestCmd") "name correct")
  )
  TB_report("GLTi_addSingleFileCmd(success)")
)

procedure(TB_test_singleFile_autoName()
  let((result presets)
    result = GLTi_addSingleFileCmd(list() list(list('name "") list('content GLT_tb_existingFile) list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action nil)))
    TB_assert(car(result) "auto-name success=t")
    presets = caddr(result)
    TB_assert(eq(length(presets) 1) "one preset added")
    TB_assert(GLTi_strEqual(nth(0 car(presets)) "existing") "auto-name from path")
  )
  TB_report("GLTi_addSingleFileCmd(autoName)")
)

;; ===================================================================
;; GLTi_addSingleFileCmd: missing
;; ===================================================================

procedure(TB_test_singleFile_missing()
  let((result info)
    result = GLTi_addSingleFileCmd(list() list(list('name "") list('content GLT_tb_missingFile) list('reminderEnabled nil))
      list(list('validateFileExistence t) list('action nil)))
    TB_assert(not(car(result)) "missing -> success=nil")
    info = cadr(result)
    TB_assert(eq(GLTi_assocGet('popupType info) 'yes) "popupType=yes")
    TB_assert(GLTi_strEqual(GLTi_assocGet('hint info) "File does not exist") "hint correct")
  )
  TB_report("GLTi_addSingleFileCmd(missing)")
)

;; ===================================================================
;; GLTi_addSingleFileCmd: overwrite (4b)
;; ===================================================================

procedure(TB_test_singleFile_overwrite_menuEnabled()
  ; [Ow(/f1, menuEnabled=t), Other(/f2)] → overwrite Ow 的新 path /f3 → menuEnabled 保留 t
  let((result presets p)
    result = GLTi_addSingleFileCmd(list(
      list("Ow" GLT_tb_existingFile 'file t nil 0 "")
      list("Other" GLT_tb_existingFile2 'file t nil 0 ""))
      list(list('name "Ow") list('content strcat(GLT_tb_tempDir "/new_path.il")) list('reminderEnabled t))
      list(list('validateFileExistence nil) list('action 'overwrite)))
    TB_assert(car(result) "overwrite success=t")
    presets = caddr(result)
    TB_assert(eq(length(presets) 2) "still 2 entries")
    p = car(presets)
    TB_assert(GLTi_strEqual(nth(0 p) "Ow") "name unchanged")
    TB_assert(GLTi_strEqual(nth(1 p) strcat(GLT_tb_tempDir "/new_path.il")) "path replaced")
    TB_assert(nth(3 p) "menuEnabled stays t")
    TB_assert(eq(nth(5 p) 0) "count reset to 0")
  )
  TB_report("GLTi_addSingleFileCmd(overwrite_menuEnabled)")
)

procedure(TB_test_singleFile_overwrite_order()
  ; [A, B, C] → overwrite B → 顺序保持 [A, B2, C]
  let((result presets newPath)
    newPath = strcat(GLT_tb_tempDir "/new_overwrite.il")
    result = GLTi_addSingleFileCmd(list(
      list("A" GLT_tb_existingFile 'file t nil 5 "")
      list("B" GLT_tb_existingFile 'file t nil 3 "")
      list("C" GLT_tb_existingFile2 'file nil nil 0 ""))
      list(list('name "B") list('content newPath) list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action 'overwrite)))
    TB_assert(car(result) "success=t")
    presets = caddr(result)
    TB_assert(eq(length(presets) 3) "3 entries")
    TB_assert(GLTi_strEqual(nth(0 car(presets)) "A") "A stays first")
    TB_assert(GLTi_strEqual(nth(0 cadr(presets)) "B") "B stays second")
    TB_assert(GLTi_strEqual(nth(1 cadr(presets)) newPath) "B path replaced")
    TB_assert(GLTi_strEqual(nth(0 caddr(presets)) "C") "C stays third")
  )
  TB_report("GLTi_addSingleFileCmd(overwrite_order)")
)

procedure(TB_test_singleFile_overwrite_noAction()
  let((result info)
    result = GLTi_addSingleFileCmd(list(list("A" GLT_tb_existingFile 'file t nil 0 ""))
      list(list('name "A") list('content GLT_tb_existingFile2) list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action nil)))
    TB_assert(not(car(result)) "no action -> success=nil")
    info = cadr(result)
    TB_assert(eq(GLTi_assocGet('popupType info) 'overwrite) "popupType=overwrite")
  )
  TB_report("GLTi_addSingleFileCmd(overwrite_noAction)")
)

;; ===================================================================
;; GLTi_addSingleFileCmd: rename (4c)
;; ===================================================================

procedure(TB_test_singleFile_rename_menuEnabled()
  ; [A(/f1, menuEnabled=nil)] → 同路径不同名 rename → menuEnabled 保留 nil
  let((result presets p)
    GLTi_addSingleFileCmd(list() list(list('name "Orig") list('content GLT_tb_existingFile) list('reminderEnabled t))
      list(list('validateFileExistence nil) list('action nil)))
    ; 先手动改 menuEnabled 为 nil
    presets = list(list("Orig" GLT_tb_existingFile 'file nil t 0 ""))
    result = GLTi_addSingleFileCmd(presets
      list(list('name "NewName") list('content GLT_tb_existingFile) list('reminderEnabled t))
      list(list('validateFileExistence nil) list('action 'rename)))
    TB_assert(car(result) "rename success=t")
    presets = caddr(result)
    TB_assert(eq(length(presets) 1) "still 1 entry")
    p = car(presets)
    TB_assert(GLTi_strEqual(nth(1 p) GLT_tb_existingFile) "path unchanged")
    TB_assert(not(GLTi_strEqual(nth(0 p) "Orig")) "name changed from Orig")
    TB_assert(not(nth(3 p)) "menuEnabled stays nil")
    TB_assert(eq(nth(5 p) 0) "count reset")
  )
  TB_report("GLTi_addSingleFileCmd(rename_menuEnabled)")
)

procedure(TB_test_singleFile_rename_order()
  ; [A(/f1), B(/f2), C(/f3)] → rename B的同路径 → 顺序保持
  let((result presets)
    result = GLTi_addSingleFileCmd(list(
      list("A" GLT_tb_existingFile 'file t nil 0 "")
      list("B" GLT_tb_existingFile2 'file t nil 0 "")
      list("C" "/other.il" 'file t nil 0 ""))
      list(list('name "B2") list('content GLT_tb_existingFile2) list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action 'rename)))
    TB_assert(car(result) "success=t")
    presets = caddr(result)
    TB_assert(eq(length(presets) 3) "3 entries")
    TB_assert(GLTi_strEqual(nth(0 car(presets)) "A") "A stays first")
    TB_assert(GLTi_strEqual(nth(1 cadr(presets)) GLT_tb_existingFile2) "B path same, name changed")
    TB_assert(GLTi_strEqual(nth(0 caddr(presets)) "C") "C stays third")
  )
  TB_report("GLTi_addSingleFileCmd(rename_order)")
)

procedure(TB_test_singleFile_rename_noAction()
  let((result info)
    result = GLTi_addSingleFileCmd(list(list("A" GLT_tb_existingFile 'file t nil 0 ""))
      list(list('name "B") list('content GLT_tb_existingFile) list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action nil)))
    TB_assert(not(car(result)) "no action -> success=nil")
    info = cadr(result)
    TB_assert(eq(GLTi_assocGet('popupType info) 'rename) "popupType=rename")
  )
  TB_report("GLTi_addSingleFileCmd(rename_noAction)")
)

;; ===================================================================
;; GLTi_addSingleFileCmd: bothConflict
;; ===================================================================

procedure(TB_test_singleFile_bothConflict()
  let((result info presets)
    ; A = same-name-and-path → 直接加两次会有 bothConflict
    GLTi_addSingleFileCmd(list() list(list('name "Dup") list('content GLT_tb_existingFile) list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action nil)))
    result = GLTi_addSingleFileCmd(list(list("Dup" GLT_tb_existingFile 'file t nil 0 ""))
      list(list('name "Dup") list('content GLT_tb_existingFile) list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action nil)))
    TB_assert(not(car(result)) "bothConflict -> success=nil")
    info = cadr(result)
    TB_assert(eq(GLTi_assocGet('popupType info) nil) "bothConflict -> no popup")
  )
  TB_report("GLTi_addSingleFileCmd(bothConflict)")
)

procedure(TB_test_singleFile_bothConflictWithAction()
  ; bothConflict 即使带 action 也应该直接拒绝
  let((result)
    GLTi_addSingleFileCmd(list() list(list('name "Dup2") list('content GLT_tb_existingFile) list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action nil)))
    result = GLTi_addSingleFileCmd(list(list("Dup2" GLT_tb_existingFile 'file t nil 0 ""))
      list(list('name "Dup2") list('content GLT_tb_existingFile) list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action 'overwrite)))
    TB_assert(not(car(result)) "bothConflict+action -> still rejected")
  )
  TB_report("GLTi_addSingleFileCmd(bothConflictWithAction)")
)

;; ===================================================================
;; GLTi_addMultiFileCmd
;; ===================================================================

procedure(TB_test_multiFile_allSuccess()
  let((result presets)
    result = GLTi_addMultiFileCmd(list() list(list('name "") list('content strcat(GLT_tb_existingFile "\n" GLT_tb_existingFile2)) list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action nil)))
    TB_assert(car(result) "success=t")
    presets = caddr(result)
    TB_assert(eq(length(presets) 2) "two presets added")
  )
  TB_report("GLTi_addMultiFileCmd(allSuccess)")
)

procedure(TB_test_multiFile_partialSuccess()
  let((result presets info)
    result = GLTi_addMultiFileCmd(list() list(list('name "") list('content strcat(GLT_tb_existingFile "\n" GLT_tb_missingFile)) list('reminderEnabled nil))
      list(list('validateFileExistence t) list('action nil)))
    TB_assert(car(result) "partial -> success=t")
    presets = caddr(result)
    TB_assert(eq(length(presets) 1) "one added (one missing)")
    info = cadr(result)
    TB_assert(neq(GLTi_assocGet('remaining info) nil) "remaining not nil")
  )
  TB_report("GLTi_addMultiFileCmd(partialSuccess)")
)

procedure(TB_test_multiFile_allFail()
  let((result)
    result = GLTi_addMultiFileCmd(list() list(list('name "") list('content strcat(GLT_tb_missingFile "\n" GLT_tb_missingFile2)) list('reminderEnabled nil))
      list(list('validateFileExistence t) list('action nil)))
    TB_assert(not(car(result)) "all fail -> success=nil")
  )
  TB_report("GLTi_addMultiFileCmd(allFail)")
)

;; ===================================================================
;; GLTi_addMultiFileCmd: conflicts
;; ===================================================================

procedure(TB_test_multiFile_nameConflict()
  ; 同一文件路径两次 → 第二次产生 nameConflict（自动命名相同）
  let((result info remaining)
    result = GLTi_addMultiFileCmd(list() list(list('name "") list('content strcat(GLT_tb_existingFile "\n" GLT_tb_existingFile)) list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action nil)))
    TB_assert(car(result) "success=t")
    info = cadr(result)
    remaining = GLTi_assocGet('remaining info)
    TB_assert(neq(remaining nil) "remaining not nil")
    ; same-file-bothConflict ∈ [pathConflict]
    TB_assert(neq(GLTi_assocGet('pathConflict remaining) nil) "same-file conflict -> pathConflict")
  )
  TB_report("GLTi_addMultiFileCmd(nameConflict)")
)

procedure(TB_test_multiFile_pathConflict()
  ; 一条成功 + 一条路径冲突 → partial success
  let((result basePresets info remaining)
    GLTi_addSingleFileCmd(list() list(list('name "MPC") list('content GLT_tb_existingFile) list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action nil)))
    basePresets = list(list("MPC" GLT_tb_existingFile 'file t nil 0 ""))
    result = GLTi_addMultiFileCmd(basePresets list(list('name "") list('content strcat(GLT_tb_existingFile2 "\n" GLT_tb_existingFile)) list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action nil)))
    TB_assert(car(result) "partial -> success=t")
    info = cadr(result)
    remaining = GLTi_assocGet('remaining info)
    TB_assert(neq(GLTi_assocGet('pathConflict remaining) nil) "pathConflict exists")
  )
  TB_report("GLTi_addMultiFileCmd(pathConflict)")
)

procedure(TB_test_multiFile_fileNotFoundAndNameConflict()
  ; 混入缺失文件和重复路径 → remaining 含 fileNotFound + nameConflict
  let((result info remaining)
    result = GLTi_addMultiFileCmd(list() list(list('name "") list('content strcat(GLT_tb_missingFile "\n" GLT_tb_existingFile "\n" GLT_tb_existingFile)) list('reminderEnabled nil))
      list(list('validateFileExistence t) list('action nil)))
    TB_assert(car(result) "partial -> success=t")
    info = cadr(result)
    remaining = GLTi_assocGet('remaining info)
    TB_assert(neq(GLTi_assocGet('fileNotFound remaining) nil) "fileNotFound exists")
    TB_assert(neq(GLTi_assocGet('pathConflict remaining) nil) "same-file conflict -> pathConflict")
  )
  TB_report("GLTi_addMultiFileCmd(fileNotFound+nameConflict)")
)

procedure(TB_test_multiFile_conflictOnly_popupInfo()
  ; validate=nil 跳过文件校验，仅冲突 → popupType='info'
  let((result info)
    GLTi_addSingleFileCmd(list() list(list('name "MPCI") list('content GLT_tb_existingFile) list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action nil)))
    result = GLTi_addMultiFileCmd(list(list("MPCI" GLT_tb_existingFile 'file t nil 0 ""))
      list(list('name "") list('content GLT_tb_existingFile) list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action nil)))
    info = cadr(result)
    TB_assert(eq(GLTi_assocGet('popupType info) 'info) "conflict only -> popupType=info")
  )
  TB_report("GLTi_addMultiFileCmd(conflictOnly_popupInfo)")
)

;; ===================================================================
;; GLTi_addSingleFileCmd: spec 边界
;; ===================================================================

procedure(TB_test_singleFile_emptyName_pathConflict()
  ; spec#7: 空名 + 路径冲突 + 无action → popupType='rename'
  let((result info)
    GLTi_addSingleFileCmd(list() list(list('name "EPC") list('content GLT_tb_existingFile) list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action nil)))
    result = GLTi_addSingleFileCmd(list(list("EPC" GLT_tb_existingFile 'file t nil 0 ""))
      list(list('name "") list('content GLT_tb_existingFile) list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action nil)))
    info = cadr(result)
    TB_assert(not(car(result)) "pathConflict -> success=nil")
    TB_assert(eq(GLTi_assocGet('popupType info) 'rename) "popupType=rename")
  )
  TB_report("GLTi_addSingleFileCmd(emptyName_pathConflict)")
)

procedure(TB_test_singleFile_emptyName_nameConflict()
  ; spec#8: 空名 + 自动生成的名称已被占用 → popupType=nil
  let((result info)
    GLTi_addSingleFileCmd(list() list(list('name "existing") list('content GLT_tb_existingFile) list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action nil)))
    ; "existing" 名已被占用，再用空名导入同名文件 → auto-name="existing" → 名称冲突
    result = GLTi_addSingleFileCmd(list(list("existing" GLT_tb_existingFile 'file t nil 0 ""))
      list(list('name "") list('content GLT_tb_existingFile) list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action nil)))
    info = cadr(result)
    TB_assert(not(car(result)) "name conflict -> success=nil")
  )
  TB_report("GLTi_addSingleFileCmd(emptyName_nameConflict)")
)

;; ===================================================================
;; GLTi_executeFile: edge
;; ===================================================================

procedure(TB_test_executeFile_emptyContent()
  let((result hint resultList)
    result = GLTi_executeFile("")
    TB_assert(not(car(result)) "empty -> 0 succeeded -> success=nil")
    hint = cadr(result)
    TB_assert(neq(index(hint "0 succeeded") nil) "hint shows 0 succeeded")
    resultList = caddr(result)
    TB_assert(eq(length(resultList) 0) "empty content -> 0 result entries")
  )
  TB_report("GLTi_executeFile(emptyContent)")
)

;; ===================================================================
;; GLTi_addCommandCmd: success
;; ===================================================================

procedure(TB_test_command_success()
  let((result presets)
    result = GLTi_addCommandCmd(GLT_tb_cmdSaveDir list() list(list('name "tbCmd") list('content "println(1)") list('reminderEnabled t))
      list(list('validateFileExistence nil) list('action nil)))
    TB_assert(car(result) "command success=t")
    presets = caddr(result)
    TB_assert(eq(length(presets) 1) "one preset added")
    TB_assert(eq(nth(2 car(presets)) 'cmd) "type=cmd")
  )
  TB_report("GLTi_addCommandCmd(success)")
)

;; ===================================================================
;; GLTi_addCommandCmd: overwrite (§4.4 4b)
;; ===================================================================

procedure(TB_test_command_overwrite_menuEnabled()
  ; 先加一个 menuEnabled=nil 的，再 overwrite → menuEnabled 保留 nil
  let((result presets p)
    GLTi_addCommandCmd(GLT_tb_cmdSaveDir list() list(list('name "cmdOw") list('content "println(1)") list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action nil)))
    ; 手动调 presetReplace-like 来设 menuEnabled=nil? 不，直接调 real function overwrite
    ; 构造 preset list 时 menuEnabled 默认 t，先改掉:
    presets = list(list("cmdOw" strcat(GLT_tb_cmdSaveDir "/cmdOw.il") 'cmd nil nil 3 "old"))
    result = GLTi_addCommandCmd(GLT_tb_cmdSaveDir presets
      list(list('name "cmdOw") list('content "println(2)") list('reminderEnabled t))
      list(list('validateFileExistence nil) list('action 'overwrite)))
    TB_assert(car(result) "overwrite success=t")
    presets = caddr(result)
    p = car(presets)
    TB_assert(eq(length(presets) 1) "still 1 entry")
    TB_assert(GLTi_strEqual(nth(0 p) "cmdOw") "name unchanged")
    TB_assert(not(nth(3 p)) "menuEnabled stays nil")
    TB_assert(eq(nth(5 p) 0) "count reset")
    TB_assert(nth(4 p) "reminderEnabled updated")
  )
  TB_report("GLTi_addCommandCmd(overwrite_menuEnabled)")
)

procedure(TB_test_command_overwrite_order()
  ; [A, B, C] → overwrite B → 顺序保持 [A, B2, C]
  let((result presets)
    result = GLTi_addCommandCmd(GLT_tb_cmdSaveDir list(
      list("cmdA" strcat(GLT_tb_cmdSaveDir "/cmdA.il") 'cmd t nil 1 "")
      list("cmdB" strcat(GLT_tb_cmdSaveDir "/cmdB.il") 'cmd t nil 2 "")
      list("cmdC" strcat(GLT_tb_cmdSaveDir "/cmdC.il") 'cmd nil nil 0 ""))
      list(list('name "cmdB") list('content "println(2)") list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action 'overwrite)))
    TB_assert(car(result) "success=t")
    presets = caddr(result)
    TB_assert(eq(length(presets) 3) "3 entries")
    TB_assert(GLTi_strEqual(nth(0 car(presets)) "cmdA") "A stays first")
    TB_assert(GLTi_strEqual(nth(0 cadr(presets)) "cmdB") "B stays second")
    TB_assert(GLTi_strEqual(nth(0 caddr(presets)) "cmdC") "C stays third")
  )
  TB_report("GLTi_addCommandCmd(overwrite_order)")
)

procedure(TB_test_command_overwrite_bothConflict()
  ; 同名同路径 overlay → bothConflict，overwrite 应原地替换
  let((result presets cmdPath)
    cmdPath = strcat(GLT_tb_cmdSaveDir "/bothOw.il")
    result = GLTi_addCommandCmd(GLT_tb_cmdSaveDir list(
      list("bothOw" cmdPath 'cmd t nil 5 "old"))
      list(list('name "bothOw") list('content "println(3)") list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action 'overwrite)))
    TB_assert(car(result) "bothConflict+overwrite success=t")
    presets = caddr(result)
    TB_assert(eq(length(presets) 1) "still 1 entry")
    TB_assert(eq(nth(5 car(presets)) 0) "count reset")
  )
  TB_report("GLTi_addCommandCmd(overwrite_bothConflict)")
)

procedure(TB_test_command_overwrite_noAction()
  let((result)
    result = GLTi_addCommandCmd(GLT_tb_cmdSaveDir list(list("cmdNo" strcat(GLT_tb_cmdSaveDir "/cmdNo.il") 'cmd t nil 0 ""))
      list(list('name "cmdNo") list('content "println(1)") list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action nil)))
    TB_assert(not(car(result)) "no action -> success=nil")
  )
  TB_report("GLTi_addCommandCmd(overwrite_noAction)")
)

procedure(TB_test_command_writeFail()
  ; 写到不存在的目录 → 写物理文件失败
  let((result)
    result = GLTi_addCommandCmd("/__tb_nosuch_dir__/" list() list(list('name "test") list('content "x") list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action nil)))
    TB_assert(not(car(result)) "write fail -> success=nil")
  )
  TB_report("GLTi_addCommandCmd(writeFail)")
)

;; ===================================================================
;; GLTi_executeExpr
;; ===================================================================

procedure(TB_test_executeExpr_success()
  let((result)
    result = GLTi_executeExpr("3")
    TB_assert(car(result) "success=t")
    TB_assert(GLTi_strEqual(cadr(result) "Execution completed, check CIW for result") "hint correct")
  )
  TB_report("GLTi_executeExpr(success)")
)

procedure(TB_test_executeExpr_fail()
  let((result)
    result = GLTi_executeExpr("<<<bad>>>")
    TB_assert(not(car(result)) "fail -> success=nil")
    TB_assert(GLTi_strEqual(cadr(result) "Execution failed, check CIW for details") "hint correct")
    TB_assert(caddr(result) "caddr has error detail")
  )
  TB_report("GLTi_executeExpr(fail)")
)

;; ===================================================================
;; GLTi_executeFile
;; ===================================================================

procedure(TB_test_executeFile_allSuccess()
  let((result hint resultList r logResult logContent)
    when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
    GLTv_logLineCount = nil
    result = GLTi_executeFile(GLT_tb_existingFile)
    TB_assert(car(result) "all success=t")
    hint = cadr(result)
    TB_assert(GLTi_strEqual(hint "1 succeeded, 0 failed") "hint no CIW suffix")
    resultList = caddr(result)
    TB_assert(eq(length(resultList) 1) "one result entry")
    r = car(resultList)
    TB_assert(cadr(r) "entry marked success")
    TB_assert(GLTi_strEqual(car(r) GLT_tb_existingFile) "path correct")
    TB_assert(caddr(r) "reason = t")
    ; B5 日志
    logResult = GLTi_readFileContent(GLT_tb_cmd_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "Executed:") "log: Executed")
    TB_assert(not(index(logContent "Execute failed:")) "log: no Execute failed")
    when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
    GLTv_logLineCount = nil
  )
  TB_report("GLTi_executeFile(allSuccess)")
)

procedure(TB_test_executeFile_partialFail()
  let((result hint resultList ok bad logResult logContent)
    when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
    GLTv_logLineCount = nil
    result = GLTi_executeFile(strcat(GLT_tb_existingFile "\n" GLT_tb_missingFile))
    TB_assert(car(result) "partial -> success=t")
    hint = cadr(result)
    TB_assert(neq(index(hint "check CIW") nil) "hint has CIW suffix")
    resultList = caddr(result)
    TB_assert(eq(length(resultList) 2) "two result entries")
    ok = nth(0 resultList)
    bad = nth(1 resultList)
    TB_assert(cadr(ok) "first entry success")
    TB_assert(eq(caddr(ok) t) "caddr(ok) = t")
    TB_assert(not(cadr(bad)) "second entry failure")
    TB_assert(caddr(bad) "caddr(bad) non-nil")
    TB_assert(stringp(caddr(bad)) "caddr(bad) is string")
    TB_assert(neq(caddr(bad) "") "caddr(bad) not empty")
    ; B5 + B6 日志 + 交叉检查
    logResult = GLTi_readFileContent(GLT_tb_cmd_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "Executed:") "log: B5 Executed")
    TB_assert(index(logContent "Execute failed:") "log: B6 Execute failed")
    TB_assert(not(index(logContent "Loaded:")) "log: no Loaded cross-talk")
    TB_assert(not(index(logContent "Skipping:")) "log: no Skipping cross-talk")
    when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
    GLTv_logLineCount = nil
  )
  TB_report("GLTi_executeFile(partialFail)")
)

procedure(TB_test_executeFile_allFail()
  let((result hint resultList r logResult logContent)
    when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
    GLTv_logLineCount = nil
    result = GLTi_executeFile(GLT_tb_missingFile)
    TB_assert(not(car(result)) "all fail -> success=nil")
    hint = cadr(result)
    TB_assert(neq(index(hint "check CIW") nil) "hint has CIW suffix")
    resultList = caddr(result)
    TB_assert(eq(length(resultList) 1) "one result entry")
    r = car(resultList)
    TB_assert(not(cadr(r)) "entry marked failure")
    TB_assert(GLTi_strEqual(car(r) GLT_tb_missingFile) "path correct")
    TB_assert(caddr(r) "caddr(r) non-nil")
    TB_assert(stringp(caddr(r)) "caddr(r) is string")
    TB_assert(neq(caddr(r) "") "caddr(r) not empty")
    ; B6 日志
    logResult = GLTi_readFileContent(GLT_tb_cmd_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "Execute failed:") "log: Execute failed")
    TB_assert(not(index(logContent "Executed:")) "log: no Executed")
    when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
    GLTv_logLineCount = nil
  )
  TB_report("GLTi_executeFile(allFail)")
)

procedure(TB_test_executeFile_syntaxError()
  let((result resultList r logResult logContent)
    when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
    GLTv_logLineCount = nil
    result = GLTi_executeFile(GLT_tb_badSyntaxFile)
    TB_assert(not(car(result)) "syntax error -> success=nil")
    resultList = caddr(result)
    TB_assert(eq(length(resultList) 1) "one result entry")
    r = car(resultList)
    TB_assert(not(cadr(r)) "entry marked failure")
    TB_assert(caddr(r) "caddr(r) non-nil")
    TB_assert(stringp(caddr(r)) "caddr(r) is string")
    TB_assert(neq(caddr(r) "") "caddr(r) not empty")
    ; 日志验证
    logResult = GLTi_readFileContent(GLT_tb_cmd_logPath)
    logContent = caddr(logResult)
    TB_assert(index(logContent "Execute failed:") "log: Execute failed")
    when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
    GLTv_logLineCount = nil
  )
  TB_report("GLTi_executeFile(syntaxError)")
)

procedure(TB_test_presetReplace_emptyList()
  let((r)
    r = GLTi_presetReplace(list() 0 "X" list("X" "/x.il" 'file t nil 0 ""))
    TB_assert(eq(r nil) "empty list -> nil")
  )
  TB_report("GLTi_presetReplace(emptyList)")
)

;; ===================================================================
;; GLTi_generateUniqueName: _N chain
;; ===================================================================

procedure(TB_test_generateUniqueName_chain()
  let((presets result)
    presets = list(list("N" "/a.il" 'file t nil 0 "") list("N_1" "/b.il" 'file t nil 0 "") list("N_2" "/c.il" 'file t nil 0 ""))
    result = GLTi_addSingleFileCmd_generateUniqueName(presets "N" "/d.il")
    TB_assert(GLTi_strEqual(result "N_3") "N,N_1,N_2 occupied -> N_3")
  )
  TB_report("GLTi_generateUniqueName(chain)")
)

;; ===================================================================
;; GLTi_addMultiFileCmd: zero-succeeded spec#2/#6
;; ===================================================================

procedure(TB_test_multiFile_allFailWithConflict()
  let((result info)
    GLTi_addSingleFileCmd(list() list(list('name "AFWC") list('content GLT_tb_existingFile) list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action nil)))
    result = GLTi_addMultiFileCmd(list(list("AFWC" GLT_tb_existingFile 'file t nil 0 ""))
      list(list('name "") list('content strcat(GLT_tb_missingFile "\n" GLT_tb_missingFile2 "\n" GLT_tb_existingFile)) list('reminderEnabled nil))
      list(list('validateFileExistence t) list('action nil)))
    TB_assert(not(car(result)) "all fail + conflict -> success=nil")
    info = cadr(result)
    TB_assert(eq(GLTi_assocGet('popupType info) 'yes) "popupType=yes")
  )
  TB_report("GLTi_addMultiFileCmd(allFailWithConflict)")
)

procedure(TB_test_multiFile_conflictOnly_allFail_popupInfo()
  let((result info)
    GLTi_addSingleFileCmd(list() list(list('name "COAF2") list('content GLT_tb_existingFile) list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action nil)))
    result = GLTi_addMultiFileCmd(list(list("COAF2" GLT_tb_existingFile 'file t nil 0 ""))
      list(list('name "") list('content GLT_tb_existingFile) list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action nil)))
    TB_assert(not(car(result)) "all conflict -> success=nil")
    info = cadr(result)
    TB_assert(eq(GLTi_assocGet('popupType info) 'info) "popupType=info")
  )
  TB_report("GLTi_addMultiFileCmd(conflictOnly_allFail)")
)

;; ===================================================================
;; GLTi_addCommandCmd: 相对路径 cmdSavePath="./" → 写入 config 目录
;; ===================================================================

procedure(TB_test_command_relPath()
  let((result presets presetPath)
    GLTv_bootstrap = list(
      list('configFilePath strcat(GLT_tb_tempDir "/tb_cfg_test.cfg"))
    )
    result = GLTi_addCommandCmd("./" list()
      list(list('name "relCmd") list('content "println(99)") list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action nil)))
    TB_assert(car(result) "rel cmdSuccess success=t")
    presets = caddr(result)
    TB_assert(eq(length(presets) 1) "rel one preset added")
    ; 用 preset 返回的路径验证，避免手动拼路径对不齐
    presetPath = nth(1 car(presets))
    unless(caddr(GLTi_fileExists(presetPath))
      printf("DEBUG relPath FAIL: GLTv_bootstrap=%L\n" GLTv_bootstrap)
      printf("DEBUG relPath FAIL: presetPath=%s\n" presetPath)
      printf("DEBUG relPath FAIL: GLTi_fileExists result=%L\n" GLTi_fileExists(presetPath))
      printf("DEBUG relPath FAIL: GLT_tb_tempDir=%s\n" GLT_tb_tempDir)
      printf("DEBUG relPath FAIL: GLT_tb_envRoot=%s\n" GLT_tb_envRoot)
    )
    TB_assert(caddr(GLTi_fileExists(presetPath)) "rel file written to config dir")
    when(isFile(presetPath) deleteFile(presetPath))
  )
  TB_report("GLTi_addCommandCmd(relPath)")
)

;; ===================================================================
;; GLTi_executeFile: 相对路径 load
;; ===================================================================

procedure(TB_test_executeFile_relPath()
  let((result absPath)
    GLTv_bootstrap = list(
      list('configFilePath strcat(GLT_tb_tempDir "/tb_cfg_test.cfg"))
    )
    when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
    GLTv_logLineCount = nil
    ; existing.il 位于 temp/，相对路径 ./existing.il 经转换后指向 temp/existing.il
    result = GLTi_executeFile("./existing.il")
    TB_assert(car(result) "rel execute success=t")
    TB_assert(eq(length(caddr(result)) 1) "rel one result")
    TB_assert(cadr(car(caddr(result))) "rel entry success")
    when(isFile(GLT_tb_cmd_logPath) deleteFile(GLT_tb_cmd_logPath))
    GLTv_logLineCount = nil
  )
  TB_report("GLTi_executeFile(relPath)")
)

;; ===================================================================
;; GLTi_addCommandCmd: pathConflict edge
;; ===================================================================

procedure(TB_test_command_pathConflict_noAction()
  let((result)
    result = GLTi_addCommandCmd(GLT_tb_cmdSaveDir list(list("OtherName" GLT_tb_existingFile 'file t nil 0 ""))
      list(list('name "PCNE") list('content "x") list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action nil)))
    TB_assert(car(result) "no conflict -> success")
  )
  TB_report("GLTi_addCommandCmd(pathConflict_noAction)")
)

;; ===================================================================
;; GLTi_addSingleFileCmd: empty name + file not found (spec#1 空名变体)
;; ===================================================================

procedure(TB_test_singleFile_emptyName_missing()
  let((result info)
    result = GLTi_addSingleFileCmd(list() list(list('name "") list('content GLT_tb_missingFile) list('reminderEnabled nil))
      list(list('validateFileExistence t) list('action nil)))
    TB_assert(not(car(result)) "emptyName+missing -> success=nil")
    info = cadr(result)
    TB_assert(eq(GLTi_assocGet('popupType info) 'yes) "popupType=yes")
    TB_assert(GLTi_strEqual(GLTi_assocGet('hint info) "File does not exist") "hint correct")
  )
  TB_report("GLTi_addSingleFileCmd(emptyName_missing)")
)

;; ===================================================================
;; GLTi_addSingleFileCmd: empty name + pathConflict + rename (spec#7 retry)
;; ===================================================================

procedure(TB_test_singleFile_emptyName_rename()
  let((result presets p)
    GLTi_addSingleFileCmd(list() list(list('name "OrigName") list('content GLT_tb_existingFile) list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action nil)))
    result = GLTi_addSingleFileCmd(list(list("OrigName" GLT_tb_existingFile 'file t nil 3 "old"))
      list(list('name "") list('content GLT_tb_existingFile) list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action 'rename)))
    TB_assert(car(result) "rename success=t")
    presets = caddr(result)
    TB_assert(eq(length(presets) 1) "still 1 entry")
    p = car(presets)
    TB_assert(GLTi_strEqual(nth(1 p) GLT_tb_existingFile) "path unchanged")
    TB_assert(not(GLTi_strEqual(nth(0 p) "OrigName")) "name changed from OrigName")
    TB_assert(eq(nth(5 p) 0) "count reset")
  )
  TB_report("GLTi_addSingleFileCmd(emptyName_rename)")
)

;; ===================================================================
;; GLTi_addMultiFileCmd: all fileNotFound, no existing presets (spec#4)
;; ===================================================================

procedure(TB_test_multiFile_allFileNotFound()
  let((result info remaining)
    result = GLTi_addMultiFileCmd(list() list(list('name "") list('content strcat(GLT_tb_missingFile "\n" GLT_tb_missingFile2)) list('reminderEnabled nil))
      list(list('validateFileExistence t) list('action nil)))
    TB_assert(not(car(result)) "all fileNotFound -> success=nil")
    info = cadr(result)
    TB_assert(eq(GLTi_assocGet('popupType info) 'yes) "popupType=yes")
    remaining = GLTi_assocGet('remaining info)
    TB_assert(eq(length(GLTi_assocGet('fileNotFound remaining)) 2) "2 fileNotFound")
    TB_assert(eq(GLTi_assocGet('nameConflict remaining) nil) "no nameConflict")
    TB_assert(eq(GLTi_assocGet('pathConflict remaining) nil) "no pathConflict")
  )
  TB_report("GLTi_addMultiFileCmd(allFileNotFound)")
)

;; ===================================================================
;; GLTi_addMultiFileCmd: retry with '(nil nil) + mixed remaining
;; ===================================================================

procedure(TB_test_multiFile_retryMixed()
  let((basePresets result presets info remaining)
    basePresets = list(list("Base" GLT_tb_existingFile 'file nil nil 0 ""))
    result = GLTi_addMultiFileCmd(basePresets list(list('name "")
      list('content strcat(GLT_tb_missingFile "\n" GLT_tb_missingFile2 "\n" GLT_tb_existingFile))
      list('reminderEnabled nil))
      list(list('validateFileExistence nil) list('action nil)))
    TB_assert(car(result) "retry -> success=t")
    presets = caddr(result)
    TB_assert(eq(length(presets) 3) "3 presets: 1 base + 2 new")
    info = cadr(result)
    remaining = GLTi_assocGet('remaining info)
    TB_assert(neq(GLTi_assocGet('pathConflict remaining) nil) "pathConflict exists")
    TB_assert(eq(GLTi_assocGet('fileNotFound remaining) nil) "no fileNotFound (existence skipped)")
  )
  TB_report("GLTi_addMultiFileCmd(retryMixed)")
)

TB_run_b_cmd()
