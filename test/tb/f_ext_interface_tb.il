;; ===================================================================
;; f_ext_interface_tb.il — 菜单扩展 API 与调试接口测试
;; ===================================================================

GLT_tb_envRoot = "/share/jtliu/GLT_env"

unless(boundp('TB_reset)
  loadi(strcat(GLT_tb_envRoot "/tb/tb_util.il"))
)
unless(boundp('GLTi_strEqual)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_string.il"))
)
unless(boundp('GLTi_assocGet)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_list_assoc.il"))
)
loadi(strcat(GLT_tb_envRoot "/src/frontend/f_globals.il"))
unless(boundp('GLT_debugOn)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_ext_interface.il"))
)
unless(boundp('GLTi_pathNormalizeDir)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_path.il"))
)
unless(boundp('GLTi_writeLog)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_log.il"))
)
unless(boundp('GLTi_readFileContent)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_file_io.il"))
)
unless(boundp('GLTi_loadConfig)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_persistence.il"))
)
unless(boundp('GLTf_menuBuildNode)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_menu.il"))
)
unless(boundp('GLTf_invalidateLitePluginFormsInTree)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_lite_plugin.il"))
)

GLT_tb_logPath = strcat(GLT_tb_envRoot "/temp/tb_ext_log.txt")
TB_cb_marker_value = nil

procedure(TB_cb_marker(val)
  TB_cb_marker_value = val
)

procedure(TB_cb_marker_sym()
  TB_cb_marker_value = 'sym_ok
)

;; P-004 回归：菜单注册/注销只更新注册表，不应自动调用 GLTf_rebuildMenu
TB_ext_rebuildMenu_called = nil
TB_ext_rebuildMenu_callCount = 0
procedure(GLTf_rebuildMenu()
  TB_ext_rebuildMenu_called = t
  TB_ext_rebuildMenu_callCount = TB_ext_rebuildMenu_callCount + 1
  t
)

;; ===================================================================
;; 内部原子函数测试
;; ===================================================================

procedure(TB_test_sanitizeName()
  printf("--- TB_test_sanitizeName ---\n")
  TB_reset()
  ; 正常输入不变
  TB_assert(GLTi_strEqual(GLTf_sanitizeName("Settings") "Settings") "plain ASCII → unchanged")
  TB_assert(GLTi_strEqual(GLTf_sanitizeName("Run_Tool") "Run_Tool") "underscore kept")
  TB_assert(GLTi_strEqual(GLTf_sanitizeName("test123") "test123") "digits kept")
  ; 空格 → _
  TB_assert(GLTi_strEqual(GLTf_sanitizeName("My Tool") "My_Tool") "space → _")
  ; 特殊字符 → _
  TB_assert(GLTi_strEqual(GLTf_sanitizeName("Import/Export") "Import_Export") "/ → _")
  TB_assert(GLTi_strEqual(GLTf_sanitizeName("A@B#C") "A_B_C") "@# → _")
  TB_assert(GLTi_strEqual(GLTf_sanitizeName("A&B") "A_B") "& → _")
  TB_assert(GLTi_strEqual(GLTf_sanitizeName("a.b-c") "a_b_c") ".- → _")
  ; 纯非法字符 → 全 _
  TB_assert(GLTi_strEqual(GLTf_sanitizeName("!!!") "___") "all special → ___")
  ; 空和 nil
  TB_assert(GLTi_strEqual(GLTf_sanitizeName("") "") "empty → empty")
  TB_assert(GLTi_strEqual(GLTf_sanitizeName(nil) "") "nil → empty")
  TB_report("GLTf_sanitizeName")
)

procedure(TB_test_generateId()
  printf("--- TB_test_generateId ---\n")
  TB_reset()
  ; 根层级
  TB_assert(GLTi_strEqual(GLTf_generateId(nil "Settings") "GLT_Menu_ext_Settings")
    "root + Settings = GLT_Menu_ext_Settings")
  ; 一级路径
  TB_assert(GLTi_strEqual(GLTf_generateId(list("Tools") "Run") "GLT_Menu_ext_Tools_Run")
    "/Tools/ + Run = GLT_Menu_ext_Tools_Run")
  ; 二级路径
  TB_assert(GLTi_strEqual(GLTf_generateId(list("Tools" "Import") "GDSII") "GLT_Menu_ext_Tools_Import_GDSII")
    "/Tools/Import/ + GDSII")
  ; 空 label（分隔线）
  TB_assert(GLTi_strEqual(GLTf_generateId(list("Group") "") "GLT_Menu_ext_Group_")
    "empty label → trailing underscore")
  ; ★ 清洗：空格
  TB_assert(GLTi_strEqual(GLTf_generateId(nil "My Tool") "GLT_Menu_ext_My_Tool")
    "label with space → id sanitized")
  ; ★ 清洗：特殊字符
  TB_assert(GLTi_strEqual(GLTf_generateId(nil "Import/Export") "GLT_Menu_ext_Import_Export")
    "label with / → id sanitized")
  ; ★ 清洗：路径段含空格
  TB_assert(GLTi_strEqual(GLTf_generateId(list("My Tools" "Deep Import") "Run Now") "GLT_Menu_ext_My_Tools_Deep_Import_Run_Now")
    "spaces in segments + label → all sanitized")
  ; nil label
  TB_assert(GLTi_strEqual(GLTf_generateId(nil nil) "GLT_Menu_ext_") "nil label → bare prefix")
  TB_assert(GLTi_strEqual(GLTf_generateId(list("A") nil) "GLT_Menu_ext_A_") "segments + nil label")
  TB_report("GLTf_generateId")
)

procedure(TB_test_parseParentPath()
  printf("--- TB_test_parseParentPath ---\n")
  TB_reset()
  ; 根层级情况
  TB_assert(eq(GLTf_parseParentPath(nil) nil) "nil → root")
  TB_assert(eq(GLTf_parseParentPath("") nil) "empty → root")
  TB_assert(eq(GLTf_parseParentPath("/") nil) "/ → root")
  ; 正常路径
  let((r)
    r = GLTf_parseParentPath("/Tools/")
    TB_assert(eq(length(r) 1) "/Tools/ → 1 segment")
    TB_assert(GLTi_strEqual(car(r) "Tools") "segment = Tools"))
  let((r)
    r = GLTf_parseParentPath("/Tools/Import/")
    TB_assert(eq(length(r) 2) "/Tools/Import/ → 2 segments")
    TB_assert(GLTi_strEqual(car(r) "Tools") "seg[0] = Tools")
    TB_assert(GLTi_strEqual(cadr(r) "Import") "seg[1] = Import"))
  let((r)
    r = GLTf_parseParentPath("/Tools/Import/GDSII/")
    TB_assert(eq(length(r) 3) "3-level path → 3"))
  ; r8 自动归一化
  TB_assert(equal(GLTf_parseParentPath("Tools") list("Tools")) "no leading / normalized")
  TB_assert(equal(GLTf_parseParentPath("/Tools") list("Tools")) "no trailing / normalized")
  TB_assert(equal(GLTf_parseParentPath("Tools/Import/") list("Tools" "Import")) "missing leading / normalized")
  TB_assert(equal(GLTf_parseParentPath("/Tools/Import") list("Tools" "Import")) "missing final / normalized")
  TB_assert(equal(GLTf_parseParentPath(" /Tools/Import/ ") list("Tools" "Import")) "outer whitespace trimmed")
  ; 非法空段 / 纯空白段
  TB_assert(eq(GLTf_parseParentPath("//") 'error) "// → error")
  TB_assert(eq(GLTf_parseParentPath("/Tools//Import/") 'error) "empty segment → error")
  TB_assert(eq(GLTf_parseParentPath("/Tools/ /Import/") 'error) "blank segment → error")
  TB_report("GLTf_parseParentPath")
)

procedure(TB_test_findNodeAtLevel()
  printf("--- TB_test_findNodeAtLevel ---\n")
  TB_reset()
  let((nodes found)
    nodes = list(
      GLTf_menuBuildNode("a" "Alpha" 'item 'cb nil)
      GLTf_menuBuildNode("b" "Beta" 'item 'cb nil)
      GLTf_menuBuildNode("c" "Gamma" 'submenu nil nil))
    found = GLTf_findNodeAtLevel(nodes "Beta")
    TB_assert(neq(found nil) "found Beta")
    TB_assert(GLTi_strEqual(GLTi_assocGet('id found) "b") "id = b")
    found = GLTf_findNodeAtLevel(nodes "Delta")
    TB_assert(eq(found nil) "Delta not found")
    found = GLTf_findNodeAtLevel(nil "anything")
    TB_assert(eq(found nil) "empty list → nil")
  )
  TB_report("GLTf_findNodeAtLevel")
)

procedure(TB_test_findNodeByPath()
  printf("--- TB_test_findNodeByPath ---\n")
  TB_reset()
  let((nodes found)
    nodes = list(
      GLTf_menuBuildNode("tools" "Tools" 'submenu nil list(
          GLTf_menuBuildNode("import" "Import" 'submenu nil list(
              GLTf_menuBuildNode("gds" "GDSII" 'item 'cb nil))))))
    found = GLTf_findNodeByPath(nodes list("Tools"))
    TB_assert(neq(found nil) "found Tools")
    TB_assert(GLTi_strEqual(GLTi_assocGet('id found) "tools") "Tools id = tools")
    found = GLTf_findNodeByPath(nodes list("Tools" "Import"))
    TB_assert(neq(found nil) "found Import (2 levels)")
    TB_assert(GLTi_strEqual(GLTi_assocGet('id found) "import") "Import id = import")
    ; 不存在的路径
    found = GLTf_findNodeByPath(nodes list("Tools" "Nonexistent"))
    TB_assert(eq(found nil) "non-existent → nil")
    found = GLTf_findNodeByPath(nodes list("Nonexistent"))
    TB_assert(eq(found nil) "bad root seg → nil")
    found = GLTf_findNodeByPath(nodes list("Tools" "Import" "GDSII" "TooDeep"))
    TB_assert(eq(found nil) "too deep → nil")
  )
  TB_report("GLTf_findNodeByPath")
)

procedure(TB_test_resolveIdConflict()
  printf("--- TB_test_resolveIdConflict ---\n")
  TB_reset()

  ;; === 分支 A2: parent=nil（reload 检测关闭，行为同旧版）===
  let((nodes id)
    nodes = list(
      GLTf_menuBuildNode("GLT_Menu_ext_Test" "Test" 'item 'cb nil))
    ; A2-1: 无冲突 → 返回原始 id
    id = GLTf_resolveIdConflict(nodes "GLT_Menu_ext_Other" nil nil)
    TB_assert(GLTi_strEqual(id "GLT_Menu_ext_Other") "parent=nil: no conflict → unchanged")
    ; A2-2: 有冲突 → _2
    id = GLTf_resolveIdConflict(nodes "GLT_Menu_ext_Test" nil nil)
    TB_assert(GLTi_strEqual(id "GLT_Menu_ext_Test_2") "parent=nil: conflict → _2")
    ; A2-3: 多重冲突 → _3
    nodes = append1(nodes
      GLTf_menuBuildNode("GLT_Menu_ext_Test_2" "Test2" 'item 'cb nil))
    id = GLTf_resolveIdConflict(nodes "GLT_Menu_ext_Test" nil nil)
    TB_assert(GLTi_strEqual(id "GLT_Menu_ext_Test_3") "parent=nil: double conflict → _3")
  )
  ; A2-4: 深层冲突 → _2
  let((nodes id)
    nodes = list(
      GLTf_menuBuildNode("group" "Group" 'submenu nil list(
          GLTf_menuBuildNode("GLT_Menu_ext_Group_Deep" "Deep" 'item 'cb nil))))
    id = GLTf_resolveIdConflict(nodes "GLT_Menu_ext_Group_Deep" nil nil)
    TB_assert(GLTi_strEqual(id "GLT_Menu_ext_Group_Deep_2") "parent=nil: deep tree conflict → _2")
  )

  ;; === 分支 D2a: 根层级 reload（parent="/"）===
  let((nodes id)
    nodes = list(
      GLTf_menuBuildNode("GLT_Menu_ext_MyTool" "MyTool" 'item 'cb nil))
    ; 目标位置同 label 同 id → reload（返回原始 id，不漂移）
    id = GLTf_resolveIdConflict(nodes "GLT_Menu_ext_MyTool" "/" "MyTool")
    TB_assert(GLTi_strEqual(id "GLT_Menu_ext_MyTool") "root: same label+id → reload (no suffix)")
  )

  ;; === 分支 D2b: 根层级真冲突（同 parent、不同 label）===
  let((nodes id)
    nodes = list(
      GLTf_menuBuildNode("GLT_Menu_ext_Alpha" "Alpha" 'item 'cb nil))
    ; 目标位置 label="Beta" ≠ "Alpha"，不匹配 → 真冲突 → _2
    id = GLTf_resolveIdConflict(nodes "GLT_Menu_ext_Alpha" "/" "Beta")
    TB_assert(GLTi_strEqual(id "GLT_Menu_ext_Alpha_2") "root: diff label → true conflict _2")
  )

  ;; === 分支 D1a: 嵌套 reload（parent="/Group/"）===
  let((nodes id)
    nodes = list(
      GLTf_menuBuildNode("group" "Group" 'submenu nil list(
          GLTf_menuBuildNode("GLT_Menu_ext_Group_Child" "Child" 'item 'cb nil))))
    ; 目标位置同 label 同 id → reload
    id = GLTf_resolveIdConflict(nodes "GLT_Menu_ext_Group_Child" "/Group/" "Child")
    TB_assert(GLTi_strEqual(id "GLT_Menu_ext_Group_Child") "nested: same label+id → reload (no suffix)")
  )

  ;; === 分支 D1b: 嵌套真冲突（parent 存在、不同 label）===
  let((nodes id)
    nodes = list(
      GLTf_menuBuildNode("group" "Group" 'submenu nil list(
          GLTf_menuBuildNode("GLT_Menu_ext_Group_Item" "Item" 'item 'cb nil))))
    ; 目标位置 label="Other" ≠ "Item" → 真冲突 → _2
    id = GLTf_resolveIdConflict(nodes "GLT_Menu_ext_Group_Item" "/Group/" "Other")
    TB_assert(GLTi_strEqual(id "GLT_Menu_ext_Group_Item_2") "nested: diff label → true conflict _2")
  )

  ;; === 分支 C2: 嵌套路径不存在、但有 id 冲突 ===
  let((nodes id)
    nodes = list(
      GLTf_menuBuildNode("GLT_Menu_ext_Remote" "Remote" 'item 'cb nil))
    ; "/NoExist/" 路径不存在 → findNodeByPath → nil → 跳过 reload 检测 → _2
    id = GLTf_resolveIdConflict(nodes "GLT_Menu_ext_Remote" "/NoExist/" "Remote")
    TB_assert(GLTi_strEqual(id "GLT_Menu_ext_Remote_2") "nested: path missing → true conflict _2")
  )

  TB_report("GLTf_resolveIdConflict")
)

procedure(TB_test_findNodeById()
  printf("--- TB_test_findNodeById ---\n")
  TB_reset()
  let((nodes node)
    nodes = list(
      GLTf_menuBuildNode("A" "Alpha" 'item 'cb nil)
      GLTf_menuBuildNode("B" "Beta" 'submenu nil list(
          GLTf_menuBuildNode("B1" "Beta-1" 'item 'cb nil))))
    TB_assert(neq(GLTf_findNodeById(nodes "A") nil) "found at root")
    TB_assert(neq(GLTf_findNodeById(nodes "B1") nil) "found in deep children")
    TB_assert(eq(GLTf_findNodeById(nodes "noexist") nil) "not found")
    TB_assert(eq(GLTf_findNodeById(nil "anything") nil) "empty tree → nil")
    TB_assert(eq(GLTf_findNodeById(nodes nil) nil) "nil id → nil")
  )
  TB_report("GLTf_findNodeById")
)

procedure(TB_test_removeNodeByLabel()
  printf("--- TB_test_removeNodeByLabel ---\n")
  TB_reset()
  let((nodes r)
    nodes = list(
      GLTf_menuBuildNode("a" "Alpha" 'item 'cb nil)
      GLTf_menuBuildNode("b" "Beta" 'item 'cb nil)
      GLTf_menuBuildNode("c" "Gamma" 'item 'cb nil))
    r = GLTf_removeNodeByLabel(nodes "Beta")
    TB_assert(eq(length(r) 2) "remove mid → 2 remain")
    TB_assert(GLTi_strEqual(GLTi_assocGet('id car(r)) "a") "Alpha kept")
    TB_assert(GLTi_strEqual(GLTi_assocGet('id cadr(r)) "c") "Gamma kept")
    r = GLTf_removeNodeByLabel(nodes "Delta")
    TB_assert(eq(length(r) 3) "no match → all kept")
    r = GLTf_removeNodeByLabel(list(car(nodes)) "Alpha")
    TB_assert(eq(length(r) 0) "only element removed → empty")
  )
  TB_report("GLTf_removeNodeByLabel")
)

procedure(TB_test_replaceNodeChildren()
  printf("--- TB_test_replaceNodeChildren ---\n")
  TB_reset()
  let((nodes newKids result)
    nodes = list(
      GLTf_menuBuildNode("a" "Alpha" 'item 'cbA nil)
      GLTf_menuBuildNode("b" "Beta" 'submenu nil list(GLTf_menuBuildNode("b1" "B1" 'item 'cbB nil)))
      GLTf_menuBuildNode("c" "Gamma" 'item 'cbC nil))
    newKids = list(GLTf_menuBuildNode("new" "NewKid" 'item 'cbNew nil))
    result = GLTf_replaceNodeChildren(nodes "Beta" newKids)
    TB_assert(eq(length(result) 3) "3 nodes remain")
    ; Beta replaced with new children
    let((beta) beta = cadr(result)
      TB_assert(GLTi_strEqual(GLTi_assocGet('label beta) "Beta") "label preserved")
      TB_assert(eq(GLTi_assocGet('type beta) 'submenu) "type preserved")
      TB_assert(eq(GLTi_assocGet('callback beta) nil) "callback preserved")
      TB_assert(eq(length(GLTi_assocGet('children beta)) 1) "children replaced")
      TB_assert(GLTi_strEqual(GLTi_assocGet('label car(GLTi_assocGet('children beta))) "NewKid") "new child"))
    ; Alpha untouched
    TB_assert(GLTi_strEqual(GLTi_assocGet('label car(result)) "Alpha") "Alpha untouched")
    ; Gamma untouched
    ; Label not found → original list unchanged
    let((r2) r2 = GLTf_replaceNodeChildren(nodes "NoExist" nil)
      TB_assert(eq(length(r2) 3) "no match → all kept"))
  )
  TB_report("GLTf_replaceNodeChildren")
)

procedure(TB_test_ensurePathExists_direct()
  printf("--- TB_test_ensurePathExists_direct ---\n")
  TB_reset()
  ; 1. Root-level insert (segments=nil)
  let((r newNode)
    newNode = GLTf_menuBuildNode("test" "Test" 'item 'cb nil)
    r = GLTf_ensurePathExists(nil nil newNode)
    TB_assert(eq(cadr(r) t) "root insert → success")
    TB_assert(eq(length(car(r)) 1) "1 item")
    TB_assert(GLTi_strEqual(GLTi_assocGet('label car(car(r))) "Test") "label correct"))
  ; 2. Two-level path auto-create
  let((r newNode items aNode)
    newNode = GLTf_menuBuildNode("leaf" "Leaf" 'item 'cb nil)
    r = GLTf_ensurePathExists(nil list("A" "B") newNode)
    TB_assert(eq(cadr(r) t) "2-level create → success")
    items = car(r)
    TB_assert(eq(length(items) 1) "A created at root")
    aNode = car(items)
    TB_assert(eq(GLTi_assocGet('type aNode) 'submenu) "A is submenu")
    let((bNode) bNode = car(GLTi_assocGet('children aNode))
      TB_assert(eq(GLTi_assocGet('type bNode) 'submenu) "B is submenu")
      TB_assert(GLTi_strEqual(GLTi_assocGet('label car(GLTi_assocGet('children bNode))) "Leaf") "Leaf inserted")))
  ; 3. Path blocked by non-submenu
  let((nodes newNode r)
    nodes = list(GLTf_menuBuildNode("block" "Block" 'item 'cb nil))
    newNode = GLTf_menuBuildNode("kid" "Kid" 'item 'cb nil)
    r = GLTf_ensurePathExists(nodes list("Block") newNode)
    TB_assert(eq(cadr(r) nil) "non-submenu → failure")
    TB_assert(GLTi_strEqual(caddr(r) "Block") "errorSegment = Block"))
  ; 4. Overwrite at target level
  let((nodes newNode r)
    nodes = list(GLTf_menuBuildNode("old" "Target" 'item 'cb1 nil))
    newNode = GLTf_menuBuildNode("new" "Target" 'item 'cb2 nil)
    r = GLTf_ensurePathExists(nodes nil newNode)
    TB_assert(eq(cadr(r) t) "overwrite → success")
    TB_assert(eq(length(car(r)) 1) "1 item after overwrite")
    TB_assert(eq(GLTi_assocGet('callback car(car(r))) 'cb2) "new callback"))
  TB_report("GLTf_ensurePathExists")
)

procedure(TB_test_removeFromTree_direct()
  printf("--- TB_test_removeFromTree_direct ---\n")
  TB_reset()
  let((nodes r)
    nodes = list(
      GLTf_menuBuildNode("a" "Alpha" 'item 'cb nil)
      GLTf_menuBuildNode("sub" "Sub" 'submenu nil list(
          GLTf_menuBuildNode("b" "Beta" 'item 'cb nil)
          GLTf_menuBuildNode("c" "Gamma" 'item 'cb nil))))
    ; 1. Remove leaf → sibling preserved
    r = GLTf_removeFromTree(nodes "b")
    TB_assert(eq(length(r) 2) "root count unchanged after leaf removal")
    let((sub) sub = cadr(r)
      TB_assert(eq(length(GLTi_assocGet('children sub)) 1) "1 child remains")
      TB_assert(GLTi_strEqual(GLTi_assocGet('label car(GLTi_assocGet('children sub))) "Gamma") "Gamma kept"))
    ; 2. Remove submenu → cascade
    r = GLTf_removeFromTree(nodes "sub")
    TB_assert(eq(length(r) 1) "submenu removed → 1 remaining")
    TB_assert(GLTi_strEqual(GLTi_assocGet('label car(r)) "Alpha") "Alpha kept")
    ; 3. Non-existent id → tree unchanged
    r = GLTf_removeFromTree(nodes "noexist")
    TB_assert(eq(length(r) 2) "no match → tree unchanged")
    ; 4. Empty list
    r = GLTf_removeFromTree(nil "anything")
    TB_assert(eq(length(r) 0) "empty → empty")
  )
  TB_report("GLTf_removeFromTree")
)

procedure(TB_test_emptyCallback()
  printf("--- TB_test_emptyCallback ---\n")
  TB_reset()
  GLTf_emptyCallback()
  TB_assert(t "emptyCallback called without error")
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  let((ret node) ret = GLT_addMenuItem("NoCB")
    node = car(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry)))
    TB_assert(eq(GLTi_assocGet('callback node) 'GLTf_emptyCallback) "no-callback item stores placeholder"))
  TB_report("GLTf_emptyCallback")
)

;; ===================================================================
;; GLT_addMenuItem 测试
;; ===================================================================

procedure(TB_test_addMenuItem_bad_label()
  TB_reset()
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  GLTv_logLineCount = nil
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug t) list('logFilePath GLT_tb_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0))))
  let((ret)
    ret = GLT_addMenuItem(nil)
    TB_assert(eq(car(ret) nil) "nil label → status=nil")
    TB_assert(index(cadr(ret) "label must be a string") "info mentions label")
    TB_assert(eq(caddr(ret) nil) "result is nil on failure")
  )
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  TB_report("GLT_addMenuItem(bad_label)")
)

procedure(TB_test_addMenuItem_bad_type()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  let((ret)
    ret = GLT_addMenuItem("Test" ?type 'submenu)
    TB_assert(eq(car(ret) nil) "type='submenu rejected")
    TB_assert(index(cadr(ret) "Invalid type") "info mentions invalid type")
    TB_assert(eq(caddr(ret) nil) "result is nil on failure")
  )
  let((ret)
    ret = GLT_addMenuItem("Test" ?type 'badtype)
    TB_assert(eq(car(ret) nil) "bad symbol type rejected")
    TB_assert(eq(caddr(ret) nil) "result is nil on failure")
  )
  ; non-symbol type (integer) → rejected cleanly
  let((ret itemsBefore)
    itemsBefore = GLTi_assocGet('menuItems GLTv_registry)
    ret = GLT_addMenuItem("Test" ?type 42)
    TB_assert(eq(car(ret) nil) "integer type rejected")
    TB_assert(eq(caddr(ret) nil) "result is nil on failure")
    TB_assert(eq(GLTi_assocGet('menuItems GLTv_registry) itemsBefore) "registry unchanged after error")
  )
  TB_report("GLT_addMenuItem(bad_type)")
)

procedure(TB_test_addMenuItem_bad_parent()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  let((ret)
    ret = GLT_addMenuItem("Test" ?parent "//")
    TB_assert(eq(car(ret) nil) "bad parent format → rejected")
    TB_assert(index(cadr(ret) "Invalid parent path") "info mentions parent path")
    TB_assert(eq(caddr(ret) nil) "result is nil on failure")
  )
  TB_report("GLT_addMenuItem(bad_parent)")
)

procedure(TB_test_addMenuItem_root_item()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  let((ret id items node)
    ret = GLT_addMenuItem("MyTool")
    TB_assert(eq(car(ret) t) "root item → status=t")
    TB_assert(GLTi_strEqual(cadr(ret) "") "info empty on success")
    id = caddr(ret)
    TB_assert(GLTi_strStartsWith(id "GLT_Menu_ext_MyTool") "id starts with GLT_Menu_ext_")
    TB_assert(GLTi_strEndsWith(id "MyTool") "id ends with label")
    ; 验证注册表
    items = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    TB_assert(eq(length(items) 1) "1 item in menuItems")
    node = car(items)
    TB_assert(GLTi_strEqual(GLTi_assocGet('label node) "MyTool") "label = MyTool")
    TB_assert(eq(GLTi_assocGet('type node) 'item) "type = item")
    TB_assert(eq(GLTi_assocGet('callback node) 'GLTf_emptyCallback) "callback = placeholder")
    TB_assert(eq(GLTi_assocGet('children node) nil) "no children")
  )
  TB_report("GLT_addMenuItem(root_item)")
)

procedure(TB_test_addMenuItem_root_separator()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  let((ret id items node)
    ret = GLT_addMenuItem("" ?type 'separator)
    TB_assert(eq(car(ret) t) "root separator → status=t")
    id = caddr(ret)
    TB_assert(GLTi_strStartsWith(id "GLT_Menu_ext_") "id has correct prefix")
    items = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    node = car(items)
    TB_assert(eq(GLTi_assocGet('type node) 'separator) "type = separator")
    TB_assert(GLTi_strEqual(GLTi_assocGet('label node) "") "label empty")
  )
  TB_report("GLT_addMenuItem(root_separator)")
)

procedure(TB_test_addMenuItem_nested()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  let((ret id items toolsNode toolChild)
    ; 注册子项到 /Tools/ 下 → 自动创建 Tools submenu
    ret = GLT_addMenuItem("Run" ?parent "/Tools/")
    TB_assert(eq(car(ret) t) "nested item → status=t")
    id = caddr(ret)
    TB_assert(GLTi_strStartsWith(id "GLT_Menu_ext_Tools_Run") "id reflects path")
    ; 验证注册表：根层级有一个 Tools submenu
    items = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    TB_assert(eq(length(items) 1) "1 item at root (Tools submenu)")
    toolsNode = car(items)
    TB_assert(GLTi_strEqual(GLTi_assocGet('label toolsNode) "Tools") "root item = Tools")
    TB_assert(eq(GLTi_assocGet('type toolsNode) 'submenu) "Tools is submenu")
    ; 验证子项
    let((children)
      children = GLTi_assocGet('children toolsNode)
      TB_assert(eq(length(children) 1) "1 child under Tools")
      toolChild = car(children)
      TB_assert(GLTi_strEqual(GLTi_assocGet('label toolChild) "Run") "child = Run")
      TB_assert(GLTi_strEqual(GLTi_assocGet('id toolChild) id) "child id matches returned id")
    )
  )
  TB_report("GLT_addMenuItem(nested)")
)

procedure(TB_test_addMenuItem_second_item()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  ; 第一项 → 自动创建 submenu
  GLT_addMenuItem("Item1" ?parent "/Group/")
  ; 第二项 → 追加到已有 submenu
  let((ret items groupNode children)
    ret = GLT_addMenuItem("Item2" ?parent "/Group/")
    TB_assert(eq(car(ret) t) "second item → success")
    TB_assert(GLTi_strStartsWith(caddr(ret) "GLT_Menu_ext_Group_Item2") "id for Item2")
    items = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    TB_assert(eq(length(items) 1) "still 1 submenu at root")
    groupNode = car(items)
    TB_assert(eq(GLTi_assocGet('type groupNode) 'submenu) "Group is submenu")
    children = GLTi_assocGet('children groupNode)
    TB_assert(eq(length(children) 2) "2 children under Group")
    TB_assert(GLTi_strEqual(GLTi_assocGet('label car(children)) "Item1") "first = Item1")
    TB_assert(GLTi_strEqual(GLTi_assocGet('label cadr(children)) "Item2") "second = Item2")
  )
  TB_report("GLT_addMenuItem(second_item)")
)

procedure(TB_test_addMenuItem_callback_types()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  ; string callback
  let((ret node)
    ret = GLT_addMenuItem("StrCB" ?callback "printf(\"hi\\n\")")
    TB_assert(eq(car(ret) t) "string callback → success")
    node = car(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry)))
    TB_assert(GLTi_strEqual(GLTi_assocGet('callback node) "printf(\"hi\\n\")") "callback = string")
  )
  ; list callback
  let((ret node cb)
    ret = GLT_addMenuItem("ListCB" ?callback list('myFunc "arg1" 42))
    TB_assert(eq(car(ret) t) "list callback → success")
    node = cadr(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry)))
    cb = GLTi_assocGet('callback node)
    TB_assert(listp(cb) "callback is a list")
    TB_assert(eq(car(cb) 'myFunc) "cb[0] = myFunc")
    TB_assert(GLTi_strEqual(cadr(cb) "arg1") "cb[1] = arg1")
    TB_assert(eq(caddr(cb) 42) "cb[2] = 42")
  )
  TB_report("GLT_addMenuItem(callback_types)")
)

procedure(TB_test_addMenuItem_label_safety()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  ; 含空格的 label → id 已清洗，显示文本保留空格
  let((ret id node)
    ret = GLT_addMenuItem("My Tool" ?callback 'cb)
    TB_assert(eq(car(ret) t) "label with spaces → success")
    id = caddr(ret)
    TB_assert(!index(id " ") "id contains no space")
    TB_assert(GLTi_strEqual(id "GLT_Menu_ext_My_Tool") "id = GLT_Menu_ext_My_Tool")
    node = car(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry)))
    TB_assert(GLTi_strEqual(GLTi_assocGet('label node) "My Tool") "label keeps spaces for display")
  )
  ; 含特殊字符的 label → id 已清洗
  let((ret)
    ret = GLT_addMenuItem("Import/Export" ?callback 'cb)
    TB_assert(eq(car(ret) t) "label with / → success")
    TB_assert(GLTi_strEqual(caddr(ret) "GLT_Menu_ext_Import_Export") "id sanitized from /")
  )
  ; parent 路径含空格 → 子菜单 label 保留空格，id 已清洗
  let((ret items subNode children)
    ret = GLT_addMenuItem("Deep Item" ?callback 'cb ?parent "/My Tools/")
    TB_assert(eq(car(ret) t) "parent with spaces → success")
    TB_assert(GLTi_strStartsWith(caddr(ret) "GLT_Menu_ext_My_Tools_Deep_Item") "id sanitized")
    items = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    subNode = caddr(items)  ; 第三项 = "My Tools" submenu（前两项已在 root 层）
    TB_assert(GLTi_strEqual(GLTi_assocGet('label subNode) "My Tools") "submenu label keeps spaces")
    TB_assert(GLTi_strEqual(GLTi_assocGet('id subNode) "GLT_Menu_ext_My_Tools") "submenu id sanitized")
    children = GLTi_assocGet('children subNode)
    TB_assert(GLTi_strEqual(GLTi_assocGet('label car(children)) "Deep Item") "child label keeps spaces")
  )
  TB_report("GLT_addMenuItem(label_safety)")
)

procedure(TB_test_addMenuItem_parent_root_equiv()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  ; "/"  → 根
  let((r1 id1) r1 = GLT_addMenuItem("R1")
    TB_assert(eq(car(r1) t) "parent='/' → root")
    id1 = caddr(r1)
    TB_assert(GLTi_strStartsWith(id1 "GLT_Menu_ext_R1") "id from /"))
  ; ""  → 根
  let((r2 id2) r2 = GLT_addMenuItem("R2")
    TB_assert(eq(car(r2) t) "parent='' → root")
    id2 = caddr(r2)
    TB_assert(GLTi_strStartsWith(id2 "GLT_Menu_ext_R2") "id from empty string"))
  ; nil → 根
  let((r3 id3) r3 = GLT_addMenuItem("R3")
    TB_assert(eq(car(r3) t) "parent=nil → root")
    id3 = caddr(r3)
    TB_assert(GLTi_strStartsWith(id3 "GLT_Menu_ext_R3") "id from nil"))
  ; 三者都在根层级
  let((items) items = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    TB_assert(eq(length(items) 3) "all 3 at root level"))
  TB_report("GLT_addMenuItem(parent_root_equiv)")
)

procedure(TB_test_addMenuItem_overwrite()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  let((ret1 id1 ret2 id2 items node)
    ; 第一次注册
    ret1 = GLT_addMenuItem("Test" ?callback 'cb1)
    id1 = caddr(ret1)
    TB_assert(eq(car(ret1) t) "first register OK")
    ; 第二次注册（同 label + 同 parent → 覆盖）
    ret2 = GLT_addMenuItem("Test" ?callback 'cb2)
    id2 = caddr(ret2)
    TB_assert(eq(car(ret2) t) "second register OK (overwrite)")
    TB_assert(GLTi_strEqual(id1 id2) sprintf(nil "reload same position → id unchanged (%s)" id1))
    ; 注册表只有 1 项
    items = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    TB_assert(eq(length(items) 1) "only 1 item after overwrite")
    node = car(items)
    TB_assert(eq(GLTi_assocGet('callback node) 'cb2) "callback = cb2 (new)")
    TB_assert(GLTi_strEqual(GLTi_assocGet('id node) id2) "id = new id")
  )
  TB_report("GLT_addMenuItem(overwrite)")
)

procedure(TB_test_addMenuItem_not_submenu()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  ; 先注册一个普通 item "Import" 在根层级
  GLT_addMenuItem("Import" ?callback 'cb)
  ; 再尝试挂到 /Import/ 下 → 失败（Import 是 item 不是 submenu）
  let((ret)
    ret = GLT_addMenuItem("GDSII" ?callback 'cb ?parent "/Import/")
    TB_assert(eq(car(ret) nil) "mount under non-submenu → rejected")
    TB_assert(index(cadr(ret) "not a submenu") "error mentions not a submenu")
    TB_assert(index(cadr(ret) "Import") "error mentions segment name")
  )
  TB_report("GLT_addMenuItem(not_submenu)")
)

procedure(TB_test_addMenuItem_deep_nested()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  ; 直接注册到深层路径 → 所有中间 submenu 自动创建
  let((ret id)
    ret = GLT_addMenuItem("DeepTool" ?callback 'cb ?parent "/A/B/C/")
    TB_assert(eq(car(ret) t) "deep nested → status=t")
    id = caddr(ret)
    TB_assert(GLTi_strStartsWith(id "GLT_Menu_ext_A_B_C_DeepTool") "id reflects full path")
    ; 验证树结构：A > B > C > DeepTool
    let((items aNode bNode cNode aChildren bChildren cChildren)
      items = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
      aNode = car(items)
      TB_assert(GLTi_strEqual(GLTi_assocGet('label aNode) "A") "root = A")
      TB_assert(eq(GLTi_assocGet('type aNode) 'submenu) "A is submenu")
      aChildren = GLTi_assocGet('children aNode)
      bNode = car(aChildren)
      TB_assert(GLTi_strEqual(GLTi_assocGet('label bNode) "B") "child = B")
      TB_assert(eq(GLTi_assocGet('type bNode) 'submenu) "B is submenu")
      bChildren = GLTi_assocGet('children bNode)
      cNode = car(bChildren)
      TB_assert(GLTi_strEqual(GLTi_assocGet('label cNode) "C") "child = C")
      TB_assert(eq(GLTi_assocGet('type cNode) 'submenu) "C is submenu")
      cChildren = GLTi_assocGet('children cNode)
      TB_assert(GLTi_strEqual(GLTi_assocGet('label car(cChildren)) "DeepTool") "leaf = DeepTool")
    )
  )
  TB_report("GLT_addMenuItem(deep_nested)")
)

procedure(TB_test_addMenuItem_nested_overwrite()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  GLT_addMenuItem("X" ?callback 'cb1 ?parent "/Group/")
  let((ret items children)
    ret = GLT_addMenuItem("X" ?callback 'cb2 ?parent "/Group/")
    TB_assert(eq(car(ret) t) "nested overwrite → success")
    items = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    children = GLTi_assocGet('children car(items))
    TB_assert(eq(length(children) 1) "only 1 child after overwrite")
    TB_assert(eq(GLTi_assocGet('callback car(children)) 'cb2) "callback = cb2")
    TB_assert(GLTi_strEqual(GLTi_assocGet('id car(children)) caddr(ret)) "id = returned id"))
  TB_report("GLT_addMenuItem(nested_overwrite)")
)

procedure(TB_test_addMenuItem_nested_separator()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  GLT_addMenuItem("Item1" ?parent "/Group/")
  GLT_addMenuItem("" ?type 'separator ?parent "/Group/")
  GLT_addMenuItem("Item2" ?parent "/Group/")
  let((children)
    children = GLTi_assocGet('children car(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))))
    TB_assert(eq(length(children) 3) "3 children: item, separator, item")
    TB_assert(eq(GLTi_assocGet('type car(children)) 'item) "first = item")
    TB_assert(eq(GLTi_assocGet('type cadr(children)) 'separator) "second = separator")
    TB_assert(eq(GLTi_assocGet('type caddr(children)) 'item) "third = item"))
  TB_report("GLT_addMenuItem(nested_separator)")
)

procedure(TB_test_addMenuItem_overwrite_type_change()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  ; item → separator
  GLT_addMenuItem("X" ?callback 'cb)
  GLT_addMenuItem("X" ?type 'separator)
  let((node) node = car(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry)))
    TB_assert(eq(GLTi_assocGet('type node) 'separator) "item → separator type changed")
    TB_assert(eq(GLTi_assocGet('callback node) 'GLTf_emptyCallback) "callback defaults to placeholder"))
  ; separator → item
  GLT_addMenuItem("X" ?callback 'newCb)
  let((node) node = car(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry)))
    TB_assert(eq(GLTi_assocGet('type node) 'item) "separator → item type changed")
    TB_assert(eq(GLTi_assocGet('callback node) 'newCb) "callback restored"))
  TB_report("GLT_addMenuItem(overwrite_type_change)")
)

procedure(TB_test_addMenuItem_submenu_to_item()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  ; 先创建 Group submenu（通过注册子项）
  GLT_addMenuItem("Child" ?callback 'cb ?parent "/Group/")
  ; 然后在根层级注册同名 item → submenu 被覆盖为普通 item，子树级联消失
  let((ret items node)
    ret = GLT_addMenuItem("Group" ?callback 'rootCb)
    TB_assert(eq(car(ret) t) "submenu overwritten by item → success")
    items = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    TB_assert(eq(length(items) 1) "1 item at root")
    node = car(items)
    TB_assert(eq(GLTi_assocGet('type node) 'item) "now an item, not submenu")
    TB_assert(eq(GLTi_assocGet('children node) nil) "children gone (cascade)"))
  TB_report("GLT_addMenuItem(submenu_to_item)")
)

procedure(TB_test_addMenuItem_multi_subtree()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  GLT_addMenuItem("A1" ?callback 'cb ?parent "/GroupA/")
  GLT_addMenuItem("B1" ?callback 'cb ?parent "/GroupB/")
  let((items) items = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    TB_assert(eq(length(items) 2) "2 independent submenus at root")
    TB_assert(GLTi_strEqual(GLTi_assocGet('label car(items)) "GroupA") "first = GroupA")
    TB_assert(GLTi_strEqual(GLTi_assocGet('label cadr(items)) "GroupB") "second = GroupB"))
  ; 删除 GroupA 子菜单（级联） → GroupB 不受影响
  let((aId)
    aId = GLTi_assocGet('id car(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))))
    GLT_removeMenuItem(aId)  ; 级联删除整个 GroupA 子树
    let((items bChildren)
      items = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
      TB_assert(eq(length(items) 1) "GroupA removed, only GroupB left")
      bChildren = GLTi_assocGet('children car(items))
      TB_assert(eq(length(bChildren) 1) "GroupB children untouched")))
  TB_report("GLT_addMenuItem(multi_subtree)")
)

;; ===================================================================
;; GLT_removeMenuItem 测试
;; ===================================================================

procedure(TB_test_removeMenuItem_bad_prefix()
  TB_reset()
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  GLTv_logLineCount = nil
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug t) list('logFilePath GLT_tb_logPath) list('logToFile t) list('logToCIW nil) list('maxLogLines 0))))
  let((ret)
    ret = GLT_removeMenuItem("config")
    TB_assert(eq(car(ret) nil) "id without GLT_Menu_ext_ prefix → rejected")
    TB_assert(index(cadr(ret) "GLT_Menu_ext_") "info mentions required prefix")
    TB_assert(equal(length(ret) 2) "rejection returns 2-tuple (ok info)")
  )
  ; registry unchanged
  TB_assert(eq(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry)) nil) "registry unchanged")
  when(isFile(GLT_tb_logPath) deleteFile(GLT_tb_logPath))
  TB_report("GLT_removeMenuItem(bad_prefix)")
)

procedure(TB_test_removeMenuItem_root_item()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  ; 先注册
  let((ret id)
    ret = GLT_addMenuItem("ToRemove")
    id = caddr(ret)
    TB_assert(eq(car(ret) t) "registered")
    ; 再删除
    ret = GLT_removeMenuItem(id)
    TB_assert(eq(car(ret) t) "removed → status=t")
    TB_assert(GLTi_strEqual(cadr(ret) "") "info empty")
    TB_assert(equal(length(ret) 2) "success returns 2-tuple (ok info)")
    ; 注册表为空
    TB_assert(eq(length(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))) 0) "registry empty after removal")
  )
  TB_report("GLT_removeMenuItem(root_item)")
)

procedure(TB_test_removeMenuItem_nested()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  ; 注册 2 项到同一路径
  let((ret1 id1 ret2 id2)
    ret1 = GLT_addMenuItem("ItemA" ?parent "/Group/")
    id1 = caddr(ret1)
    ret2 = GLT_addMenuItem("ItemB" ?parent "/Group/")
    id2 = caddr(ret2)
    ; 删除 ItemA
    let((delRet items groupNode children)
      delRet = GLT_removeMenuItem(id1)
      TB_assert(eq(car(delRet) t) "remove nested → status=t")
      ; Group 仍在，但只剩 ItemB
      items = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
      TB_assert(eq(length(items) 1) "Group still exists")
      groupNode = car(items)
      TB_assert(eq(GLTi_assocGet('type groupNode) 'submenu) "Group still submenu")
      children = GLTi_assocGet('children groupNode)
      TB_assert(eq(length(children) 1) "1 child remains")
      TB_assert(GLTi_strEqual(GLTi_assocGet('label car(children)) "ItemB") "ItemB remains")
    )
  )
  TB_report("GLT_removeMenuItem(nested)")
)

procedure(TB_test_removeMenuItem_last_child()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  ; 注册一项到 submenu
  let((ret1 id1 ret2 items groupNode children)
    ret1 = GLT_addMenuItem("SoloItem" ?parent "/Solo/")
    id1 = caddr(ret1)
    ; 删除这唯一一项 → submenu 仍存在但 children 为空
    ret2 = GLT_removeMenuItem(id1)
    TB_assert(eq(car(ret2) t) "remove last child → success")
    items = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    TB_assert(eq(length(items) 1) "Solo submenu still exists")
    groupNode = car(items)
    TB_assert(eq(GLTi_assocGet('type groupNode) 'submenu) "still a submenu")
    children = GLTi_assocGet('children groupNode)
    TB_assert(eq(length(children) 0) "children is empty")
    ; 可以再往这个空 submenu 追加新项
    ret1 = GLT_addMenuItem("NewItem" ?parent "/Solo/")
    TB_assert(eq(car(ret1) t) "add to emptied submenu → success")
    ; 重新获取 groupNode——addMenuItem 重建了注册表，旧引用已失效
    groupNode = car(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry)))
    children = GLTi_assocGet('children groupNode)
    TB_assert(eq(length(children) 1) "child added back")
    TB_assert(GLTi_strEqual(GLTi_assocGet('label car(children)) "NewItem") "label = NewItem")
  )
  TB_report("GLT_removeMenuItem(last_child)")
)

procedure(TB_test_removeMenuItem_cascade()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  ; 注册深层嵌套结构
  GLT_addMenuItem("Tool" ?parent "/A/B/")
  ; 找到中间 submenu 的 id 并删除
  let((items aNode aId delRet)
    items = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    aNode = car(items)
    aId = GLTi_assocGet('id aNode)  ; "GLT_Menu_ext_A"
    ; 删除 A → B 和 Tool 级联删除
    delRet = GLT_removeMenuItem(aId)
    TB_assert(eq(car(delRet) t) "remove submenu → status=t")
    ; 注册表为空
    items = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    TB_assert(eq(length(items) 0) "entire subtree removed by cascade")
  )
  TB_report("GLT_removeMenuItem(cascade)")
)

procedure(TB_test_removeMenuItem_nonexistent()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  let((ret)
    ret = GLT_removeMenuItem("GLT_Menu_ext_NoExist")
    TB_assert(eq(car(ret) t) "non-existent id → silent success")
    TB_assert(GLTi_strEqual(cadr(ret) "") "info empty")
  )
  TB_report("GLT_removeMenuItem(nonexistent)")
)

procedure(TB_test_removeMenuItem_edge_ids()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  ; nil id
  let((ret) ret = GLT_removeMenuItem(nil)
    TB_assert(eq(car(ret) nil) "nil id → rejected"))
  ; empty string id
  let((ret) ret = GLT_removeMenuItem("")
    TB_assert(eq(car(ret) nil) "empty id → rejected"))
  ; bare prefix (no label part)
  let((ret) ret = GLT_removeMenuItem("GLT_Menu_ext_")
    TB_assert(eq(car(ret) t) "bare prefix → silent success")
    TB_assert(eq(length(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))) 0) "tree unchanged"))
  TB_report("GLT_removeMenuItem(edge_ids)")
)

procedure(TB_test_remove_overwritten_id()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  let((ret1 id1 ret2 id2)
    ret1 = GLT_addMenuItem("X" ?callback 'cb1)
    id1 = caddr(ret1)
    ret2 = GLT_addMenuItem("X" ?callback 'cb2)
    id2 = caddr(ret2)
    ;; reload 后 id 不变（同位置同 label）
    TB_assert(GLTi_strEqual(id1 id2) sprintf(nil "reload same id (id1=%s id2=%s)" id1 id2))
    ;; 删除仍生效
    let((r) r = GLT_removeMenuItem(id1)
      TB_assert(eq(car(r) t) "remove id → silent success"))
    ;; 删除后注册表为空
    let((plugins) plugins = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
      TB_assert(eq(length(plugins) 0) "registry empty after remove")))
  TB_report("GLT_removeMenuItem(overwritten_id)")
)

procedure(TB_test_double_remove()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  let((ret id)
    ret = GLT_addMenuItem("Cyc")
    id = caddr(ret)
    GLT_removeMenuItem(id)
    ret = GLT_removeMenuItem(id)  ; 第二次删除
    TB_assert(eq(car(ret) t) "double remove → silent success"))
  TB_report("GLT_removeMenuItem(double_remove)")
)

procedure(TB_test_add_remove_readd_cycle()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  let((ret1 id1 ret2 id2)
    ret1 = GLT_addMenuItem("CycleItem")
    id1 = caddr(ret1)
    TB_assert(GLTi_strEndsWith(id1 "CycleItem") "first id clean")
    GLT_removeMenuItem(id1)
    ret2 = GLT_addMenuItem("CycleItem")
    id2 = caddr(ret2)
    TB_assert(GLTi_strEqual(id1 id2) "re-add → same id (no spurious suffix)")
    ; 嵌套路径周期
    GLT_addMenuItem("Nested" ?parent "/Cycle/")
    let((items subId) items = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
      subId = GLTi_assocGet('id car(items))
      GLT_removeMenuItem(subId)  ; 级联删除
      ret2 = GLT_addMenuItem("Fresh" ?parent "/Cycle/")
      TB_assert(eq(car(ret2) t) "cascade-delete then re-add to same path → success")))
  TB_report("GLT_add_remove_readd_cycle")
)

procedure(TB_test_cascade_rebuild()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  ; 先建 /A/B/ → Tool，再级联删除 A，再建 /A/B/C/ → Deeper
  GLT_addMenuItem("Tool" ?parent "/A/B/")
  let((items aId) items = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    aId = GLTi_assocGet('id car(items))
    GLT_removeMenuItem(aId)  ; 级联清空
    TB_assert(eq(length(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))) 0) "tree empty after cascade"))
  ; 重新在更深路径注册
  let((ret items aNode bNode cNode)
    ret = GLT_addMenuItem("Deeper" ?parent "/A/B/C/")
    TB_assert(eq(car(ret) t) "re-add to deeper path → success")
    TB_assert(GLTi_strStartsWith(caddr(ret) "GLT_Menu_ext_A_B_C_Deeper") "id reflects full new path")
    ; 验证完整重建
    items = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    aNode = car(items)
    TB_assert(GLTi_strEqual(GLTi_assocGet('label aNode) "A") "A recreated")
    bNode = car(GLTi_assocGet('children aNode))
    TB_assert(GLTi_strEqual(GLTi_assocGet('label bNode) "B") "B recreated")
    cNode = car(GLTi_assocGet('children bNode))
    TB_assert(GLTi_strEqual(GLTi_assocGet('label cNode) "C") "C recreated")
    TB_assert(GLTi_strEqual(GLTi_assocGet('label car(GLTi_assocGet('children cNode))) "Deeper") "leaf = Deeper"))
  TB_report("GLT_cascade_rebuild")
)

procedure(TB_test_stress()
  printf("--- TB_test_stress ---\n")
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  ; 1. Deep nesting 10 levels
  let((ret items current)
    ret = GLT_addMenuItem("Leaf" ?parent "/L1/L2/L3/L4/L5/L6/L7/L8/L9/L10/")
    TB_assert(eq(car(ret) t) "10-level deep → success")
    TB_assert(GLTi_strStartsWith(caddr(ret) "GLT_Menu_ext_L1_L2_L3_L4_L5_L6_L7_L8_L9_L10_Leaf") "10-segment id")
    ; 验证链路完整性
    items = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    current = items
    for(i 1 10
      TB_assert(eq(length(current) 1) sprintf(nil "level %d has 1 node" i))
      current = GLTi_assocGet('children car(current)))
    TB_assert(GLTi_strEqual(GLTi_assocGet('label car(current)) "Leaf") "leaf at depth 10"))
  ; 2. Many items under one parent (验证标号不崩)
  let((count) count = 25
    for(i 1 count
      GLT_addMenuItem(sprintf(nil "Item%d" i) ?parent "/Bulk/"))
    let((children) children = GLTi_assocGet('children cadr(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))))
      TB_assert(eq(length(children) count) sprintf(nil "%d items under /Bulk/" count))))
  ; 3. id conflict stress (same label many times → suffix climbing)
  let((lastId)
    for(i 1 10
      let((ret) ret = GLT_addMenuItem("Dup" ?parent "/DupGrp/")
        lastId = caddr(ret)))
    TB_assert(GLTi_strStartsWith(lastId "GLT_Menu_ext_DupGrp_Dup") "all Dups got unique ids"))
  TB_report("stress")
)

;; ===================================================================
;; @key id 参数测试
;; ===================================================================

procedure(TB_test_menuApi_auto_coalesced()
  printf("--- TB_test_menuApi_auto_coalesced ---\n")
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  TB_ext_rebuildMenu_called = nil
  TB_ext_rebuildMenu_callCount = 0
  GLTv_initDone = nil
  GLTv_menuDirty = nil
  let((addRet id liteRet delRet)
    addRet = GLT_addMenuItem("NoAutoRebuild")
    TB_assert(eq(car(addRet) t) "addMenuItem success")
    TB_assert(eq(GLTv_menuDirty nil) "pre-init add does not schedule rebuild")
    TB_assert(eq(TB_ext_rebuildMenu_callCount 0) "pre-init add does not rebuild")
    id = caddr(addRet)
    liteRet = GLT_litePlugin("NoAutoRebuildLite" 'myFunc list(list("X" 'string "x")))
    TB_assert(eq(car(liteRet) t) "litePlugin success")
    TB_assert(eq(GLTv_menuDirty nil) "pre-init litePlugin does not schedule rebuild")
    delRet = GLT_removeMenuItem(id)
    TB_assert(eq(car(delRet) t) "removeMenuItem success")
    TB_assert(eq(GLTv_menuDirty nil) "pre-init remove does not schedule rebuild")

    ; 初始化后一批连续 API 调用只置脏，不同步重建
    GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
    GLTv_initDone = t
    GLTv_menuDirty = nil
    TB_ext_rebuildMenu_callCount = 0
    addRet = GLT_addMenuItem("AutoBatch")
    id = caddr(addRet)
    TB_assert(eq(car(addRet) t) "post-init add success")
    TB_assert(eq(GLTv_menuDirty t) "post-init add sets menuDirty")
    TB_assert(eq(TB_ext_rebuildMenu_callCount 0) "post-init add does not rebuild synchronously")
    TB_assert(eq(car(GLT_litePlugin("AutoBatchLite" 'myFunc list(list("X" 'string "x")))) t)
      "post-init litePlugin success")
    TB_assert(eq(car(GLT_removeMenuItem(id)) t) "post-init remove success")
    TB_assert(eq(TB_ext_rebuildMenu_callCount 0) "batch coalesced, no sync rebuild")

    ; 冲刷后清脏并只重建一次；再次冲刷为 no-op
    GLTf_flushMenuRebuild()
    TB_assert(eq(GLTv_menuDirty nil) "flush clears menuDirty")
    TB_assert(eq(TB_ext_rebuildMenu_callCount 1) "flush rebuilds once")
    GLTf_flushMenuRebuild()
    TB_assert(eq(TB_ext_rebuildMenu_callCount 1) "second flush is no-op")

    ; 拒绝/未命中的注册调用不调度
    GLTv_menuDirty = nil
    TB_assert(eq(car(GLT_addMenuItem("BadType" ?type 'bad)) nil) "invalid type rejected")
    TB_assert(eq(GLTv_menuDirty nil) "rejected add does not schedule")
    TB_assert(eq(car(GLT_removeMenuItem("bad_id")) nil) "invalid remove id rejected")
    TB_assert(eq(GLTv_menuDirty nil) "rejected remove does not schedule")
    TB_assert(eq(car(GLT_removeMenuItem("GLT_Menu_ext_NoExist")) t) "missing id idempotent success")
    TB_assert(eq(GLTv_menuDirty nil) "missing-id remove does not schedule")

    GLTv_initDone = nil
    GLTv_menuDirty = nil
  )
  TB_report("GLT_addMenuItem/GLT_removeMenuItem(auto_coalesced)")
)

procedure(TB_test_addMenuItem_explicit_id()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  ; 1. 传入不冲突的 id → success, 返回 id 一致
  let((ret id node)
    ret = GLT_addMenuItem("IdTest" ?id "GLT_Menu_ext_Custom_Id")
    TB_assert(eq(car(ret) t) "explicit id → success")
    TB_assert(GLTi_strEqual(caddr(ret) "GLT_Menu_ext_Custom_Id") "returned id matches input")
    node = car(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry)))
    TB_assert(GLTi_strEqual(GLTi_assocGet('id node) "GLT_Menu_ext_Custom_Id") "stored id matches")
    TB_assert(GLTi_strEqual(GLTi_assocGet('label node) "IdTest") "label = IdTest")
  )
  ; 2. 传入已存在的 id → 拒绝
  let((ret)
    ret = GLT_addMenuItem("Another" ?id "GLT_Menu_ext_Custom_Id")
    TB_assert(eq(car(ret) nil) "duplicate id → rejected")
    TB_assert(index(cadr(ret) "already exists") "error mentions already exists")
    TB_assert(index(cadr(ret) "GLT_Menu_ext_Custom_Id") "error mentions the id")
  )
  ; 3. 传入已存在的 id 在不同层级 → 同样拒绝（树级冲突检测）
  let((ret)
    GLT_addMenuItem("SubItem" ?parent "/Group/")   ; 创建 /Group/ submenu
    ret = GLT_addMenuItem("RootItem" ?id "GLT_Menu_ext_Group")  ; 冲突 submenu id
    TB_assert(eq(car(ret) nil) "id conflict across tree → rejected")
  )
  ; 4. 不传 id（nil）→ 自动生成，行为不变
  let((ret)
    ret = GLT_addMenuItem("AutoId")
    TB_assert(eq(car(ret) t) "no id → auto-generated")
    TB_assert(GLTi_strStartsWith(caddr(ret) "GLT_Menu_ext_AutoId") "auto id has correct prefix")
  )
  ; 5. 显式传 ?id nil → 等同于不传，自动生成
  let((ret)
    ret = GLT_addMenuItem("ExplicitNil" ?id nil)
    TB_assert(eq(car(ret) t) "explicit nil id → auto-generated")
    TB_assert(GLTi_strStartsWith(caddr(ret) "GLT_Menu_ext_ExplicitNil") "auto id from explicit nil")
  )
  ; 6. 显式 id 无前缀 → 自动补全并可注销
  let((ret id)
    ret = GLT_addMenuItem("NoPrefix" ?id "Custom_NoPrefix")
    TB_assert(eq(car(ret) t) "explicit id without prefix accepted")
    TB_assert(GLTi_strEqual(caddr(ret) "GLT_Menu_ext_Custom_NoPrefix") "prefix auto-completed")
    id = caddr(ret)
    TB_assert(eq(car(GLT_removeMenuItem(id)) t) "auto-prefixed id removable")
  )
  ; 7. parent 普通相对/无斜杠形态归一化
  let((ret node)
    ret = GLT_addMenuItem("PlainParent" ?parent "Tools")
    TB_assert(eq(car(ret) t) "plain parent accepted")
    node = GLTf_findNodeById(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
      "GLT_Menu_ext_Tools_PlainParent")
    TB_assert(neq(node nil) "plain parent mounted under /Tools/")
  )
  ; 8. 空/纯空白显式 id 拒绝且不入注册表
  let((before ret)
    before = length(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry)))
    ret = GLT_addMenuItem("Demo" ?id "")
    TB_assert(eq(car(ret) nil) "empty explicit id rejected")
    TB_assert(GLTi_strEqual(cadr(ret) "id must be a non-empty string") "empty id error message")
    ret = GLT_addMenuItem("Demo" ?id "   ")
    TB_assert(eq(car(ret) nil) "blank explicit id rejected")
    TB_assert(GLTi_strEqual(cadr(ret) "id must be a non-empty string") "blank id error message")
    TB_assert(equal(length(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))) before)
      "rejected empty ids do not enter registry")
  )
  TB_report("GLT_addMenuItem(explicit_id)")
)

;; ===================================================================
;; @key 调用行为测试（顺序无关、parent nil 显式）
;; ===================================================================

procedure(TB_test_addMenuItem_keyword_behavior()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  ; 1. keyword 乱序传入 → 行为与顺序无关
  let((ret1 id1 ret2 id2)
    ret1 = GLT_addMenuItem("OrderA" ?type 'separator ?parent "/Grp/" ?callback nil)
    ret2 = GLT_addMenuItem("OrderB" ?callback nil ?parent "/Grp/" ?type 'separator)
    TB_assert(eq(car(ret1) t) "reordered keyword → success")
    TB_assert(eq(car(ret2) t) "another reorder → success")
    ; 两个节点的 type 都是 separator
    let((children)
      children = GLTi_assocGet('children car(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))))
      TB_assert(eq(GLTi_assocGet('type car(children)) 'separator) "OrderA = separator")
      TB_assert(eq(GLTi_assocGet('type cadr(children)) 'separator) "OrderB = separator")
    )
  )
  ; 2. ?parent nil 显式传 nil → 等价于根层级（"/"）
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  let((ret)
    ret = GLT_addMenuItem("RootViaNil" ?parent nil)
    TB_assert(eq(car(ret) t) "parent=nil → root")
    TB_assert(GLTi_strStartsWith(caddr(ret) "GLT_Menu_ext_RootViaNil") "id shows root level")
  )
  ; 3. ?parent "" 显式传空字符串 → 等价于根层级
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  let((ret)
    ret = GLT_addMenuItem("RootViaEmpty" ?parent "")
    TB_assert(eq(car(ret) t) "parent='' → root")
    TB_assert(GLTi_strStartsWith(caddr(ret) "GLT_Menu_ext_RootViaEmpty") "id shows root level")
  )
  ; 4. 同时传 id + callback + parent → 全部生效
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  let((ret node)
    ret = GLT_addMenuItem("Full" ?id "GLT_Menu_ext_Full_CB"
      ?callback 'myCb ?parent "/FullGrp/")
    TB_assert(eq(car(ret) t) "all keywords → success")
    TB_assert(GLTi_strEqual(caddr(ret) "GLT_Menu_ext_Full_CB") "custom id used")
    let((items children child)
      items = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
      TB_assert(GLTi_strEqual(GLTi_assocGet('label car(items)) "FullGrp") "submenu created")
      children = GLTi_assocGet('children car(items))
      child = car(children)
      TB_assert(eq(GLTi_assocGet('callback child) 'myCb) "callback = myCb")
      TB_assert(GLTi_strEqual(GLTi_assocGet('id child) "GLT_Menu_ext_Full_CB") "id = custom id")
    )
  )
  ; 5. 空 label + ?type 'separator → keyword 同时生效
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  let((ret node)
    ret = GLT_addMenuItem("" ?type 'separator)
    TB_assert(eq(car(ret) t) "separator → success")
    node = car(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry)))
    TB_assert(eq(GLTi_assocGet('type node) 'separator) "type = separator")
  )
  TB_report("GLT_addMenuItem(keyword_behavior)")
)

;; ===================================================================
;; callback 联动测试 — 模拟 HI 点击触发回调
;; ===================================================================

procedure(TB_test_addMenuItem_callback_execution()
  printf("--- TB_test_addMenuItem_callback_execution ---\n")
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  ;; 1. String callback — 模拟 HI eval(callbackString)
  let((ret node cbStr)
    TB_cb_marker_value = nil
    ret = GLT_addMenuItem("StringCb" ?callback "TB_cb_marker_value = 'string_ok")
    TB_assert(eq(car(ret) t) "string callback registered")
    node = car(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry)))
    cbStr = GLTi_assocGet('callback node)
    TB_assert(stringp(cbStr) "stored callback is string")
    TB_assert(GLTi_strEqual(cbStr "TB_cb_marker_value = 'string_ok") "string callback content matches")
    ; 模拟 HI 点击 — HI 直接 eval(callbackString)
    evalstring(cbStr)
    TB_assert(eq(TB_cb_marker_value 'string_ok) "string callback executed via evalstring")
  )

  ;; 2. List callback — 模拟 HI eval(GLTf_menuBuildCallbackString(callback))
  let((ret node cbStr)
    TB_cb_marker_value = nil
    ret = GLT_addMenuItem("ListCb" ?callback list('TB_cb_marker "list_ok"))
    TB_assert(eq(car(ret) t) "list callback registered")
    node = cadr(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry)))
    TB_assert(listp(GLTi_assocGet('callback node)) "stored callback is list")
    ; 转换 (menuBuild 在渲染时做的事)
    cbStr = GLTf_menuBuildCallbackString(GLTi_assocGet('callback node))
    TB_assert(stringp(cbStr) "list callback → string")
    TB_assert(index(cbStr "TB_cb_marker") "string contains func name")
    ; 模拟 HI 点击 — HI eval(cbStr)
    evalstring(cbStr)
    TB_assert(GLTi_strEqual(TB_cb_marker_value "list_ok") "list callback executed via menuBuildCallbackString + evalstring")
  )

  ;; 3. Symbol callback — 模拟 HI eval("funcName()")
  let((ret node cbStr)
    TB_cb_marker_value = nil
    ret = GLT_addMenuItem("SymCb" ?callback 'TB_cb_marker_sym)
    TB_assert(eq(car(ret) t) "symbol callback registered")
    node = caddr(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry)))
    TB_assert(symbolp(GLTi_assocGet('callback node)) "stored callback is symbol")
    cbStr = GLTf_menuBuildCallbackString(GLTi_assocGet('callback node))
    TB_assert(stringp(cbStr) "symbol callback → string")
    TB_assert(GLTi_strEqual(cbStr "TB_cb_marker_sym()") "symbol → funcName()")
    evalstring(cbStr)
    TB_assert(eq(TB_cb_marker_value 'sym_ok) "symbol callback executed")
  )

  TB_report("GLT_addMenuItem(callback_execution)")
)

;; ===================================================================
;; reload 防重载 — id 稳定性验证
;; ===================================================================

procedure(TB_test_addMenuItem_reload_id_stable()
  printf("--- TB_test_addMenuItem_reload_id_stable ---\n")
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  ;; 1. 根层级 reload：两次注册同 label → id 不变（不漂移）
  let((r1 id1 r2 id2)
    r1 = GLT_addMenuItem("Stable")
    id1 = caddr(r1)
    TB_assert(eq(car(r1) t) "first register OK")
    TB_assert(GLTi_strStartsWith(id1 "GLT_Menu_ext_Stable") "first id base")
    r2 = GLT_addMenuItem("Stable")
    id2 = caddr(r2)
    TB_assert(eq(car(r2) t) "second register OK (reload)")
    TB_assert(GLTi_strEqual(id1 id2) "reload root → id unchanged")
  )

  ;; 2. 嵌套 reload："/Group/" 下两次注册同 label → id 不变
  let((r1 id1 r2 id2)
    r1 = GLT_addMenuItem("Nested" ?parent "/Group/")
    id1 = caddr(r1)
    TB_assert(GLTi_strStartsWith(id1 "GLT_Menu_ext_Group_Nested") "first id path-based")
    r2 = GLT_addMenuItem("Nested" ?parent "/Group/")
    id2 = caddr(r2)
    TB_assert(GLTi_strEqual(id1 id2) "reload nested → id unchanged")
  )

  ;; 3. 多次 reload → id 始终不变
  let((r1 id1 r3 id3)
    r1 = GLT_addMenuItem("Multi")
    id1 = caddr(r1)
    GLT_addMenuItem("Multi")
    r3 = GLT_addMenuItem("Multi")
    id3 = caddr(r3)
    TB_assert(GLTi_strEqual(id1 id3) "3x reload → id still unchanged")
  )

  TB_report("GLT_addMenuItem(reload_id_stable)")
)

;; 真冲突：不同路径、相同 id（使用显式 id 制造碰撞）
procedure(TB_test_addMenuItem_true_conflict()
  printf("--- TB_test_addMenuItem_true_conflict ---\n")
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  ;; 路径碰撞："/A/"+"B_C" → "GLT_Menu_ext_A_B_C" vs "/A_B/"+"C" → "GLT_Menu_ext_A_B_C"
  ;; sanitize 后 path 段拼接相同 → 真冲突，resolveIdConflict 自动 _2
  let((r1 id1 r2 id2 plugins)
    r1 = GLT_addMenuItem("B_C" ?parent "/A/")
    TB_assert(eq(car(r1) t) sprintf(nil "first register OK (%s)" caddr(r1)))
    id1 = caddr(r1)
    TB_assert(GLTi_strEqual(id1 "GLT_Menu_ext_A_B_C") sprintf(nil "id1 = GLT_Menu_ext_A_B_C (got %s)" id1))
    r2 = GLT_addMenuItem("C" ?parent "/A_B/")
    id2 = caddr(r2)
    TB_assert(eq(car(r2) t) sprintf(nil "true conflict register OK (got: %s)" sprintf(nil "%L" r2)))
    TB_assert(GLTi_strEqual(id2 "GLT_Menu_ext_A_B_C_2") sprintf(nil "true conflict → _2 (id1=%s id2=%s)" id1 id2))
    plugins = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    TB_assert(eq(length(plugins) 2) "two paths coexist")
  )

  ;; 不同路径、自动生成 id 也不冲突（path 不同 id 不同）
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  let((r1 id1 r2 id2)
    r1 = GLT_addMenuItem("Item" ?parent "/PathA/")
    id1 = caddr(r1)
    r2 = GLT_addMenuItem("Item" ?parent "/PathB/")
    id2 = caddr(r2)
    TB_assert(!GLTi_strEqual(id1 id2) "different paths → different ids")
  )

  TB_report("GLT_addMenuItem(true_conflict)")
)

;; ===================================================================
;; 调试开关（保留）
;; ===================================================================

procedure(TB_test_debugOn_debugOff()
  TB_reset()
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logFilePath "") list('logToFile nil) list('logToCIW nil))))
  TB_assert(eq(GLT_debugOn() t) "debugOn returns t")
  TB_assert(cadr(assoc('GLT_debug cadr(assoc('logConfig GLTv_config)))) "debugOn sets debug=t")
  TB_assert(eq(GLT_debugOff() t) "debugOff returns t")
  TB_assert(null(cadr(assoc('GLT_debug cadr(assoc('logConfig GLTv_config))))) "debugOff sets debug=nil")
  TB_report("GLT_debugOn/GLT_debugOff")
)

procedure(TB_test_debug_state()
  TB_reset()
  let((oldBoot oldCfg oldReg oldVer oldLines oldMenu result)
    oldBoot = GLTv_bootstrap
    oldCfg = GLTv_config
    oldReg = GLTv_registry
    oldVer = GLTv_version
    oldLines = GLTv_logLineCount
    oldMenu = GLTv_menu
    GLTv_bootstrap = list(list('configFilePath "/tmp/tb_debug_state.dat"))
    GLTv_config = list(list('logConfig list(list('GLT_debug t))))
    GLTv_registry = list(list('menuItems nil) list('loadedPaths nil))
    GLTv_version = "Vdebug"
    GLTv_logLineCount = 7
    GLTv_menu = nil
    result = errset(GLT_debug_state() nil)
    TB_assert(neq(result nil) "debug_state runs without error")
    TB_assert(GLTi_strEqual(GLTv_version "Vdebug") "debug_state keeps version")
    TB_assert(eq(GLTv_logLineCount 7) "debug_state keeps log counter")
    GLTv_bootstrap = oldBoot
    GLTv_config = oldCfg
    GLTv_registry = oldReg
    GLTv_version = oldVer
    GLTv_logLineCount = oldLines
    GLTv_menu = oldMenu
  )
  TB_report("GLT_debug_state")
)


;; ===================================================================
;; 主入口
;; ===================================================================

procedure(TB_run_ext_interface()
  printf("\n########## f_ext_interface / debug tests ##########\n")
  TB_test_sanitizeName()
  TB_test_generateId()
  TB_test_parseParentPath()
  TB_test_findNodeAtLevel()
  TB_test_findNodeByPath()
  TB_test_resolveIdConflict()
  TB_test_findNodeById()
  TB_test_removeNodeByLabel()
  TB_test_replaceNodeChildren()
  TB_test_ensurePathExists_direct()
  TB_test_removeFromTree_direct()
  TB_test_emptyCallback()
  TB_test_addMenuItem_bad_label()
  TB_test_addMenuItem_bad_type()
  TB_test_addMenuItem_bad_parent()
  TB_test_addMenuItem_root_item()
  TB_test_addMenuItem_root_separator()
  TB_test_addMenuItem_nested()
  TB_test_addMenuItem_second_item()
  TB_test_addMenuItem_callback_types()
  TB_test_addMenuItem_label_safety()
  TB_test_addMenuItem_parent_root_equiv()
  TB_test_addMenuItem_overwrite()
  TB_test_addMenuItem_not_submenu()
  TB_test_addMenuItem_deep_nested()
  TB_test_addMenuItem_nested_overwrite()
  TB_test_addMenuItem_nested_separator()
  TB_test_addMenuItem_overwrite_type_change()
  TB_test_addMenuItem_submenu_to_item()
  TB_test_addMenuItem_multi_subtree()
  TB_test_addMenuItem_explicit_id()
  TB_test_addMenuItem_keyword_behavior()
  TB_test_addMenuItem_callback_execution()
  TB_test_addMenuItem_reload_id_stable()
  TB_test_addMenuItem_true_conflict()
  TB_test_removeMenuItem_bad_prefix()
  TB_test_removeMenuItem_root_item()
  TB_test_removeMenuItem_nested()
  TB_test_removeMenuItem_last_child()
  TB_test_removeMenuItem_cascade()
  TB_test_removeMenuItem_nonexistent()
  TB_test_removeMenuItem_edge_ids()
  TB_test_remove_overwritten_id()
  TB_test_double_remove()
  TB_test_add_remove_readd_cycle()
  TB_test_cascade_rebuild()
  TB_test_stress()
  TB_test_menuApi_auto_coalesced()
  TB_test_debugOn_debugOff()
  TB_test_debug_state()
  printf("\n")
)

TB_run_ext_interface()
