;; f_basic_config.il — Page1 Basic Config 控件回调与校验
;;
;; 依赖：u_string.il、u_path.il、b_file_io.il、b_log.il、f_widget_wrappers.il
;; 持有数据：GLTv_config.cacheDir、GLTv_config.logConfig

procedure(GLTf_cacheDirDefault()
  "./cache/"
)
procedure(GLTf_cacheDirEffective()
  let((value)
    value = GLTi_assocGet('cacheDir GLTv_config)
    if(GLTi_pathNormalizeDir(value)) then
      GLTi_pathNormalizeDir(value)
    else
      GLTf_cacheDirDefault()
    )
  )
)
procedure(GLTf_logFilePathEffective()
  let((value)
    value = GLTi_assocGet('logFilePath
      GLTi_logConfigEffective(GLTi_assocGet('logConfig GLTv_config)))
    if(GLTi_pathNormalizeFile(value)) then
      GLTi_pathNormalizeFile(value)
    else
      "./GLT.log"
    )
  )
)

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
procedure(GLTf_cacheDirFieldChangedCB(o_field g_scope t_latestTextValue g_sourceOfChange)
  GLTf_pathHintRefresh('tabPage_Basic_Config 'cacheDirField 'cacheDirHintLabel
    t_latestTextValue GLTf_cacheDirEffective() "Invalid path format")
  t
)
procedure(GLTf_cacheDirFieldBlurCB(o_field g_scope)
  let((savedValue)
    savedValue = GLTf_cacheDirEffective()
    GLTf_pathFieldNormalize('tabPage_Basic_Config 'cacheDirField t)
    GLTf_pathHintRefresh('tabPage_Basic_Config 'cacheDirField 'cacheDirHintLabel
      GLTf_fieldRead('tabPage_Basic_Config 'cacheDirField) savedValue "Invalid path format")
  )
)
procedure(GLTf_logFileFieldChangedCB(o_field g_scope t_latestTextValue g_sourceOfChange)
  let((savedValue)
    savedValue = GLTf_logFilePathEffective()
    GLTf_pathHintRefresh('tabPage_Basic_Config 'logFileField 'logFileHintLabel
      t_latestTextValue savedValue "Invalid path format")
    t
  )
)
procedure(GLTf_logFileFieldBlurCB(o_field g_scope)
  let((savedValue)
    savedValue = GLTf_logFilePathEffective()
    GLTf_pathFieldNormalize('tabPage_Basic_Config 'logFileField nil)
    GLTf_pathHintRefresh('tabPage_Basic_Config 'logFileField 'logFileHintLabel
      GLTf_fieldRead('tabPage_Basic_Config 'logFileField) savedValue "Invalid path format")
  )
)
procedure(GLTf_logViewButtonCB(o_field g_scope)
  let((logPath existsResult)
    logPath = GLTf_logFilePathEffective()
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
procedure(GLTf_maxLogLinesFieldChangedCB(o_field g_scope t_latestTextValue g_sourceOfChange)
  let((value)
    value = if(stringp(t_latestTextValue) then t_latestTextValue else "")
    if(pcreMatchp("^(0|[1-9][0-9]*)$" value) then
      t
    else
      if(GLTi_strEqual(GLTi_strTrim(value) "") then
        GLTi_assocGet('maxLogLines GLTi_logConfigEffective(nil))
      else
        GLTi_writeLog('WARN sprintf(nil "Invalid maxLogLines input rejected: %s" value))
        nil
      )
    )
  )
)
