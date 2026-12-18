;; f_plugin_storage.il — 插件数据与缓存接口
;;
;; 职责：GLT_getCacheDir 与 GLT_reg* 公开 API，直接复用 b_persistence 通用 KV 引擎
;; 依赖：u_string.il、u_list_assoc.il、b_file_io.il、b_persistence.il

procedure(GLTf_configFilePath()
  let((configPath)
    configPath = nil
    when(boundp('GLTv_bootstrap) && GLTv_bootstrap
      configPath = GLTi_assocGet('configFilePath GLTv_bootstrap)
    )
    if(stringp(configPath) && strlen(configPath) > 0 then configPath else nil)
  )
)

procedure(GLTf_dataRegistryKeyValid(key)
  if(stringp(key) then
    strlen(GLTi_strTrim(key)) > 0
  else
    nil
  )
)

;; 读取注册表并校验 registry 专用键约束（非空字符串键）
procedure(GLTf_registryLoad(configPath)
  prog((loadResult)
    loadResult = GLTi_kvLoad(GLTi_dataRegistryPath(configPath) "data registry")
    when(car(loadResult)
      foreach(entry caddr(loadResult)
        unless(stringp(car(entry)) && strlen(GLTi_strTrim(car(entry))) > 0
          return(list(nil "data registry syntax error: key must be a non-empty string" nil))
        )
      )
    )
    return(loadResult)
  )
)

;; 获取已绝对化且带尾随 / 的插件共享缓存目录；不存在时自动递归创建
procedure(GLT_getCacheDir()
  prog((configPath cacheDir path dirResult makePath)
    configPath = GLTf_configFilePath()
    unless(configPath
      return(nil)
    )
    cacheDir = GLTi_pathNormalizeDir(GLTi_assocGet('cacheDir GLTv_config))
    unless(cacheDir cacheDir = "./cache/")
    path = simplifyFilename(cacheDir)
    unless(stringp(path) && strlen(path) > 0
      return(nil)
    )
    path = GLTi_pathEnsureTrailingSlash(path)
    makePath = if(GLTi_strEndsWith(path "/") then
      substring(path 1 strlen(path) - 1)
    else
      path)
    unless(GLTi_strEqual(makePath "")
      dirResult = GLTi_ensureDirectory(makePath)
      unless(car(dirResult)
        return(nil)
      )
    )
    return(path)
  )
)

;; 读取轻量化数据注册表；任何读取或文件错误均按 default 返回，不抛异常
procedure(GLT_regGet(key @optional default)
  prog((configPath loadResult entry)
    unless(GLTf_dataRegistryKeyValid(key)
      return(default)
    )
    configPath = GLTf_configFilePath()
    unless(configPath
      return(default)
    )
    loadResult = GLTf_registryLoad(configPath)
    unless(car(loadResult)
      GLTi_writeLog('WARN sprintf(nil "GLT_regGet failed: %s" cadr(loadResult)))
      return(default)
    )
    entry = assoc(key caddr(loadResult))
    return(if(entry then cadr(entry) else default))
  )
)

;; 校验 key/value 与保留前缀后更新内存条目并即时原子落盘
procedure(GLT_regSet(key value)
  prog((configPath loadResult entries saveResult)
    unless(GLTf_dataRegistryKeyValid(key)
      return(list(nil "key must be a non-empty string"))
    )
    when(GLTi_strStartsWith(key "GLT/")
      return(list(nil "key prefix 'GLT/' is reserved for framework internals"))
    )
    unless(GLTi_kvValueValid(value)
      return(list(nil "value is not serializable (unsupported type)"))
    )
    configPath = GLTf_configFilePath()
    unless(configPath
      return(list(nil "GL_Tools not initialized"))
    )
    loadResult = GLTf_registryLoad(configPath)
    unless(car(loadResult)
      return(list(nil cadr(loadResult)))
    )
    entries = GLTi_assocSet(key value caddr(loadResult))
    saveResult = GLTi_kvSave(GLTi_dataRegistryPath(configPath) entries "data registry"
      "; GL_Tools lightweight data registry — auto-generated, do not edit\n\n")
    if(car(saveResult) then
      return(list(t ""))
    else
      return(list(nil cadr(saveResult)))
    )
  )
)

;; 删除指定键并即时落盘；目标键不存在时幂等成功
procedure(GLT_regRemove(key)
  prog((configPath loadResult entries found newEntries saveResult)
    unless(GLTf_dataRegistryKeyValid(key)
      return(list(nil "key must be a non-empty string"))
    )
    when(GLTi_strStartsWith(key "GLT/")
      return(list(nil "key prefix 'GLT/' is reserved for framework internals"))
    )
    configPath = GLTf_configFilePath()
    unless(configPath
      return(list(nil "GL_Tools not initialized"))
    )
    loadResult = GLTf_registryLoad(configPath)
    unless(car(loadResult)
      return(list(nil cadr(loadResult)))
    )
    entries = caddr(loadResult)
    found = assoc(key entries)
    if(found then
      newEntries = nil
      foreach(entry entries
        unless(GLTi_strEqual(car(entry) key)
          newEntries = append1(newEntries entry)
        )
      )
      saveResult = GLTi_kvSave(GLTi_dataRegistryPath(configPath) newEntries "data registry"
        "; GL_Tools lightweight data registry — auto-generated, do not edit\n\n")
      if(car(saveResult) then
        return(list(t ""))
      else
        return(list(nil cadr(saveResult)))
      )
    else
      return(list(t ""))
    )
  )
)

;; 列出全部键名（可按前缀过滤）
procedure(GLT_regKeys(@optional prefix)
  prog((configPath loadResult keys key)
    configPath = GLTf_configFilePath()
    unless(configPath
      return(nil)
    )
    loadResult = GLTf_registryLoad(configPath)
    unless(car(loadResult)
      GLTi_writeLog('WARN sprintf(nil "GLT_regKeys failed: %s" cadr(loadResult)))
      return(nil)
    )
    keys = nil
    foreach(entry caddr(loadResult)
      key = car(entry)
      when(!stringp(prefix) || strlen(prefix) == 0 || GLTi_strStartsWith(key prefix)
        keys = append1(keys key)
      )
    )
    return(keys)
  )
)
