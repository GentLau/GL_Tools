;; ===================================================================
;; nanotest_build_plugin.il — GLT_buildPlugin 轻量插件构建器
;;
;; 用法: GLT_buildPlugin(label funcName paramSpecs @optional parent)
;;
;;   paramSpecs: list of list(label type @optional default)
;;     type: 'string | 'int | 'float | 'libName | 'cellName | 'viewName | 'file | 'dir | 'boolean
;;
;; 示例:
;;   GLT_buildPlugin("My Tool" 'myfunc list(
;;     list("Name"    'string  "default.txt")
;;     list("Count"   'int     10)
;;   ))
;; → 菜单 GL_Tools > My Tool → 表单 → Run → myfunc("...", 10)
;;
;; 回调参数规则 (ref 查证):
;;   hiCreateMenuItem: symbol → 无参; list(func arg) → 调用 func(arg)
;;   hiCreateButton:   symbol → 仅 r_form 一个参数
;; ===================================================================

;; ===== 内置插件注册表（key = label，同 parent 下唯一） =====
unless(boundp('GLTv_builtPlugins)
  GLTv_builtPlugins = makeTable("builtPlugins" nil)
)

;; ===== 字段类型 → HI 控件 =====

procedure(GLTf_buildField(label type default fieldSym)
  case(type
    ('string
      hiCreateStringField(?name fieldSym ?prompt label ?value default ?editable t ?enabled t)
    )
    ('int
      hiCreateStringField(?name fieldSym ?prompt label
        ?value if(default then sprintf(nil "%d" default) else "")
        ?editable t ?enabled t)
    )
    ('float
      hiCreateStringField(?name fieldSym ?prompt label
        ?value if(default then sprintf(nil "%f" default) else "")
        ?editable t ?enabled t)
    )
    ('libName
      ddHiCreateLibraryComboField(?name fieldSym ?prompt label
        ?value default ?defValue default)
    )
    ('cellName
      ddHiCreateCellComboField(?name fieldSym ?prompt label
        ?value default ?defValue default)
    )
    ('viewName
      ddHiCreateViewComboField(?name fieldSym ?prompt label
        ?value default ?defValue default ?viewTypes '("schematic"))
    )
    ('file
      hiCreateFileSelectorField(?name fieldSym ?mode 'anyFile ?prompt label
        ?value default ?editable t ?enabled t)
    )
    ('dir
      hiCreateFileSelectorField(?name fieldSym ?mode 'directoryOnly ?prompt label
        ?value default ?editable t ?enabled t)
    )
    ('boolean
      hiCreateBooleanButton(?name fieldSym ?buttonText label ?value default)
    )
    (t
      hiCreateStringField(?name fieldSym ?prompt label ?value "" ?editable t ?enabled t)
    )
  )
)

;; ===== 通用表单打开回调（菜单点击触发） =====
;; GLT_addMenuItem 以 list 格式注册: list('GLTf_builtPluginFormCB label)
;; ref/skuiref/chap3: list(func arg) → 调用 func(arg)

procedure(GLTf_builtPluginFormCB(label)
  prog((spec funcName paramSpecs fields y idx runBtn form)
    spec = GLTv_builtPlugins[label]
    unless(spec
      printf("ERROR: Plugin spec not found for '%s'\n" label)
      return(nil)
    )
    funcName   = nth(1 spec)   ; (label funcName paramSpecs)
    paramSpecs = nth(2 spec)

    ;; 动态构造字段
    fields = nil
    y = 20
    idx = 0
    fieldSyms = nil   ; 记录字段名，供 Run 回调读取
    foreach(ps paramSpecs
      let((psLabel psType psDefault fieldSym)
        psLabel  = nth(0 ps)
        psType   = nth(1 ps)
        psDefault = if(nth(2 ps) then nth(2 ps) else "")
        fieldSym = concat(sprintf(nil "GLT_pf_%d" idx))
        fields = append1(fields
          list(GLTf_buildField(psLabel psType psDefault fieldSym) 20:y 700:30
            if(member(psType list('libName 'cellName 'viewName)) then 60 else 0))
        )
        fieldSyms = append1(fieldSyms fieldSym)
        y = y + 40
        idx = idx + 1
      )
    )
    ;; Run 按钮
    runBtn = hiCreateButton(?name 'builtPluginRunBtn ?buttonText "Run"
      ?callback 'GLTf_builtPluginRunExecCB)
    fields = append1(fields list(runBtn 20:y 80:30))

    form = hiCreateAppForm(
      ?name 'GLT_BuiltPluginForm
      ?formTitle label
      ?initialSize list(760 y + 80)
      ?dialogStyle 'modeless
      ?dontBlock t
      ?buttonLayout 'Empty
      ?fields fields
    )
    ;; 把 spec 和字段名暂存到 form 上供 Run 按钮读取
    form->GLT_builtPluginSpec = spec
    form->GLT_builtPluginFieldSyms = fieldSyms
    hiDisplayForm(form)
    return(t)
  )
)

;; ===== Run 按钮回调：收集参数 → 调用函数 =====
;; 签名遵循 hiCreateButton callback 规范: (o_field g_scope)

procedure(GLTf_builtPluginRunExecCB(o_field g_scope)
  let((form spec funcName paramSpecs args idx)
    form = hiGetCurrentForm()
    spec = form->GLT_builtPluginSpec
    funcName   = nth(1 spec)
    paramSpecs = nth(2 spec)

    ;; 收集参数（-> 右侧为字面 symbol，变量需用 get()）
    args = nil
    idx = 0
    fieldSyms = form->GLT_builtPluginFieldSyms
    foreach(ps paramSpecs
      let((psType raw fieldSym)
        psType   = nth(1 ps)
        fieldSym = nth(idx fieldSyms)
        raw = get(form fieldSym)->value   ; get(form sym) 等价于 form->sym 但对变量有效
        args = append1(args
          case(psType
            ('int    if(stringp(raw) then atoi(raw) else raw))
            ('float  if(stringp(raw) then atof(raw) else raw))
            ('boolean if(raw then t else nil))
            (t       raw)  ; string / libName / cellName / viewName / file / dir
          )
        )
        idx = idx + 1
      )
    )

    printf("Calling: %s(" funcName)
    foreach(a args printf " %L" a)
    printf(" )\n")
    apply(funcName args)
    printf("DONE: %s executed.\n" funcName)
  )
)

;; ===== 主函数 =====

procedure(GLT_buildPlugin(label funcName paramSpecs @optional parent)
  let((ret id)
    ;; 存储 spec（key = label）
    GLTv_builtPlugins[label] = list(label funcName paramSpecs)

    ;; 注册菜单（list 格式传 label, 点击时调用 GLTf_builtPluginFormCB(label)）
    ;; ref/skuiref/chap3: list(func arg) → func(arg)
    ret = GLT_addMenuItem(label list('GLTf_builtPluginFormCB label) 'item t
      if(parent then parent else "/"))
    id = caddr(ret)

    printf("Plugin built: %s -> %s(" label funcName)
    foreach(ps paramSpecs printf " %s" nth(0 ps))
    printf(" )  (id: %s)\n" id)
    ret
  )
)
