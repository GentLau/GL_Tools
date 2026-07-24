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
  let((x1 x2 y fields
        debugCheck refreshBtn
        verField lineField doneField
        bootFrame bootField
        cfgFrame  cfgField
        regFrame  regField
        plugFrame plugField)

    x1 = 20   ; 左列
    x2 = 280  ; 右列

    ;; ---- 顶部工具栏 ----
    debugCheck = hiCreateBooleanButton(
      ?name 'debugCheck
      ?buttonText "Debug Logging"
      ?value GLT_debugTools_readDebugState()
      ?callback 'GLT_debugTools_debugToggleCB
    )
    refreshBtn = hiCreateButton(
      ?name 'refreshBtn
      ?buttonText "Refresh"
      ?callback 'GLT_debugTools_refreshCB
    )

    ;; ---- 简单值: 一行三个只读字段 ----
    verField = hiCreateStringField(
      ?name 'verField ?prompt "Version:" ?value "" ?editable nil ?enabled t)
    lineField = hiCreateStringField(
      ?name 'lineField ?prompt "Log Lines:" ?value "" ?editable nil ?enabled t)
    doneField = hiCreateStringField(
      ?name 'doneField ?prompt "Done:" ?value "" ?editable nil ?enabled t)

    ;; ---- 复杂数据: MLTextField（只读，独立滚动） ----
    bootFrame = hiCreateFrameField(?name 'bootFrame ?labelText "Bootstrap")
    bootField  = hiCreateMLTextField(
      ?name 'bootField ?prompt "" ?value "" ?editable nil ?enabled t)

    cfgFrame = hiCreateFrameField(?name 'cfgFrame ?labelText "Config")
    cfgField  = hiCreateMLTextField(
      ?name 'cfgField ?prompt "" ?value "" ?editable nil ?enabled t)

    regFrame = hiCreateFrameField(?name 'regFrame ?labelText "Registry (menuItems)")
    regField  = hiCreateMLTextField(
      ?name 'regField ?prompt "" ?value "" ?editable nil ?enabled t)

    plugFrame = hiCreateFrameField(?name 'plugFrame ?labelText "Plugins")
    plugField  = hiCreateMLTextField(
      ?name 'plugField ?prompt "" ?value "" ?editable nil ?enabled t)

    ;; ---- 布局 ----
    y = 20
    fields = list(
      list(debugCheck  x1:y  220:30)
      list(refreshBtn  x2:y   90:30)
    )
    y = y + 45
    fields = append1(fields list(verField    x1:y  240:30  70))
    fields = append1(fields list(lineField   x2:y  240:30  70))
    fields = append1(fields list(doneField   520:y 200:30  50))
    y = y + 45
    fields = append1(fields list(bootFrame   10:y  740:120  16))
    fields = append1(fields list(bootField    x1:y  720:120))
    y = y + 140
    fields = append1(fields list(cfgFrame    10:y  740:120  16))
    fields = append1(fields list(cfgField     x1:y  720:120))
    y = y + 140
    fields = append1(fields list(regFrame    10:y  740:120  16))
    fields = append1(fields list(regField     x1:y  720:120))
    y = y + 140
    fields = append1(fields list(plugFrame   10:y  740:80  16))
    fields = append1(fields list(plugField    x1:y  720:80))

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
