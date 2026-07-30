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
  let((label funcName paramSpecs cv fields y idx fieldSyms runBtn form)
    label      = nth(0 spec)
    funcName   = nth(1 spec)
    paramSpecs = nth(2 spec)

    ;; 获取当前 cellView（一次 errset，供 default 自动取值复用）
    cv = errset(geGetEditCellView())
    cv = if(cv then car(cv) else nil)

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
                     else case(psType
                       ('libName   if(cv then cv~>libName else ""))
                       ('cellName  if(cv then cv~>cellName else ""))
                       ('viewName  "schematic")
                       ('file  sprintf(nil "/share/%s/%s" getShellEnvVar("USER") GLTf_sanitizeName(label)))
                       ('dir   sprintf(nil "/share/%s/" getShellEnvVar("USER")))
                       (t      "")))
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
    foreach(a args printf(" %L" a))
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
      GLTi_writeLog('ERROR "GLT_litePlugin: label must be a string")
      return(list(nil "label must be a string" nil))
    )
    parent = if(parent then parent else "/")
    segments = GLTf_parseParentPath(parent)
    if(segments == 'error then
      GLTi_writeLog('ERROR sprintf(nil "GLT_litePlugin: Invalid parent path '%s'" parent))
      return(list(nil sprintf(nil "Invalid parent path: '%s'" parent) nil))
    )

    ;; 读 plugins 栏 → 预生成唯一 id
    menuItems = GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    id = GLTf_resolveIdConflict(menuItems GLTf_generateId(segments label))

    ;; 构造 litePlugin node — spec 存入 children
    newNode = GLTf_menuBuildNode(id label 'litePlugin
      list('GLTf_litePluginCB id) t
      list(list('funcName funcName) list('paramSpecs paramSpecs)))

    ;; 路径确保 + 插入
    ensureResult = GLTf_ensurePathExists(menuItems segments newNode)
    unless(cadr(ensureResult)
      GLTi_writeLog('ERROR sprintf(nil
        "GLT_litePlugin: Cannot mount under '%s': '%s' is not a submenu"
        parent caddr(ensureResult)))
      return(list(nil
        sprintf(nil "Cannot mount under '%s': '%s' is not a submenu"
          parent caddr(ensureResult))
        nil))
    )

    ;; 写回 plugins 栏
    GLTv_registry = GLTi_assocSet('menuItems
      GLTi_assocSet('plugins car(ensureResult)
        GLTi_assocGet('menuItems GLTv_registry))
      GLTv_registry)

    GLTi_writeLog('INFO sprintf(nil "Lite plugin built: %s (id=%s)" label id))
    return(list(t "" id))
  )
)

;; ==============================================================================
;; 加载提示
;; ==============================================================================

printf("Loaded: GLT_lite_plugin.il  (%s)\n" GLT_litePlugin_version)
printf("  Usage: GLT_litePlugin(label funcName paramSpecs [parent])\n")
