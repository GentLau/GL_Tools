;; ===================================================================
;; b_script.il — 脚本扫描与加载模块
;;
;; 职责：源目录扫描、脚本去重、脚本加载、加载失败信息汇总
;; 依赖：u_string.il（GLTi_strEqual）, u_path.il（GLTi_pathJoin, GLTi_pathBasename, GLTi_pathToAbsolute）
;; 对外函数：
;;   GLTi_scanSkillScripts(sourceDirs, existingScripts, selfPath) — 扫描脚本
;;   GLTi_loadScripts(scriptList, forceReload)                   — 加载脚本
;; ===================================================================

;; 输入：sourceDirs — list((path enabled), ...)，existingScripts — list((enabled name status path), ...)，
;;       selfPath — loader 自身文件路径（用于排除）
;; 输出：(success info result)
;;       info = assoc list: hint / scannedCount / addedCount / skippedCount / skippedInfo
;;       result = 新增脚本列表 list((enabled name status path), ...)
;; 功能：遍历启用源目录，收集一级 .il/.ils 文件，排除自身，按路径去重，
;;       返回新增脚本（默认 enabled=t, status="unloaded"）
procedure(GLTi_scanSkillScripts(sourceDirs existingScripts selfPath)
  let((allFiles existingPaths newScripts skippedInfo skippedCount scannedCount addedCount result)
    allFiles = nil
    existingPaths = nil
    scannedCount = 0
    skippedCount = 0
    ; 收集已有脚本的路径集合
    foreach(script existingScripts
      existingPaths = cons(nth(3 script) existingPaths)
    )
    ; 遍历启用的源目录
    foreach(dir sourceDirs
      let((dirPath enabled dirFiles)
        dirPath = nth(0 dir)
        enabled = nth(1 dir)
        when(enabled
          dirPath = GLTi_pathToAbsolute(dirPath)
          dirFiles = errset(getDirFiles(dirPath) nil)
          if(dirFiles then
            dirFiles = car(dirFiles)
            foreach(fileName dirFiles
              ; 只处理 .il / .ils 文件
              when(pcreMatchp("\\.il[s]?$" fileName)
                let((fullPath existsResult)
                  fullPath = GLTi_pathJoin(dirPath fileName)
                  ; 排除自身
                  unless(GLTi_strEqual(fullPath selfPath)
                    ; 检查是否为普通文件（通过已封装的 GLTi_fileExists）
                    existsResult = GLTi_fileExists(fullPath)
                    if(car(existsResult) && caddr(existsResult) then
                      allFiles = cons(fullPath allFiles)
                      scannedCount = scannedCount + 1
                    else
                      skippedInfo = cons(
                        list(GLTi_pathBasename(fullPath) cadr(existsResult))
                        skippedInfo)
                      skippedCount = skippedCount + 1
                    )
                  )
                )
              )
            )
          else
            GLTi_writeLog('DEBUG sprintf(nil "getDirFiles failed for %s" dirPath)))
        )
      )
    )
    ; 去重并构造脚本条目
    newScripts = nil
    addedCount = 0
    foreach(fullPath allFiles
      if(member(fullPath existingPaths) then
        skippedInfo = cons(list(GLTi_pathBasename(fullPath) "already loaded") skippedInfo)
        skippedCount = skippedCount + 1
      else
        let((name)
          name = GLTi_pathBasename(fullPath)
          newScripts = cons(list(t name "unloaded" fullPath) newScripts)
          existingPaths = cons(fullPath existingPaths)
          addedCount = addedCount + 1
        )
      )
    )
    result = reverse(newScripts)
    list(t
      list(
        list('hint
          sprintf(nil "Scanned %d, Added %d, Skipped %d"
            scannedCount addedCount skippedCount))
        list('scannedCount scannedCount)
        list('addedCount   addedCount)
        list('skippedCount skippedCount)
        list('skippedInfo (reverse skippedInfo))
      )
      result
    )
  )
)

;; 输入：scriptList — list((enabled name status path), ...)，forceReload — t 全部加载，nil 跳过 status="loaded"
;; 输出：(success info result)
;;       info = (hint failures)，failures = list((path reason), ...)
;;       result = 更新 status 后的完整脚本列表，失败时为 nil
;; 功能：遍历 enabled=t 的脚本逐条 load（forceReload=nil 时跳过已 loaded 的），
;;       成功 status→"loaded"，失败记入 failures 列表。不写盘
;; 注意：使用 load + errset 替代 loadi 以正确检测加载失败
procedure(GLTi_loadScripts(scriptList forceReload)
  let((failures updatedList path enabled status name loadResult)
    failures = nil
    updatedList = nil
    foreach(script scriptList
      enabled = nth(0 script)
      name = nth(1 script)
      status = nth(2 script)
      path = nth(3 script)
      if(enabled && (forceReload || !GLTi_strEqual(status "loaded")) then
        ; 使用 load（遇错停止并触发信号）而非 loadi（始终返回 t）
        path = GLTi_pathToAbsolute(path)
        loadResult = errset(load(path) nil)
        if(loadResult then
          GLTi_writeLog('DEBUG sprintf(nil "Loaded: %s" path))
          updatedList = append1(updatedList list(enabled name "loaded" path))
        else
          GLTi_writeLog('DEBUG sprintf(nil "Load failed: %s" path))
          updatedList = append1(updatedList list(enabled name "unloaded" path))
          failures = append1(failures list(path "load failed"))
        )
      else
        when(enabled && GLTi_strEqual(status "loaded")
          GLTi_writeLog('DEBUG sprintf(nil "Skipping: %s (already loaded)" path)))
        updatedList = append1(updatedList script)
      )
    )
    list(t
      list("" failures)
      updatedList
    )
  )
)
