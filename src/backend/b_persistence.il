;; ===================================================================
;; b_persistence.il — 配置持久化模块
;;
;; 职责：配置加载、配置写盘、磁盘格式与内存格式转换
;; 依赖：u_string.il（GLTi_strEqual）
;;       u_list_assoc.il（GLTi_assocGet）
;;       u_persistence_codec.il（GLTi_decodeSkillScriptDiskEntry, GLTi_encodeSkillScriptDiskEntry）
;;       b_file_io.il（GLTi_fileExists）
;; 对外函数：
;;   GLTi_loadConfig(configFilePath)        — 从磁盘加载配置
;;   GLTi_saveConfig(configFilePath, config) — 将配置写回磁盘
;; ===================================================================

;; 输入：configFilePath — 配置文件路径
;; 输出：(success info config) — 成功 (t "" config)（文件不存在时 config=nil 视为成功），
;;       失败 (nil "<reason>" nil)
;; 功能：用 read 逐 S 表达式解析配置，通用读取所有顶层 (key value) 字段。
;;       skillScripts 磁盘三元 → 内存四元自动补齐 status="unloaded"
procedure(GLTi_loadConfig(configFilePath)
  prog((existsResult syntaxCheck port readResult)
    ; 文件不存在视为成功（通过已封装的 GLTi_fileExists）
    existsResult = GLTi_fileExists(configFilePath)
    if(car(existsResult) then
      if(caddr(existsResult) then nil
        else return(list(t "" nil)))
    else
      return(list(nil cadr(existsResult) nil))
    )
    syntaxCheck = GLTi_loadConfig_precheckSyntax(configFilePath)
    if(car(syntaxCheck) then nil
      else return(list(nil cadr(syntaxCheck) nil))
    )
    port = nil
    readResult = errset(
      unwindProtect(
        prog((config key val decodedList entry expr)
          port = infile(configFilePath)
          if(port then nil else return(list(nil "cannot open config file" nil)))
          config = nil
          while(t
            expr = read(port)
            if(expr then nil
              else return(list(t "" reverse(config))))
            when(listp(expr) && length(expr) >= 2
              key = car(expr)
              val = cadr(expr)
              cond(
                ; skillScripts：磁盘三元 → 内存四元
                ((key == 'skillScripts)
                  decodedList = nil
                  foreach(entry val
                    when(listp(entry) && length(entry) >= 3
                      decodedList = cons(GLTi_decodeSkillScriptDiskEntry(entry) decodedList))
                  )
                  config = cons(list('skillScripts reverse(decodedList)) config)
                )
                ; 其余字段：原样存储
                (t
                  config = cons(list(key val) config)
                )
              )           ; close cond
            )             ; close when
          )               ; close while
        )
        prog(() when(port close(port)))
      )
      nil)
    if(readResult then
      readResult = car(readResult)
      return(readResult)
    else
      return(list(nil "config read failed" nil))
    )
  )
)

procedure(GLTi_loadConfig_precheckSyntax(configFilePath)
  prog((readResult port)
    port = nil
    readResult = errset(
      unwindProtect(
        prog((line idx len ch parenDepth)
          port = infile(configFilePath)
          unless(port return(list(nil "cannot open config file")))
          parenDepth = 0
          while(gets(line port)
            len = strlen(line)
            for(idx 1 len
              ch = substring(line idx 1)
              when(GLTi_strEqual(ch "(")
                parenDepth = parenDepth + 1)
              when(GLTi_strEqual(ch ")")
                parenDepth = parenDepth - 1
                when(parenDepth < 0
                  return(list(nil "config syntax error"))))
            )
          )
          return(if(parenDepth == 0 then list(t "")
            else list(nil "config syntax error")))
        )
        prog(() when(port close(port)))
      )
      nil)

    if(readResult then
      readResult = car(readResult)
      return(readResult)
    else
      return(list(nil "config syntax check failed")))
  )
)

;; 输入：configFilePath — 配置文件路径，config — 配置对象 list((key value), ...)
;; 输出：(success info) — 成功 (t "")，失败 (nil "<reason>")
;; 功能：确保目录存在 → 按 S 表达式格式写配置（自定义 writer：注释分组 + 键值对齐）。
;;       skillScripts 内存四元 → 磁盘三元自动剥离 status。
;;       值用 print 转义（空格、双引号、多行等自动处理）
procedure(GLTi_saveConfig(configFilePath config)
  prog((port dirPath dirResult writeOk)
    ; 确保父目录存在
    dirPath = pcreReplace(pcreCompile("/[^/]+$") configFilePath "" 0)
    when(!GLTi_strEqual(dirPath configFilePath) && !GLTi_strEqual(dirPath "")
      dirResult = GLTi_saveConfig_ensureDir(dirPath)
      if(car(dirResult) then nil
        else return(list(nil cadr(dirResult)))
      )
    )
    port = nil
    writeOk = errset(
      unwindProtect(
        prog(()
          port = outfile(configFilePath "w")
          if(port then nil else return(nil))
          fprintf(port "; GL_Tools config — auto-generated, do not edit\n\n")
          GLTi_saveConfig_writeSection(port "Paths" config '(cacheDir cmdSavePath))
          GLTi_saveConfig_writeSection(port "Log" config '(logConfig))
          GLTi_saveConfig_writeSection(port "CMD Presets" config '(cmdPresets))
          GLTi_saveConfig_writeSection(port "Skill Sources" config '(skillSourceDirs))
          GLTi_saveConfig_writeSection(port "Skill Scripts" config '(skillScripts))
          return(t)
        )
        prog(() when(port close(port)))
      )
      nil
    )
    if(writeOk then
      writeOk = car(writeOk)
      if(writeOk then return(list(t ""))
        else return(list(nil "cannot create config file")))
    else
      return(list(nil "config write failed")))
  )
)

;; 内部：确保目录存在（递归）
;; 输出：(success info) — 成功 (t "")，失败 (nil "<reason>")
;; 功能：从上到下逐级创建不存在的父目录。已存在视为成功
procedure(GLTi_saveConfig_ensureDir(dirPath)
  prog((parent ok dirResult createResult)
    dirResult = errset(isDir(dirPath) nil)
    if(dirResult then
      dirResult = car(dirResult)
      if(dirResult then return(list(t "")) else nil)
    else
      return(list(nil "isDir signal"))
    )
    parent = pcreReplace(pcreCompile("/[^/]+$") dirPath "" 0)
    when(!GLTi_strEqual(parent dirPath) && !GLTi_strEqual(parent "")
      createResult = GLTi_saveConfig_ensureDir(parent)
      if(car(createResult) then nil
        else return(list(nil cadr(createResult)))
      )
    )
    ok = errset(createDir(dirPath) nil)
    if(ok then
      ok = car(ok)
      if(ok then return(list(t ""))
        else return(list(nil "cannot create directory")))
    else
      return(list(nil "createDir signal")))
  )
)

;; 内部：写出一个配置分组
;; 输入：port, sectionName, config, keys
;; 功能：写出分节注释 → 依次写出对应 key 的 (key value) 对
procedure(GLTi_saveConfig_writeSection(port sectionName config keys)
  let((val)
    fprintf(port ";; ── %s ──\n" sectionName)
    foreach(key keys
      val = GLTi_assocGet(key config)
      when(val
        cond(
            ; skillScripts：内存四元 → 磁盘三元
            ((key == 'skillScripts)
              let((encodedList script)
                encodedList = nil
                foreach(script val
                  when(listp(script) && length(script) >= 4
                    encodedList = cons(GLTi_encodeSkillScriptDiskEntry(script) encodedList)
                  )
                )
                GLTi_saveConfig_writeKeyValue(port key reverse(encodedList))
              )
            )
            (t
              GLTi_saveConfig_writeKeyValue(port key val)
            )
          )
      )
    )
    fprintf(port "\n")
  )
)

;; 内部：写出单个 (key value) 对，键宽12字符左对齐，值用 print 格式
procedure(GLTi_saveConfig_writeKeyValue(port key val)
  if(stringp(key) then
    fprintf(port "(%s" key)
    fprintf(port " %L)\n" val)
  else
    fprintf(port "(%-12s" sprintf(nil "%s" key))
    fprintf(port " %L)\n" val)
  )
)

