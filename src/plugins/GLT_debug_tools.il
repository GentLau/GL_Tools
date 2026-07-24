;; ==============================================================================
;; GLT_debug_tools.il — GL_Tools 插件：全局变量查看器
;;
;; 菜单路径: debug
;; 功能: 展示所有 GLTv_* 全局变量 + 刷新按钮 + Debug开关（立即生效）
;; 依赖: GL_Tools 已加载
;; 用法: load "GLT_debug_tools.il"
;; ==============================================================================

;; ---- 全局变量 ----
GLT_debugTools_form = nil
GLT_debugTools_version = "V1.0Alpha"

;; ==============================================================================
;; 表单创建
;; ==============================================================================

procedure(GLT_debugTools_createForm()
  let((fields refreshBtn debugCheck labelFields)

    ;; 状态文本区（只读多行）
    stateField = hiCreateMLTextField(
      ?name 'stateField
      ?prompt "Global Variables:"
      ?value ""
      ?editable nil
      ?enabled t
    )

    ;; 刷新按钮
    refreshBtn = hiCreateButton(
      ?name 'refreshBtn
      ?buttonText "Refresh"
      ?callback 'GLT_debugTools_refreshCB
    )

    ;; Debug开关（checkbox，立即生效）
    debugCheck = hiCreateBooleanButton(
      ?name 'debugCheck
      ?buttonText "Enable Debug Logging"
      ?value GLT_debugTools_readDebugState()
      ?callback 'GLT_debugTools_debugToggleCB
    )

    fields = list(
      list(stateField   20:20  720:400  120)
      list(refreshBtn   20:440  90:30)
      list(debugCheck  130:440  220:30)
    )

    GLT_debugTools_form = hiCreateAppForm(
      ?name 'GLT_debugToolsForm
      ?formTitle "GL_Tools Debug Panel"
      ?initialSize list(760 510)
      ?dialogStyle 'modeless
      ?dontBlock t
      ?buttonLayout 'Empty
      ?fields fields
    )

    ;; 初态填充
    GLT_debugTools_refreshForm()
  )
)

;; ==============================================================================
;; 表单回填
;; ==============================================================================

procedure(GLT_debugTools_refreshForm()
  GLT_debugTools_form->stateField->value = GLT_debugTools_buildState()
  GLT_debugTools_form->debugCheck->value = GLT_debugTools_readDebugState()
)

;; ==============================================================================
;; 构造状态字符串
;; ==============================================================================

procedure(GLT_debugTools_buildState()
  let((lines)
    lines = ""
    lines = strcat(lines sprintf(nil "GLTv_version       = %L\n" GLTv_version))
    lines = strcat(lines sprintf(nil "GLTv_logLineCount  = %L\n" GLTv_logLineCount))
    lines = strcat(lines sprintf(nil "GLTv_doneInProgress = %L\n" GLTv_doneInProgress))
    lines = strcat(lines sprintf(nil "GLTv_menu          = %L\n"
      if(boundp('GLTv_menu) && GLTv_menu then "<menu object>" else "nil")))
    lines = strcat(lines "---\n")
    lines = strcat(lines sprintf(nil "GLTv_bootstrap     = %L\n" GLTv_bootstrap))
    lines = strcat(lines sprintf(nil "GLTv_config        = %L\n" GLTv_config))
    lines = strcat(lines sprintf(nil "GLTv_registry      = %L\n" GLTv_registry))
    lines = strcat(lines sprintf(nil "GLTv_windowForm    = %L\n" GLTv_windowForm))
    lines = strcat(lines "---\n")
    when(boundp('GLT_extConn_form)
      lines = strcat(lines sprintf(nil "GLT_extConn_form     = %L\n" GLT_extConn_form))
    )
    when(boundp('GLT_extConn_version)
      lines = strcat(lines sprintf(nil "GLT_extConn_version  = %L\n" GLT_extConn_version))
    )
    when(boundp('GLT_debugTools_version)
      lines = strcat(lines sprintf(nil "GLT_debugTools_version = %L\n" GLT_debugTools_version))
    )
    lines
  )
)

;; ==============================================================================
;; Debug状态读写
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

;; 菜单回调
procedure(GLT_debugTools_openForm()
  if(GLT_debugTools_form then
    GLT_debugTools_refreshForm()
    hiDisplayForm(GLT_debugTools_form)
  else
    GLT_debugTools_createForm()
    hiDisplayForm(GLT_debugTools_form)
  )
)

;; 刷新按钮回调
procedure(GLT_debugTools_refreshCB(o_field g_scope)
  GLT_debugTools_refreshForm()
)

;; Debug开关回调 — hiCreateBooleanButton symbol回调仅收一个参数(t/nil)
;; ref/skuiref/chap8: "only passes one argument, t or nil"
procedure(GLT_debugTools_debugToggleCB(value)
  if(value then
    GLT_debugOn()
  else
    GLT_debugOff()
  )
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
