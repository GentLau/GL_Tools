;; b_cmd.il — CMD 规则与执行
;;
;; 职责：三模式 Add 规则、冲突判定、preset 构造、文件/表达式执行
;; 依赖：u_string.il、u_path.il、u_list_assoc.il、b_file_io.il、b_log.il
;; preset 记录：((name s) (path s) (type file|cmd) (menuEnabled bool)
;;               (reminderEnabled bool) (executionCount int) (lastModifiedTime s|nil))

;; ---------- CMD 支撑 ----------
procedure(GLTi_buildAutoName(path)
  let((basename stem result ch i len hasValidChar)
    basename = GLTi_pathBasename(path)
    stem = GLTi_pathStripExt(basename)
    len = strlen(stem)
    result = ""
    hasValidChar = nil
    for(i 1 len
      ch = substring(stem i 1)
      if(GLTi_strIsValidName(ch) then
        result = strcat(result ch)
        hasValidChar = t
      else
        result = strcat(result "_")
      )
    )
    if(GLTi_strEqual(result "") || !hasValidChar then "untitled" else result)
  )
)
procedure(GLTi_buildCmdPreset(name path type reminderEnabled lastModifiedTime)
  list(
    list('name name)
    list('path path)
    list('type type)
    list('menuEnabled t)
    list('reminderEnabled reminderEnabled)
    list('executionCount 0)
    list('lastModifiedTime lastModifiedTime)
  )
)
procedure(GLTi_detectCmdConflict(existingPresets name path)
  let((nameHit pathHit)
    nameHit = nil
    pathHit = nil
    foreach(preset existingPresets
      when(GLTi_strEqual(name GLTi_assocGet('name preset)) nameHit = t)
      when(GLTi_pathSame(path GLTi_assocGet('path preset)) pathHit = t)
    )
    cond(
      (nameHit && pathHit 'bothConflict)
      (nameHit 'nameConflict)
      (pathHit 'pathConflict)
      (t nil)
    )
  )
)
procedure(GLTi_presetReplace(presets field value newEntry)
  let((result)
    foreach(p presets
      result = cons(if(if(field == 'path then
                        GLTi_pathSame(GLTi_assocGet(field p) value)
                      else
                        GLTi_strEqual(GLTi_assocGet(field p) value))
                    then newEntry else p) result)
    )
    reverse(result)
  )
)

;; 冲突命中时沿用旧 preset 的 menuEnabled；无冲突默认 t
procedure(GLTi_presetMenuEnabled(presets name path)
  let((found menu)
    found = nil
    menu = t
    foreach(p presets
      when(!found && (GLTi_strEqual(GLTi_assocGet('name p) name) ||
                      GLTi_pathSame(GLTi_assocGet('path p) path))
        found = t
        menu = GLTi_assocGet('menuEnabled p)
      )
    )
    menu
  )
)
procedure(GLTi_cmdInfo(opts hint popupMessage popupType)
  list(list('opts opts) list('hint hint) list('popupMessage popupMessage) list('popupType popupType))
)
procedure(GLTi_cmdSavePathDefault()
  "./cmd/"
)

;; ---------- 三模式 Add ----------
procedure(GLTi_addSingleFileCmd(existingPresets cmdInput opts)
  prog((name content reminderEnabled validateFileExistence action filePath autoName
        conflictKind mtime preset existsResult popupType msg hint mtimeResult menu)
    name = GLTi_assocGet('name cmdInput)
    content = GLTi_assocGet('content cmdInput)
    reminderEnabled = GLTi_assocGet('reminderEnabled cmdInput)
    validateFileExistence = GLTi_assocGet('validateFileExistence opts)
    action = GLTi_assocGet('action opts)
    filePath = GLTi_strTrim(content)
    when(validateFileExistence
      existsResult = GLTi_fileExists(filePath)
      unless(car(existsResult) && caddr(existsResult)
        return(list(nil
          GLTi_cmdInfo(opts "File does not exist" "File does not exist. Continue adding?" 'yes)
          nil))
      )
    )
    autoName = if(GLTi_strEqual(name "") then GLTi_buildAutoName(filePath) else name)
    conflictKind = GLTi_detectCmdConflict(existingPresets autoName filePath)
    when(conflictKind == 'bothConflict
      return(list(nil GLTi_cmdInfo(opts sprintf(nil "CMD %s already exists" autoName) "" nil) nil))
    )
    when(conflictKind == 'pathConflict && action == 'rename
      autoName = GLTi_addSingleFileCmd_generateUniqueName(existingPresets autoName filePath)
    )
    when(conflictKind && !action
      cond(
        ((conflictKind == 'nameConflict)
          popupType = 'overwrite
          msg = "Name already exists. Overwrite existing CMD?"
          hint = "Name already exists"
        )
        ((conflictKind == 'pathConflict)
          popupType = 'rename
          msg = "File path already exists. Rename this CMD?"
          hint = "Path already exists"
        )
        (t
          popupType = nil
          msg = ""
          hint = sprintf(nil "CMD %s already exists" autoName)
        )
      )
      return(list(nil GLTi_cmdInfo(opts hint msg popupType) nil))
    )
    menu = GLTi_presetMenuEnabled(existingPresets autoName filePath)
    mtimeResult = GLTi_getFileModifiedTime(filePath)
    mtime = if(car(mtimeResult) then caddr(mtimeResult) else "")
    preset = GLTi_buildCmdPreset(autoName filePath 'file reminderEnabled mtime)
    preset = GLTi_assocSet('menuEnabled menu preset)
    cond(
      ((!conflictKind)
        return(list(t
          GLTi_cmdInfo(opts
            if(GLTi_strEqual(name "") then
              sprintf(nil "CMD added successfully, auto-named as %s" autoName)
            else
              sprintf(nil "CMD %s added successfully" autoName)
            ) "" nil)
          append1(existingPresets preset)))
      )
      ((conflictKind == 'nameConflict && action == 'overwrite)
        return(list(t
          GLTi_cmdInfo(opts sprintf(nil "CMD %s updated successfully" autoName) "" nil)
          GLTi_presetReplace(existingPresets 'name autoName preset)))
      )
      ((conflictKind == 'pathConflict && action == 'rename)
        return(list(t
          GLTi_cmdInfo(opts sprintf(nil "CMD renamed to %s successfully" autoName) "" nil)
          GLTi_presetReplace(existingPresets 'path filePath preset)))
      )
      (t
        return(list(nil
          GLTi_cmdInfo(opts sprintf(nil "CMD %s conflict unresolved" autoName) "" nil)
          nil))
      )
    )
  )
)
procedure(GLTi_addSingleFileCmd_generateUniqueName(presets baseName path)
  let((candidate counter hasNameConflict)
    candidate = baseName
    counter = 1
    hasNameConflict = t
    while(hasNameConflict
      hasNameConflict = nil
      foreach(p presets
        when(GLTi_strEqual(GLTi_assocGet('name p) candidate)
          hasNameConflict = t
        )
      )
      when(hasNameConflict
        candidate = sprintf(nil "%s_%d" baseName counter)
        counter = counter + 1
      )
    )
    candidate
  )
)
procedure(GLTi_addMultiFileCmd(existingPresets cmdInput opts)
  prog((reminderEnabled validateFileExistence action lines workingPresets
        fileNotFound nameConflict pathConflict succeededCount i len filePath
        existsResult autoName conflictKind mtime preset)
    reminderEnabled = GLTi_assocGet('reminderEnabled cmdInput)
    validateFileExistence = GLTi_assocGet('validateFileExistence opts)
    action = GLTi_assocGet('action opts)
    lines = GLTi_strSplitLines(GLTi_assocGet('content cmdInput))
    workingPresets = existingPresets
    fileNotFound = nil
    nameConflict = nil
    pathConflict = nil
    succeededCount = 0
    len = length(lines)
    for(i 0 len - 1
      filePath = nth(i lines)
      let((canProcess)
        canProcess = t
        when(validateFileExistence
          existsResult = GLTi_fileExists(filePath)
          unless(car(existsResult) && caddr(existsResult)
            canProcess = nil
            fileNotFound = cons(filePath fileNotFound)
          )
        )
        when(canProcess
          autoName = GLTi_buildAutoName(filePath)
          conflictKind = GLTi_detectCmdConflict(workingPresets autoName filePath)
          if(conflictKind then
            cond(
              ((conflictKind == 'nameConflict)
                nameConflict = cons(filePath nameConflict))
              ((conflictKind == 'pathConflict || conflictKind == 'bothConflict)
                pathConflict = cons(filePath pathConflict))
            )
          else
            mtime = ""
            let((mtimeResult)
              mtimeResult = GLTi_getFileModifiedTime(filePath)
              when(car(mtimeResult) mtime = caddr(mtimeResult))
            )
            preset = GLTi_buildCmdPreset(autoName filePath 'file reminderEnabled mtime)
            workingPresets = append1(workingPresets preset)
            succeededCount = succeededCount + 1
          )
        )
      )
    )
    fileNotFound = reverse(fileNotFound)
    nameConflict = reverse(nameConflict)
    pathConflict = reverse(pathConflict)
    if(succeededCount > 0 then
      return(list(t
        GLTi_addMultiFileCmd_buildInfo(succeededCount fileNotFound nameConflict pathConflict)
        workingPresets))
    else
      return(list(nil
        GLTi_addMultiFileCmd_buildInfo(0 fileNotFound nameConflict pathConflict)
        nil))
    )
  )
)
procedure(GLTi_addCommandCmd(cmdSavePath existingPresets cmdInput opts)
  prog((name content reminderEnabled action conflictKind filePath writeResult
        mtime preset mtimeResult menu)
    name = GLTi_assocGet('name cmdInput)
    content = GLTi_assocGet('content cmdInput)
    reminderEnabled = GLTi_assocGet('reminderEnabled cmdInput)
    action = GLTi_assocGet('action opts)
    unless(stringp(cmdSavePath) && GLTi_pathNormalizeDir(cmdSavePath)
      return(list(nil
        GLTi_cmdInfo(opts "Invalid IL Save Path"
          "IL Save Path is not a valid directory path." nil)
        nil))
    )
    cmdSavePath = GLTi_pathNormalizeDir(cmdSavePath)
    filePath = GLTi_pathJoin(cmdSavePath strcat(name ".il"))
    conflictKind = GLTi_detectCmdConflict(existingPresets name filePath)
    when(conflictKind && !action
      return(list(nil
        GLTi_cmdInfo(opts "Name already exists" "Name already exists. Overwrite existing CMD?" 'overwrite)
        nil))
    )
    writeResult = GLTi_writeCmdFile(filePath content)
    unless(car(writeResult)
      return(list(nil
        GLTi_cmdInfo(opts cadr(writeResult)
          sprintf(nil "Write failed: %s. Retry?" cadr(writeResult)) 'yes)
        nil))
    )
    menu = GLTi_presetMenuEnabled(existingPresets name filePath)
    mtimeResult = GLTi_getFileModifiedTime(filePath)
    mtime = if(car(mtimeResult) then caddr(mtimeResult) else "")
    preset = GLTi_buildCmdPreset(name filePath 'cmd reminderEnabled mtime)
    preset = GLTi_assocSet('menuEnabled menu preset)
    cond(
      ((!conflictKind)
        return(list(t
          GLTi_cmdInfo(opts sprintf(nil "CMD %s added successfully" name) "" nil)
          append1(existingPresets preset)))
      )
      (((conflictKind == 'nameConflict || conflictKind == 'bothConflict) && action == 'overwrite)
        return(list(t
          GLTi_cmdInfo(opts sprintf(nil "CMD %s updated successfully" name) "" nil)
          GLTi_presetReplace(existingPresets 'name name preset)))
      )
      ((conflictKind == 'pathConflict && action == 'overwrite)
        return(list(t
          GLTi_cmdInfo(opts sprintf(nil "CMD %s updated successfully" name) "" nil)
          GLTi_presetReplace(existingPresets 'path filePath preset)))
      )
      (t
        return(list(nil
          GLTi_cmdInfo(opts sprintf(nil "CMD %s conflict unresolved" name) "" nil)
          nil))
      )
    )
  )
)

;; ---------- 执行 ----------
procedure(GLTi_executeFile(content)
  let((lines i len filePath loadResult errInfo successCount failCount results)
    lines = GLTi_strSplitLines(content)
    successCount = 0
    failCount = 0
    results = nil
    len = length(lines)
    for(i 0 len - 1
      filePath = GLTi_strTrim(nth(i lines))
      when(stringp(filePath) && strlen(filePath) > 0
        filePath = simplifyFilename(filePath)
      )
      loadResult = errset(load(filePath) nil)
      errInfo = errset.errset
      if(loadResult then
        GLTi_writeLog('DEBUG sprintf(nil "Executed: %s" filePath))
        successCount = successCount + 1
        results = append1(results list(filePath t t))
      else
        GLTi_writeLog('DEBUG sprintf(nil "Execute failed: %s" filePath))
        failCount = failCount + 1
        results = append1(results list(filePath nil car(nth(4 errInfo))))
      )
    )
    list(if(successCount > 0 then t else nil)
      if(failCount > 0 then
        sprintf(nil "%d succeeded, %d failed, check CIW for details" successCount failCount)
      else
        sprintf(nil "%d succeeded, %d failed" successCount failCount))
      results)
  )
)
procedure(GLTi_executeExpr(content)
  let((result)
    result = errset(evalstring(content) nil)
    if(result then
      list(t "Execution completed, check CIW for result" car(result))
    else
      list(nil "Execution failed, check CIW for details" car(nth(4 errset.errset)))
    )
  )
)

;; 多行模式 info：四段式 hint + 剩余分类
procedure(GLTi_addMultiFileCmd_buildInfo(succeededCount fileNotFound nameConflict pathConflict)
  let((hint popupMessage popupType k1 k2 k3)
    k1 = length(fileNotFound)
    k2 = length(nameConflict)
    k3 = length(pathConflict)
    hint = sprintf(nil "%d succeeded" succeededCount)
    when(k1 > 0 hint = strcat(hint sprintf(nil ", %d file not found" k1)))
    when(k2 > 0 hint = strcat(hint sprintf(nil ", %d name occupied" k2)))
    when(k3 > 0 hint = strcat(hint sprintf(nil ", %d already exist" k3)))
    if(k1 > 0 then
      popupType = 'yes
      popupMessage = sprintf(nil "%d succeeded, but some files do not exist. Continue adding?" succeededCount)
    else
      if(k2 > 0 || k3 > 0 then
        popupType = 'info
        popupMessage = strcat(hint ".")
      else
        popupType = nil
        popupMessage = ""
      )
    )
    list(list('opts list(list('validateFileExistence t) list('action nil)))
         list('hint hint)
         list('popupMessage popupMessage)
         list('popupType popupType)
         list('remaining
           list(list('fileNotFound fileNotFound)
                list('nameConflict nameConflict)
                list('pathConflict pathConflict))))
  )
)
