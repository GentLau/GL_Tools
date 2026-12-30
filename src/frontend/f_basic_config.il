;; f_basic_config.il — Page1 Basic Config 控件回调与校验
;;
;; 依赖：u_string.il、u_path.il、b_file_io.il、b_log.il、f_widget_wrappers.il、f_builtin_plugins.il
;; 持有数据：GLTv_config.cacheDir、GLTv_config.logConfig

procedure(GLTf_cacheDirDefault()
  "./cache/"
)
procedure(GLTf_cacheDirEffective()
  let((value normalized)
    value = GLTi_assocGet('cacheDir GLTv_config)
    normalized = GLTi_pathNormalizeDir(value)
    if(normalized then normalized else GLTf_cacheDirDefault())
  )
)
procedure(GLTf_logFilePathEffective()
  let((value normalized)
    value = GLTi_assocGet('logFilePath
      GLTi_logConfigEffective(GLTi_assocGet('logConfig GLTv_config)))
    normalized = GLTi_pathNormalizeFile(value)
    if(normalized then normalized else "./GLT.log")
  )
)

;; 生成 Page 1 动态勾选框的稳定字段符号（仅供 UI 层使用）
procedure(GLTf_builtinPluginFieldSym(key)
  stringToSymbol(sprintf(nil "builtinPlugin_%s" key))
)

;; Page 1 底部动态 Built-in Plugins 字段（完全由 GLTv_builtinPlugins 元数据生成）
procedure(GLTf_builtinPluginsPageFields()
  let((plugins count rows frameHeight fields idx key label sym col row x y)
    plugins = if(listp(GLTv_builtinPlugins) then GLTv_builtinPlugins else nil)
    count = if(listp(plugins) then length(plugins) else 0)
    if(count == 0 then
      nil
    else
      rows = quotient(count + 1 2)
      frameHeight = 60 + rows * 40
      fields = list(list(
        hiCreateFrameField(?name 'builtinPluginsFrame ?labelText "Built-in Plugins")
        10:325 740:frameHeight 16))
      idx = 0
      foreach(p plugins
        when(listp(p)
          key = GLTi_assocGet('key p)
          label = GLTi_assocGet('label p)
          when(key && stringp(label)
            col = remainder(idx 2)
            row = quotient(idx 2)
            x = if(col == 0 then 30 else 390)
            y = 355 + row * 40
            sym = GLTf_builtinPluginFieldSym(key)
            fields = append1(fields list(
              hiCreateBooleanButton(?name sym ?buttonText label
                ?buttonLocation 'left ?value nil ?defValue nil)
              x:y 330:30))
            idx = idx + 1
          )
        )
      )
      fields
    )
  )
)

;; 回填内置插件勾选框：缺省未列出的一律 nil
procedure(GLTf_fillBuiltinPluginFields(config)
  let((configMap configEntry target))
    configMap = GLTf_builtinConfigMap(config)
    foreach(p GLTv_builtinPlugins
      when(listp(p)
        let((key sym)
          key = GLTi_assocGet('key p)
          sym = GLTf_builtinPluginFieldSym(key)
          configEntry = assoc(key configMap)
          target = if(configEntry then equal(cadr(configEntry) t) else nil)
          GLTf_fieldSet('tabPage_Basic_Config sym if(target then t else nil))
        )
      )
    )
  )
)

;; 采集内置插件勾选框；保留配置中未声明的未知 key
procedure(GLTf_collectBuiltinPluginSettings()
  let((existing result seen)
    existing = GLTf_builtinConfigMap(GLTv_config)
    foreach(p GLTv_builtinPlugins
      when(listp(p)
        let((key sym value)
          key = GLTi_assocGet('key p)
          sym = GLTf_builtinPluginFieldSym(key)
          value = GLTf_fieldRead('tabPage_Basic_Config sym)
          result = append1(result list(key if(value then t else nil)))
          seen = cons(key seen)
        )
      )
    )
    foreach(e existing
      unless(member(car(e) seen)
        result = append1(result e)
      )
    )
    result
  )
)

;; Defaults：所有内置插件勾选框置 nil（不改内存/磁盘，Submit 后生效）
procedure(GLTf_defaultsBuiltinPluginFields()
  when(listp(GLTv_builtinPlugins)
    foreach(p GLTv_builtinPlugins
      when(listp(p)
        GLTf_fieldSet('tabPage_Basic_Config
          GLTf_builtinPluginFieldSym(GLTi_assocGet('key p)) nil)
      )
    )
  )
)

;; 查看文件：存在则打开，否则告警；config 与 log 按钮共用此实现
procedure(GLTf_viewFileWithDialog(path label)
  let((existsResult)
    existsResult = GLTi_fileExists(path)
    if(car(existsResult) && caddr(existsResult) then
      GLTi_writeLog('DEBUG sprintf(nil "%s viewed: %s" label path))
      GLTf_openFileView(path)
    else
      if(car(existsResult) then
        GLTi_writeLog('WARN sprintf(nil "%s not found: %s" label path))
      else
        GLTi_writeLog('ERROR sprintf(nil "%s check failed: %s" label cadr(existsResult)))
      )
      GLTf_showWarningDialog("File Not Found" sprintf(nil "%s does not exist:\n%s" label path))
    )
  )
)

procedure(GLTf_configFileViewButtonCB(o_field g_scope)
  GLTf_viewFileWithDialog(GLTi_assocGet('configFilePath GLTv_bootstrap) "Config file")
)
procedure(GLTf_cacheDirFieldChangedCB(o_field g_scope t_latestTextValue g_sourceOfChange)
  GLTf_pathHintRefresh('tabPage_Basic_Config 'cacheDirHintLabel
    t_latestTextValue GLTf_cacheDirEffective() "Invalid path format")
  t
)
procedure(GLTf_logFileFieldChangedCB(o_field g_scope t_latestTextValue g_sourceOfChange)
  let((savedValue)
    savedValue = GLTf_logFilePathEffective()
    GLTf_pathHintRefresh('tabPage_Basic_Config 'logFileHintLabel
      t_latestTextValue savedValue "Invalid path format")
    t
  )
)
procedure(GLTf_logViewButtonCB(o_field g_scope)
  GLTf_viewFileWithDialog(GLTf_logFilePathEffective() "Log file")
)
procedure(GLTf_maxLogLinesFieldChangedCB(o_field g_scope t_latestTextValue g_sourceOfChange)
  let((value)
    value = if(stringp(t_latestTextValue) then t_latestTextValue else "")
    if(pcreMatchp("^(0|[1-9][0-9]*)$" value) then
      t
    else
      if(GLTi_strEqual(GLTi_strTrim(value) "") then
        GLTi_assocGet('maxLogLines GLTi_logConfigEffective(nil))
      else
        GLTi_writeLog('WARN sprintf(nil "Invalid maxLogLines input rejected: %s" value))
        nil
      )
    )
  )
)
