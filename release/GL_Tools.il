;; ========== frontend/f_globals.il ==========
;; f_globals.il — 前端全局变量声明
;;
;; 职责：声明并初始化全部 GLTv_* 全局变量（14 个）
;; 依赖：无
;; 说明：本文件仅做变量声明与初始值设定，具体赋值由各前端模块完成

;; 8.0 Version — 软件版本号（全局常量，不落盘）
GLTv_version = "V1.1.0"

;; 8.1 Bootstrap — 启动环境（启动时一次性写入，之后全文件只读）
GLTv_bootstrap = nil
GLTv_initDone = nil

;; 8.2 Config — 当前配置（所有持久化信息的内存载体）
GLTv_config = nil

;; 8.3 Window — 窗口运行时
GLTv_windowForm = nil
GLTv_doneInProgress = nil
GLTv_configSnapshot = nil
GLTv_pendingDeleteFiles = nil

;; 8.4 Registry — 注册表（内存索引，不落盘）
GLTv_registry = list(
  list('menuItems list(
    list('system   nil)
    list('cmd      nil)
    list('plugins  nil)
  ))
  list('loadedPaths nil)
  list('failedPaths nil)
)

;; 8.5 Log — 日志计数器（内存状态，不落盘）
GLTv_logLineCount = nil

;; 8.6 Menu — 菜单控件
GLTv_menu = nil
GLTv_menuDirty = nil

;; 8.7 LitePlugin — 轻量插件
unless(boundp('GLTv_litePluginForms)
  GLTv_litePluginForms = makeTable("litePluginForms" nil)
)

;; 8.8 BuiltinPlugins — 声明式内置插件元数据与运行期激活表
GLTv_builtinPlugins = nil
GLTv_builtinActive = nil

;; ========== utils/u_string.il ==========
;; u_string.il — 字符串处理小接口
;;
;; 职责：提供无状态的字符串基础操作
;; 依赖：无
;; 对外函数：
;;   GLTi_strEqual(a, b)               — 字符串相等判断
;;   GLTi_strTrim(text)                — 去首尾空白
;;   GLTi_strSplitLines(text)          — 按换行拆分
;;   GLTi_strStartsWith(text, prefix)  — 前缀判断
;;   GLTi_strEndsWith(text, suffix)    — 后缀判断
;;   GLTi_strIsValidName(name)         — 名称字符合法性检查
;;   GLTi_strSplitBy(text separator)   — 按精确分隔符拆分字符串

;; 输入：a, b — 两个待比较的值
;; 输出：t 或 nil
;; 功能：安全比较两个值是否相等。非字符串值转为空字符串后比较
procedure(GLTi_strEqual(a b)
  let((left right)
    left = if(stringp(a) then a else "")
    right = if(stringp(b) then b else "")
    equal(left right)
  )
)

;; 输入：text — 待处理字符串
;; 输出：去除首尾空白后的字符串
;; 功能：去掉字符串开头和结尾的所有空白字符（空格、制表符等）
procedure(GLTi_strTrim(text)
  let((str)
    str = if(stringp(text) then text else "")
    pcreReplace(pcreCompile("^\\s+|\\s+$") str "" 0)
  )
)

;; 输入：text — 待拆分字符串
;; 输出：行列表 list(string, ...)，空字符串返回 nil
;; 功能：按换行符（\n 或 \r\n）拆分文本，忽略空行
procedure(GLTi_strSplitLines(text)
  let((lines current ch i len)
    lines = nil
    current = ""
    if(stringp(text) then
      len = strlen(text)
      for(i 1 len
        ch = substring(text i 1)
        if(ch == "\n" then
          when(!GLTi_strEqual(current "")
            lines = append1(lines current)
            current = ""
          )
        else
          unless(ch == "\r"
            current = strcat(current ch)
          )
        )
      )
      when(!GLTi_strEqual(current "")
        lines = append1(lines current)
      )
    )
    lines
  )
)

;; 输入：text — 待检查字符串，prefix — 前缀字符串
;; 输出：t 或 nil
;; 功能：判断 text 是否以 prefix 开头
procedure(GLTi_strStartsWith(text prefix)
  let((textStr prefixStr textLen prefixLen)
    textStr = if(stringp(text) then text else "")
    prefixStr = if(stringp(prefix) then prefix else "")
    textLen = strlen(textStr)
    prefixLen = strlen(prefixStr)
    cond(
      ((prefixLen == 0) t)
      ((textLen < prefixLen) nil)
      (t
        GLTi_strEqual(substring(textStr 1 prefixLen) prefixStr)
      )
    )
  )
)

;; 输入：text — 待检查字符串，suffix — 后缀字符串
;; 输出：t 或 nil
;; 功能：判断 text 是否以 suffix 结尾
procedure(GLTi_strEndsWith(text suffix)
  let((textStr suffixStr textLen suffixLen startPos)
    textStr = if(stringp(text) then text else "")
    suffixStr = if(stringp(suffix) then suffix else "")
    textLen = strlen(textStr)
    suffixLen = strlen(suffixStr)
    cond(
      ((suffixLen == 0) t)
      ((textLen < suffixLen) nil)
      (t
        startPos = textLen - suffixLen + 1
        GLTi_strEqual(substring(textStr startPos suffixLen) suffixStr)
      )
    )
  )
)

;; 输入：name — 待检查的名称字符串
;; 输出：t 或 nil
;; 功能：检查名称是否仅包含合法字符（字母A-Za-z、数字0-9、下划线_、连字符-）
;;       空字符串返回 nil
procedure(GLTi_strIsValidName(name)
  let((str)
    str = if(stringp(name) then name else "")
    if(GLTi_strEqual(str "") then
      nil
    else
      pcreMatchp("^[A-Za-z0-9_-]+$" str)
    )
  )
)

;; 输入：text     — 待拆分字符串
;;       separator — 分隔符字符串（精确匹配）
;; 输出：list(string, ...)，空字符串或非字符串输入返回 nil
;; 功能：按分隔符精确拆分字符串，与 GLTi_strSplitLines 类似但支持任意分隔符。
;;       不跳过空段（调用方按需处理）。
procedure(GLTi_strSplitBy(text separator)
  let((result current textStr sepStr textLen sepLen i)
    result = nil
    current = ""
    textStr = if(stringp(text) then text else "")
    sepStr = if(stringp(separator) then separator else "")
    textLen = strlen(textStr)
    sepLen = strlen(sepStr)
    if(sepLen == 0 || textLen == 0 then
      if(textLen > 0 then list(textStr) else nil)
    else
      i = 1
      while(i <= textLen
        if(i + sepLen - 1 <= textLen && GLTi_strEqual(substring(textStr i sepLen) sepStr) then
          result = append1(result current)
          current = ""
          i = i + sepLen
        else
          current = strcat(current substring(textStr i 1))
          i = i + 1
        )
      )
      result = append1(result current)
      result
    )
  )
)

;; ========== utils/u_path.il ==========
;; u_path.il — 路径处理小接口
;;
;; 职责：提供无状态的路径形态守卫与原生路径身份比较
;; 说明：所有路径解析统一交由宿主 CIW / 操作系统原生函数（simplifyFilename 等），
;;       本模块不再以配置文件目录为基准重算相对路径，也不设置 .. / ~ / 环境变量禁令。
;; 依赖：u_string.il（GLTi_strEqual, GLTi_strStartsWith, GLTi_strEndsWith, GLTi_strTrim）
;; 对外函数：
;;   GLTi_pathNormalizeDir(path)          — 去空白、非空守卫并补尾随 /
;;   GLTi_pathNormalizeFile(path)         — 去空白、非空且不得以 / 结尾
;;   GLTi_pathEnsureTrailingSlash(dirPath) — 目录路径补尾 /
;;   GLTi_pathIsFileLine(line)            — 判定单行是否为可执行 .il/.ils 文件行
;;   GLTi_pathJoin(dir, name)             — 路径拼接
;;   GLTi_pathParent(path)                — 提取父目录
;;   GLTi_pathBasename(path)              — 提取文件名
;;   GLTi_pathStripExt(path)              — 去 .il/.ils 后缀
;;   GLTi_pathSame(pathA, pathB)          — 调用 CIW 原生 simplifyFilename 判定同一路径

;; 输入：path — 目录路径字符串
;; 输出：去首尾空白且保证尾随 / 的路径字符串；空/非字符串返回 nil
procedure(GLTi_pathNormalizeDir(path)
  let((str)
    if(stringp(path) then
      str = GLTi_strTrim(path)
      if(GLTi_strEqual(str "") then nil else GLTi_pathEnsureTrailingSlash(str))
    else
      nil
    )
  )
)

;; 输入：path — 文件路径字符串
;; 输出：去首尾空白且不以 / 结尾的路径字符串；空/非字符串/尾随 / 返回 nil
procedure(GLTi_pathNormalizeFile(path)
  let((str)
    if(stringp(path) then
      str = GLTi_strTrim(path)
      if(GLTi_strEqual(str "") || GLTi_strEndsWith(str "/") then nil else str)
    else
      nil
    )
  )
)

;; 输入：dirPath — 目录路径字符串
;; 输出：以 / 结尾的路径字符串
procedure(GLTi_pathEnsureTrailingSlash(dirPath)
  cond(
    (GLTi_strEqual(dirPath "") "")
    (GLTi_strEndsWith(dirPath "/") dirPath)
    (t strcat(dirPath "/"))
  )
)

;; 输入：line — 单行文本
;; 输出：t 或 nil
;; 功能：判定一行是否为可执行文件行：去首尾空白后非空、不含空白、
;;       不以 / 结尾且以 .il/.ils 结尾（路径其余形态交由 CIW 原生解析）
procedure(GLTi_pathIsFileLine(line)
  let((str)
    str = if(stringp(line) then GLTi_strTrim(line) else "")
    if(!GLTi_strEqual(str "") &&
       !pcreMatchp("\\s" str) &&
       !GLTi_strEndsWith(str "/") &&
       (GLTi_strEndsWith(str ".il") || GLTi_strEndsWith(str ".ils")) then
      t
    else
      nil
    )
  )
)

;; 输入：dir — 目录路径，name — 文件名
;; 输出：拼接后的路径字符串
;; 功能：若 dir 不以 / 结尾则自动补上
procedure(GLTi_pathJoin(dir name)
  cond(
    (GLTi_strEqual(dir "") name)
    (GLTi_strEqual(name "") dir)
    (GLTi_strEndsWith(dir "/") strcat(dir name))
    (t strcat(dir "/" name))
  )
)

;; 输入：path — 文件路径字符串
;; 输出：去掉最后一段文件名后的父目录（无尾随 / 时返回原父路径形式）
;; 功能：统一替换各模块手写的正则父路径提取
procedure(GLTi_pathParent(path)
  let((p)
    p = if(stringp(path) then path else "")
    if(GLTi_strEndsWith(p "/") then
      pcreReplace(pcreCompile("/+$") p "" 0)
    else
      pcreReplace(pcreCompile("/[^/]+$") p "" 0)
    )
  )
)

;; 输入：path — 完整文件路径
;; 输出：文件名（不含目录部分）
;; 功能：从完整路径中提取最后一个 / 之后的部分作为文件名。
;;       无 / 则返回原路径；以 / 结尾则返回 ""
procedure(GLTi_pathBasename(path)
  cond(
    (GLTi_strEqual(path "") "")
    (GLTi_strEndsWith(path "/") "")
    (t pcreReplace(pcreCompile(".*/") path "" 0))
  )
)

;; 输入：path — 文件名或路径
;; 输出：去掉 .il 或 .ils 后缀的名称；无后缀则原样返回
;; 功能：从文件名中剥离 .il 或 .ils 扩展名
procedure(GLTi_pathStripExt(path)
  let((len)
    len = strlen(path)
    cond(
      (GLTi_strEndsWith(path ".ils") substring(path 1 len - 4))
      (GLTi_strEndsWith(path ".il") substring(path 1 len - 3))
      (t path)
    )
  )
)

;; 输入：pathA / pathB — 两个路径字符串
;; 输出：t / nil
;; 功能：通过宿主 CIW 原生 simplifyFilename 解析后比较身份；
;;       ./a.il 与 a.il、相对与绝对路径指向同一文件时视为相同
procedure(GLTi_pathSame(pathA pathB)
  if(stringp(pathA) && stringp(pathB) &&
     strlen(GLTi_strTrim(pathA)) > 0 && strlen(GLTi_strTrim(pathB)) > 0 then
    GLTi_strEqual(simplifyFilename(GLTi_strTrim(pathA))
                  simplifyFilename(GLTi_strTrim(pathB)))
  else
    nil
  )
)

;; ========== utils/u_list_assoc.il ==========
;; u_list_assoc.il — 列表与关联表小接口
;;
;; 职责：提供无状态的列表与关联表基础操作
;; 依赖：无
;; 对外函数：
;;   GLTi_listUniqueBy(list, keyFn)       — 按 key 去重
;;   GLTi_deepCopy(value)                 — 纯列表结构深拷贝
;;   GLTi_assocGet(key, alist)            — 读取 assoc 值
;;   GLTi_assocSet(key, value, alist)     — 更新 assoc 值

;; 输入：list — 原列表，keyFn — 键提取函数（接受一个元素，返回键值）
;; 输出：按 key 去重后的新列表（保留首次出现的元素）
;; 功能：去除列表中 key 重复的元素，保持原始顺序
procedure(GLTi_listUniqueBy(list keyFn)
  let((seen result k)
    seen = nil
    result = nil
    foreach(item list
      k = funcall(keyFn item)
      unless(member(k seen)
        seen = cons(k seen)
        result = append1(result item)
      )
    )
    result
  )
)

;; 输入：value — 任意纯列表结构（字符串/数字/符号等原子共享）
;; 输出：递归复制所有列表节点后的新结构
;; 功能：为窗口快照等场景提供深拷贝，避免后续对配置列表的修改污染快照
procedure(GLTi_deepCopy(value)
  if(listp(value) then
    let((result)
      foreach(item value
        result = append1(result GLTi_deepCopy(item))
      )
      result
    )
  else
    value
  )
)

;; 输入：key — 查找键，alist — assoc 列表 list((key value), ...)
;; 输出：找到返回 value，未找到返回 nil
;; 功能：在 assoc 列表中按 key 查找对应 value
procedure(GLTi_assocGet(key alist)
  let((entry)
    entry = assoc(key alist)
    if(entry then cadr(entry) else nil)
  )
)

;; 输入：key — 键，value — 新值，alist — assoc 列表
;; 输出：更新后的新 assoc 列表（不修改原列表）
;; 功能：若 key 已存在则替换 value，否则追加 (key value) 条目
procedure(GLTi_assocSet(key value alist)
  let((entry result)
    entry = assoc(key alist)
    if(entry then
      result = nil
      foreach(e alist
        if(equal(car(e) key) then
          result = append1(result list(key value))
        else
          result = append1(result e)
        )
      )
      result
    else
      append1(alist list(key value))
    )
  )
)

;; ========== backend/b_file_io.il ==========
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

;; ========== backend/b_log.il ==========
;; b_log.il — 日志输出模块
;;
;; 职责：日志默认值归并、格式化、CIW/文件双通道输出、append 写入 + rename 轮转
;; 依赖：u_string.il、u_list_assoc.il、u_path.il
;; 特许访问：GLTv_config.logConfig；读写全局：GLTv_logLineCount
;; 对外函数：GLTi_logConfigEffective(raw) — 合并默认值并校验日志子键
;;           GLTi_writeLog(level, msg) — 写日志

procedure(GLTi_logDefaultConfig()
  list(
    list('GLT_debug nil)
    list('logFilePath "./GLT.log")
    list('logToFile t)
    list('logToCIW t)
    list('maxLogLines 500)
  )
)

;; 消费端归并：缺键/类型不匹配回退默认值，未知子键保留
procedure(GLTi_logConfigEffective(raw)
  let((merged entry key val)
    merged = GLTi_logDefaultConfig()
    when(listp(raw)
      foreach(entry raw
        when(listp(entry) && length(entry) >= 2
          key = car(entry)
          val = cadr(entry)
          cond(
            ((key == 'GLT_debug)
              when(eq(val t) || eq(val nil)
                merged = GLTi_assocSet('GLT_debug val merged)
              )
            )
            ((key == 'logFilePath)
              when(stringp(val)
                merged = GLTi_assocSet('logFilePath val merged)
              )
            )
            ((key == 'logToFile)
              when(eq(val t) || eq(val nil)
                merged = GLTi_assocSet('logToFile val merged)
              )
            )
            ((key == 'logToCIW)
              when(eq(val t) || eq(val nil)
                merged = GLTi_assocSet('logToCIW val merged)
              )
            )
            ((key == 'maxLogLines)
              cond(
                (fixp(val) && val >= 0
                  merged = GLTi_assocSet('maxLogLines val merged)
                )
                (stringp(val) && pcreMatchp("^(0|[1-9][0-9]*)$" val)
                  merged = GLTi_assocSet('maxLogLines atoi(val) merged)
                )
              )
            )
            (t
              merged = GLTi_assocSet(key val merged)
            )
          )
        )
      )
    )
    merged
  )
)

;; 输入：level — 'ERROR / 'WARN / 'INFO / 'DEBUG，msg — 日志内容字符串
;; 输出：(success info) — 成功 (t "")，失败 (nil "<reason>")
;; 功能：
;;   1. DEBUG 快速路径：level='DEBUG 且 debug 开关关 → 立刻返回成功
;;   2. 格式化日志行（含时间戳和级别前缀）
;;   3. 按配置输出到 CIW 和/或文件
;;   4. 追加模式写入 O(1)，maxLogLines 满时 rename 轮转（.bak）
;; 特许直接读取全局变量 GLTv_config 的 logConfig 子结构
procedure(GLTi_writeLog(level msg)
  prog((logSub logToFile logToCIW logFilePath maxLines debug
       timestamp formatted)
    ; ── 1. 读配置 ──
    logSub = GLTi_logConfigEffective(GLTi_assocGet('logConfig GLTv_config))
    logToFile   = GLTi_assocGet('logToFile logSub)
    logToCIW    = GLTi_assocGet('logToCIW logSub)
    logFilePath = GLTi_assocGet('logFilePath logSub)
    when(stringp(logFilePath) && strlen(GLTi_strTrim(logFilePath)) > 0
      logFilePath = simplifyFilename(logFilePath)
    )
    maxLines    = GLTi_assocGet('maxLogLines logSub)
    debug       = GLTi_assocGet('GLT_debug logSub)

    ; ── 2. DEBUG 快速路径 ──
    when(level == 'DEBUG && !debug
      return(list(t ""))
    )

    ; ── 3. 格式化 ──
    timestamp = getCurrentTime()
    formatted = sprintf(nil "[%s][%s] %s\n" timestamp level msg)

    ; ── 4. CIW 输出 ──
    when(logToCIW
      printf("%s" formatted)
    )

    ; ── 5. 文件输出 ──
    when(logToFile && !GLTi_strEqual(logFilePath "")
      ; 5a. 首次惰性计数
      unless(GLTv_logLineCount
        GLTv_logLineCount = 0
        let((countOk p)
          p = nil
          countOk = errset(
            unwindProtect(
              prog((line)
                p = infile(logFilePath)
                when(p
                  while(gets(line p)
                    GLTv_logLineCount = GLTv_logLineCount + 1))
                return(t)
              )
              prog(() when(p close(p)))
            )
            nil
          )
          if(countOk then
            countOk = car(countOk)
            if(countOk then nil
              else
                printf("*WARN* GLT_log: cannot count lines, starting at 0\n")
                GLTv_logLineCount = 0
            )
          else
            printf("*WARN* GLT_log: cannot count lines, starting at 0\n")
            GLTv_logLineCount = 0
          )
        )
      )
      ; 5b. 轮转（先于追加：确保轮转后outfile立即创建新文件）
      when(maxLines > 0 && GLTv_logLineCount >= maxLines
        let((bakPath rotateOk)
          bakPath = strcat(logFilePath ".bak")
          rotateOk = errset(
            prog(()
              deleteFile(bakPath)
              renameFile(logFilePath bakPath)
              GLTv_logLineCount = 0
              return(t)
            )
            nil
          )
          if(rotateOk then
            rotateOk = car(rotateOk)
            if(rotateOk then nil
              else printf("*WARN* GLT_log: rotation failed\n"))
          else
            printf("*WARN* GLT_log: rotation failed\n"))
        )
      )
      ; 5c. 追加一行（outfile "a" 自动创建文件，轮转后文件立即可用）
      let((writeOk port)
        port = nil
        writeOk = errset(
          unwindProtect(
            prog(()
              port = outfile(logFilePath "a")
              fprintf(port "%s" formatted)
              GLTv_logLineCount = GLTv_logLineCount + 1
              return(t)
            )
            prog(() when(port close(port)))
          )
          nil
        )
        if(writeOk then
          writeOk = car(writeOk)
          if(writeOk then nil
            else printf("*ERROR* GLT_log: cannot open log file\n"))
        else
          printf("*ERROR* GLT_log: file write failed\n"))
      )
    )
    return(list(t ""))
  )
)

;; ========== backend/b_script.il ==========
;; b_script.il — 脚本扫描与加载
;;
;; 职责：源目录扫描、按路径去重、脚本加载（真实错误透传）
;; 依赖：u_string.il、u_path.il、b_file_io.il、b_log.il
;; 数据结构：脚本条目 ((enabled bool) (name string) (path string))
;;           loadedPaths 为本次会话已成功加载的路径身份集合（经 CIW 原生 simplifyFilename 规范化，由前端持有）

;; 输入：sourceDirs — 源目录记录列表，existingScripts — 现有脚本记录，
;;       selfPath — 工具自身路径（排除）
;; 输出：(t info newScripts)；info 含 hint/scannedCount/addedCount/skippedCount/skippedInfo
procedure(GLTi_scanSkillScripts(sourceDirs existingScripts selfPath)
  let((allFiles existingPaths newScripts skippedInfo skippedCount scannedCount addedCount
       selfKey)
    allFiles = nil
    existingPaths = nil
    when(!listp(sourceDirs) sourceDirs = nil)
    when(!listp(existingScripts) existingScripts = nil)
    scannedCount = 0
    skippedCount = 0
    selfKey = if(stringp(selfPath) && strlen(GLTi_strTrim(selfPath)) > 0 then
      simplifyFilename(selfPath)
    else
      nil
    )
    foreach(script existingScripts
      when(listp(script)
        let((scriptPath)
          scriptPath = GLTi_assocGet('path script)
          when(stringp(scriptPath) && strlen(GLTi_strTrim(scriptPath)) > 0
            existingPaths = cons(simplifyFilename(scriptPath) existingPaths)
          )
        )
      )
    )
    foreach(dir sourceDirs
      when(listp(dir) && GLTi_assocGet('enabled dir)
        let((dirPath dirFiles)
          dirPath = GLTi_pathNormalizeDir(GLTi_assocGet('path dir))
          when(dirPath
            dirFiles = errset(getDirFiles(simplifyFilename(dirPath)) nil)
            if(dirFiles then
              dirFiles = car(dirFiles)
              foreach(fileName dirFiles
                when(pcreMatchp("\\.il[s]?$" fileName)
                  let((fullPath existsResult fullKey)
                    fullPath = GLTi_pathJoin(dirPath fileName)
                    fullKey = simplifyFilename(fullPath)
                    unless(selfKey && GLTi_strEqual(fullKey selfKey)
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
    )
    newScripts = nil
    addedCount = 0
    foreach(fullPath allFiles
      let((fullKey)
        fullKey = simplifyFilename(fullPath)
        if(member(fullKey existingPaths) then
          skippedInfo = cons(list(GLTi_pathBasename(fullPath) "already loaded") skippedInfo)
          skippedCount = skippedCount + 1
        else
          newScripts = cons(list(
            list('enabled t)
            list('name GLTi_pathBasename(fullPath))
            list('path fullPath)
          ) newScripts)
          existingPaths = cons(fullKey existingPaths)
          addedCount = addedCount + 1
        )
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
      when(enabled && stringp(path) && strlen(GLTi_strTrim(path)) > 0
        absPath = simplifyFilename(path)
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

;; ========== backend/b_persistence.il ==========
;; b_persistence.il — 通用 S-expression KV 持久化引擎
;;
;; 职责：为任意 (key value) 配置文件提供统一的读取、类型校验、序列化与原子落盘；
;;       不绑定业务键，未知键原样保留。主配置与 GLT_registry.dat 共用本引擎但物理分文件。
;; 依赖：u_string.il、u_list_assoc.il、u_path.il、b_file_io.il

;; 输入：filePath — S-expression 文件，label — 错误信息标签
;; 输出：(success info)
;; 功能：字符串/转义/注释感知的括号配对预检
procedure(GLTi_kvPrecheckSyntax(filePath label)
  prog((port readResult)
    when(stringp(filePath) && strlen(GLTi_strTrim(filePath)) > 0
      filePath = simplifyFilename(filePath)
    )
    port = nil
    readResult = errset(
      unwindProtect(
        prog((line idx len ch parenDepth inString escaped)
          port = infile(filePath)
          unless(port return(list(nil sprintf(nil "cannot open %s file" label))))
          parenDepth = 0
          inString = nil
          escaped = nil
          while(gets(line port)
            len = strlen(line)
            for(idx 1 len
              ch = substring(line idx 1)
              cond(
                (inString
                  cond(
                    (escaped escaped = nil)
                    ((ch == "\\") escaped = t)
                    ((ch == "\"") inString = nil)
                  )
                )
                ((ch == ";") idx = len + 1)
                ((ch == "\"") inString = t)
                ((ch == "(") parenDepth = parenDepth + 1)
                ((ch == ")")
                  parenDepth = parenDepth - 1
                  when(parenDepth < 0
                    return(list(nil sprintf(nil "%s syntax error" label)))
                  )
                )
              )
            )
          )
          if(inString then
            return(list(nil sprintf(nil "%s syntax error" label)))
          )
          return(if(parenDepth == 0 then list(t "")
            else list(nil sprintf(nil "%s syntax error" label))))
        )
        prog(() when(port close(port)))
      )
      nil
    )
    if(readResult then
      return(car(readResult))
    else
      return(list(nil sprintf(nil "%s syntax check failed" label)))
    )
  )
)

;; 可序列化值白名单：string/integer/float/bool/symbol 及递归纯 list
procedure(GLTi_kvValueValid(value)
  cond(
    (stringp(value) t)
    (numberp(value) t)
    (symbolp(value) t)
    (null(value) t)
    (listp(value)
      GLTi_kvValueValid(car(value)) &&
      GLTi_kvValueValid(cdr(value))
    )
    (t nil)
  )
)

;; 顶层 key：symbol 或非空字符串
procedure(GLTi_kvKeyValid(key)
  cond(
    (stringp(key) strlen(GLTi_strTrim(key)) > 0)
    (symbolp(key) t)
    (t nil)
  )
)

;; 输入：filePath — KV 文件路径，label — 错误信息标签
;; 输出：(success info entries)；不存在/为空返回 (t "" nil)
;; 功能：读取顶层 (key value) 表，保留全部键值与顺序；语法/结构错误返回可读原因
procedure(GLTi_kvLoad(filePath label)
  prog((existsResult syntaxResult port readResult entries expr key val)
    when(stringp(filePath) && strlen(GLTi_strTrim(filePath)) > 0
      filePath = simplifyFilename(filePath)
    )
    existsResult = GLTi_fileExists(filePath)
    unless(car(existsResult)
      return(list(nil cadr(existsResult) nil))
    )
    unless(caddr(existsResult)
      return(list(t "" nil))
    )
    syntaxResult = GLTi_kvPrecheckSyntax(filePath label)
    unless(car(syntaxResult)
      return(list(nil cadr(syntaxResult) nil))
    )
    port = nil
    entries = nil
    readResult = errset(
      unwindProtect(
        prog(()
          port = infile(filePath)
          unless(port return(list(nil sprintf(nil "cannot open %s file" label) nil)))
          while(t
            expr = read(port)
            cond(
              (null(expr) return(t))
              (expr == t nil)
              (t
                unless(listp(expr) && length(expr) == 2
                  return(list(nil sprintf(nil "%s syntax error: entry must be (key value)" label) nil))
                )
                key = car(expr)
                val = cadr(expr)
                unless(GLTi_kvKeyValid(key)
                  return(list(nil sprintf(nil "%s syntax error: invalid key" label) nil))
                )
                unless(GLTi_kvValueValid(val)
                  return(list(nil sprintf(nil "%s syntax error: unsupported value type" label) nil))
                )
                entries = append1(entries list(key val))
              )
            )
          )
        )
        prog(() when(port close(port)))
      )
      nil
    )
    if(readResult then
      readResult = car(readResult)
      if(readResult == t then
        return(list(t "" entries))
      else
        return(readResult)
      )
    else
      return(list(nil sprintf(nil "%s read failed" label) nil))
    )
  )
)

;; 输入：filePath — KV 文件路径，entries — list((key value), ...)，label — 错误标签
;;       header — 可选文件头注释
;; 输出：(success info)
;; 功能：校验可序列化类型后写临时文件并 rename 原子替换目标文件
procedure(GLTi_kvSave(filePath entries label @optional header)
  prog((dirPath dirResult tempPath writeOk renameOk port)
    when(stringp(filePath) && strlen(GLTi_strTrim(filePath)) > 0
      filePath = simplifyFilename(filePath)
    )
    unless(listp(entries)
      return(list(nil sprintf(nil "%s entries must be a list" label)))
    )
    foreach(entry entries
      unless(listp(entry) && length(entry) == 2
        return(list(nil sprintf(nil "%s entry must be (key value)" label)))
      )
      unless(GLTi_kvKeyValid(car(entry))
        return(list(nil sprintf(nil "%s entry key is invalid" label)))
      )
      unless(GLTi_kvValueValid(cadr(entry))
        return(list(nil "value is not serializable (unsupported type)"))
      )
    )
    dirPath = GLTi_pathParent(filePath)
    when(!GLTi_strEqual(dirPath "") && !GLTi_strEqual(dirPath filePath)
      dirResult = GLTi_ensureDirectory(dirPath)
      if(car(dirResult) then nil
        else return(list(nil cadr(dirResult)))
      )
    )
    tempPath = strcat(filePath ".tmp")
    errset(deleteFile(tempPath) nil)
    port = nil
    writeOk = errset(
      unwindProtect(
        prog(()
          port = outfile(tempPath "w")
          if(port then nil else return(nil))
          if(header then fprintf(port "%s" header))
          foreach(entry entries
            fprintf(port "(%L %L)\n" car(entry) cadr(entry))
          )
          return(t)
        )
        prog(() when(port close(port)))
      )
      nil
    )
    if(writeOk && car(writeOk) then
      renameOk = errset(renameFile(tempPath filePath) nil)
      if(renameOk && car(renameOk) then
        return(list(t ""))
      else
        errset(deleteFile(tempPath) nil)
        return(list(nil sprintf(nil "cannot replace %s file" label)))
      )
    else
      errset(deleteFile(tempPath) nil)
      return(list(nil sprintf(nil "cannot create %s file" label)))
    )
  )
)

;; 主配置读写：与通用 KV 引擎同构，持久化层不做业务键白名单/默认值
procedure(GLTi_loadConfig(configFilePath)
  GLTi_kvLoad(configFilePath "config")
)

;; cmdPresets 只落盘静态配置键；executionCount / lastModifiedTime 属于运行期状态
procedure(GLTi_configForSave(config)
  let((presets cleaned)
    when(config && listp(config) && assoc('cmdPresets config)
      presets = GLTi_assocGet('cmdPresets config)
      when(listp(presets)
        foreach(p presets
          when(listp(p)
            let((staticPreset)
              foreach(entry p
                when(listp(entry) && length(entry) == 2 &&
                     member(car(entry) '(name path type menuEnabled reminderEnabled))
                  staticPreset = append1(staticPreset entry)
                )
              )
              when(staticPreset
                cleaned = append1(cleaned staticPreset)
              )
            )
          )
        )
        config = GLTi_assocSet('cmdPresets cleaned config)
      )
    )
    config
  )
)

procedure(GLTi_saveConfig(configFilePath config)
  GLTi_kvSave(configFilePath GLTi_configForSave(config) "config"
    "; GL_Tools config — auto-generated, do not edit\n\n")
)

;; 推导主配置同目录下的 GLT_registry.dat 路径
procedure(GLTi_dataRegistryPath(configFilePath)
  let((dir)
    dir = GLTi_pathParent(configFilePath)
    when(GLTi_strEqual(dir configFilePath) dir = "")
    when(GLTi_strEqual(dir "") && GLTi_strStartsWith(configFilePath "/")
      dir = "/"
    )
    if(GLTi_strEqual(dir "") then
      "GLT_registry.dat"
    else
      GLTi_pathJoin(dir "GLT_registry.dat")
    )
  )
)

;; ========== backend/b_cmd.il ==========
;; b_cmd.il — CMD 规则与执行
;;
;; 职责：三模式 Add 规则、冲突判定、preset 构造、文件/表达式执行
;; 依赖：u_string.il、u_path.il、u_list_assoc.il、b_file_io.il、b_log.il
;; preset 记录：((name s) (path s) (type file|cmd) (menuEnabled bool)
;;               (reminderEnabled bool) (executionCount int) (lastModifiedTime s|nil))

;; ---------- CMD 支撑 ----------
procedure(GLTi_buildAutoName(path)
  let((basename stem result ch i len hasValidChar)
    basename = GLTi_pathBasename(path)
    stem = GLTi_pathStripExt(basename)
    len = strlen(stem)
    result = ""
    hasValidChar = nil
    for(i 1 len
      ch = substring(stem i 1)
      if(GLTi_strIsValidName(ch) then
        result = strcat(result ch)
        hasValidChar = t
      else
        result = strcat(result "_")
      )
    )
    if(GLTi_strEqual(result "") || !hasValidChar then "untitled" else result)
  )
)
procedure(GLTi_buildCmdPreset(name path type reminderEnabled lastModifiedTime)
  list(
    list('name name)
    list('path path)
    list('type type)
    list('menuEnabled t)
    list('reminderEnabled reminderEnabled)
    list('executionCount 0)
    list('lastModifiedTime lastModifiedTime)
  )
)
procedure(GLTi_detectCmdConflict(existingPresets name path)
  let((nameHit pathHit)
    nameHit = nil
    pathHit = nil
    foreach(preset existingPresets
      when(GLTi_strEqual(name GLTi_assocGet('name preset)) nameHit = t)
      when(GLTi_pathSame(path GLTi_assocGet('path preset)) pathHit = t)
    )
    cond(
      (nameHit && pathHit 'bothConflict)
      (nameHit 'nameConflict)
      (pathHit 'pathConflict)
      (t nil)
    )
  )
)
procedure(GLTi_presetReplace(presets field value newEntry)
  let((result)
    foreach(p presets
      result = cons(if(if(field == 'path then
                        GLTi_pathSame(GLTi_assocGet(field p) value)
                      else
                        GLTi_strEqual(GLTi_assocGet(field p) value))
                    then newEntry else p) result)
    )
    reverse(result)
  )
)

;; 冲突命中时沿用旧 preset 的 menuEnabled；无冲突默认 t
procedure(GLTi_presetMenuEnabled(presets name path)
  let((found menu)
    found = nil
    menu = t
    foreach(p presets
      when(!found && (GLTi_strEqual(GLTi_assocGet('name p) name) ||
                      GLTi_pathSame(GLTi_assocGet('path p) path))
        found = t
        menu = GLTi_assocGet('menuEnabled p)
      )
    )
    menu
  )
)
procedure(GLTi_cmdInfo(opts hint popupMessage popupType)
  list(list('opts opts) list('hint hint) list('popupMessage popupMessage) list('popupType popupType))
)
procedure(GLTi_cmdSavePathDefault()
  "./cmd/"
)

;; ---------- 三模式 Add ----------
procedure(GLTi_addSingleFileCmd(existingPresets cmdInput opts)
  prog((name content reminderEnabled validateFileExistence action filePath autoName
        conflictKind mtime preset existsResult popupType msg hint mtimeResult menu)
    name = GLTi_assocGet('name cmdInput)
    content = GLTi_assocGet('content cmdInput)
    reminderEnabled = GLTi_assocGet('reminderEnabled cmdInput)
    validateFileExistence = GLTi_assocGet('validateFileExistence opts)
    action = GLTi_assocGet('action opts)
    filePath = GLTi_strTrim(content)
    when(validateFileExistence
      existsResult = GLTi_fileExists(filePath)
      unless(car(existsResult) && caddr(existsResult)
        return(list(nil
          GLTi_cmdInfo(opts "File does not exist" "File does not exist. Continue adding?" 'yes)
          nil))
      )
    )
    autoName = if(GLTi_strEqual(name "") then GLTi_buildAutoName(filePath) else name)
    conflictKind = GLTi_detectCmdConflict(existingPresets autoName filePath)
    when(conflictKind == 'bothConflict
      return(list(nil GLTi_cmdInfo(opts sprintf(nil "CMD %s already exists" autoName) "" nil) nil))
    )
    when(conflictKind == 'pathConflict && action == 'rename
      autoName = GLTi_addSingleFileCmd_generateUniqueName(existingPresets autoName filePath)
    )
    when(conflictKind && !action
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
      return(list(nil GLTi_cmdInfo(opts hint msg popupType) nil))
    )
    menu = GLTi_presetMenuEnabled(existingPresets autoName filePath)
    mtimeResult = GLTi_getFileModifiedTime(filePath)
    mtime = if(car(mtimeResult) then caddr(mtimeResult) else "")
    preset = GLTi_buildCmdPreset(autoName filePath 'file reminderEnabled mtime)
    preset = GLTi_assocSet('menuEnabled menu preset)
    cond(
      ((!conflictKind)
        return(list(t
          GLTi_cmdInfo(opts
            if(GLTi_strEqual(name "") then
              sprintf(nil "CMD added successfully, auto-named as %s" autoName)
            else
              sprintf(nil "CMD %s added successfully" autoName)
            ) "" nil)
          append1(existingPresets preset)))
      )
      ((conflictKind == 'nameConflict && action == 'overwrite)
        return(list(t
          GLTi_cmdInfo(opts sprintf(nil "CMD %s updated successfully" autoName) "" nil)
          GLTi_presetReplace(existingPresets 'name autoName preset)))
      )
      ((conflictKind == 'pathConflict && action == 'rename)
        return(list(t
          GLTi_cmdInfo(opts sprintf(nil "CMD renamed to %s successfully" autoName) "" nil)
          GLTi_presetReplace(existingPresets 'path filePath preset)))
      )
      (t
        return(list(nil
          GLTi_cmdInfo(opts sprintf(nil "CMD %s conflict unresolved" autoName) "" nil)
          nil))
      )
    )
  )
)
procedure(GLTi_addSingleFileCmd_generateUniqueName(presets baseName path)
  let((candidate counter hasNameConflict)
    candidate = baseName
    counter = 1
    hasNameConflict = t
    while(hasNameConflict
      hasNameConflict = nil
      foreach(p presets
        when(GLTi_strEqual(GLTi_assocGet('name p) candidate)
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
procedure(GLTi_addMultiFileCmd(existingPresets cmdInput opts)
  prog((reminderEnabled validateFileExistence action lines workingPresets
        fileNotFound nameConflict pathConflict succeededCount i len filePath
        existsResult autoName conflictKind mtime preset)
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
      let((canProcess)
        canProcess = t
        when(validateFileExistence
          existsResult = GLTi_fileExists(filePath)
          unless(car(existsResult) && caddr(existsResult)
            canProcess = nil
            fileNotFound = cons(filePath fileNotFound)
          )
        )
        when(canProcess
          autoName = GLTi_buildAutoName(filePath)
          conflictKind = GLTi_detectCmdConflict(workingPresets autoName filePath)
          if(conflictKind then
            cond(
              ((conflictKind == 'nameConflict)
                nameConflict = cons(filePath nameConflict))
              ((conflictKind == 'pathConflict || conflictKind == 'bothConflict)
                pathConflict = cons(filePath pathConflict))
            )
          else
            mtime = ""
            let((mtimeResult)
              mtimeResult = GLTi_getFileModifiedTime(filePath)
              when(car(mtimeResult) mtime = caddr(mtimeResult))
            )
            preset = GLTi_buildCmdPreset(autoName filePath 'file reminderEnabled mtime)
            workingPresets = append1(workingPresets preset)
            succeededCount = succeededCount + 1
          )
        )
      )
    )
    fileNotFound = reverse(fileNotFound)
    nameConflict = reverse(nameConflict)
    pathConflict = reverse(pathConflict)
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
procedure(GLTi_addCommandCmd(cmdSavePath existingPresets cmdInput opts)
  prog((name content reminderEnabled action conflictKind filePath writeResult
        mtime preset mtimeResult menu)
    name = GLTi_assocGet('name cmdInput)
    content = GLTi_assocGet('content cmdInput)
    reminderEnabled = GLTi_assocGet('reminderEnabled cmdInput)
    action = GLTi_assocGet('action opts)
    unless(stringp(cmdSavePath) && GLTi_pathNormalizeDir(cmdSavePath)
      return(list(nil
        GLTi_cmdInfo(opts "Invalid IL Save Path"
          "IL Save Path is not a valid directory path." nil)
        nil))
    )
    cmdSavePath = GLTi_pathNormalizeDir(cmdSavePath)
    filePath = GLTi_pathJoin(cmdSavePath strcat(name ".il"))
    conflictKind = GLTi_detectCmdConflict(existingPresets name filePath)
    when(conflictKind && !action
      return(list(nil
        GLTi_cmdInfo(opts "Name already exists" "Name already exists. Overwrite existing CMD?" 'overwrite)
        nil))
    )
    writeResult = GLTi_writeCmdFile(filePath content)
    unless(car(writeResult)
      return(list(nil
        GLTi_cmdInfo(opts cadr(writeResult)
          sprintf(nil "Write failed: %s. Retry?" cadr(writeResult)) 'yes)
        nil))
    )
    menu = GLTi_presetMenuEnabled(existingPresets name filePath)
    mtimeResult = GLTi_getFileModifiedTime(filePath)
    mtime = if(car(mtimeResult) then caddr(mtimeResult) else "")
    preset = GLTi_buildCmdPreset(name filePath 'cmd reminderEnabled mtime)
    preset = GLTi_assocSet('menuEnabled menu preset)
    cond(
      ((!conflictKind)
        return(list(t
          GLTi_cmdInfo(opts sprintf(nil "CMD %s added successfully" name) "" nil)
          append1(existingPresets preset)))
      )
      (((conflictKind == 'nameConflict || conflictKind == 'bothConflict) && action == 'overwrite)
        return(list(t
          GLTi_cmdInfo(opts sprintf(nil "CMD %s updated successfully" name) "" nil)
          GLTi_presetReplace(existingPresets 'name name preset)))
      )
      ((conflictKind == 'pathConflict && action == 'overwrite)
        return(list(t
          GLTi_cmdInfo(opts sprintf(nil "CMD %s updated successfully" name) "" nil)
          GLTi_presetReplace(existingPresets 'path filePath preset)))
      )
      (t
        return(list(nil
          GLTi_cmdInfo(opts sprintf(nil "CMD %s conflict unresolved" name) "" nil)
          nil))
      )
    )
  )
)

;; ---------- 执行 ----------
procedure(GLTi_executeFile(content)
  let((lines i len filePath loadResult errInfo successCount failCount results)
    lines = GLTi_strSplitLines(content)
    successCount = 0
    failCount = 0
    results = nil
    len = length(lines)
    for(i 0 len - 1
      filePath = GLTi_strTrim(nth(i lines))
      when(stringp(filePath) && strlen(filePath) > 0
        filePath = simplifyFilename(filePath)
      )
      loadResult = errset(load(filePath) nil)
      errInfo = errset.errset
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
procedure(GLTi_executeExpr(content)
  let((result)
    result = errset(evalstring(content) nil)
    if(result then
      list(t "Execution completed, check CIW for result" car(result))
    else
      list(nil "Execution failed, check CIW for details" car(nth(4 errset.errset)))
    )
  )
)

;; 多行模式 info：四段式 hint + 剩余分类
procedure(GLTi_addMultiFileCmd_buildInfo(succeededCount fileNotFound nameConflict pathConflict)
  let((hint popupMessage popupType k1 k2 k3)
    k1 = length(fileNotFound)
    k2 = length(nameConflict)
    k3 = length(pathConflict)
    hint = sprintf(nil "%d succeeded" succeededCount)
    when(k1 > 0 hint = strcat(hint sprintf(nil ", %d file not found" k1)))
    when(k2 > 0 hint = strcat(hint sprintf(nil ", %d name occupied" k2)))
    when(k3 > 0 hint = strcat(hint sprintf(nil ", %d already exist" k3)))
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
    list(list('opts list(list('validateFileExistence t) list('action nil)))
         list('hint hint)
         list('popupMessage popupMessage)
         list('popupType popupType)
         list('remaining
           list(list('fileNotFound fileNotFound)
                list('nameConflict nameConflict)
                list('pathConflict pathConflict))))
  )
)

;; ========== frontend/f_widget_wrappers.il ==========
;; f_widget_wrappers.il — 通用表单/对话框/报告字段帮助函数
;;
;; 职责：表单字段通用读写与使能、报告字段摘要、路径 Hint 刷新、选中项映射、
;;       文件查看与对话框薄封装（不再为每个控件写单行包装）
;; 依赖：f_globals.il、u_string.il、u_path.il

;; ---------- 对话框/文件薄封装 ----------
procedure(GLTf_openFileView(path)
  when(stringp(path) errset(view(simplifyFilename(path)) nil))
  nil
)
procedure(GLTf_showWarningDialog(title message)
  hiDisplayAppDBox(?name 'GLT_WarningDialog
    ?dialogType hicWarningDialog
    ?buttonLayout 'Close
    ?dboxBanner title
    ?dboxText message)
)
procedure(GLTf_showInfoDialog(title message)
  hiDisplayAppDBox(?name 'GLT_InfoDialog
    ?dialogType hicInformationDialog
    ?buttonLayout 'Close
    ?dboxBanner title
    ?dboxText message)
)
procedure(GLTf_askYesNoDialog(title message)
  hiDisplayAppDBox(?name 'GLT_YesNoDialog
    ?dialogType hicQuestionDialog
    ?buttonLayout 'YesNo
    ?dboxBanner title
    ?dboxText message)
)
procedure(GLTf_askOkCancelDialog(title message okText)
  eq(hiDisplayUserDBox(
    ?name 'GLT_OkCancelDialog
    ?dialogType hicQuestionDialog
    ?dialogStyle 'modal
    ?dboxBanner title
    ?dboxText message
    ?buttons list(okText "Cancel")
    ?defaultButton 1) 1)
)

;; ---------- 配置窗口字段通用访问 ----------
;; page 为 configTab 下的 tabPage_* 符号，field 为控件字段名符号。
procedure(GLTf_fieldGet(page field)
  let((form tabPage)
    form = GLTv_windowForm
    if(form then
      tabPage = get(get(form 'configTab) page)
      if(tabPage then get(tabPage field) else nil)
    else
      nil
    )
  )
)
procedure(GLTf_fieldRead(page field)
  let((f)
    f = GLTf_fieldGet(page field)
    if(f then f->value else nil)
  )
)
procedure(GLTf_fieldSet(page field value)
  let((f)
    f = GLTf_fieldGet(page field)
    when(f f->value = value)
  )
)
procedure(GLTf_fieldSetEnabled(page field flag)
  let((f)
    f = GLTf_fieldGet(page field)
    when(f f->enabled = flag)
  )
)
procedure(GLTf_fieldSetText(page field text)
  let((f)
    f = GLTf_fieldGet(page field)
    when(f f->buttonText = text)
  )
)
procedure(GLTf_reportFill(page field data)
  let((f)
    f = GLTf_fieldGet(page field)
    when(f
      f->choices = data
      f->value = nil
    )
  )
)
procedure(GLTf_reportSelected(page field)
  let((f)
    f = GLTf_fieldGet(page field)
    if(f then hiReportGetSelectedItems(f) else nil)
  )
)
procedure(GLTf_reportChoices(page field)
  let((f)
    f = GLTf_fieldGet(page field)
    if(f then f->choices else nil)
  )
)

;; 路径字段 Hint 刷新：text 为空 / 与已保存一致 / 可保存 / 非法
procedure(GLTf_pathHintRefresh(page hintField value savedValue invalidText)
  let((text str)
    str = if(stringp(value) then GLTi_strTrim(value) else "")
    cond(
      ((!stringp(value)) text = invalidText)
      (GLTi_strEqual(str "") text = "Empty")
      (GLTi_strEqual(str savedValue) text = "")
      (t text = "Save required")
    )
    GLTf_fieldSet(page hintField text)
  )
)

;; 选中索引（choices 行位置）映射回记录列表：按 keys/cols 对应字段逐项匹配
procedure(GLTf_selectedRecords(selected choices records keys cols)
  let((result row matched)
    foreach(idx selected
      row = nth(idx choices)
      foreach(rec records
        matched = t
        let((i)
          for(i 0 length(keys) - 1
            unless(GLTi_strEqual(GLTi_assocGet(nth(i keys) rec) nth(nth(i cols) row))
              matched = nil)
          )
        )
        when(matched result = append1(result rec))
      )
    )
    result
  )
)

;; ========== frontend/f_ext_interface.il ==========
;; f_ext_interface.il — 外部菜单扩展注册与调试公共 API
;;
;; 职责：GLT_addMenuItem / GLT_removeMenuItem 菜单扩展注册与调试入口
;; 依赖：u_string.il、u_list_assoc.il、f_menu.il

procedure(GLTf_emptyCallback()
  printf("GL_Tools: This menu item has no callback bound.\n")
)

;; 输入：str — 任意字符串（label 或路径段）
;; 输出：仅含 [A-Za-z0-9_] 的安全字符串
;; 功能：将非法字符（空格、Unicode、标点等）替换为 _，确保产物可用于 HI API 的 ?name。
;;       空字符串 / nil 保持为空字符串。
procedure(GLTf_sanitizeName(str)
  let((s)
    s = if(stringp(str) then str else "")
    pcreReplace(pcreCompile("[^A-Za-z0-9_]") s "_" 0)
  )
)

;; 输入：segments — 路径段列表（nil 表示根层级），label — 菜单项显示文本
;; 输出：生成的唯一 id 字符串（已清洗，仅含 [A-Za-z0-9_]）
;; 功能：按规则生成 id = "GLT_Menu_ext_" + safe(segments) 用 "_" 连接 + "_" + safe(label)
;;       清洗保证 id 始终符合 HI API ?name 的字符约束（ref/skuiref/chap1.html）。
;;       根层级：segments=nil → "GLT_Menu_ext_<safe_label>"
;;       非根层级：segments=("A" "B") + label="test" → "GLT_Menu_ext_A_B_test"
procedure(GLTf_generateId(segments label)
  let((id)
    id = "GLT_Menu_ext_"
    foreach(seg segments
      id = strcat(id GLTf_sanitizeName(seg) "_")
    )
    strcat(id GLTf_sanitizeName(label))
  )
)

;; 输入：nodes — 菜单节点列表，id — 待查找的 id 字符串
;; 输出：node 或 nil
;; 功能：递归遍历菜单树，按 id 查找节点。仅 submenu 递归 children。
procedure(GLTf_findNodeById(nodes id)
  let((found)
    found = nil
    foreach(node nodes
      when(!found
        if(GLTi_strEqual(GLTi_assocGet('id node) id) then
          found = node
        else
          when(GLTi_assocGet('type node) == 'submenu
            let((children)
              children = GLTi_assocGet('children node)
              when(children
                found = GLTf_findNodeById(children id)
              )
            )
          )
        )
      )
    )
    found
  )
)

;; 输入：menuItems — 根层级菜单节点列表，id — 候选 id 字符串
;;       parent — 挂载路径字符串（如 "/Tools/"），label — 菜单项文本
;; 输出：无冲突的 id 字符串（可能与输入相同，也可能加 _2、_3 后缀）
;; 功能：检查 id 是否已在注册表树中存在；若冲突节点与目标位置同 label，则为 reload（不漂移）
procedure(GLTf_resolveIdConflict(menuItems id parent label)
  prog((candidate suffix conflictNode segments parentNode)
    candidate = id
    suffix = 2
    while(conflictNode = GLTf_findNodeById(menuItems candidate)
      ;; 检查冲突节点是否就在目标位置（reload 检测）
      when(parent
        segments = GLTf_parseParentPath(parent)
        if(segments then
          parentNode = GLTf_findNodeByPath(menuItems segments)
          when(parentNode
            when(GLTi_strEqual(
              GLTi_assocGet('id GLTf_findNodeAtLevel(GLTi_assocGet('children parentNode) label))
              candidate)
              return(candidate))
          )
        else
          ;; 根层级：直接在 menuItems 中找同 label 节点
          when(GLTi_strEqual(
            GLTi_assocGet('id GLTf_findNodeAtLevel(menuItems label))
            candidate)
            return(candidate))
        )
      )
      ;; 真冲突（不同位置）— 加后缀
      candidate = strcat(id "_" sprintf(nil "%d" suffix))
      suffix = suffix + 1
    )
    return(candidate)
  )
)

;; 输入：pathStr — parent 路径字符串（如 "/Tools/Import/"、"Tools/Import"）
;; 输出：nil（根层级）、list of string（路径段列表）、或 'error（格式非法）
;; 功能：自动归一化 ""/nil/"/" 为根；"Tools"、"/Tools"、"/Tools/" 均归一化为
;;       "/Tools/"；含空段（如 "//"）或纯空白段返回 'error
procedure(GLTf_parseParentPath(pathStr)
  prog((str segments clean seg)
    if(!stringp(pathStr) then
      return(nil)
    )
    str = GLTi_strTrim(pathStr)
    if(strlen(str) == 0 || GLTi_strEqual(str "/") then
      return(nil)
    )
    ; 去掉可选的首尾单斜杠；多余斜杠会在分段时按空段拒绝
    when(GLTi_strStartsWith(str "/")
      str = substring(str 2 strlen(str) - 1)
    )
    when(GLTi_strEndsWith(str "/")
      str = substring(str 1 strlen(str) - 1)
    )
    if(strlen(str) == 0 then
      return('error)
    )
    segments = GLTi_strSplitBy(str "/")
    clean = nil
    foreach(seg segments
      seg = GLTi_strTrim(seg)
      when(GLTi_strEqual(seg "")
        return('error)
      )
      clean = append1(clean seg)
    )
    return(clean)
  )
)

;; 输入：nodes — 单层节点列表，label — 待匹配的显示文本
;; 输出：匹配的节点（assoc-list）或 nil
;; 功能：在扁平节点列表中按 label 精确查找匹配节点（同 label 时返回最后一个）
procedure(GLTf_findNodeAtLevel(nodes label)
  let((found)
    found = nil
    foreach(node nodes
      when(GLTi_strEqual(GLTi_assocGet('label node) label)
        found = node
      )
    )
    found
  )
)

;; 输入：nodes — 根层级节点列表，segments — 路径段列表
;; 输出：路径末端节点（assoc-list）或 nil
;; 功能：从 nodes 出发，按 segments 逐层深入查找子节点；
;;       中间段必须有 type='submenu 且有 children；找到最后一段返回该节点
procedure(GLTf_findNodeByPath(nodes segments)
  prog((current node children segCount i)
    current = nodes
    segCount = length(segments)
    for(i 0 segCount - 1
      node = GLTf_findNodeAtLevel(current nth(i segments))
      unless(node
        return(nil)
      )
      when(i < segCount - 1
        children = GLTi_assocGet('children node)
        unless(children
          return(nil)
        )
        current = children
      )
    )
    return(node)
  )
)

;; 输入：nodes — 单层节点列表，label — 待移除节点的显示文本
;; 输出：移除匹配节点后的新列表
;; 功能：从扁平节点列表中按 label 移除所有匹配的节点（用于覆盖前清理；同级 label 唯一设计下等价于移除零或一个）
procedure(GLTf_removeNodeByLabel(nodes label)
  let((result)
    result = nil
    foreach(node nodes
      unless(GLTi_strEqual(GLTi_assocGet('label node) label)
        result = append1(result node)
      )
    )
    result
  )
)

;; 输入：nodes — 单层节点列表，label — 目标节点的显示文本，newChildren — 新的 children 列表
;; 输出：替换 children 后的新列表
;; 功能：在扁平节点列表中按 label 找到节点，用 newChildren 替换其 children 字段
procedure(GLTf_replaceNodeChildren(nodes label newChildren)
  let((result)
    result = nil
    foreach(node nodes
      if(GLTi_strEqual(GLTi_assocGet('label node) label) then
        result = append1(result GLTi_assocSet('children newChildren node))
      else
        result = append1(result node)
      )
    )
    result
  )
)

;; 内部递归：确保路径存在并将新节点插入到路径末端
;; nodes：当前层级节点列表
;; segments：剩余路径段
;; pathPrefix：已遍历的路径段（用于生成中间 submenu 的 id）
;; newNode：待插入的目标节点
;; rootMenuItems：根层级节点列表（用于跨层级 id 冲突检查）
;; 返回值：list(modifiedNodes, status, errorSegment)
;;   status=t → 成功，modifiedNodes 为更新后的当前层级列表
;;   status=nil → 失败（路径段不是 submenu），errorSegment 为问题段名
procedure(GLTf_ensurePathRecur(nodes segments pathPrefix newNode rootMenuItems)
  prog((carSeg restSegs newPrefix node children recResult newChildren
        subId subNode newNodes)
    if(null(segments) then
      ; 已到达目标层级，插入 newNode（先移除同 label 旧节点实现覆盖）
      let((newLabel filtered)
        newLabel = GLTi_assocGet('label newNode)
        filtered = GLTf_removeNodeByLabel(nodes newLabel)
        return(list(append1(filtered newNode) t ""))
      )
    )
    carSeg = car(segments)
    restSegs = cdr(segments)
    newPrefix = append1(pathPrefix carSeg)
    node = GLTf_findNodeAtLevel(nodes carSeg)
    if(node then
      ; 节点已存在 → 必须是 submenu
      unless(GLTi_assocGet('type node) == 'submenu
        return(list(nil nil carSeg))
      )
      children = GLTi_assocGet('children node)
      unless(children
        children = nil
      )
      recResult = GLTf_ensurePathRecur(children restSegs newPrefix newNode rootMenuItems)
      unless(cadr(recResult)
        return(recResult)
      )
      newChildren = car(recResult)
      return(list(GLTf_replaceNodeChildren(nodes carSeg newChildren) t ""))
    else
      ; 节点不存在 → 创建 type='submenu 中间容器节点
      subId = GLTf_generateId(pathPrefix carSeg)
      subId = GLTf_resolveIdConflict(rootMenuItems subId nil nil)
      subNode = GLTf_menuBuildNode(subId carSeg 'submenu nil nil)
      newNodes = append1(nodes subNode)
      recResult = GLTf_ensurePathRecur(newNodes segments pathPrefix newNode rootMenuItems)
      return(recResult)
    )
  )
)

;; 输入：menuItems — 根层级节点列表，segments — 路径段列表，newNode — 待插入节点
;; 输出：list(modifiedMenuItems, t, "") 成功 / list(nil, nil, errorSegment) 失败
;; 功能：确保路径上所有中间 submenu 节点存在，并将 newNode 写入末端；
;;       若路径某段已存在但不是 submenu 类型，返回失败
procedure(GLTf_ensurePathExists(menuItems segments newNode)
  let((result)
    result = GLTf_ensurePathRecur(menuItems segments nil newNode menuItems)
    if(cadr(result) then
      list(car(result) t "")
    else
      list(nil nil caddr(result))
    )
  )
)

;; 内部：递归遍历菜单树，按 id 精确删除节点
;; 输入：nodes — 当前层级节点列表，id — 待删除的菜单项 id
;; 输出：删除后的新节点列表（不修改原列表）
;; 功能：id 匹配的节点被跳过（级联删除子树）；不匹配的 submenu 递归清理 children，非 submenu 原样保留
procedure(GLTf_removeFromTree(nodes id)
  let((result)
    result = nil
    foreach(node nodes
      unless(GLTi_strEqual(GLTi_assocGet('id node) id)
        ; 保留此节点；仅 submenu 递归清理 children，非 submenu 直接原样保留
        if(GLTi_assocGet('type node) == 'submenu then
          let((children newChildren)
            children = GLTi_assocGet('children node)
            if(children then
              newChildren = GLTf_removeFromTree(children id)
              result = append1(result GLTi_assocSet('children newChildren node))
            else
              result = append1(result node)
            )
          )
        else
          result = append1(result node)
        )
      )
      ; id 匹配 → 跳过此节点（整个子树被级联删除）
    )
    result
  )
)
;; 输入：nodes — 注册表节点列表（可包含子树）
;; 输出：t
;; 功能：清理被覆盖/删除节点关联的轻量插件表单缓存
procedure(GLTf_invalidateLitePluginFormsInTree(nodes)
  foreach(node nodes
    let((nodeId children)
      nodeId = GLTi_assocGet('id node)
      when(nodeId && GLTv_litePluginForms[nodeId]
        GLTv_litePluginForms[nodeId] = nil
      )
      when(GLTi_assocGet('type node) == 'submenu
        children = GLTi_assocGet('children node)
        when(children
          GLTf_invalidateLitePluginFormsInTree(children)
        )
      )
    )
  )
  t
)

;; 向 GLTv_registry.menuItems.plugins 写入节点。type 接受 'item / 'separator / 'litePlugin。
;; children=nil 时为标准节点；非 nil 则作为 children 字段写入（如 litePlugin 的 spec）。
;; 成功写入注册表后按运行期合并刷新机制延迟重建菜单（初始化前仅登记，首次 GLT_init 统一建菜单）。
procedure(GLTf_registerNode(label type callback parent id children)
  prog((segments menuItems newNode ensureResult errorSeg oldNode)
    ; --- 归一化 parent ---
    parent = if(parent then parent else "/")
    ; --- 检查 GL_Tools 是否已初始化 ---
    unless(boundp('GLTv_registry) && GLTv_registry
      return(list(nil "GL_Tools not initialized — load GL_Tools before plugins" nil))
    )
    ; --- 校验 label ---
    unless(stringp(label)
      return(list(nil "label must be a string" nil))
    )
    ; --- 校验 type ---
    unless(type == 'item || type == 'separator || type == 'litePlugin
      return(list(nil sprintf(nil "Invalid type '%L': must be 'item or 'separator" type) nil))
    )
    ; --- explicit id 自动补全公开前缀，保证注册成功后一定可被 removeMenuItem 注销 ---
    when(id
      unless(stringp(id)
        return(list(nil "id must be a string" nil))
      )
      id = GLTi_strTrim(id)
      when(GLTi_strEqual(id "")
        return(list(nil "id must be a non-empty string" nil))
      )
      unless(GLTi_strStartsWith(id "GLT_Menu_ext_")
        id = strcat("GLT_Menu_ext_" id)
      )
    )
    ; --- 解析 parent 路径 ---
    segments = GLTf_parseParentPath(parent)
    if(segments == 'error then
      return(list(nil sprintf(nil "Invalid parent path: '%s'" parent) nil))
    )
    ; --- 读取 plugins 栏 ---
    let((reg) reg = GLTi_assocGet('menuItems GLTv_registry)
      menuItems = GLTi_assocGet('plugins reg))
    ; --- 记录目标位置同 label 的旧节点：覆盖后需失效其表单缓存 ---
    if(segments then
      let((parentNode)
        parentNode = GLTf_findNodeByPath(menuItems segments)
        oldNode = if(parentNode then
          GLTf_findNodeAtLevel(GLTi_assocGet('children parentNode) label)
        else
          nil
        )
      )
    else
      oldNode = GLTf_findNodeAtLevel(menuItems label)
    )
    ; --- id：外部传入则直接使用，否则自动生成 ---
    if(id then
      when(GLTf_findNodeById(menuItems id)
        ;; 检查冲突节点是否就在目标位置（reload 检测）
        let((samePos)
          samePos = if(segments then
            GLTf_findNodeAtLevel(
              GLTi_assocGet('children GLTf_findNodeByPath(menuItems segments))
              label)
          else
            GLTf_findNodeAtLevel(menuItems label))
          ;; 同位置同 id → reload，放行；不同位置 → 真冲突，拒绝
          unless(samePos && GLTi_strEqual(GLTi_assocGet('id samePos) id)
            return(list(nil sprintf(nil "id already exists: %s" id) nil))
          )
        )
      )
    else
      id = GLTf_generateId(segments label)
      id = GLTf_resolveIdConflict(menuItems id parent label)
    )
    ; --- 构造新节点 ---
    newNode = GLTf_menuBuildNode(id label type callback children)
    ; --- 路径确保 + 插入 ---
    ensureResult = GLTf_ensurePathExists(menuItems segments newNode)
    unless(cadr(ensureResult)
      errorSeg = caddr(ensureResult)
      return(list(nil
        sprintf(nil "Cannot mount under '%s': '%s' is not a submenu" parent errorSeg)
        nil))
    )
    menuItems = car(ensureResult)
    ; --- 覆盖旧节点时同步失效其（及子树）轻量插件表单缓存 ---
    when(oldNode
      GLTf_invalidateLitePluginFormsInTree(list(oldNode))
    )
    ; --- 写回 plugins 栏 ---
    let((reg) reg = GLTi_assocGet('menuItems GLTv_registry)
      reg = GLTi_assocSet('plugins menuItems reg)
      GLTv_registry = GLTi_assocSet('menuItems reg GLTv_registry))
    GLTi_writeLog('INFO sprintf(nil "Menu item added: %s (parent=%s)" id parent))
    GLTf_scheduleMenuRebuild()
    return(list(t "" id))
  )
)


;; 公共 API
procedure(GLT_addMenuItem(label @key (callback 'GLTf_emptyCallback) (type 'item) (parent "/") (id nil))
  prog(()
    unless(type == 'item || type == 'separator
      return(list(nil sprintf(nil "Invalid type '%L': must be 'item or 'separator" type) nil))
    )
    return(GLTf_registerNode(label type callback parent id nil))
  )
)

;; 输入：id — 待移除菜单项的唯一标识（必须以 "GLT_Menu_ext_" 开头）
;; 输出：(ok info)
;;       ok=t → 成功（即使 id 不存在也静默成功），info=""
;;       ok=nil → id 不以 "GLT_Menu_ext_" 开头被拒绝，info=<reason>
;; 功能：递归遍历注册表树按 id 精确删除节点。type='submenu 节点被删除时
;;       其整个 children 子树自动级联清理。成功删除后触发运行期合并刷新。
procedure(GLT_removeMenuItem(id)
  prog((reg plugins newPlugins node)
    unless(GLTi_strStartsWith(id "GLT_Menu_ext_")
      GLTi_writeLog('WARN sprintf(nil "GLT_removeMenuItem rejected: id '%L' must start with 'GLT_Menu_ext_'" id))
      return(list(nil sprintf(nil "id must start with 'GLT_Menu_ext_', got: %L" id)))
    )
    reg = GLTi_assocGet('menuItems GLTv_registry)
    plugins = GLTi_assocGet('plugins reg)
    ; --- 删除前同步失效被删节点（含级联子树）的轻量插件表单缓存 ---
    node = GLTf_findNodeById(plugins id)
    when(node
      GLTf_invalidateLitePluginFormsInTree(list(node))
    )
    newPlugins = GLTf_removeFromTree(plugins id)
    reg = GLTi_assocSet('plugins newPlugins reg)
    GLTv_registry = GLTi_assocSet('menuItems reg GLTv_registry)
    when(node GLTf_scheduleMenuRebuild())
    GLTi_writeLog('INFO sprintf(nil "Menu item removed: %s" id))
    return(list(t ""))
  )
)


procedure(GLT_debugOn()
  let((logSub)
    logSub = GLTi_logConfigEffective(GLTi_assocGet('logConfig GLTv_config))
    GLTv_config = GLTi_assocSet('logConfig
      GLTi_assocSet('GLT_debug t logSub) GLTv_config)
    t
  )
)
procedure(GLT_debugOff()
  let((logSub)
    logSub = GLTi_logConfigEffective(GLTi_assocGet('logConfig GLTv_config))
    GLTv_config = GLTi_assocSet('logConfig
      GLTi_assocSet('GLT_debug nil logSub) GLTv_config)
    t
  )
)

;; 诊断：打印全部全局变量状态，CIW 敲 GLT_debug_state() 即可
procedure(GLT_debug_state()
  printf("=== GL_Tools Debug State ===\n")
  printf("GLTv_bootstrap    = %L\n" GLTv_bootstrap)
  printf("GLTv_config       = %L\n" GLTv_config)
  printf("GLTv_registry     = %L\n" GLTv_registry)
  printf("GLTv_version      = %L\n" GLTv_version)
  printf("GLTv_logLineCount = %L\n" GLTv_logLineCount)
  printf("GLTv_menu         = %L\n" GLTv_menu)
)

;; ========== frontend/f_builtin_plugins.il ==========
;; f_builtin_plugins.il — 声明式内置插件登记与差量调度
;;
;; 职责：收集 src/builtin_plugins/*.il 的声明元数据，按配置开关启停内置插件
;; 依赖：u_string.il、u_list_assoc.il、b_log.il、f_ext_interface.il（GLT_removeMenuItem）
;; 持有数据：GLTv_builtinPlugins、GLTv_builtinActive（由 f_globals 声明）

;; 公开 API：登记内置插件元数据；只登记，绝不启动、改菜单或写盘
procedure(GLT_registerBuiltinPlugin(key label enableFn @optional disableFn)
  prog((entry result existing)
    unless(key && symbolp(key)
      return(list(nil "key must be a non-empty symbol"))
    )
    unless(stringp(label) && strlen(GLTi_strTrim(label)) > 0
      return(list(nil "label must be a non-empty string"))
    )
    unless(enableFn && symbolp(enableFn)
      return(list(nil "enableFn must be a non-nil symbol"))
    )
    unless(disableFn == nil || (disableFn && symbolp(disableFn))
      return(list(nil "disableFn must be nil or a symbol"))
    )
    entry = list(
      list('key key)
      list('label label)
      list('enableFn enableFn)
      list('disableFn disableFn)
    )
    existing = nil
    result = nil
    foreach(p GLTv_builtinPlugins
      if(listp(p) && equal(GLTi_assocGet('key p) key) then
        unless(existing
          result = append1(result entry)
          existing = t
        )
      else
        result = append1(result p)
      )
    )
    unless(existing result = append1(result entry))
    GLTv_builtinPlugins = result
    return(list(t ""))
  )
)

;; 读取配置中的内置插件开关表；缺失或非列表一律视作全部关闭
procedure(GLTf_builtinConfigMap(config)
  let((entries result)
    entries = if(listp(config) then GLTi_assocGet('builtinPlugins config) else nil)
    when(listp(entries)
      foreach(e entries
        when(listp(e) && length(e) == 2 && symbolp(car(e))
          result = append1(result list(car(e) cadr(e)))
        )
      )
    )
    result
  )
)

;; enableFn 返回值规范化：单个 id 字符串 -> 单元素列表；列表过滤出字符串
procedure(GLTf_builtinNormalizeIds(value)
  let((result)
    cond(
      (stringp(value) list(value))
      (listp(value)
        foreach(id value
          when(stringp(id) result = append1(result id))
        )
        result
      )
      (t nil)
    )
  )
)

;; 按声明顺序与配置目标做差量同步；单个插件错误隔离
procedure(GLTf_syncBuiltinPlugins(config)
  let((newActive activeEntry target label key enableFn disableFn
       configMap configEntry ran result)
    newActive = nil
    configMap = GLTf_builtinConfigMap(config)
    foreach(p GLTv_builtinPlugins
      when(listp(p)
        key = GLTi_assocGet('key p)
        label = GLTi_assocGet('label p)
        enableFn = GLTi_assocGet('enableFn p)
        disableFn = GLTi_assocGet('disableFn p)
        configEntry = assoc(key configMap)
        target = if(configEntry then equal(cadr(configEntry) t) else nil)
        activeEntry = assoc(key GLTv_builtinActive)
        cond(
          (target && !activeEntry
            ran = nil
            result = nil
            errset(progn(
              result = funcall(enableFn)
              ran = t
            ) nil)
            if(ran then
              newActive = append1(newActive
                list(key GLTf_builtinNormalizeIds(result)))
              GLTi_writeLog('INFO sprintf(nil "Built-in plugin enabled: %s" label))
            else
              GLTi_writeLog('ERROR sprintf(nil "Built-in plugin enable failed: %s" label))
            )
          )
          (!target && activeEntry
            foreach(id cadr(activeEntry)
              when(stringp(id)
                errset(GLT_removeMenuItem(id) nil)
              )
            )
            when(disableFn
              ran = nil
              errset(progn(
                funcall(disableFn)
                ran = t
              ) nil)
              unless(ran
                GLTi_writeLog('ERROR sprintf(nil "Built-in plugin disable failed: %s" label))
              )
            )
            GLTi_writeLog('INFO sprintf(nil "Built-in plugin disabled: %s" label))
          )
          (target && activeEntry
            newActive = append1(newActive activeEntry)
          )
        )
      )
    )
    GLTv_builtinActive = newActive
    GLTv_builtinActive
  )
)

;; ========== frontend/f_basic_config.il ==========
;; f_basic_config.il — Page1 Basic Config 控件回调与校验
;;
;; 依赖：u_string.il、u_path.il、b_file_io.il、b_log.il、f_widget_wrappers.il、f_builtin_plugins.il
;; 持有数据：GLTv_config.cacheDir、GLTv_config.logConfig

procedure(GLTf_cacheDirDefault()
  "./cache/"
)
procedure(GLTf_cacheDirEffective()
  let((value normalized)
    value = GLTi_assocGet('cacheDir GLTv_config)
    normalized = GLTi_pathNormalizeDir(value)
    if(normalized then normalized else GLTf_cacheDirDefault())
  )
)
procedure(GLTf_logFilePathEffective()
  let((value normalized)
    value = GLTi_assocGet('logFilePath
      GLTi_logConfigEffective(GLTi_assocGet('logConfig GLTv_config)))
    normalized = GLTi_pathNormalizeFile(value)
    if(normalized then normalized else "./GLT.log")
  )
)

;; 生成 Page 1 动态勾选框的稳定字段符号（仅供 UI 层使用）
procedure(GLTf_builtinPluginFieldSym(key)
  stringToSymbol(sprintf(nil "builtinPlugin_%s" key))
)

;; Page 1 底部动态 Built-in Plugins 字段（完全由 GLTv_builtinPlugins 元数据生成）
procedure(GLTf_builtinPluginsPageFields()
  let((plugins count rows frameHeight fields idx key label sym col row x y)
    plugins = if(listp(GLTv_builtinPlugins) then GLTv_builtinPlugins else nil)
    count = if(listp(plugins) then length(plugins) else 0)
    if(count == 0 then
      nil
    else
      rows = quotient(count + 1 2)
      frameHeight = 60 + rows * 40
      fields = list(list(
        hiCreateFrameField(?name 'builtinPluginsFrame ?labelText "Built-in Plugins")
        10:325 740:frameHeight 16))
      idx = 0
      foreach(p plugins
        when(listp(p)
          key = GLTi_assocGet('key p)
          label = GLTi_assocGet('label p)
          when(key && stringp(label)
            col = remainder(idx 2)
            row = quotient(idx 2)
            x = if(col == 0 then 30 else 390)
            y = 355 + row * 40
            sym = GLTf_builtinPluginFieldSym(key)
            fields = append1(fields list(
              hiCreateBooleanButton(?name sym ?buttonText label
                ?buttonLocation 'left ?value nil ?defValue nil)
              x:y 330:30))
            idx = idx + 1
          )
        )
      )
      fields
    )
  )
)

;; 回填内置插件勾选框：缺省未列出的一律 nil
procedure(GLTf_fillBuiltinPluginFields(config)
  let((configMap configEntry target)
    configMap = GLTf_builtinConfigMap(config)
    foreach(p GLTv_builtinPlugins
      when(listp(p)
        let((key sym)
          key = GLTi_assocGet('key p)
          sym = GLTf_builtinPluginFieldSym(key)
          configEntry = assoc(key configMap)
          target = if(configEntry then equal(cadr(configEntry) t) else nil)
          GLTf_fieldSet('tabPage_Basic_Config sym if(target then t else nil))
        )
      )
    )
  )
)

;; 采集内置插件勾选框；保留配置中未声明的未知 key
procedure(GLTf_collectBuiltinPluginSettings()
  let((existing result seen)
    existing = GLTf_builtinConfigMap(GLTv_config)
    foreach(p GLTv_builtinPlugins
      when(listp(p)
        let((key sym value)
          key = GLTi_assocGet('key p)
          sym = GLTf_builtinPluginFieldSym(key)
          value = GLTf_fieldRead('tabPage_Basic_Config sym)
          result = append1(result list(key if(value then t else nil)))
          seen = cons(key seen)
        )
      )
    )
    foreach(e existing
      unless(member(car(e) seen)
        result = append1(result e)
      )
    )
    result
  )
)

;; Defaults：所有内置插件勾选框置 nil（不改内存/磁盘，Submit 后生效）
procedure(GLTf_defaultsBuiltinPluginFields()
  when(listp(GLTv_builtinPlugins)
    foreach(p GLTv_builtinPlugins
      when(listp(p)
        GLTf_fieldSet('tabPage_Basic_Config
          GLTf_builtinPluginFieldSym(GLTi_assocGet('key p)) nil)
      )
    )
  )
)

;; 查看文件：存在则打开，否则告警；config 与 log 按钮共用此实现
procedure(GLTf_viewFileWithDialog(path label)
  let((existsResult)
    existsResult = GLTi_fileExists(path)
    if(car(existsResult) && caddr(existsResult) then
      GLTi_writeLog('DEBUG sprintf(nil "%s viewed: %s" label path))
      GLTf_openFileView(path)
    else
      if(car(existsResult) then
        GLTi_writeLog('WARN sprintf(nil "%s not found: %s" label path))
      else
        GLTi_writeLog('ERROR sprintf(nil "%s check failed: %s" label cadr(existsResult)))
      )
      GLTf_showWarningDialog("File Not Found" sprintf(nil "%s does not exist:\n%s" label path))
    )
  )
)

procedure(GLTf_configFileViewButtonCB(o_field g_scope)
  GLTf_viewFileWithDialog(GLTi_assocGet('configFilePath GLTv_bootstrap) "Config file")
)
procedure(GLTf_cacheDirFieldChangedCB(o_field g_scope t_latestTextValue g_sourceOfChange)
  GLTf_pathHintRefresh('tabPage_Basic_Config 'cacheDirHintLabel
    t_latestTextValue GLTf_cacheDirEffective() "Invalid path format")
  t
)
procedure(GLTf_logFileFieldChangedCB(o_field g_scope t_latestTextValue g_sourceOfChange)
  let((savedValue)
    savedValue = GLTf_logFilePathEffective()
    GLTf_pathHintRefresh('tabPage_Basic_Config 'logFileHintLabel
      t_latestTextValue savedValue "Invalid path format")
    t
  )
)
procedure(GLTf_logViewButtonCB(o_field g_scope)
  GLTf_viewFileWithDialog(GLTf_logFilePathEffective() "Log file")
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

;; ========== frontend/f_skill_management.il ==========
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
      when(GLTi_pathSame(GLTi_assocGet('path d) path) found = t)
    )
    found
  )
)
procedure(GLTf_skillScriptPathExists(path scripts)
  let((found)
    foreach(s scripts
      when(GLTi_pathSame(GLTi_assocGet('path s) path) found = t)
    )
    found
  )
)

;; ---------- 源目录 ----------
procedure(GLTf_addSourceButtonCB(o_field g_scope)
  let((value normalized)
    value = GLTf_fieldRead('tabPage_Skill_Management 'sourceDirInputField)
    if(GLTi_pathNormalizeDir(value) then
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
    if(GLTi_pathNormalizeFile(value) then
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
          absPath = simplifyFilename(car(f))
          unless(member(absPath failedThis)
            failedThis = cons(absPath failedThis)
          )
        )
      )
    )
    succeededThis = nil
    foreach(s GLTf_skillScriptList()
      when(listp(s) && GLTi_assocGet('enabled s) && stringp(GLTi_assocGet('path s))
        absPath = simplifyFilename(GLTi_assocGet('path s))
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
    absPath = simplifyFilename(GLTi_assocGet('path script))
    failed = GLTi_assocGet('failedPaths GLTv_registry)
    loaded = GLTi_assocGet('loadedPaths GLTv_registry)
    cond(
      (member(absPath failed) "failed")
      (member(absPath loaded) "loaded")
      (t "unloaded")
    )
  )
)

;; ========== frontend/f_cmd_management.il ==========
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

;; ========== frontend/f_menu.il ==========
;; f_menu.il — 菜单注册表与菜单运行时模块
;;
;; 职责：三栏注册表维护（system/cmd/plugins）、菜单重建、cmd_* 运行时行为
;; 依赖：u_string.il（GLTi_strEqual）, u_list_assoc.il（GLTi_assocGet, GLTi_assocSet）
;;       b_file_io.il（GLTi_getFileModifiedTime）, b_cmd.il（GLTi_executeFile）
;; 持有变量：GLTv_registry、GLTv_menu
;; 读取变量：GLTv_config.cmdPresets

procedure(GLTf_menuCmdPresets()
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
;; 对外函数：GLTf_initSystemItems, GLTf_refreshCmdItems, GLTf_rebuildMenu, GLTf_menuBuildNode,
;;           GLTf_scheduleMenuRebuild, GLTf_flushMenuRebuild

;; 内部：构造菜单节点
procedure(GLTf_menuBuildNode(id label type callback children)
  list(
    list('id id)
    list('label label)
    list('type type)
    list('callback callback)
    list('children children)
  )
)

;; 内部：把注册表里的 callback 规格转换成公开菜单 API 需要的 callback string
procedure(GLTf_menuBuildCallbackString(callback)
  let((args renderedArgs)
    if(stringp(callback) then
      callback
    else
      if(symbolp(callback) then
        sprintf(nil "%L()" callback)
      else
        if(listp(callback) && symbolp(car(callback)) then
          args = cdr(callback)
          renderedArgs = ""
          foreach(arg args
            renderedArgs = if(GLTi_strEqual(renderedArgs "") then
              sprintf(nil "%L" arg)
            else
              strcat(renderedArgs " " sprintf(nil "%L" arg))
            )
          )
          sprintf(nil "%L(%s)" car(callback) renderedArgs)
        else
          nil
        )
      )
    )
  )
)

;; 内部：把树形菜单节点展开成可渲染的菜单项列表
;; 说明：type='submenu 节点通过 hiCreateSliderMenuItem 实现真正的级联子菜单，
;;       不再扁平化。子节点的 children 递归处理，支持任意深度嵌套。
procedure(GLTf_menuBuildRenderableItems(nodes)
  let((menuItems)
    menuItems = nil
    foreach(node nodes
      let((id label callback type children itemSym callbackString)
        id = GLTi_assocGet('id node)
        label = GLTi_assocGet('label node)
        callback = GLTi_assocGet('callback node)
        type = GLTi_assocGet('type node)
        children = GLTi_assocGet('children node)
        itemSym = concat(id)
        callbackString = GLTf_menuBuildCallbackString(callback)
        cond(
          ((type == 'separator)
            menuItems = append1(menuItems hiCreateSeparatorMenuItem(?name itemSym))
          )
          ((type == 'submenu)
            when(children  ; 空 children 跳过——hiCreatePulldownMenu 不接受空列表，返回 nil 会导致 hiCreateSliderMenuItem 报错
              let((subMenuSym subMenuItems subMenu)
                subMenuSym = concat(strcat(id "_submenu"))
                subMenuItems = GLTf_menuBuildRenderableItems(children)
                subMenu = hiCreatePulldownMenu(subMenuSym "" subMenuItems)
                menuItems = append1(menuItems
                  hiCreateSliderMenuItem(?name itemSym ?itemText label ?subMenu subMenu))
              )
            )
          )
          (t
            menuItems = append1(menuItems
              hiCreateMenuItem(?name itemSym ?itemText label ?callback callbackString))
          )
        )
      )
    )
    menuItems
  )
)

;; 运行期注册表变更后的延迟合并刷新：初始化完成后只在首次脏标记时入队一次
procedure(GLTf_scheduleMenuRebuild()
  when(boundp('GLTv_initDone) && GLTv_initDone
    unless(boundp('GLTv_menuDirty) && GLTv_menuDirty
      GLTv_menuDirty = t
      hiEnqueueCmd("GLTf_flushMenuRebuild()")
      GLTi_writeLog('DEBUG "Menu rebuild enqueued")
    )
  )
  t
)

;; 冲刷延迟队列：menuDirty 为真时重建一次，已清理的冗余队列项自动 no-op
procedure(GLTf_flushMenuRebuild()
  when(boundp('GLTv_menuDirty) && GLTv_menuDirty
    GLTv_menuDirty = nil
    GLTf_rebuildMenu()
  )
  t
)

;; 输入：无（隐式读取 GLTv_registry.menuItems 三栏）
;; 输出：t / nil
;; 功能：拼接 system → plugins → [动态分隔线] → cmd 三栏，传入渲染器构建 SKILL menu 对象，
;;       销毁旧 GLTv_menu 后写入新对象并插入 CIW banner 末尾
procedure(GLTf_rebuildMenu()
  prog((reg allItems menuItems ciwWindow bannerPos)
    when(boundp('GLTv_menuDirty) GLTv_menuDirty = nil)
    ; 拼接三栏：system ++ plugins ++ [plugins 非空时插入分隔线] ++ cmd
    reg = GLTi_assocGet('menuItems GLTv_registry)
    allItems = append(GLTi_assocGet('system reg) GLTi_assocGet('plugins reg))
    when(GLTi_assocGet('plugins reg)
      allItems = append1(allItems
        GLTf_menuBuildNode("sep_plugins" "" 'separator nil nil))
    )
    allItems = append(allItems GLTi_assocGet('cmd reg))
    menuItems = GLTf_menuBuildRenderableItems(allItems)
    ; 销毁旧菜单
    when(GLTv_menu
      GLTi_writeLog('DEBUG "Destroying old menu")
      ciwWindow = hiGetCIWindow()
      ; 查找 GLTv_menu 位置并删除
      let((menus numMenus i found)
        menus = hiGetBannerMenus(ciwWindow)
        numMenus = hiGetNumMenus(ciwWindow)
        found = nil
        for(i 0 numMenus - 1
          when(nth(i menus) == 'GLT_Menu
            hiDeleteBannerMenu(ciwWindow i)
            found = t
          )
        )
        unless(found
          GLTi_writeLog('ERROR "Old menu marker not found in banner"))
      )
    )
    ; 创建新菜单
    GLTv_menu = hiCreatePulldownMenu('GLT_Menu "GL_Tools" menuItems)
    ciwWindow = hiGetCIWindow()
    bannerPos = hiGetNumMenus(ciwWindow)
    hiInsertBannerMenu(ciwWindow GLTv_menu bannerPos)
    GLTi_writeLog('DEBUG sprintf(nil "Menu rebuilt, pos=%d" bannerPos))
    return(t)
  )
)

;; 输入：无
;; 输出：t / nil
;; 功能：向 menuItems.system 写入固定项 config + sep_cmd。幂等——system 栏已有内容则跳过。
;;       由 GLT_init（init/reload）调用，不再操作 cmd 或 plugins 栏。
procedure(GLTf_initSystemItems()
  let((reg systemItems)
    reg = GLTi_assocGet('menuItems GLTv_registry)
    systemItems = GLTi_assocGet('system reg)
    unless(systemItems
      systemItems = list(
        GLTf_menuBuildNode("config" "config" 'item 'GLTf_openConfigForm nil)
        GLTf_menuBuildNode("sep_cmd" "" 'separator nil nil)
      )
      reg = GLTi_assocSet('system systemItems reg)
      GLTv_registry = GLTi_assocSet('menuItems reg GLTv_registry)
    )
    t
  )
)

;; 输入：无（隐式读取 GLTv_config.cmdPresets）
;; 输出：t / nil
;; 功能：从 GLTv_config.cmdPresets 读 menuEnabled=t 的条目，全量重建 menuItems.cmd 栏。
;;       不触及 system 和 plugins 栏。由 GLT_init 和 Submit 回调调用。
procedure(GLTf_refreshCmdItems()
  let((reg presets cmdItems)
    reg = GLTi_assocGet('menuItems GLTv_registry)
    presets = GLTf_menuCmdPresets()
    cmdItems = nil
    when(presets
      foreach(p presets
        when(GLTi_assocGet('menuEnabled p)  ; menuEnabled=t
          let((cmdName cmdPath)
            cmdName = GLTi_assocGet('name p)
            cmdPath = GLTi_assocGet('path p)
            cmdItems = append1(cmdItems
              GLTf_menuBuildNode(sprintf(nil "cmd_%s" cmdName) cmdName 'item
                list('GLTf_menuCmdCallback cmdPath) nil))
          )
        )
      )
    )
    reg = GLTi_assocSet('cmd cmdItems reg)
    GLTv_registry = GLTi_assocSet('menuItems reg GLTv_registry)
    t
  )
)

;; 菜单项 cmd:<name> 的运行时回调
;; 输入：cmdPath — CMD 文件路径
;; 功能：1) 检查文件修改时间 → 有变化清零计数
;;       2) 检查提醒标记和（更新后的）执行次数 → 需提醒则弹窗确认
;;       3) 执行文件 → 成功计数+1
procedure(GLTf_menuCmdCallback(cmdPath)
  prog((presets entry found answer)
    presets = GLTf_menuCmdPresets()
    ; 查找对应 preset
    found = nil
    foreach(p presets
      when(GLTi_strEqual(GLTi_assocGet('path p) cmdPath)
        entry = p
        found = t
      )
    )
    unless(found
      GLTi_writeLog('WARN sprintf(nil "CMD preset not found: %s" cmdPath))
      GLTf_showWarningDialog("Command Not Found" "This command no longer exists in the preset list.")
      return(nil)
    )
    ; 1. 检查修改时间
    let((mtimeResult newMtime oldMtime)
      mtimeResult = GLTi_getFileModifiedTime(cmdPath)
      unless(car(mtimeResult)
        GLTi_writeLog('DEBUG sprintf(nil "mtime unavailable, using old value: %s" cmdPath)))
      when(car(mtimeResult)
        newMtime = caddr(mtimeResult)
        oldMtime = GLTi_assocGet('lastModifiedTime entry)
        unless(GLTi_strEqual(newMtime oldMtime)
          ; 有变化 → 清零计数 + 更新时间
          GLTi_writeLog('DEBUG sprintf(nil "CMD modified, count reset: %s" cmdPath))
          GLTf_menuUpdateCmdEntry(cmdPath nil newMtime)
          entry = GLTf_menuFindCmdEntry(cmdPath)
        )
      )
    )
    ; 2. 提醒检查
    when(GLTi_assocGet('reminderEnabled entry) && GLTi_assocGet('executionCount entry) > 0  ; reminderEnabled && executionCount > 0
      answer = GLTf_askYesNoDialog("Confirm Re-run" sprintf(nil "This command has been executed %d time(s). Continue?" GLTi_assocGet('executionCount entry)))
      unless(answer
        GLTi_writeLog('INFO sprintf(nil "CMD re-run cancelled: %s" cmdPath))
        return(nil)  ; 用户取消
      )
    )
    ; 3. 执行文件
    let((execResult r)
      execResult = GLTi_executeFile(cmdPath)
      r = car(caddr(execResult))   ; menu 只传单条路径, result 只有一行
      if(cadr(r) then
        ; 成功 → 计数 +1
        GLTi_writeLog('INFO sprintf(nil "CMD executed: %s" cmdPath))
        GLTf_menuUpdateCmdEntry(cmdPath t GLTi_assocGet('lastModifiedTime entry))
      else
        ; 失败弹窗
        GLTi_writeLog('WARN sprintf(nil "CMD execution failed: %s" cmdPath))
        GLTf_showWarningDialog("Cannot Load" sprintf(nil "%s:\n%s" cmdPath if(caddr(r) then caddr(r) else "unknown error")))
      )
    )
  )
)

;; 内部：查找 cmd preset 条目
procedure(GLTf_menuFindCmdEntry(cmdPath)
  let((presets found)
    presets = GLTf_menuCmdPresets()
    found = nil
    foreach(p presets
      when(GLTi_strEqual(GLTi_assocGet('path p) cmdPath)
        unless(found
          found = p
        )
      )
    )
    found
  )
)

;; 内部：更新 cmd preset 条目（计数变化或时间变化）
procedure(GLTf_menuUpdateCmdEntry(cmdPath incrementCount newMtime)
  let((presets newPresets)
    presets = GLTf_menuCmdPresets()
    newPresets = nil
    foreach(p presets
      if(GLTi_strEqual(GLTi_assocGet('path p) cmdPath) then
        let((updated)
          updated = GLTi_assocSet('executionCount
            if(incrementCount then GLTi_assocGet('executionCount p) + 1 else 0) p)
          updated = GLTi_assocSet('lastModifiedTime
            if(newMtime then newMtime else GLTi_assocGet('lastModifiedTime p)) updated)
          newPresets = cons(updated newPresets)
        )
      else
        newPresets = cons(p newPresets)
      )
    )
    GLTv_config = GLTi_assocSet('cmdPresets reverse(newPresets) GLTv_config)
  )
)

;; ========== frontend/f_lite_plugin.il ==========
;; f_lite_plugin.il — GLT_litePlugin 声明式轻量插件框架
;;
;; 职责：参数声明校验、HI 表单构建、字段绑定与运行回调
;; 依赖：u_string.il、u_list_assoc.il、f_widget_wrappers.il、f_ext_interface.il（菜单节点注册）

;; litePlugin 内部函数

;; 运行时错误报告：写日志、打印 CIW，并在可用时弹警告框。
;; 用于 Run 阶段的参数/目标函数校验失败，避免向宿主裸抛异常。
procedure(GLTf_litePlugin_reportError(title message)
  let((msg)
    msg = sprintf(nil "%s: %s" title message)
    GLTi_writeLog('WARN msg)
    printf("GLT_litePlugin: %s\n" msg)
    when(isCallable('GLTf_showWarningDialog)
      GLTf_showWarningDialog(title message)
    )
    nil
  )
)

;; 校验 viewTypes 选项：允许 'all 或非空字符串列表
;; 返回 nil 表示合法，否则返回可读错误字符串
procedure(GLTf_litePlugin_validateViewTypes(viewTypesVal)
  prog((item)
    if(viewTypesVal == 'all then
      return(nil)
    )
    unless(listp(viewTypesVal)
      return(sprintf(nil "Invalid viewTypes option: %L (expected 'all or a list of DFII view type strings)" viewTypesVal))
    )
    if(null(viewTypesVal) then
      return("Invalid viewTypes option: empty list (use 'all to disable filtering)")
    )
    foreach(item viewTypesVal
      unless(stringp(item)
        return(sprintf(nil "Invalid viewTypes entry: %L (expected a DFII view type string)" item))
      )
    )
    return(nil)
  )
)

;; 校验 range 选项：允许 (min max) 数值二元组且 min <= max
;; 返回 nil 表示合法，否则返回可读错误字符串
procedure(GLTf_litePlugin_validateRange(rangeVal)
  prog((minVal maxVal)
    unless(listp(rangeVal) && length(rangeVal) == 2
      return(sprintf(nil "Invalid range option: %L (expected (min max))" rangeVal))
    )
    minVal = car(rangeVal)
    maxVal = cadr(rangeVal)
    unless(numberp(minVal) && numberp(maxVal)
      return(sprintf(nil "Invalid range bounds: %L (expected numeric min/max)" rangeVal))
    )
    if(minVal > maxVal then
      return(sprintf(nil "Invalid range: min %L is greater than max %L" minVal maxVal))
    )
    return(nil)
  )
)

;; 校验 paramSpecs：(promptLabel type [defaultValue [optionsAlist]]) 结构
;; 返回 nil 表示合法，否则返回可读错误字符串。
;; 注册阶段调用，避免未知 type / 非法 options 到创建表单时才暴露。
procedure(GLTf_litePlugin_validateParamSpecs(paramSpecs)
  prog((idx ps psLabel psType psDefault options optionEntry optEntry err)
    unless(listp(paramSpecs)
      return("paramSpecs must be a list")
    )
    idx = 0
    foreach(ps paramSpecs
      unless(listp(ps)
        return(sprintf(nil "paramSpecs[%d] must be a list" idx))
      )
      psLabel   = nth(0 ps)
      psType    = nth(1 ps)
      psDefault = nth(2 ps)
      options   = nth(3 ps)
      unless(stringp(psLabel)
        return(sprintf(nil "paramSpecs[%d] prompt label must be a string" idx))
      )
      unless(member(psType list('string 'int 'float 'boolean 'file 'dir
                                'libName 'cellName 'viewName))
        return(sprintf(nil "Unknown litePlugin param type '%L' at index %d" psType idx))
      )
      when(options
        unless(listp(options)
          return(sprintf(nil "paramSpecs[%d] options must be an assoc list" idx))
        )
        foreach(optEntry options
          unless(listp(optEntry) && length(optEntry) >= 2
            return(sprintf(nil "paramSpecs[%d] option entry must be (key value), got %L" idx optEntry))
          )
        )
      )
      case(psType
        ('int
          when(psDefault && !integerp(psDefault)
            return(sprintf(nil "paramSpecs[%d] int default must be an integer or nil, got %L" idx psDefault))
          )
        )
        ('float
          when(psDefault && !numberp(psDefault)
            return(sprintf(nil "paramSpecs[%d] float default must be a number or nil, got %L" idx psDefault))
          )
        )
        ('boolean
          when(psDefault && !eq(psDefault t)
            return(sprintf(nil "paramSpecs[%d] boolean default must be t or nil, got %L" idx psDefault))
          )
        )
        ('viewName
          optionEntry = assoc('viewTypes options)
          when(optionEntry
            err = GLTf_litePlugin_validateViewTypes(cadr(optionEntry))
            when(err return(err))
          )
        )
      )
      when(psType == 'int || psType == 'float
        optionEntry = assoc('acceptNil options)
        when(optionEntry
          unless(cadr(optionEntry) == t || cadr(optionEntry) == nil
            return(sprintf(nil "paramSpecs[%d] acceptNil must be t or nil" idx))
          )
        )
        optionEntry = assoc('range options)
        when(optionEntry
          err = GLTf_litePlugin_validateRange(cadr(optionEntry))
          when(err return(err))
          when(psType == 'int
            unless(integerp(car(cadr(optionEntry))) && integerp(cadr(cadr(optionEntry)))
              return(sprintf(nil "paramSpecs[%d] int range bounds must be integers" idx))
            )
          )
        )
      )
      idx = idx + 1
    )
    return(nil)
  )
)

;; 解析并严格校验 int 参数值；返回 (ok value errorMsg)
procedure(GLTf_litePlugin_parseIntValue(ps raw)
  prog((label options acceptNil rangeVal minVal maxVal numVal rawEmpty)
    label     = nth(0 ps)
    options   = nth(3 ps)
    acceptNil = GLTi_assocGet('acceptNil options)
    rangeVal  = GLTi_assocGet('range options)
    rawEmpty  = null(raw) || (stringp(raw) && strlen(raw) == 0)
    if(rawEmpty then
      if(acceptNil then
        return(list(t nil ""))
      )
      return(list(nil nil sprintf(nil "Parameter '%s' requires an integer value" label)))
    )
    cond(
      (integerp(raw)
        numVal = raw
      )
      (stringp(raw)
        numVal = atoi(raw t)
        unless(numVal
          return(list(nil nil sprintf(nil "Parameter '%s' must be an integer; got '%s'" label raw)))
        )
      )
      (t
        return(list(nil nil sprintf(nil "Parameter '%s' must be an integer; got %L" label raw)))
      )
    )
    when(rangeVal
      minVal = car(rangeVal)
      maxVal = cadr(rangeVal)
      unless(numVal >= minVal && numVal <= maxVal
        return(list(nil nil sprintf(nil "Parameter '%s' value %L is outside range [%L, %L]" label numVal minVal maxVal)))
      )
    )
    return(list(t numVal ""))
  )
)

;; 解析并严格校验 float 参数值；返回 (ok value errorMsg)
procedure(GLTf_litePlugin_parseFloatValue(ps raw)
  prog((label options acceptNil rangeVal minVal maxVal numVal rawEmpty)
    label     = nth(0 ps)
    options   = nth(3 ps)
    acceptNil = GLTi_assocGet('acceptNil options)
    rangeVal  = GLTi_assocGet('range options)
    rawEmpty  = null(raw) || (stringp(raw) && strlen(raw) == 0)
    if(rawEmpty then
      if(acceptNil then
        return(list(t nil ""))
      )
      return(list(nil nil sprintf(nil "Parameter '%s' requires a numeric value" label)))
    )
    cond(
      (numberp(raw)
        numVal = float(raw)
      )
      (stringp(raw)
        numVal = atof(raw t)
        if(numVal == nil then
          return(list(nil nil sprintf(nil "Parameter '%s' must be a number; got '%s'" label raw)))
        )
        numVal = float(numVal)
      )
      (t
        return(list(nil nil sprintf(nil "Parameter '%s' must be a number; got %L" label raw)))
      )
    )
    when(isNaN(numVal) || isInfinity(numVal)
      return(list(nil nil sprintf(nil "Parameter '%s' must be a finite number; got %L" label raw)))
    )
    when(rangeVal
      minVal = car(rangeVal)
      maxVal = cadr(rangeVal)
      unless(numVal >= minVal && numVal <= maxVal
        return(list(nil nil sprintf(nil "Parameter '%s' value %L is outside range [%L, %L]" label numVal minVal maxVal)))
      )
    )
    return(list(t numVal ""))
  )
)

;; 字段类型 → HI 控件
procedure(GLTf_litePlugin_buildField(label type default fieldSym @optional options)
  case(type
    ('string
      hiCreateStringField(?name fieldSym ?prompt label ?value default ?editable t ?enabled t)
    )
    ('int
      let((rangeEntry)
        rangeEntry = if(options then assoc('range options) else nil)
        if(rangeEntry then
          hiCreateIntField(?name fieldSym ?prompt label ?value default
            ?acceptNil t ?range cadr(rangeEntry) ?editable t ?enabled t)
        else
          hiCreateIntField(?name fieldSym ?prompt label ?value default
            ?acceptNil t ?editable t ?enabled t)
        )
      )
    )
    ('float
      let((rangeEntry floatVal)
        rangeEntry = if(options then assoc('range options) else nil)
        floatVal = if(default then float(default) else nil)
        if(rangeEntry then
          hiCreateFloatField(?name fieldSym ?prompt label ?value floatVal
            ?acceptNil t ?range cadr(rangeEntry) ?editable t ?enabled t)
        else
          hiCreateFloatField(?name fieldSym ?prompt label ?value floatVal
            ?acceptNil t ?editable t ?enabled t)
        )
      )
    )
    ('libName
      ddHiCreateLibraryComboField(?name fieldSym ?prompt label
        ?value default ?defValue default)
    )
    ('cellName
      ddHiCreateCellComboField(?name fieldSym ?prompt label
        ?value default ?defValue default)
    )
    ('viewName
      let((vtEntry viewTypesVal)
        vtEntry = if(options then assoc('viewTypes options) else nil)
        viewTypesVal = if(vtEntry then cadr(vtEntry) else nil)
        cond(
          ((vtEntry && viewTypesVal == 'all)
            ddHiCreateViewComboField(?name fieldSym ?prompt label
              ?value default ?defValue default))
          ((vtEntry && listp(viewTypesVal) && viewTypesVal)
            ddHiCreateViewComboField(?name fieldSym ?prompt label
              ?value default ?defValue default ?viewTypes viewTypesVal))
          (t
            ddHiCreateViewComboField(?name fieldSym ?prompt label
              ?value default ?defValue default ?viewTypes '("schematic")))
        )
      )
    )
    ('file
      hiCreateFileSelectorField(?name fieldSym ?mode 'anyFile ?prompt label
        ?value default ?editable t ?enabled t)
    )
    ('dir
      hiCreateFileSelectorField(?name fieldSym ?mode 'directoryOnly ?prompt label
        ?value default ?editable t ?enabled t)
    )
    ('boolean
      hiCreateBooleanButton(?name fieldSym ?buttonText label ?value default ?buttonLocation 'left)
    )
    (t
      hiCreateStringField(?name fieldSym ?prompt label ?value "" ?editable t ?enabled t)
    )
  )
)

;; 表单创建
procedure(GLTf_litePlugin_createForm(id spec)
  let((label funcName paramSpecs cv fields y idx fieldSyms runBtn form
       hasLibName hasCellName hasViewName needsAutoLib needsAutoCell
       libFieldSym cellFieldSym viewFieldSym prev libToCellSym cellToViewSym)
    label      = nth(0 spec)
    funcName   = nth(1 spec)
    paramSpecs = nth(2 spec)

    ;; 获取当前 cellView（一次 errset，供 default 自动取值复用）
    cv = errset(geGetEditCellView())
    cv = if(cv then car(cv) else nil)

    ;; 预扫描：检测是否需要自动插入 lib/cell 筛选项
    hasLibName = nil
    hasCellName = nil
    hasViewName = nil
    foreach(ps paramSpecs
      case(nth(1 ps)
        ('libName   hasLibName = t)
        ('cellName  hasCellName = t)
        ('viewName  hasViewName = t)
      )
    )
    needsAutoLib  = (hasCellName || hasViewName) && !hasLibName
    needsAutoCell = hasViewName && !hasCellName

    fields = nil
    y = 20
    libFieldSym = nil
    cellFieldSym = nil
    viewFieldSym = nil
    libToCellSym = nil   ; cell 的上游 lib 字段 sym（nil=不联动）
    cellToViewSym = nil  ; view 的上游 cell 字段 sym（nil=不联动）

    ;; 第1行：func 字段（只读，显示目标函数名）
    fields = append1(fields
      list(hiCreateStringField(
        ?name 'funcField ?prompt "func:"
        ?value sprintf(nil "%L" funcName) ?editable nil ?enabled t)
        20:y 700:30 60))
    y = y + 40

    ;; 自动插入 libName（仅筛选，非回调参数）
    when(needsAutoLib
      libFieldSym = 'GLT_lp_lib_auto
      fields = append1(fields
        list(ddHiCreateLibraryComboField(?name libFieldSym ?prompt "Library"
               ?value if(cv then cv~>libName else "") ?defValue "")
             20:y 700:30 60))
      y = y + 40
    )

    ;; 自动插入 cellName（仅筛选，非回调参数；联动在实例化后统一建立）
    when(needsAutoCell
      cellFieldSym = 'GLT_lp_cell_auto
      fields = append1(fields
        list(ddHiCreateCellComboField(?name cellFieldSym ?prompt "Cell"
               ?value if(cv then cv~>cellName else "") ?defValue "")
             20:y 700:30 60))
      y = y + 40
    )

    ;; 遍历 paramSpecs，每个参数一个 HI 字段
    idx = 0
    fieldSyms = nil
    prev = nil  ; 上一个声明的 combo 类型，用于邻接联动判定
    foreach(ps paramSpecs
      let((psLabel psType psDefault psOptions fieldSym promptWidth field)
        psLabel  = nth(0 ps)
        psType   = nth(1 ps)
        psOptions = nth(3 ps)
        psDefault = if(nth(2 ps) then nth(2 ps)
                     else case(psType
                       ('int       nil)
                       ('float     nil)
                       ('boolean   nil)
                       ('libName   if(cv then cv~>libName else ""))
                       ('cellName  if(cv then cv~>cellName else ""))
                       ('viewName  "schematic")
                       ('file  "")
                       ('dir   "./")
                       (t      "")))
        fieldSym = concat(sprintf(nil "GLT_lp_%d" idx))
        ;; boolean 的文本在 buttonText 上；其余类型显式留出 prompt 标签宽度，避免标签被隐藏/截断
        promptWidth = if(psType == 'boolean then 0 else 110)
        ;; libName/cellName/viewName 内联创建（仅用官方签名参数，不传联动关键字）
        field = case(psType
          ('libName
            libFieldSym = fieldSym  ;; 记录首个 libName 字段
            ddHiCreateLibraryComboField(?name fieldSym ?prompt psLabel
              ?value psDefault ?defValue psDefault))
          ('cellName
            cellFieldSym = fieldSym  ;; 记录首个 cellName 字段
            ;; 邻接联动：上一个声明的参数是 libName → 链到它；
            ;; 否则若有自动插入的 lib（libFieldSym 已指向 auto sym）→ 链到 auto lib
            when(prev == 'libName || needsAutoLib
              libToCellSym = libFieldSym)
            ddHiCreateCellComboField(?name fieldSym ?prompt psLabel
              ?value psDefault ?defValue psDefault))
          ('viewName
            viewFieldSym = fieldSym
            ;; 邻接联动：上一个声明的参数是 cellName → 链到它；
            ;; 否则若有自动插入的 cell（cellFieldSym 已指向 auto sym）→ 链到 auto cell
            when(prev == 'cellName || needsAutoCell
              cellToViewSym = cellFieldSym)
            GLTf_litePlugin_buildField(psLabel psType psDefault fieldSym psOptions))
          (t
            GLTf_litePlugin_buildField(psLabel psType psDefault fieldSym psOptions))
        )
        fields = append1(fields list(field 20:y 700:30 promptWidth))
        fieldSyms = append1(fieldSyms fieldSym)
        y = y + 40
        idx = idx + 1
        when(member(psType list('libName 'cellName 'viewName))
          prev = psType)
      )
    )

    ;; 自动插入的 cell 恒以 lib（声明的或自动的）为上游——在循环后补链，
    ;; 覆盖"libName 声明在 paramSpecs 中但循环前尚未记录"的情况
    when(needsAutoCell
      libToCellSym = libFieldSym
    )

    ;; Run 按钮（最末行）
    runBtn = hiCreateButton(?name 'runBtn ?buttonText "Run"
      ?callback 'GLTf_litePluginRunCB)
    fields = append1(fields list(runBtn 20:y 80:30))

    form = hiCreateAppForm(
      ?name concat(id)
      ?formTitle label
      ?minSize list(760 y + 40)
      ?dialogStyle 'modeless
      ?dontBlock t
      ?buttonLayout 'Empty
      ?fields fields
    )

    ;; ★ 官方 LCV 联动：先实例化，再链接（顺序参照 GLT_extConn_openForm）。
    ;;   三段链（lib→cell→view）一次调用；两段分别调用。仅在存在链时实例化，
    ;;   纯 string 等无 combo 插件保持原行为（headless 下无需 instantiate 也可建）。
    when(libToCellSym || cellToViewSym
      hiInstantiateForm(form)
      cond(
        (libToCellSym && cellToViewSym
          ddHiLinkFields(get(form libToCellSym) get(form cellFieldSym) get(form viewFieldSym))
        )
        (libToCellSym
          ddHiLinkFields(get(form libToCellSym) get(form cellFieldSym))
        )
        (t
          ddHiLinkFields(get(form cellToViewSym) get(form viewFieldSym))
        )
      )
    )

    ;; 暂存 spec 和字段名到 form defstruct，供 Run 按钮读取
    form->GLT_liteSpec = spec
    form->GLT_liteFieldSyms = fieldSyms

    ;; 记入复用表
    GLTv_litePluginForms[id] = form

    form
  )
)

;; 菜单回调：打开表单（统一入口）
procedure(GLTf_litePluginCB(id)
  prog((node spec form)
    node = GLTf_findNodeById(
      GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry)) id)
    unless(node
      GLTi_writeLog('ERROR sprintf(nil "GLTf_litePluginCB: node not found for id '%s'" id))
      return(nil)
    )
    spec = let((children) children = GLTi_assocGet('children node)
      list(GLTi_assocGet('label node)
        GLTi_assocGet('funcName children)
        GLTi_assocGet('paramSpecs children)))
    form = GLTv_litePluginForms[id]
    if(form then
      hiDisplayForm(form)
    else
      form = GLTf_litePlugin_createForm(id spec)
      hiDisplayForm(form)
    )
  )
)

;; Run 按钮回调：收集参数 → 类型转换 → apply(funcName args)
procedure(GLTf_litePluginRunCB(o_field g_scope)
  prog((form spec funcName paramSpecs args idx)
    form = hiGetCurrentForm()
    spec = form->GLT_liteSpec
    funcName   = nth(1 spec)
    paramSpecs = nth(2 spec)

    ;; 目标函数必须已定义且可调用，否则报告可读错误并中止
    unless(symbolp(funcName) && isCallable(funcName)
      GLTf_litePlugin_reportError("Function Not Found"
        sprintf(nil "Target function '%L' is not defined or not callable." funcName))
      return(nil)
    )

    args = nil
    idx = 0
    foreach(ps paramSpecs
      let((psType fieldSym raw parsed)
        psType   = nth(1 ps)
        fieldSym = nth(idx form->GLT_liteFieldSyms)
        raw = get(form fieldSym)->value
        case(psType
          ('int
            parsed = GLTf_litePlugin_parseIntValue(ps raw)
            unless(car(parsed)
              GLTf_litePlugin_reportError("Invalid Parameter" caddr(parsed))
              return(nil)
            )
            args = append1(args cadr(parsed))
          )
          ('float
            parsed = GLTf_litePlugin_parseFloatValue(ps raw)
            unless(car(parsed)
              GLTf_litePlugin_reportError("Invalid Parameter" caddr(parsed))
              return(nil)
            )
            args = append1(args cadr(parsed))
          )
          ('boolean
            args = append1(args if(raw then t else nil))
          )
          (t
            args = append1(args raw)  ;; string / libName / cellName / viewName / file / dir
          )
        )
        idx = idx + 1
      )
    )

    printf("Calling: %s(" funcName)
    foreach(a args printf(" %L" a))
    printf(" )\n")
    apply(funcName args)
    printf("DONE: %s executed.\n" funcName)
    return(t)
  )
)

;; 主函数：GLT_litePlugin — 委托 GLTf_registerNode 注册，仅做 id 预生成
procedure(GLT_litePlugin(label funcName paramSpecs @optional parent)
  prog((segments id psErr)
    ;; 注册阶段校验 paramSpecs / options，非法声明直接拒绝
    psErr = GLTf_litePlugin_validateParamSpecs(paramSpecs)
    when(psErr
      return(list(nil psErr nil))
    )
    ;; 预生成 id（回调 list('GLTf_litePluginCB id) 需要）
    parent = if(parent then parent else "/")
    segments = GLTf_parseParentPath(parent)
    if(segments == 'error then
      return(list(nil sprintf(nil "Invalid parent path: '%s'" parent) nil))
    )
    id = GLTf_resolveIdConflict(
      GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
      GLTf_generateId(segments label) parent label)

    return(GLTf_registerNode(label 'litePlugin
      list('GLTf_litePluginCB id) parent id
      list(list('funcName funcName) list('paramSpecs paramSpecs))))
  )
)

;; ========== frontend/f_plugin_storage.il ==========
;; f_plugin_storage.il — 插件数据与缓存接口
;;
;; 职责：GLT_getCacheDir 与 GLT_reg* 公开 API，直接复用 b_persistence 通用 KV 引擎
;; 依赖：u_string.il、u_list_assoc.il、b_file_io.il、b_persistence.il

procedure(GLTf_configFilePath()
  let((configPath)
    configPath = nil
    when(boundp('GLTv_bootstrap) && GLTv_bootstrap
      configPath = GLTi_assocGet('configFilePath GLTv_bootstrap)
    )
    if(stringp(configPath) && strlen(configPath) > 0 then configPath else nil)
  )
)

procedure(GLTf_dataRegistryKeyValid(key)
  if(stringp(key) then
    strlen(GLTi_strTrim(key)) > 0
  else
    nil
  )
)

;; 读取注册表并校验 registry 专用键约束（非空字符串键）
procedure(GLTf_registryLoad(configPath)
  prog((loadResult)
    loadResult = GLTi_kvLoad(GLTi_dataRegistryPath(configPath) "data registry")
    when(car(loadResult)
      foreach(entry caddr(loadResult)
        unless(stringp(car(entry)) && strlen(GLTi_strTrim(car(entry))) > 0
          return(list(nil "data registry syntax error: key must be a non-empty string" nil))
        )
      )
    )
    return(loadResult)
  )
)

;; 获取已绝对化且带尾随 / 的插件共享缓存目录；不存在时自动递归创建
procedure(GLT_getCacheDir()
  prog((configPath cacheDir path dirResult makePath)
    configPath = GLTf_configFilePath()
    unless(configPath
      return(nil)
    )
    cacheDir = GLTi_pathNormalizeDir(GLTi_assocGet('cacheDir GLTv_config))
    unless(cacheDir cacheDir = "./cache/")
    path = simplifyFilename(cacheDir)
    unless(stringp(path) && strlen(path) > 0
      return(nil)
    )
    path = GLTi_pathEnsureTrailingSlash(path)
    makePath = if(GLTi_strEndsWith(path "/") then
      substring(path 1 strlen(path) - 1)
    else
      path)
    unless(GLTi_strEqual(makePath "")
      dirResult = GLTi_ensureDirectory(makePath)
      unless(car(dirResult)
        return(nil)
      )
    )
    return(path)
  )
)

;; 读取轻量化数据注册表；任何读取或文件错误均按 default 返回，不抛异常
procedure(GLT_regGet(key @optional default)
  prog((configPath loadResult entry)
    unless(GLTf_dataRegistryKeyValid(key)
      return(default)
    )
    configPath = GLTf_configFilePath()
    unless(configPath
      return(default)
    )
    loadResult = GLTf_registryLoad(configPath)
    unless(car(loadResult)
      GLTi_writeLog('WARN sprintf(nil "GLT_regGet failed: %s" cadr(loadResult)))
      return(default)
    )
    entry = assoc(key caddr(loadResult))
    return(if(entry then cadr(entry) else default))
  )
)

;; 校验 key/value 与保留前缀后更新内存条目并即时原子落盘
procedure(GLT_regSet(key value)
  prog((configPath loadResult entries saveResult)
    unless(GLTf_dataRegistryKeyValid(key)
      return(list(nil "key must be a non-empty string"))
    )
    when(GLTi_strStartsWith(key "GLT/")
      return(list(nil "key prefix 'GLT/' is reserved for framework internals"))
    )
    unless(GLTi_kvValueValid(value)
      return(list(nil "value is not serializable (unsupported type)"))
    )
    configPath = GLTf_configFilePath()
    unless(configPath
      return(list(nil "GL_Tools not initialized"))
    )
    loadResult = GLTf_registryLoad(configPath)
    unless(car(loadResult)
      return(list(nil cadr(loadResult)))
    )
    entries = GLTi_assocSet(key value caddr(loadResult))
    saveResult = GLTi_kvSave(GLTi_dataRegistryPath(configPath) entries "data registry"
      "; GL_Tools lightweight data registry — auto-generated, do not edit\n\n")
    if(car(saveResult) then
      return(list(t ""))
    else
      return(list(nil cadr(saveResult)))
    )
  )
)

;; 删除指定键并即时落盘；目标键不存在时幂等成功
procedure(GLT_regRemove(key)
  prog((configPath loadResult entries found newEntries saveResult)
    unless(GLTf_dataRegistryKeyValid(key)
      return(list(nil "key must be a non-empty string"))
    )
    when(GLTi_strStartsWith(key "GLT/")
      return(list(nil "key prefix 'GLT/' is reserved for framework internals"))
    )
    configPath = GLTf_configFilePath()
    unless(configPath
      return(list(nil "GL_Tools not initialized"))
    )
    loadResult = GLTf_registryLoad(configPath)
    unless(car(loadResult)
      return(list(nil cadr(loadResult)))
    )
    entries = caddr(loadResult)
    found = assoc(key entries)
    if(found then
      newEntries = nil
      foreach(entry entries
        unless(GLTi_strEqual(car(entry) key)
          newEntries = append1(newEntries entry)
        )
      )
      saveResult = GLTi_kvSave(GLTi_dataRegistryPath(configPath) newEntries "data registry"
        "; GL_Tools lightweight data registry — auto-generated, do not edit\n\n")
      if(car(saveResult) then
        return(list(t ""))
      else
        return(list(nil cadr(saveResult)))
      )
    else
      return(list(t ""))
    )
  )
)

;; 列出全部键名（可按前缀过滤）
procedure(GLT_regKeys(@optional prefix)
  prog((configPath loadResult keys key)
    configPath = GLTf_configFilePath()
    unless(configPath
      return(nil)
    )
    loadResult = GLTf_registryLoad(configPath)
    unless(car(loadResult)
      GLTi_writeLog('WARN sprintf(nil "GLT_regKeys failed: %s" cadr(loadResult)))
      return(nil)
    )
    keys = nil
    foreach(entry caddr(loadResult)
      key = car(entry)
      when(!stringp(prefix) || strlen(prefix) == 0 || GLTi_strStartsWith(key prefix)
        keys = append1(keys key)
      )
    )
    return(keys)
  )
)

;; ========== frontend/f_window_lifecycle.il ==========
;; f_window_lifecycle.il — 配置窗口生命周期与整窗流程模块
;;
;; 职责：窗口创建、复用、关闭、整窗回填、整窗采集、整窗校验、OK/Apply/Cancel/Defaults、防重入
;; 依赖：u_string.il（GLTi_strEqual）, u_path.il（路径规范化）, u_list_assoc.il（深拷贝）
;;       b_persistence.il（GLTi_loadConfig, GLTi_saveConfig）, b_file_io.il（GLTi_deleteCmdFile）
;;       b_script.il（GLTi_loadScripts）
;;       f_basic_config.il, f_skill_management.il, f_cmd_management.il, f_menu.il,
;;       f_builtin_plugins.il（GLTf_syncBuiltinPlugins）
;; 持有变量：GLTv_windowForm, GLTv_doneInProgress

;; 按 (name, path) 键用旧 cmdPresets 的运行期字段覆盖新列表
procedure(GLTf_mergeCmdPresets(newPresets oldPresets)
  let((result old)
    when(!listp(newPresets) newPresets = nil)
    when(!listp(oldPresets) oldPresets = nil)
    foreach(p newPresets
      when(listp(p)
        old = nil
        foreach(o oldPresets
          when(listp(o) &&
               GLTi_strEqual(GLTi_assocGet('name p) GLTi_assocGet('name o)) &&
               GLTi_pathSame(GLTi_assocGet('path p) GLTi_assocGet('path o))
            old = o
          )
        )
        result = append1(result
          if(old then
            GLTi_assocSet('lastModifiedTime GLTi_assocGet('lastModifiedTime old)
              GLTi_assocSet('executionCount GLTi_assocGet('executionCount old) p))
          else GLTf_initCmdPresetRuntime(p)))
      )
    )
    result
  )
)
procedure(GLTf_mergeDiskConfig(diskConfig oldConfig)
  let((oldRawLog diskLog)
    if(diskConfig && listp(diskConfig) then
      diskConfig = GLTi_assocSet('cmdPresets
        GLTf_mergeCmdPresets(GLTi_assocGet('cmdPresets diskConfig)
          if(oldConfig && listp(oldConfig) then
            GLTi_assocGet('cmdPresets oldConfig)
          else
            nil))
        diskConfig)
      when(oldConfig && listp(oldConfig)
        oldRawLog = GLTi_assocGet('logConfig oldConfig)
        when(listp(oldRawLog)
          diskLog = GLTi_assocGet('logConfig diskConfig)
          unless(listp(diskLog) diskLog = nil)
          diskLog = GLTi_assocSet('GLT_debug
            GLTi_assocGet('GLT_debug GLTi_logConfigEffective(oldRawLog))
            diskLog)
          diskConfig = GLTi_assocSet('logConfig diskLog diskConfig)
        )
      )
    )
    diskConfig
  )
)

;; 打开配置窗口：首次创建或复用已有窗口；加载成功且非空时以磁盘配置为准并按 (name,path) 保留运行期字段
procedure(GLTf_openConfigForm()
  prog((loadResult oldDebug)
    when(GLTv_windowForm && hiIsFormDisplayed(GLTv_windowForm)
      hiDisplayForm(GLTv_windowForm)
      return(t)
    )
    oldDebug = if(listp(GLTv_config) &&
                   listp(GLTi_assocGet('logConfig GLTv_config)) then
      GLTi_assocGet('GLT_debug
        GLTi_logConfigEffective(GLTi_assocGet('logConfig GLTv_config)))
    else
      nil
    )
    loadResult = GLTi_loadConfig(GLTi_assocGet('configFilePath GLTv_bootstrap))
    if(GLTv_windowForm then
      if(car(loadResult) && caddr(loadResult) then
        GLTv_config = GLTf_mergeDiskConfig(caddr(loadResult) GLTv_config)
        GLTi_writeLog('DEBUG "Config form reused, config reloaded from disk")
      else
        GLTi_writeLog('WARN "Config form reused, load failed/empty, keeping in-memory config")
      )
    else
      GLTf_createConfigForm()
      GLTi_writeLog('DEBUG "Config form created")
      if(car(loadResult) then
        if(caddr(loadResult) then
          GLTv_config = GLTf_mergeDiskConfig(caddr(loadResult) GLTv_config)
          GLTi_writeLog('DEBUG "Config form created, config loaded fresh")
        else
          GLTv_config = nil
          when(oldDebug
            GLTv_config = list(list('logConfig list(list('GLT_debug t))))
          )
          GLTi_writeLog('INFO "Config form created, using consumer defaults")
        )
      else
        GLTi_writeLog('WARN "Config form created, load failed")
      )
    )
    GLTv_configSnapshot = GLTi_deepCopy(GLTv_config)
    GLTv_pendingDeleteFiles = nil
    GLTf_fillConfigForm()
    hiDisplayForm(GLTv_windowForm)
    return(t)
  )
)

procedure(GLTf_createConfigForm()
  let((logDefaults tabFields page1Fields page2Fields page3Fields)
    logDefaults = GLTi_logConfigEffective(nil)

    ; === Page1: Basic Config ===
    page1Fields = list(
      list(hiCreateFrameField(?name 'filePathsFrame ?labelText "File Paths") 10:10 740:125 16)
      list(hiCreateStringField(?name 'configFileField ?prompt "Config File:" ?value "" ?editable nil ?enabled t) 30:40 600:30 120)
      list(hiCreateButton(?name 'configFileViewButton ?buttonText "View"
        ?callback 'GLTf_configFileViewButtonCB) 640:40 70:30)
      list(hiCreateFileSelectorField(?name 'cacheDirField ?mode 'directoryOnly
        ?prompt "Cache Dir:" ?value ""
        ?editable t ?enabled t
        ?modifyCallback 'GLTf_cacheDirFieldChangedCB) 30:75 600:30 120)
      list(hiCreateLabel(?name 'cacheDirHintLabel ?labelText " ") 160:105 550:20)

      list(hiCreateFrameField(?name 'logSettingsFrame ?labelText "Log Settings") 10:145 740:170 16)
      list(hiCreateFileSelectorField(?name 'logFileField ?mode 'anyFile
        ?prompt "Log File:" ?value ""
        ?editable t ?enabled t
        ?modifyCallback 'GLTf_logFileFieldChangedCB) 30:175 600:30 120)
      list(hiCreateButton(?name 'logViewButton ?buttonText "View"
        ?callback 'GLTf_logViewButtonCB) 640:175 70:30)
      list(hiCreateLabel(?name 'logFileHintLabel ?labelText " ") 160:210 550:20)
      list(hiCreateBooleanButton(?name 'logToFileCheck ?buttonText "Log To File"
        ?buttonLocation 'left
        ?value GLTi_assocGet('logToFile logDefaults)
        ?defValue GLTi_assocGet('logToFile logDefaults)) 30:240 160:30)
      list(hiCreateBooleanButton(?name 'logToCIWCheck ?buttonText "Log To CIW"
        ?buttonLocation 'left
        ?value GLTi_assocGet('logToCIW logDefaults)
        ?defValue GLTi_assocGet('logToCIW logDefaults)) 210:240 160:30)
      list(hiCreateStringField(?name 'maxLogLinesField ?prompt "Max Log Lines:" ?value ""
        ?editable t ?enabled t
        ?modifyCallback 'GLTf_maxLogLinesFieldChangedCB) 30:275 320:30 120)
    )
    page1Fields = append(page1Fields GLTf_builtinPluginsPageFields())

    ; === Page2: Skill Management ===
    page2Fields = list(
      list(hiCreateFrameField(?name 'scriptScanFrame ?labelText "Script Scan") 10:10 740:260 16)
      list(hiCreateFileSelectorField(?name 'sourceDirInputField ?mode 'directoryOnly
        ?prompt "Source Dir:" ?value ""
        ?editable t ?enabled t) 30:40 600:30 120)
      list(hiCreateButton(?name 'addSourceButton ?buttonText "Add Source"
        ?callback 'GLTf_addSourceButtonCB) 30:75 100:30)
      list(hiCreateButton(?name 'removeSourceButton ?buttonText "Remove Source"
        ?callback 'GLTf_removeSourceButtonCB) 140:75 120:30)
      list(hiCreateReportField(?name 'sourceDirsReportField
        ?headers '(("Scan" 40 left string t) ("Source Dir" 480 left string t))
        ?selectMode 'extended
        ?callback 'GLTf_sourceDirsReportFieldSelectionCB
        ?doubleClickCB 'GLTf_sourceDirsReportFieldDoubleClickCB) 30:110 610:110)
      list(hiCreateButton(?name 'scanButton ?buttonText "Scan & Add"
        ?callback 'GLTf_scanButtonCB) 30:230 100:25)
      list(hiCreateLabel(?name 'skillStatusLabel ?labelText "Scripts found: 0") 140:230 220:25)

      list(hiCreateFrameField(?name 'scriptMgmtFrame ?labelText "Script Management") 10:290 740:310 16)
      list(hiCreateFileSelectorField(?name 'scriptPathField ?mode 'existingFile
        ?prompt "Script Path:" ?value ""
        ?editable t ?enabled t) 30:320 600:30 120)
      list(hiCreateButton(?name 'addScriptButton ?buttonText "Add Script"
        ?callback 'GLTf_addScriptButtonCB) 30:355 100:30)
      list(hiCreateButton(?name 'removeScriptButton ?buttonText "Remove Script"
        ?callback 'GLTf_removeScriptButtonCB) 140:355 120:30)
      list(hiCreateReportField(?name 'skillReportField
        ?headers '(("Use" 40 left string t) ("Name" 140 left string t) ("Status" 80 left string t) ("Path" 280 left string t))
        ?selectMode 'extended
        ?callback 'GLTf_skillReportFieldSelectionCB
        ?doubleClickCB 'GLTf_skillReportFieldDoubleClickCB) 30:390 610:180)
      list(hiCreateButton(?name 'skillApplyButton ?buttonText "Apply"
        ?callback 'GLTf_skillApplyButtonCB) 290:355 80:30)
      list(hiCreateButton(?name 'reloadAllButton ?buttonText "Reload All"
        ?callback 'GLTf_reloadAllButtonCB) 380:355 100:30)
    )

    ; === Page3: CMD Management ===
    page3Fields = list(
      list(hiCreateFrameField(?name 'cmdPathFrame ?labelText "Path Setting") 10:10 740:85 16)
      list(hiCreateFileSelectorField(?name 'cmdSavePathField ?mode 'directoryOnly
        ?prompt "IL Save Path:" ?value ""
        ?editable t ?enabled t
        ?modifyCallback 'GLTf_cmdSavePathFieldChangedCB) 30:40 600:30 120)
      list(hiCreateLabel(?name 'cmdSavePathHintLabel ?labelText " ") 160:70 550:20)

      list(hiCreateFrameField(?name 'cmdSettingFrame ?labelText "CMD Setting") 10:105 740:245 16)
      list(hiCreateStringField(?name 'cmdNameField ?prompt "Name:" ?value ""
        ?editable t ?enabled t
        ?modifyCallback 'GLTf_cmdNameFieldChangedCB) 30:135 320:30 120)
      list(hiCreateBooleanButton(?name 'cmdReminderCheck ?buttonText "Confirm on re-run"
        ?buttonLocation 'left
        ?value nil
        ?defValue nil) 370:135 180:30)
      list(hiCreateMLTextField(?name 'cmdCommandField ?prompt "Command:"
        ?value ""
        ?defValue "") 30:170 590:110 120)
      list(hiCreateButton(?name 'cmdRunButton ?buttonText "Run"
        ?callback 'GLTf_cmdRunButtonCB) 630:170 80:25)
      list(hiCreateLabel(?name 'cmdHintLabel ?labelText " ") 210:305 500:25)
      list(hiCreateButton(?name 'cmdAddButton ?buttonText "Add"
        ?callback 'GLTf_cmdAddButtonCB) 30:305 80:30)
      list(hiCreateButton(?name 'cmdRemoveButton ?buttonText "Remove"
        ?callback 'GLTf_cmdRemoveButtonCB) 120:305 80:30)

      list(hiCreateFrameField(?name 'cmdCommandsFrame ?labelText "Commands") 10:365 740:285 16)
      list(hiCreateButton(?name 'cmdInsertToMenuButton ?buttonText "Insert to Menu"
        ?callback 'GLTf_cmdInsertToMenuButtonCB) 30:395 120:30)
      list(hiCreateButton(?name 'cmdRemoveFromMenuButton ?buttonText "Remove from Menu"
        ?callback 'GLTf_cmdRemoveFromMenuButtonCB) 160:395 140:30)
      list(hiCreateButton(?name 'cmdRefreshButton ?buttonText "Refresh"
        ?callback 'GLTf_cmdRefreshButtonCB) 600:395 80:30)
      list(hiCreateButton(?name 'cmdToggleAllButton ?buttonText "Insert All to Menu"
        ?callback 'GLTf_cmdToggleAllButtonCB) 30:610 150:30)
      list(hiCreateButton(?name 'cmdTransferButton ?buttonText "Move to Skill"
        ?callback 'GLTf_cmdTransferButtonCB) 540:610 120:30)
      list(hiCreateReportField(?name 'cmdPresetsReportField
        ?headers '(("Menu" 55 left string t) ("Src" 45 left string t) ("Name" 130 left string t)
                   ("Path" 225 left string t) ("Cnt" 45 left int t) ("Modified" 115 left string t) ("Rem" 35 left string t))
        ?selectMode 'extended
        ?callback 'GLTf_cmdPresetsReportFieldSelectionCB
        ?doubleClickCB 'GLTf_cmdPresetsReportFieldDoubleClickCB) 30:440 680:155)
    )

    tabFields = hiCreateTabField(
      ?name 'configTab
      ?tabs list("Basic Config" "Skill Management" "CMD Management")
      ?pageBase 'tabPage
      ?tabPlacement 'top
      ?fields list(page1Fields page2Fields page3Fields)
    )

    GLTv_windowForm = hiCreateAppForm(
      ?name 'GLT_ConfigForm
      ?formTitle "GL_Tools Config"
      ?initialSize list(780 760)
      ?dialogStyle 'modeless
      ?dontBlock t
      ?buttonLayout '(OKCancelApply (Defaults GLTf_defaultsCB))
      ?callback list('GLTf_submitCB 'GLTf_cancelCB)
      ?unmapAfterCB t
      ?fields list(list(tabFields 10:10 760:690))
    )

    ; -- Page1: cacheDirField --
    GLTv_windowForm->configTab->tabPage_Basic_Config->cacheDirField->hiSimplifyFilename = t
    GLTv_windowForm->configTab->tabPage_Basic_Config->cacheDirField->hiFileDialogCaption = "Select Cache Directory"

    ; -- Page1: logFileField --
    GLTv_windowForm->configTab->tabPage_Basic_Config->logFileField->hiSimplifyFilename = t
    GLTv_windowForm->configTab->tabPage_Basic_Config->logFileField->hiFileDialogCaption = "Select Log File"
    GLTv_windowForm->configTab->tabPage_Basic_Config->logFileField->hiFileDialogFilter = "Log File (*.log);;All Files (*)"

    ; -- Page2: sourceDirInputField --
    GLTv_windowForm->configTab->tabPage_Skill_Management->sourceDirInputField->hiSimplifyFilename = t
    GLTv_windowForm->configTab->tabPage_Skill_Management->sourceDirInputField->hiFileDialogCaption = "Select Source Directory"

    ; -- Page2: scriptPathField --
    GLTv_windowForm->configTab->tabPage_Skill_Management->scriptPathField->hiSimplifyFilename = t
    GLTv_windowForm->configTab->tabPage_Skill_Management->scriptPathField->hiFileDialogCaption = "Select SKILL Script"
    GLTv_windowForm->configTab->tabPage_Skill_Management->scriptPathField->hiFileDialogFilter = "SKILL Script (*.il *.ils);;All Files (*)"

    ; -- Page3: cmdSavePathField --
    GLTv_windowForm->configTab->tabPage_CMD_Management->cmdSavePathField->hiSimplifyFilename = t
    GLTv_windowForm->configTab->tabPage_CMD_Management->cmdSavePathField->hiFileDialogCaption = "Select CMD Save Directory"
  )
)

;; 将 GLTv_config 中消费方关心的值回填到三页控件（缺键/类型错误由消费端回退默认）
procedure(GLTf_fillConfigForm()
  GLTf_fieldSet('tabPage_Basic_Config 'configFileField GLTi_assocGet('configFilePath GLTv_bootstrap))
  GLTf_fieldSet('tabPage_Basic_Config 'cacheDirField GLTf_cacheDirEffective())
  let((rawLog logSub)
    rawLog = GLTi_assocGet('logConfig GLTv_config)
    unless(listp(rawLog)
      GLTi_writeLog('WARN "logConfig missing or invalid during form fill, using defaults")
    )
    logSub = GLTi_logConfigEffective(rawLog)
    GLTf_fieldSet('tabPage_Basic_Config 'logFileField GLTi_assocGet('logFilePath logSub))
    GLTf_fieldSet('tabPage_Basic_Config 'logToFileCheck GLTi_assocGet('logToFile logSub))
    GLTf_fieldSet('tabPage_Basic_Config 'logToCIWCheck GLTi_assocGet('logToCIW logSub))
    GLTf_fieldSet('tabPage_Basic_Config 'maxLogLinesField
      sprintf(nil "%d" GLTi_assocGet('maxLogLines logSub)))
  )
  GLTf_fillBuiltinPluginFields(GLTv_config)
  GLTf_sourceDirsReportFieldRefresh()
  GLTf_skillReportFieldRefresh()
  GLTf_fieldSet('tabPage_Skill_Management 'skillStatusLabel "")
  GLTf_fieldSet('tabPage_CMD_Management 'cmdSavePathField GLTf_cmdSavePathEffective())
  GLTf_cmdPresetsReportFieldRefresh()
  GLTf_fieldSetEnabled('tabPage_Skill_Management 'removeSourceButton nil)
  GLTf_fieldSetEnabled('tabPage_Skill_Management 'removeScriptButton nil)
  GLTf_fieldSetEnabled('tabPage_CMD_Management 'cmdRemoveButton nil)
  GLTf_fieldSetEnabled('tabPage_CMD_Management 'cmdTransferButton nil)
  GLTf_fieldSetEnabled('tabPage_CMD_Management 'cmdInsertToMenuButton nil)
  GLTf_fieldSetEnabled('tabPage_CMD_Management 'cmdRemoveFromMenuButton nil)
)

;; 从三页控件采集当前值；以内存配置为底，保留未知顶层键与 logConfig 未知子键
procedure(GLTf_collectConfigData()
  let((config logNew maxRaw sources scripts presets)
    config = if(listp(GLTv_config) then GLTv_config else nil)
    logNew = GLTi_logConfigEffective(GLTi_assocGet('logConfig config))
    logNew = GLTi_assocSet('logFilePath GLTf_fieldRead('tabPage_Basic_Config 'logFileField) logNew)
    logNew = GLTi_assocSet('logToFile GLTf_fieldRead('tabPage_Basic_Config 'logToFileCheck) logNew)
    logNew = GLTi_assocSet('logToCIW GLTf_fieldRead('tabPage_Basic_Config 'logToCIWCheck) logNew)
    maxRaw = GLTf_fieldRead('tabPage_Basic_Config 'maxLogLinesField)
    logNew = GLTi_assocSet('maxLogLines
      if(stringp(maxRaw) && !GLTi_strEqual(GLTi_strTrim(maxRaw) "") then atoi(maxRaw) else maxRaw)
      logNew)
    sources = GLTi_assocGet('skillSourceDirs config)
    scripts = GLTi_assocGet('skillScripts config)
    presets = GLTi_assocGet('cmdPresets config)
    config = GLTi_assocSet('cacheDir GLTf_fieldRead('tabPage_Basic_Config 'cacheDirField) config)
    config = GLTi_assocSet('cmdSavePath GLTf_fieldRead('tabPage_CMD_Management 'cmdSavePathField) config)
    config = GLTi_assocSet('logConfig logNew config)
    config = GLTi_assocSet('skillSourceDirs if(listp(sources) then sources else nil) config)
    config = GLTi_assocSet('skillScripts if(listp(scripts) then scripts else nil) config)
    config = GLTi_assocSet('cmdPresets if(listp(presets) then presets else nil) config)
    config = GLTi_assocSet('builtinPlugins GLTf_collectBuiltinPluginSettings() config)
    config
  )
)

;; 路径字段校验：返回 nil 表示合法，否则返回 "字段: 原因"
procedure(GLTf_pathFieldError(label value isDir)
  let((str)
    str = if(stringp(value) then GLTi_strTrim(value) else "")
    cond(
      ((!stringp(value)) sprintf(nil "%s: must be a string" label))
      (GLTi_strEqual(str "") sprintf(nil "%s: value is empty" label))
      (isDir
        if(GLTi_pathNormalizeDir(str) then nil else
          sprintf(nil "%s: invalid directory path" label))
      )
      (t
        if(GLTi_pathNormalizeFile(str) then nil else
          sprintf(nil "%s: invalid file path" label))
      )
    )
  )
)

;; 校验 config 对象各消费字段并规范化路径；其余键原样保留
;; 返回 (t config) 或 (nil 错误信息)
procedure(GLTf_validateConfigData(config)
  let((validatedConfig errors key val logNew err message)
    validatedConfig = nil
    errors = nil
    foreach(entry config
      key = car(entry)
      val = cadr(entry)
      cond(
        ((key == 'cacheDir)
          err = GLTf_pathFieldError("Cache Dir" val t)
          if(err then errors = append1(errors err)
            else validatedConfig = cons(list(key GLTi_pathNormalizeDir(val)) validatedConfig)
          )
        )
        ((key == 'cmdSavePath)
          err = GLTf_pathFieldError("IL Save Path" val t)
          if(err then errors = append1(errors err)
            else validatedConfig = cons(list(key GLTi_pathNormalizeDir(val)) validatedConfig)
          )
        )
        ((key == 'logConfig)
          logNew = GLTi_logConfigEffective(val)
          err = GLTf_pathFieldError("Log File"
            GLTi_assocGet('logFilePath logNew) nil)
          if(err then errors = append1(errors err)
            else
              logNew = GLTi_assocSet('logFilePath
                GLTi_pathNormalizeFile(GLTi_assocGet('logFilePath logNew))
                logNew)
              validatedConfig = cons(list(key logNew) validatedConfig)
          )
        )
        (t
          validatedConfig = cons(entry validatedConfig)
        )
      )
    )
    if(errors then
      message = ""
      foreach(err errors
        message = if(GLTi_strEqual(message "") then err else strcat(message "\n" err))
      )
      list(nil message)
    else
      list(t reverse(validatedConfig))
    )
  )
)

;; 窗口底部标准完成按钮统一回调（Apply / OK / Close / Quit）
procedure(GLTf_submitCB(form)
  prog((config validated saveResult answer loadResult previousLoaded info
        path deleteResult)
    if(GLTv_doneInProgress then
      GLTi_writeLog('WARN "Submit blocked: already in progress")
      return(nil))
    when(hiIsForm(form) hiSetCallbackStatus(form nil))
    GLTv_doneInProgress = t
    unwindProtect(
      prog(nil
        config = GLTf_collectConfigData()
        validated = GLTf_validateConfigData(config)
        unless(car(validated)
          GLTi_writeLog('WARN sprintf(nil "Submit aborted: %s" cadr(validated)))
          GLTf_showWarningDialog("Invalid Configuration" cadr(validated))
          when(hiIsForm(form) hiSetCallbackStatus(form nil))
          return(nil))

        config = cadr(validated)
        GLTv_config = config
        GLTf_fieldSet('tabPage_Basic_Config 'cacheDirField GLTi_assocGet('cacheDir config))
        GLTf_fieldSet('tabPage_Basic_Config 'logFileField
          GLTi_assocGet('logFilePath GLTi_assocGet('logConfig config)))
        GLTf_fieldSet('tabPage_CMD_Management 'cmdSavePathField GLTi_assocGet('cmdSavePath config))

        previousLoaded = GLTi_assocGet('loadedPaths GLTv_registry)
        loadResult = GLTi_loadScripts(GLTi_assocGet('skillScripts config) nil previousLoaded)
        when(car(loadResult)
          info = cadr(loadResult)
          GLTf_skillRecordLoadResult(nil previousLoaded
            GLTi_assocGet('failures info) caddr(loadResult))
        )

        saveResult = GLTi_saveConfig(GLTi_assocGet('configFilePath GLTv_bootstrap) GLTv_config)
        unless(car(saveResult)
          GLTi_writeLog('ERROR sprintf(nil "Save failed: %s" cadr(saveResult)))
          answer = GLTf_askYesNoDialog("Save Failed" "Write failed. Retry?")
          unless(answer
            GLTi_writeLog('INFO "Save retry declined")
            when(hiIsForm(form) hiSetCallbackStatus(form nil))
            return(nil))
          saveResult = GLTi_saveConfig(GLTi_assocGet('configFilePath GLTv_bootstrap) GLTv_config)
          unless(car(saveResult)
            GLTi_writeLog('ERROR sprintf(nil "Save failed on retry: %s, changes lost" cadr(saveResult)))
            when(hiIsForm(form) hiSetCallbackStatus(form nil))
            return(nil))
        )

        foreach(path GLTv_pendingDeleteFiles
          unless(GLTf_cmdPresetPathReferenced(path)
            deleteResult = GLTi_deleteCmdFile(path)
            unless(car(deleteResult)
              GLTi_writeLog('WARN sprintf(nil "Delete pending CMD file failed: %s (%s)"
                path cadr(deleteResult)))
            )
          )
        )
        GLTv_pendingDeleteFiles = nil
        GLTv_configSnapshot = GLTi_deepCopy(GLTv_config)

        GLTf_pathHintRefresh('tabPage_Basic_Config 'cacheDirHintLabel
          GLTf_fieldRead('tabPage_Basic_Config 'cacheDirField)
          GLTf_cacheDirEffective() "Invalid path format")
        GLTf_pathHintRefresh('tabPage_Basic_Config 'logFileHintLabel
          GLTf_fieldRead('tabPage_Basic_Config 'logFileField)
          GLTf_logFilePathEffective() "Invalid path format")
        GLTf_pathHintRefresh('tabPage_CMD_Management 'cmdSavePathHintLabel
          GLTf_fieldRead('tabPage_CMD_Management 'cmdSavePathField)
          GLTf_cmdSavePathEffective() "Invalid dir path format")

        GLTf_skillReportFieldRefresh()
        GLTf_refreshCmdItems()
        GLTf_syncBuiltinPlugins(GLTv_config)
        GLTf_rebuildMenu()
        GLTi_writeLog('INFO "Submit completed")
        when(hiIsForm(form) hiSetCallbackStatus(form t))
        return(t)
      )
      GLTv_doneInProgress = nil
    )
  )
)

;; Cancel 按钮回调
procedure(GLTf_cancelCB(form)
  GLTi_writeLog('DEBUG "Config form cancelled")
  when(boundp('GLTv_configSnapshot)
    GLTv_config = GLTf_mergeDiskConfig(GLTi_deepCopy(GLTv_configSnapshot) GLTv_config)
    GLTv_configSnapshot = nil
  )
  GLTv_pendingDeleteFiles = nil
  GLTv_windowForm = nil
  GLTv_doneInProgress = nil
  t
)

;; Defaults 按钮回调
procedure(GLTf_defaultsCB(form)
  let((logDefaults)
    GLTi_writeLog('DEBUG "Defaults reset")
    logDefaults = GLTi_logConfigEffective(nil)

    GLTf_fieldSet('tabPage_Basic_Config 'cacheDirField GLTf_cacheDirDefault())
    GLTf_fieldSet('tabPage_Basic_Config 'logFileField GLTi_assocGet('logFilePath logDefaults))
    GLTf_fieldSet('tabPage_Basic_Config 'logToFileCheck GLTi_assocGet('logToFile logDefaults))
    GLTf_fieldSet('tabPage_Basic_Config 'logToCIWCheck GLTi_assocGet('logToCIW logDefaults))
    GLTf_fieldSet('tabPage_Basic_Config 'maxLogLinesField
      sprintf(nil "%d" GLTi_assocGet('maxLogLines logDefaults)))
    GLTf_fieldSet('tabPage_CMD_Management 'cmdSavePathField GLTi_cmdSavePathDefault())

    GLTf_fieldSet('tabPage_Skill_Management 'sourceDirInputField "")
    GLTf_fieldSet('tabPage_Skill_Management 'scriptPathField "")
    GLTf_fieldSet('tabPage_CMD_Management 'cmdNameField "")
    GLTf_fieldSet('tabPage_CMD_Management 'cmdReminderCheck nil)
    GLTf_fieldSet('tabPage_CMD_Management 'cmdCommandField "")
    GLTf_defaultsBuiltinPluginFields()

    GLTf_pathHintRefresh('tabPage_Basic_Config 'cacheDirHintLabel
      GLTf_fieldRead('tabPage_Basic_Config 'cacheDirField)
      GLTf_cacheDirEffective() "Invalid path format")
    GLTf_pathHintRefresh('tabPage_Basic_Config 'logFileHintLabel
      GLTf_fieldRead('tabPage_Basic_Config 'logFileField)
      GLTf_logFilePathEffective() "Invalid path format")
    GLTf_pathHintRefresh('tabPage_CMD_Management 'cmdSavePathHintLabel
      GLTf_fieldRead('tabPage_CMD_Management 'cmdSavePathField)
      GLTf_cmdSavePathEffective() "Invalid dir path format")
    t
  )
)

;; ========== frontend/f_bootstrap.il ==========
;; f_bootstrap.il — 系统启动入口模块
;;
;; 职责：零参/可选路径初始化、加载通用配置、启动脚本与菜单
;; 依赖：b_persistence.il（GLTi_loadConfig）、b_script.il（GLTi_loadScripts）、
;;       u_path.il（GLTi_pathSame）、f_cmd_management.il（GLTf_initCmdPresetsRuntime）、
;;       f_builtin_plugins.il（GLTf_syncBuiltinPlugins）
;;       f_menu.il（GLTf_initSystemItems, GLTf_refreshCmdItems, GLTf_rebuildMenu）
;; 持有变量：GLTv_bootstrap

;; 输入：configFilePath — 可选配置文件路径；loaderFilePath — 可选工具自身路径
;; 输出：恒返回 t
;; 功能：首次调用时确定配置路径（缺省 "./GLT_config.dat"，交由 CIW 原生解析）；
;;       重复调用仅刷新菜单（幂等）
procedure(GLT_init(@optional configFilePath loaderFilePath)
  prog((loadResult configPath loaderPath newConfigPath)
    when(boundp('GLTv_bootstrap) && GLTv_bootstrap &&
         GLTi_assocGet('configFilePath GLTv_bootstrap)
      newConfigPath = nil
      when(stringp(configFilePath) && strlen(GLTi_strTrim(configFilePath)) > 0
        newConfigPath = GLTi_strTrim(configFilePath)
        when(!GLTi_pathSame(newConfigPath GLTi_assocGet('configFilePath GLTv_bootstrap))
          GLTi_writeLog('WARN sprintf(nil
            "GL_Tools already initialized with config '%s'; ignoring new configFilePath '%s'"
            GLTi_assocGet('configFilePath GLTv_bootstrap) newConfigPath))
        )
      )
      GLTv_initDone = t
      GLTf_initSystemItems()
      GLTf_refreshCmdItems()
      GLTf_rebuildMenu()
      GLTi_writeLog('INFO "GL_Tools re-initialized (menu refreshed)")
      return(t)
    )
    when(!boundp('GLTv_bootstrap)
      GLTv_bootstrap = nil
    )
    GLTv_initDone = nil
    GLTv_menuDirty = nil
    loaderPath = loaderFilePath
    unless(stringp(loaderPath) && strlen(loaderPath) > 0
      loaderPath = if(GLTv_bootstrap then
        GLTi_assocGet('loaderFilePath GLTv_bootstrap)
      else
        nil)
    )
    if(stringp(configFilePath) && strlen(GLTi_strTrim(configFilePath)) > 0 then
      configPath = GLTi_strTrim(configFilePath)
    else
      configPath = "./GLT_config.dat"
    )
    GLTv_bootstrap = list(
      list('configFilePath configPath)
      list('loaderFilePath loaderPath)
    )
    loadResult = GLTi_loadConfig(configPath)
    if(car(loadResult) then
      if(caddr(loadResult) then
        GLTv_config = caddr(loadResult)
        GLTi_writeLog('DEBUG sprintf(nil "Config loaded: %s" configPath))
      else
        GLTv_config = nil
        GLTi_writeLog('INFO "Config empty, using consumer defaults")
      )
    else
      GLTv_config = nil
      GLTi_writeLog('WARN sprintf(nil "Config load failed: %s, using consumer defaults"
        cadr(loadResult)))
    )
    when(GLTv_config && assoc('cmdPresets GLTv_config)
      GLTv_config = GLTi_assocSet('cmdPresets
        GLTf_initCmdPresetsRuntime(GLTi_assocGet('cmdPresets GLTv_config))
        GLTv_config)
    )
    GLTf_initSystemItems()
    GLTf_refreshCmdItems()
    GLTf_syncBuiltinPlugins(GLTv_config)
    let((loadResult2 scripts)
      loadResult2 = GLTi_loadScripts(GLTi_assocGet('skillScripts GLTv_config) nil
        GLTi_assocGet('loadedPaths GLTv_registry))
      when(car(loadResult2)
        GLTv_registry = GLTi_assocSet('loadedPaths caddr(loadResult2) GLTv_registry)
        scripts = GLTi_assocGet('skillScripts GLTv_config)
        GLTi_writeLog('INFO sprintf(nil "Scripts loaded: %d"
          if(listp(scripts) then length(scripts) else 0)))
      )
    )
    GLTv_initDone = t
    GLTf_scheduleMenuRebuild()
    GLTi_writeLog('INFO "GL_Tools initialized")
    return(t)
  )
)

;; ========== builtin_plugins/GLT_debug_tools.il ==========
;; GLT_debug_tools.il — GL_Tools 插件：全局变量查看器 + Debug开关
;;
;; 类型: 声明式内置插件；加载只登记元数据，不自动挂菜单
;; 启用: Basic Config → Built-in Plugins → Debug Panel

GLT_debugTools_form = nil
GLT_debugTools_version = "V1.1.0"

;; 表单创建
procedure(GLT_debugTools_createForm()
  let((L R colW boxH y fields
        bFX bFY bFW bFH cFX cFY cFW cFH
        rFX rFY rFW rFH pFX pFY pFW pfH
        debugCheck refreshBtn
        verField lineField doneField
        bootFrame bootField
        cfgFrame  cfgField
        regFrame  regField
        plugFrame plugField)

    L = 20        ; 左列x
    R = 390       ; 右列x
    colW = 350    ; 列宽
    boxH = 180    ; 文本框高

    ;; ---- 顶部工具栏 ----
    debugCheck = hiCreateBooleanButton(
      ?name 'debugCheck
      ?buttonText "Debug Logging"
      ?buttonLocation 'left
      ?value GLT_debugTools_readDebugState()
      ?callback 'GLT_debugTools_debugToggleCB
    )
    refreshBtn = hiCreateButton(
      ?name 'refreshBtn ?buttonText "Refresh"
      ?callback 'GLT_debugTools_refreshCB
    )

    ;; ---- 简单值 ----
    verField = hiCreateStringField(
      ?name 'verField ?prompt "Version:" ?value "" ?editable nil ?enabled t)
    lineField = hiCreateStringField(
      ?name 'lineField ?prompt "Log Lines:" ?value "" ?editable nil ?enabled t)
    doneField = hiCreateStringField(
      ?name 'doneField ?prompt "Done:" ?value "" ?editable nil ?enabled t)

    ;; ---- 2x2 数据区 ----
    bootFrame = hiCreateFrameField(?name 'bootFrame ?labelText "Bootstrap")
    bootField  = hiCreateMLTextField(
      ?name 'bootField ?prompt "GLTv_bootstrap" ?value "" ?editable nil ?enabled t)

    cfgFrame = hiCreateFrameField(?name 'cfgFrame ?labelText "Config")
    cfgField  = hiCreateMLTextField(
      ?name 'cfgField ?prompt "GLTv_config" ?value "" ?editable nil ?enabled t)

    regFrame = hiCreateFrameField(?name 'regFrame ?labelText "Registry")
    regField  = hiCreateMLTextField(
      ?name 'regField ?prompt "GLTv_registry" ?value "" ?editable nil ?enabled t)

    plugFrame = hiCreateFrameField(?name 'plugFrame ?labelText "Plugins")
    plugField  = hiCreateMLTextField(
      ?name 'plugField ?prompt "Plugin Globals" ?value "" ?editable nil ?enabled t)

    ;; ---- 布局（所有坐标预计算完再嵌 2D 属性） ----
    ; row 0: toolbar
    y = 20
    fields = list(
      list(debugCheck  L:y  180:30)
      list(refreshBtn  R:y  90:30)
    )
    ; row 1: simple values
    y = y + 45
    fields = append1(fields list(verField    L:y   200:30  70))
    fields = append1(fields list(lineField   R:y   170:30  70))
    fields = append1(fields list(doneField   580:y 140:30  50))

    ; row 2: bootstrap + config
    y = y + 50
    bFX = L + 10
    bFY = y + 10
    bFW = colW - 20
    bFH = boxH - 20
    cFX = R + 10
    cFY = y + 10
    cFW = colW - 20
    cFH = boxH - 20
    fields = append1(fields list(bootFrame   L:y   colW:boxH   16))
    fields = append1(fields list(bootField   bFX:bFY  bFW:bFH  120))
    fields = append1(fields list(cfgFrame    R:y   colW:boxH   16))
    fields = append1(fields list(cfgField    cFX:cFY  cFW:cFH  120))

    ; row 3: registry + plugins
    y = y + boxH + 20
    rFX = L + 10
    rFY = y + 10
    rFW = colW - 20
    rFH = boxH - 20
    pFX = R + 10
    pFY = y + 10
    pFW = colW - 20
    pfH = boxH - 20
    fields = append1(fields list(regFrame    L:y   colW:boxH   16))
    fields = append1(fields list(regField    rFX:rFY  rFW:rFH  120))
    fields = append1(fields list(plugFrame   R:y   colW:boxH   16))
    fields = append1(fields list(plugField   pFX:pFY  pFW:pfH  120))

    GLT_debugTools_form = hiCreateAppForm(
      ?name 'GLT_debugToolsForm
      ?formTitle "GL_Tools Debug Panel"
      ?initialSize list(760 y + boxH + 20)
      ?dialogStyle 'modeless
      ?dontBlock t
      ?buttonLayout 'Empty
      ?fields fields
    )

    GLT_debugTools_refreshForm()
  )
)

;; 递归格式化 — 缩进嵌套结构，每行一条
procedure(GLT_debugTools_pprint(data @optional (indent 0))
  let((pad result)
    pad = GLT_debugTools_mkPad(indent)
    cond(
      (eq(data nil)
        "nil"
      )
      (listp(data) && eq(length(data) 0)
        "()"
      )
      (listp(data)
        result = ""
        foreach(item data
          if(listp(item) && length(item) == 2 && symbolp(car(item)) then
            result = strcat(result
              sprintf(nil "%s(%s %s)\n" pad
                car(item) GLT_debugTools_pprint(cadr(item) indent + 1)))
          else
            result = strcat(result
              sprintf(nil "%s%s\n" pad GLT_debugTools_pprint(item indent + 1)))
          )
        )
        result
      )
      (t sprintf(nil "%L" data))
    )
  )
)
procedure(GLT_debugTools_mkPad(n)
  let((s i)
    s = ""
    for(i 0 n - 1 s = strcat(s "  "))
    s
  )
)

;; 表单回填
procedure(GLT_debugTools_refreshForm()
  let((form)
    form = GLT_debugTools_form
    form->debugCheck->value = GLT_debugTools_readDebugState()
    form->verField->value   = GLTv_version
    form->lineField->value  = if(boundp('GLTv_logLineCount) then
      sprintf(nil "%L" GLTv_logLineCount) else "-")
    form->doneField->value  = if(boundp('GLTv_doneInProgress) then
      sprintf(nil "%L" GLTv_doneInProgress) else "-")
    form->bootField->value  = if(boundp('GLTv_bootstrap) then
      GLT_debugTools_pprint(GLTv_bootstrap) else "nil")
    form->cfgField->value   = if(boundp('GLTv_config) then
      GLT_debugTools_pprint(GLTv_config) else "nil")
    form->regField->value   = if(boundp('GLTv_registry) then
      GLT_debugTools_pprint(GLTv_registry) else "nil")
    form->plugField->value  = GLT_debugTools_listPlugins()
  )
)

;; 插件列表
procedure(GLT_debugTools_listPlugins()
  let((lines)
    lines = ""
    when(boundp('GLT_extConn_version)
      lines = strcat(lines sprintf(nil "extract_connectivity  %s  form=%L\n"
        GLT_extConn_version GLT_extConn_form))
    )
    lines = strcat(lines sprintf(nil "debug_tools          %s  form=%L\n"
      GLT_debugTools_version GLT_debugTools_form))
    lines
  )
)

;; Debug 状态
procedure(GLT_debugTools_readDebugState()
  let((logEntry debugEntry)
    logEntry = if(boundp('GLTv_config) && listp(GLTv_config) then
      assoc('logConfig GLTv_config) else nil)
    debugEntry = if(logEntry && listp(cadr(logEntry)) then
      assoc('GLT_debug cadr(logEntry)) else nil)
    if(debugEntry then cadr(debugEntry) else nil)
  )
)

;; 回调
procedure(GLT_debugTools_openForm()
  if(GLT_debugTools_form then
    GLT_debugTools_refreshForm()
    hiDisplayForm(GLT_debugTools_form)
  else
    GLT_debugTools_createForm()
    hiDisplayForm(GLT_debugTools_form)
  )
)
procedure(GLT_debugTools_refreshCB(o_field g_scope)
  GLT_debugTools_refreshForm()
)

;; hiCreateBooleanButton symbol回调仅收 t/nil (ref/skuiref/chap8:6923)
procedure(GLT_debugTools_debugToggleCB(value)
  if(value then GLT_debugOn() else GLT_debugOff())
)

;; 声明式内置插件：仅在用户启用时注册菜单
procedure(GLT_debugTools_enable()
  let((ret)
    ret = GLT_addMenuItem("debug panel" ?callback 'GLT_debugTools_openForm)
    if(car(ret) then list(caddr(ret)) else nil)
  )
)

GLT_registerBuiltinPlugin('debugTools "Debug Panel" 'GLT_debugTools_enable)

;; ========== builtin_plugins/GLT_extract_connectivity.il ==========
;; GLT_extract_connectivity.il — GL_Tools 插件：原理图连接关系提取
;;
;; 类型: 声明式内置插件；加载只登记元数据，不自动挂菜单
;; 启用: Basic Config → Built-in Plugins → Extract Connectivity
;; 功能: 弹出配置窗口 → 选择 Schematic → 提取连接关系 → 输出紧凑文本文件
;; 依赖: GL_Tools 已加载 (提供公开菜单与缓存 API)
;;
;; 输出格式 (OCR友好):
;;   M <moduleName>
;;   P <port1>:<dir1>,<port2>:<dir2>,...
;;   I <cellRef>,<instName>,<pin1>=<net1>,<pin2>=<net2>,...
;;   E

;; ---- 全局变量: 窗口句柄 ----
GLT_extConn_form = nil
;; ---- 版本号（全局常量，参照主程序 GLTv_version） ----
GLT_extConn_version = "V1.1.0"

;; 原生字符串裁剪（插件零依赖 GLTi_* 内部工具）
procedure(GLT_extConn_trim(text)
  let((a b)
    text = if(stringp(text) then text else "")
    a = 1
    b = strlen(text)
    while(a <= b && member(substring(text a 1) list(" " "\t" "\r" "\n"))
      a = a + 1
    )
    while(b >= a && member(substring(text b 1) list(" " "\t" "\r" "\n"))
      b = b - 1
    )
    if(a <= b then substring(text a b - a + 1) else "")
  )
)

;; 默认输出路径：优先使用插件共享缓存目录，否则回退当前工作目录
procedure(GLT_extConn_defaultOutPath(cellName)
  let((cacheDir fileName)
    cellName = GLT_extConn_trim(cellName)
    fileName = if(strlen(cellName) > 0 then
      strcat(cellName "_netlist.txt")
    else
      "netlist.txt"
    )
    cacheDir = nil
    when(isCallable('GLT_getCacheDir)
      cacheDir = GLT_getCacheDir()
    )
    if(stringp(cacheDir) && strlen(cacheDir) > 0 then
      strcat(cacheDir fileName)
    else
      strcat("./" fileName)
    )
  )
)

;; 窗口创建
procedure(GLT_extConn_createForm(@optional (cv nil))
  let((fields
        libField cellField viewField
        filterField libFilterField outPathField
        runButton viewButton
        defaultFilter defaultLibFilter defaultOutPath
        defaultLib defaultCell defaultView)

    ;; 默认值（cv 由调用方传入，nil 时使用空默认值）
    defaultLib  = if(cv then cv~>libName  else "")
    defaultCell = if(cv then cv~>cellName else "")
    defaultView = if(cv then cv~>viewName else "schematic")
    defaultFilter    = "VDD VSS VNW VPW"
    defaultLibFilter = "basic"
    defaultOutPath   = GLT_extConn_defaultOutPath(if(cv then cv~>cellName else nil))

    ;; ---- 互动式 Library / Cell / View 三级联动 ----
    libField = ddHiCreateLibraryComboField(
      ?name    'libField
      ?prompt  "Library"
      ?value   defaultLib
      ?defValue defaultLib
    )

    cellField = ddHiCreateCellComboField(
      ?name    'cellField
      ?prompt  "Cell"
      ?value   defaultCell
      ?defValue defaultCell
      ?callback "GLT_extConn_cellChangedCB( GLT_extConn_form )"
    )

    viewField = ddHiCreateViewComboField(
      ?name       'viewField
      ?prompt     "View"
      ?value      defaultView
      ?defValue   defaultView
      ?viewTypes  '("schematic")
    )

    ;; 字段: 过滤引脚名 (空格分隔, 大小写不敏感)
    filterField = hiCreateStringField(
      ?name 'filterField
      ?prompt "Filter Pins (space-separated):"
      ?value defaultFilter
      ?editable t
      ?enabled t
    )

    ;; 字段: 跳过库名 (空格分隔, 精确匹配)
    libFilterField = hiCreateStringField(
      ?name 'libFilterField
      ?prompt "Skip Libraries (space-separated):"
      ?value defaultLibFilter
      ?editable t
      ?enabled t
    )

    ;; 字段: 输出文件路径 (互动式文件选择, 可新建)
    outPathField = hiCreateFileSelectorField(
      ?name    'outPathField
      ?mode    'anyFile
      ?prompt  "Output File:"
      ?value   defaultOutPath
      ?defValue defaultOutPath
      ?editable t
      ?enabled  t
    )

    ;; 按钮: Run — 执行提取
    runButton = hiCreateButton(
      ?name 'runButton
      ?buttonText "Run"
      ?callback 'GLT_extConn_runCB
    )

    ;; 按钮: View — 查看输出文件
    viewButton = hiCreateButton(
      ?name 'viewButton
      ?buttonText "View"
      ?callback 'GLT_extConn_viewCB
    )

    fields = list(
      list(libField         20:20   700:30  210)
      list(cellField        20:60   700:30  210)
      list(viewField        20:100  700:30  210)
      list(filterField      20:140  700:30  210)
      list(libFilterField   20:180  700:30  210)
      list(outPathField     20:220  700:30  210)
      list(runButton        20:275   90:30)
      list(viewButton      120:275   90:30)
    )

    GLT_extConn_form = hiCreateAppForm(
      ?name 'GLT_extConnForm
      ?formTitle "Extract Connectivity"
      ?initialSize list(760 340)
      ?dialogStyle 'modeless
      ?dontBlock t
      ?buttonLayout 'Empty
      ?fields fields
    )

    ;; 设置 file selector 对话框属性
    GLT_extConn_form->outPathField->hiFileDialogCaption = "Save Output As"
    GLT_extConn_form->outPathField->hiFileDialogFilter = "Text (*.txt);;All Files (*)"
    GLT_extConn_form->outPathField->hiSimplifyFilename = t
  )
)

;; 菜单回调: 打开配置窗口
procedure(GLT_extConn_openForm()
  let((cv)
    ;; 安全获取当前 cellView（无 schematic 窗口时 errset 静默返回 nil）
    cv = errset(geGetEditCellView())
    cv = if(cv then car(cv) else nil)

    if(GLT_extConn_form then
      ;; 窗口已存在 → 复用，只刷新默认值
      GLT_extConn_fillForm(cv)
      hiDisplayForm(GLT_extConn_form)
    else
      ;; 首次创建 → 创建 → instantiate → link → display
      GLT_extConn_createForm(cv)
      hiInstantiateForm(GLT_extConn_form)
      ddHiLinkFields(
        GLT_extConn_form->libField
        GLT_extConn_form->cellField
        GLT_extConn_form->viewField
      )
      hiDisplayForm(GLT_extConn_form)
    )
  )
)

;; 表单回填：将当前 cellView 的默认值写入已有窗口字段
procedure(GLT_extConn_fillForm(cv)
  let((defaultLib defaultCell defaultView defaultOutPath)
    defaultLib  = if(cv then cv~>libName  else "")
    defaultCell = if(cv then cv~>cellName else "")
    defaultView = if(cv then cv~>viewName else "schematic")
    defaultOutPath = GLT_extConn_defaultOutPath(if(cv then cv~>cellName else nil))
    GLT_extConn_form->libField->value     = defaultLib
    GLT_extConn_form->cellField->value    = defaultCell
    GLT_extConn_form->viewField->value    = defaultView
    GLT_extConn_form->outPathField->value = defaultOutPath
  )
)

;; Cell 变更回调：Cell 切换时自动更新 Output File 路径
;; 由 ddHiCreateCellComboField ?callback 以 string 形式注册：
;;   "GLT_extConn_cellChangedCB( GLT_extConn_form )"
procedure(GLT_extConn_cellChangedCB(form)
  let((cellName)
    cellName = form->cellField->value
    when(cellName && neq(cellName "")
      form->outPathField->value = GLT_extConn_defaultOutPath(cellName)
    )
  )
)

;; View 回调: 用 view() 打开当前输出路径中的文件
;; 签名遵循 hiCreateButton callback 规范: (o_field g_scope)
procedure(GLT_extConn_viewCB(o_field g_scope)
  let((outPath)
    outPath = GLT_extConn_form->outPathField->value
    if(outPath && isFile(outPath) then
      view(outPath)
    else
      hiDisplayAppDBox(
        ?name 'GLT_extConnViewErr
        ?dialogType hicWarningDialog
        ?buttonLayout 'Close
        ?dboxBanner "File Not Found"
        ?dboxText sprintf(nil "Output file does not exist yet:\n%s\n\nClick Run first." outPath)
      )
    )
  )
)

;; Run 回调: 读取窗口参数 → 打开 cellView → 执行提取
;; 签名遵循 hiCreateButton callback 规范: (o_field g_scope)
procedure(GLT_extConn_runCB(o_field g_scope)
  prog((cv libName cellName viewName filterStr libFilterStr outPath
       filterList libFilterList
       outPort instTable pinTable
       nets instName cellRef instLibName pinName netName
       connCount excludedCount skippedCount
       it inst allInsts pins pinEnt)

    ;; 读取表单值 (从全局窗口句柄)
    libName  = GLT_extConn_form->libField->value
    cellName = GLT_extConn_form->cellField->value
    viewName = GLT_extConn_form->viewField->value

    unless(libName && cellName && viewName
      printf("ERROR: Library/Cell/View must be specified!\n")
      hiDisplayAppDBox(
        ?name 'GLT_extConnLibErr
        ?dialogType hicErrorDialog
        ?buttonLayout 'Close
        ?dboxBanner "Error"
        ?dboxText "Please specify Library, Cell, and View."
      )
      return(nil)
    )

    ;; 打开目标 cellView
    cv = dbOpenCellViewByType(libName cellName viewName "" "r")
    unless(cv
      printf("ERROR: Cannot open %s/%s/%s\n" libName cellName viewName)
      hiDisplayAppDBox(
        ?name 'GLT_extConnOpenErr
        ?dialogType hicErrorDialog
        ?buttonLayout 'Close
        ?dboxBanner "Error"
        ?dboxText sprintf(nil "Cannot open cellview:\n%s/%s/%s" libName cellName viewName)
      )
      return(nil)
    )

    filterStr    = GLT_extConn_form->filterField->value
    libFilterStr = GLT_extConn_form->libFilterField->value
    outPath      = GLT_extConn_form->outPathField->value

    ;; 解析过滤列表 (空格分隔 → list)
    filterList    = GLT_extConn_parseFilterList(filterStr)
    libFilterList = GLT_extConn_parseFilterList(libFilterStr)

    printf("Extracting netlist: %s/%s/%s ...\n" libName cellName viewName)
    printf("  Output:      %s\n" outPath)
    printf("  Pin filter:  %L\n" filterList)
    printf("  Lib filter:  %L\n" libFilterList)

    outPort = outfile(outPath "w")
    connCount    = 0
    excludedCount = 0
    skippedCount  = 0
    instTable    = makeTable("instTable" nil)
    pinTable     = makeTable("pinTable" nil)

    ;; ---- 遍历 net 收集连接 ----
    nets = cv~>nets
    when(nets
      foreach(n nets
        netName = n~>name
        unless(netName
          netName = sprintf(nil "n%d" connCount)
        )

        when(n~>instTerms
          foreach(it n~>instTerms
            pinName = if(it~>term then it~>term~>name else nil)
            ;; 未绑定实例（如依赖库缺失）可能没有 term；跳过无效 pin，避免提取中断
            when(pinName
              inst    = it~>inst
              instLibName = inst~>libName

              ;; 检查 lib 过滤 (先于 pin 过滤, 性能更优)
              if(GLT_extConn_strInList(instLibName libFilterList) then
                skippedCount = skippedCount + 1
              else
                ;; 检查 pin 过滤 (大小写不敏感)
                if(GLT_extConn_strInListNoCase(pinName filterList) then
                  excludedCount = excludedCount + 1
                else
                  instName = inst~>name
                  cellRef  = inst~>cellName

                  unless(instTable[instName]
                    instTable[instName] = cellRef
                  )
                  unless(pinTable[instName]
                    pinTable[instName] = nil
                  )
                  pinTable[instName] = cons(list(pinName netName) pinTable[instName])
                  connCount = connCount + 1
                )
              )
            )
          )
        )
      )
    )

    ;; ---- M: module名 ----
    fprintf(outPort "M %s\n" cv~>cellName)

    ;; ---- P: 端口 (每行最多6个) ----
    let((ports cnt pp)
      ports = cv~>terminals
      when(ports
        cnt = 0
        foreach(pp ports
          cnt = cnt + 1
          if(equal(cnt 1) then
            fprintf(outPort "P %s:%s" pp~>name pp~>direction)
          else
            fprintf(outPort ",%s:%s" pp~>name pp~>direction)
          )
          if(equal(cnt 6) then
            fprintf(outPort "\n")
            cnt = 0
          )
        )
        unless(equal(cnt 0)
          fprintf(outPort "\n")
        )
      )
    )

    ;; ---- I: 器件 (逗号分隔, 按 instName 排序) ----
    allInsts = nil
    foreach(k instTable
      allInsts = cons(k allInsts)
    )
    allInsts = sort(allInsts 'alphalessp)

    foreach(instName allInsts
      cellRef = instTable[instName]
      pins = pinTable[instName]
      pins = reverse(pins)

      fprintf(outPort "I %s,%s" cellRef instName)
      foreach(pinEnt pins
        fprintf(outPort ",%s=%s" car(pinEnt) cadr(pinEnt))
      )
      fprintf(outPort "\n")
    )

    ;; ---- E: end ----
    fprintf(outPort "E\n")
    close(outPort)

    ;; 关闭打开的 cellView
    dbClose(cv)

    printf("\nDONE: %s\n" outPath)
    printf("  Instances:   %d\n" length(allInsts))
    printf("  Connections: %d\n" connCount)
    printf("  Filtered:    %d\n" excludedCount)
    printf("  Skipped:     %d\n" skippedCount)
    printf("============================================================\n\n")

    ;; 成功弹窗
    hiDisplayAppDBox(
      ?name 'GLT_extConnDone
      ?dialogType hicInformationDialog
      ?buttonLayout 'Close
      ?dboxBanner "Extraction Complete"
      ?dboxText sprintf(nil
        "Output: %s\nInstances: %d\nConnections: %d\nFiltered pins: %d\nSkipped libs: %d"
        outPath length(allInsts) connCount excludedCount skippedCount
      )
    )
    return(t)
  )
)

;; 辅助函数

;; 解析空格/制表符分隔的过滤列表 → list
procedure(GLT_extConn_parseFilterList(str)
  prog((result current ch i len)
    result = nil
    current = ""
    unless(stringp(str)
      return(nil)
    )
    len = strlen(str)
    for(i 1 len
      ch = substring(str i 1)
      if(ch == " " || ch == "\t" then
        unless(equal(current "")
          result = append1(result current)
          current = ""
        )
      else
        current = strcat(current ch)
      )
    )
    unless(equal(current "")
      result = append1(result current)
    )
    return(result)
  )
)

;; 检查字符串是否在列表中 (精确匹配, 大小写敏感)
procedure(GLT_extConn_strInList(str lst)
  let((found)
    found = nil
    foreach(item lst
      when(equal(str item)
        found = t
      )
    )
    found
  )
)

;; 检查字符串是否在列表中 (大小写不敏感)
procedure(GLT_extConn_strInListNoCase(str lst)
  let((found upperStr)
    found = nil
    when(stringp(str) || symbolp(str)
      upperStr = upperCase(str)
      foreach(item lst
        when(stringp(item) || symbolp(item)
          when(equal(upperStr upperCase(item))
            found = t
          )
        )
      )
    )
    found
  )
)

;; 声明式内置插件：仅在用户启用时注册菜单
procedure(GLT_extConn_enable()
  let((ret)
    ret = GLT_addMenuItem("connectivity" ?callback 'GLT_extConn_openForm ?parent "/Extract/")
    if(car(ret) then list(caddr(ret)) else nil)
  )
)

GLT_registerBuiltinPlugin('extractConn "Extract Connectivity" 'GLT_extConn_enable)

;; ========== builtin_plugins/GLT_lib_swap.il ==========
;; GLT_lib_swap.il — GL_Tools 插件：原理图器件库替换 (Lib A -> Lib B)
;;
;; 类型: 声明式内置插件；加载只登记元数据，不自动挂菜单
;; 菜单路径: Tools > Lib Swap A->B（启用后）
;; 功能: 将所选 cellView 中所有引用库 A 的 instance 直接替换 master
;;       为库 B 中同名同视图的 cell，并保存。
;; 依赖: GL_Tools 已加载 (提供 GLT_litePlugin)

GLT_libSwap_version = "V1.1.0"

;; 核心功能：指定 cellView 中 instance 的库引用 A 替换为 B
procedure(GLT_libSwap_run(lib cell view srcLib dstLib)
  let((cv (count 0) targetMaster)
    cv = dbOpenCellViewByType(lib cell view nil "a")
    when(cv
      foreach(inst cv~>instances
        when(inst~>libName == srcLib
          targetMaster = dbOpenCellViewByType(dstLib inst~>cellName inst~>viewName nil "r")
          when(targetMaster
            inst~>master = targetMaster
            count++
          )
        )
      )
      schCheck(cv)
      when(count > 0 dbSave(cv))
      printf("GLT_libSwap: 替换完成，%s/%s/%s 共替换 %d 个器件 (%s -> %s)。\n"
             lib cell view count srcLib dstLib)
    )
  )
)

;; 声明式内置插件：仅在用户启用时注册菜单 (Tools > Lib Swap A->B)
procedure(GLT_libSwap_enable()
  let((ret)
    ret = GLT_litePlugin("Lib Swap A->B" 'GLT_libSwap_run list(
      list("Library"    'libName)
      list("Cell"       'cellName)     ;; 联动上面的 lib
      list("View"       'viewName "schematic")  ;; 联动 lib + cell
      list("Source Lib (A)" 'libName)
      list("Target Lib (B)" 'libName)
    ) "/Tools/")
    if(car(ret) then list(caddr(ret)) else nil)
  )
)

GLT_registerBuiltinPlugin('libSwap "Lib Swap A->B" 'GLT_libSwap_enable)

;; ========== builtin_plugins/GLT_setup_manager.il ==========
;; ==============================================================================
;; GLT_setup_manager.il - v37 Setup Manager for Virtuoso Bridge 2.0
;;
;; One CIW has one active daemon and one explicitly configured vbgl.il.
;; This tool never scans directories, never stores tokens, and never touches
;; daemon processes belonging to other CIWs.
;;
;; v21 (P-367): the candidate names lived in this tool's own setup_manager.cfg
;; `daemon_ids` entry; nothing is parsed from or written to vbgl.il.  Clicking
;; a card calls VBStart(?daemonId <id>) in strict mode; VBStatus().state
;; reports conflict directly and the tool never renames or retries
;; automatically.  Clicking the online card stops it.  Auto-load intercepts
;; load, hands the single-process VBGLDaemonId queue (VBGL_DAEMON_ID read via
;; getShellEnvVar first, then the configured candidates) to VBStart() once.
;; VBGLStatusHook = 'GLT_setupMgr_refresh drives all UI refreshes.
;;
;; v22 (P-443): vbgl.il validation reads only the bundled VBGLRegistry block
;; (user, apply.host/port, daemon.ver) as data; old loose VBGLUser/... headers
;; are rejected.  The file body is never loaded by validation.
;;
;; v23: settings/candidates live in GL_Tools public plugin storage
;; (GLT_regGet/GLT_regSet key "setup_manager/config"); no own cfg file.
;;
;; v24: GL_Tools 1.0.0 public API only; local trim helper and GLT_addMenuItem
;; without touching GLTv_* / GLTi_* internals.
;;
;; v25: Manage changes auto-save; the former Save button is now Reload.
;;
;; v26: optional auto-update checkbox calls VBReload() for outdated online daemons.
;;
;; v27: auto-update defaults to on; stored false still disables it.
;;
;; v28: status icons are generated at runtime as XPM in the GL_Tools cache;
;; the plugin remains a single distributable .il file.
;;
;; v29: Connection facts split into USER/APPLY and ENDPOINT/VER/PID rows;
;; warning/update note stays separate.
;;
;; v30: runtime status icons use SVG with the original white-ring/dark-color look.
;;
;; v31: USER/APPLY/ENDPOINT lines split; Update daemon moved to Manage.
;;
;; v32: remove the low-value "order = fallback; at least one id" hint.
;;
;; v33: remove hiCreateButton ?toolTip (IC617 rejects it); keep IC617/IC618
;; compatible button creation.
;;
;; v34: auto-update tracks the outdated flag combination, so reload transitions
;; cannot re-arm the same request; only an online non-outdated state re-arms it.
;;
;; v35: Manage candidate rows start below the new-id row (no overlap).
;;
;; v36: Connect fact rows use the 16 px HI label height (18 px row pitch, so
;; IC617 and IC618 both render without overlap); empty values display "-".
;;
;; v37: Connect first page holds 16 cards; all daemon IDs live in a GLT-style
;; report list with a per-ID "1st" flag (first_page_ids); USER/APPLY/ENDPOINT/
;; VER/PID each have their own row; no total-ID cap.
;;
;; UI building blocks: hiCreateButton / hiCreateLabel / hiCreateStringField,
;; hiCreateReportField / hiReportGetSelectedItems (GL_Tools Skill/CMD list
;; pattern), string button callbacks, symbol report callbacks, hiAddFields /
;; hiDeleteFields on a tab page, hiSetFieldEnabled, hiSetFormBlock /
;; hiUpdateFormBlock.
;; ==============================================================================

GLT_setupMgr_form = nil
GLT_setupMgr_version = "V1.1.0"
GLT_setupMgr_identityLabel = nil
GLT_setupMgr_stateLabel = nil
GLT_setupMgr_factsLabel = nil
GLT_setupMgr_secondaryLabel = nil
GLT_setupMgr_detailLabel = nil
GLT_setupMgr_verLabel = nil
GLT_setupMgr_pidLabel = nil
GLT_setupMgr_noteLabel = nil
GLT_setupMgr_emptyLabel = nil
GLT_setupMgr_countLabel = nil
GLT_setupMgr_countLabel2 = nil
GLT_setupMgr_iconCache = nil
GLT_setupMgr_statusLabel = nil
GLT_setupMgr_manageStatusLabel = nil

GLT_setupMgr_busy = nil
GLT_setupMgr_bootstrapped = nil
GLT_setupMgr_configError = nil
GLT_setupMgr_vbglPath = ""
GLT_setupMgr_autoLoad = nil
GLT_setupMgr_autoUpdate = t
GLT_setupMgr_autoUpdateSeenKey = nil
GLT_setupMgr_currentLoadedPath = nil
GLT_setupMgr_stopping = nil
GLT_setupMgr_lastPhase = ""
GLT_setupMgr_lastResult = ""

;; Candidate cards (first page only) and all configured IDs.
GLT_setupMgr_FIRST_PAGE_MAX = 16
GLT_setupMgr_candidates = nil
GLT_setupMgr_firstPage = nil
GLT_setupMgr_cardFields = nil     ; list(list(id buttonSymbol) ...)
GLT_setupMgr_cardSymbols = nil    ; symbols to delete before the next render
GLT_setupMgr_seq = 0

;; ============================================================================
;; small helpers
;; ============================================================================

procedure(GLT_setupMgr_startsWith(text prefix)
  let((n)
    n = strlen(prefix)
    stringp(text) && strlen(text) >= n && equal(substring(text 1 n) prefix)
  )
)

procedure(GLT_setupMgr_trim(text)
  let((a b)
    text = if(stringp(text) text "")
    a = 1
    b = strlen(text)
    while(a <= b && member(substring(text a 1) list(" " "\t" "\r" "\n"))
      a = a + 1
    )
    while(b >= a && member(substring(text b 1) list(" " "\t" "\r" "\n"))
      b = b - 1
    )
    if(a <= b substring(text a b - a + 1) "")
  )
)

procedure(GLT_setupMgr_unquote(text)
  let((n)
    text = GLT_setupMgr_trim(text)
    n = strlen(text)
    if(n >= 2
       && equal(substring(text 1 1) "\"")
       && equal(substring(text n 1) "\"")
      substring(text 2 n - 2)
      text
    )
  )
)

procedure(GLT_setupMgr_lineValue(line key)
  let((parts value tail)
    parts = parseString(line "=")
    if(length(parts) >= 2 && equal(GLT_setupMgr_trim(car(parts)) key) then
      value = GLT_setupMgr_trim(cadr(parts))
      foreach(tail cddr(parts)
        value = strcat(value "=" tail)
      )
      GLT_setupMgr_unquote(value)
    else
      nil
    )
  )
)

procedure(GLT_setupMgr_expandPath(path)
  let((text)
    text = if(stringp(path) GLT_setupMgr_trim(path) "")
    when(GLT_setupMgr_startsWith(text "~/")
      text = strcat(getShellEnvVar("HOME") substring(text 2))
    )
    text
  )
)

procedure(GLT_setupMgr_validIdP(id)
  stringp(id) && pcreMatchp("^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$" id)
)

;; ---------------------------------------------------------------------------
;; GL_Tools plugin storage (public GLT_regGet / GLT_regSet), no own file
;; ---------------------------------------------------------------------------

;; Keep the first-page subset in candidate order, unique, and capped at 16.
procedure(GLT_setupMgr_normalizeFirstPage()
  let((out)
    out = nil
    foreach(id GLT_setupMgr_candidates
      when(member(id GLT_setupMgr_firstPage) && !member(id out)
        when(length(out) < GLT_setupMgr_FIRST_PAGE_MAX
          out = append1(out id)
        )
      )
    )
    GLT_setupMgr_firstPage = out
  )
)

procedure(GLT_setupMgr_loadConfig()
  prog(nil
    let((settings entry firstPageGiven key value bad seen item)
      GLT_setupMgr_vbglPath = ""
      GLT_setupMgr_autoLoad = nil
      GLT_setupMgr_autoUpdate = t
      GLT_setupMgr_autoUpdateSeenKey = nil
      GLT_setupMgr_candidates = nil
      GLT_setupMgr_firstPage = nil
      GLT_setupMgr_configError = nil
      unless(GLT_setupMgr_fnP('GLT_regGet)
        GLT_setupMgr_configError = "GL_Tools plugin storage unavailable"
        return(nil)
      )
      settings = GLT_regGet("setup_manager/config" nil)
      when(settings
        unless(listp(settings)
          GLT_setupMgr_configError = "invalid setup_manager storage config"
          return(nil)
        )
        bad = nil
        seen = nil
        foreach(item settings
          when(!bad
            if(!listp(item) || length(item) != 2 || !stringp(car(item)) then
              bad = t
            else
              key = car(item)
              value = cadr(item)
              when(member(key seen) bad = t)
              seen = append1(seen key)
              cond(
                ((equal key "vbgl_path")
                  unless(stringp(value) bad = t))
                ((equal key "auto_load_on_start")
                  unless(equal(value t) || equal(value nil) bad = t))
                ((equal key "auto_update")
                  unless(equal(value t) || equal(value nil) bad = t))
                ((equal key "daemon_ids")
                  unless(stringp(value) bad = t))
                ((equal key "first_page_ids")
                  unless(stringp(value) bad = t))
                (t bad = t)
              )
            )
          )
        )
        when(bad
          GLT_setupMgr_configError = "invalid setup_manager storage config"
          return(nil)
        )
        entry = assoc("vbgl_path" settings)
        when(entry GLT_setupMgr_vbglPath =
          GLT_setupMgr_expandPath(cadr(entry)))
        entry = assoc("auto_load_on_start" settings)
        when(entry GLT_setupMgr_autoLoad = if(equal(cadr(entry) t) t nil))
        entry = assoc("auto_update" settings)
        when(entry GLT_setupMgr_autoUpdate = if(equal(cadr(entry) t) t nil))
        entry = assoc("daemon_ids" settings)
        when(entry GLT_setupMgr_candidates =
          GLT_setupMgr_parseIds(cadr(entry)))
        entry = assoc("first_page_ids" settings)
        when(entry
          GLT_setupMgr_firstPage = GLT_setupMgr_parseIds(cadr(entry))
          firstPageGiven = t)
      )
      when(!firstPageGiven
        GLT_setupMgr_firstPage = GLT_setupMgr_candidates
      )
      GLT_setupMgr_normalizeFirstPage()
      return(t)
    )
  )
)

procedure(GLT_setupMgr_saveConfig()
  prog(nil
    let((result)
      unless(GLT_setupMgr_fnP('GLT_regSet)
        GLT_setupMgr_lastResult = "GL_Tools plugin storage unavailable"
        return(nil)
      )
      result = errset(GLT_regSet("setup_manager/config"
        list(
          list("vbgl_path" GLT_setupMgr_vbglPath)
          list("auto_load_on_start" if(GLT_setupMgr_autoLoad t nil))
          list("auto_update" if(GLT_setupMgr_autoUpdate t nil))
          list("daemon_ids"
            GLT_setupMgr_joinIds(GLT_setupMgr_candidates))
          list("first_page_ids"
            GLT_setupMgr_joinIds(GLT_setupMgr_firstPage))
        )))
      when(result result = car(result))
      unless(result && car(result)
        GLT_setupMgr_lastResult =
          sprintf(nil "failed to save setup_manager settings: %L"
            if(result cadr(result) "unknown"))
        return(nil)
      )
      return(t)
    )
  )
)

;; ---------------------------------------------------------------------------
;; read-only vbgl.il validation
;; ---------------------------------------------------------------------------

;; Result: (ready reason path user apply_host apply_port ver)
;; The first payload block is read as data only; readstring never evaluates it.
procedure(GLT_setupMgr_parenBalance(text)
  let((i n ch depth inString escaped)
    i = 1
    n = strlen(text)
    depth = 0
    inString = nil
    escaped = nil
    while(i <= n
      ch = substring(text i 1)
      cond(
        (inString
          cond(
            (escaped escaped = nil)
            ((ch == "\\") escaped = t)
            ((ch == "\"") inString = nil)
          ))
        ((ch == "\"") inString = t)
        ((ch == "(") depth = depth + 1)
        ((ch == ")") depth = depth - 1)
      )
      i = i + 1
    )
    depth
  )
)

;; Convert readstring's unevaluated list(...) nodes into plain data lists.
procedure(GLT_setupMgr_unwrapList(value)
  if(listp(value) && equal(car(value) 'list) then
    let((out)
      out = nil
      foreach(item cdr(value)
        out = append1(out GLT_setupMgr_unwrapList(item))
      )
      out
    )
  else
    value
  )
)

procedure(GLT_setupMgr_registryGet(registry section key)
  let((entry pair)
    entry = assoc(section registry)
    when(entry
      if(key
        progn(
          pair = assoc(key cadr(entry))
          when(pair cadr(pair))
        )
        cadr(entry)
      )
    )
  )
)

procedure(GLT_setupMgr_validateVbgl(path)
  prog(nil
    let((handle line firstLine marker registryText registry registryDone
        balance user applyHost applyPort ver parsed userOk
        portNumber portOk verOk)
    unless(path && stringp(path) && GLT_setupMgr_startsWith(path "/")
      return(list(nil "path must be absolute" path nil nil nil nil nil))
    )
    unless(path && stringp(path) && isFile(path)
      return(list(nil "missing" path nil nil nil nil nil))
    )
    unless(equal(pcreReplace(pcreCompile(".*/") path "" 0) "vbgl.il")
      return(list(nil "file name must be vbgl.il" path nil nil nil nil nil))
    )
    handle = errset(infile(path))
    unless(handle && car(handle)
      return(list(nil "unreadable" path nil nil nil nil nil))
    )
    handle = car(handle)
    firstLine = t
    marker = nil
    while(gets(line handle)
      line = GLT_setupMgr_trim(line)
      when(strlen(line) > 0
        when(firstLine
          firstLine = nil
          marker = equal(line "; @vbgl v2")
        )
        when(marker && !registryDone
          if(!registryText && GLT_setupMgr_startsWith(line "VBGLRegistry =") then
            registryText = GLT_setupMgr_lineValue(line "VBGLRegistry")
            balance = GLT_setupMgr_parenBalance(registryText)
          else if(registryText then
            registryText = strcat(registryText " " line)
            balance = GLT_setupMgr_parenBalance(registryText)
          )
          )
          when(registryText && balance == 0 registryDone = t)
        )
      )
    )
    close(handle)
    when(registryText && GLT_setupMgr_startsWith(registryText "list(")
      parsed = errset(readstring(registryText))
      when(parsed parsed = car(parsed))
      when(listp(parsed) && equal(car(parsed) 'list)
        parsed = GLT_setupMgr_unwrapList(parsed))
      when(listp(parsed)
        registry = parsed
        user = GLT_setupMgr_registryGet(registry "user" nil)
        applyHost = GLT_setupMgr_registryGet(registry "apply" "host")
        applyPort = GLT_setupMgr_registryGet(registry "apply" "port")
        ver = GLT_setupMgr_registryGet(registry "daemon" "ver")
      )
    )
    userOk = stringp(user) && pcreMatchp("^[A-Za-z0-9][A-Za-z0-9._-]{0,14}$" user)
    portNumber = if(fixp(applyPort) applyPort 0)
    portOk = portNumber >= 1 && portNumber <= 65535
    verOk = stringp(ver) && (equal(ver "v5d") || equal(ver "v6d"))
    return(list(
      marker && registry && userOk && stringp(applyHost) && strlen(applyHost) > 0
        && portOk && verOk
      if(!marker then "first line is not ; @vbgl v2"
      else if(!registry then "missing VBGLRegistry"
      else if(!userOk then "invalid VBGLRegistry user"
      else if(!stringp(applyHost) || strlen(applyHost) == 0 then
        "missing VBGLRegistry apply.host"
      else if(!portOk then "invalid VBGLRegistry apply.port"
      else if(!verOk then "invalid VBGLRegistry daemon.ver"
      else ""))))))
      path user applyHost if(portOk portNumber nil) ver
      ))
    )
  )
)

;; Space separated candidate names -> unique, validated list.
procedure(GLT_setupMgr_parseIds(text)
  let((ids)
    ids = nil
    foreach(id parseString(if(stringp(text) text "") " ")
      when(GLT_setupMgr_validIdP(id) && !member(id ids)
        ids = append1(ids id)
      )
    )
    ids
  )
)

;; Validated ids -> the single space separated string used in plugin storage
;; and in the auto-load VBGLDaemonId queue.
procedure(GLT_setupMgr_joinIds(ids)
  let((text)
    text = ""
    foreach(id ids
      when(GLT_setupMgr_validIdP(id)
        text = if(strlen(text) > 0 strcat(text " " id) id)))
    text
  )
)

procedure(GLT_setupMgr_appendUnique(ids id)
  if(member(id ids) ids append1(ids id))
)

;; ---------------------------------------------------------------------------
;; auto-load queue (tool layer only)
;; ---------------------------------------------------------------------------

;; The core only accepts the single SKILL variable VBGLDaemonId.  Auto-load
;; merges, in order and without duplicates: VBGL_DAEMON_ID from the start
;; environment (read here with getShellEnvVar), a pre-existing VBGLDaemonId,
;; then the plugin-storage candidates.  Manual card clicks never build a
;; queue; they pass one strict VBStart(?daemonId <id>).
procedure(GLT_setupMgr_autoQueue()
  let((ids)
    ids = nil
    foreach(id GLT_setupMgr_parseIds(getShellEnvVar("VBGL_DAEMON_ID"))
      ids = GLT_setupMgr_appendUnique(ids id)
    )
    when(boundp('VBGLDaemonId) && stringp(VBGLDaemonId)
      foreach(id GLT_setupMgr_parseIds(VBGLDaemonId)
        ids = GLT_setupMgr_appendUnique(ids id)
      )
    )
    foreach(id GLT_setupMgr_candidates
      ids = GLT_setupMgr_appendUnique(ids id)
    )
    ids
  )
)

;; ---------------------------------------------------------------------------
;; VBStatus helpers
;; ---------------------------------------------------------------------------

procedure(GLT_setupMgr_fnP(name)
  getd(name)
)

procedure(GLT_setupMgr_status()
  if(GLT_setupMgr_fnP('VBStatus)
    let((value)
      value = errset(VBStatus())
      when(value value = car(value))
      value
    )
    nil
  )
)

procedure(GLT_setupMgr_statusValue(status key default)
  let((tail)
    tail = status
    while(tail && !equal(car(tail) key)
      tail = cddr(tail))
    if(tail cadr(tail) default)
  )
)

procedure(GLT_setupMgr_alive()
  GLT_setupMgr_statusValue(GLT_setupMgr_status() 'running nil)
)

procedure(GLT_setupMgr_display(value)
  if(null(value) then "-"
  else if(stringp(value) then if(strlen(value) > 0 value "-")
  else sprintf(nil "%L" value))
  )
)

procedure(GLT_setupMgr_outdatedKey(codeOutdated configOutdated)
  if(codeOutdated || configOutdated
    sprintf(nil "code=%s,config=%s"
      if(codeOutdated "1" "0")
      if(configOutdated "1" "0"))
    nil)
)

;; Icons: generated at runtime as tiny SVG text files in GL_Tools cache;
;; no icon files need to ship with this single-file plugin.
procedure(GLT_setupMgr_iconDir()
  let((result dir)
    when(GLT_setupMgr_fnP('GLT_getCacheDir)
      result = errset(GLT_getCacheDir())
      when(result result = car(result))
      when(stringp(result) && strlen(result) > 0
        dir = result
        when(substring(dir strlen(dir) 1) != "/"
          dir = strcat(dir "/"))
      )
    )
    dir
  )
)

procedure(GLT_setupMgr_writeIcon(path kind)
  let((port svg)
    svg = if(equal(kind "idle")
      "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"16\" height=\"16\"><circle cx=\"8\" cy=\"8\" r=\"6.5\" fill=\"none\" stroke=\"#9b978f\" stroke-width=\"2\"/></svg>"
      sprintf(nil "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"16\" height=\"16\"><circle cx=\"8\" cy=\"8\" r=\"7\" fill=\"#ffffff\"/><circle cx=\"8\" cy=\"8\" r=\"5\" fill=\"%s\"/></svg>"
        cond(
          ((equal kind "online") "#2f6b3a")
          ((equal kind "busy") "#365d78")
          ((equal kind "taken") "#8a6a12")
          (t "#9b978f")
        ))
    )
    port = outfile(path "w")
    when(port
      fprintf(port "%s\n" svg)
      close(port)
    )
  )
)

procedure(GLT_setupMgr_icon(kind)
  let((hit path icon dir)
    hit = assoc(kind GLT_setupMgr_iconCache)
    if(hit then
      cdr(hit)
    else
      dir = GLT_setupMgr_iconDir()
      path = if(dir strcat(dir "GLT_setupMgr-" kind ".svg") nil)
      when(path && GLT_setupMgr_fnP('hiLoadIconFile)
        when(!isFile(path)
          errset(GLT_setupMgr_writeIcon(path kind))
        )
        icon = car(errset(hiLoadIconFile(path 16 16)))
        when(icon
          GLT_setupMgr_iconCache = cons(cons(kind icon) GLT_setupMgr_iconCache)
        )
      )
      icon
    )
  )
)

procedure(GLT_setupMgr_iconFor(kind)
  GLT_setupMgr_icon(
    cond(
      ((equal kind "online") "online")
      (t "idle")))
)

;; Static selection rings: only the card holding the current daemon_id is ringed.
procedure(GLT_setupMgr_ringHidden(slot daemonId)
  let((entry)
    entry = nth(slot GLT_setupMgr_cardFields)
    if(entry
      if(equal(car(entry) daemonId) nil t)
      t)
  )
)

;; ============================================================================
;; UI rendering (cards are added/deleted on a tab page; Manage uses a report)
;; ============================================================================

procedure(GLT_setupMgr_connectPage()
  when(GLT_setupMgr_form
    GLT_setupMgr_form->gltSetupMgrTab->gltSetupMgrPage1)
)

procedure(GLT_setupMgr_managePage()
  when(GLT_setupMgr_form
    GLT_setupMgr_form->gltSetupMgrTab->gltSetupMgrPage2)
)

procedure(GLT_setupMgr_cardKind(id daemonId state)
  cond(
    ((equal id daemonId)
      cond(
        ((equal state "online") "online")
        (t "idle")))
    (t "idle")
  )
)

procedure(GLT_setupMgr_renderCards()
  prog(nil
    let((page items id i x y row col symB btn ids st daemonId state kind icon)
    unless(GLT_setupMgr_form return(nil))
    page = GLT_setupMgr_connectPage()
    unless(page return(nil))
    hiSetFormBlock(GLT_setupMgr_form t)
    when(GLT_setupMgr_cardSymbols
      errset(hiDeleteFields(page GLT_setupMgr_cardSymbols))
    )
    GLT_setupMgr_cardSymbols = nil
    GLT_setupMgr_cardFields = nil
    items = nil
    ids = GLT_setupMgr_candidates
    st = GLT_setupMgr_status()
    daemonId = GLT_setupMgr_statusValue(st 'daemon_id nil)
    state = GLT_setupMgr_statusValue(st 'state "")
    i = 0
    foreach(id ids
      when(member(id GLT_setupMgr_firstPage)
          && i < GLT_setupMgr_FIRST_PAGE_MAX
        GLT_setupMgr_seq = GLT_setupMgr_seq + 1
        col = remainder(i 4)
        row = quotient(i 4)
        x = 16 + col * 112
        y = 204 + row * 48
        kind = GLT_setupMgr_cardKind(id daemonId state)
        icon = GLT_setupMgr_iconFor(kind)
        symB = stringToSymbol(sprintf(nil "smCardB%d" GLT_setupMgr_seq))
        btn = if(icon then
          hiCreateButton(
            ?name symB
            ?buttonText id
            ?callback sprintf(nil "GLT_setupMgr_activateCard(\"%s\")" id)
            ?buttonIcon icon
            ?showTextWithIcon t)
        else
          hiCreateButton(
            ?name symB
            ?buttonText id
            ?callback sprintf(nil "GLT_setupMgr_activateCard(\"%s\")" id))
        )
        items = append1(items list(btn x:y 104:44))
        GLT_setupMgr_cardFields =
          append1(GLT_setupMgr_cardFields list(id symB))
        GLT_setupMgr_cardSymbols = append1(GLT_setupMgr_cardSymbols symB)
        i = i + 1
      )
    )
    when(items errset(hiAddFields(page items)))
    hiUpdateFormBlock(GLT_setupMgr_form)
    return(t)
  )
)
)

;; Manage: all IDs live in one report list; "1st" is the first-page flag.
procedure(GLT_setupMgr_renderReport()
  prog(nil
    let((page report data)
    unless(GLT_setupMgr_form return(nil))
    page = GLT_setupMgr_managePage()
    unless(page return(nil))
    report = page->smIdReport
    unless(report return(nil))
    data = nil
    foreach(id GLT_setupMgr_candidates
      data = append1(data list(
        if(member(id GLT_setupMgr_firstPage) "v" "x")
        id
      ))
    )
    report->choices = data
    report->value = nil
    GLT_setupMgr_updateManageButtons()
    return(t)
  )
)
)

procedure(GLT_setupMgr_selectedReportRows()
  let((page report)
    page = GLT_setupMgr_managePage()
    when(page
      report = page->smIdReport
      when(report hiReportGetSelectedItems(report))
    )
  )
)

procedure(GLT_setupMgr_updateManageButtons()
  let((page selected count n index id visible firstBtn)
    page = GLT_setupMgr_managePage()
    when(page && page->smIdReport
      selected = GLT_setupMgr_selectedReportRows()
      n = length(selected)
      count = length(GLT_setupMgr_firstPage)
      index = if(n == 1 car(selected) nil)
      id = if(index != nil nth(index GLT_setupMgr_candidates) nil)
      visible = if(id member(id GLT_setupMgr_firstPage) nil)
      when(page->smRemove page->smRemove->enabled = (n > 0))
      when(page->smUp
        page->smUp->enabled = (n == 1 && index != nil && index > 0))
      when(page->smDown
        page->smDown->enabled =
          (n == 1 && index != nil
            && index < length(GLT_setupMgr_candidates) - 1))
      firstBtn = page->smFirst
      when(firstBtn
        cond(
          (!id
            firstBtn->buttonText = "Toggle 1st"
            firstBtn->enabled = nil)
          (!visible && count >= GLT_setupMgr_FIRST_PAGE_MAX
            firstBtn->buttonText = "1st page full"
            firstBtn->enabled = nil)
          (!visible
            firstBtn->buttonText = "Show on 1st"
            firstBtn->enabled = t)
          (t
            firstBtn->buttonText = "Hide from 1st"
            firstBtn->enabled = t)
        )
      )
    )
  )
)

procedure(GLT_setupMgr_reportSelectCB(fieldName selectedItems)
  GLT_setupMgr_updateManageButtons()
)

procedure(GLT_setupMgr_reportDoubleClickCB(fieldName itemIndex)
  when(fixp(itemIndex) GLT_setupMgr_toggleFirstAt(itemIndex))
)

;; Card / row actions -------------------------------------------------------

procedure(GLT_setupMgr_activateCard(id)
  prog(nil
    let((st daemonId state)
    when(GLT_setupMgr_busy
      GLT_setupMgr_lastResult = "busy: wait for the current transition"
      GLT_setupMgr_refresh()
      return(nil)
    )
    if(!GLT_setupMgr_vbglPath || strlen(GLT_setupMgr_vbglPath) == 0 then
      GLT_setupMgr_lastResult = "no vbgl.il configured; set it in Manage"
      GLT_setupMgr_refresh()
      return(nil)
    )
    st = GLT_setupMgr_status()
    daemonId = GLT_setupMgr_statusValue(st 'daemon_id nil)
    state = GLT_setupMgr_statusValue(st 'state "")
    if(equal(id daemonId)
        && (equal(state "online") || equal(state "connecting")) then
      GLT_setupMgr_stopCurrent()
    else
      GLT_setupMgr_startPathWithId(GLT_setupMgr_vbglPath id)
    )
    )
  )
)

procedure(GLT_setupMgr_commitChange(message)
  prog(nil
    if(GLT_setupMgr_autoSave() then
      when(stringp(message) && strlen(message) > 0
        GLT_setupMgr_lastResult = message
        GLT_setupMgr_lastPhase = "save"
        GLT_setupMgr_refresh()
      )
      t
    else
      nil
    )
  )
)

procedure(GLT_setupMgr_moveSelected(delta)
  prog(nil
    let((selected index target ids item)
      selected = GLT_setupMgr_selectedReportRows()
      when(length(selected) == 1 && delta != 0
        index = car(selected)
        target = index + delta
        when(target >= 0 && target < length(GLT_setupMgr_candidates)
          ids = GLT_setupMgr_candidates
          item = nth(index ids)
          ids = GLT_setupMgr_removeAt(ids index + 1)
          ids = GLT_setupMgr_insertAt(ids target + 1 item)
          GLT_setupMgr_candidates = ids
          GLT_setupMgr_normalizeFirstPage()
          GLT_setupMgr_renderCards()
          GLT_setupMgr_renderReport()
          GLT_setupMgr_commitChange(sprintf(nil "moved %s" item))
        )
      )
      return(t)
    )
  )
)

procedure(GLT_setupMgr_removeSelected()
  prog(nil
    let((selected st daemonId state onlineSelected ids i id)
      selected = GLT_setupMgr_selectedReportRows()
      when(length(selected) > 0
        st = GLT_setupMgr_status()
        daemonId = GLT_setupMgr_statusValue(st 'daemon_id nil)
        state = GLT_setupMgr_statusValue(st 'state "")
        onlineSelected = nil
        foreach(index selected
          id = nth(index GLT_setupMgr_candidates)
          when(equal(id daemonId)
              && (equal(state "online") || equal(state "connecting")
                  || equal(state "stopping"))
            onlineSelected = t
          )
        )
        when(onlineSelected
          GLT_setupMgr_lastResult =
            "stop the online daemon before removing it"
          GLT_setupMgr_refresh()
          return(nil)
        )
        ids = nil
        i = 0
        foreach(id GLT_setupMgr_candidates
          unless(member(i selected)
            ids = append1(ids id)
          )
          i = i + 1
        )
        GLT_setupMgr_candidates = ids
        GLT_setupMgr_normalizeFirstPage()
        GLT_setupMgr_renderCards()
        GLT_setupMgr_renderReport()
        GLT_setupMgr_commitChange(
          sprintf(nil "removed %d daemon ID(s)" length(selected)))
      )
      return(t)
    )
  )
)

procedure(GLT_setupMgr_toggleFirstAt(index)
  prog(nil
    let((id st daemonId state visible count)
      unless(fixp(index) && index >= 0
          && index < length(GLT_setupMgr_candidates)
        return(nil)
      )
      id = nth(index GLT_setupMgr_candidates)
      visible = member(id GLT_setupMgr_firstPage)
      st = GLT_setupMgr_status()
      daemonId = GLT_setupMgr_statusValue(st 'daemon_id nil)
      state = GLT_setupMgr_statusValue(st 'state "")
      when(visible && equal(id daemonId)
          && (equal(state "online") || equal(state "connecting")
              || equal(state "stopping"))
        GLT_setupMgr_lastResult =
          "the online daemon stays on the first page"
        GLT_setupMgr_refresh()
        return(nil)
      )
      count = length(GLT_setupMgr_firstPage)
      if(visible then
        let((out)
          out = nil
          foreach(item GLT_setupMgr_firstPage
            unless(equal(item id)
              out = append1(out item)
            )
          )
          GLT_setupMgr_firstPage = out
        )
      else
        when(count >= GLT_setupMgr_FIRST_PAGE_MAX
          GLT_setupMgr_lastResult =
            sprintf(nil "first page is full (%d/%d); hide one first"
              GLT_setupMgr_FIRST_PAGE_MAX GLT_setupMgr_FIRST_PAGE_MAX)
          GLT_setupMgr_refresh()
          return(nil)
        )
        GLT_setupMgr_firstPage =
          append1(GLT_setupMgr_firstPage id)
      )
      GLT_setupMgr_normalizeFirstPage()
      GLT_setupMgr_renderCards()
      GLT_setupMgr_renderReport()
      GLT_setupMgr_commitChange(
        if(visible
          sprintf(nil "hidden from 1st page: %s" id)
          sprintf(nil "shown on 1st page: %s" id)))
      return(t)
    )
  )
)

procedure(GLT_setupMgr_toggleFirstSelected()
  let((selected)
    selected = GLT_setupMgr_selectedReportRows()
    when(length(selected) == 1
      GLT_setupMgr_toggleFirstAt(car(selected))
    )
  )
)

procedure(GLT_setupMgr_draftAdd()
  prog(nil
    let((value ids shown page)
    page = GLT_setupMgr_managePage()
    value = if(page
              GLT_setupMgr_trim(page->smNewId->value)
              "")
    unless(strlen(value) > 0 return(nil))
    unless(GLT_setupMgr_validIdP(value)
      GLT_setupMgr_lastResult = "invalid daemon_id (letters/digits/._-, 1..64 chars)"
      GLT_setupMgr_refresh()
      return(nil)
    )
    ids = GLT_setupMgr_candidates
    when(member(value ids)
      GLT_setupMgr_lastResult = sprintf(nil "duplicate daemon_id: %s" value)
      GLT_setupMgr_refresh()
      return(nil)
    )
    ids = append1(ids value)
    GLT_setupMgr_candidates = ids
    shown = length(GLT_setupMgr_firstPage) < GLT_setupMgr_FIRST_PAGE_MAX
    when(shown
      GLT_setupMgr_firstPage = append1(GLT_setupMgr_firstPage value)
    )
    when(page page->smNewId->value = "")
    GLT_setupMgr_renderCards()
    GLT_setupMgr_renderReport()
    GLT_setupMgr_commitChange(
      if(shown
        sprintf(nil "added %s" value)
        sprintf(nil "added %s (1st page full; hidden)" value)))
    return(t)
  )
)
)

procedure(GLT_setupMgr_removeAt(items index)
  let((out i)
    out = nil
    i = 1
    foreach(item items
      unless(i == index out = append1(out item))
      i = i + 1
    )
    out
  )
)

procedure(GLT_setupMgr_insertAt(items index value)
  let((out i done)
    out = nil
    i = 1
    done = nil
    foreach(item items
      when(!done && i == index
        out = append1(out value)
        done = t
      )
      out = append1(out item)
      i = i + 1
    )
    unless(done out = append1(out value))
    out
  )
)

;; Row callbacks embed their index; after a structural change the fields are
;; rebuilt, so the new indexes are always correct.

;; ============================================================================
;; go online / offline
;; ============================================================================

procedure(GLT_setupMgr_stopCurrent()
  prog(nil
    unless(GLT_setupMgr_alive()
      GLT_setupMgr_lastResult = "no active daemon"
      GLT_setupMgr_refresh()
      return(nil)
    )
    GLT_setupMgr_busy = t
    GLT_setupMgr_lastPhase = "stop_current"
    GLT_setupMgr_stopping = t
    GLT_setupMgr_refresh()
    when(GLT_setupMgr_fnP('VBStop) errset(VBStop()))
    GLT_setupMgr_stopping = nil
    when(GLT_setupMgr_alive()
      GLT_setupMgr_lastResult = "current daemon is still running after VBStop"
      GLT_setupMgr_busy = nil
      GLT_setupMgr_refresh()
      return(nil)
    )
    GLT_setupMgr_lastResult = "offline"
    GLT_setupMgr_busy = nil
    GLT_setupMgr_refresh()
    return(t)
  )
)

;; Clicking a card starts that exact daemon_id (strict).  No id = one
;; auto/queue start, used by auto-load after VBGLNoAutoStart interception.
procedure(GLT_setupMgr_startPathWithId(path daemonId)
  prog(nil
    let((meta loadResult startResult loaded)
    when(GLT_setupMgr_busy return(nil))
    when(daemonId && !GLT_setupMgr_validIdP(daemonId)
      GLT_setupMgr_lastPhase = "validate"
      GLT_setupMgr_lastResult = sprintf(nil "invalid daemon_id: %s" daemonId)
      GLT_setupMgr_refresh()
      return(nil)
    )
    path = GLT_setupMgr_expandPath(path)
    meta = GLT_setupMgr_validateVbgl(path)
    unless(car(meta)
      GLT_setupMgr_lastPhase = "validate"
      GLT_setupMgr_lastResult = sprintf(nil "cannot load vbgl.il: %s" cadr(meta))
      GLT_setupMgr_refresh()
      return(nil)
    )
    GLT_setupMgr_busy = t
    GLT_setupMgr_lastPhase = "stop_current"
    when(GLT_setupMgr_alive()
      GLT_setupMgr_stopping = t
      GLT_setupMgr_refresh()
      when(GLT_setupMgr_fnP('VBStop) errset(VBStop()))
      GLT_setupMgr_stopping = nil
      when(GLT_setupMgr_alive()
        GLT_setupMgr_lastResult = "VBStop failed; target not loaded"
        GLT_setupMgr_busy = nil
        GLT_setupMgr_refresh()
        return(nil)
      )
    )
    loaded = GLT_setupMgr_currentLoadedPath
    if(loaded && equal(loaded path) && GLT_setupMgr_fnP('VBStart) then
      GLT_setupMgr_lastPhase = "start"
    else
      GLT_setupMgr_lastPhase = "intercept_load"
      VBGLNoAutoStart = t
      unwindProtect(
        progn(loadResult = errset(load(path))),
        VBGLNoAutoStart = nil
      )
      unless(loadResult && car(loadResult)
        GLT_setupMgr_lastResult = "load failed"
        GLT_setupMgr_busy = nil
        GLT_setupMgr_refresh()
        return(nil)
      )
      GLT_setupMgr_currentLoadedPath = path
    )
    GLT_setupMgr_vbglPath = path
    GLT_setupMgr_lastPhase = "start"
    if(!GLT_setupMgr_fnP('VBStart) then
      startResult = nil
    else
      if(daemonId then
        startResult = errset(VBStart(?daemonId daemonId))
      else
        startResult = errset(VBStart())
      )
    )
    unless(startResult && car(startResult)
      GLT_setupMgr_lastResult =
        sprintf(nil "VBStart failed: %L" errset.errset)
      GLT_setupMgr_busy = nil
      GLT_setupMgr_refresh()
      return(nil)
    )
    GLT_setupMgr_lastResult = ""
    GLT_setupMgr_busy = nil
    GLT_setupMgr_refresh()
    return(t)
    )
  )
)

;; ============================================================================
;; refresh
;; ============================================================================

procedure(GLT_setupMgr_refresh()
    let((status running state user daemonId requested lastError
        applyHost applyPort endpoint pid ver selfPath facts secondary detail
        verLine pidLine
        outdated note identity outdatedKey
        codeOutdated configOutdated eligible entry btn id kind)
    status = GLT_setupMgr_status()
    running = GLT_setupMgr_statusValue(status 'running nil)
    state = GLT_setupMgr_statusValue(status 'state "")
    user = GLT_setupMgr_statusValue(status 'user nil)
    daemonId = GLT_setupMgr_statusValue(status 'daemon_id nil)
    requested = GLT_setupMgr_statusValue(status 'requested_id "")
    lastError = GLT_setupMgr_statusValue(status 'last_error "")
    applyHost = GLT_setupMgr_statusValue(status 'apply_host nil)
    applyPort = GLT_setupMgr_statusValue(status 'apply_port nil)
    endpoint = GLT_setupMgr_statusValue(status 'endpoint nil)
    pid = GLT_setupMgr_statusValue(status 'pid nil)
    ver = GLT_setupMgr_statusValue(status 'ver nil)
    selfPath = GLT_setupMgr_statusValue(status 'self_path nil)
    codeOutdated = GLT_setupMgr_statusValue(status 'code_outdated nil)
    configOutdated = GLT_setupMgr_statusValue(status 'config_outdated nil)
    when(!GLT_setupMgr_currentLoadedPath && selfPath
      GLT_setupMgr_currentLoadedPath = selfPath)
    when(GLT_setupMgr_stopping state = "stopping...")

    identity = "-"
    when((equal state "online") || (equal state "connecting")
      identity = GLT_setupMgr_display(daemonId))
    when(equal(state "conflict")
      identity = GLT_setupMgr_display(requested))

    facts = "USER -"
    secondary = "APPLY -"
    detail = "ENDPOINT -"
    verLine = "VER -"
    pidLine = "PID -"
    outdated = nil
    outdatedKey = nil
    when((equal state "online") || (equal state "connecting")
      facts = sprintf(nil "USER %s" GLT_setupMgr_display(user))
      secondary = sprintf(nil "APPLY %s:%s"
        GLT_setupMgr_display(applyHost)
        GLT_setupMgr_display(applyPort))
      detail = sprintf(nil "ENDPOINT %s" GLT_setupMgr_display(endpoint))
      verLine = sprintf(nil "VER %s" GLT_setupMgr_display(ver))
      pidLine = sprintf(nil "PID %s" GLT_setupMgr_display(pid)))
    when(equal(state "online")
      outdatedKey = GLT_setupMgr_outdatedKey(codeOutdated configOutdated)
      when(outdatedKey outdated = t))

    note = ""
    when(equal(state "conflict")
      note = sprintf(nil "! %s is already in use"
        GLT_setupMgr_display(requested)))
    when(equal(state "error")
      when(strlen(lastError) > 0
        note = sprintf(nil "! %s" lastError)))
    when(GLT_setupMgr_connectPage()
      GLT_setupMgr_connectPage()->smIdentity->value = identity
      GLT_setupMgr_connectPage()->smState->value = state
      GLT_setupMgr_connectPage()->smFacts->value = facts
      GLT_setupMgr_connectPage()->smSecondary->value = secondary
      GLT_setupMgr_connectPage()->smDetail->value = detail
      GLT_setupMgr_connectPage()->smVer->value = verLine
      GLT_setupMgr_connectPage()->smPid->value = pidLine
      GLT_setupMgr_connectPage()->smNote->value = note
      GLT_setupMgr_connectPage()->smStatus->value =
        if(GLT_setupMgr_configError GLT_setupMgr_configError
          if(strlen(GLT_setupMgr_lastResult) > 0 GLT_setupMgr_lastResult
            sprintf(nil "phase: %s"
              if(strlen(GLT_setupMgr_lastPhase) > 0 GLT_setupMgr_lastPhase "idle"))))
      GLT_setupMgr_managePage()->smManageStatus->value =
        if(GLT_setupMgr_configError GLT_setupMgr_configError
          if(strlen(GLT_setupMgr_lastResult) > 0 GLT_setupMgr_lastResult
            if(outdated "update available" "")))
    )

    foreach(entry GLT_setupMgr_cardFields
      id = car(entry)
      btn = get(GLT_setupMgr_connectPage() cadr(entry))
      when(btn
        kind = GLT_setupMgr_cardKind(id daemonId state)
        errset(btn->showTextWithIcon = t)
        errset(hiSetButtonIcon(btn GLT_setupMgr_iconFor(kind)))
        errset(hiSetButtonLabel(btn id))
        errset(hiSetFieldEnabled(btn if(GLT_setupMgr_busy nil t)))
      )
    )
    when(GLT_setupMgr_connectPage()
      GLT_setupMgr_connectPage()->smRing1->invisible =
        GLT_setupMgr_ringHidden(0 daemonId)
      GLT_setupMgr_connectPage()->smRing2->invisible =
        GLT_setupMgr_ringHidden(1 daemonId)
      GLT_setupMgr_connectPage()->smRing3->invisible =
        GLT_setupMgr_ringHidden(2 daemonId)
      GLT_setupMgr_connectPage()->smRing4->invisible =
        GLT_setupMgr_ringHidden(3 daemonId)
      GLT_setupMgr_connectPage()->smRing5->invisible =
        GLT_setupMgr_ringHidden(4 daemonId)
      GLT_setupMgr_connectPage()->smRing6->invisible =
        GLT_setupMgr_ringHidden(5 daemonId)
      GLT_setupMgr_connectPage()->smRing7->invisible =
        GLT_setupMgr_ringHidden(6 daemonId)
      GLT_setupMgr_connectPage()->smRing8->invisible =
        GLT_setupMgr_ringHidden(7 daemonId)
      GLT_setupMgr_connectPage()->smRing9->invisible =
        GLT_setupMgr_ringHidden(8 daemonId)
      GLT_setupMgr_connectPage()->smRing10->invisible =
        GLT_setupMgr_ringHidden(9 daemonId)
      GLT_setupMgr_connectPage()->smRing11->invisible =
        GLT_setupMgr_ringHidden(10 daemonId)
      GLT_setupMgr_connectPage()->smRing12->invisible =
        GLT_setupMgr_ringHidden(11 daemonId)
      GLT_setupMgr_connectPage()->smRing13->invisible =
        GLT_setupMgr_ringHidden(12 daemonId)
      GLT_setupMgr_connectPage()->smRing14->invisible =
        GLT_setupMgr_ringHidden(13 daemonId)
      GLT_setupMgr_connectPage()->smRing15->invisible =
        GLT_setupMgr_ringHidden(14 daemonId)
      GLT_setupMgr_connectPage()->smRing16->invisible =
        GLT_setupMgr_ringHidden(15 daemonId)
    )
    when(GLT_setupMgr_connectPage()
      GLT_setupMgr_connectPage()->smEmpty->value =
        if(GLT_setupMgr_cardFields ""
          if(length(GLT_setupMgr_candidates) > 0
            "No daemon IDs on the first page. Open Manage to enable some."
            "No daemon IDs yet. Open Manage to add them."))
      GLT_setupMgr_connectPage()->smCount->value =
        sprintf(nil "%d configured, %d/%d on 1st"
          length(GLT_setupMgr_candidates)
          length(GLT_setupMgr_firstPage)
          GLT_setupMgr_FIRST_PAGE_MAX)
      GLT_setupMgr_managePage()->smCount2->value =
        sprintf(nil "%d configured, %d/%d on 1st"
          length(GLT_setupMgr_candidates)
          length(GLT_setupMgr_firstPage)
          GLT_setupMgr_FIRST_PAGE_MAX)
    )
    when(GLT_setupMgr_managePage()
      GLT_setupMgr_managePage()->smAutoLoad->value = GLT_setupMgr_autoLoad
      GLT_setupMgr_managePage()->smAutoUpdate->value = GLT_setupMgr_autoUpdate
      errset(hiSetFieldEnabled(GLT_setupMgr_managePage()->smUpdateDaemon
        if(equal(state "online") && (codeOutdated || configOutdated)
            && !GLT_setupMgr_busy && GLT_setupMgr_fnP('VBReload)
          t nil))))

    when(equal(state "online") && !outdated
      GLT_setupMgr_autoUpdateSeenKey = nil)
    eligible = GLT_setupMgr_autoUpdate && outdated
    when(eligible && !equal(outdatedKey GLT_setupMgr_autoUpdateSeenKey)
      && !GLT_setupMgr_busy && GLT_setupMgr_fnP('VBReload)
      GLT_setupMgr_autoUpdateSeenKey = outdatedKey
      GLT_setupMgr_lastPhase = "auto_update"
      GLT_setupMgr_lastResult = "auto-update requested"
      errset(VBReload())
    )
  )
)

;; ============================================================================
;; save configuration + candidate list
;; ============================================================================

procedure(GLT_setupMgr_saveAll()
  prog(nil
    let((path meta ids seen)
    path = GLT_setupMgr_expandPath(
      if(GLT_setupMgr_managePage()
        GLT_setupMgr_managePage()->smTarget->value
        ""))
    meta = GLT_setupMgr_validateVbgl(path)
    unless(car(meta)
      GLT_setupMgr_lastResult =
        sprintf(nil "invalid target: %s" cadr(meta))
      GLT_setupMgr_refresh()
      return(nil)
    )
    ids = nil
    seen = nil
    foreach(id GLT_setupMgr_candidates
      id = GLT_setupMgr_trim(id)
      when(strlen(id) > 0
        unless(GLT_setupMgr_validIdP(id)
          GLT_setupMgr_lastResult =
            sprintf(nil "invalid daemon_id: %s" id)
          GLT_setupMgr_refresh()
          return(nil)
        )
        when(member(id seen)
          GLT_setupMgr_lastResult =
            sprintf(nil "duplicate daemon_id: %s" id)
          GLT_setupMgr_refresh()
          return(nil)
        )
        seen = append1(seen id)
        ids = append1(ids id)
      )
    )
    GLT_setupMgr_vbglPath = path
    GLT_setupMgr_autoLoad = if(GLT_setupMgr_managePage()
                             GLT_setupMgr_managePage()->smAutoLoad->value
                             nil)
    GLT_setupMgr_candidates = ids
    GLT_setupMgr_normalizeFirstPage()
    unless(GLT_setupMgr_saveConfig()
      GLT_setupMgr_refresh()
      return(nil)
    )
    GLT_setupMgr_lastPhase = "save"
    GLT_setupMgr_lastResult = sprintf(nil "saved · %d daemon ID(s)" length(ids))
    GLT_setupMgr_renderCards()
    GLT_setupMgr_renderReport()
    GLT_setupMgr_refresh()
    return(t)
    )
  )
)

procedure(GLT_setupMgr_autoSaveCB(@optional o_field g_scope)
  GLT_setupMgr_autoSave()
)

procedure(GLT_setupMgr_autoSave()
  GLT_setupMgr_saveAll()
)

procedure(GLT_setupMgr_reloadCB()
  prog(nil
    GLT_setupMgr_loadConfig()
    when(GLT_setupMgr_managePage()
      GLT_setupMgr_managePage()->smTarget->value = GLT_setupMgr_vbglPath
      GLT_setupMgr_managePage()->smAutoLoad->value = GLT_setupMgr_autoLoad
      GLT_setupMgr_managePage()->smNewId->value = "")
    GLT_setupMgr_renderReport()
    GLT_setupMgr_renderCards()
    when(!GLT_setupMgr_configError
      GLT_setupMgr_lastPhase = "reload"
      GLT_setupMgr_lastResult = "reloaded")
    GLT_setupMgr_refresh()
    return(t)
  )
)

;; ============================================================================
;; form
;; ============================================================================

procedure(GLT_setupMgr_createForm()
  let((page1 page2 r_tab r_form f1 f2 sep1 reload ad au add newId tgt update
       report removeBtn upBtn downBtn firstBtn)
    f1 = hiCreateFrameField(?name 'smFrame1 ?labelText "CONNECTION")
    GLT_setupMgr_identityLabel = hiCreateLabel(
      ?name 'smIdentity ?labelText "-"
      ?justification CDS_JUSTIFY_LEFT)
    GLT_setupMgr_stateLabel = hiCreateLabel(
      ?name 'smState ?labelText "offline"
      ?justification CDS_JUSTIFY_RIGHT)
    GLT_setupMgr_factsLabel = hiCreateLabel(
      ?name 'smFacts ?labelText "USER -"
      ?justification CDS_JUSTIFY_LEFT)
    GLT_setupMgr_secondaryLabel = hiCreateLabel(
      ?name 'smSecondary ?labelText "APPLY -"
      ?justification CDS_JUSTIFY_LEFT)
    GLT_setupMgr_detailLabel = hiCreateLabel(
      ?name 'smDetail ?labelText "ENDPOINT -"
      ?justification CDS_JUSTIFY_LEFT)
    GLT_setupMgr_verLabel = hiCreateLabel(
      ?name 'smVer ?labelText "VER -"
      ?justification CDS_JUSTIFY_LEFT)
    GLT_setupMgr_pidLabel = hiCreateLabel(
      ?name 'smPid ?labelText "PID -"
      ?justification CDS_JUSTIFY_LEFT)
    GLT_setupMgr_noteLabel = hiCreateLabel(
      ?name 'smNote ?labelText " "
      ?justification CDS_JUSTIFY_LEFT)
    GLT_setupMgr_countLabel = hiCreateLabel(
      ?name 'smCount ?labelText "0 configured, 0/16 on 1st"
      ?justification CDS_JUSTIFY_RIGHT)
    GLT_setupMgr_emptyLabel = hiCreateLabel(
      ?name 'smEmpty ?labelText " "
      ?justification CDS_JUSTIFY_CENTER)
    sep1 = hiCreateSeparatorField(?name 'smSep1)
    GLT_setupMgr_statusLabel = hiCreateLabel(
      ?name 'smStatus ?labelText " "
      ?justification CDS_JUSTIFY_LEFT)

    f2 = hiCreateFrameField(?name 'smFrame2 ?labelText "TARGET")
    tgt = hiCreateFileSelectorField(
      ?name 'smTarget
      ?mode 'existingFile
      ?prompt "vbgl.il"
      ?value GLT_setupMgr_vbglPath
      ?editable t)
    tgt->callback = 'GLT_setupMgr_autoSaveCB
    reload = hiCreateButton(?name 'smReload ?buttonText "Reload"
      ?callback "GLT_setupMgr_reloadCB()")
    ad = hiCreateBooleanButton(
      ?name 'smAutoLoad
      ?buttonText "Auto-load on startup"
      ?value GLT_setupMgr_autoLoad
      ?buttonLocation 'left
      ?callback "GLT_setupMgr_autoLoadCB()")
    au = hiCreateBooleanButton(
      ?name 'smAutoUpdate
      ?buttonText "Auto-update"
      ?value GLT_setupMgr_autoUpdate
      ?buttonLocation 'left
      ?callback "GLT_setupMgr_autoUpdateCB()")
    update = hiCreateButton(
      ?name 'smUpdateDaemon
      ?buttonText "Update daemon"
      ?callback "GLT_setupMgr_updateDaemonCB()")
    GLT_setupMgr_countLabel2 = hiCreateLabel(
      ?name 'smCount2 ?labelText "0 configured, 0/16 on 1st"
      ?justification CDS_JUSTIFY_RIGHT)
    newId = hiCreateStringField(
      ?name 'smNewId
      ?prompt "new id"
      ?value ""
      ?editable t)
    add = hiCreateButton(?name 'smAddId ?buttonText "Add"
      ?callback "GLT_setupMgr_addCB()")
    report = hiCreateReportField(
      ?name 'smIdReport
      ?headers '(("1st" 40 left string t) ("Daemon ID" 380 left string t))
      ?selectMode 'extended
      ?callback 'GLT_setupMgr_reportSelectCB
      ?doubleClickCB 'GLT_setupMgr_reportDoubleClickCB)
    removeBtn = hiCreateButton(
      ?name 'smRemove ?buttonText "Remove"
      ?callback "GLT_setupMgr_removeSelected()")
    upBtn = hiCreateButton(
      ?name 'smUp ?buttonText "^"
      ?callback "GLT_setupMgr_moveSelected(-1)")
    downBtn = hiCreateButton(
      ?name 'smDown ?buttonText "v"
      ?callback "GLT_setupMgr_moveSelected(1)")
    firstBtn = hiCreateButton(
      ?name 'smFirst ?buttonText "Toggle 1st"
      ?callback "GLT_setupMgr_toggleFirstSelected()")
    GLT_setupMgr_manageStatusLabel = hiCreateLabel(
      ?name 'smManageStatus ?labelText " "
      ?justification CDS_JUSTIFY_LEFT)

    page1 = list(
      list(f1 8:8 464:160 14)
      list(GLT_setupMgr_identityLabel 16:28 216:22)
      list(GLT_setupMgr_stateLabel 240:28 224:20)
      list(GLT_setupMgr_factsLabel 16:54 448:16)
      list(GLT_setupMgr_secondaryLabel 16:72 448:16)
      list(GLT_setupMgr_detailLabel 16:90 448:16)
      list(GLT_setupMgr_verLabel 16:108 448:16)
      list(GLT_setupMgr_pidLabel 16:126 448:16)
      list(GLT_setupMgr_noteLabel 16:144 448:16)
      list(hiCreateLabel(?name 'smSecIds ?labelText "DAEMON IDS") 16:180 140:16)
      list(GLT_setupMgr_countLabel 280:180 184:16)
      list(GLT_setupMgr_emptyLabel 16:198 448:24)
      list(hiCreateFrameField(?name 'smRing1 ?invisible t) 14:202 108:50)
      list(hiCreateFrameField(?name 'smRing2 ?invisible t) 126:202 108:50)
      list(hiCreateFrameField(?name 'smRing3 ?invisible t) 238:202 108:50)
      list(hiCreateFrameField(?name 'smRing4 ?invisible t) 350:202 108:50)
      list(hiCreateFrameField(?name 'smRing5 ?invisible t) 14:250 108:50)
      list(hiCreateFrameField(?name 'smRing6 ?invisible t) 126:250 108:50)
      list(hiCreateFrameField(?name 'smRing7 ?invisible t) 238:250 108:50)
      list(hiCreateFrameField(?name 'smRing8 ?invisible t) 350:250 108:50)
      list(hiCreateFrameField(?name 'smRing9 ?invisible t) 14:298 108:50)
      list(hiCreateFrameField(?name 'smRing10 ?invisible t) 126:298 108:50)
      list(hiCreateFrameField(?name 'smRing11 ?invisible t) 238:298 108:50)
      list(hiCreateFrameField(?name 'smRing12 ?invisible t) 350:298 108:50)
      list(hiCreateFrameField(?name 'smRing13 ?invisible t) 14:346 108:50)
      list(hiCreateFrameField(?name 'smRing14 ?invisible t) 126:346 108:50)
      list(hiCreateFrameField(?name 'smRing15 ?invisible t) 238:346 108:50)
      list(hiCreateFrameField(?name 'smRing16 ?invisible t) 350:346 108:50)
      list(sep1 16:404 448:0)
      list(GLT_setupMgr_statusLabel 16:410 448:14)
    )

    page2 = list(
      list(f2 8:8 464:124 14)
      list(tgt 16:26 326:26 76)
      list(reload 348:26 108:26)
      list(ad 16:74 260:22)
      list(au 280:74 180:22)
      list(update 16:100 140:20)
      list(hiCreateFrameField(?name 'smFrame3 ?labelText "DAEMON IDS") 8:140 464:310 14)
      list(GLT_setupMgr_countLabel2 280:158 184:16)
      list(newId 16:194 240:24 56)
      list(add 262:194 64:24)
      list(report 16:226 448:164)
      list(removeBtn 16:396 80:24)
      list(upBtn 102:396 34:24)
      list(downBtn 142:396 34:24)
      list(firstBtn 182:396 120:24)
      list(GLT_setupMgr_manageStatusLabel 16:456 448:12)
    )

    r_tab = hiCreateTabField(
      ?name 'gltSetupMgrTab
      ?tabs list("Connect" "Manage")
      ?pageBase 'gltSetupMgrPage
      ?tabPlacement 'top
      ?fields list(page1 page2))
    r_form = hiCreateAppForm(
      ?name 'GLT_setupMgrForm
      ?formTitle "GLT Setup Manager"
      ?initialSize list(500 520)
      ?dialogStyle 'modeless
      ?dontBlock t
      ?buttonLayout 'Empty
      ?fields list(list(r_tab 10:10 480:490)))
    r_form
  )
)

procedure(GLT_setupMgr_addCB()
  GLT_setupMgr_draftAdd()
)

procedure(GLT_setupMgr_autoLoadCB()
  when(GLT_setupMgr_managePage()
    GLT_setupMgr_autoLoad = GLT_setupMgr_managePage()->smAutoLoad->value)
  GLT_setupMgr_autoSave()
)

procedure(GLT_setupMgr_autoUpdateCB()
  when(GLT_setupMgr_managePage()
    GLT_setupMgr_autoUpdate = GLT_setupMgr_managePage()->smAutoUpdate->value)
  when(GLT_setupMgr_autoUpdate
    GLT_setupMgr_autoUpdateSeenKey = nil)
  GLT_setupMgr_saveConfig()
  GLT_setupMgr_refresh()
)

procedure(GLT_setupMgr_updateDaemonCB()
  prog(nil
    let((status state codeOutdated configOutdated)
      unless(GLT_setupMgr_fnP('VBReload)
        GLT_setupMgr_lastResult = "VBReload unavailable"
        GLT_setupMgr_refresh()
        return(nil)
      )
      status = GLT_setupMgr_status()
      state = GLT_setupMgr_statusValue(status 'state "")
      codeOutdated = GLT_setupMgr_statusValue(status 'code_outdated nil)
      configOutdated = GLT_setupMgr_statusValue(status 'config_outdated nil)
      unless(equal(state "online") && (codeOutdated || configOutdated)
        GLT_setupMgr_lastResult = "no online outdated daemon"
        GLT_setupMgr_refresh()
        return(nil)
      )
      when(GLT_setupMgr_busy
        GLT_setupMgr_lastResult = "busy: wait for the current transition"
        GLT_setupMgr_refresh()
        return(nil)
      )
      GLT_setupMgr_autoUpdateSeenKey =
        GLT_setupMgr_outdatedKey(codeOutdated configOutdated)
      GLT_setupMgr_lastPhase = "reload_daemon"
      GLT_setupMgr_lastResult = "reload requested"
      errset(VBReload())
      GLT_setupMgr_refresh()
      return(t)
    )
  )
)

procedure(GLT_setupMgr_openForm()
  prog(nil
    unless(GLT_setupMgr_bootstrapped
      GLT_setupMgr_bootstrapped = t
      GLT_setupMgr_loadConfig()
      GLT_setupMgr_bootstrap())
    unless(GLT_setupMgr_form
      GLT_setupMgr_loadConfig()
      GLT_setupMgr_form = GLT_setupMgr_createForm()
      when(GLT_setupMgr_form hiInstantiateForm(GLT_setupMgr_form)))
    GLT_setupMgr_renderCards()
    GLT_setupMgr_renderReport()
    GLT_setupMgr_refresh()
    when(GLT_setupMgr_form hiDisplayForm(GLT_setupMgr_form))
    return(t)
  )
)

;; ============================================================================
;; startup
;; ============================================================================

procedure(GLT_setupMgr_bootstrap()
  prog(nil
    let((meta startResult loadResult queue)
    when(GLT_setupMgr_alive() return(t))
    unless(GLT_setupMgr_autoLoad return(t))
    when(GLT_setupMgr_configError return(nil))
    unless(strlen(GLT_setupMgr_vbglPath) > 0 return(t))
    meta = GLT_setupMgr_validateVbgl(GLT_setupMgr_vbglPath)
    unless(car(meta)
      printf("[GLT Setup Manager] configured vbgl.il is not ready: %s\n"
        cadr(meta))
      return(nil))
    VBGLNoAutoStart = t
    unwindProtect(
      progn(loadResult = errset(load(GLT_setupMgr_vbglPath))),
      VBGLNoAutoStart = nil
    )
    unless(loadResult && car(loadResult)
      printf("[GLT Setup Manager] auto-load failed: %s\n"
        GLT_setupMgr_vbglPath)
      return(nil))
    GLT_setupMgr_currentLoadedPath = GLT_setupMgr_vbglPath
    queue = GLT_setupMgr_autoQueue()
    when(queue
      VBGLDaemonId = GLT_setupMgr_joinIds(queue)
      printf("[GLT Setup Manager] VBGLDaemonId = \"%s\"\n" VBGLDaemonId))
    startResult = if(GLT_setupMgr_fnP('VBStart) errset(VBStart()) nil)
    when(startResult && car(startResult)
      printf("[GLT Setup Manager] auto-loaded %s\n" GLT_setupMgr_vbglPath)
      return(t))
      nil
    )
  )
)

;; Built-in plugin lifecycle hooks (never auto-started on file load).
procedure(GLT_setupMgr_enable()
  let((ret)
    VBGLStatusHook = 'GLT_setupMgr_refresh
    ret = GLT_addMenuItem(
      "Setup Manager"
      ?callback 'GLT_setupMgr_openForm
      ?parent "/Tools/")
    GLT_setupMgr_loadConfig()
    GLT_setupMgr_bootstrapped = t
    GLT_setupMgr_bootstrap()
    GLT_setupMgr_refresh()
    if(car(ret) then list(caddr(ret)) else nil)
  )
)

procedure(GLT_setupMgr_disable()
  when(boundp('VBGLStatusHook) && equal(VBGLStatusHook 'GLT_setupMgr_refresh)
    VBGLStatusHook = nil
  )
  GLT_setupMgr_bootstrapped = nil
  t
)

GLT_registerBuiltinPlugin(
  'setupManager
  "Setup Manager"
  'GLT_setupMgr_enable
  'GLT_setupMgr_disable
)


;; ===================================================================
;; 预埋 loaderFilePath 到 bootstrap，configFilePath 由 GLT_init 补入
;; ===================================================================
GLTv_bootstrap = list(
  list('loaderFilePath simplifyFilename(get_filename(piport)))
)
