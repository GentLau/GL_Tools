;; ===================================================================
;; f_lite_plugin_tb.il — GLT_litePlugin 声明式框架、viewTypes 与校验测试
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
unless(boundp('GLTi_pathNormalizeDir)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_path.il"))
)
unless(boundp('GLTi_writeLog)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_log.il"))
)
unless(boundp('GLTi_readFileContent)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_file_io.il"))
)
unless(boundp('GLTf_menuBuildNode)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_menu.il"))
)
unless(boundp('GLT_addMenuItem)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_ext_interface.il"))
)
unless(boundp('GLT_litePlugin)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_lite_plugin.il"))
)

TB_cb_marker_value = nil

;; ===================================================================
;; GLT_litePlugin 测试
;; ===================================================================

procedure(TB_lp_dummyCb(name count @optional flag)
  printf("TB_lp_dummyCb called: %L %L %L\n" name count flag)
)

;; Helper for callback execution tests — 设置 flag 以验证回调被触发
procedure(TB_cb_marker(val)
  TB_cb_marker_value = val
)

procedure(TB_cb_marker_sym()
  TB_cb_marker_value = 'sym_ok
)

procedure(TB_test_litePlugin_root_item()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  let((ret id plugins node children)
    ret = GLT_litePlugin("MyTool" 'TB_lp_dummyCb list(list("Name" 'string "hello") list("Count" 'int 10)))
    TB_assert(eq(car(ret) t) "lite: status=t")
    TB_assert(GLTi_strEqual(cadr(ret) "") "lite: info empty")
    id = caddr(ret)
    TB_assert(GLTi_strStartsWith(id "GLT_Menu_ext_MyTool") "lite: id prefix")
    plugins = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    node = car(plugins)
    TB_assert(eq(GLTi_assocGet('type node) 'litePlugin) "lite: type=litePlugin")
    TB_assert(neq(GLTi_assocGet('children node) nil) "lite: children holds spec")
    children = GLTi_assocGet('children node)
    TB_assert(eq(GLTi_assocGet('funcName children) 'TB_lp_dummyCb) "lite: funcName stored")
    TB_assert(eq(length(GLTi_assocGet('paramSpecs children)) 2) "lite: 2 params")
  )
  TB_report("GLT_litePlugin(root_item)")
)

procedure(TB_test_litePlugin_nested()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  let((ret plugins leaf)
    ret = GLT_litePlugin("DeepTool" 'TB_lp_dummyCb list(list("Input" 'string "")) "/A/B/")
    TB_assert(eq(car(ret) t) "lite: nested success")
    TB_assert(GLTi_strStartsWith(caddr(ret) "GLT_Menu_ext_A_B_DeepTool") "lite: id reflects path")
    plugins = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    leaf = car(GLTi_assocGet('children car(GLTi_assocGet('children car(plugins)))))
    TB_assert(eq(GLTi_assocGet('type leaf) 'litePlugin) "lite: leaf is litePlugin")
  )
  TB_report("GLT_litePlugin(nested)")
)

procedure(TB_test_litePlugin_multi_coexist()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  let((r1 r2 plugins)
    r1 = GLT_litePlugin("Export" 'TB_lp_dummyCb list(list("N" 'string "t")) "/Tools/")
    r2 = GLT_litePlugin("Export" 'TB_lp_dummyCb list(list("P" 'string "i")) "/Import/")
    TB_assert(eq(car(r1) t) "lite: A success")
    TB_assert(eq(car(r2) t) "lite: B success")
    TB_assert(!GLTi_strEqual(caddr(r1) caddr(r2)) "lite: ids differ")
    plugins = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    TB_assert(eq(length(plugins) 2) "lite: 2 submenus")
  )
  TB_report("GLT_litePlugin(multi_coexist)")
)

procedure(TB_test_litePlugin_all_types()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  let((ret node ps id form fieldSyms f)
    ret = GLT_litePlugin("AllTypes" 'TB_lp_dummyCb list(
      list("S" 'string "a") list("I" 'int 42) list("F" 'float 3.14) list("B" 'boolean t)
      list("LN" 'libName "basic") list("CN" 'cellName "nand2") list("VN" 'viewName "layout")
      list("Fi" 'file "/share/user/a.il") list("Di" 'dir "/share/user/")))
    TB_assert(eq(car(ret) t) "lite: all types success")
    node = GLTf_findNodeById(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry)) caddr(ret))
    ps = GLTi_assocGet('paramSpecs GLTi_assocGet('children node))
    TB_assert(eq(length(ps) 9) "lite: 9 params")
    TB_assert(GLTi_strEqual(nth(2 car(ps)) "a") "lite: string default")
    TB_assert(eq(nth(2 nth(1 ps)) 42) "lite: int default")
    TB_assert(lessp(abs(nth(2 nth(2 ps)) - 3.14) 0.001) "lite: float default")
    TB_assert(eq(nth(2 nth(3 ps)) t) "lite: boolean default")
    TB_assert(GLTi_strEqual(nth(2 nth(4 ps)) "basic") "lite: libName default")
    TB_assert(GLTi_strEndsWith(nth(2 nth(7 ps)) "a.il") "lite: file default")
    TB_assert(GLTi_strEndsWith(nth(2 nth(8 ps)) "/") "lite: dir default")
  )
  TB_report("GLT_litePlugin(all_types)")
)

procedure(TB_test_litePlugin_nil_defaults()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  let((ret node ps)
    ret = GLT_litePlugin("NilDefaults" 'TB_lp_dummyCb list(
      list("Str" 'string) list("Num" 'int) list("Fl" 'float) list("Bool" 'boolean)
      list("Lib" 'libName) list("Cell" 'cellName) list("View" 'viewName)
      list("File" 'file) list("Dir" 'dir)))
    TB_assert(eq(car(ret) t) "lite: nil defaults success")
    node = GLTf_findNodeById(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry)) caddr(ret))
    ps = GLTi_assocGet('paramSpecs GLTi_assocGet('children node))
    TB_assert(eq(length(ps) 9) "lite: 9 params (nil defaults)")
    foreach(p ps TB_assert(eq(length(p) 2) sprintf(nil "lite: %s has 2 elems" nth(0 p))))
    id = caddr(ret)
    form = GLTf_litePlugin_createForm(id list("NilDefaults" 'TB_lp_dummyCb ps))
    fieldSyms = form->GLT_liteFieldSyms
    f = get(form nth(7 fieldSyms))
    TB_assert(GLTi_strEqual(f->value "") "lite: file default empty")
    f = get(form nth(8 fieldSyms))
    TB_assert(GLTi_strEqual(f->value "./") "lite: dir default ./")
  )
  TB_report("GLT_litePlugin(nil_defaults)")
)

procedure(TB_test_litePlugin_errors()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  let((ret)
    ret = GLT_litePlugin(nil 'myFunc list())
    TB_assert(eq(car(ret) nil) "lite: nil label rejected")
    TB_assert(index(cadr(ret) "label must be a string") "lite: nil label error msg"))
  let((ret)
    ret = GLT_litePlugin("Test" 'myFunc list() "//")
    TB_assert(eq(car(ret) nil) "lite: bad parent rejected")
    TB_assert(index(cadr(ret) "Invalid parent path") "lite: bad parent error msg"))
  GLT_addMenuItem("Block" ?callback 'ignore)
  let((ret)
    ret = GLT_litePlugin("Kid" 'myFunc list() "/Block/")
    TB_assert(eq(car(ret) nil) "lite: blocked rejected")
    TB_assert(index(cadr(ret) "not a submenu") "lite: blocked error msg"))
  TB_report("GLT_litePlugin(errors)")
)

procedure(TB_test_litePlugin_callback_format()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  let((ret id node cb cbStr)
    ret = GLT_litePlugin("CbTest" 'myCb list(list("X" 'string "y")))
    id = caddr(ret)
    node = GLTf_findNodeById(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry)) id)
    cb = GLTi_assocGet('callback node)
    TB_assert(listp(cb) "lite: callback is list")
    TB_assert(eq(car(cb) 'GLTf_litePluginCB) "lite: cb[0]=GLTf_litePluginCB")
    TB_assert(GLTi_strEqual(cadr(cb) id) "lite: cb[1]=id")
    cbStr = GLTf_menuBuildCallbackString(cb)
    TB_assert(stringp(cbStr) "lite: callbackStr is string")
  )
  TB_report("GLT_litePlugin(callback_format)")
)

procedure(TB_test_litePlugin_removal()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  let((ret id plugins node)
    ret = GLT_litePlugin("Removable" 'myFunc list(list("X" 'string "x")))
    id = caddr(ret)
    plugins = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    node = GLTf_findNodeById(plugins id)
    TB_assert(neq(node nil) "lite: pre-remove exists")
    let((delRet) delRet = GLT_removeMenuItem(id)
      TB_assert(eq(car(delRet) t) "lite: removal success"))
    plugins = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    node = GLTf_findNodeById(plugins id)
    TB_assert(eq(node nil) "lite: post-remove gone")
  )
  TB_report("GLT_litePlugin(removal)")
)

procedure(TB_test_litePlugin_mixed_siblings()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  GLT_addMenuItem("Item1" ?parent "/Group/")
  GLT_addMenuItem("" ?type 'separator ?parent "/Group/")
  GLT_litePlugin("LiteItem" 'myFunc list(list("X" 'string "x")) "/Group/")
  let((children)
    children = GLTi_assocGet('children car(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))))
    TB_assert(eq(length(children) 3) "lite: 3 siblings")
    TB_assert(eq(GLTi_assocGet('type car(children)) 'item) "lite: first=item")
    TB_assert(eq(GLTi_assocGet('type cadr(children)) 'separator) "lite: second=separator")
    TB_assert(eq(GLTi_assocGet('type caddr(children)) 'litePlugin) "lite: third=litePlugin"))
  TB_report("GLT_litePlugin(mixed_siblings)")
)

procedure(TB_test_litePlugin_parent_equiv()
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))
  let((r1 r2 r3)
    r1 = GLT_litePlugin("P1" 'myFunc list() "/")
    r2 = GLT_litePlugin("P2" 'myFunc list() "")
    r3 = GLT_litePlugin("P3" 'myFunc list())
    TB_assert(eq(car(r1) t) "lite: / root")
    TB_assert(eq(car(r2) t) "lite: \"\" root")
    TB_assert(eq(car(r3) t) "lite: nil root")
    let((plugins)
      plugins = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
      TB_assert(eq(length(plugins) 3) "lite: 3 at root"))
  )
  TB_report("GLT_litePlugin(parent_equiv)")
)

;; litePlugin 联动测试 — 模拟菜单点击触发 GLTf_litePluginCB
procedure(TB_test_litePlugin_callback_click()
  printf("--- TB_test_litePlugin_callback_click ---\n")
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  ; 使用简单 string 参数，最小化 HI 依赖（hiCreateStringField 兼容性最好）
  let((ret id node cb cbStr form)
    ret = GLT_litePlugin("ClickTest" 'myFunc list(list("Name" 'string "hello")))
    TB_assert(eq(car(ret) t) "registered")
    id = caddr(ret)
    node = GLTf_findNodeById(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry)) id)
    TB_assert(neq(node nil) "node found in registry")

    ; 验证 forms table 初始为空
    TB_assert(eq(GLTv_litePluginForms[id] nil) "form not yet cached before click")

    ; 模拟 HI 完整点击链：
    ;   callback = list('GLTf_litePluginCB id)
    ;   → GLTf_menuBuildCallbackString(callback) → "GLTf_litePluginCB(\"id\")"
    ;   → HI evalstring(that) → GLTf_litePluginCB(id)
    ; 裸调：失败即报 Error 信号（tb 禁止 errset 保护，见 CHANGELOG V0.8Beta）
    cb = GLTi_assocGet('callback node)
    TB_assert(listp(cb) "litePlugin callback is list")
    TB_assert(eq(car(cb) 'GLTf_litePluginCB) "litePlugin cb[0]=GLTf_litePluginCB")
    cbStr = GLTf_menuBuildCallbackString(cb)
    TB_assert(stringp(cbStr) "callback → string")
    TB_assert(index(cbStr "GLTf_litePluginCB") "string contains GLTf_litePluginCB")
    TB_assert(index(cbStr id) "string contains node id")
    evalstring(cbStr)

    ; 验证表单已缓存（该链在 -nographE 下已验证可建，失败即 bug）
    form = GLTv_litePluginForms[id]
    TB_assert(neq(form nil) "form cached after first click")
    ; 第二次点击 → 应复用缓存表单
    evalstring(cbStr)
    TB_assert(eq(GLTv_litePluginForms[id] form) "second click reuses cached form")
  )

  TB_report("GLT_litePlugin(callback_click)")
)

;; P-005 复验（2026-12-16）：在 wsl-gent 的 `virtuoso -nographE` + Xvfb 下，
;; ddHi*ComboField 创建、表单实例化、ddHiLinkFields、hiDisplayForm 与 items/filter 读取均正常；
;; 原 TB_interactive 门控会把"环境不可用"与"代码错误"混为一谈（见问题记录 #11），现改为无条件执行，
;; 任何失败直接以 Error/FAIL 暴露。调研证据见
;; report/P-005_调研报告_GLT_litePlugin视图类型与数值校验.md §3.3。

;; 关键字回归测试：?libName/?cellName 不存在于官方 API（HI 实测拒绝，见问题记录 #11）。
;; 基线裸调（失败即报 Error 信号暴露）；非法关键字属"专门注入的错误"，
;; 用 errset 捕获并断言被拒——是规则允许的 errset 用法。
;; 若未来 Cadence 版本静默接受这些关键字，此断言 FAIL 提醒重新评估。
procedure(TB_test_litePlugin_combo_kw_probe()
  printf("--- TB_test_litePlugin_combo_kw_probe ---\n")
  TB_reset()
  let((baseCell kwCell baseView kwView)
    baseCell = ddHiCreateCellComboField(?name 'TB_kw_cellBase ?prompt "Cell" ?value "" ?defValue "")
    kwCell   = errset(ddHiCreateCellComboField(?name 'TB_kw_cellKw ?prompt "Cell" ?value "" ?defValue ""
                  ?libName 'TB_kw_libRef) nil)
    baseView = ddHiCreateViewComboField(?name 'TB_kw_viewBase ?prompt "View" ?value "" ?defValue "")
    kwView   = errset(ddHiCreateViewComboField(?name 'TB_kw_viewKw ?prompt "View" ?value "" ?defValue ""
                  ?libName 'TB_kw_libRef ?cellName 'TB_kw_cellRef) nil)
    TB_assert(neq(baseCell nil) "cell combo baseline created")
    TB_assert(eq(kwCell nil) "?libName rejected — keyword not in official API")
    TB_assert(neq(baseView nil) "view combo baseline created")
    TB_assert(eq(kwView nil) "?libName/?cellName rejected — keywords not in official API")
  )
  TB_report("GLT_litePlugin(combo_kw_probe)")
)

;; createForm 全类型遍历：逐一走 GLTf_litePlugin_createForm 的每个参数分支。
;; 裸调、无 errset——失败即报 Error 信号暴露。
;; 全部类型（含 libName/cellName/viewName）在 -nographE + Xvfb 下已复验可建表单（P-005），无条件断言。
procedure(TB_test_litePlugin_form_all_types()
  printf("--- TB_test_litePlugin_form_all_types ---\n")
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  ;; 1. 非 combo 类型 — 无条件裸调断言
  let((plainTypes ret id spec form fieldSyms label)
    plainTypes = list(
      list("S" 'string "a")
      list("I" 'int 42)
      list("F" 'float 3.14)
      list("B" 'boolean t)
      list("Fi" 'file "/tmp/plain.il")
      list("Di" 'dir "/tmp/")
    )
    foreach(pt plainTypes
      label = sprintf(nil "FT_%L" nth(1 pt))
      ret = GLT_litePlugin(label 'TB_lp_dummyCb list(pt))
      id = caddr(ret)
      spec = list(label 'TB_lp_dummyCb list(pt))
      form = GLTf_litePlugin_createForm(id spec)
      fieldSyms = form->GLT_liteFieldSyms
      TB_assert(eq(length(fieldSyms) 1) sprintf(nil "type %L: 1 fieldSym" nth(1 pt)))
      TB_assert(neq(get(form car(fieldSyms)) nil) sprintf(nil "type %L: param field created" nth(1 pt)))
      TB_assert(neq(get(form 'funcField) nil) "func field created")
      TB_assert(neq(get(form 'runBtn) nil) "run button created")
    )
  )

  ;; 2. combo 类型 — 无条件裸调断言
  let((comboSpecs ret id spec form fieldSyms idx)
    comboSpecs = list(
      list("FT_CellOnly"    list(list("Cell" 'cellName)))
      list("FT_ViewOnly"    list(list("View" 'viewName)))
      list("FT_LibCell"     list(list("Lib" 'libName) list("Cell" 'cellName)))
      list("FT_LibCellView" list(list("Lib" 'libName) list("Cell" 'cellName) list("View" 'viewName)))
      list("FT_RevOrder"    list(list("Cell" 'cellName) list("Lib" 'libName)))  ; 声明顺序颠倒
    )
    foreach(cs comboSpecs
      ret = GLT_litePlugin(nth(0 cs) 'TB_lp_dummyCb nth(1 cs))
      id = caddr(ret)
      spec = list(nth(0 cs) 'TB_lp_dummyCb nth(1 cs))
      form = GLTf_litePlugin_createForm(id spec)
      fieldSyms = form->GLT_liteFieldSyms
      TB_assert(eq(length(fieldSyms) length(nth(1 cs)))
        sprintf(nil "%s: fieldSym count matches declared params" nth(0 cs)))
      idx = 0
      foreach(ps nth(1 cs)
        TB_assert(neq(get(form nth(idx fieldSyms)) nil)
          sprintf(nil "%s: param field %d exists" nth(0 cs) idx))
        idx = idx + 1
      )
    )
  )

  ;; 3. boolean 缺省 nil 必须可建表单（P-013 实机回归）
  let((ret id spec form field)
    ret = GLT_litePlugin("FT_BoolNil" 'TB_lp_dummyCb list(list("B" 'boolean nil)))
    id = caddr(ret)
    spec = list("FT_BoolNil" 'TB_lp_dummyCb list(list("B" 'boolean nil)))
    form = GLTf_litePlugin_createForm(id spec)
    field = form->GLT_lp_0
    TB_assert(neq(field nil) "boolean nil default field created")
    TB_assert(eq(field->value nil) "boolean nil default value nil")
  )
  TB_report("GLT_litePlugin(form_all_types)")
)

;; 验证 combo 联动：自动插入筛选项 + fieldSyms 不含 auto 字段。
;; 裸调、无 errset，无条件执行（P-005 复验无头可用）。
;; 旧版用 errset+NOTE 跳过把"环境不可用"与"代码错误"混为一谈，
;; 掩盖了 ?libName/?cellName 不存在于官方 API 的 bug（V0.9Beta问题记录 #11）。
procedure(TB_test_litePlugin_combo_linking()
  printf("--- TB_test_litePlugin_combo_linking ---\n")
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  ;; 1. 只有 cellName → 自动插入 libName
  let((ret id spec form fieldSyms)
    ret = GLT_litePlugin("CellOnly" 'myFunc list(list("Cell" 'cellName)))
    id = caddr(ret)
    spec = list("CellOnly" 'myFunc list(list("Cell" 'cellName)))
    form = GLTf_litePlugin_createForm(id spec)
    fieldSyms = form->GLT_liteFieldSyms
    TB_assert(eq(length(fieldSyms) 1) "1 param → 1 fieldSym")
    TB_assert(!member('GLT_lp_lib_auto fieldSyms) "auto-lib NOT in fieldSyms")
    TB_assert(neq(get(form 'GLT_lp_lib_auto) nil) "auto-lib field exists on form")
  )

  ;; 2. 只有 viewName → 自动插入 libName + cellName
  let((ret id spec form fieldSyms)
    ret = GLT_litePlugin("ViewOnly" 'myFunc list(list("View" 'viewName)))
    id = caddr(ret)
    spec = list("ViewOnly" 'myFunc list(list("View" 'viewName)))
    form = GLTf_litePlugin_createForm(id spec)
    fieldSyms = form->GLT_liteFieldSyms
    TB_assert(eq(length(fieldSyms) 1) "1 param → 1 fieldSym")
    TB_assert(!member('GLT_lp_lib_auto fieldSyms) "auto-lib NOT in fieldSyms")
    TB_assert(!member('GLT_lp_cell_auto fieldSyms) "auto-cell NOT in fieldSyms")
    TB_assert(neq(get(form 'GLT_lp_lib_auto) nil) "auto-lib field exists on form")
    TB_assert(neq(get(form 'GLT_lp_cell_auto) nil) "auto-cell field exists on form")
  )

  ;; 3. libName + cellName → 不插入 auto 字段
  let((ret id spec form fieldSyms)
    ret = GLT_litePlugin("LibAndCell" 'myFunc list(list("Lib" 'libName) list("Cell" 'cellName)))
    id = caddr(ret)
    spec = list("LibAndCell" 'myFunc list(list("Lib" 'libName) list("Cell" 'cellName)))
    form = GLTf_litePlugin_createForm(id spec)
    fieldSyms = form->GLT_liteFieldSyms
    TB_assert(eq(length(fieldSyms) 2) "2 params → 2 fieldSyms")
    TB_assert(!member('GLT_lp_lib_auto fieldSyms) "no auto-lib when user provides libName")
    TB_assert(!member('GLT_lp_cell_auto fieldSyms) "no auto-cell when user provides cellName")
    TB_assert(member(car(fieldSyms) fieldSyms) "user lib fieldSym present")
    TB_assert(member(cadr(fieldSyms) fieldSyms) "user cell fieldSym present")
  )

  TB_report("GLT_litePlugin(combo_linking)")
)

;; litePlugin reload — id 稳定 + 表单缓存清理
procedure(TB_test_litePlugin_reload_id_stable()
  printf("--- TB_test_litePlugin_reload_id_stable ---\n")
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  ;; 1. 根层级 reload → id 不变
  let((r1 id1 r2 id2)
    r1 = GLT_litePlugin("StableLP" 'myFunc list(list("X" 'string "a")))
    id1 = caddr(r1)
    TB_assert(eq(car(r1) t) "first register OK")
    r2 = GLT_litePlugin("StableLP" 'myFunc list(list("X" 'string "b")))
    id2 = caddr(r2)
    TB_assert(eq(car(r2) t) "reload OK")
    TB_assert(GLTi_strEqual(id1 id2) "litePlugin reload root → id unchanged")
  )

  ;; 2. 嵌套 reload → id 不变
  let((r1 id1 r2 id2)
    r1 = GLT_litePlugin("NestedLP" 'myFunc list(list("Y" 'string)) "/Group/")
    id1 = caddr(r1)
    r2 = GLT_litePlugin("NestedLP" 'myFunc list(list("Y" 'string "c")) "/Group/")
    id2 = caddr(r2)
    TB_assert(GLTi_strEqual(id1 id2) "litePlugin reload nested → id unchanged")
  )

  ;; 3. 多次 reload → id 始终不变
  let((r1 id1 r3 id3)
    r1 = GLT_litePlugin("MultiLP" 'myFunc list())
    id1 = caddr(r1)
    GLT_litePlugin("MultiLP" 'myFunc list(list("A" 'string)))
    r3 = GLT_litePlugin("MultiLP" 'myFunc list(list("B" 'int 1)))
    id3 = caddr(r3)
    TB_assert(GLTi_strEqual(id1 id3) "litePlugin 3x reload → id still unchanged")
  )

  TB_report("GLT_litePlugin(reload_id_stable)")
)

;; ===================================================================
;; P-005 回归：参数声明校验 / viewTypes / 数值严格校验 / 表单缓存失效
;; ===================================================================

;; Run 校验目标函数：记录调用次数与实参
TB_lpTarget_callCount = 0
TB_lpTarget_lastArgs = nil
procedure(TB_lpTarget(@optional a b)
  TB_lpTarget_callCount = TB_lpTarget_callCount + 1
  TB_lpTarget_lastArgs = list(a b)
  t
)

;; 断言非法 paramSpecs 被注册阶段拒绝，且错误信息包含指定片段
procedure(TB_litePlugin_assertSpecRejected(desc label funcName paramSpecs errSubstr)
  let((ret)
    ret = GLT_litePlugin(label funcName paramSpecs)
    TB_assert(eq(car(ret) nil) sprintf(nil "%s: rejected" desc))
    TB_assert(index(cadr(ret) errSubstr) sprintf(nil "%s: error contains '%s'" desc errSubstr))
  )
)

procedure(TB_test_litePlugin_registration_validation()
  printf("--- TB_test_litePlugin_registration_validation ---\n")
  TB_reset()
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  GLTv_config = list(list('logConfig list(list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  ;; 1. 非法 paramSpecs / options / 默认值 → 注册阶段拒绝
  TB_litePlugin_assertSpecRejected("paramSpecs not list" "BadPS" 'TB_lp_dummyCb 123
    "paramSpecs must be a list")
  TB_litePlugin_assertSpecRejected("spec entry not list" "BadEntryPS" 'TB_lp_dummyCb list("notalist")
    "must be a list")
  TB_litePlugin_assertSpecRejected("prompt label not string" "BadLabelPS" 'TB_lp_dummyCb
    list(list(123 'string)) "prompt label must be a string")
  TB_litePlugin_assertSpecRejected("unknown type" "BadTypePS" 'TB_lp_dummyCb
    list(list("P" 'badType)) "Unknown litePlugin param type")
  TB_litePlugin_assertSpecRejected("options not list" "BadOptsPS" 'TB_lp_dummyCb
    list(list("V" 'viewName "schematic" "notAList")) "options must be an assoc list")
  TB_litePlugin_assertSpecRejected("option entry malformed" "BadOptEntryPS" 'TB_lp_dummyCb
    list(list("V" 'viewName "schematic" list(list('viewTypes)))) "option entry must be (key value)")
  TB_litePlugin_assertSpecRejected("viewTypes not list" "BadVT1" 'TB_lp_dummyCb
    list(list("V" 'viewName "schematic" list(list('viewTypes "maskLayout")))) "Invalid viewTypes option")
  TB_litePlugin_assertSpecRejected("viewTypes empty list" "BadVT2" 'TB_lp_dummyCb
    list(list("V" 'viewName "schematic" list(list('viewTypes nil)))) "empty list")
  TB_litePlugin_assertSpecRejected("viewTypes non-string entry" "BadVT3" 'TB_lp_dummyCb
    list(list("V" 'viewName "schematic" list(list('viewTypes list("maskLayout" 123)))))
    "Invalid viewTypes entry")
  TB_litePlugin_assertSpecRejected("acceptNil invalid" "BadAN" 'TB_lp_dummyCb
    list(list("I" 'int nil list(list('acceptNil "yes")))) "acceptNil must be t or nil")
  TB_litePlugin_assertSpecRejected("range malformed" "BadRange1" 'TB_lp_dummyCb
    list(list("I" 'int nil list(list('range list(0))))) "Invalid range option")
  TB_litePlugin_assertSpecRejected("range min>max" "BadRange2" 'TB_lp_dummyCb
    list(list("I" 'int nil list(list('range list(5 1))))) "is greater than max")
  TB_litePlugin_assertSpecRejected("range non-numeric" "BadRange3" 'TB_lp_dummyCb
    list(list("I" 'float nil list(list('range list("a" 5))))) "Invalid range bounds")
  TB_litePlugin_assertSpecRejected("int range non-integer" "BadRange4" 'TB_lp_dummyCb
    list(list("I" 'int nil list(list('range list(0 2.5))))) "int range bounds must be integers")
  TB_litePlugin_assertSpecRejected("int default invalid" "BadIntDef" 'TB_lp_dummyCb
    list(list("I" 'int "42")) "int default must be an integer")
  TB_litePlugin_assertSpecRejected("float default invalid" "BadFloatDef" 'TB_lp_dummyCb
    list(list("F" 'float "x")) "float default must be a number")
  TB_litePlugin_assertSpecRejected("boolean default invalid" "BadBoolDef" 'TB_lp_dummyCb
    list(list("B" 'boolean "x")) "boolean default must be t or nil")

  ;; 2. 非法声明不写入注册表
  TB_assert(eq(GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry)) nil)
    "no invalid declaration registered")

  ;; 3. 合法扩展声明（viewTypes 'all + acceptNil + range）可注册
  let((ret id plugins)
    ret = GLT_litePlugin("ValidExt" 'TB_lp_dummyCb list(
      list("V" 'viewName "schematic" list(list('viewTypes 'all)))
      list("I" 'int 3 list(list('acceptNil t) list('range list(0 10))))
    ))
    TB_assert(eq(car(ret) t) "valid extended declaration accepted")
    id = caddr(ret)
    plugins = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    TB_assert(neq(GLTf_findNodeById(plugins id) nil) "valid extended declaration stored")
  )
  TB_report("GLT_litePlugin(registration_validation)")
)

procedure(TB_test_litePlugin_viewTypes()
  printf("--- TB_test_litePlugin_viewTypes ---\n")
  TB_reset()
  GLTv_config = list(list('logConfig list(list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  ;; 1. 缺省（2 元声明）→ 仅过滤 schematic
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  let((ret id spec form field)
    ret = GLT_litePlugin("VTDefault" 'TB_lp_dummyCb list(list("View" 'viewName)))
    id = caddr(ret)
    spec = list("VTDefault" 'TB_lp_dummyCb list(list("View" 'viewName)))
    form = GLTf_litePlugin_createForm(id spec)
    field = form->GLT_lp_0
    TB_assert(eq(car(ret) t) "viewTypes default: registered")
    TB_assert(equal(field->filter list('viewType "schematic")) "viewTypes default: filter=schematic")
    TB_assert(GLTi_strEqual(field->value "schematic") "viewTypes default: value=schematic")
    TB_assert(neq(get(form 'GLT_lp_lib_auto) nil) "viewTypes default: auto-lib exists")
    TB_assert(neq(get(form 'GLT_lp_cell_auto) nil) "viewTypes default: auto-cell exists")
  )

  ;; 2. 旧 3 元声明（显式默认值、无 options）→ 仍过滤 schematic
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  let((ret id spec form field)
    ret = GLT_litePlugin("VTLegacy" 'TB_lp_dummyCb list(list("View" 'viewName "schematicSymbol")))
    id = caddr(ret)
    spec = list("VTLegacy" 'TB_lp_dummyCb list(list("View" 'viewName "schematicSymbol")))
    form = GLTf_litePlugin_createForm(id spec)
    field = form->GLT_lp_0
    TB_assert(equal(field->filter list('viewType "schematic")) "viewTypes legacy: filter=schematic")
    TB_assert(GLTi_strEqual(field->value "schematicSymbol") "viewTypes legacy: value preserved")
  )

  ;; 3. viewTypes 'all → 关闭过滤
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  let((ret id spec form field)
    ret = GLT_litePlugin("VTAll" 'TB_lp_dummyCb list(
      list("View" 'viewName "layout" list(list('viewTypes 'all)))))
    id = caddr(ret)
    spec = list("VTAll" 'TB_lp_dummyCb list(
      list("View" 'viewName "layout" list(list('viewTypes 'all)))))
    form = GLTf_litePlugin_createForm(id spec)
    field = form->GLT_lp_0
    TB_assert(eq(car(ret) t) "viewTypes all: registered")
    TB_assert(eq(field->filter nil) "viewTypes all: filter nil")
    TB_assert(GLTi_strEqual(field->value "layout") "viewTypes all: explicit value preserved")
  )

  ;; 4. 自定义 viewTypes 列表 → 传入多视图类型
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  let((ret id spec form field)
    ret = GLT_litePlugin("VTCustom" 'TB_lp_dummyCb list(
      list("View" 'viewName "schematic" list(list('viewTypes list("maskLayout" "schematicSymbol"))))))
    id = caddr(ret)
    spec = list("VTCustom" 'TB_lp_dummyCb list(
      list("View" 'viewName "schematic" list(list('viewTypes list("maskLayout" "schematicSymbol"))))))
    form = GLTf_litePlugin_createForm(id spec)
    field = form->GLT_lp_0
    TB_assert(eq(car(ret) t) "viewTypes custom: registered")
    TB_assert(equal(field->filter list('viewType "maskLayout" "schematicSymbol"))
      "viewTypes custom: filter keeps both view types")
  )
  TB_report("GLT_litePlugin(viewTypes)")
)

procedure(TB_test_litePlugin_numeric_validation()
  printf("--- TB_test_litePlugin_numeric_validation ---\n")
  TB_reset()
  let((ps r)
    ;; --- int 严格解析 ---
    ps = list("I" 'int)
    r = GLTf_litePlugin_parseIntValue(ps "42")
    TB_assert(eq(car(r) t) "int 42 accepted")
    TB_assert(eq(cadr(r) 42) "int 42 parsed to 42")
    r = GLTf_litePlugin_parseIntValue(ps "12abc")
    TB_assert(eq(car(r) nil) "int 12abc rejected")
    TB_assert(index(caddr(r) "must be an integer") "int 12abc error message")
    r = GLTf_litePlugin_parseIntValue(ps "12.9")
    TB_assert(eq(car(r) nil) "int 12.9 rejected")
    r = GLTf_litePlugin_parseIntValue(ps "")
    TB_assert(eq(car(r) nil) "int empty rejected without acceptNil")
    TB_assert(index(caddr(r) "requires an integer value") "int empty error message")
    r = GLTf_litePlugin_parseIntValue(ps nil)
    TB_assert(eq(car(r) nil) "int nil rejected without acceptNil")
    r = GLTf_litePlugin_parseIntValue(ps 7)
    TB_assert(eq(car(r) t) "int raw fixnum accepted")
    TB_assert(eq(cadr(r) 7) "int raw fixnum value kept")

    ps = list("I" 'int nil list(list('acceptNil t)))
    r = GLTf_litePlugin_parseIntValue(ps "")
    TB_assert(eq(car(r) t) "int empty accepted with acceptNil")
    TB_assert(eq(cadr(r) nil) "int empty → nil with acceptNil")
    r = GLTf_litePlugin_parseIntValue(ps nil)
    TB_assert(eq(car(r) t) "int nil accepted with acceptNil")

    ps = list("I" 'int nil list(list('range list(0 5))))
    r = GLTf_litePlugin_parseIntValue(ps "5")
    TB_assert(eq(car(r) t) "int 5 at upper range accepted")
    TB_assert(eq(cadr(r) 5) "int 5 parsed")
    r = GLTf_litePlugin_parseIntValue(ps "0")
    TB_assert(eq(car(r) t) "int 0 at lower range accepted")
    r = GLTf_litePlugin_parseIntValue(ps "6")
    TB_assert(eq(car(r) nil) "int 6 outside range rejected")
    TB_assert(index(caddr(r) "outside range") "int range error message")
    r = GLTf_litePlugin_parseIntValue(ps "-1")
    TB_assert(eq(car(r) nil) "int -1 outside range rejected")

    ;; --- float 严格解析 ---
    ps = list("F" 'float)
    r = GLTf_litePlugin_parseFloatValue(ps "3.14")
    TB_assert(eq(car(r) t) "float 3.14 accepted")
    TB_assert(floatp(cadr(r)) "float 3.14 parsed as flonum")
    TB_assert(equal(cadr(r) 3.14) "float 3.14 value")
    r = GLTf_litePlugin_parseFloatValue(ps "3.14xyz")
    TB_assert(eq(car(r) nil) "float 3.14xyz rejected")
    TB_assert(index(caddr(r) "must be a number") "float parse error message")
    r = GLTf_litePlugin_parseFloatValue(ps "nan")
    TB_assert(eq(car(r) nil) "float nan rejected")
    r = GLTf_litePlugin_parseFloatValue(ps "inf")
    TB_assert(eq(car(r) nil) "float inf rejected")
    r = GLTf_litePlugin_parseFloatValue(ps 2)
    TB_assert(eq(car(r) t) "float raw integer accepted")
    TB_assert(floatp(cadr(r)) "float raw integer converted to flonum")

    ps = list("F" 'float nil list(list('acceptNil t)))
    r = GLTf_litePlugin_parseFloatValue(ps "")
    TB_assert(eq(car(r) t) "float empty accepted with acceptNil")
    TB_assert(eq(cadr(r) nil) "float empty → nil with acceptNil")

    ps = list("F" 'float nil list(list('range list(0.0 1.0))))
    r = GLTf_litePlugin_parseFloatValue(ps "1.5")
    TB_assert(eq(car(r) nil) "float 1.5 outside range rejected")
    TB_assert(index(caddr(r) "outside range") "float range error message")
    r = GLTf_litePlugin_parseFloatValue(ps "1.0")
    TB_assert(eq(car(r) t) "float 1.0 at range boundary accepted")
  )
  TB_report("GLT_litePlugin(numeric_validation)")
)

procedure(TB_test_litePlugin_run_validation()
  printf("--- TB_test_litePlugin_run_validation ---\n")
  TB_reset()
  GLTv_config = list(list('logConfig list(list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  ;; 1. int 非法串 → 中止 Run、不调用目标、弹 Invalid Parameter
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  let((ret id spec form r)
    ret = GLT_litePlugin("RunVal" 'TB_lpTarget list(list("I" 'int 1) list("F" 'float 2.0)))
    id = caddr(ret)
    spec = list("RunVal" 'TB_lpTarget list(list("I" 'int 1) list("F" 'float 2.0)))
    form = GLTf_litePlugin_createForm(id spec)
    TB_assert(hiSetCurrentForm(form t t) "runVal: set current form")
    TB_assert(eq(hiGetCurrentForm() form) "runVal: current form matches")
    form->GLT_lp_0->value = "12abc"
    TB_lpTarget_callCount = 0
    r = GLTf_litePluginRunCB(nil nil)
    TB_assert(eq(r nil) "runVal: 12abc aborts Run")
    TB_assert(eq(TB_lpTarget_callCount 0) "runVal: target not called on invalid int")
    TB_assert(GLTi_strEqual(TB_lastDialogTitle('warning) "Invalid Parameter")
      "runVal: Invalid Parameter dialog title")
    TB_assert(index(caddr(TB_lastDialog('warning)) "must be an integer; got '12abc'")
      "runVal: invalid int dialog message")

    ;; 2. 合法 int/float → 目标收到 7 / 2.5
    form->GLT_lp_0->value = 7
    form->GLT_lp_1->value = 2.5
    TB_lpTarget_callCount = 0
    r = GLTf_litePluginRunCB(nil nil)
    TB_assert(eq(r t) "runVal: valid values succeed")
    TB_assert(eq(TB_lpTarget_callCount 1) "runVal: target called once")
    TB_assert(equal(car(TB_lpTarget_lastArgs) 7) "runVal: int arg passed")
    TB_assert(floatp(cadr(TB_lpTarget_lastArgs)) "runVal: float arg is flonum")
    TB_assert(equal(cadr(TB_lpTarget_lastArgs) 2.5) "runVal: float arg value")
  )

  ;; 3. range 越界 → 中止；边界值通过
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  let((ret id spec form r)
    ret = GLT_litePlugin("RunRange" 'TB_lpTarget list(list("I" 'int 2 list(list('range list(0 5))))))
    id = caddr(ret)
    spec = list("RunRange" 'TB_lpTarget list(list("I" 'int 2 list(list('range list(0 5))))))
    form = GLTf_litePlugin_createForm(id spec)
    hiSetCurrentForm(form t t)
    form->GLT_lp_0->value = 9
    TB_lpTarget_callCount = 0
    r = GLTf_litePluginRunCB(nil nil)
    TB_assert(eq(r nil) "runRange: 9 aborts Run")
    TB_assert(eq(TB_lpTarget_callCount 0) "runRange: target not called when out of range")
    TB_assert(index(caddr(TB_lastDialog('warning)) "outside range [0, 5]")
      "runRange: out-of-range dialog message")
    form->GLT_lp_0->value = 5
    r = GLTf_litePluginRunCB(nil nil)
    TB_assert(eq(r t) "runRange: upper boundary accepted")
    TB_assert(eq(TB_lpTarget_callCount 1) "runRange: target called at boundary")
    TB_assert(equal(car(TB_lpTarget_lastArgs) 5) "runRange: boundary value passed")
  )

  ;; 4. acceptNil：空值传 nil
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  let((ret id spec form r)
    ret = GLT_litePlugin("RunNil" 'TB_lpTarget list(list("I" 'int nil list(list('acceptNil t)))))
    id = caddr(ret)
    spec = list("RunNil" 'TB_lpTarget list(list("I" 'int nil list(list('acceptNil t)))))
    form = GLTf_litePlugin_createForm(id spec)
    hiSetCurrentForm(form t t)
    TB_lpTarget_callCount = 0
    r = GLTf_litePluginRunCB(nil nil)
    TB_assert(eq(r t) "runNil: empty acceptNil succeeds")
    TB_assert(eq(TB_lpTarget_callCount 1) "runNil: target called with nil")
    TB_assert(eq(car(TB_lpTarget_lastArgs) nil) "runNil: nil passed through")
  )

  ;; 5. float 非法串 → 中止；数字字符串 → 转 flonum 传参
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  let((ret id spec form r)
    ret = GLT_litePlugin("RunFloat" 'TB_lpTarget list(list("F" 'float 1.0)))
    id = caddr(ret)
    spec = list("RunFloat" 'TB_lpTarget list(list("F" 'float 1.0)))
    form = GLTf_litePlugin_createForm(id spec)
    hiSetCurrentForm(form t t)
    form->GLT_lp_0->value = "3.14xyz"
    TB_lpTarget_callCount = 0
    r = GLTf_litePluginRunCB(nil nil)
    TB_assert(eq(r nil) "runFloat: 3.14xyz aborts Run")
    TB_assert(eq(TB_lpTarget_callCount 0) "runFloat: target not called on invalid float")
    TB_assert(index(caddr(TB_lastDialog('warning)) "must be a number") "runFloat: dialog message")
    form->GLT_lp_0->value = "1.5"
    r = GLTf_litePluginRunCB(nil nil)
    TB_assert(eq(r t) "runFloat: numeric string 1.5 accepted")
    TB_assert(floatp(car(TB_lpTarget_lastArgs)) "runFloat: string float converted to flonum")
    TB_assert(equal(car(TB_lpTarget_lastArgs) 1.5) "runFloat: value 1.5 passed")
  )

  ;; 6. 目标函数未定义 → Function Not Found，不裸抛异常
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  let((ret id spec form r)
    ret = GLT_litePlugin("RunMissing" 'TB_lp_notDefined list(list("I" 'int 2)))
    id = caddr(ret)
    spec = list("RunMissing" 'TB_lp_notDefined list(list("I" 'int 2)))
    form = GLTf_litePlugin_createForm(id spec)
    hiSetCurrentForm(form t t)
    TB_lpTarget_callCount = 0
    r = GLTf_litePluginRunCB(nil nil)
    TB_assert(eq(r nil) "runMissing: undefined target aborts")
    TB_assert(eq(TB_lpTarget_callCount 0) "runMissing: unrelated target not called")
    TB_assert(GLTi_strEqual(TB_lastDialogTitle('warning) "Function Not Found")
      "runMissing: Function Not Found dialog")
    TB_assert(index(caddr(TB_lastDialog('warning)) "Target function 'TB_lp_notDefined'")
      "runMissing: dialog names target function")
  )
  TB_report("GLT_litePlugin(run_validation)")
)

procedure(TB_test_litePlugin_cache_invalidation()
  printf("--- TB_test_litePlugin_cache_invalidation ---\n")
  TB_reset()
  GLTv_config = list(list('logConfig list(list('GLT_debug nil) list('logToFile nil) list('logToCIW nil))))

  ;; 1. 同 label reload → 缓存失效，新 paramSpec 生效
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  let((r1 id r2 form)
    r1 = GLT_litePlugin("CacheLP" 'TB_lp_dummyCb list(list("X" 'string "a")))
    id = caddr(r1)
    form = GLTf_litePlugin_createForm(id list("CacheLP" 'TB_lp_dummyCb list(list("X" 'string "a"))))
    TB_assert(eq(GLTv_litePluginForms[id] form) "cache: form cached before reload")
    r2 = GLT_litePlugin("CacheLP" 'TB_lp_dummyCb list(list("Y" 'string "b")))
    TB_assert(GLTi_strEqual(caddr(r2) id) "cache: reload keeps id")
    TB_assert(eq(GLTv_litePluginForms[id] nil) "cache: reload invalidates cached form")
    form = GLTf_litePlugin_createForm(id list("CacheLP" 'TB_lp_dummyCb list(list("Y" 'string "b"))))
    TB_assert(GLTi_strEqual(form->GLT_lp_0->prompt "Y") "cache: new form uses new paramSpec")
  )

  ;; 2. removeMenuItem → 缓存失效
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  let((r id form)
    r = GLT_litePlugin("CacheRemove" 'TB_lp_dummyCb list(list("X" 'string "a")))
    id = caddr(r)
    form = GLTf_litePlugin_createForm(id list("CacheRemove" 'TB_lp_dummyCb list(list("X" 'string "a"))))
    TB_assert(eq(GLTv_litePluginForms[id] form) "cache: form cached before remove")
    GLT_removeMenuItem(id)
    TB_assert(eq(GLTv_litePluginForms[id] nil) "cache: removeMenuItem invalidates cached form")
  )

  ;; 3. submenu 级联删除 → 子节点缓存失效
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  let((r id plugins group groupId form)
    r = GLT_litePlugin("SubLP" 'TB_lp_dummyCb list(list("X" 'string "a")) "/CacheGroup/")
    id = caddr(r)
    plugins = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    group = GLTf_findNodeByPath(plugins list("CacheGroup"))
    groupId = GLTi_assocGet('id group)
    form = GLTf_litePlugin_createForm(id list("SubLP" 'TB_lp_dummyCb list(list("X" 'string "a"))))
    TB_assert(eq(GLTv_litePluginForms[id] form) "cache: child form cached before cascade")
    GLT_removeMenuItem(groupId)
    TB_assert(eq(GLTv_litePluginForms[id] nil) "cache: cascade delete invalidates child form")
  )

  ;; 4. 同 label 不同 id 覆盖 → 旧节点缓存失效
  GLTv_registry = list(list('menuItems list(list('system nil) list('cmd nil) list('plugins nil))) list('loadedPaths nil))
  let((r id form addRet)
    r = GLT_litePlugin("OverwriteLP" 'TB_lp_dummyCb list(list("X" 'string "a")))
    id = caddr(r)
    form = GLTf_litePlugin_createForm(id list("OverwriteLP" 'TB_lp_dummyCb list(list("X" 'string "a"))))
    TB_assert(eq(GLTv_litePluginForms[id] form) "cache: form cached before overwrite")
    addRet = GLT_addMenuItem("OverwriteLP" ?id "GLT_Menu_ext_Custom_OverwriteLP")
    TB_assert(eq(car(addRet) t) "cache: label overwrite succeeded")
    TB_assert(eq(GLTv_litePluginForms[id] nil) "cache: label overwrite invalidates old-id form")
  )
  TB_report("GLT_litePlugin(cache_invalidation)")
)
;; ===================================================================
;; 主入口
;; ===================================================================

procedure(TB_run_lite_plugin()
  printf("\n########## f_lite_plugin tests ##########\n")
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
  TB_test_litePlugin_callback_click()
  TB_test_litePlugin_combo_kw_probe()
  TB_test_litePlugin_form_all_types()
  TB_test_litePlugin_combo_linking()
  TB_test_litePlugin_reload_id_stable()
  TB_test_litePlugin_registration_validation()
  TB_test_litePlugin_viewTypes()
  TB_test_litePlugin_numeric_validation()
  TB_test_litePlugin_run_validation()
  TB_test_litePlugin_cache_invalidation()
  printf("\n")
)

TB_run_lite_plugin()
