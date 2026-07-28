;; ==============================================================================
;; GLT_lite_plugin.il — GL_Tools 插件：轻量化插件构建器
;;
;; 菜单路径: 无（本身不注册菜单，提供 GLT_litePlugin 函数供第三方调用）
;; 功能: 将函数 + 参数描述自动包装为菜单项和图形化表单
;; 依赖: GL_Tools 已加载 (提供 f_ext_interface 内部函数)
;; 用法: load("GLT_lite_plugin.il")
;;       GLT_litePlugin("My Tool" 'myfunc paramSpecs)
;;       → 菜单 GL_Tools > My Tool → 表单 → Run → myfunc(args...)
;;
;; 设计: spec 存放在 registry node 的 children 字段中（无外部表），
;;       格式: list(list('funcName 'myfunc) list('paramSpecs paramSpecs))
;;       type='litePlugin 无 children 递归风险——
;;       idExistsInTree / removeFromTree 均有 type=='submenu guard。
;; ==============================================================================

;; ---- 全局变量 ----
GLT_litePlugin_version = "V1.0Alpha"

;; form 复用表 — key = id（form 是运行时 HI 对象，不适宜存 registry）
unless(boundp('GLTv_litePluginForms)
  GLTv_litePluginForms = makeTable("litePluginForms" nil)
)

;; ==============================================================================
;; 内部：在 plugins 树中按 id 递归查找节点
;; ==============================================================================

procedure(GLTf_litePlugin_findNodeById(nodes id)
  let((result)
    result = nil
    foreach(node nodes
      when(!result
        if(GLTi_strEqual(GLTi_assocGet('id node) id) then
          result = node
        else
          when(GLTi_assocGet('type node) == 'submenu
            let((children)
              children = GLTi_assocGet('children node)
              when(children
                result = GLTf_litePlugin_findNodeById(children id)
              )
            )
          )
        )
      )
    )
    result
  )
)

;; ==============================================================================
;; 内部：从 node 的 children 提取 spec — (label funcName paramSpecs)
;; ==============================================================================

procedure(GLTf_litePlugin_parseSpec(node)
  let((children)
    children = GLTi_assocGet('children node)
    list(
      GLTi_assocGet('label node)
      GLTi_assocGet('funcName children)
      GLTi_assocGet('paramSpecs children)
    )
  )
)

;; ==============================================================================
;; 内部：当 default 未指定时（nil），按类型计算自动默认值
;; ==============================================================================

procedure(GLTf_litePlugin_getDefault(psType label)
  let((cv)
    case(psType
      ('libName
        cv = errset(geGetEditCellView())
        if(cv && car(cv) then car(cv)~>libName else "")
      )
      ('cellName
        cv = errset(geGetEditCellView())
        if(cv && car(cv) then car(cv)~>cellName else "")
      )
      ('viewName  "schematic")
      ('file  sprintf(nil "/share/%s/%s" getShellEnvVar("USER") GLTf_sanitizeName(label)))
      ('dir   sprintf(nil "/share/%s/" getShellEnvVar("USER")))
      (t      "")
    )
  )
)

;; ==============================================================================
;; 字段类型 → HI 控件
;; ==============================================================================

procedure(GLTf_litePlugin_buildField(label type default fieldSym)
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

;; ==============================================================================
;; 表单创建
;; ==============================================================================

procedure(GLTf_litePlugin_createForm(id spec)
  let((label funcName paramSpecs fields y idx fieldSyms runBtn form)
    label      = nth(0 spec)
    funcName   = nth(1 spec)
    paramSpecs = nth(2 spec)

    fields = nil
    y = 20

    ;; 第1行：func 字段（只读，显示目标函数名）
    fields = append1(fields
      list(hiCreateStringField(
        ?name 'funcField ?prompt "func:"
        ?value sprintf(nil "%L" funcName) ?editable nil ?enabled t)
        20:y 700:30 60))
    y = y + 40

    ;; 遍历 paramSpecs，每个参数一个 HI 字段
    idx = 0
    fieldSyms = nil
    foreach(ps paramSpecs
      let((psLabel psType psDefault fieldSym promptWidth)
        psLabel  = nth(0 ps)
        psType   = nth(1 ps)
        psDefault = if(nth(2 ps) then nth(2 ps)
                     else GLTf_litePlugin_getDefault(psType label))
        fieldSym = concat(sprintf(nil "GLT_lp_%d" idx))
        promptWidth = if(member(psType list('libName 'cellName 'viewName)) then 60 else 0)
        fields = append1(fields
          list(GLTf_litePlugin_buildField(psLabel psType psDefault fieldSym) 20:y 700:30 promptWidth))
        fieldSyms = append1(fieldSyms fieldSym)
        y = y + 40
        idx = idx + 1
      )
    )

    ;; Run 按钮（最末行）
    runBtn = hiCreateButton(?name 'runBtn ?buttonText "Run"
      ?callback 'GLTf_litePluginRunCB)
    fields = append1(fields list(runBtn 20:y 80:30))

    form = hiCreateAppForm(
      ?name concat(id)
      ?formTitle label
      ?initialSize list(760 y + 80)
      ?dialogStyle 'modeless
      ?dontBlock t
      ?buttonLayout 'Empty
      ?fields fields
    )

    ;; 暂存 spec 和字段名到 form defstruct，供 Run 按钮读取
    form->GLT_liteSpec = spec
    form->GLT_liteFieldSyms = fieldSyms

    ;; 记入复用表
    GLTv_litePluginForms[id] = form

    form
  )
)

;; ==============================================================================
;; 菜单回调：打开表单（统一入口）
;; ==============================================================================

procedure(GLTf_litePluginCB(id)
  prog((node spec form)
    node = GLTf_litePlugin_findNodeById(
      GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry)) id)
    unless(node
      printf("ERROR: Lite plugin node not found for id '%s'\n" id)
      return(nil)
    )
    spec = GLTf_litePlugin_parseSpec(node)
    form = GLTv_litePluginForms[id]
    if(form then
      hiDisplayForm(form)
    else
      form = GLTf_litePlugin_createForm(id spec)
      hiDisplayForm(form)
    )
  )
)

;; ==============================================================================
;; Run 按钮回调：收集参数 → 类型转换 → apply(funcName args)
;; ==============================================================================

procedure(GLTf_litePluginRunCB(o_field g_scope)
  let((form spec funcName paramSpecs args idx fieldSym raw)
    form = hiGetCurrentForm()
    spec = form->GLT_liteSpec
    funcName   = nth(1 spec)
    paramSpecs = nth(2 spec)

    args = nil
    idx = 0
    foreach(ps paramSpecs
      let((psType)
        psType   = nth(1 ps)
        fieldSym = nth(idx form->GLT_liteFieldSyms)
        raw = get(form fieldSym)->value
        args = append1(args
          case(psType
            ('int     if(stringp(raw) then atoi(raw) else raw))
            ('float   if(stringp(raw) then atof(raw) else raw))
            ('boolean if(raw then t else nil))
            (t        raw)  ;; string / libName / cellName / viewName / file / dir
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

;; ==============================================================================
;; 主函数：GLT_litePlugin — 不依赖 GLT_addMenuItem，直接操作 registry
;; ==============================================================================

procedure(GLT_litePlugin(label funcName paramSpecs @optional parent)
  prog((segments id menuItems newNode ensureResult)
    unless(stringp(label)
      printf("ERROR: label must be a string\n")
      return(nil)
    )
    parent = if(parent then parent else "/")
    segments = GLTf_parseParentPath(parent)
    if(segments == 'error then
      printf("ERROR: Invalid parent path '%s'\n" parent)
      return(nil)
    )

    ;; 读 plugins 栏 → 预生成唯一 id
    menuItems = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    id = GLTf_resolveIdConflict(menuItems GLTf_generateId(segments label))

    ;; 构造 litePlugin node — spec 存入 children
    newNode = list(
      list('id id)
      list('label label)
      list('type 'litePlugin)
      list('callback list('GLTf_litePluginCB id))
      list('enabled t)
      list('children list(
        list('funcName funcName)
        list('paramSpecs paramSpecs)
      ))
    )

    ;; 路径确保 + 插入
    ensureResult = GLTf_ensurePathExists(menuItems segments newNode)
    unless(cadr(ensureResult)
      printf("ERROR: Cannot mount under '%s': '%s' is not a submenu\n"
        parent caddr(ensureResult))
      return(nil)
    )

    ;; 写回 plugins 栏
    GLTv_registry = GLTi_assocSet('menuItems
      GLTi_assocSet('plugins car(ensureResult)
        GLTi_assocGet('menuItems GLTv_registry))
      GLTv_registry)

    printf("Lite plugin built: %s -> %s(" label funcName)
    foreach(ps paramSpecs printf " %s" nth(0 ps))
    printf(" )  (id: %s)\n" id)
    list(t "" id)
  )
)

;; ==============================================================================
;; 加载提示
;; ==============================================================================

printf("Loaded: GLT_lite_plugin.il  (%s)\n" GLT_litePlugin_version)
printf("  Usage: GLT_litePlugin(label funcName paramSpecs [parent])\n")
