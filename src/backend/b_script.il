;; b_script.il — 脚本扫描与加载
;;
;; 职责：源目录扫描、按路径去重、脚本加载（真实错误透传）
;; 依赖：u_string.il、u_path.il、b_file_io.il、b_log.il
;; 数据结构：脚本条目 ((enabled bool) (name string) (path string))
;;           loadedPaths 为本次会话已成功加载的绝对路径集合（由前端持有）

;; 输入：sourceDirs — 源目录记录列表，existingScripts — 现有脚本记录，
;;       selfPath — 工具自身路径（排除）
;; 输出：(t info newScripts)；info 含 hint/scannedCount/addedCount/skippedCount/skippedInfo
procedure(GLTi_scanSkillScripts(sourceDirs existingScripts selfPath)
  let((allFiles existingPaths newScripts skippedInfo skippedCount scannedCount addedCount)
    allFiles = nil
    existingPaths = nil
    when(!listp(sourceDirs) sourceDirs = nil)
    when(!listp(existingScripts) existingScripts = nil)
    scannedCount = 0
    skippedCount = 0
    foreach(script existingScripts
      when(listp(script)
        existingPaths = cons(GLTi_assocGet('path script) existingPaths)
      )
    )
    foreach(dir sourceDirs
      when(listp(dir) && GLTi_assocGet('enabled dir)
        let((dirPath dirFiles)
          dirPath = GLTi_pathToAbsolute(GLTi_assocGet('path dir))
          dirFiles = errset(getDirFiles(dirPath) nil)
          if(dirFiles then
            dirFiles = car(dirFiles)
            foreach(fileName dirFiles
              when(pcreMatchp("\\.il[s]?$" fileName)
                let((fullPath existsResult)
                  fullPath = GLTi_pathJoin(dirPath fileName)
                  unless(GLTi_strEqual(fullPath selfPath)
                    existsResult = GLTi_fileExists(fullPath)
                    if(car(existsResult) && caddr(existsResult) then
                      allFiles = cons(fullPath allFiles)
                      scannedCount = scannedCount + 1
                    else
                      skippedInfo = cons(list(GLTi_pathBasename(fullPath) cadr(existsResult)) skippedInfo)
                      skippedCount = skippedCount + 1
                    )
                  )
                )
              )
            )
          else
            GLTi_writeLog('DEBUG sprintf(nil "getDirFiles failed for %s" dirPath))
          )
        )
      )
    )
    newScripts = nil
    addedCount = 0
    foreach(fullPath allFiles
      if(member(fullPath existingPaths) then
        skippedInfo = cons(list(GLTi_pathBasename(fullPath) "already loaded") skippedInfo)
        skippedCount = skippedCount + 1
      else
        newScripts = cons(list(
          list('enabled t)
          list('name GLTi_pathBasename(fullPath))
          list('path fullPath)
        ) newScripts)
        existingPaths = cons(fullPath existingPaths)
        addedCount = addedCount + 1
      )
    )
    list(t
      list(
        list('hint sprintf(nil "Scanned %d, Added %d, Skipped %d"
          scannedCount addedCount skippedCount))
        list('scannedCount scannedCount)
        list('addedCount addedCount)
        list('skippedCount skippedCount)
        list('skippedInfo reverse(skippedInfo))
      )
      reverse(newScripts))
  )
)

;; 输入：scriptList — 脚本记录列表，forceReload — t 全部重载，loadedPaths — 已成功加载路径集合
;; 输出：(t info newLoadedPaths)；info = ((failures ((path reason) ...)))
;; 功能：加载已启用且未加载的脚本（或全部已启用脚本）；失败不阻断后续脚本，
;;       失败原因透传宿主真实错误信息；loadedPaths 只增不删。
procedure(GLTi_loadScripts(scriptList forceReload loadedPaths)
  let((failures newLoadedPaths path absPath enabled loadResult errInfo reason)
    failures = nil
    newLoadedPaths = loadedPaths
    when(!listp(scriptList) scriptList = nil)
    foreach(script scriptList
      enabled = if(listp(script) then GLTi_assocGet('enabled script) else nil)
      path = if(listp(script) then GLTi_assocGet('path script) else nil)
      when(enabled && stringp(path) && strlen(path) > 0
        absPath = GLTi_pathToAbsolute(path)
        if(forceReload || !member(absPath newLoadedPaths) then
          loadResult = errset(load(absPath) nil)
          errInfo = errset.errset
          if(loadResult then
            unless(member(absPath newLoadedPaths)
              newLoadedPaths = cons(absPath newLoadedPaths)
            )
            GLTi_writeLog('DEBUG sprintf(nil "Loaded: %s" absPath))
          else
            reason = if(errInfo && nth(4 errInfo) then car(nth(4 errInfo)) else "load failed")
            failures = append1(failures list(path reason))
            GLTi_writeLog('DEBUG sprintf(nil "Load failed: %s: %s" path reason))
          )
        else
          GLTi_writeLog('DEBUG sprintf(nil "Skipping: %s (already loaded)" path))
        )
      )
    )
    list(t list(list('failures failures)) newLoadedPaths)
  )
)
