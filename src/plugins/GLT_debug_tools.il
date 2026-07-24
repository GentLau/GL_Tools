;; ==============================================================================
;; GLT_debug_tools.il — GL_Tools 插件：全局变量查看器 + Debug开关
;;
;; 菜单路径: debug panel
;; 依赖: GL_Tools 已加载
;; 用法: load "GLT_debug_tools.il"
;; ==============================================================================

GLT_debugTools_form = nil
GLT_debugTools_version = "V1.0Alpha"

;; ==============================================================================
;; 表单创建
;; ==============================================================================

procedure(GLT_debugTools_createForm()
  let((L R colW boxH y fields
        bFX bFY bFW bFH cFX cFY cFW cFH
        rFX rFY rFW rFH pFX pFY pFW pfH
        debugCheck refreshBtn
        verField lineField doneField
        bootFrame bootField
        cfgFrame  cfgField
        regFrame  regField
        plugFrame plugField)

    L = 20        ; 左列x
    R = 390       ; 右列x
    colW = 350    ; 列宽
    boxH = 180    ; 文本框高

    ;; ---- 顶部工具栏 ----
    debugCheck = hiCreateBooleanButton(
      ?name 'debugCheck
      ?buttonText "Debug Logging"
      ?buttonLocation 'left
      ?value GLT_debugTools_readDebugState()
      ?callback 'GLT_debugTools_debugToggleCB
    )
    refreshBtn = hiCreateButton(
      ?name 'refreshBtn ?buttonText "Refresh"
      ?callback 'GLT_debugTools_refreshCB
    )

    ;; ---- 简单值 ----
    verField = hiCreateStringField(
      ?name 'verField ?prompt "Version:" ?value "" ?editable nil ?enabled t)
    lineField = hiCreateStringField(
      ?name 'lineField ?prompt "Log Lines:" ?value "" ?editable nil ?enabled t)
    doneField = hiCreateStringField(
      ?name 'doneField ?prompt "Done:" ?value "" ?editable nil ?enabled t)

    ;; ---- 2x2 数据区 ----
    bootFrame = hiCreateFrameField(?name 'bootFrame ?labelText "Bootstrap")
    bootField  = hiCreateMLTextField(
      ?name 'bootField ?prompt "GLTv_bootstrap" ?value "" ?editable nil ?enabled t)

    cfgFrame = hiCreateFrameField(?name 'cfgFrame ?labelText "Config")
    cfgField  = hiCreateMLTextField(
      ?name 'cfgField ?prompt "GLTv_config" ?value "" ?editable nil ?enabled t)

    regFrame = hiCreateFrameField(?name 'regFrame ?labelText "Registry")
    regField  = hiCreateMLTextField(
      ?name 'regField ?prompt "GLTv_registry" ?value "" ?editable nil ?enabled t)

    plugFrame = hiCreateFrameField(?name 'plugFrame ?labelText "Plugins")
    plugField  = hiCreateMLTextField(
      ?name 'plugField ?prompt "Plugin Globals" ?value "" ?editable nil ?enabled t)

    ;; ---- 布局（所有坐标预计算完再嵌 2D 属性） ----
    ; row 0: toolbar
    y = 20
    fields = list(
      list(debugCheck  L:y  180:30)
      list(refreshBtn  R:y  90:30)
    )
    ; row 1: simple values
    y = y + 45
    fields = append1(fields list(verField    L:y   200:30  70))
    fields = append1(fields list(lineField   R:y   170:30  70))
    fields = append1(fields list(doneField   580:y 140:30  50))

    ; row 2: bootstrap + config
    y = y + 50
    bFX = L + 10
    bFY = y + 10
    bFW = colW - 20
    bFH = boxH - 20
    cFX = R + 10
    cFY = y + 10
    cFW = colW - 20
    cFH = boxH - 20
    fields = append1(fields list(bootFrame   L:y   colW:boxH   16))
    fields = append1(fields list(bootField   bFX:bFY  bFW:bFH  120))
    fields = append1(fields list(cfgFrame    R:y   colW:boxH   16))
    fields = append1(fields list(cfgField    cFX:cFY  cFW:cFH  120))

    ; row 3: registry + plugins
    y = y + boxH + 20
    rFX = L + 10
    rFY = y + 10
    rFW = colW - 20
    rFH = boxH - 20
    pFX = R + 10
    pFY = y + 10
    pFW = colW - 20
    pfH = boxH - 20
    fields = append1(fields list(regFrame    L:y   colW:boxH   16))
    fields = append1(fields list(regField    rFX:rFY  rFW:rFH  120))
    fields = append1(fields list(plugFrame   R:y   colW:boxH   16))
    fields = append1(fields list(plugField   pFX:pFY  pFW:pfH  120))

    GLT_debugTools_form = hiCreateAppForm(
      ?name 'GLT_debugToolsForm
      ?formTitle "GL_Tools Debug Panel"
      ?initialSize list(760 y + 110)
      ?dialogStyle 'modeless
      ?dontBlock t
      ?buttonLayout 'Empty
      ?fields fields
    )

    GLT_debugTools_refreshForm()
  )
)

;; ==============================================================================
;; 递归格式化 — 缩进嵌套结构，每行一条
;; ==============================================================================

procedure(GLT_debugTools_pprint(data @optional (indent 0))
  let((pad result)
    pad = GLT_debugTools_mkPad(indent)
    cond(
      (eq(data nil)
        "nil"
      )
      (listp(data) && eq(length(data) 0)
        "()"
      )
      (listp(data)
        result = ""
        foreach(item data
          if(listp(item) && length(item) == 2 && symbolp(car(item)) then
            result = strcat(result
              sprintf(nil "%s(%s %s)\n" pad
                car(item) GLT_debugTools_pprint(cadr(item) indent + 1)))
          else
            result = strcat(result
              sprintf(nil "%s%s\n" pad GLT_debugTools_pprint(item indent + 1)))
          )
        )
        result
      )
      (t sprintf(nil "%L" data))
    )
  )
)

procedure(GLT_debugTools_mkPad(n)
  let((s i)
    s = ""
    for(i 0 n - 1 s = strcat(s "  "))
    s
  )
)

;; ==============================================================================
;; 表单回填
;; ==============================================================================

procedure(GLT_debugTools_refreshForm()
  let((form)
    form = GLT_debugTools_form
    form->debugCheck->value = GLT_debugTools_readDebugState()
    form->verField->value   = GLTv_version
    form->lineField->value  = if(boundp('GLTv_logLineCount) then
      sprintf(nil "%L" GLTv_logLineCount) else "-")
    form->doneField->value  = if(boundp('GLTv_doneInProgress) then
      sprintf(nil "%L" GLTv_doneInProgress) else "-")
    form->bootField->value  = if(boundp('GLTv_bootstrap) then
      GLT_debugTools_pprint(GLTv_bootstrap) else "nil")
    form->cfgField->value   = if(boundp('GLTv_config) then
      GLT_debugTools_pprint(GLTv_config) else "nil")
    form->regField->value   = if(boundp('GLTv_registry) then
      GLT_debugTools_pprint(GLTv_registry) else "nil")
    form->plugField->value  = GLT_debugTools_listPlugins()
  )
)

;; ==============================================================================
;; 插件列表
;; ==============================================================================

procedure(GLT_debugTools_listPlugins()
  let((lines)
    lines = ""
    when(boundp('GLT_extConn_version)
      lines = strcat(lines sprintf(nil "extract_connectivity  %s  form=%L\n"
        GLT_extConn_version GLT_extConn_form))
    )
    lines = strcat(lines sprintf(nil "debug_tools          %s  form=%L\n"
      GLT_debugTools_version GLT_debugTools_form))
    lines
  )
)

;; ==============================================================================
;; Debug 状态
;; ==============================================================================

procedure(GLT_debugTools_readDebugState()
  let((logSub)
    logSub = GLTi_assocGet('logConfig GLTv_config)
    if(logSub then GLTi_assocGet('GLT_debug logSub) else nil)
  )
)

;; ==============================================================================
;; 回调
;; ==============================================================================

procedure(GLT_debugTools_openForm()
  if(GLT_debugTools_form then
    GLT_debugTools_refreshForm()
    hiDisplayForm(GLT_debugTools_form)
  else
    GLT_debugTools_createForm()
    hiDisplayForm(GLT_debugTools_form)
  )
)

procedure(GLT_debugTools_refreshCB(o_field g_scope)
  GLT_debugTools_refreshForm()
)

;; hiCreateBooleanButton symbol回调仅收 t/nil (ref/skuiref/chap8:6923)
procedure(GLT_debugTools_debugToggleCB(value)
  if(value then GLT_debugOn() else GLT_debugOff())
)

;; ==============================================================================
;; 注册菜单
;; ==============================================================================

let((ret)
  ret = GLT_addMenuItem("debug panel" 'GLT_debugTools_openForm 'item t "/")
  if(car(ret) then
    printf("Loaded: GLT_debug_tools.il  (%s)\n" GLT_debugTools_version)
    printf("  Menu: GL_Tools > debug panel  (id: %s)\n" caddr(ret))
  else
    printf("WARN: GLT_debug_tools registration failed: %s\n" cadr(ret))
  )
)
