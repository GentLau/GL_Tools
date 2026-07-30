;; ===================================================================
;; nanotest_lite_plugin.il — GLT_litePlugin 轻量插件测试
;; 覆盖: 注册/节点结构/callback/删除/错误消息/auto-default/边界
;; ===================================================================

GLT_tb_envRoot = "/share/jtliu/GLT_env"

load(strcat(GLT_tb_envRoot "/tb/tb_util.il"))

unless(boundp('GLTi_strEqual)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_string.il"))
)
unless(boundp('GLTi_assocGet)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_list_assoc.il"))
)
unless(boundp('GLTi_pathToAbsolute)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_path.il"))
)
unless(boundp('GLTi_writeLog)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_log.il"))
)

loadi(strcat(GLT_tb_envRoot "/src/frontend/f_globals.il"))
loadi(strcat(GLT_tb_envRoot "/src/frontend/f_menu.il"))
loadi(strcat(GLT_tb_envRoot "/src/frontend/f_ext_interface.il"))

GLT_tb_logPath = strcat(GLT_tb_envRoot "/temp/tb_litePlugin_log.txt")

;; ===== 测试回调桩 =====

procedure(TB_lp_dummyCb(name count @optional flag)
  printf("TB_lp_dummyCb called: %L %L %L\n" name count flag)
)

;; ===================================================================
;; 1. 基础注册 — 根层级，验证返回值和节点结构
;; ===================================================================

procedure(TB_test_litePlugin_root_item()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  let((ret id plugins node children)
    ret = GLT_litePlugin("MyTool" 'TB_lp_dummyCb
      list(list("Name" 'string "hello") list("Count" 'int 10)))
    TB_assert(eq(car(ret) t) "status=t")
    TB_assert(GLTi_strEqual(cadr(ret) "") "info empty")
    id = caddr(ret)
    TB_assert(GLTi_strStartsWith(id "GLT_Menu_ext_MyTool") "id prefix")
    TB_assert(GLTi_strEndsWith(id "MyTool") "id ends with label")

    plugins = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    TB_assert(eq(length(plugins) 1) "1 item in plugins")
    node = car(plugins)
    TB_assert(GLTi_strEqual(GLTi_assocGet('id node) id) "node id matches")
    TB_assert(eq(GLTi_assocGet('type node) 'litePlugin) "type = litePlugin")
    TB_assert(eq(GLTi_assocGet('enabled node) t) "enabled = t")
    TB_assert(neq(GLTi_assocGet('children node) nil) "children holds spec")

    children = GLTi_assocGet('children node)
    TB_assert(eq(GLTi_assocGet('funcName children) 'TB_lp_dummyCb) "funcName stored")
    TB_assert(eq(length(GLTi_assocGet('paramSpecs children)) 2) "2 params")
  )
  TB_report("GLT_litePlugin(root_item)")
)

;; ===================================================================
;; 2. 嵌套路径
;; ===================================================================

procedure(TB_test_litePlugin_nested()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  let((ret plugins aNode bNode leaf)
    ret = GLT_litePlugin("DeepTool" 'TB_lp_dummyCb
      list(list("Input" 'string "")) "/A/B/")
    TB_assert(eq(car(ret) t) "success")
    TB_assert(GLTi_strStartsWith(caddr(ret) "GLT_Menu_ext_A_B_DeepTool") "id reflects path")

    plugins = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    aNode = car(plugins)
    TB_assert(eq(GLTi_assocGet('type aNode) 'submenu) "A is submenu")
    bNode = car(GLTi_assocGet('children aNode))
    TB_assert(eq(GLTi_assocGet('type bNode) 'submenu) "B is submenu")
    leaf = car(GLTi_assocGet('children bNode))
    TB_assert(eq(GLTi_assocGet('type leaf) 'litePlugin) "leaf is litePlugin")
  )
  TB_report("GLT_litePlugin(nested)")
)

;; ===================================================================
;; 3. 同名 label 不同路径共存
;; ===================================================================

procedure(TB_test_litePlugin_multi_coexist()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  let((r1 r2 plugins)
    r1 = GLT_litePlugin("Export" 'TB_lp_dummyCb list(list("N" 'string "t")) "/Tools/")
    r2 = GLT_litePlugin("Export" 'TB_lp_dummyCb list(list("P" 'string "i")) "/Import/")
    TB_assert(eq(car(r1) t) "first success")
    TB_assert(eq(car(r2) t) "second success")
    TB_assert(!GLTi_strEqual(caddr(r1) caddr(r2)) "ids differ")

    plugins = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    TB_assert(eq(length(plugins) 2) "2 submenus at root")
  )
  TB_report("GLT_litePlugin(multi_coexist)")
)

;; ===================================================================
;; 4. 所有 9 种 type 的 spec 正确存储（显式 default）
;; ===================================================================

procedure(TB_test_litePlugin_all_types()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  let((ret node ps)
    ret = GLT_litePlugin("AllTypes" 'TB_lp_dummyCb
      list(
        list("S" 'string   "a")
        list("I" 'int      42)
        list("F" 'float    3.14)
        list("B" 'boolean  t)
        list("LN" 'libName "basic")
        list("CN" 'cellName "nand2")
        list("VN" 'viewName "layout")
        list("Fi" 'file    "/share/user/a.il")
        list("Di" 'dir     "/share/user/")))
    TB_assert(eq(car(ret) t) "success")

    node = GLTf_findNodeById(
      GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry)) caddr(ret))
    ps = GLTi_assocGet('paramSpecs GLTi_assocGet('children node))
    TB_assert(eq(length(ps) 9) "9 params")

    TB_assert(GLTi_strEqual(nth(0 car(ps)) "S") "S label")
    TB_assert(eq(nth(1 car(ps)) 'string) "S type")
    TB_assert(GLTi_strEqual(nth(2 car(ps)) "a") "S default")

    TB_assert(eq(nth(1 nth(1 ps)) 'int) "I type")
    TB_assert(eq(nth(2 nth(1 ps)) 42) "I default")

    TB_assert(lessp(abs(nth(2 nth(2 ps)) - 3.14) 0.001) "F default")

    TB_assert(eq(nth(1 nth(3 ps)) 'boolean) "B type")
    TB_assert(eq(nth(2 nth(3 ps)) t) "B default")

    TB_assert(eq(nth(1 nth(4 ps)) 'libName) "LN type")
    TB_assert(GLTi_strEqual(nth(2 nth(4 ps)) "basic") "LN default")

    TB_assert(eq(nth(1 nth(5 ps)) 'cellName) "CN type")
    TB_assert(GLTi_strEqual(nth(2 nth(5 ps)) "nand2") "CN default")

    TB_assert(eq(nth(1 nth(6 ps)) 'viewName) "VN type")
    TB_assert(GLTi_strEqual(nth(2 nth(6 ps)) "layout") "VN default")

    TB_assert(eq(nth(1 nth(7 ps)) 'file) "Fi type")
    TB_assert(GLTi_strEndsWith(nth(2 nth(7 ps)) "a.il") "Fi default")

    TB_assert(eq(nth(1 nth(8 ps)) 'dir) "Di type")
    TB_assert(GLTi_strEndsWith(nth(2 nth(8 ps)) "/") "Di default")
  )
  TB_report("GLT_litePlugin(all_types)")
)

;; ===================================================================
;; 5. default=nil 时 spec 仅含 2 元素
;; ===================================================================

procedure(TB_test_litePlugin_nil_defaults()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  let((ret node ps)
    ret = GLT_litePlugin("NilDefaults" 'TB_lp_dummyCb
      list(
        list("Str"  'string)
        list("Num"  'int)
        list("Fl"   'float)
        list("Bool" 'boolean)
        list("Lib"  'libName)
        list("Cell" 'cellName)
        list("View" 'viewName)
        list("File" 'file)
        list("Dir"  'dir)))
    TB_assert(eq(car(ret) t) "success")

    node = GLTf_findNodeById(
      GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry)) caddr(ret))
    ps = GLTi_assocGet('paramSpecs GLTi_assocGet('children node))
    TB_assert(eq(length(ps) 9) "9 params")

    foreach(p ps
      TB_assert(eq(length(p) 2) sprintf(nil "%s has 2 elems" nth(0 p)))
    )
    TB_assert(eq(nth(1 nth(0 ps)) 'string) "Str type")
    TB_assert(eq(nth(1 nth(1 ps)) 'int) "Num type")
    TB_assert(eq(nth(1 nth(2 ps)) 'float) "Fl type")
    TB_assert(eq(nth(1 nth(3 ps)) 'boolean) "Bool type")
    TB_assert(eq(nth(1 nth(4 ps)) 'libName) "Lib type")
    TB_assert(eq(nth(1 nth(5 ps)) 'cellName) "Cell type")
    TB_assert(eq(nth(1 nth(6 ps)) 'viewName) "View type")
    TB_assert(eq(nth(1 nth(7 ps)) 'file) "File type")
    TB_assert(eq(nth(1 nth(8 ps)) 'dir) "Dir type")
  )
  TB_report("GLT_litePlugin(nil_defaults)")
)

;; ===================================================================
;; 6. 错误路径 — 包含错误消息校验
;; ===================================================================

procedure(TB_test_litePlugin_errors()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  ;; nil label
  let((ret)
    ret = GLT_litePlugin(nil 'myFunc list())
    TB_assert(eq(car(ret) nil) "nil label → status=nil")
    TB_assert(index(cadr(ret) "label must be a string") "error message for nil label"))

  ;; non-string label
  let((ret)
    ret = GLT_litePlugin(42 'myFunc list())
    TB_assert(eq(car(ret) nil) "integer label → status=nil"))

  ;; bad parent
  let((ret)
    ret = GLT_litePlugin("Test" 'myFunc list() "bad")
    TB_assert(eq(car(ret) nil) "bad parent → status=nil")
    TB_assert(index(cadr(ret) "Invalid parent path") "error message for bad parent"))

  ;; parent blocked by non-submenu item
  GLT_addMenuItem("Block" ?callback 'ignore)
  let((ret)
    ret = GLT_litePlugin("Kid" 'myFunc list() "/Block/")
    TB_assert(eq(car(ret) nil) "blocked → status=nil")
    TB_assert(index(cadr(ret) "not a submenu") "error message for blocked"))

  TB_report("GLT_litePlugin(errors)")
)

;; ===================================================================
;; 7. Callback 格式
;; ===================================================================

procedure(TB_test_litePlugin_callback_format()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  let((ret id node cb cbStr)
    ret = GLT_litePlugin("CbTest" 'myCb list(list("X" 'string "y")))
    id = caddr(ret)
    node = GLTf_findNodeById(
      GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry)) id)
    cb = GLTi_assocGet('callback node)
    TB_assert(listp(cb) "callback is list")
    TB_assert(eq(car(cb) 'GLTf_litePluginCB) "cb[0]=GLTf_litePluginCB")
    TB_assert(GLTi_strEqual(cadr(cb) id) "cb[1]=id")

    cbStr = GLTf_menuBuildCallbackString(cb)
    TB_assert(stringp(cbStr) "callbackStr is string")
    TB_assert(index(cbStr sprintf(nil "%L" 'GLTf_litePluginCB)) "contains func")
    TB_assert(index(cbStr id) "contains id")
  )
  TB_report("GLT_litePlugin(callback_format)")
)

;; ===================================================================
;; 8. GLT_removeMenuItem 可删除 litePlugin
;; ===================================================================

procedure(TB_test_litePlugin_removal()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  let((ret id plugins node)
    ret = GLT_litePlugin("Removable" 'myFunc list(list("X" 'string "x")))
    id = caddr(ret)

    plugins = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    node = GLTf_findNodeById(plugins id)
    TB_assert(neq(node nil) "pre-remove: exists")

    let((delRet) delRet = GLT_removeMenuItem(id)
      TB_assert(eq(car(delRet) t) "removal success"))

    plugins = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    node = GLTf_findNodeById(plugins id)
    TB_assert(eq(node nil) "post-remove: gone")
  )
  TB_report("GLT_litePlugin(removal)")
)

;; ===================================================================
;; 9. litePlugin 与 item + separator 同级混排
;; ===================================================================

procedure(TB_test_litePlugin_mixed_siblings()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  GLT_addMenuItem("Item1" ?parent "/Group/")
  GLT_addMenuItem("" ?type 'separator ?parent "/Group/")
  let((ret)
    ret = GLT_litePlugin("LiteItem" 'myFunc list(list("X" 'string "x")) "/Group/")
    TB_assert(eq(car(ret) t) "lite success"))

  let((children)
    children = GLTi_assocGet('children car(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))))
    TB_assert(eq(length(children) 3) "3 siblings")
    TB_assert(eq(GLTi_assocGet('type car(children)) 'item) "first=item")
    TB_assert(eq(GLTi_assocGet('type cadr(children)) 'separator) "second=separator")
    TB_assert(eq(GLTi_assocGet('type caddr(children)) 'litePlugin) "third=litePlugin"))
  TB_report("GLT_litePlugin(mixed_siblings)")
)

;; ===================================================================
;; 10. parent 等价 — nil / "" / "/" 均为根层级
;; ===================================================================

procedure(TB_test_litePlugin_parent_equiv()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  let((r1 r2 r3)
    r1 = GLT_litePlugin("P1" 'myFunc list() "/")
    r2 = GLT_litePlugin("P2" 'myFunc list() "")
    r3 = GLT_litePlugin("P3" 'myFunc list())
    TB_assert(eq(car(r1) t) "/")
    TB_assert(eq(car(r2) t) "\"\"")
    TB_assert(eq(car(r3) t) "nil")
    TB_assert(GLTi_strStartsWith(caddr(r1) "GLT_Menu_ext_P1") "id from /")
    TB_assert(GLTi_strStartsWith(caddr(r2) "GLT_Menu_ext_P2") "id from \"\"")
    TB_assert(GLTi_strStartsWith(caddr(r3) "GLT_Menu_ext_P3") "id from nil")

    let((plugins)
      plugins = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
      TB_assert(eq(length(plugins) 3) "3 at root"))
  )
  TB_report("GLT_litePlugin(parent_equiv)")
)

;; ===================================================================
;; 11. 文件默认值中 label 清洗
;; ===================================================================

procedure(TB_test_litePlugin_file_sanitize()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  ;; label 含空格 → file 默认路径中替换为 _
  let((ret node ps fDefault)
    ret = GLT_litePlugin("My Tool" 'myFunc list(list("F" 'file)))
    TB_assert(eq(car(ret) t) "success")

    node = GLTf_findNodeById(
      GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry)) caddr(ret))
    ps = GLTi_assocGet('paramSpecs GLTi_assocGet('children node))
    TB_assert(eq(length(nth(0 ps)) 2) "no explicit default")
  )
  ;; label 含特殊字符 → 同
  let((ret2)
    ret2 = GLT_litePlugin("Import/Export" 'myFunc list(list("F" 'file)))
    TB_assert(eq(car(ret2) t) "label with / success")
  )
  TB_report("GLT_litePlugin(file_sanitize)")
)

;; ===================================================================
;; 12. findNodeById 在 plugins 树中的正确性
;; ===================================================================

procedure(TB_test_litePlugin_findNodeById()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  ;; 注册到深层路径
  let((ret1 ret2 node plugins)
    ret1 = GLT_litePlugin("Leaf1" 'myFunc list() "/A/B/")
    ret2 = GLT_litePlugin("Leaf2" 'myFunc list() "/A/C/")

    plugins = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))

    ;; 两个 leaf 都能找到
    node = GLTf_findNodeById(plugins caddr(ret1))
    TB_assert(neq(node nil) "Leaf1 found")
    TB_assert(GLTi_strEqual(GLTi_assocGet('label node) "Leaf1") "Leaf1 label")

    node = GLTf_findNodeById(plugins caddr(ret2))
    TB_assert(neq(node nil) "Leaf2 found")
    TB_assert(GLTi_strEqual(GLTi_assocGet('label node) "Leaf2") "Leaf2 label")

    ;; 不存在的 id
    node = GLTf_findNodeById(plugins "GLT_Menu_ext_noexist")
    TB_assert(eq(node nil) "non-existent not found")
  )
  TB_report("GLT_litePlugin(findNodeById)")
)

;; ===================================================================
;; 13. GLT_addMenuItem 注册 'litePlugin 被拒
;; ===================================================================

procedure(TB_test_litePlugin_type_rejected_by_addMenuItem()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  let((ret)
    ret = GLT_addMenuItem("Test" ?type 'litePlugin)
    TB_assert(eq(car(ret) nil) "addMenuItem rejects 'litePlugin"))
  TB_report("GLT_litePlugin(type_rejected)")
)

;; ===================================================================
;; 主入口
;; ===================================================================

procedure(TB_run_lite_plugin()
  printf("\n########## GLT_litePlugin 测试 ##########\n")
  TB_test_litePlugin_root_item()
  TB_test_litePlugin_nested()
  TB_test_litePlugin_multi_coexist()
  TB_test_litePlugin_all_types()
  TB_test_litePlugin_nil_defaults()
  TB_test_litePlugin_errors()
  TB_test_litePlugin_callback_format()
  TB_test_litePlugin_removal()
  TB_test_litePlugin_mixed_siblings()
  TB_test_litePlugin_parent_equiv()
  TB_test_litePlugin_file_sanitize()
  TB_test_litePlugin_findNodeById()
  TB_test_litePlugin_type_rejected_by_addMenuItem()
  printf("\n")
)

TB_run_lite_plugin()
