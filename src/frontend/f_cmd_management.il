;; f_cmd_management.il — Page3 CMD Management 控件模块
;;
;; 职责：模式判定、三种 Add、Run、Remove、Refresh、Transfer、menuEnabled 切换、报表回填
;; 依赖：u_string.il（GLTi_strEqual, GLTi_strTrim, GLTi_strSplitLines）
;;       u_path.il（GLTi_pathNormalizeDir, GLTi_pathIsFileLine, GLTi_pathSame）
;;       b_file_io.il（GLTi_getFileModifiedTime, GLTi_readFileContent, GLTi_deleteCmdFile）
;;       b_cmd.il（GLTi_addSingleFileCmd, GLTi_addMultiFileCmd, GLTi_addCommandCmd,
;;                GLTi_executeFile, GLTi_executeExpr）
;;       u_list_assoc.il（GLTi_assocGet, GLTi_assocSet）
;; 持有数据：GLTv_config.cmdSavePath、GLTv_config.cmdPresets

procedure(GLTf_cmdPresets()
  let((raw result)
    raw = GLTi_assocGet('cmdPresets GLTv_config)
    when(listp(raw)
      foreach(r raw
        when(listp(r)
          result = append1(result r)
        )
      )
    )
    result
  )
)

;; cmdPresets 运行期字段初始化：executionCount=0，lastModifiedTime=当前文件 mtime
procedure(GLTf_initCmdPresetRuntime(preset)
  let((path mtimeResult mtime)
    path = GLTi_assocGet('path preset)
    mtime = nil
    when(stringp(path) && strlen(path) > 0
      mtimeResult = GLTi_getFileModifiedTime(path)
      when(car(mtimeResult) mtime = caddr(mtimeResult))
    )
    GLTi_assocSet('lastModifiedTime mtime
      GLTi_assocSet('executionCount 0 preset))
  )
)
procedure(GLTf_initCmdPresetsRuntime(presets)
  let((result)
    when(listp(presets)
      foreach(p presets
        when(listp(p) result = append1(result GLTf_initCmdPresetRuntime(p)))
      )
    )
    result
  )
)

;; 当前生效配置中是否存在引用同一路径身份的 CMD 预设
procedure(GLTf_cmdPresetPathReferenced(path)
  let((found)
    found = nil
    when(stringp(path) && strlen(GLTi_strTrim(path)) > 0
      foreach(p GLTf_cmdPresets()
        when(listp(p) && GLTi_pathSame(GLTi_assocGet('path p) path)
          found = t
        )
      )
    )
    found
  )
)

;; 从待删队列移除仍被当前预设引用的路径（新增/重新引用后不再删除）
procedure(GLTf_cmdPrunePendingDeleteFiles()
  let((remaining)
    when(listp(GLTv_pendingDeleteFiles)
      foreach(path GLTv_pendingDeleteFiles
        unless(GLTf_cmdPresetPathReferenced(path)
          remaining = append1(remaining path)
        )
      )
    )
    GLTv_pendingDeleteFiles = remaining
    remaining
  )
)
procedure(GLTf_cmdSavePathEffective()
  let((value normalized)
    value = GLTi_assocGet('cmdSavePath GLTv_config)
    normalized = GLTi_pathNormalizeDir(value)
    if(normalized then normalized else GLTi_cmdSavePathDefault())
  )
)
;; 当前 IL Save Path 输入框的规范化目录值；非法返回 nil
procedure(GLTf_cmdSavePathFieldNormalized()
  GLTi_pathNormalizeDir(GLTf_fieldRead('tabPage_CMD_Management 'cmdSavePathField))
)
;; 读取变量：GLTv_config.cmdSavePath、GLTv_config.cmdPresets
procedure(GLTf_cmdSavePathFieldChangedCB(o_field g_scope t_latestTextValue g_sourceOfChange)
  GLTf_pathHintRefresh('tabPage_CMD_Management 'cmdSavePathHintLabel
    t_latestTextValue GLTf_cmdSavePathEffective() "Invalid dir path format")
  t
)

procedure(GLTf_cmdNameFieldChangedCB(o_field g_scope t_latestTextValue g_sourceOfChange)
  let((value)
    value = if(stringp(t_latestTextValue) then t_latestTextValue else "")
    if(GLTi_strIsValidName(value) || GLTi_strEqual(GLTi_strTrim(value) "") then
      t
    else
      GLTi_writeLog('WARN sprintf(nil "Invalid CMD name rejected: %s" value))
      nil
    )
  )
)


procedure(GLTf_cmdRunButtonCB(o_field g_scope)
  let((content mode result)
    content = GLTf_fieldRead('tabPage_CMD_Management 'cmdCommandField)
    if(GLTi_strEqual(GLTi_strTrim(content) "") then
      GLTf_fieldSet('tabPage_CMD_Management 'cmdHintLabel "Command is required")
    else
    mode = GLTf_classifyCmdMode(content)
    cond(
      ((mode == 'singleFile || mode == 'multiFile)
        result = GLTi_executeFile(content)
        foreach(r caddr(result)
          if(cadr(r) then
            printf("Load file success: %s\n" car(r))
          else
            printf("Load file error: %s\n  %s\n" car(r) if(caddr(r) caddr(r) ""))
          )
        )
        GLTi_writeLog('INFO sprintf(nil "CMD Run (file): %s" cadr(result)))
        GLTf_fieldSet('tabPage_CMD_Management 'cmdHintLabel cadr(result))
      )
      ((mode == 'command)
        result = GLTi_executeExpr(content)
        if(car(result) then
          printf("GL_Tools Run =>\n%L\n" caddr(result))
          GLTi_writeLog('INFO sprintf(nil "CMD Run (command) => %L" caddr(result)))
        else
          printf("GL_Tools Run Error:\n%s\n" if(caddr(result) caddr(result) ""))
          GLTi_writeLog('WARN sprintf(nil "CMD Run (command) failed: %s" if(caddr(result) caddr(result) "")))
        )
        GLTf_fieldSet('tabPage_CMD_Management 'cmdHintLabel cadr(result))
      )
    )
    )
  )
)

procedure(GLTf_cmdAddButtonCB(o_field g_scope)
  prog((content mode name cmdInput opts result answer savePath)
    content = GLTf_fieldRead('tabPage_CMD_Management 'cmdCommandField)
    if(GLTi_strEqual(GLTi_strTrim(content) "") then
      GLTi_writeLog('WARN "CMD add rejected: empty content")
      GLTf_fieldSet('tabPage_CMD_Management 'cmdHintLabel "Command is required")
      return(nil)
    )
    mode = GLTf_classifyCmdMode(content)
    name = GLTf_fieldRead('tabPage_CMD_Management 'cmdNameField)
    cond(
      ((mode == 'singleFile)
        GLTi_writeLog('DEBUG sprintf(nil "CMD add (singleFile): %s" GLTi_strTrim(content)))
        cmdInput = GLTf_buildCmdInput()
        opts = GLTf_buildAddOpts(t nil)
        result = GLTi_addSingleFileCmd(GLTf_cmdPresets() cmdInput opts)
        if(car(result) then
          GLTi_writeLog('INFO "CMD add (singleFile) ok")
        else
          GLTi_writeLog('WARN sprintf(nil "CMD add (singleFile) failed: %s" GLTi_assocGet('hint cadr(result))))
        )
        GLTf_cmdAddHandleSingleResult(result mode)
      )
      ((mode == 'multiFile)
        unless(GLTi_strEqual(name "")
          answer = GLTf_askYesNoDialog("Name Will Be Ignored" "Name will be ignored in multi-line import. Names will be auto-generated from file names. Continue?")
          unless(answer
            GLTi_writeLog('INFO "CMD add (multiFile) cancelled")
            return(nil)
          )
          GLTi_writeLog('DEBUG sprintf(nil "CMD add (multiFile): name declined, %d lines" length(GLTi_strSplitLines(content))))
        )
        when(GLTi_strEqual(name "")
          GLTi_writeLog('DEBUG sprintf(nil "CMD add (multiFile): %d lines" length(GLTi_strSplitLines(content))))
        )
        GLTf_fieldSet('tabPage_CMD_Management 'cmdNameField "")
        cmdInput = GLTf_buildCmdInput()
        GLTf_cmdAddMultiFileRound(GLTf_cmdPresets() cmdInput)
      )
      ((mode == 'command)
        if(GLTi_strEqual(name "") then
          GLTi_writeLog('WARN "CMD add (command) rejected: name required")
          GLTf_fieldSet('tabPage_CMD_Management 'cmdHintLabel "Name is required")
          return(nil)
        )
        GLTi_writeLog('DEBUG sprintf(nil "CMD add (command): %s" name))
        savePath = GLTf_cmdSavePathFieldNormalized()
        unless(savePath
          GLTi_writeLog('WARN "CMD add (command) rejected: invalid IL Save Path")
          GLTf_fieldSet('tabPage_CMD_Management 'cmdHintLabel "Invalid IL Save Path")
          GLTf_showWarningDialog("Invalid Path"
            "IL Save Path is not a valid directory path. Please correct it and retry.")
          return(nil)
        )
        GLTf_fieldSet('tabPage_CMD_Management 'cmdSavePathField savePath)
        cmdInput = GLTf_buildCmdInput()
        opts = GLTf_buildAddOpts(nil nil)
        result = GLTi_addCommandCmd(
          savePath
          GLTf_cmdPresets()
          cmdInput opts)
        if(car(result) then
          GLTi_writeLog('INFO "CMD add (command) ok")
        else
          GLTi_writeLog('WARN sprintf(nil "CMD add (command) failed: %s" GLTi_assocGet('hint cadr(result))))
        )
        GLTf_cmdAddHandleCommandResult(result mode)
      )
    )
    return(t)
  )
)

;; 内部：执行单行模式的一轮交互
procedure(GLTf_cmdAddHandleSingleResult(result mode)
  let((success info presets popupType answer)
    success = car(result)
    info = cadr(result)
    presets = caddr(result)
    popupType = GLTi_assocGet('popupType info)
    if(success then
      GLTv_config = GLTi_assocSet('cmdPresets presets GLTv_config)
      GLTf_cmdPrunePendingDeleteFiles()
      GLTf_cmdPresetsReportFieldRefresh()
      GLTf_fieldSet('tabPage_CMD_Management 'cmdHintLabel GLTi_assocGet('hint info))
      GLTi_writeLog('INFO sprintf(nil "CMD added: %s" GLTi_assocGet('hint info)))
    else
      cond(
        ((popupType == 'yes)
          answer = GLTf_askYesNoDialog("File Not Found" GLTi_assocGet('popupMessage info))
          when(answer
            let((cmdInput opts result2)
              cmdInput = GLTf_buildCmdInput()
              opts = GLTf_buildAddOpts(nil nil)
              result2 = GLTi_addSingleFileCmd(
                GLTf_cmdPresets() cmdInput opts)
              GLTf_cmdAddHandleSingleResult(result2 mode)
            )
          )
          unless(answer
            GLTi_writeLog('INFO "CMD add retry declined (file not found)")
          )
        )
        ((popupType == 'overwrite)
          answer = GLTf_askOkCancelDialog("Overwrite" GLTi_assocGet('popupMessage info) "Overwrite")
          when(answer
            let((cmdInput opts result2)
              cmdInput = GLTf_buildCmdInput()
              opts = GLTf_buildAddOpts(nil 'overwrite)
              result2 = GLTi_addSingleFileCmd(
                GLTf_cmdPresets() cmdInput opts)
              GLTf_cmdAddHandleSingleResult(result2 mode)
            )
          )
          unless(answer
            GLTi_writeLog('INFO "CMD add overwrite declined")
          )
        )
        ((popupType == 'rename)
          answer = GLTf_askOkCancelDialog("Rename" GLTi_assocGet('popupMessage info) "Rename")
          when(answer
            let((cmdInput opts result2)
              cmdInput = GLTf_buildCmdInput()
              opts = GLTf_buildAddOpts(nil 'rename)
              result2 = GLTi_addSingleFileCmd(
                GLTf_cmdPresets() cmdInput opts)
              GLTf_cmdAddHandleSingleResult(result2 mode)
            )
          )
          unless(answer
            GLTi_writeLog('INFO "CMD add rename declined")
          )
        )
        (t
          GLTi_writeLog('WARN "CMD add failed: unexpected conflict")
          GLTf_fieldSet('tabPage_CMD_Management 'cmdHintLabel GLTi_assocGet('hint info))
        )
      )
    )
  )
)

;; 内部：执行多行模式的交互流程
procedure(GLTf_cmdAddMultiFileRound(existingPresets cmdInput)
  let((opts result success info presets remaining fileNotFound nameConflict pathConflict answer)
    opts = GLTf_buildAddOpts(t nil)
    result = GLTi_addMultiFileCmd(existingPresets cmdInput opts)
    success = car(result)
    info = cadr(result)
    presets = caddr(result)
    when(success
      GLTv_config = GLTi_assocSet('cmdPresets presets GLTv_config)
      GLTi_writeLog('INFO sprintf(nil "Multi-file add: %s" GLTi_assocGet('hint info)))
    )
    GLTf_cmdPresetsReportFieldRefresh()
    GLTf_fieldSet('tabPage_CMD_Management 'cmdHintLabel GLTi_assocGet('hint info))
    remaining = GLTi_assocGet('remaining info)
    fileNotFound = GLTi_assocGet('fileNotFound remaining)
    nameConflict = GLTi_assocGet('nameConflict remaining)
    pathConflict = GLTi_assocGet('pathConflict remaining)
    if(fileNotFound && length(fileNotFound) > 0 then
      answer = GLTf_askYesNoDialog("File Not Found" GLTi_assocGet('popupMessage info))
      if(answer then
        let((newContent newCmdInput result2 s2 i2 p2 rem2)
          newContent = GLTf_buildRemainingContent(fileNotFound nameConflict pathConflict)
          GLTf_fieldSet('tabPage_CMD_Management 'cmdCommandField newContent)
          newCmdInput = list(list('name "") list('content newContent)
            list('reminderEnabled GLTi_assocGet('reminderEnabled cmdInput)))
          result2 = GLTi_addMultiFileCmd(presets newCmdInput
            GLTf_buildAddOpts(nil nil))
          s2 = car(result2)
          i2 = cadr(result2)
          p2 = caddr(result2)
          when(s2
            GLTv_config = GLTi_assocSet('cmdPresets p2 GLTv_config)
            GLTi_writeLog('INFO sprintf(nil "Multi-file add retry: %s" GLTi_assocGet('hint i2)))
          )
          unless(s2
            GLTi_writeLog('WARN sprintf(nil "Multi-file add all failed: %s" GLTi_assocGet('hint i2)))
          )
          GLTf_cmdPresetsReportFieldRefresh()
          GLTf_fieldSet('tabPage_CMD_Management 'cmdHintLabel GLTi_assocGet('hint i2))
          rem2 = GLTi_assocGet('remaining i2)
          when(rem2
            GLTf_fieldSet('tabPage_CMD_Management 'cmdCommandField GLTf_buildRemainingContent(
              GLTi_assocGet('fileNotFound rem2)
              GLTi_assocGet('nameConflict rem2)
              GLTi_assocGet('pathConflict rem2)))
          )
          GLTf_cmdAddShowConflictInfo(i2 rem2)
        )
      else
        GLTi_writeLog('INFO "Multi-file add retry declined")
        GLTf_fieldSet('tabPage_CMD_Management 'cmdCommandField GLTf_buildRemainingContent(
          fileNotFound nameConflict pathConflict))
        GLTf_cmdAddShowConflictInfo(info remaining)
      )
    else
      when(nameConflict && length(nameConflict) > 0 || pathConflict && length(pathConflict) > 0
        GLTi_writeLog('WARN sprintf(nil "Multi-file add conflicts: %d name, %d path"
          length(nameConflict) length(pathConflict)))
        GLTf_fieldSet('tabPage_CMD_Management 'cmdCommandField GLTf_buildRemainingContent(
          fileNotFound nameConflict pathConflict))
        GLTf_cmdAddShowConflictInfo(info remaining)
      )
    )
  )
)

;; 内部：处理命令模式结果
procedure(GLTf_cmdAddHandleCommandResult(result mode)
  let((success info presets popupType answer)
    success = car(result)
    info = cadr(result)
    presets = caddr(result)
    popupType = GLTi_assocGet('popupType info)
    if(success then
      GLTv_config = GLTi_assocSet('cmdPresets presets GLTv_config)
      GLTf_cmdPrunePendingDeleteFiles()
      GLTf_cmdPresetsReportFieldRefresh()
      GLTf_fieldSet('tabPage_CMD_Management 'cmdHintLabel GLTi_assocGet('hint info))
      GLTi_writeLog('INFO sprintf(nil "Command CMD added: %s" GLTi_assocGet('hint info)))
    else
      cond(
        ((popupType == 'overwrite)
          answer = GLTf_askOkCancelDialog("Overwrite" GLTi_assocGet('popupMessage info) "Overwrite")
          when(answer
            let((cmdInput opts result2)
              cmdInput = GLTf_buildCmdInput()
              opts = GLTf_buildAddOpts(nil 'overwrite)
              result2 = GLTi_addCommandCmd(
                GLTf_cmdSavePathFieldNormalized()
                GLTf_cmdPresets()
                cmdInput opts)
              GLTf_cmdAddHandleCommandResult(result2 mode)
            )
          )
          unless(answer
            GLTi_writeLog('INFO "Command CMD overwrite declined")
          )
        )
        ((popupType == 'yes)
          GLTi_writeLog('ERROR sprintf(nil "Command CMD write failed: %s" GLTi_assocGet('hint info)))
          answer = GLTf_askYesNoDialog("Write Failed" GLTi_assocGet('popupMessage info))
          when(answer
            let((cmdInput opts result2)
              cmdInput = GLTf_buildCmdInput()
              opts = GLTf_buildAddOpts(nil nil)
              result2 = GLTi_addCommandCmd(
                GLTf_cmdSavePathFieldNormalized()
                GLTf_cmdPresets()
                cmdInput opts)
              GLTf_cmdAddHandleCommandResult(result2 mode)
            )
          )
          unless(answer
            GLTi_writeLog('INFO "Command CMD write retry declined")
          )
        )
        (t
          GLTi_writeLog('WARN "Command CMD add failed: unexpected conflict")
          GLTf_fieldSet('tabPage_CMD_Management 'cmdHintLabel GLTi_assocGet('hint info))
        )
      )
    )
  )
)

;; 内部：显示多行冲突详情弹窗
procedure(GLTf_cmdAddShowConflictInfo(info remaining)
  let((detail fileNotFound nameConflict pathConflict p)
    detail = strcat(GLTi_assocGet('hint info) "\n\n")
    fileNotFound = GLTi_assocGet('fileNotFound remaining)
    nameConflict = GLTi_assocGet('nameConflict remaining)
    pathConflict = GLTi_assocGet('pathConflict remaining)
    when(fileNotFound && length(fileNotFound) > 0
      detail = strcat(detail "not found:")
      foreach(p fileNotFound detail = strcat(detail "\n  " p)))
    when(nameConflict && length(nameConflict) > 0
      detail = strcat(detail "\nname occupied:")
      foreach(p nameConflict detail = strcat(detail "\n  " p)))
    when(pathConflict && length(pathConflict) > 0
      detail = strcat(detail "\nexist:")
      foreach(p pathConflict detail = strcat(detail "\n  " p)))
    GLTf_showInfoDialog("Import Result" detail)
  )
)

;; 内部：构造 remaining 内容文本
procedure(GLTf_buildRemainingContent(fileNotFound nameConflict pathConflict)
  let((content)
    content = ""
    when(fileNotFound
      foreach(p fileNotFound
        content = strcat(content p "\n"))
    )
    when(nameConflict
      foreach(p nameConflict
        content = strcat(content p "\n"))
    )
    when(pathConflict
      foreach(p pathConflict
        content = strcat(content p "\n"))
    )
    content
  )
)

procedure(GLTf_cmdRemoveButtonCB(o_field g_scope)
  let((selected presets choices selPresets newPresets)
    selected = GLTf_reportSelected('tabPage_CMD_Management 'cmdPresetsReportField)
    if(selected && length(selected) > 0 then
      presets = GLTf_cmdPresets()
      choices = GLTf_reportChoices('tabPage_CMD_Management 'cmdPresetsReportField)
      selPresets = GLTf_selectedRecords(selected choices presets '(name path) '(2 3))
      newPresets = nil
      foreach(p presets
        let((found)
          found = nil
          foreach(sp selPresets when(GLTi_strEqual(GLTi_assocGet('name p) GLTi_assocGet('name sp))
            && GLTi_strEqual(GLTi_assocGet('path p) GLTi_assocGet('path sp)) found = t))
          if(found then
            when(GLTi_assocGet('type p) == 'cmd
              let((path)
                path = GLTi_assocGet('path p)
                unless(member(path GLTv_pendingDeleteFiles)
                  GLTv_pendingDeleteFiles = append1(GLTv_pendingDeleteFiles path)
                )
              )
            )
          else
            newPresets = cons(p newPresets)
          )
        )
      )
      GLTv_config = GLTi_assocSet('cmdPresets reverse(newPresets) GLTv_config)
      GLTf_cmdPresetsReportFieldRefresh()
      GLTi_writeLog('INFO sprintf(nil "CMD removed: %d" length(presets) - length(newPresets)))
    else
      GLTi_writeLog('DEBUG "Remove: no selection")
    )
  )
)

procedure(GLTf_cmdPresetsReportFieldSelectionCB(fieldName selectedItems)
  let((selected hasSelection)
    selected = GLTf_reportSelected('tabPage_CMD_Management 'cmdPresetsReportField)
    hasSelection = selected && length(selected) > 0
    GLTf_fieldSetEnabled('tabPage_CMD_Management 'cmdRemoveButton hasSelection)
    GLTf_fieldSetEnabled('tabPage_CMD_Management 'cmdTransferButton hasSelection)
    GLTf_fieldSetEnabled('tabPage_CMD_Management 'cmdInsertToMenuButton hasSelection)
    GLTf_fieldSetEnabled('tabPage_CMD_Management 'cmdRemoveFromMenuButton hasSelection)
  )
)
procedure(GLTf_cmdPresetsReportFieldDoubleClickCB(fieldName itemIndex)
  let((choices presets row entry name path)
    choices = GLTf_reportChoices('tabPage_CMD_Management 'cmdPresetsReportField)
    row = nth(itemIndex choices)
    unless(row
      GLTi_writeLog('DEBUG "CMD double-click: row not found")
    )
    when(row
      name = nth(2 row)
      path = nth(3 row)
      presets = GLTf_cmdPresets()
      entry = nil
      foreach(p presets
        when(GLTi_strEqual(GLTi_assocGet('name p) name) && GLTi_strEqual(GLTi_assocGet('path p) path)
          entry = p))
      unless(entry
        GLTi_writeLog('WARN sprintf(nil "CMD entry not found on double-click: %s" name))
      )
      when(entry
        GLTf_fieldSet('tabPage_CMD_Management 'cmdNameField GLTi_assocGet('name entry))
        GLTf_fieldSet('tabPage_CMD_Management 'cmdReminderCheck GLTi_assocGet('reminderEnabled entry))
        if(GLTi_assocGet('type entry) == 'cmd then
          let((readResult)
            readResult = GLTi_readFileContent(GLTi_assocGet('path entry))
            if(car(readResult) then
              GLTf_fieldSet('tabPage_CMD_Management 'cmdCommandField caddr(readResult))
            else
              GLTi_writeLog('WARN sprintf(nil "Cannot read CMD file: %s" cadr(readResult)))
            )
          )
        else
          GLTf_fieldSet('tabPage_CMD_Management 'cmdCommandField GLTi_assocGet('path entry))
        )
        GLTi_writeLog('INFO sprintf(nil "CMD preset loaded: %s" name))
      )
    )
  )
)
procedure(GLTf_cmdPresetsReportFieldRefresh()
  let((presets data)
    presets = GLTf_cmdPresets()
    data = nil
    foreach(p presets
      data = append1(data list(
        if(GLTi_assocGet('menuEnabled p) then "v" else "x")
        if(GLTi_assocGet('type p) == 'cmd then "cmd" else "file")
        GLTi_assocGet('name p)
        GLTi_assocGet('path p)
        sprintf(nil "%d" GLTi_assocGet('executionCount p))
        GLTi_assocGet('lastModifiedTime p)
        if(GLTi_assocGet('reminderEnabled p) then "v" else "x")
      ))
    )
    GLTf_reportFill('tabPage_CMD_Management 'cmdPresetsReportField data)
    GLTf_fieldSetEnabled('tabPage_CMD_Management 'cmdRemoveButton nil)
    GLTf_fieldSetEnabled('tabPage_CMD_Management 'cmdTransferButton nil)
    GLTf_fieldSetEnabled('tabPage_CMD_Management 'cmdInsertToMenuButton nil)
    GLTf_fieldSetEnabled('tabPage_CMD_Management 'cmdRemoveFromMenuButton nil)
    GLTf_fieldSetEnabled('tabPage_CMD_Management 'cmdToggleAllButton length(presets) > 0)
    GLTf_fieldSetText('tabPage_CMD_Management 'cmdToggleAllButton
      if(GLTf_cmdAllMenuEnabled(presets) then "Remove All from Menu" else "Insert All to Menu"))
  )
)
procedure(GLTf_cmdAllMenuEnabled(presets)
  let((allEnabled)
    allEnabled = t
    foreach(p presets
      unless(GLTi_assocGet('menuEnabled p)
        allEnabled = nil)
    )
    allEnabled
  )
)

procedure(GLTf_cmdRefreshButtonCB(o_field g_scope)
  let((presets newPresets)
    presets = GLTf_cmdPresets()
    newPresets = nil
    foreach(p presets
      let((mtimeResult newMtime)
        mtimeResult = GLTi_getFileModifiedTime(GLTi_assocGet('path p))
        unless(car(mtimeResult)
          GLTi_writeLog('DEBUG sprintf(nil "Refresh: mtime unavailable for %s" GLTi_assocGet('path p))))
        newMtime = if(car(mtimeResult) then caddr(mtimeResult) else GLTi_assocGet('lastModifiedTime p))
        if(GLTi_strEqual(newMtime GLTi_assocGet('lastModifiedTime p)) then
          newPresets = cons(p newPresets)
        else
          newPresets = cons(GLTi_assocSet('lastModifiedTime newMtime
            GLTi_assocSet('executionCount 0 p)) newPresets)
        )
      )
    )
    GLTv_config = GLTi_assocSet('cmdPresets reverse(newPresets) GLTv_config)
    GLTf_cmdPresetsReportFieldRefresh()
    GLTi_writeLog('INFO sprintf(nil "CMD refreshed: %d entries" length(newPresets)))
  )
)

procedure(GLTf_cmdInsertToMenuButtonCB(o_field g_scope)
  let((selected presets choices selPresets newPresets)
    selected = GLTf_reportSelected('tabPage_CMD_Management 'cmdPresetsReportField)
    if(selected && length(selected) > 0 then
      presets = GLTf_cmdPresets()
      choices = GLTf_reportChoices('tabPage_CMD_Management 'cmdPresetsReportField)
      selPresets = GLTf_selectedRecords(selected choices presets '(name path) '(2 3))
      newPresets = nil
      foreach(p presets
        let((found)
          found = nil
          foreach(sp selPresets when(GLTi_strEqual(GLTi_assocGet('name p) GLTi_assocGet('name sp))
            && GLTi_strEqual(GLTi_assocGet('path p) GLTi_assocGet('path sp)) found = t))
          if(found then
            newPresets = cons(GLTi_assocSet('menuEnabled t p) newPresets)
          else
            newPresets = cons(p newPresets)
          )
        )
      )
      GLTv_config = GLTi_assocSet('cmdPresets reverse(newPresets) GLTv_config)
      GLTf_cmdPresetsReportFieldRefresh()
      GLTi_writeLog('INFO sprintf(nil "CMD inserted to menu: %d" length(selPresets)))
    else
      GLTi_writeLog('DEBUG "Insert to menu: no selection")
    )
  )
)

procedure(GLTf_cmdRemoveFromMenuButtonCB(o_field g_scope)
  let((selected presets choices selPresets newPresets)
    selected = GLTf_reportSelected('tabPage_CMD_Management 'cmdPresetsReportField)
    if(selected && length(selected) > 0 then
      presets = GLTf_cmdPresets()
      choices = GLTf_reportChoices('tabPage_CMD_Management 'cmdPresetsReportField)
      selPresets = GLTf_selectedRecords(selected choices presets '(name path) '(2 3))
      newPresets = nil
      foreach(p presets
        let((found)
          found = nil
          foreach(sp selPresets when(GLTi_strEqual(GLTi_assocGet('name p) GLTi_assocGet('name sp))
            && GLTi_strEqual(GLTi_assocGet('path p) GLTi_assocGet('path sp)) found = t))
          if(found then
            newPresets = cons(GLTi_assocSet('menuEnabled nil p) newPresets)
          else
            newPresets = cons(p newPresets)
          )
        )
      )
      GLTv_config = GLTi_assocSet('cmdPresets reverse(newPresets) GLTv_config)
      GLTf_cmdPresetsReportFieldRefresh()
      GLTi_writeLog('INFO sprintf(nil "CMD removed from menu: %d" length(selPresets)))
    else
      GLTi_writeLog('DEBUG "Remove from menu: no selection")
    )
  )
)

procedure(GLTf_cmdToggleAllButtonCB(o_field g_scope)
  let((presets allEnabled newPresets)
    presets = GLTf_cmdPresets()
    allEnabled = GLTf_cmdAllMenuEnabled(presets)
    newPresets = nil
    foreach(p presets
      newPresets = cons(GLTi_assocSet('menuEnabled
        if(allEnabled then nil else t) p) newPresets)
    )
    GLTv_config = GLTi_assocSet('cmdPresets reverse(newPresets) GLTv_config)
    GLTf_cmdPresetsReportFieldRefresh()
    GLTi_writeLog('INFO sprintf(nil "CMD menu toggled: all %s"
      if(allEnabled then "disabled" else "enabled")))
  )
)

procedure(GLTf_cmdTransferButtonCB(o_field g_scope)
  let((selected presets choices selPresets scripts dups path)
    selected = GLTf_reportSelected('tabPage_CMD_Management 'cmdPresetsReportField)
    if(selected && length(selected) > 0 then
      presets = GLTf_cmdPresets()
      choices = GLTf_reportChoices('tabPage_CMD_Management 'cmdPresetsReportField)
      selPresets = GLTf_selectedRecords(selected choices presets '(name path) '(2 3))
      scripts = GLTi_assocGet('skillScripts GLTv_config)
      unless(listp(scripts)
        scripts = nil
      )
      dups = nil
      foreach(p presets
        let((found)
          found = nil
          foreach(sp selPresets when(GLTi_strEqual(GLTi_assocGet('name p) GLTi_assocGet('name sp))
            && GLTi_strEqual(GLTi_assocGet('path p) GLTi_assocGet('path sp)) found = t))
          if(found then
            path = GLTi_assocGet('path p)
            let((dup)
              dup = nil
              foreach(s scripts when(GLTi_pathSame(GLTi_assocGet('path s) path) dup = t))
              if(dup then
                dups = append1(dups GLTi_assocGet('name p))
              else
                scripts = append1(scripts list(list('enabled t) list('name GLTi_pathBasename(path)) list('path path)))
              )
            )
          )
        )
      )
      GLTv_config = GLTi_assocSet('skillScripts scripts GLTv_config)
      GLTf_skillReportFieldRefresh()
      GLTi_writeLog('INFO sprintf(nil "CMD copied to Skill: %d added, %d skipped"
        length(selPresets) - length(dups) length(dups)))
      when(dups
        let((msg)
          msg = "Not moved (already in Skill Management):"
          foreach(d dups msg = strcat(msg "\n  " d))
          GLTf_showInfoDialog("Move to Skill" msg)
        )
      )
    else
      GLTi_writeLog('DEBUG "Transfer: no selection")
    )
  )
)

procedure(GLTf_classifyCmdMode(content)
  let((lines nonEmptyLines count allFileLines)
    lines = GLTi_strSplitLines(content)
    nonEmptyLines = nil
    foreach(line lines
      unless(GLTi_strEqual(GLTi_strTrim(line) "")
        nonEmptyLines = append1(nonEmptyLines line)
      )
    )
    count = length(nonEmptyLines)
    if(count == 1 then
      if(GLTi_pathIsFileLine(car(nonEmptyLines)) then 'singleFile else 'command)
    else
      if(count >= 2 then
        allFileLines = t
        foreach(line nonEmptyLines
          unless(GLTi_pathIsFileLine(line)
            allFileLines = nil)
        )
        if(allFileLines then 'multiFile else 'command)
      else
        'command
      )
    )
  )
)
procedure(GLTf_buildCmdInput()
  list(
    list('name GLTf_fieldRead('tabPage_CMD_Management 'cmdNameField))
    list('content GLTf_fieldRead('tabPage_CMD_Management 'cmdCommandField))
    list('reminderEnabled GLTf_fieldRead('tabPage_CMD_Management 'cmdReminderCheck))
  )
)
procedure(GLTf_buildAddOpts(validateFileExistence action)
  list(
    list('validateFileExistence validateFileExistence)
    list('action action)
  )
)
