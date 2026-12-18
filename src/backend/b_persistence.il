;; b_persistence.il — 通用 S-expression KV 持久化引擎
;;
;; 职责：为任意 (key value) 配置文件提供统一的读取、类型校验、序列化与原子落盘；
;;       不绑定业务键，未知键原样保留。主配置与 GLT_registry.dat 共用本引擎但物理分文件。
;; 依赖：u_string.il、u_list_assoc.il、u_path.il、b_file_io.il

;; 输入：filePath — S-expression 文件，label — 错误信息标签
;; 输出：(success info)
;; 功能：字符串/转义/注释感知的括号配对预检
procedure(GLTi_kvPrecheckSyntax(filePath label)
  prog((port readResult)
    when(stringp(filePath) && strlen(GLTi_strTrim(filePath)) > 0
      filePath = simplifyFilename(filePath)
    )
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

;; 可序列化值白名单：string/integer/float/bool/symbol 及递归纯 list
procedure(GLTi_kvValueValid(value)
  cond(
    (stringp(value) t)
    (numberp(value) t)
    (symbolp(value) t)
    (null(value) t)
    (listp(value)
      GLTi_kvValueValid(car(value)) &&
      GLTi_kvValueValid(cdr(value))
    )
    (t nil)
  )
)

;; 顶层 key：symbol 或非空字符串
procedure(GLTi_kvKeyValid(key)
  cond(
    (stringp(key) strlen(GLTi_strTrim(key)) > 0)
    (symbolp(key) t)
    (t nil)
  )
)

;; 输入：filePath — KV 文件路径，label — 错误信息标签
;; 输出：(success info entries)；不存在/为空返回 (t "" nil)
;; 功能：读取顶层 (key value) 表，保留全部键值与顺序；语法/结构错误返回可读原因
procedure(GLTi_kvLoad(filePath label)
  prog((existsResult syntaxResult port readResult entries expr key val)
    when(stringp(filePath) && strlen(GLTi_strTrim(filePath)) > 0
      filePath = simplifyFilename(filePath)
    )
    existsResult = GLTi_fileExists(filePath)
    unless(car(existsResult)
      return(list(nil cadr(existsResult) nil))
    )
    unless(caddr(existsResult)
      return(list(t "" nil))
    )
    syntaxResult = GLTi_kvPrecheckSyntax(filePath label)
    unless(car(syntaxResult)
      return(list(nil cadr(syntaxResult) nil))
    )
    port = nil
    entries = nil
    readResult = errset(
      unwindProtect(
        prog(()
          port = infile(filePath)
          unless(port return(list(nil sprintf(nil "cannot open %s file" label) nil)))
          while(t
            expr = read(port)
            cond(
              (null(expr) return(t))
              (expr == t nil)
              (t
                unless(listp(expr) && length(expr) == 2
                  return(list(nil sprintf(nil "%s syntax error: entry must be (key value)" label) nil))
                )
                key = car(expr)
                val = cadr(expr)
                unless(GLTi_kvKeyValid(key)
                  return(list(nil sprintf(nil "%s syntax error: invalid key" label) nil))
                )
                unless(GLTi_kvValueValid(val)
                  return(list(nil sprintf(nil "%s syntax error: unsupported value type" label) nil))
                )
                entries = append1(entries list(key val))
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
      return(list(nil sprintf(nil "%s read failed" label) nil))
    )
  )
)

;; 输入：filePath — KV 文件路径，entries — list((key value), ...)，label — 错误标签
;;       header — 可选文件头注释
;; 输出：(success info)
;; 功能：校验可序列化类型后写临时文件并 rename 原子替换目标文件
procedure(GLTi_kvSave(filePath entries label @optional header)
  prog((dirPath dirResult tempPath writeOk renameOk port)
    when(stringp(filePath) && strlen(GLTi_strTrim(filePath)) > 0
      filePath = simplifyFilename(filePath)
    )
    unless(listp(entries)
      return(list(nil sprintf(nil "%s entries must be a list" label)))
    )
    foreach(entry entries
      unless(listp(entry) && length(entry) == 2
        return(list(nil sprintf(nil "%s entry must be (key value)" label)))
      )
      unless(GLTi_kvKeyValid(car(entry))
        return(list(nil sprintf(nil "%s entry key is invalid" label)))
      )
      unless(GLTi_kvValueValid(cadr(entry))
        return(list(nil "value is not serializable (unsupported type)"))
      )
    )
    dirPath = GLTi_pathParent(filePath)
    when(!GLTi_strEqual(dirPath "") && !GLTi_strEqual(dirPath filePath)
      dirResult = GLTi_ensureDirectory(dirPath)
      if(car(dirResult) then nil
        else return(list(nil cadr(dirResult)))
      )
    )
    tempPath = strcat(filePath ".tmp")
    errset(deleteFile(tempPath) nil)
    port = nil
    writeOk = errset(
      unwindProtect(
        prog(()
          port = outfile(tempPath "w")
          if(port then nil else return(nil))
          if(header then fprintf(port "%s" header))
          foreach(entry entries
            fprintf(port "(%L %L)\n" car(entry) cadr(entry))
          )
          return(t)
        )
        prog(() when(port close(port)))
      )
      nil
    )
    if(writeOk && car(writeOk) then
      renameOk = errset(renameFile(tempPath filePath) nil)
      if(renameOk && car(renameOk) then
        return(list(t ""))
      else
        errset(deleteFile(tempPath) nil)
        return(list(nil sprintf(nil "cannot replace %s file" label)))
      )
    else
      errset(deleteFile(tempPath) nil)
      return(list(nil sprintf(nil "cannot create %s file" label)))
    )
  )
)

;; 主配置读写：与通用 KV 引擎同构，持久化层不做业务键白名单/默认值
procedure(GLTi_loadConfig(configFilePath)
  GLTi_kvLoad(configFilePath "config")
)

;; cmdPresets 只落盘静态配置键；executionCount / lastModifiedTime 属于运行期状态
procedure(GLTi_configForSave(config)
  let((presets cleaned)
    when(config && listp(config) && assoc('cmdPresets config)
      presets = GLTi_assocGet('cmdPresets config)
      when(listp(presets)
        foreach(p presets
          when(listp(p)
            let((staticPreset)
              foreach(entry p
                when(listp(entry) && length(entry) == 2 &&
                     member(car(entry) '(name path type menuEnabled reminderEnabled))
                  staticPreset = append1(staticPreset entry)
                )
              )
              when(staticPreset
                cleaned = append1(cleaned staticPreset)
              )
            )
          )
        )
        config = GLTi_assocSet('cmdPresets cleaned config)
      )
    )
    config
  )
)

procedure(GLTi_saveConfig(configFilePath config)
  GLTi_kvSave(configFilePath GLTi_configForSave(config) "config"
    "; GL_Tools config — auto-generated, do not edit\n\n")
)

;; 推导主配置同目录下的 GLT_registry.dat 路径
procedure(GLTi_dataRegistryPath(configFilePath)
  let((dir)
    dir = GLTi_pathParent(configFilePath)
    when(GLTi_strEqual(dir configFilePath) dir = "")
    when(GLTi_strEqual(dir "") && GLTi_strStartsWith(configFilePath "/")
      dir = "/"
    )
    if(GLTi_strEqual(dir "") then
      "GLT_registry.dat"
    else
      GLTi_pathJoin(dir "GLT_registry.dat")
    )
  )
)
