;; ===================================================================
;; nanotest_lite_plugin.il — GLT_litePlugin 轻量插件测试
;;
;; 覆盖: registration/spec/node-structure/callback/removal/error-paths/auto-default
;; 依赖: GL_Tools tb 环境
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
unless(boundp('GLTf_menuBuildNode)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_menu.il"))
)
unless(boundp('GLTf_findNodeById)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_ext_interface.il"))
)
unless(boundp('GLT_litePlugin)
  loadi(strcat(GLT_tb_envRoot "/src/plugins/GLT_lite_plugin.il"))
)

;; ===== 测试回调桩 =====

procedure(TB_lp_dummyCb(name count @optional flag)
  printf("TB_lp_dummyCb called: %L %L %L\n" name count flag)
)


;; ===================================================================
;; 测试 1: 基础注册 — 根层级
;; ===================================================================

procedure(TB_test_litePlugin_root_item()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  let((ret id plugins node children ps)
    ret = GLT_litePlugin("MyTool" 'TB_lp_dummyCb
      list(list("Name" 'string "hello") list("Count" 'int 10)))
    ;; 返回值
    TB_assert(eq(car(ret) t) "status=t")
    TB_assert(GLTi_strEqual(cadr(ret) "") "info empty")
    id = caddr(ret)
    TB_assert(GLTi_strStartsWith(id "GLT_Menu_ext_MyTool") "id starts with prefix")
    TB_assert(GLTi_strEndsWith(id "MyTool") "id ends with label")

    ;; node 在 plugins 中
    plugins = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    TB_assert(eq(length(plugins) 1) "1 item in plugins")
    node = car(plugins)
    TB_assert(GLTi_strEqual(GLTi_assocGet('id node) id) "node id matches")
    TB_assert(eq(GLTi_assocGet('type node) 'litePlugin) "type = litePlugin")
    TB_assert(GLTi_strEqual(GLTi_assocGet('label node) "MyTool") "label = MyTool")
    TB_assert(eq(GLTi_assocGet('enabled node) t) "enabled = t")
    TB_assert(neq(GLTi_assocGet('children node) nil) "children not nil (holds spec)")

    ;; 重新获取正确的 node（上面用的是 car(plugins) 直接拿）
    node = GLTf_findNodeById(plugins id)
    TB_assert(neq(node nil) "findNodeById returns node")
    children = GLTi_assocGet('children node)
    TB_assert(neq(children nil) "children not nil (holds spec)")
    TB_assert(eq(GLTi_assocGet('funcName children) 'TB_lp_dummyCb) "funcName = TB_lp_dummyCb")
    ps = GLTi_assocGet('paramSpecs children)
    TB_assert(eq(length(ps) 2) "2 params")
    TB_assert(GLTi_strEqual(nth(0 car(ps)) "Name") "param[0].label = Name")
    TB_assert(eq(nth(1 car(ps)) 'string) "param[0].type = string")
    TB_assert(GLTi_strEqual(nth(2 car(ps)) "hello") "param[0].default = hello")
    TB_assert(GLTi_strEqual(nth(0 cadr(ps)) "Count") "param[1].label = Count")
    TB_assert(eq(nth(1 cadr(ps)) 'int) "param[1].type = int")
    TB_assert(eq(nth(2 cadr(ps)) 10) "param[1].default = 10")
  )
  TB_report("GLT_litePlugin(root_item)")
)


;; ===================================================================
;; 测试 2: 嵌套路径 — 自动创建中间 submenu
;; ===================================================================

procedure(TB_test_litePlugin_nested()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  let((ret id plugins aNode bNode leaf)
    ret = GLT_litePlugin("DeepTool" 'TB_lp_dummyCb
      list(list("Input" 'string ""))
      "/A/B/")
    TB_assert(eq(car(ret) t) "nest → success")
    id = caddr(ret)
    TB_assert(GLTi_strStartsWith(id "GLT_Menu_ext_A_B_DeepTool") "id reflects path")

    plugins = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    TB_assert(eq(length(plugins) 1) "1 submenu at root")
    aNode = car(plugins)
    TB_assert(GLTi_strEqual(GLTi_assocGet('label aNode) "A") "A label")
    TB_assert(eq(GLTi_assocGet('type aNode) 'submenu) "A type = submenu")
    bNode = car(GLTi_assocGet('children aNode))
    TB_assert(GLTi_strEqual(GLTi_assocGet('label bNode) "B") "B label")
    TB_assert(eq(GLTi_assocGet('type bNode) 'submenu) "B type = submenu")
    leaf = car(GLTi_assocGet('children bNode))
    TB_assert(eq(GLTi_assocGet('type leaf) 'litePlugin) "leaf type = litePlugin")
    TB_assert(GLTi_strEqual(GLTi_assocGet('id leaf) id) "leaf id matches")
  )
  TB_report("GLT_litePlugin(nested)")
)


;; ===================================================================
;; 测试 3: 多个 plugin 共存 — label 相同、parent 不同
;; ===================================================================

procedure(TB_test_litePlugin_multi_coexist()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  let((r1 id1 r2 id2 plugins)
    r1 = GLT_litePlugin("Export" 'TB_lp_dummyCb
      list(list("Name" 'string "t"))
      "/Tools/")
    r2 = GLT_litePlugin("Export" 'TB_lp_dummyCb
      list(list("Path" 'string "i"))
      "/Import/")
    TB_assert(eq(car(r1) t) "A under Tools → success")
    TB_assert(eq(car(r2) t) "B under Import → success")
    id1 = caddr(r1)
    id2 = caddr(r2)
    TB_assert(!GLTi_strEqual(id1 id2) "ids differ")
    TB_assert(index(id1 "Tools_Export") "id1 contains Tools_Export")
    TB_assert(index(id2 "Import_Export") "id2 contains Import_Export")

    plugins = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    TB_assert(eq(length(plugins) 2) "2 submenus at root")
  )
  TB_report("GLT_litePlugin(multi_coexist)")
)


;; ===================================================================
;; 测试 4: 所有 9 种 type 的 spec 正确存储
;; ===================================================================

procedure(TB_test_litePlugin_all_types()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  let((ret id node ps)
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
    TB_assert(eq(car(ret) t) "all types → success")

    node = GLTf_findNodeById(
      GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry)) caddr(ret))
    ps = GLTi_assocGet('paramSpecs GLTi_assocGet('children node))
    TB_assert(eq(length(ps) 9) "9 params")

    TB_assert(GLTi_strEqual(nth(0 car(ps)) "S") "S label")
    TB_assert(eq(nth(1 car(ps)) 'string) "S type")
    TB_assert(GLTi_strEqual(nth(2 car(ps)) "a") "S default")

    TB_assert(eq(nth(1 nth(1 ps)) 'int) "I type")
    TB_assert(eq(nth(2 nth(1 ps)) 42) "I default")

    TB_assert(eq(nth(1 nth(2 ps)) 'float) "F type")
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
    TB_assert(GLTi_strEndsWith(nth(2 nth(7 ps)) "a.il") "Fi default ends with a.il")

    TB_assert(eq(nth(1 nth(8 ps)) 'dir) "Di type")
    TB_assert(GLTi_strEndsWith(nth(2 nth(8 ps)) "/") "Di default ends with /")
  )
  TB_report("GLT_litePlugin(all_types)")
)


;; ===================================================================
;; 测试 5: default=nil 时 spec 只含 2 个元素（无 default 字段）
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
    TB_assert(eq(car(ret) t) "nil defaults → success")

    node = GLTf_findNodeById(
      GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry)) caddr(ret))
    ps = GLTi_assocGet('paramSpecs GLTi_assocGet('children node))
    TB_assert(eq(length(ps) 9) "9 params")

    ;; 所有 paramSpec 只有 2 个元素（label + type），无 default
    foreach(p ps
      TB_assert(eq(length(p) 2) sprintf(nil "%s has 2 elems (nil default)" nth(0 p)))

    TB_assert(eq(nth(1 nth(0 ps)) 'string)  "Str type")
    TB_assert(eq(nth(1 nth(1 ps)) 'int)     "Num type")
    TB_assert(eq(nth(1 nth(2 ps)) 'float)   "Fl type")
    TB_assert(eq(nth(1 nth(3 ps)) 'boolean) "Bool type")
    TB_assert(eq(nth(1 nth(4 ps)) 'libName) "Lib type")
    TB_assert(eq(nth(1 nth(5 ps)) 'cellName) "Cell type")
    TB_assert(eq(nth(1 nth(6 ps)) 'viewName) "View type")
    TB_assert(eq(nth(1 nth(7 ps)) 'file)    "File type")
    TB_assert(eq(nth(1 nth(8 ps)) 'dir)     "Dir type")
    )
  )
  TB_report("GLT_litePlugin(nil_defaults)")
)


;; ===================================================================
;; 测试 6: 错误路径
;; ===================================================================

procedure(TB_test_litePlugin_errors()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  ;; nil label
  let((ret)
    ret = GLT_litePlugin(nil 'myFunc list())
    TB_assert(eq(car(ret) nil) "nil label → nil"))

  ;; non-string label
  let((ret)
    ret = GLT_litePlugin(42 'myFunc list())
    TB_assert(eq(car(ret) nil) "integer label → nil"))

  ;; illegal parent format — GLTf_parseParentPath returns 'error
  let((ret)
    ret = GLT_litePlugin("Test" 'myFunc list() "bad")
    TB_assert(eq(car(ret) nil) "bad parent → nil"))

  ;; non-submenu parent — ensurePathExists returns nil status
  let((regBefore)
    regBefore = GLTv_registry)
  ;; register an item to block the path
  ;; we need GLT_addMenuItem loaded
  let((addRet)
    addRet = GLT_addMenuItem("Block" ?callback 'ignore))
  let((ret)
    ret = GLT_litePlugin("Kid" 'myFunc list() "/Block/")
    TB_assert(eq(car(ret) nil) "blocked by item → nil"))

  TB_report("GLT_litePlugin(errors)")
)


;; ===================================================================
;; 测试 7: Callback 格式 — list 格式正确，可转为 string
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
;; 测试 8: GLT_removeMenuItem 可删除 litePlugin node
;; ===================================================================

procedure(TB_test_litePlugin_removal()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  let((ret id)
    ret = GLT_litePlugin("Removable" 'myFunc list(list("X" 'string "x")))
    id = caddr(ret)
    ;; 删除前 node 存在
    let((node plugins)
      plugins = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
      node = GLTf_findNodeById(plugins id)
      TB_assert(neq(node nil) "pre-remove: node found"))

    let((delRet)
      delRet = GLT_removeMenuItem(id)
      TB_assert(eq(car(delRet) t) "removal → success"))

    ;; 删除后 node 不存在
    let((node plugins)
      plugins = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
      node = GLTf_findNodeById(plugins id)
      TB_assert(eq(node nil) "post-remove: node gone"))
  )
  TB_report("GLT_litePlugin(removal)")
)


;; ===================================================================
;; 测试 9: litePlugin 共存于已有 item 和 separator 的同级
;; ===================================================================

procedure(TB_test_litePlugin_mixed_siblings()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(
    list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  ;; /Group/ 下混排: item + separator + litePlugin
  GLT_addMenuItem("Item1" ?parent "/Group/")
  GLT_addMenuItem("" ?type 'separator ?parent "/Group/")
  let((ret)
    ret = GLT_litePlugin("LiteItem" 'myFunc list(list("X" 'string "x")) "/Group/")
    TB_assert(eq(car(ret) t) "lite side by side → success"))

  ;; 验证排序: item1, separator, liteItem
  let((children)
    children = GLTi_assocGet('children car(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))))
    TB_assert(eq(length(children) 3) "3 children under Group")
    TB_assert(GLTi_strEqual(GLTi_assocGet('label car(children)) "Item1") "first=Item1")
    TB_assert(eq(GLTi_assocGet('type cadr(children)) 'separator) "second=separator")
    TB_assert(eq(GLTi_assocGet('type caddr(children)) 'litePlugin) "third=litePlugin"))
  TB_report("GLT_litePlugin(mixed_siblings)")
)


;; ===================================================================
;; 测试 10: parent 等价 — nil, "", "/" 均为根层级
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
    TB_assert(eq(car(r1) t) "/ → root")
    TB_assert(eq(car(r2) t) "\"\" → root")
    TB_assert(eq(car(r3) t) "nil → root")
    TB_assert(GLTi_strStartsWith(caddr(r1) "GLT_Menu_ext_P1") "id from /")
    TB_assert(GLTi_strStartsWith(caddr(r2) "GLT_Menu_ext_P2") "id from \"\"")
    TB_assert(GLTi_strStartsWith(caddr(r3) "GLT_Menu_ext_P3") "id from nil")
    ;; 三者同在根层级
    let((plugins)
      plugins = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
      TB_assert(eq(length(plugins) 3) "3 at root"))
  )
  TB_report("GLT_litePlugin(parent_equiv)")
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
  printf("\n")
)

TB_run_lite_plugin()
