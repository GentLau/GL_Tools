;; b_file_io.il — 文件系统基础操作模块
;;
;; 职责：文件存在检查、读取、写入、删除、修改时间获取
;; 依赖：u_string.il（GLTi_strEqual），u_path.il（GLTi_pathParent）
;; 对外函数：
;;   GLTi_fileExists(path)                   — 检查文件是否存在
;;   GLTi_getFileModifiedTime(path)          — 获取文件最后修改时间
;;   GLTi_readFileContent(path)              — 读取文件全部文本
;;   GLTi_writeCmdFile(path, content)        — 写文件（递归创建父目录）
;;   GLTi_deleteCmdFile(path)                — 删除文件
;;   GLTi_ensureDirectory(dirPath)           — 递归创建目录（全局唯一实现）

;; 输入：path — 文件路径
;; 输出：(success info exists)
;;       success=t 时 exists 为 t/nil，success=nil 时 exists 为 nil
;; 功能：检查指定路径的文件是否存在（不包含目录）
procedure(GLTi_fileExists(path)
  let((result)
    when(stringp(path) path = simplifyFilename(path))
    result = errset(isFile(path) nil)
    if(result then
      result = car(result)
      list(t "" result)
    else
      list(nil "isFile signal" nil)
    )
  )
)

;; 输入：path — 文件路径
;; 输出：(success info timeString)
;;       成功时 timeString 为 "HH:MM:SS DD/MM/YY" 格式字符串；文件不存在返回 (nil "file not found" "")
;; 功能：获取文件的最后修改时间，转为 "HH:MM:SS DD/MM/YY" 格式字符串便于存储和比较
procedure(GLTi_getFileModifiedTime(path)
  let((existsResult mtimeResult tm)
    when(stringp(path) path = simplifyFilename(path))
    existsResult = GLTi_fileExists(path)
    if(car(existsResult) then
      if(caddr(existsResult) then
        mtimeResult = errset(fileTimeModified(path) nil)
        if(mtimeResult then
          mtimeResult = car(mtimeResult)
          tm = timeToTm(mtimeResult)
          list(t "" sprintf(nil "%02d:%02d:%02d %02d/%02d/%02d"
            tm->tm_hour tm->tm_min tm->tm_sec
            tm->tm_mday tm->tm_mon + 1 mod(tm->tm_year 100)))
        else
          list(nil "fileTimeModified signal" "")
        )
      else
        list(nil "file not found" "")
      )
    else
      list(nil cadr(existsResult) "")
    )
  )
)

;; 输入：path — 文件完整路径
;; 输出：(success info content)
;;       成功时 content 为文件全部文本（文件为空返回 ""）；失败返回 (nil "<reason>" "")
;; 功能：读取指定路径文件的全部文本内容
procedure(GLTi_readFileContent(path)
  let((content port readOk)
    when(stringp(path) path = simplifyFilename(path))
    content = ""
    port = nil
    readOk = errset(
      unwindProtect(
        prog((line)
          port = infile(path)
          if(port then nil else return(nil))
          while(gets(line port)
            content = strcat(content line))
          return(t)
        )
        prog(() when(port close(port)))
      )
      nil
    )
    if(readOk then
      readOk = car(readOk)
      if(readOk then list(t "" content)
        else list(nil "cannot open file" ""))
    else
      list(nil "read file failed" "")
    )
  )
)

;; 输入：path — 文件完整路径，content — 文件内容
;; 输出：(success info) — 成功 (t "")，失败 (nil "<reason>")
;; 功能：递归创建父目录后写入文件。已存在的目录不影响，权限错误会被捕获
procedure(GLTi_writeCmdFile(path content)
  prog((dirPath port writeOk createResult)
    when(stringp(path) path = simplifyFilename(path))
    dirPath = GLTi_pathParent(path)
    when(!GLTi_strEqual(dirPath "") && !GLTi_strEqual(dirPath path)
      createResult = GLTi_ensureDirectory(dirPath)
      if(car(createResult) then nil
        else return(list(nil cadr(createResult)))
      )
    )
    port = nil
    writeOk = errset(
      unwindProtect(
        prog(()
          port = outfile(path "w")
          if(port then nil else return(nil))
          fprintf(port "%s" content)
          return(t)
        )
        prog(() when(port close(port)))
      )
      nil
    )
    if(writeOk then
      writeOk = car(writeOk)
      if(writeOk then return(list(t ""))
        else return(list(nil "cannot create file")))
    else
      return(list(nil "write file failed")))
  )
)

;; 递归创建目录树（全局唯一实现）
;; 输入：dirPath — 目录路径
;; 输出：(success info) — 成功 (t "")，失败 (nil "<reason>")
;; 功能：从上到下逐级创建不存在的父目录。已存在视为成功
procedure(GLTi_ensureDirectory(dirPath)
  prog((parent ok dirResult createResult)
    when(stringp(dirPath) dirPath = simplifyFilename(dirPath))
    when(strlen(dirPath) > 1 && GLTi_strEndsWith(dirPath "/")
      dirPath = substring(dirPath 1 strlen(dirPath) - 1)
    )
    dirResult = errset(isDir(dirPath) nil)
    if(dirResult then
      dirResult = car(dirResult)
      if(dirResult then return(list(t "")) else nil)
    else
      return(list(nil "isDir signal"))
    )
    parent = GLTi_pathParent(dirPath)
    when(!GLTi_strEqual(parent "") && !GLTi_strEqual(parent dirPath)
      createResult = GLTi_ensureDirectory(parent)
      if(car(createResult) then nil
        else return(list(nil cadr(createResult)))
      )
    )
    ok = errset(createDir(dirPath) nil)
    if(ok then
      ok = car(ok)
      if(ok then return(list(t ""))
        else return(list(nil "cannot create directory")))
    else
      return(list(nil "createDir signal")))
  )
)

;; 输入：path — 文件完整路径
;; 输出：(success info) — 成功或文件不存在均返回 (t "")，权限错误返回 (nil "<reason>")
;; 功能：删除指定路径的文件。文件不存在视为成功（幂等）
procedure(GLTi_deleteCmdFile(path)
  let((result)
    when(stringp(path) path = simplifyFilename(path))
    result = errset(
      prog( ()
        deleteFile(path)
        return(t)
      )
      nil
    )
    if(result then
      list(t "")
    else
      list(nil "delete file failed")
    )
  )
)
