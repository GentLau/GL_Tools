;; f_bootstrap.il — 系统启动入口模块
;;
;; 职责：零参/可选路径初始化、加载通用配置、启动脚本与菜单
;; 依赖：b_persistence.il（GLTi_loadConfig）、b_script.il（GLTi_loadScripts）、
;;       u_path.il（GLTi_pathSame）、f_cmd_management.il（GLTf_initCmdPresetsRuntime）、
;;       f_builtin_plugins.il（GLTf_syncBuiltinPlugins）
;;       f_menu.il（GLTf_initSystemItems, GLTf_refreshCmdItems, GLTf_rebuildMenu）
;; 持有变量：GLTv_bootstrap

;; 输入：configFilePath — 可选配置文件路径；loaderFilePath — 可选工具自身路径
;; 输出：恒返回 t
;; 功能：首次调用时确定配置路径（缺省 "./GLT_config.dat"，交由 CIW 原生解析）；
;;       重复调用仅刷新菜单（幂等）
procedure(GLT_init(@optional configFilePath loaderFilePath)
  prog((loadResult configPath loaderPath newConfigPath)
    when(boundp('GLTv_bootstrap) && GLTv_bootstrap &&
         GLTi_assocGet('configFilePath GLTv_bootstrap)
      newConfigPath = nil
      when(stringp(configFilePath) && strlen(GLTi_strTrim(configFilePath)) > 0
        newConfigPath = GLTi_strTrim(configFilePath)
        when(!GLTi_pathSame(newConfigPath GLTi_assocGet('configFilePath GLTv_bootstrap))
          GLTi_writeLog('WARN sprintf(nil
            "GL_Tools already initialized with config '%s'; ignoring new configFilePath '%s'"
            GLTi_assocGet('configFilePath GLTv_bootstrap) newConfigPath))
        )
      )
      GLTv_initDone = t
      GLTf_initSystemItems()
      GLTf_refreshCmdItems()
      GLTf_rebuildMenu()
      GLTi_writeLog('INFO "GL_Tools re-initialized (menu refreshed)")
      return(t)
    )
    when(!boundp('GLTv_bootstrap)
      GLTv_bootstrap = nil
    )
    GLTv_initDone = nil
    GLTv_menuDirty = nil
    loaderPath = loaderFilePath
    unless(stringp(loaderPath) && strlen(loaderPath) > 0
      loaderPath = if(GLTv_bootstrap then
        GLTi_assocGet('loaderFilePath GLTv_bootstrap)
      else
        nil)
    )
    if(stringp(configFilePath) && strlen(GLTi_strTrim(configFilePath)) > 0 then
      configPath = GLTi_strTrim(configFilePath)
    else
      configPath = "./GLT_config.dat"
    )
    GLTv_bootstrap = list(
      list('configFilePath configPath)
      list('loaderFilePath loaderPath)
    )
    loadResult = GLTi_loadConfig(configPath)
    if(car(loadResult) then
      if(caddr(loadResult) then
        GLTv_config = caddr(loadResult)
        GLTi_writeLog('DEBUG sprintf(nil "Config loaded: %s" configPath))
      else
        GLTv_config = nil
        GLTi_writeLog('INFO "Config empty, using consumer defaults")
      )
    else
      GLTv_config = nil
      GLTi_writeLog('WARN sprintf(nil "Config load failed: %s, using consumer defaults"
        cadr(loadResult)))
    )
    when(GLTv_config && assoc('cmdPresets GLTv_config)
      GLTv_config = GLTi_assocSet('cmdPresets
        GLTf_initCmdPresetsRuntime(GLTi_assocGet('cmdPresets GLTv_config))
        GLTv_config)
    )
    GLTf_initSystemItems()
    GLTf_refreshCmdItems()
    GLTf_syncBuiltinPlugins(GLTv_config)
    let((loadResult2 scripts)
      loadResult2 = GLTi_loadScripts(GLTi_assocGet('skillScripts GLTv_config) nil
        GLTi_assocGet('loadedPaths GLTv_registry))
      when(car(loadResult2)
        GLTv_registry = GLTi_assocSet('loadedPaths caddr(loadResult2) GLTv_registry)
        scripts = GLTi_assocGet('skillScripts GLTv_config)
        GLTi_writeLog('INFO sprintf(nil "Scripts loaded: %d"
          if(listp(scripts) then length(scripts) else 0)))
      )
    )
    GLTv_initDone = t
    GLTf_scheduleMenuRebuild()
    GLTi_writeLog('INFO "GL_Tools initialized")
    return(t)
  )
)
