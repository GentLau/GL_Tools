;; ===================================================================
;; f_basic_config.il — Page1 Basic Config 控件模块
;;
;; 职责：路径类配置、日志类配置、View 按钮、hint label、本页控件回填与刷新
;; 依赖：u_string.il（GLTi_strEqual, GLTi_strStartsWith）
;;       u_path.il（GLTi_pathIsValid, GLTi_pathEnsureTrailingSlash）
;;       b_file_io.il（GLTi_fileExists）
;; 持有数据：GLTv_config.cacheDir、GLTv_config.logConfig
;; 读取变量：GLTv_bootstrap.configFilePath
;; ===================================================================

;; ---- configFileField（只读）----

;; ---- configFileViewButton ----

;; 检查配置文件是否存在 → 存在 view，不存在弹 Warning
procedure(GLTf_configFileViewButtonCB(o_field g_scope)
  let((path existsResult)
    path = GLTi_assocGet('configFilePath GLTv_bootstrap)
    existsResult = GLTi_fileExists(path)
    if(car(existsResult) && caddr(existsResult) then
      GLTi_writeLog('DEBUG sprintf(nil "Config file viewed: %s" path))
      GLTf_openFileView(path)
    else
      if(car(existsResult) then
        GLTi_writeLog('WARN sprintf(nil "Config file not found: %s" path))
      else
        GLTi_writeLog('ERROR sprintf(nil "Config file check failed: %s" cadr(existsResult)))
      )
      GLTf_showWarningDialog("File Not Found" sprintf(nil "Config file does not exist:\n%s" path))
    )
  )
)

;; ---- cacheDirField ----

;; 按键时校验路径并刷新 hint label
procedure(GLTf_cacheDirFieldChangedCB(o_field g_scope t_latestTextValue g_sourceOfChange)
  let((value savedValue)
    value = t_latestTextValue
    savedValue = GLTi_assocGet('cacheDir GLTv_config)
    GLTf_cacheDirHintLabelRefresh(value savedValue)
    t
  )
)

;; 失焦时合法补尾 / 写回，非法回退已保存值
procedure(GLTf_cacheDirFieldBlurCB(o_field g_scope)
  let((value savedValue finalValue)
    value = GLTf_cacheDirFieldRead()
    savedValue = GLTi_assocGet('cacheDir GLTv_config)
    if(GLTi_pathIsValid(value) then
      finalValue = GLTi_pathEnsureTrailingSlash(value)
    else
      GLTi_writeLog('WARN sprintf(nil "Cache dir invalid, reverted to saved: %s" savedValue))
      finalValue = savedValue
    )
    GLTf_cacheDirFieldFill(finalValue)
    GLTf_cacheDirHintLabelRefresh(finalValue savedValue)
  )
)

;; ---- cacheDirHintLabel ----

;; 刷新 hint label 显示
procedure(GLTf_cacheDirHintLabelRefresh(value savedValue)
  let((text)
    cond(
      (GLTi_strEqual(value "")
        text = "Empty"
      )
      (GLTi_strEqual(value savedValue)
        text = if(GLTi_pathIsValid(value) then "" else "Invalid path format")
      )
      (GLTi_pathIsValid(value)
        text = "Save required"
      )
      (t
        text = "Invalid path format"
      )
    )
    GLTf_cacheDirHintLabelFill(text)
  )
)

;; ---- logFileField / logFileHintLabel ----

;; 按键时校验路径并刷新 hint label
procedure(GLTf_logFileFieldChangedCB(o_field g_scope t_latestTextValue g_sourceOfChange)
  let((value savedValue)
    value = t_latestTextValue
    savedValue = GLTi_assocGet('logFilePath GLTi_assocGet('logConfig GLTv_config))
    GLTf_logFileHintLabelRefresh(value savedValue)
    t
  )
)

;; 失焦时合法规范化写回，非法回退
procedure(GLTf_logFileFieldBlurCB(o_field g_scope)
  let((value savedValue finalValue)
    value = GLTf_logFileFieldRead()
    savedValue = GLTi_assocGet('logFilePath GLTi_assocGet('logConfig GLTv_config))
    if(GLTi_pathIsValid(value) then
      finalValue = value
    else
      GLTi_writeLog('WARN sprintf(nil "Log file path invalid, reverted to saved: %s" savedValue))
      finalValue = savedValue
    )
    GLTf_logFileFieldFill(finalValue)
    GLTf_logFileHintLabelRefresh(finalValue savedValue)
  )
)

;; ---- logFileField / logFileHintLabel ----

procedure(GLTf_logFileHintLabelRefresh(value savedValue)
  let((text)
    cond(
      (GLTi_strEqual(value "")
        text = "Empty"
      )
      (GLTi_strEqual(value savedValue)
        text = if(GLTi_pathIsValid(value) then "" else "Invalid path format")
      )
      (GLTi_pathIsValid(value)
        text = "Save required"
      )
      (t
        text = "Invalid path format"
      )
    )
    GLTf_logFileHintLabelFill(text)
  )
)

;; ---- logViewButton ----

procedure(GLTf_logViewButtonCB(o_field g_scope)
  let((logPath existsResult)
    logPath = GLTi_assocGet('logFilePath GLTi_assocGet('logConfig GLTv_config))
    existsResult = GLTi_fileExists(logPath)
    if(car(existsResult) && caddr(existsResult) then
      GLTi_writeLog('DEBUG sprintf(nil "Log file viewed: %s" logPath))
      GLTf_openFileView(logPath)
    else
      if(car(existsResult) then
        GLTi_writeLog('WARN sprintf(nil "Log file not found: %s" logPath))
      else
        GLTi_writeLog('ERROR sprintf(nil "Log file check failed: %s" cadr(existsResult)))
      )
      GLTf_showWarningDialog("File Not Found" sprintf(nil "Log file does not exist:\n%s" logPath))
    )
  )
)

;; ---- maxLogLinesField ----

procedure(GLTf_maxLogLinesFieldChangedCB(o_field g_scope t_latestTextValue g_sourceOfChange)
  let((value)
    value = if(stringp(t_latestTextValue) then t_latestTextValue else "")
    if(pcreMatchp("^(0|[1-9][0-9]*)$" value) then
      t
    else
      if(GLTi_strEqual(GLTi_strTrim(value) "") then
        GLTi_assocGet('maxLogLines GLTi_assocGet('logConfig GLTi_assocGet('defaults GLTv_bootstrap)))
      else
        GLTi_writeLog('WARN sprintf(nil "Invalid maxLogLines input rejected: %s" value))
        nil
      )
    )
  )
)

;; 失焦时空值/非法值回退到已保存值——已废弃，ChangedCB 已覆盖此逻辑
;procedure(GLTf_maxLogLinesFieldBlurCB(o_field g_scope)
;  let((value savedValue)
;    value = GLTf_maxLogLinesFieldRead()
;    savedValue = GLTi_assocGet('maxLogLines GLTi_assocGet('logConfig GLTi_assocGet('defaults GLTv_bootstrap)))
;    if(pcreMatchp("^(0|[1-9][0-9]*)$" if(stringp(value) then value else "")) then
;      nil  ; keep valid
;    else
;      GLTf_maxLogLinesFieldFill(savedValue)
;    )
;  )
;)
