;; ===================================================================
;; f_ext_interface.il — GLT_* 第三方扩展接口
;;
;; 职责：提供第三方工具注册/注销菜单项的能力
;; 依赖：u_string.il（GLTi_strStartsWith）
;; 持有变量：GLTv_registry（通过 f_menu.il 间接操作）
;; ===================================================================

;; 输入：id — 唯一标识（必须以 "GLT_Menu" 开头），label — 显示文本，
;;       callback — 回调函数（type='submenu 时为 nil），style — 样式 plist（可选）
;;       style 可包含:
;;         'type     — 'item (默认) / 'separator / 'submenu
;;         'enabled  — t (默认) / nil
;;         'children — type='submenu 时必填: list of GLTf_menuBuildNode(...)
;; 输出：t / nil
;; 功能：向 GLTv_registry.menuItems 注册新菜单项并自动重建菜单。
;;       防护：id 不以 "GLT_Menu" 开头则拒绝；id 已存在则覆盖
;;       支持层次化子菜单：设置 style 中 type='submenu 并传入 children 列表。
;;       children 递归支持任意深度嵌套，删除父节点时子树自动清理。
procedure(GLT_addMenuItem(id label callback @optional style)
  prog((actualType actualEnabled actualChildren items)
    unless(GLTi_strStartsWith(id "GLT_Menu")
      GLTi_writeLog('WARN sprintf(nil "GLT_addMenuItem rejected: bad id %s" id))
      printf("GLT_addMenuItem: id must start with 'GLT_Menu', got: %s\n" id)
      return(nil)
    )
    actualType = if(style then GLTi_assocGet('type style) else 'item)
    actualEnabled = if(style then GLTi_assocGet('enabled style) else t)
    actualChildren = if(style then GLTi_assocGet('children style) else nil)
    unless(actualType
      actualType = 'item
    )
    unless(actualEnabled
      actualEnabled = t
    )
    ; 移除已存在的同 id 项
    items = GLTf_extRemoveById(GLTi_assocGet('menuItems GLTv_registry) id)
    ; 追加新项
    items = append1(items
      GLTf_menuBuildNode(id label actualType callback actualEnabled actualChildren))
    GLTv_registry = GLTi_assocSet('menuItems items GLTv_registry)
    ; 自动重建菜单
    GLTf_rebuildMenu()
    GLTi_writeLog('INFO sprintf(nil "Menu item added: %s" id))
    return(t)
  )
)

;; 输入：id — 待移除菜单项的唯一标识（必须以 "GLT_Menu" 开头）
;; 输出：t / nil
;; 功能：从 GLTv_registry.menuItems 移除指定项并自动重建菜单。
;;       防护：id 不以 "GLT_Menu" 开头则拒绝（禁止越权操作内置项）
;;       若被移除的是 type='submenu 节点，其整个子树自动清理。
procedure(GLT_removeMenuItem(id)
  prog(()
    unless(GLTi_strStartsWith(id "GLT_Menu")
      GLTi_writeLog('WARN sprintf(nil "GLT_removeMenuItem rejected: bad id %s" id))
      printf("GLT_removeMenuItem: id must start with 'GLT_Menu', got: %s\n" id)
      return(nil)
    )
    GLTv_registry = GLTi_assocSet('menuItems
      GLTf_extRemoveById(GLTi_assocGet('menuItems GLTv_registry) id)
      GLTv_registry)
    GLTf_rebuildMenu()
    GLTi_writeLog('INFO sprintf(nil "Menu item removed: %s" id))
    return(t)
  )
)

;; 内部：按 id 移除注册表条目
procedure(GLTf_extRemoveById(items id)
  let((result)
    result = nil
    foreach(item items
      unless(GLTi_strEqual(GLTi_assocGet('id item) id)
        result = cons(item result)
      )
    )
    reverse(result)
  )
)

;; ===== 调试开关 =====

procedure(GLT_debugOn()
  let((logSub)
    logSub = GLTi_assocGet('logConfig GLTv_config)
    when(logSub
      GLTv_config = GLTi_assocSet('logConfig
        GLTi_assocSet('GLT_debug t logSub) GLTv_config)
    )
    t
  )
)

procedure(GLT_debugOff()
  let((logSub)
    logSub = GLTi_assocGet('logConfig GLTv_config)
    when(logSub
      GLTv_config = GLTi_assocSet('logConfig
        GLTi_assocSet('GLT_debug nil logSub) GLTv_config)
    )
    t
  )
)

;; 诊断：打印全部全局变量状态，CIW 敲 GLT_debug_state() 即可
procedure(GLT_debug_state()
  printf("=== GL_Tools Debug State ===\n")
  printf("GLTv_bootstrap    = %L\n" GLTv_bootstrap)
  printf("GLTv_config       = %L\n" GLTv_config)
  printf("GLTv_registry     = %L\n" GLTv_registry)
  printf("GLTv_version      = %L\n" GLTv_version)
  printf("GLTv_logLineCount = %L\n" GLTv_logLineCount)
  printf("GLTv_menu         = %L\n" GLTv_menu)
)
