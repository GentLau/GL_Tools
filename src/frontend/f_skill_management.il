;; f_skill_management.il — Page2 Skill Management
;;
;; 记录结构：
;;   skillSourceDirs: ((path string) (enabled bool))
;;   skillScripts:    ((enabled bool) (name string) (path string))
;; 运行期 status 由 loadedPaths（成功）与 failedPaths（最近一次失败）派生，三态不落盘
;; 依赖：u_string.il、u_path.il、b_script.il、b_log.il、f_widget_wrappers.il

procedure(GLTf_skillValidRecords(raw)
  let((result)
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
procedure(GLTf_skillSourceDirList()
  GLTf_skillValidRecords(GLTi_assocGet('skillSourceDirs GLTv_config))
)
procedure(GLTf_skillScriptList()
  GLTf_skillValidRecords(GLTi_assocGet('skillScripts GLTv_config))
)
procedure(GLTf_skillSourceDirExists(path)
  let((found)
    foreach(d GLTf_skillSourceDirList()
      when(GLTi_strEqual(GLTi_assocGet('path d) path) found = t)
    )
    found
  )
)
procedure(GLTf_skillScriptPathExists(path scripts)
  let((found)
    foreach(s scripts
      when(GLTi_strEqual(GLTi_assocGet('path s) path) found = t)
    )
    found
  )
)

;; 通用：替换列表指定下标元素
procedure(GLTf_skillUpdateListItem(lst idx newItem)
  let((result i)
    for(i 0 length(lst) - 1
      result = cons(if(i == idx then newItem else nth(i lst)) result)
    )
    reverse(result)
  )
)

;; ---------- 源目录 ----------
procedure(GLTf_addSourceButtonCB(o_field g_scope)
  let((value normalized)
    value = GLTf_fieldRead('tabPage_Skill_Management 'sourceDirInputField)
    if(GLTi_pathNormalizeDir(value)) then
      normalized = GLTi_pathNormalizeDir(value)
      if(GLTf_skillSourceDirExists(normalized) then
        GLTf_showWarningDialog("Duplicate" "Source directory already exists.")
        GLTi_writeLog('WARN sprintf(nil "Source dir already exists: %s" normalized))
      else
        GLTv_config = GLTi_assocSet('skillSourceDirs
          append1(GLTf_skillSourceDirList()
            list(list('path normalized) list('enabled t))) GLTv_config)
        GLTf_sourceDirsReportFieldRefresh()
        GLTf_fieldSet('tabPage_Skill_Management 'sourceDirInputField "")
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
procedure(GLTf_removeSourceButtonCB(o_field g_scope)
  let((selected dirs choices selDirs newDirs)
    selected = GLTf_reportSelected('tabPage_Skill_Management 'sourceDirsReportField)
    if(selected && length(selected) > 0 then
      dirs = GLTf_skillSourceDirList()
      choices = GLTf_reportChoices('tabPage_Skill_Management 'sourceDirsReportField)
      selDirs = GLTf_selectedRecords(selected choices dirs '(path) '(1))
      newDirs = setof(d dirs
        let((found)
          found = nil
          foreach(sd selDirs
            when(GLTi_strEqual(GLTi_assocGet('path d) GLTi_assocGet('path sd)) found = t))
          !found
        )
      )
      GLTv_config = GLTi_assocSet('skillSourceDirs newDirs GLTv_config)
      GLTf_sourceDirsReportFieldRefresh()
      GLTi_writeLog('INFO sprintf(nil "Source dirs removed: %d" length(dirs) - length(newDirs)))
    else
      GLTi_writeLog('DEBUG "Source remove: no selection")
    )
  )
)
procedure(GLTf_sourceDirsReportFieldSelectionCB(fieldName selectedItems)
  let((selected)
    selected = GLTf_reportSelected('tabPage_Skill_Management 'sourceDirsReportField)
    GLTf_fieldSetEnabled('tabPage_Skill_Management 'removeSourceButton (selected && length(selected) > 0))
  )
)
procedure(GLTf_sourceDirsReportFieldDoubleClickCB(fieldName itemIndex)
  let((choices dirs rowItems path entry dirsNew)
    choices = GLTf_reportChoices('tabPage_Skill_Management 'sourceDirsReportField)
    rowItems = GLTf_selectedRecords(list(itemIndex) choices
      GLTf_skillSourceDirList() '(path) '(1))
    entry = car(rowItems)
    unless(entry
      GLTi_writeLog('DEBUG "Source dir double-click: row not found"))
    when(entry
      path = GLTi_assocGet('path entry)
      dirs = GLTf_skillSourceDirList()
      dirsNew = mapcar(lambda((d)
        if(GLTi_strEqual(GLTi_assocGet('path d) path) then
          GLTi_assocSet('enabled if(GLTi_assocGet('enabled d) then nil else t) d)
        else d)) dirs)
      GLTv_config = GLTi_assocSet('skillSourceDirs dirsNew GLTv_config)
      GLTf_sourceDirsReportFieldRefresh()
      GLTi_writeLog('INFO sprintf(nil "Source dir toggled: %s" path))
    )
  )
)
procedure(GLTf_sourceDirsReportFieldRefresh()
  let((data)
    foreach(d GLTf_skillSourceDirList()
      data = append1(data list(
        if(GLTi_assocGet('enabled d) then "v" else "x")
        GLTi_assocGet('path d)))
    )
    GLTf_reportFill('tabPage_Skill_Management 'sourceDirsReportField data)
    GLTf_fieldSetEnabled('tabPage_Skill_Management 'removeSourceButton nil)
  )
)

;; ---------- 扫描与脚本列表 ----------
procedure(GLTf_scanButtonCB(o_field g_scope)
  let((sourceDirs existingScripts selfPath result newScripts info sk msg names)
    sourceDirs = GLTf_skillSourceDirList()
    existingScripts = GLTf_skillScriptList()
    selfPath = GLTi_assocGet('loaderFilePath GLTv_bootstrap)
    result = GLTi_scanSkillScripts(sourceDirs existingScripts selfPath)
    if(car(result) then
      info = cadr(result)
      newScripts = caddr(result)
      when(newScripts
        GLTv_config = GLTi_assocSet('skillScripts append(existingScripts newScripts) GLTv_config)
      )
      GLTf_skillReportFieldRefresh()
      GLTf_skillStatusLabelRefresh(info)
      sk = GLTi_assocGet('skippedCount info)
      GLTi_writeLog('INFO sprintf(nil "Scan: scanned %d, added %d, skipped %d"
        GLTi_assocGet('scannedCount info)
        GLTi_assocGet('addedCount info)
        sk))
      when(sk && sk > 0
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
procedure(GLTf_skillStatusLabelRefresh(info)
  GLTf_fieldSet('tabPage_Skill_Management 'skillStatusLabel GLTi_assocGet('hint info))
)
procedure(GLTf_addScriptButtonCB(o_field g_scope)
  let((value scripts)
    value = GLTf_fieldRead('tabPage_Skill_Management 'scriptPathField)
    if(GLTi_pathNormalizeFile(value)) then
      value = GLTi_pathNormalizeFile(value)
      scripts = GLTf_skillScriptList()
      if(GLTf_skillScriptPathExists(value scripts) then
        GLTf_showWarningDialog("Duplicate" "Script path already exists.")
        GLTi_writeLog('WARN sprintf(nil "Script already exists: %s" value))
      else
        GLTv_config = GLTi_assocSet('skillScripts
          append1(scripts list(
            list('enabled t)
            list('name GLTi_pathBasename(value))
            list('path value))) GLTv_config)
        GLTf_skillReportFieldRefresh()
        GLTf_fieldSet('tabPage_Skill_Management 'scriptPathField "")
        GLTi_writeLog('INFO sprintf(nil "Script added: %s" value))
      )
    else
      GLTf_showWarningDialog("Invalid Path" "Invalid file path format.")
      GLTi_writeLog('WARN sprintf(nil "Script rejected: invalid path" value))
    )
  )
)
procedure(GLTf_removeScriptButtonCB(o_field g_scope)
  let((selected scripts choices selScripts newScripts)
    selected = GLTf_reportSelected('tabPage_Skill_Management 'skillReportField)
    if(selected && length(selected) > 0 then
      scripts = GLTf_skillScriptList()
      choices = GLTf_reportChoices('tabPage_Skill_Management 'skillReportField)
      selScripts = GLTf_selectedRecords(selected choices scripts '(path) '(3))
      newScripts = setof(s scripts
        let((found)
          found = nil
          foreach(ss selScripts
            when(GLTi_strEqual(GLTi_assocGet('path s) GLTi_assocGet('path ss)) found = t))
          !found
        )
      )
      GLTv_config = GLTi_assocSet('skillScripts newScripts GLTv_config)
      GLTf_skillReportFieldRefresh()
      GLTi_writeLog('INFO sprintf(nil "Scripts removed: %d" length(scripts) - length(newScripts)))
    else
      GLTi_writeLog('DEBUG "Script remove: no selection")
    )
  )
)

;; ---------- 加载 ----------
;; 更新运行期三态索引：成功路径入 loadedPaths，最近一次失败路径入 failedPaths
procedure(GLTf_skillRecordLoadResult(forceReload previousLoaded failures loaded)
  let((failedThis succeededThis failedPrev result absPath)
    failedThis = nil
    when(listp(failures)
      foreach(f failures
        when(listp(f) && stringp(car(f))
          absPath = GLTi_pathToAbsolute(car(f))
          unless(member(absPath failedThis)
            failedThis = cons(absPath failedThis)
          )
        )
      )
    )
    succeededThis = nil
    foreach(s GLTf_skillScriptList()
      when(listp(s) && GLTi_assocGet('enabled s) && stringp(GLTi_assocGet('path s))
        absPath = GLTi_pathToAbsolute(GLTi_assocGet('path s))
        when((forceReload || !member(absPath previousLoaded)) &&
             !member(absPath failedThis)
          succeededThis = cons(absPath succeededThis)
        )
      )
    )
    failedPrev = GLTi_assocGet('failedPaths GLTv_registry)
    when(!listp(failedPrev) failedPrev = nil)
    result = nil
    foreach(p failedPrev
      unless(member(p succeededThis) || member(p failedThis)
        result = append1(result p)
      )
    )
    foreach(p failedThis
      unless(member(p result)
        result = append1(result p)
      )
    )
    GLTv_registry = GLTi_assocSet('loadedPaths loaded GLTv_registry)
    GLTv_registry = GLTi_assocSet('failedPaths result GLTv_registry)
    t
  )
)

procedure(GLTf_skillLoadScripts(force action)
  let((scripts result info failures loaded previousLoaded)
    scripts = GLTf_skillScriptList()
    previousLoaded = GLTi_assocGet('loadedPaths GLTv_registry)
    result = GLTi_loadScripts(scripts force previousLoaded)
    if(car(result) then
      info = cadr(result)
      loaded = caddr(result)
      failures = GLTi_assocGet('failures info)
      GLTf_skillRecordLoadResult(force previousLoaded failures loaded)
      GLTf_skillReportFieldRefresh()
      when(failures && length(failures) > 0
        GLTf_skillShowLoadResult(action failures)
      )
      GLTi_writeLog('INFO sprintf(nil "%s: %d scripts, %d failed"
        action length(scripts) length(failures)))
    else
      GLTi_writeLog('WARN sprintf(nil "%s failed: %s" action cadr(result)))
    )
  )
)
procedure(GLTf_skillApplyButtonCB(o_field g_scope)
  GLTf_skillLoadScripts(nil "Apply")
)
procedure(GLTf_reloadAllButtonCB(o_field g_scope)
  GLTf_skillLoadScripts(t "Reload All")
)
procedure(GLTf_skillShowLoadResult(action failures)
  let((msg)
    msg = sprintf(nil "%s completed with %d failure(s):\n" action length(failures))
    foreach(f failures
      msg = strcat(msg sprintf(nil "  %s: %s\n" car(f) cadr(f)))
    )
    GLTf_showInfoDialog("Load Result" msg)
  )
)

;; ---------- 脚本报表 ----------
procedure(GLTf_skillReportFieldSelectionCB(fieldName selectedItems)
  let((selected)
    selected = GLTf_reportSelected('tabPage_Skill_Management 'skillReportField)
    GLTf_fieldSetEnabled('tabPage_Skill_Management 'removeScriptButton (selected && length(selected) > 0))
  )
)
procedure(GLTf_skillReportFieldDoubleClickCB(fieldName itemIndex)
  let((choices entry scripts scriptsNew path)
    choices = GLTf_reportChoices('tabPage_Skill_Management 'skillReportField)
    entry = car(GLTf_selectedRecords(list(itemIndex) choices
      GLTf_skillScriptList() '(path) '(3)))
    unless(entry
      GLTi_writeLog('DEBUG "Script double-click: row not found"))
    when(entry
      path = GLTi_assocGet('path entry)
      scripts = GLTf_skillScriptList()
      scriptsNew = mapcar(lambda((s)
        if(GLTi_strEqual(GLTi_assocGet('path s) path) then
          GLTi_assocSet('enabled if(GLTi_assocGet('enabled s) then nil else t) s)
        else s)) scripts)
      GLTv_config = GLTi_assocSet('skillScripts scriptsNew GLTv_config)
      GLTf_skillReportFieldRefresh()
      GLTi_writeLog('INFO sprintf(nil "Script toggled: %s" path))
    )
  )
)
procedure(GLTf_skillReportFieldRefresh()
  let((data)
    foreach(s GLTf_skillScriptList()
      data = append1(data list(
        if(GLTi_assocGet('enabled s) then "v" else "x")
        GLTi_assocGet('name s)
        GLTf_skillGetStatus(s)
        GLTi_assocGet('path s)))
    )
    GLTf_reportFill('tabPage_Skill_Management 'skillReportField data)
    GLTf_fieldSetEnabled('tabPage_Skill_Management 'removeScriptButton nil)
  )
)
procedure(GLTf_skillGetStatus(script)
  let((absPath failed loaded)
    absPath = GLTi_pathToAbsolute(GLTi_assocGet('path script))
    failed = GLTi_assocGet('failedPaths GLTv_registry)
    loaded = GLTi_assocGet('loadedPaths GLTv_registry)
    cond(
      (member(absPath failed) "failed")
      (member(absPath loaded) "loaded")
      (t "unloaded")
    )
  )
)
