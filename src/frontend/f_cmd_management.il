;; ===================================================================
;; f_cmd_management.il — Page3 CMD Management 控件模块
;;
;; 职责：模式判定、三种 Add、Run、Remove、Refresh、Transfer、menuEnabled 切换、报表回填
;; 依赖：u_string.il（GLTi_strEqual, GLTi_strTrim, GLTi_strSplitLines）
;;       u_path.il（GLTi_pathIsValid, GLTi_pathIsFileLine, GLTi_pathEnsureTrailingSlash）
;;       b_file_io.il（GLTi_getFileModifiedTime, GLTi_readFileContent, GLTi_deleteCmdFile）
;;       b_cmd.il（GLTi_addSingleFileCmd, GLTi_addMultiFileCmd, GLTi_addCommandCmd,
;;                GLTi_executeFile, GLTi_executeExpr）
;;       u_list_assoc.il（GLTi_assocGet, GLTi_assocSet）
;; 持有数据：GLTv_config.cmdSavePath、GLTv_config.cmdPresets
;; 读取变量：GLTv_config.cmdSavePath、GLTv_config.cmdPresets
;; ===================================================================

;; ===== cmdSavePathField =====

procedure(GLTf_cmdSavePathFieldChangedCB(o_field g_scope t_latestTextValue g_sourceOfChange)
  let((value savedValue)
    value = t_latestTextValue
    savedValue = GLTi_assocGet('cmdSavePath GLTv_config)
    GLTf_cmdSavePathHintLabelRefresh(value savedValue)
    t
  )
)

procedure(GLTf_cmdSavePathFieldBlurCB(o_field g_scope)
  let((value savedValue finalValue)
    value = GLTf_cmdSavePathFieldRead()
    savedValue = GLTi_assocGet('cmdSavePath GLTv_config)
    if(GLTi_pathIsValid(value) then
      finalValue = GLTi_pathEnsureTrailingSlash(value)
    else
      GLTi_writeLog('WARN sprintf(nil "CMD save path invalid, reverted to saved: %s" savedValue))
      finalValue = savedValue
    )
    GLTf_cmdSavePathFieldFill(finalValue)
    GLTf_cmdSavePathHintLabelRefresh(finalValue savedValue)
  )
)

;; ===== cmdSavePathHintLabel =====

procedure(GLTf_cmdSavePathHintLabelRefresh(value savedValue)
  let((text)
    cond(
      (GLTi_strEqual(value "")
        text = "Empty"
      )
      (GLTi_strEqual(value savedValue)
        text = if(GLTi_pathIsValid(value) then "" else "Invalid dir path format")
      )
      (GLTi_pathIsValid(value)
        text = "Save required"
      )
      (t
        text = "Invalid dir path format"
      )
    )
    GLTf_cmdSavePathHintLabelFill(text)
  )
)

;; ===== cmdNameField =====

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

;; ===== cmdReminderCheck =====

;; ===== cmdCommandField =====

procedure(GLTf_cmdCommandFieldChangedCB()
  t
)

;; ===== cmdHintLabel =====

procedure(GLTf_cmdHintLabelRefresh(message)
  GLTf_cmdHintLabelFill(message)
)

;; ===== cmdRunButton =====

procedure(GLTf_cmdRunButtonCB(o_field g_scope)
  let((content mode result)
    content = GLTf_cmdCommandFieldRead()
    if(GLTi_strEqual(GLTi_strTrim(content) "") then
      GLTf_cmdHintLabelRefresh("Command is required")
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
        GLTf_cmdHintLabelRefresh(cadr(result))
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
        GLTf_cmdHintLabelRefresh(cadr(result))
      )
    )
    )
  )
)

;; ===== cmdAddButton =====

procedure(GLTf_cmdAddButtonCB(o_field g_scope)
  prog((content mode name cmdInput opts result answer)
    content = GLTf_cmdCommandFieldRead()
    if(GLTi_strEqual(GLTi_strTrim(content) "") then
      GLTi_writeLog('WARN "CMD add rejected: empty content")
      GLTf_cmdHintLabelRefresh("Command is required")
      return(nil)
    )
    mode = GLTf_classifyCmdMode(content)
    name = GLTf_cmdNameFieldRead()
    cond(
      ((mode == 'singleFile)
        GLTi_writeLog('DEBUG sprintf(nil "CMD add (singleFile): %s" GLTi_strTrim(content)))
        cmdInput = GLTf_buildCmdInput()
        opts = GLTf_buildAddOpts(t nil)
        result = GLTi_addSingleFileCmd(GLTi_assocGet('cmdPresets GLTv_config) cmdInput opts)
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
        GLTf_cmdNameFieldFill("")
        cmdInput = GLTf_buildCmdInput()
        GLTf_cmdAddMultiFileRound(GLTi_assocGet('cmdPresets GLTv_config) cmdInput)
      )
      ((mode == 'command)
        if(GLTi_strEqual(name "") then
          GLTi_writeLog('WARN "CMD add (command) rejected: name required")
          GLTf_cmdHintLabelRefresh("Name is required")
          return(nil)
        )
        GLTi_writeLog('DEBUG sprintf(nil "CMD add (command): %s" name))
        cmdInput = GLTf_buildCmdInput()
        opts = GLTf_buildAddOpts(nil nil)
        result = GLTi_addCommandCmd(
          GLTi_assocGet('cmdSavePath GLTv_config)
          GLTi_assocGet('cmdPresets GLTv_config)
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
      GLTf_cmdPresetsReportFieldRefresh()
      GLTf_cmdHintLabelRefresh(GLTi_assocGet('hint info))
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
                GLTi_assocGet('cmdPresets GLTv_config) cmdInput opts)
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
                GLTi_assocGet('cmdPresets GLTv_config) cmdInput opts)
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
                GLTi_assocGet('cmdPresets GLTv_config) cmdInput opts)
              GLTf_cmdAddHandleSingleResult(result2 mode)
            )
          )
          unless(answer
            GLTi_writeLog('INFO "CMD add rename declined")
          )
        )
        (t
          GLTi_writeLog('WARN "CMD add failed: unexpected conflict")
          GLTf_cmdHintLabelRefresh(GLTi_assocGet('hint info))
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
    GLTf_cmdHintLabelRefresh(GLTi_assocGet('hint info))
    remaining = GLTi_assocGet('remaining info)
    ; 注：本应在此设置快速路径——全成功时 remaining 三列表全空则提前返回。
    ; 但后端 buildInfo 永远包含 remaining 键（即使子列表全空），条件永假；
    ; 且 let→prog 迁移存在回归风险，此版本暂注释。
    ; unless(remaining
    ;   return(nil)
    ; )
    fileNotFound = GLTi_assocGet('fileNotFound remaining)
    nameConflict = GLTi_assocGet('nameConflict remaining)
    pathConflict = GLTi_assocGet('pathConflict remaining)
    if(fileNotFound && length(fileNotFound) > 0 then
      answer = GLTf_askYesNoDialog("File Not Found" GLTi_assocGet('popupMessage info))
      if(answer then
        let((newContent newCmdInput result2 s2 i2 p2 rem2)
          newContent = GLTf_buildRemainingContent(fileNotFound nameConflict pathConflict)
          GLTf_cmdCommandFieldFill(newContent)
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
          GLTf_cmdHintLabelRefresh(GLTi_assocGet('hint i2))
          rem2 = GLTi_assocGet('remaining i2)
          when(rem2
            GLTf_cmdCommandFieldFill(GLTf_buildRemainingContent(
              GLTi_assocGet('fileNotFound rem2)
              GLTi_assocGet('nameConflict rem2)
              GLTi_assocGet('pathConflict rem2)))
          )
          GLTf_cmdAddShowConflictInfo(i2 rem2)
        )
      else
        GLTi_writeLog('INFO "Multi-file add retry declined")
        GLTf_cmdCommandFieldFill(GLTf_buildRemainingContent(
          fileNotFound nameConflict pathConflict))
        GLTf_cmdAddShowConflictInfo(info remaining)
      )
    else
      when(nameConflict && length(nameConflict) > 0 || pathConflict && length(pathConflict) > 0
        GLTi_writeLog('WARN sprintf(nil "Multi-file add conflicts: %d name, %d path"
          length(nameConflict) length(pathConflict)))
        GLTf_cmdCommandFieldFill(GLTf_buildRemainingContent(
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
      GLTf_cmdPresetsReportFieldRefresh()
      GLTf_cmdHintLabelRefresh(GLTi_assocGet('hint info))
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
                GLTi_assocGet('cmdSavePath GLTv_config)
                GLTi_assocGet('cmdPresets GLTv_config)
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
                GLTi_assocGet('cmdSavePath GLTv_config)
                GLTi_assocGet('cmdPresets GLTv_config)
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
          GLTf_cmdHintLabelRefresh(GLTi_assocGet('hint info))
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

;; ===== cmdRemoveButton =====

procedure(GLTf_cmdRemoveButtonCB(o_field g_scope)
  let((selected presets choices selPresets newPresets)
    selected = GLTf_cmdPresetsReportFieldReadSelectedItems()
    if(selected && length(selected) > 0 then
      presets = GLTi_assocGet('cmdPresets GLTv_config)
      choices = GLTf_cmdPresetsReportFieldGetChoices()
      selPresets = GLTf_cmdGetSelectedPresets(selected presets choices)
      newPresets = nil
      foreach(p presets
        let((found)
          found = nil
          foreach(sp selPresets when(GLTi_strEqual(nth(0 p) nth(0 sp))
            && GLTi_strEqual(nth(1 p) nth(1 sp)) found = t))
          if(found then
            when(nth(2 p) == 'cmd
              GLTi_deleteCmdFile(nth(1 p)))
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

;; ===== cmdPresetsReportField =====

;; 将 ReportField（可能已排序）的选择索引转为 presets 条目
;; 方法：从 choices 行取 name+path，回 presets 搜匹配项，排序后也正确
procedure(GLTf_cmdGetSelectedPresets(selected presets choices)
  let((result row name path)
    result = nil
    foreach(idx selected
      row = nth(idx choices)
      name = nth(2 row)
      path = nth(3 row)
      foreach(p presets
        when(GLTi_strEqual(nth(0 p) name) && GLTi_strEqual(nth(1 p) path)
          result = append1(result p))
      )
    )
    result
  )
)

procedure(GLTf_cmdPresetsReportFieldSelectionCB(fieldName selectedItems)
  let((selected hasSelection)
    selected = GLTf_cmdPresetsReportFieldReadSelectedItems()
    hasSelection = selected && length(selected) > 0
    GLTf_cmdRemoveButtonSetEnabled(hasSelection)
    GLTf_cmdTransferButtonSetEnabled(hasSelection)
    GLTf_cmdInsertToMenuButtonSetEnabled(hasSelection)
    GLTf_cmdRemoveFromMenuButtonSetEnabled(hasSelection)
  )
)

procedure(GLTf_cmdPresetsReportFieldDoubleClickCB(fieldName itemIndex)
  let((choices presets row entry name path)
    choices = GLTf_cmdPresetsReportFieldGetChoices()
    row = nth(itemIndex choices)
    unless(row
      GLTi_writeLog('DEBUG "CMD double-click: row not found")
    )
    when(row
      name = nth(2 row)
      path = nth(3 row)
      presets = GLTi_assocGet('cmdPresets GLTv_config)
      entry = nil
      foreach(p presets
        when(GLTi_strEqual(nth(0 p) name) && GLTi_strEqual(nth(1 p) path)
          entry = p))
      unless(entry
        GLTi_writeLog('WARN sprintf(nil "CMD entry not found on double-click: %s" name))
      )
      when(entry
        GLTf_cmdNameFieldFill(nth(0 entry))
        GLTf_cmdReminderCheckFill(nth(4 entry))
        if(nth(2 entry) == 'cmd then
          let((readResult)
            readResult = GLTi_readFileContent(nth(1 entry))
            if(car(readResult) then
              GLTf_cmdCommandFieldFill(caddr(readResult))
            else
              GLTi_writeLog('WARN sprintf(nil "Cannot read CMD file: %s" cadr(readResult)))
            )
          )
        else
          GLTf_cmdCommandFieldFill(nth(1 entry))
        )
        GLTi_writeLog('INFO sprintf(nil "CMD preset loaded: %s" name))
      )
    )
  )
)

procedure(GLTf_cmdPresetsReportFieldRefresh()
  let((presets data)
    presets = GLTi_assocGet('cmdPresets GLTv_config)
    data = nil
    foreach(p presets
      data = append1(data list(
        if(nth(3 p) then "v" else "x")
        if(nth(2 p) == 'cmd then "cmd" else "file")
        nth(0 p)
        nth(1 p)
        sprintf(nil "%d" nth(5 p))
        nth(6 p)
        if(nth(4 p) then "v" else "x")
      ))
    )
    GLTf_cmdPresetsReportFieldFill(data)
    GLTf_cmdRemoveButtonSetEnabled(nil)
    GLTf_cmdTransferButtonSetEnabled(nil)
    GLTf_cmdInsertToMenuButtonSetEnabled(nil)
    GLTf_cmdRemoveFromMenuButtonSetEnabled(nil)
    GLTf_cmdToggleAllButtonSetEnabled(
      length(presets) > 0
      if(GLTf_cmdAllMenuEnabled(presets) then "Remove All from Menu" else "Insert All to Menu")
    )
  )
)

procedure(GLTf_cmdAllMenuEnabled(presets)
  let((allEnabled)
    allEnabled = t
    foreach(p presets
      unless(nth(3 p)
        allEnabled = nil)
    )
    allEnabled
  )
)

;; ===== cmdRefreshButton =====

procedure(GLTf_cmdRefreshButtonCB(o_field g_scope)
  let((presets newPresets)
    presets = GLTi_assocGet('cmdPresets GLTv_config)
    newPresets = nil
    foreach(p presets
      let((mtimeResult newMtime)
        mtimeResult = GLTi_getFileModifiedTime(nth(1 p))
        unless(car(mtimeResult)
          GLTi_writeLog('DEBUG sprintf(nil "Refresh: mtime unavailable for %s" nth(1 p))))
        newMtime = if(car(mtimeResult) then caddr(mtimeResult) else nth(6 p))
        if(GLTi_strEqual(newMtime nth(6 p)) then
          newPresets = cons(p newPresets)
        else
          newPresets = cons(list(nth(0 p) nth(1 p) nth(2 p) nth(3 p) nth(4 p) 0 newMtime) newPresets)
        )
      )
    )
    GLTv_config = GLTi_assocSet('cmdPresets reverse(newPresets) GLTv_config)
    GLTf_cmdPresetsReportFieldRefresh()
    GLTi_writeLog('INFO sprintf(nil "CMD refreshed: %d entries" length(newPresets)))
  )
)

;; ===== cmdInsertToMenuButton =====

procedure(GLTf_cmdInsertToMenuButtonCB(o_field g_scope)
  let((selected presets choices selPresets newPresets)
    selected = GLTf_cmdPresetsReportFieldReadSelectedItems()
    if(selected && length(selected) > 0 then
      presets = GLTi_assocGet('cmdPresets GLTv_config)
      choices = GLTf_cmdPresetsReportFieldGetChoices()
      selPresets = GLTf_cmdGetSelectedPresets(selected presets choices)
      newPresets = nil
      foreach(p presets
        let((found)
          found = nil
          foreach(sp selPresets when(GLTi_strEqual(nth(0 p) nth(0 sp))
            && GLTi_strEqual(nth(1 p) nth(1 sp)) found = t))
          if(found then
            newPresets = cons(list(nth(0 p) nth(1 p) nth(2 p) t nth(4 p) nth(5 p) nth(6 p)) newPresets)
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

;; ===== cmdRemoveFromMenuButton =====

procedure(GLTf_cmdRemoveFromMenuButtonCB(o_field g_scope)
  let((selected presets choices selPresets newPresets)
    selected = GLTf_cmdPresetsReportFieldReadSelectedItems()
    if(selected && length(selected) > 0 then
      presets = GLTi_assocGet('cmdPresets GLTv_config)
      choices = GLTf_cmdPresetsReportFieldGetChoices()
      selPresets = GLTf_cmdGetSelectedPresets(selected presets choices)
      newPresets = nil
      foreach(p presets
        let((found)
          found = nil
          foreach(sp selPresets when(GLTi_strEqual(nth(0 p) nth(0 sp))
            && GLTi_strEqual(nth(1 p) nth(1 sp)) found = t))
          if(found then
            newPresets = cons(list(nth(0 p) nth(1 p) nth(2 p) nil nth(4 p) nth(5 p) nth(6 p)) newPresets)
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

;; ===== cmdToggleAllButton =====

procedure(GLTf_cmdToggleAllButtonCB(o_field g_scope)
  let((presets allEnabled newPresets)
    presets = GLTi_assocGet('cmdPresets GLTv_config)
    allEnabled = GLTf_cmdAllMenuEnabled(presets)
    newPresets = nil
    foreach(p presets
      newPresets = cons(list(nth(0 p) nth(1 p) nth(2 p) if(allEnabled then nil else t)
        nth(4 p) nth(5 p) nth(6 p)) newPresets)
    )
    GLTv_config = GLTi_assocSet('cmdPresets reverse(newPresets) GLTv_config)
    GLTf_cmdPresetsReportFieldRefresh()
    GLTi_writeLog('INFO sprintf(nil "CMD menu toggled: all %s"
      if(allEnabled then "disabled" else "enabled")))
  )
)

;; ===== cmdTransferButton =====

procedure(GLTf_cmdTransferButtonCB(o_field g_scope)
  let((selected presets choices selPresets newPresets scripts dups path)
    selected = GLTf_cmdPresetsReportFieldReadSelectedItems()
    if(selected && length(selected) > 0 then
      presets = GLTi_assocGet('cmdPresets GLTv_config)
      choices = GLTf_cmdPresetsReportFieldGetChoices()
      selPresets = GLTf_cmdGetSelectedPresets(selected presets choices)
      scripts = GLTi_assocGet('skillScripts GLTv_config)
      newPresets = nil
      dups = nil
      foreach(p presets
        let((found)
          found = nil
          foreach(sp selPresets when(GLTi_strEqual(nth(0 p) nth(0 sp))
            && GLTi_strEqual(nth(1 p) nth(1 sp)) found = t))
          if(found then
            path = nth(1 p)
            let((dup)
              dup = nil
              foreach(s scripts when(GLTi_strEqual(nth(3 s) path) dup = t))
              if(dup then
                dups = append1(dups nth(0 p))
                newPresets = cons(p newPresets)
              else
                scripts = append1(scripts list(t GLTi_pathBasename(path) "unloaded" path))
              )
            )
          else
            newPresets = cons(p newPresets)
          )
        )
      )
      GLTv_config = GLTi_assocSet('cmdPresets reverse(newPresets) GLTv_config)
      GLTv_config = GLTi_assocSet('skillScripts scripts GLTv_config)
      GLTf_cmdPresetsReportFieldRefresh()
      GLTf_skillReportFieldRefresh()
      GLTi_writeLog('INFO sprintf(nil "CMD transfer: %d moved, %d skipped"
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

;; ===== CMD Add 辅助函数 =====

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
    list('name GLTf_cmdNameFieldRead())
    list('content GLTf_cmdCommandFieldRead())
    list('reminderEnabled GLTf_cmdReminderCheckRead())
  )
)

procedure(GLTf_buildAddOpts(validateFileExistence action)
  list(
    list('validateFileExistence validateFileExistence)
    list('action action)
  )
)
