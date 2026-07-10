;; ===================================================================
;; b_cmd.il — CMD 业务规则与执行模块
;;
;; 职责：三种 Add 规则处理、CMD 文件生成、冲突判定、remaining 分类、执行
;; 依赖：u_string.il（GLTi_strEqual），u_path.il（GLTi_pathToAbsolute）
;;       u_path.il（GLTi_pathBasename）
;;       u_list_assoc.il（GLTi_assocGet）
;;       u_cmd_support.il（GLTi_buildAutoName, GLTi_detectCmdConflict, GLTi_buildCmdPreset）
;;       b_file_io.il（GLTi_fileExists, GLTi_getFileModifiedTime, GLTi_writeCmdFile）
;; 对外函数：
;;   GLTi_addSingleFileCmd(existingPresets, cmdInput, opts)  — 单行文件 Add
;;   GLTi_addMultiFileCmd(existingPresets, cmdInput, opts)   — 多行文件 Add
;;   GLTi_addCommandCmd(cmdSavePath, existingPresets, cmdInput, opts) — 命令 Add
;;   GLTi_executeFile(content)                               — 逐文件执行
;;   GLTi_executeExpr(content)                               — 表达式执行
;; ===================================================================

;; 输入：existingPresets — 现有 preset 列表，cmdInput — (name content reminderEnabled)，
;;       opts — (validateFileExistence action)
;; 输出：(success info presets)
;; 功能：单行文件模式 Add — 文件存在校验、自动命名、冲突检测、构造 preset、合并返回
procedure(GLTi_addSingleFileCmd(existingPresets cmdInput opts)
  prog((name content reminderEnabled validateFileExistence action
        filePath autoName conflictKind mtime preset
        existsResult popupType msg hint menuEnabled mtimeResult newLine)
    name = GLTi_assocGet('name cmdInput)
    content = GLTi_assocGet('content cmdInput)
    reminderEnabled = GLTi_assocGet('reminderEnabled cmdInput)
    validateFileExistence = GLTi_assocGet('validateFileExistence opts)
    action = GLTi_assocGet('action opts)

    filePath = GLTi_strTrim(content)

    ; 1. 文件存在校验
    when(validateFileExistence
      existsResult = GLTi_fileExists(filePath)
      unless(car(existsResult) && caddr(existsResult)
        return(list(nil
          GLTi_addSingleFileCmd_buildInfo(opts
            "File does not exist" "File does not exist. Continue adding?" 'yes)
          nil))
      )
    )

    ; 2. 名称处理
    if(GLTi_strEqual(name "") then
      autoName = GLTi_buildAutoName(filePath)
    else
      autoName = name
    )

    ; 3. 冲突检测与分流
    conflictKind = GLTi_detectCmdConflict(existingPresets autoName filePath)

    ; bothConflict 不论 action 如何直接拒绝
    if(conflictKind == 'bothConflict then
      return(list(nil GLTi_addSingleFileCmd_buildInfo(opts
        sprintf(nil "CMD %s already exists" autoName) "" nil) nil))
    else nil)

    ; rename 前置：算新名
    if(conflictKind == 'pathConflict && action == 'rename then
      autoName = GLTi_addSingleFileCmd_generateUniqueName(existingPresets autoName filePath)
    else nil)

    ; 冲突无 action → 弹窗
    if(conflictKind && !action then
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
      return(list(nil GLTi_addSingleFileCmd_buildInfo(opts hint msg popupType) nil))
    else nil)

    ; 4. 公共: 取 menuEnabled + 获取 mtime + 构造 newLine
    menuEnabled = t
      when(conflictKind
        foreach(p existingPresets
          when(
            (conflictKind == 'nameConflict && GLTi_strEqual(nth(0 p) autoName)) ||
            (conflictKind == 'pathConflict && GLTi_strEqual(nth(1 p) filePath))
            menuEnabled = nth(3 p)
          )
        )
      )
      mtimeResult = GLTi_getFileModifiedTime(filePath)
      mtime = if(car(mtimeResult) then caddr(mtimeResult) else "")
      newLine = list(autoName filePath 'file menuEnabled reminderEnabled 0 mtime)

      ; 5. 出口
      cond(
        ((!conflictKind)
          return(list(t
            GLTi_addSingleFileCmd_buildInfo(opts
              if(GLTi_strEqual(name "") then
                sprintf(nil "CMD added successfully, auto-named as %s" autoName)
              else
                sprintf(nil "CMD %s added successfully" autoName)
              ) "" nil)
            append1(existingPresets newLine)))
        )
        ((conflictKind == 'nameConflict && action == 'overwrite)
          existingPresets = GLTi_presetReplace(existingPresets 0 autoName newLine)
          return(list(t
            GLTi_addSingleFileCmd_buildInfo(opts
              sprintf(nil "CMD %s updated successfully" autoName) "" nil)
            existingPresets))
        )
        ((conflictKind == 'pathConflict && action == 'rename)
          existingPresets = GLTi_presetReplace(existingPresets 1 filePath newLine)
          return(list(t
            GLTi_addSingleFileCmd_buildInfo(opts
              sprintf(nil "CMD renamed to %s successfully" autoName) "" nil)
            existingPresets))
        )
      )
  )
)

;; 内部：构造 info 结构
;; 返回：(mode (opts ...) hint popupMessage popupType)
procedure(GLTi_addSingleFileCmd_buildInfo(opts hint popupMessage popupType)
  list(list('mode list('opts opts))
       list('hint hint)
       list('popupMessage popupMessage)
       list('popupType popupType))
)

;; 内部：按名称移除 preset
procedure(GLTi_addSingleFileCmd_removeByName(presets name)
  let((result)
    result = nil
    foreach(p presets
      unless(GLTi_strEqual(nth(0 p) name)
        result = cons(p result)
      )
    )
    reverse(result)
  )
)

;; 内部：按字段匹配替换 preset 条目，保持列表顺序
;; matchIdx: 0=name, 1=path
procedure(GLTi_presetReplace(presets matchIdx matchVal newEntry)
  let((result)
    result = nil
    foreach(p presets
      result = cons(if(GLTi_strEqual(nth(matchIdx p) matchVal) then newEntry else p) result)
    )
    reverse(result)
  )
)

;; 内部：生成不重复的名称（末尾追加 _N）
procedure(GLTi_addSingleFileCmd_generateUniqueName(presets baseName path)
  let((candidate counter hasNameConflict)
    candidate = baseName
    counter = 1
    hasNameConflict = t
    while(hasNameConflict
      hasNameConflict = nil
      foreach(p presets
        when(GLTi_strEqual(nth(0 p) candidate)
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

;; 输入：existingPresets — 现有 preset 列表，cmdInput — (name content reminderEnabled)，
;;       opts — (validateFileExistence action)
;; 输出：(success info presets)
;; 功能：多行文件模式 Add — 逐行处理、remaining 分类、部分成功落定。
;;       至少一条成功即 success=t，全部失败 success=nil
;; 内部处理流程（逐条）：
;;   1. 文件存在校验 → 不存在则记入 remaining.fileNotFound
;;   2. 名称处理 → 从路径自动提取
;;   3. 冲突检测 → 名称冲突记入 nameConflict，路径冲突记入 pathConflict
;;   4. 获取修改时间 → 失败使用 ""
;;   5. 构造 preset → 合并到 working presets
procedure(GLTi_addMultiFileCmd(existingPresets cmdInput opts)
  prog((reminderEnabled validateFileExistence action
        lines workingPresets fileNotFound nameConflict pathConflict
        succeededCount i len filePath existsResult
        autoName conflictKind mtime preset)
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
      ; 确定本条是否可以处理
      let((canProcess fileMissing)
        canProcess = t
        fileMissing = nil
        ; 1. 文件存在校验
        if(validateFileExistence then
          existsResult = GLTi_fileExists(filePath)
          unless(car(existsResult) && caddr(existsResult)
            canProcess = nil
            fileMissing = t
          )
        else nil)
        if(canProcess then
          ; 2. 名称处理：从文件路径自动提取
          autoName = GLTi_buildAutoName(filePath)
          ; 3. 冲突检测
          conflictKind = GLTi_detectCmdConflict(workingPresets autoName filePath)
          if(conflictKind then
            ; 冲突 → 分类记录
            cond(
              ((conflictKind == 'nameConflict)
                nameConflict = cons(filePath nameConflict))
              ((conflictKind == 'pathConflict || conflictKind == 'bothConflict)
                pathConflict = cons(filePath pathConflict))
            )
          else
            ; 4. 获取修改时间
            mtime = ""
            let((mtimeResult)
              mtimeResult = GLTi_getFileModifiedTime(filePath)
              when(car(mtimeResult)
                mtime = caddr(mtimeResult)
              )
            )
            ; 5. 构造 preset 并合并
            preset = GLTi_buildCmdPreset(autoName filePath 'file reminderEnabled mtime)
            workingPresets = append1(workingPresets preset)
            succeededCount = succeededCount + 1
          )
        else
          ; 文件缺失
          if(fileMissing then
            fileNotFound = cons(filePath fileNotFound)
          else nil)
        )
      )
    )
    ; 翻转列表
    fileNotFound = reverse(fileNotFound)
    nameConflict = reverse(nameConflict)
    pathConflict = reverse(pathConflict)
    ; 构造返回值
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

;; 输入：cmdSavePath — 保存目录，existingPresets — 现有 preset 列表，
;;       cmdInput — (name content reminderEnabled)，opts — (validateFileExistence action)
;; 输出：(success info presets)
;; 功能：命令模式 Add — 名称冲突检测、写物理文件、获取修改时间、构造 preset、合并返回
procedure(GLTi_addCommandCmd(cmdSavePath existingPresets cmdInput opts)
  prog((name content reminderEnabled action conflictKind
        filePath writeResult mtime preset
        menuEnabled mtimeResult newLine)
    name = GLTi_assocGet('name cmdInput)
    content = GLTi_assocGet('content cmdInput)
    reminderEnabled = GLTi_assocGet('reminderEnabled cmdInput)
    action = GLTi_assocGet('action opts)
    ; 1. 冲突检测（仅名称）
    cmdSavePath = GLTi_pathToAbsolute(cmdSavePath)
    filePath = sprintf(nil "%s%s.il" cmdSavePath name)
    conflictKind = GLTi_detectCmdConflict(existingPresets name filePath)
    if(conflictKind && !action then
      return(list(nil
        GLTi_addSingleFileCmd_buildInfo(opts
          "Name already exists" "Name already exists. Overwrite existing CMD?" 'overwrite)
        nil))
    else nil)

    ; 2. 写物理文件（新增和覆盖都执行）
    writeResult = GLTi_writeCmdFile(filePath content)
    unless(car(writeResult)
      return(list(nil
        GLTi_addSingleFileCmd_buildInfo(opts
          cadr(writeResult) sprintf(nil "Write failed: %s. Retry?" cadr(writeResult)) 'yes)
        nil))
    )

    ; 3. 公共: 取 menuEnabled + 获取 mtime + 构造 newLine
    menuEnabled = t
      when(conflictKind
        foreach(p existingPresets
          when(GLTi_strEqual(nth(0 p) name) menuEnabled = nth(3 p))
        )
      )
      mtimeResult = GLTi_getFileModifiedTime(filePath)
      mtime = if(car(mtimeResult) then caddr(mtimeResult) else "")
      newLine = list(name filePath 'cmd menuEnabled reminderEnabled 0 mtime)

      ; 4. 出口
      cond(
        ((!conflictKind)
          return(list(t
            GLTi_addSingleFileCmd_buildInfo(opts
              sprintf(nil "CMD %s added successfully" name) "" nil)
            append1(existingPresets newLine)))
        )
        (((conflictKind == 'nameConflict || conflictKind == 'bothConflict) && action == 'overwrite)
          existingPresets = GLTi_presetReplace(existingPresets 0 name newLine)
          return(list(t
            GLTi_addSingleFileCmd_buildInfo(opts
              sprintf(nil "CMD %s updated successfully" name) "" nil)
            existingPresets))
        )
      )
  )
)

;; 输入：content — 文件路径列表文本（每行一个路径）
;; 输出：(success info result)
;;       success = t（至少一条成功） / nil（全部失败）
;;       info = hint 字符串供前端展示
;;       result = ((path t/nil reason) ...) — t 时 reason=t, nil 时 reason=errset 错误详情
;; 功能：逐行 load 文件路径，每行结果记入 result 并继续后续行
;; 注意：使用 load + errset 检测失败
procedure(GLTi_executeFile(content)
  let((lines i len filePath loadResult errInfo successCount failCount results)
    lines = GLTi_strSplitLines(content)
    successCount = 0
    failCount = 0
    results = nil
    len = length(lines)
    for(i 0 len - 1
      filePath = nth(i lines)
      filePath = GLTi_pathToAbsolute(filePath)
      loadResult = errset(load(filePath) nil)
      errInfo = errset.errset  ; 紧挨 errset 立即捕获，防止后续操作污染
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

;; 输入：content — SKILL 表达式文本
;; 输出：(success info result) — 成功 (t "<hint>" <result>)，失败 (nil "<hint>" <error>)
;; 功能：整体 evalstring 执行
procedure(GLTi_executeExpr(content)
  let((result)
    result = errset(evalstring(content) nil)
    if(result then
      result = car(result)
      list(t "Execution completed, check CIW for result" result)
    else
      list(nil "Execution failed, check CIW for details" car(nth(4 errset.errset)))
    )
  )
)

;; 内部：构造多行模式的 info 结构
;; 四段式 hint：<m> succeeded[, <k1> file not found][, <k2> name occupied][, <k3> already exist]
procedure(GLTi_addMultiFileCmd_buildInfo(succeededCount fileNotFound nameConflict pathConflict)
  let((hint popupMessage popupType k1 k2 k3)
    k1 = length(fileNotFound)
    k2 = length(nameConflict)
    k3 = length(pathConflict)
    ; 四段式 hint，零值段省略
    hint = sprintf(nil "%d succeeded" succeededCount)
    when(k1 > 0
      hint = strcat(hint sprintf(nil ", %d file not found" k1)))
    when(k2 > 0
      hint = strcat(hint sprintf(nil ", %d name occupied" k2)))
    when(k3 > 0
      hint = strcat(hint sprintf(nil ", %d already exist" k3)))
    ; popupType 判定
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
    ; 构造 remaining 子列表
    list(list('mode list('opts list(list('validateFileExistence t) list('action nil))))
         list('hint hint)
         list('popupMessage popupMessage)
         list('popupType popupType)
         list('remaining
           list(list('fileNotFound fileNotFound)
                list('nameConflict nameConflict)
                list('pathConflict pathConflict))))
  )
)

