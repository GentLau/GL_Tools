;; ===================================================================
;; b_persistence.il — 主配置与轻量化数据注册表持久化
;;
;; 职责：具名主配置读写、S-expression 语法预检、GLT_registry.dat 读写
;; 依赖：u_string.il、u_list_assoc.il、u_path.il、b_file_io.il
;; 对外函数：
;;   GLTi_defaultConfig()                     — 默认主配置
;;   GLTi_loadConfig(configFilePath)          — 加载主配置
;;   GLTi_saveConfig(configFilePath, config)  — 保存主配置
;;   GLTi_configCachePath(configFilePath, cacheDir) — 解析共享缓存目录
;;   GLTi_dataRegistryPath(configFilePath)    — 推导 GLT_registry.dat 路径
;;   GLTi_dataRegistryValueValid(value)       — 可序列化值白名单校验
;;   GLTi_dataRegistryLoad(configFilePath)    — 读取数据注册表
;;   GLTi_dataRegistrySave(configFilePath, entries) — 保存数据注册表
;; ===================================================================

;; ---------- 默认配置 ----------

procedure(GLTi_defaultLogConfig()
  list(
    list('GLT_debug nil)
    list('logFilePath "./GLT.log")
    list('logToFile t)
    list('logToCIW t)
    list('maxLogLines 500)
  )
)

procedure(GLTi_defaultConfig()
  list(
    list('cacheDir "./cache/")
    list('cmdSavePath "./cmd/")
    list('logConfig GLTi_defaultLogConfig())
    list('skillSourceDirs nil)
    list('skillScripts nil)
    list('cmdPresets nil)
  )
)

;; ---------- 配置读取/写入辅助 ----------

;; 以默认 logConfig 为底，只覆盖已知日志子键
procedure(GLTi_mergeLogConfig(value)
  let((merged entry)
    merged = GLTi_defaultLogConfig()
    when(listp(value)
      foreach(entry value
        when(listp(entry) && length(entry) >= 2 &&
             member(car(entry) '(GLT_debug logFilePath logToFile logToCIW maxLogLines))
          merged = GLTi_assocSet(car(entry) cadr(entry) merged)
        )
      )
    )
    merged
  )
)

;; 取记录中指定键（缺失补 nil），丢弃未知字段
procedure(GLTi_configRecordProject(record keys)
  let((result)
    foreach(key keys
      result = append1(result list(key GLTi_assocGet(key record)))
    )
    result
  )
)

;; 投影列表中的每条记录
procedure(GLTi_configListProject(records keys)
  let((result)
    when(listp(records)
      foreach(entry records
        when(listp(entry)
          result = append1(result GLTi_configRecordProject(entry keys))
        )
      )
    )
    result
  )
)

;; 输入：filePath — S-expression 文件，label — 错误信息标签
;; 输出：(success info)
;; 功能：字符串/转义/注释感知的括号配对预检，覆盖缺失括号、多余括号与未闭合字符串
procedure(GLTi_persistencePrecheckSyntax(filePath label)
  prog((port readResult)
    port = nil
    readResult = errset(
      unwindProtect(
        prog((line idx len ch parenDepth inString escaped)
          port = infile(filePath)
          unless(port return(list(nil sprintf(nil "cannot open %s file" label))))
          parenDepth = 0
          inString = nil
          escaped = nil
          while(gets(line port)
            len = strlen(line)
            for(idx 1 len
              ch = substring(line idx 1)
              cond(
                (inString
                  cond(
                    (escaped escaped = nil)
                    ((ch == "\\") escaped = t)
                    ((ch == "\"") inString = nil)
                  )
                )
                ((ch == ";") idx = len + 1)
                ((ch == "\"") inString = t)
                ((ch == "(") parenDepth = parenDepth + 1)
                ((ch == ")")
                  parenDepth = parenDepth - 1
                  when(parenDepth < 0
                    return(list(nil sprintf(nil "%s syntax error" label)))
                  )
                )
              )
            )
          )
          if(inString then
            return(list(nil sprintf(nil "%s syntax error" label)))
          )
          return(if(parenDepth == 0 then list(t "")
            else list(nil sprintf(nil "%s syntax error" label))))
        )
        prog(() when(port close(port)))
      )
      nil
    )
    if(readResult then
      return(car(readResult))
    else
      return(list(nil sprintf(nil "%s syntax check failed" label)))
    )
  )
)

;; 输入：configFilePath — 配置文件路径
;; 输出：(success info config)
;;       文件不存在/为空返回 (t "" nil)；已有文件缺失 logConfig 或子键按默认值补齐
;; 功能：读取具名主配置（内存与磁盘同构）。未知顶层键/记录字段忽略。
procedure(GLTi_loadConfig(configFilePath)
  prog((existsResult syntaxResult port readResult config hadAny expr key val)
    existsResult = GLTi_fileExists(configFilePath)
    if(car(existsResult) then
      if(caddr(existsResult) then nil
        else return(list(t "" nil))
      )
    else
      return(list(nil cadr(existsResult) nil))
    )
    syntaxResult = GLTi_persistencePrecheckSyntax(configFilePath "config")
    unless(car(syntaxResult)
      return(list(nil cadr(syntaxResult) nil))
    )
    port = nil
    config = nil
    hadAny = nil
    readResult = errset(
      unwindProtect(
        prog(()
          port = infile(configFilePath)
          unless(port return(list(nil "cannot open config file" nil)))
          while(t
            expr = read(port)
            cond(
              (null(expr) return(t))
              (expr == t nil)  ; read 对注释行返回 t
              (t
                unless(listp(expr) && length(expr) == 2
                  return(list(nil "config syntax error" nil))
                )
                key = car(expr)
                val = cadr(expr)
                hadAny = t
                case(key
                  ('cacheDir
                    config = GLTi_assocSet('cacheDir val config)
                  )
                  ('cmdSavePath
                    config = GLTi_assocSet('cmdSavePath val config)
                  )
                  ('logConfig
                    config = GLTi_assocSet('logConfig GLTi_mergeLogConfig(val) config)
                  )
                  ('skillSourceDirs
                    config = GLTi_assocSet('skillSourceDirs
                      GLTi_configListProject(val '(path enabled)) config)
                  )
                  ('skillScripts
                    config = GLTi_assocSet('skillScripts
                      GLTi_configListProject(val '(enabled name path)) config)
                  )
                  ('cmdPresets
                    config = GLTi_assocSet('cmdPresets
                      GLTi_configListProject(val
                        '(name path type menuEnabled reminderEnabled executionCount lastModifiedTime))
                      config)
                  )
                )
              )
            )
          )
        )
        prog(() when(port close(port)))
      )
      nil
    )
    if(readResult then
      readResult = car(readResult)
      if(readResult == t then
        when(hadAny && !assoc('logConfig config)
          config = GLTi_assocSet('logConfig GLTi_defaultLogConfig() config)
        )
        return(list(t "" (if hadAny then config else nil)))
      else
        return(readResult)
      )
    else
      return(list(nil "config read failed" nil))
    )
  )
)

;; 输入：configFilePath — 配置文件路径，config — 具名主配置
;; 输出：(success info)
;; 功能：递归创建父目录并按固定顶层键顺序写出；记录仅写规范字段（过滤运行期/未知字段）
procedure(GLTi_saveConfig(configFilePath config)
  prog((dirPath dirResult port writeOk cacheDir cmdSavePath logConfig sources scripts presets)
    dirPath = GLTi_pathParent(configFilePath)
    when(!GLTi_strEqual(dirPath "") && !GLTi_strEqual(dirPath configFilePath)
      dirResult = GLTi_ensureDirectory(dirPath)
      if(car(dirResult) then nil
        else return(list(nil cadr(dirResult)))
      )
    )
    cacheDir = GLTi_assocGet('cacheDir config)
    cmdSavePath = GLTi_assocGet('cmdSavePath config)
    logConfig = GLTi_mergeLogConfig(GLTi_assocGet('logConfig config))
    sources = GLTi_configListProject(GLTi_assocGet('skillSourceDirs config) '(path enabled))
    scripts = GLTi_configListProject(GLTi_assocGet('skillScripts config) '(enabled name path))
    presets = GLTi_configListProject(GLTi_assocGet('cmdPresets config)
      '(name path type menuEnabled reminderEnabled executionCount lastModifiedTime))
    port = nil
    writeOk = errset(
      unwindProtect(
        prog(()
          port = outfile(configFilePath "w")
          if(port then nil else return(nil))
          fprintf(port "; GL_Tools config — auto-generated, do not edit\n\n")
          fprintf(port "(cacheDir %L)\n" cacheDir)
          fprintf(port "(cmdSavePath %L)\n" cmdSavePath)
          fprintf(port "(logConfig %L)\n" logConfig)
          fprintf(port "(skillSourceDirs %L)\n" sources)
          fprintf(port "(skillScripts %L)\n" scripts)
          fprintf(port "(cmdPresets %L)\n" presets)
          return(t)
        )
        prog(() when(port close(port)))
      )
      nil
    )
    if(writeOk then
      writeOk = car(writeOk)
      if(writeOk then return(list(t ""))
        else return(list(nil "cannot create config file"))
      )
    else
      return(list(nil "config write failed"))
    )
  )
)

;; 输入：configFilePath — 主配置文件路径，cacheDir — 生效配置中的缓存目录原串
;; 输出：绝对化且带尾随 / 的路径字符串；无法解析返回 nil
;; 功能：按配置文件目录解析 ./ 相对路径，不创建目录（由调用方按需创建）
procedure(GLTi_configCachePath(configFilePath cacheDir)
  let((dir path)
    cond(
      ((!stringp(cacheDir)) nil)
      (GLTi_strStartsWith(cacheDir "/") GLTi_pathEnsureTrailingSlash(cacheDir))
      (GLTi_strStartsWith(cacheDir "./")
        dir = GLTi_pathParent(configFilePath)
        when(GLTi_strEqual(dir "") && GLTi_strStartsWith(configFilePath "/")
          dir = "/"
        )
        path = GLTi_pathJoin(dir substring(cacheDir 3))
        GLTi_pathEnsureTrailingSlash(path)
      )
      (t nil)
    )
  )
)

;; ===================================================================
;; 轻量化数据注册表（GLT_registry.dat）
;; ===================================================================

;; 推导主配置同目录下的 GLT_registry.dat 路径
procedure(GLTi_dataRegistryPath(configFilePath)
  let((dir)
    dir = GLTi_pathParent(configFilePath)
    when(GLTi_strEqual(dir "") && GLTi_strStartsWith(configFilePath "/")
      dir = "/"
    )
    GLTi_pathJoin(dir "GLT_registry.dat")
  )
)

;; 可序列化值白名单：string/integer/float/symbol/nil 及递归纯 list
procedure(GLTi_dataRegistryValueValid(value)
  cond(
    (stringp(value) t)
    (numberp(value) t)
    (symbolp(value) t)
    (null(value) t)
    (listp(value)
      GLTi_dataRegistryValueValid(car(value)) &&
      GLTi_dataRegistryValueValid(cdr(value))
    )
    (t nil)
  )
)

;; 输入：configFilePath — 主配置文件路径
;; 输出：(success info entries)；不存在/为空返回 (t "" nil)
;; 功能：读取 GLT_registry.dat；损坏返回可读错误，不抛异常
procedure(GLTi_dataRegistryLoad(configFilePath)
  prog((registryPath existsResult syntaxResult port readResult entries expr key val)
    registryPath = GLTi_dataRegistryPath(configFilePath)
    existsResult = GLTi_fileExists(registryPath)
    unless(car(existsResult)
      return(list(nil cadr(existsResult) nil))
    )
    unless(caddr(existsResult)
      return(list(t "" nil))
    )
    syntaxResult = GLTi_persistencePrecheckSyntax(registryPath "data registry")
    unless(car(syntaxResult)
      return(list(nil cadr(syntaxResult) nil))
    )
    port = nil
    entries = nil
    readResult = errset(
      unwindProtect(
        prog(()
          port = infile(registryPath)
          unless(port return(list(nil "cannot open data registry file" nil)))
          while(t
            expr = read(port)
            cond(
              (null(expr) return(t))
              (expr == t nil)
              (t
                unless(listp(expr) && length(expr) == 2
                  return(list(nil "data registry syntax error: entry must be (key value)" nil))
                )
                key = car(expr)
                val = cadr(expr)
                unless(stringp(key) && strlen(GLTi_strTrim(key)) > 0
                  return(list(nil "data registry syntax error: key must be a non-empty string" nil))
                )
                unless(GLTi_dataRegistryValueValid(val)
                  return(list(nil "data registry contains unsupported value type" nil))
                )
                entries = GLTi_assocSet(key val entries)
              )
            )
          )
        )
        prog(() when(port close(port)))
      )
      nil
    )
    if(readResult then
      readResult = car(readResult)
      if(readResult == t then
        return(list(t "" entries))
      else
        return(readResult)
      )
    else
      return(list(nil "data registry read failed" nil))
    )
  )
)

;; 输入：configFilePath — 主配置文件路径，entries — list((key value), ...)
;; 输出：(success info)
;; 功能：校验后即时写出 GLT_registry.dat（递归创建父目录）
procedure(GLTi_dataRegistrySave(configFilePath entries)
  prog((registryPath dirPath dirResult port writeOk)
    unless(listp(entries)
      return(list(nil "data registry entries must be a list"))
    )
    foreach(entry entries
      unless(listp(entry) && length(entry) == 2 &&
             stringp(car(entry)) && strlen(GLTi_strTrim(car(entry))) > 0
        return(list(nil "data registry entry must be (key value) with a non-empty string key"))
      )
      unless(GLTi_dataRegistryValueValid(cadr(entry))
        return(list(nil "value is not serializable (unsupported type)"))
      )
    )
    registryPath = GLTi_dataRegistryPath(configFilePath)
    dirPath = GLTi_pathParent(registryPath)
    when(!GLTi_strEqual(dirPath "") && !GLTi_strEqual(dirPath registryPath)
      dirResult = GLTi_ensureDirectory(dirPath)
      if(car(dirResult) then nil
        else return(list(nil cadr(dirResult)))
      )
    )
    port = nil
    writeOk = errset(
      unwindProtect(
        prog(()
          port = outfile(registryPath "w")
          if(port then nil else return(nil))
          fprintf(port "; GL_Tools lightweight data registry — auto-generated, do not edit\n\n")
          foreach(entry entries
            fprintf(port "(%L %L)\n" car(entry) cadr(entry))
          )
          return(t)
        )
        prog(() when(port close(port)))
      )
      nil
    )
    if(writeOk then
      writeOk = car(writeOk)
      if(writeOk then return(list(t ""))
        else return(list(nil "cannot write data registry file"))
      )
    else
      return(list(nil "data registry write failed"))
    )
  )
)
