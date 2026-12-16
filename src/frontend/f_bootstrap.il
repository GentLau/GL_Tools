;; f_bootstrap.il — 系统启动入口模块
;;
;; 职责：接收启动参数、准备默认值、启动时加载配置、启动时加载脚本、初始化菜单
;; 依赖：b_persistence.il（GLTi_loadConfig）
;;       b_script.il（GLTi_loadScripts）
;;       f_menu.il（GLTf_initSystemItems, GLTf_refreshCmdItems, GLTf_rebuildMenu）
;; 持有变量：GLTv_bootstrap

;; 输入：configFilePath — 配置文件绝对路径，loaderFilePath — 可选，不传则取 GLTv_bootstrap 预埋值
;; 输出：t / nil
;; 功能：系统初始化主流程：
;;   0. reload 检测（bootstrap 已有 configFilePath → 仅刷新菜单）
;;   1. 补齐 bootstrap 结构
;;   2. 加载配置（失败用默认值）
;;   3. 初始化菜单注册表（先于脚本加载，保证内置项就位）
;;   4. 加载已启用脚本（插件追加到已有注册表）
;;   5. 重建菜单对象并插入 CIW（异步，等 CIW 就绪）
;; 此为外部调用的唯一初始化入口
procedure(GLT_init(configFilePath @optional loaderFilePath)
  prog((loadResult)
    ; 0. 检查是否已初始化——bootstrap 中已有 configFilePath 则仅刷新菜单
    when(GLTv_bootstrap && GLTi_assocGet('configFilePath GLTv_bootstrap)
      GLTf_initSystemItems()
      GLTf_refreshCmdItems()
      GLTf_rebuildMenu()
      GLTi_writeLog('INFO "GL_Tools re-initialized (menu refreshed)")
      return(t)
    )
    ; loaderFilePath 默认取预埋值
    unless(loaderFilePath
      loaderFilePath = GLTi_assocGet('loaderFilePath GLTv_bootstrap)
      GLTi_writeLog('DEBUG sprintf(nil "loaderFilePath defaulted from bootstrap: %L" loaderFilePath))
    )
    ; 1. 构建 bootstrap 结构
    GLTv_bootstrap = list(
      list('configFilePath configFilePath)
      list('loaderFilePath loaderFilePath)
      list('defaults GLTi_defaultConfig())
    )
    ; 2. 从磁盘加载配置（失败用默认值）
    loadResult = GLTi_loadConfig(configFilePath)
    if(car(loadResult) then
      if(caddr(loadResult) then
        GLTv_config = caddr(loadResult)
        GLTi_writeLog('DEBUG sprintf(nil "Config loaded: %s" configFilePath))
      else
        GLTv_config = GLTi_assocGet('defaults GLTv_bootstrap)
        GLTi_writeLog('INFO "Config empty, using defaults")
      )
    else
      GLTv_config = GLTi_assocGet('defaults GLTv_bootstrap)
      GLTi_writeLog('WARN sprintf(nil "Config load failed: %s, using defaults" cadr(loadResult)))
    )
    ; 3. 初始化 system + cmd 栏（先于脚本加载，保证内置项就位后插件再追加）
    GLTf_initSystemItems()
    GLTf_refreshCmdItems()
    ; 4. 加载所有已启用脚本（插件 GLT_addMenuItem 追加到已有注册表）
    let((loadResult2)
      loadResult2 = GLTi_loadScripts(GLTi_assocGet('skillScripts GLTv_config) nil
        GLTi_assocGet('loadedPaths GLTv_registry))
      when(car(loadResult2)
        GLTv_registry = GLTi_assocSet('loadedPaths caddr(loadResult2) GLTv_registry)
        GLTi_writeLog('INFO sprintf(nil "Scripts loaded: %d" length(GLTi_assocGet('skillScripts GLTv_config))))
      )
    )
    ; 5. 重建菜单对象并插入 CIW
    hiEnqueueCmd("GLTf_rebuildMenu()")
    GLTi_writeLog('DEBUG "Menu rebuild enqueued")
    ; 6. 初始化完成
    GLTi_writeLog('INFO "GL_Tools initialized")
    return(t)
  )
)
