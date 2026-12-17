;; f_lite_plugin.il — GLT_litePlugin 声明式轻量插件框架
;;
;; 职责：参数声明校验、HI 表单构建、字段绑定与运行回调
;; 依赖：u_string.il、u_list_assoc.il、f_widget_wrappers.il、f_ext_interface.il（菜单节点注册）

;; litePlugin 内部函数

;; 运行时错误报告：写日志、打印 CIW，并在可用时弹警告框。
;; 用于 Run 阶段的参数/目标函数校验失败，避免向宿主裸抛异常。
procedure(GLTf_litePlugin_reportError(title message)
  let((msg)
    msg = sprintf(nil "%s: %s" title message)
    GLTi_writeLog('WARN msg)
    printf("GLT_litePlugin: %s\n" msg)
    when(isCallable('GLTf_showWarningDialog)
      GLTf_showWarningDialog(title message)
    )
    nil
  )
)

;; 校验 viewTypes 选项：允许 'all 或非空字符串列表
;; 返回 nil 表示合法，否则返回可读错误字符串
procedure(GLTf_litePlugin_validateViewTypes(viewTypesVal)
  prog((item)
    if(viewTypesVal == 'all then
      return(nil)
    )
    unless(listp(viewTypesVal)
      return(sprintf(nil "Invalid viewTypes option: %L (expected 'all or a list of DFII view type strings)" viewTypesVal))
    )
    if(null(viewTypesVal) then
      return("Invalid viewTypes option: empty list (use 'all to disable filtering)")
    )
    foreach(item viewTypesVal
      unless(stringp(item)
        return(sprintf(nil "Invalid viewTypes entry: %L (expected a DFII view type string)" item))
      )
    )
    return(nil)
  )
)

;; 校验 range 选项：允许 (min max) 数值二元组且 min <= max
;; 返回 nil 表示合法，否则返回可读错误字符串
procedure(GLTf_litePlugin_validateRange(rangeVal)
  prog((minVal maxVal)
    unless(listp(rangeVal) && length(rangeVal) == 2
      return(sprintf(nil "Invalid range option: %L (expected (min max))" rangeVal))
    )
    minVal = car(rangeVal)
    maxVal = cadr(rangeVal)
    unless(numberp(minVal) && numberp(maxVal)
      return(sprintf(nil "Invalid range bounds: %L (expected numeric min/max)" rangeVal))
    )
    if(minVal > maxVal then
      return(sprintf(nil "Invalid range: min %L is greater than max %L" minVal maxVal))
    )
    return(nil)
  )
)

;; 校验 paramSpecs：(promptLabel type [defaultValue [optionsAlist]]) 结构
;; 返回 nil 表示合法，否则返回可读错误字符串。
;; 注册阶段调用，避免未知 type / 非法 options 到创建表单时才暴露。
procedure(GLTf_litePlugin_validateParamSpecs(paramSpecs)
  prog((idx ps psLabel psType psDefault options optionEntry optEntry err)
    unless(listp(paramSpecs)
      return("paramSpecs must be a list")
    )
    idx = 0
    foreach(ps paramSpecs
      unless(listp(ps)
        return(sprintf(nil "paramSpecs[%d] must be a list" idx))
      )
      psLabel   = nth(0 ps)
      psType    = nth(1 ps)
      psDefault = nth(2 ps)
      options   = nth(3 ps)
      unless(stringp(psLabel)
        return(sprintf(nil "paramSpecs[%d] prompt label must be a string" idx))
      )
      unless(member(psType list('string 'int 'float 'boolean 'file 'dir
                                'libName 'cellName 'viewName))
        return(sprintf(nil "Unknown litePlugin param type '%L' at index %d" psType idx))
      )
      when(options
        unless(listp(options)
          return(sprintf(nil "paramSpecs[%d] options must be an assoc list" idx))
        )
        foreach(optEntry options
          unless(listp(optEntry) && length(optEntry) >= 2
            return(sprintf(nil "paramSpecs[%d] option entry must be (key value), got %L" idx optEntry))
          )
        )
      )
      case(psType
        ('int
          when(psDefault && !integerp(psDefault)
            return(sprintf(nil "paramSpecs[%d] int default must be an integer or nil, got %L" idx psDefault))
          )
        )
        ('float
          when(psDefault && !numberp(psDefault)
            return(sprintf(nil "paramSpecs[%d] float default must be a number or nil, got %L" idx psDefault))
          )
        )
        ('boolean
          when(psDefault && !eq(psDefault t)
            return(sprintf(nil "paramSpecs[%d] boolean default must be t or nil, got %L" idx psDefault))
          )
        )
        ('viewName
          optionEntry = assoc('viewTypes options)
          when(optionEntry
            err = GLTf_litePlugin_validateViewTypes(cadr(optionEntry))
            when(err return(err))
          )
        )
      )
      when(psType == 'int || psType == 'float
        optionEntry = assoc('acceptNil options)
        when(optionEntry
          unless(cadr(optionEntry) == t || cadr(optionEntry) == nil
            return(sprintf(nil "paramSpecs[%d] acceptNil must be t or nil" idx))
          )
        )
        optionEntry = assoc('range options)
        when(optionEntry
          err = GLTf_litePlugin_validateRange(cadr(optionEntry))
          when(err return(err))
          when(psType == 'int
            unless(integerp(car(cadr(optionEntry))) && integerp(cadr(cadr(optionEntry)))
              return(sprintf(nil "paramSpecs[%d] int range bounds must be integers" idx))
            )
          )
        )
      )
      idx = idx + 1
    )
    return(nil)
  )
)

;; 解析并严格校验 int 参数值；返回 (ok value errorMsg)
procedure(GLTf_litePlugin_parseIntValue(ps raw)
  prog((label options acceptNil rangeVal minVal maxVal numVal rawEmpty)
    label     = nth(0 ps)
    options   = nth(3 ps)
    acceptNil = GLTi_assocGet('acceptNil options)
    rangeVal  = GLTi_assocGet('range options)
    rawEmpty  = null(raw) || (stringp(raw) && strlen(raw) == 0)
    if(rawEmpty then
      if(acceptNil then
        return(list(t nil ""))
      )
      return(list(nil nil sprintf(nil "Parameter '%s' requires an integer value" label)))
    )
    cond(
      (integerp(raw)
        numVal = raw
      )
      (stringp(raw)
        numVal = atoi(raw t)
        unless(numVal
          return(list(nil nil sprintf(nil "Parameter '%s' must be an integer; got '%s'" label raw)))
        )
      )
      (t
        return(list(nil nil sprintf(nil "Parameter '%s' must be an integer; got %L" label raw)))
      )
    )
    when(rangeVal
      minVal = car(rangeVal)
      maxVal = cadr(rangeVal)
      unless(numVal >= minVal && numVal <= maxVal
        return(list(nil nil sprintf(nil "Parameter '%s' value %L is outside range [%L, %L]" label numVal minVal maxVal)))
      )
    )
    return(list(t numVal ""))
  )
)

;; 解析并严格校验 float 参数值；返回 (ok value errorMsg)
procedure(GLTf_litePlugin_parseFloatValue(ps raw)
  prog((label options acceptNil rangeVal minVal maxVal numVal rawEmpty)
    label     = nth(0 ps)
    options   = nth(3 ps)
    acceptNil = GLTi_assocGet('acceptNil options)
    rangeVal  = GLTi_assocGet('range options)
    rawEmpty  = null(raw) || (stringp(raw) && strlen(raw) == 0)
    if(rawEmpty then
      if(acceptNil then
        return(list(t nil ""))
      )
      return(list(nil nil sprintf(nil "Parameter '%s' requires a numeric value" label)))
    )
    cond(
      (numberp(raw)
        numVal = float(raw)
      )
      (stringp(raw)
        numVal = atof(raw t)
        if(numVal == nil then
          return(list(nil nil sprintf(nil "Parameter '%s' must be a number; got '%s'" label raw)))
        )
        numVal = float(numVal)
      )
      (t
        return(list(nil nil sprintf(nil "Parameter '%s' must be a number; got %L" label raw)))
      )
    )
    when(isNaN(numVal) || isInfinity(numVal)
      return(list(nil nil sprintf(nil "Parameter '%s' must be a finite number; got %L" label raw)))
    )
    when(rangeVal
      minVal = car(rangeVal)
      maxVal = cadr(rangeVal)
      unless(numVal >= minVal && numVal <= maxVal
        return(list(nil nil sprintf(nil "Parameter '%s' value %L is outside range [%L, %L]" label numVal minVal maxVal)))
      )
    )
    return(list(t numVal ""))
  )
)

;; 字段类型 → HI 控件
procedure(GLTf_litePlugin_buildField(label type default fieldSym @optional options)
  case(type
    ('string
      hiCreateStringField(?name fieldSym ?prompt label ?value default ?editable t ?enabled t)
    )
    ('int
      let((rangeEntry)
        rangeEntry = if(options then assoc('range options) else nil)
        if(rangeEntry then
          hiCreateIntField(?name fieldSym ?prompt label ?value default
            ?acceptNil t ?range cadr(rangeEntry) ?editable t ?enabled t)
        else
          hiCreateIntField(?name fieldSym ?prompt label ?value default
            ?acceptNil t ?editable t ?enabled t)
        )
      )
    )
    ('float
      let((rangeEntry floatVal)
        rangeEntry = if(options then assoc('range options) else nil)
        floatVal = if(default then float(default) else nil)
        if(rangeEntry then
          hiCreateFloatField(?name fieldSym ?prompt label ?value floatVal
            ?acceptNil t ?range cadr(rangeEntry) ?editable t ?enabled t)
        else
          hiCreateFloatField(?name fieldSym ?prompt label ?value floatVal
            ?acceptNil t ?editable t ?enabled t)
        )
      )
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
      let((vtEntry viewTypesVal)
        vtEntry = if(options then assoc('viewTypes options) else nil)
        viewTypesVal = if(vtEntry then cadr(vtEntry) else nil)
        cond(
          ((vtEntry && viewTypesVal == 'all)
            ddHiCreateViewComboField(?name fieldSym ?prompt label
              ?value default ?defValue default))
          ((vtEntry && listp(viewTypesVal) && viewTypesVal)
            ddHiCreateViewComboField(?name fieldSym ?prompt label
              ?value default ?defValue default ?viewTypes viewTypesVal))
          (t
            ddHiCreateViewComboField(?name fieldSym ?prompt label
              ?value default ?defValue default ?viewTypes '("schematic")))
        )
      )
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
      hiCreateBooleanButton(?name fieldSym ?buttonText label ?value default ?buttonLocation 'left)
    )
    (t
      hiCreateStringField(?name fieldSym ?prompt label ?value "" ?editable t ?enabled t)
    )
  )
)

;; 表单创建
procedure(GLTf_litePlugin_createForm(id spec)
  let((label funcName paramSpecs cv fields y idx fieldSyms runBtn form
       hasLibName hasCellName hasViewName needsAutoLib needsAutoCell
       libFieldSym cellFieldSym viewFieldSym prev libToCellSym cellToViewSym)
    label      = nth(0 spec)
    funcName   = nth(1 spec)
    paramSpecs = nth(2 spec)

    ;; 获取当前 cellView（一次 errset，供 default 自动取值复用）
    cv = errset(geGetEditCellView())
    cv = if(cv then car(cv) else nil)

    ;; 预扫描：检测是否需要自动插入 lib/cell 筛选项
    hasLibName = nil
    hasCellName = nil
    hasViewName = nil
    foreach(ps paramSpecs
      case(nth(1 ps)
        ('libName   hasLibName = t)
        ('cellName  hasCellName = t)
        ('viewName  hasViewName = t)
      )
    )
    needsAutoLib  = (hasCellName || hasViewName) && !hasLibName
    needsAutoCell = hasViewName && !hasCellName

    fields = nil
    y = 20
    libFieldSym = nil
    cellFieldSym = nil
    viewFieldSym = nil
    libToCellSym = nil   ; cell 的上游 lib 字段 sym（nil=不联动）
    cellToViewSym = nil  ; view 的上游 cell 字段 sym（nil=不联动）

    ;; 第1行：func 字段（只读，显示目标函数名）
    fields = append1(fields
      list(hiCreateStringField(
        ?name 'funcField ?prompt "func:"
        ?value sprintf(nil "%L" funcName) ?editable nil ?enabled t)
        20:y 700:30 60))
    y = y + 40

    ;; 自动插入 libName（仅筛选，非回调参数）
    when(needsAutoLib
      libFieldSym = 'GLT_lp_lib_auto
      fields = append1(fields
        list(ddHiCreateLibraryComboField(?name libFieldSym ?prompt "Library"
               ?value if(cv then cv~>libName else "") ?defValue "")
             20:y 700:30 60))
      y = y + 40
    )

    ;; 自动插入 cellName（仅筛选，非回调参数；联动在实例化后统一建立）
    when(needsAutoCell
      cellFieldSym = 'GLT_lp_cell_auto
      fields = append1(fields
        list(ddHiCreateCellComboField(?name cellFieldSym ?prompt "Cell"
               ?value if(cv then cv~>cellName else "") ?defValue "")
             20:y 700:30 60))
      y = y + 40
    )

    ;; 遍历 paramSpecs，每个参数一个 HI 字段
    idx = 0
    fieldSyms = nil
    prev = nil  ; 上一个声明的 combo 类型，用于邻接联动判定
    foreach(ps paramSpecs
      let((psLabel psType psDefault psOptions fieldSym promptWidth field)
        psLabel  = nth(0 ps)
        psType   = nth(1 ps)
        psOptions = nth(3 ps)
        psDefault = if(nth(2 ps) then nth(2 ps)
                     else case(psType
                       ('int       nil)
                       ('float     nil)
                       ('boolean   nil)
                       ('libName   if(cv then cv~>libName else ""))
                       ('cellName  if(cv then cv~>cellName else ""))
                       ('viewName  "schematic")
                       ('file  sprintf(nil "/share/%s/%s" getShellEnvVar("USER") GLTf_sanitizeName(label)))
                       ('dir   sprintf(nil "/share/%s/" getShellEnvVar("USER")))
                       (t      "")))
        fieldSym = concat(sprintf(nil "GLT_lp_%d" idx))
        ;; boolean 的文本在 buttonText 上；其余类型显式留出 prompt 标签宽度，避免标签被隐藏/截断
        promptWidth = if(psType == 'boolean then 0 else 110)
        ;; libName/cellName/viewName 内联创建（仅用官方签名参数，不传联动关键字）
        field = case(psType
          ('libName
            libFieldSym = fieldSym  ;; 记录首个 libName 字段
            ddHiCreateLibraryComboField(?name fieldSym ?prompt psLabel
              ?value psDefault ?defValue psDefault))
          ('cellName
            cellFieldSym = fieldSym  ;; 记录首个 cellName 字段
            ;; 邻接联动：上一个声明的参数是 libName → 链到它；
            ;; 否则若有自动插入的 lib（libFieldSym 已指向 auto sym）→ 链到 auto lib
            when(prev == 'libName || needsAutoLib
              libToCellSym = libFieldSym)
            ddHiCreateCellComboField(?name fieldSym ?prompt psLabel
              ?value psDefault ?defValue psDefault))
          ('viewName
            viewFieldSym = fieldSym
            ;; 邻接联动：上一个声明的参数是 cellName → 链到它；
            ;; 否则若有自动插入的 cell（cellFieldSym 已指向 auto sym）→ 链到 auto cell
            when(prev == 'cellName || needsAutoCell
              cellToViewSym = cellFieldSym)
            GLTf_litePlugin_buildField(psLabel psType psDefault fieldSym psOptions))
          (t
            GLTf_litePlugin_buildField(psLabel psType psDefault fieldSym psOptions))
        )
        fields = append1(fields list(field 20:y 700:30 promptWidth))
        fieldSyms = append1(fieldSyms fieldSym)
        y = y + 40
        idx = idx + 1
        when(member(psType list('libName 'cellName 'viewName))
          prev = psType)
      )
    )

    ;; 自动插入的 cell 恒以 lib（声明的或自动的）为上游——在循环后补链，
    ;; 覆盖"libName 声明在 paramSpecs 中但循环前尚未记录"的情况
    when(needsAutoCell
      libToCellSym = libFieldSym
    )

    ;; Run 按钮（最末行）
    runBtn = hiCreateButton(?name 'runBtn ?buttonText "Run"
      ?callback 'GLTf_litePluginRunCB)
    fields = append1(fields list(runBtn 20:y 80:30))

    form = hiCreateAppForm(
      ?name concat(id)
      ?formTitle label
      ?minSize list(760 y + 40)
      ?dialogStyle 'modeless
      ?dontBlock t
      ?buttonLayout 'Empty
      ?fields fields
    )

    ;; ★ 官方 LCV 联动：先实例化，再链接（顺序参照 GLT_extConn_openForm）。
    ;;   三段链（lib→cell→view）一次调用；两段分别调用。仅在存在链时实例化，
    ;;   纯 string 等无 combo 插件保持原行为（headless 下无需 instantiate 也可建）。
    when(libToCellSym || cellToViewSym
      hiInstantiateForm(form)
      cond(
        (libToCellSym && cellToViewSym
          ddHiLinkFields(get(form libToCellSym) get(form cellFieldSym) get(form viewFieldSym))
        )
        (libToCellSym
          ddHiLinkFields(get(form libToCellSym) get(form cellFieldSym))
        )
        (t
          ddHiLinkFields(get(form cellToViewSym) get(form viewFieldSym))
        )
      )
    )

    ;; 暂存 spec 和字段名到 form defstruct，供 Run 按钮读取
    form->GLT_liteSpec = spec
    form->GLT_liteFieldSyms = fieldSyms

    ;; 记入复用表
    GLTv_litePluginForms[id] = form

    form
  )
)

;; 菜单回调：打开表单（统一入口）
procedure(GLTf_litePluginCB(id)
  prog((node spec form)
    node = GLTf_findNodeById(
      GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry)) id)
    unless(node
      GLTi_writeLog('ERROR sprintf(nil "GLTf_litePluginCB: node not found for id '%s'" id))
      return(nil)
    )
    spec = let((children) children = GLTi_assocGet('children node)
      list(GLTi_assocGet('label node)
        GLTi_assocGet('funcName children)
        GLTi_assocGet('paramSpecs children)))
    form = GLTv_litePluginForms[id]
    if(form then
      hiDisplayForm(form)
    else
      form = GLTf_litePlugin_createForm(id spec)
      hiDisplayForm(form)
    )
  )
)

;; Run 按钮回调：收集参数 → 类型转换 → apply(funcName args)
procedure(GLTf_litePluginRunCB(o_field g_scope)
  prog((form spec funcName paramSpecs args idx)
    form = hiGetCurrentForm()
    spec = form->GLT_liteSpec
    funcName   = nth(1 spec)
    paramSpecs = nth(2 spec)

    ;; 目标函数必须已定义且可调用，否则报告可读错误并中止
    unless(symbolp(funcName) && isCallable(funcName)
      GLTf_litePlugin_reportError("Function Not Found"
        sprintf(nil "Target function '%L' is not defined or not callable." funcName))
      return(nil)
    )

    args = nil
    idx = 0
    foreach(ps paramSpecs
      let((psType fieldSym raw parsed)
        psType   = nth(1 ps)
        fieldSym = nth(idx form->GLT_liteFieldSyms)
        raw = get(form fieldSym)->value
        case(psType
          ('int
            parsed = GLTf_litePlugin_parseIntValue(ps raw)
            unless(car(parsed)
              GLTf_litePlugin_reportError("Invalid Parameter" caddr(parsed))
              return(nil)
            )
            args = append1(args cadr(parsed))
          )
          ('float
            parsed = GLTf_litePlugin_parseFloatValue(ps raw)
            unless(car(parsed)
              GLTf_litePlugin_reportError("Invalid Parameter" caddr(parsed))
              return(nil)
            )
            args = append1(args cadr(parsed))
          )
          ('boolean
            args = append1(args if(raw then t else nil))
          )
          (t
            args = append1(args raw)  ;; string / libName / cellName / viewName / file / dir
          )
        )
        idx = idx + 1
      )
    )

    printf("Calling: %s(" funcName)
    foreach(a args printf(" %L" a))
    printf(" )\n")
    apply(funcName args)
    printf("DONE: %s executed.\n" funcName)
    return(t)
  )
)

;; 主函数：GLT_litePlugin — 委托 GLTf_registerNode 注册，仅做 id 预生成
procedure(GLT_litePlugin(label funcName paramSpecs @optional parent)
  prog((segments id psErr)
    ;; 注册阶段校验 paramSpecs / options，非法声明直接拒绝
    psErr = GLTf_litePlugin_validateParamSpecs(paramSpecs)
    when(psErr
      return(list(nil psErr nil))
    )
    ;; 预生成 id（回调 list('GLTf_litePluginCB id) 需要）
    parent = if(parent then parent else "/")
    segments = GLTf_parseParentPath(parent)
    if(segments == 'error then
      return(list(nil sprintf(nil "Invalid parent path: '%s'" parent) nil))
    )
    id = GLTf_resolveIdConflict(
      GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
      GLTf_generateId(segments label) parent label)

    return(GLTf_registerNode(label 'litePlugin
      list('GLTf_litePluginCB id) parent id
      list(list('funcName funcName) list('paramSpecs paramSpecs))))
  )
)
