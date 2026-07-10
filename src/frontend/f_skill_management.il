;; ===================================================================
;; f_skill_management.il — Page2 Skill Management 控件模块
;;
;; 职责：源目录管理、脚本扫描、脚本增删、Apply/Reload All、loadedPaths 维护、status 派生
;; 依赖：u_string.il（GLTi_strEqual）, u_path.il（GLTi_pathIsValid, GLTi_pathEnsureTrailingSlash）
;;       b_script.il（GLTi_scanSkillScripts, GLTi_loadScripts）
;; 持有数据：GLTv_config.skillSourceDirs、GLTv_config.skillScripts、GLTv_registry.loadedPaths
;; 读取变量：GLTv_config、GLTv_registry
;; ===================================================================

;; ===== sourceDirInputField =====

; 已废弃——填写类字段无需实时拦截，Add 按钮点击时校验
;procedure(GLTf_sourceDirInputFieldChangedCB(o_field g_scope t_latestTextValue g_sourceOfChange)
;  t
;)

; 已废弃——Add 按钮内部已处理补尾斜杠和校验，Blur 无必要
;procedure(GLTf_sourceDirInputFieldBlurCB(o_field g_scope)
;  let((value)
;    value = GLTf_sourceDirInputFieldRead()
;    if(GLTi_pathIsValid(value) then
;      GLTf_sourceDirInputFieldFill(GLTi_pathEnsureTrailingSlash(value))
;    )
;  )
;)

;; ===== addSourceButton =====

procedure(GLTf_addSourceButtonCB(o_field g_scope)
  let((value normalized)
    value = GLTf_sourceDirInputFieldRead()
    if(GLTi_pathIsValid(value) then
      normalized = GLTi_pathEnsureTrailingSlash(value)
      ; 查重
      if(GLTf_skillSourceDirExists(normalized) then
        GLTf_showWarningDialog("Duplicate" "Source directory already exists.")
        GLTi_writeLog('WARN sprintf(nil "Source dir already exists: %s" normalized))
      else
        GLTv_config = GLTi_assocSet('skillSourceDirs
          append1(GLTi_assocGet('skillSourceDirs GLTv_config) list(normalized t))
          GLTv_config)
        GLTf_sourceDirsReportFieldRefresh()
        GLTf_sourceDirInputFieldFill("")
        GLTi_writeLog('INFO sprintf(nil "Source dir added: %s" normalized))
      )
    else
      if(GLTi_strEqual(GLTi_strTrim(value) "") then
        GLTf_showWarningDialog("Empty" "Source directory path is empty.")
        GLTi_writeLog('WARN "Source dir rejected: empty")
      else
        GLTf_showWarningDialog("Invalid Path" "Invalid directory path format.")
        GLTi_writeLog('WARN sprintf(nil "Source dir rejected: invalid path" value))
      )
    )
  )
)

;; 内部：将 choices 索引转为 sourceDirs 条目（排序安全）
procedure(GLTf_getSelectedSourceDirs(selected sourceDirs choices)
  let((result row path)
    result = nil
    foreach(idx selected
      row = nth(idx choices)
      path = cadr(row)
      foreach(d sourceDirs
        when(GLTi_strEqual(car(d) path)
          result = append1(result d)))
    )
    result
  )
)

;; 内部：将 choices 索引转为 skillScripts 条目（排序安全）
procedure(GLTf_getSelectedScripts(selected scripts choices)
  let((result row path)
    result = nil
    foreach(idx selected
      row = nth(idx choices)
      path = nth(3 row)
      foreach(s scripts
        when(GLTi_strEqual(nth(3 s) path)
          result = append1(result s)))
    )
    result
  )
)

;; 内部：检查源目录是否已存在
procedure(GLTf_skillSourceDirExists(path)
  let((dirs found)
    dirs = GLTi_assocGet('skillSourceDirs GLTv_config)
    found = nil
    foreach(d dirs
      when(GLTi_strEqual(car(d) path)
        found = t)
    )
    found
  )
)

;; ===== removeSourceButton =====

procedure(GLTf_removeSourceButtonCB(o_field g_scope)
  let((selected dirs choices selDirs newDirs)
    selected = GLTf_sourceDirsReportFieldReadSelectedItems()
    if(selected && length(selected) > 0 then
      dirs = GLTi_assocGet('skillSourceDirs GLTv_config)
      choices = GLTf_sourceDirsReportFieldGetChoices()
      selDirs = GLTf_getSelectedSourceDirs(selected dirs choices)
      newDirs = nil
      foreach(d dirs
        let((found)
          found = nil
          foreach(sd selDirs when(GLTi_strEqual(car(d) car(sd)) found = t))
          unless(found newDirs = cons(d newDirs))
        )
      )
      GLTv_config = GLTi_assocSet('skillSourceDirs reverse(newDirs) GLTv_config)
      GLTf_sourceDirsReportFieldRefresh()
      GLTi_writeLog('INFO sprintf(nil "Source dirs removed: %d" length(dirs) - length(newDirs)))
    else
      GLTi_writeLog('DEBUG "Source remove: no selection")
    )
  )
)

;; ===== sourceDirsReportField =====

procedure(GLTf_sourceDirsReportFieldSelectionCB(fieldName selectedItems)
  let((selected)
    selected = GLTf_sourceDirsReportFieldReadSelectedItems()
    GLTf_removeSourceButtonSetEnabled(selected && length(selected) > 0)
  )
)

procedure(GLTf_sourceDirsReportFieldDoubleClickCB(fieldName itemIndex)
  let((choices dirs row path entry idx)
    choices = GLTf_sourceDirsReportFieldGetChoices()
    row = nth(itemIndex choices)
    unless(row
      GLTi_writeLog('DEBUG "Source dir double-click: row not found"))
    when(row
      path = cadr(row)
      dirs = GLTi_assocGet('skillSourceDirs GLTv_config)
      entry = nil
      idx = 0
      foreach(d dirs
        if(GLTi_strEqual(car(d) path) then entry = d else idx = idx + 1))
      unless(entry
        GLTi_writeLog('WARN sprintf(nil "Source dir entry not found on double-click: %s" path)))
      when(entry
        GLTv_config = GLTi_assocSet('skillSourceDirs
          GLTf_skillUpdateListItem(dirs idx list(car(entry) if(cadr(entry) then nil else t)))
          GLTv_config)
        GLTf_sourceDirsReportFieldRefresh()
        GLTi_writeLog('INFO sprintf(nil "Source dir toggled: %s — %s"
          car(entry) if(cadr(entry) then "disabled" else "enabled")))
      )
    )
  )
)

procedure(GLTf_sourceDirsReportFieldRefresh()
  let((dirs data)
    dirs = GLTi_assocGet('skillSourceDirs GLTv_config)
    data = nil
    foreach(d dirs
      data = append1(data list(if(cadr(d) then "v" else "x") car(d)))
    )
    GLTf_sourceDirsReportFieldFill(data)
    GLTf_removeSourceButtonSetEnabled(nil)  ; 刷新后无选中
  )
)

;; ===== scanButton =====

procedure(GLTf_scanButtonCB(o_field g_scope)
  let((sourceDirs existingScripts selfPath result newScripts info sk msg names)
    sourceDirs = GLTi_assocGet('skillSourceDirs GLTv_config)
    existingScripts = GLTi_assocGet('skillScripts GLTv_config)
    selfPath = GLTi_assocGet('loaderFilePath GLTv_bootstrap)
    result = GLTi_scanSkillScripts(sourceDirs existingScripts selfPath)
    if(car(result) then
      info = cadr(result)
      newScripts = caddr(result)
      when(newScripts
        GLTv_config = GLTi_assocSet('skillScripts
          append(existingScripts newScripts) GLTv_config)
      )
      GLTf_skillReportFieldRefresh()
      GLTf_skillStatusLabelRefresh(info)
      GLTi_writeLog('INFO sprintf(nil "Scan: scanned %d, added %d, skipped %d"
        GLTi_assocGet('scannedCount info)
        GLTi_assocGet('addedCount info)
        GLTi_assocGet('skippedCount info)))
      ; 有跳过时弹窗列出详情
      sk = GLTi_assocGet('skippedCount info)
      when(sk > 0
        msg = sprintf(nil "Scanned: %d\nAdded: %d\nSkipped: %d"
                      GLTi_assocGet('scannedCount info)
                      GLTi_assocGet('addedCount info) sk)
        names = GLTi_assocGet('skippedInfo info)
        msg = strcat(msg "\n\nSkipped scripts:")
        foreach(n names msg = strcat(msg sprintf(nil "\n  %s — %s" car(n) cadr(n))))
        GLTf_showInfoDialog("Scan Result" msg)
      )
    else
      GLTi_writeLog('WARN sprintf(nil "Scan failed: %s" cadr(result)))
    )
  )
)

;; ===== skillStatusLabel =====

procedure(GLTf_skillStatusLabelRefresh(info)
  GLTf_skillStatusLabelFill(GLTi_assocGet('hint info))
)

;; ===== scriptPathField =====

; 已废弃——填写类字段无需实时拦截，Add 按钮点击时校验
;procedure(GLTf_scriptPathFieldChangedCB(o_field g_scope t_latestTextValue g_sourceOfChange)
;  t
;)

; 已废弃——填写类字段无需失焦校验，按钮点击时验证
;procedure(GLTf_scriptPathFieldBlurCB(o_field g_scope)
;  let((value)
;    value = GLTf_scriptPathFieldRead()
;    unless(GLTi_pathIsValid(value)
;      nil
;    )
;  )
;)

;; ===== addScriptButton =====

procedure(GLTf_addScriptButtonCB(o_field g_scope)
  let((value scripts)
    value = GLTf_scriptPathFieldRead()
    if(GLTi_pathIsValid(value) then
      scripts = GLTi_assocGet('skillScripts GLTv_config)
      ; 查重
      if(GLTf_skillScriptPathExists(value scripts) then
        GLTf_showWarningDialog("Duplicate" "Script path already exists.")
        GLTi_writeLog('WARN sprintf(nil "Script already exists: %s" value))
      else
        GLTv_config = GLTi_assocSet('skillScripts
          append1(scripts list(t GLTi_pathBasename(value) "unloaded" value))
          GLTv_config)
        GLTf_skillReportFieldRefresh()
        GLTf_scriptPathFieldFill("")
        GLTi_writeLog('INFO sprintf(nil "Script added: %s" value))
      )
    else
      GLTf_showWarningDialog("Invalid Path" "Invalid file path format.")
      GLTi_writeLog('WARN sprintf(nil "Script rejected: invalid path" value))
    )
  )
)

;; 内部：检查脚本路径是否已存在
procedure(GLTf_skillScriptPathExists(path scripts)
  let((found)
    found = nil
    foreach(s scripts
      when(GLTi_strEqual(nth(3 s) path)
        found = t)
    )
    found
  )
)

;; ===== removeScriptButton =====

procedure(GLTf_removeScriptButtonCB(o_field g_scope)
  let((selected scripts choices selScripts newScripts)
    selected = GLTf_skillReportFieldReadSelectedItems()
    if(selected && length(selected) > 0 then
      scripts = GLTi_assocGet('skillScripts GLTv_config)
      choices = GLTf_skillReportFieldGetChoices()
      selScripts = GLTf_getSelectedScripts(selected scripts choices)
      newScripts = nil
      foreach(s scripts
        let((found)
          found = nil
          foreach(ss selScripts when(GLTi_strEqual(nth(3 s) nth(3 ss)) found = t))
          unless(found newScripts = cons(s newScripts))
        )
      )
      GLTv_config = GLTi_assocSet('skillScripts reverse(newScripts) GLTv_config)
      GLTf_skillReportFieldRefresh()
      GLTi_writeLog('INFO sprintf(nil "Scripts removed: %d" length(scripts) - length(newScripts)))
    else
      GLTi_writeLog('DEBUG "Script remove: no selection")
    )
  )
)

;; ===== skillApplyButton =====

procedure(GLTf_skillApplyButtonCB(o_field g_scope)
  let((scripts result updatedScripts info failures)
    scripts = GLTi_assocGet('skillScripts GLTv_config)
    result = GLTi_loadScripts(scripts nil)
    if(car(result) then
      info = cadr(result)
      updatedScripts = caddr(result)
      GLTv_config = GLTi_assocSet('skillScripts updatedScripts GLTv_config)
      GLTf_registerLoadedPaths()
      GLTf_rebuildSkillScriptStatusFromLoadedPaths()
      GLTf_skillReportFieldRefresh()
      failures = cadr(info)
      when(failures && length(failures) > 0
        GLTf_skillShowLoadResult("Apply" failures)
      )
      GLTi_writeLog('INFO sprintf(nil "Apply: %d scripts, %d failed"
        length(scripts) length(failures)))
    else
      GLTi_writeLog('WARN sprintf(nil "Apply failed: %s" cadr(result)))
    )
  )
)

;; ===== reloadAllButton =====

procedure(GLTf_reloadAllButtonCB(o_field g_scope)
  let((scripts result updatedScripts info failures)
    scripts = GLTi_assocGet('skillScripts GLTv_config)
    result = GLTi_loadScripts(scripts t)  ; forceReload=t
    if(car(result) then
      info = cadr(result)
      updatedScripts = caddr(result)
      GLTv_config = GLTi_assocSet('skillScripts updatedScripts GLTv_config)
      GLTf_registerLoadedPaths()
      GLTf_rebuildSkillScriptStatusFromLoadedPaths()
      GLTf_skillReportFieldRefresh()
      failures = cadr(info)
      when(failures && length(failures) > 0
        GLTf_skillShowLoadResult("Reload All" failures)
      )
      GLTi_writeLog('INFO sprintf(nil "Reload All: %d scripts, %d failed"
        length(scripts) length(failures)))
    else
      GLTi_writeLog('WARN sprintf(nil "Reload All failed: %s" cadr(result)))
    )
  )
)

;; 内部：显示加载结果弹窗
procedure(GLTf_skillShowLoadResult(action failures)
  let((msg)
    msg = sprintf(nil "%s completed with %d failure(s):\n" action length(failures))
    foreach(f failures
      msg = strcat(msg sprintf(nil "  %s: %s\n" car(f) cadr(f)))
    )
    GLTf_showInfoDialog("Load Result" msg)
  )
)

;; ===== skillReportField =====

procedure(GLTf_skillReportFieldSelectionCB(fieldName selectedItems)
  let((selected)
    selected = GLTf_skillReportFieldReadSelectedItems()
    GLTf_removeScriptButtonSetEnabled(selected && length(selected) > 0)
  )
)

procedure(GLTf_skillReportFieldDoubleClickCB(fieldName itemIndex)
  let((choices scripts row path entry idx)
    choices = GLTf_skillReportFieldGetChoices()
    row = nth(itemIndex choices)
    unless(row
      GLTi_writeLog('DEBUG "Script double-click: row not found"))
    when(row
      path = nth(3 row)
      scripts = GLTi_assocGet('skillScripts GLTv_config)
      entry = nil
      idx = 0
      foreach(s scripts
        if(GLTi_strEqual(nth(3 s) path) then entry = s else idx = idx + 1))
      unless(entry
        GLTi_writeLog('WARN sprintf(nil "Script entry not found on double-click: %s" path)))
      when(entry
        GLTv_config = GLTi_assocSet('skillScripts
          GLTf_skillUpdateListItem(scripts idx
            list(if(car(entry) then nil else t) nth(1 entry) nth(2 entry) nth(3 entry)))
          GLTv_config)
        GLTf_skillReportFieldRefresh()
        GLTi_writeLog('INFO sprintf(nil "Script toggled: %s — %s"
          nth(1 entry) if(car(entry) then "disabled" else "enabled")))
      )
    )
  )
)

procedure(GLTf_skillReportFieldRefresh()
  let((scripts data)
    scripts = GLTi_assocGet('skillScripts GLTv_config)
    data = nil
    foreach(s scripts
      data = append1(data list(
        if(car(s) then "v" else "x")
        nth(1 s)
        GLTf_skillGetStatus(s)
        nth(3 s)))
    )
    GLTf_skillReportFieldFill(data)
    GLTf_removeScriptButtonSetEnabled(nil)
  )
)

;; 内部：获取脚本 loaded 状态
procedure(GLTf_skillGetStatus(script)
  let((path)
    path = nth(3 script)
    if(member(path GLTi_assocGet('loadedPaths GLTv_registry)) then "loaded" else "unloaded")
  )
)

;; 内部：更新列表中指定位置的元素
procedure(GLTf_skillUpdateListItem(lst idx newItem)
  let((result i)
    result = nil
    for(i 0 length(lst) - 1
      result = cons(if(i == idx then newItem else nth(i lst)) result)
    )
    reverse(result)
  )
)

;; ===== loadedPaths 维护 =====

procedure(GLTf_registerLoadedPaths()
  let((scripts)
    scripts = GLTi_assocGet('skillScripts GLTv_config)
    foreach(s scripts
      when(GLTi_strEqual(nth(2 s) "loaded")
        let((paths)
          paths = GLTi_assocGet('loadedPaths GLTv_registry)
          unless(member(nth(3 s) paths)
            GLTv_registry = GLTi_assocSet('loadedPaths cons(nth(3 s) paths) GLTv_registry)
            GLTi_writeLog('DEBUG sprintf(nil "Registering path: %s" nth(3 s)))
          )
        )
      )
    )
  )
)

procedure(GLTf_rebuildSkillScriptStatusFromLoadedPaths()
  let((scripts newScripts)
    scripts = GLTi_assocGet('skillScripts GLTv_config)
    newScripts = nil
    foreach(s scripts
      newScripts = cons(list(car(s) nth(1 s)
        if(member(nth(3 s) GLTi_assocGet('loadedPaths GLTv_registry)) then "loaded" else "unloaded")
        nth(3 s)) newScripts)
    )
    GLTv_config = GLTi_assocSet('skillScripts reverse(newScripts) GLTv_config)
  )
)
