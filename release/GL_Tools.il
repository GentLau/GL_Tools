;; ========== frontend/f_globals.il ==========
;; f_globals.il — 前端全局变量声明
;;
;; 职责：声明并初始化全部 GLTv_* 全局变量（8 个）
;; 依赖：无
;; 说明：本文件仅做变量声明与初始值设定，具体赋值由各前端模块完成

;; 8.0 Version — 软件版本号（全局常量，不落盘）
GLTv_version = "V0.94Beta"

;; 8.1 Bootstrap — 启动环境（启动时一次性写入，之后全文件只读）
GLTv_bootstrap = nil

;; 8.2 Config — 当前配置（所有持久化信息的内存载体）
GLTv_config = nil

;; 8.3 Window — 窗口运行时
GLTv_windowForm = nil
GLTv_doneInProgress = nil

;; 8.4 Registry — 注册表（内存索引，不落盘）
GLTv_registry = list(
  list('menuItems list(
    list('system   nil)
    list('cmd      nil)
    list('plugins  nil)
  ))
  list('loadedPaths nil)
)

;; 8.5 Log — 日志计数器（内存状态，不落盘）
GLTv_logLineCount = nil

;; 8.6 Menu — 菜单控件
GLTv_menu = nil

;; 8.7 LitePlugin — 轻量插件
GLT_litePlugin_version = "V1.0Alpha"
unless(boundp('GLTv_litePluginForms)
  GLTv_litePluginForms = makeTable("litePluginForms" nil)
)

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
;; 职责：提供无状态的路径校验与操作
;; 依赖：u_string.il（GLTi_strEqual, GLTi_strStartsWith, GLTi_strEndsWith）
;; 对外函数：
;;   GLTi_pathIsValid(path)               — 路径格式校验
;;   GLTi_pathEnsureTrailingSlash(dirPath) — 目录路径补尾 /
;;   GLTi_pathToAbsolute(path)             — 相对路径→绝对路径
;;   GLTi_pathIsFileLine(line)            — 判定单行是否为 .il/.ils 文件路径
;;   GLTi_pathJoin(dir, name)             — 路径拼接
;;   GLTi_pathParent(path)                — 提取父目录
;;   GLTi_pathBasename(path)              — 提取文件名
;;   GLTi_pathStripExt(path)              — 去 .il/.ils 后缀

;; 输入：path — 待校验路径字符串
;; 输出：t 或 nil
;; 功能：校验路径格式合法性。
;;       合法：以 / 开头的绝对路径，或以 ./ 开头的相对路径
;;       非法：裸名、.、./、..、../、路径任意位置含 ../
procedure(GLTi_pathIsValid(path)
  cond(
    (GLTi_strEqual(path "") nil)
    (GLTi_strEqual(path ".") nil)
    (GLTi_strEqual(path "./") nil)
    (GLTi_strEqual(path "..") nil)
    (GLTi_strStartsWith(path "../") nil)
    ((!GLTi_strStartsWith(path "/") && !GLTi_strStartsWith(path "./")) nil)
    (pcreMatchp("(^|/)\\.\\.(/|$)" path) nil)
    (t t)
  )
)

;; 输入：dirPath — 目录路径字符串
;; 输出：以 / 结尾的规范化目录路径
;; 功能：确保目录路径以 / 结尾
procedure(GLTi_pathEnsureTrailingSlash(dirPath)
  cond(
    (GLTi_strEqual(dirPath "") "")
    (GLTi_strEndsWith(dirPath "/") dirPath)
    (t strcat(dirPath "/"))
  )
)

;; 输入：line — 单行文本
;; 输出：t 或 nil
;; 功能：判断一行是否为 .il 或 .ils 文件路径
procedure(GLTi_pathIsFileLine(line)
  if(GLTi_pathIsValid(line) then
    if(GLTi_strEndsWith(line ".il") || GLTi_strEndsWith(line ".ils") then
      t
    else
      nil
    )
  else
    nil
  )
)

;; 输入：dir — 目录路径，name — 文件名
;; 输出：拼接后的完整路径字符串
;; 功能：按路径规则拼接目录和文件名。若 dir 不以 / 结尾则自动补上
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

;; 输入：path — 路径字符串
;; 输出：若以 ./ 开头则拼入 config 文件目录返回绝对路径，否则原样返回
;; 特许读取：GLTv_bootstrap.configFilePath
procedure(GLTi_pathToAbsolute(path)
  let((configPath dir)
    if(GLTi_strStartsWith(path "./") then
      configPath = GLTi_assocGet('configFilePath GLTv_bootstrap)
      dir = GLTi_pathParent(configPath)
      when(GLTi_strEqual(dir "") && GLTi_strStartsWith(configPath "/")
        dir = "/"
      )
      let((rel)
        rel = substring(path 3)
        if(GLTi_strEqual(rel "") then
          GLTi_pathEnsureTrailingSlash(dir)
        else
          GLTi_pathJoin(dir rel)
        )
      )
    else
      path
    )
  )
)

;; ========== utils/u_list_assoc.il ==========
;; u_list_assoc.il — 列表与关联表小接口
;;
;; 职责：提供无状态的列表与关联表基础操作
;; 依赖：无
;; 对外函数：
;;   GLTi_listAppend(list, item)          — 列表追加
;;   GLTi_listFilter(list, predicate)     — 列表过滤
;;   GLTi_listUniqueBy(list, keyFn)       — 按 key 去重
;;   GLTi_assocGet(key, alist)            — 读取 assoc 值
;;   GLTi_assocSet(key, value, alist)     — 更新 assoc 值

;; 输入：list — 原列表，item — 待追加元素
;; 输出：追加后的新列表
;; 功能：将 item 追加到 list 末尾，返回新列表
procedure(GLTi_listAppend(list item)
  append1(list item)
)

;; 输入：list — 原列表，predicate — 判定函数（接受一个元素，返回 t/nil）
;; 输出：过滤后的新列表
;; 功能：保留 predicate 返回 t 的元素
procedure(GLTi_listFilter(list predicate)
  setof(item list funcall(predicate item))
)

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
;; 依赖：u_string.il（GLTi_strEqual），u_path.il（GLTi_pathToAbsolute）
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
    path = GLTi_pathToAbsolute(path)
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
    path = GLTi_pathToAbsolute(path)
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
    path = GLTi_pathToAbsolute(path)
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
    path = GLTi_pathToAbsolute(path)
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
    when(strlen(dirPath) > 1 && GLTi_strEndsWith(dirPath "/")
      dirPath = substring(dirPath 1 strlen(dirPath) - 1)
    )
    dirPath = GLTi_pathToAbsolute(dirPath)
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
    path = GLTi_pathToAbsolute(path)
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
;; 职责：日志格式化、CIW/文件双通道输出、append 写入 + rename 轮转
;; 依赖：u_string.il（GLTi_strEqual）, u_list_assoc.il（GLTi_assocGet）, u_path.il（GLTi_pathToAbsolute）
;; 特许访问：GLTv_config.logConfig（直接读取全局日志配置）
;; 读写全局：GLTv_logLineCount（当前日志文件行数计数器）
;; 对外函数：
;;   GLTi_writeLog(level, msg) — 写日志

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
    logSub = GLTi_assocGet('logConfig GLTv_config)
    unless(logSub
      return(list(nil "logConfig not found"))
    )
    logToFile   = GLTi_assocGet('logToFile logSub)
    logToCIW    = GLTi_assocGet('logToCIW logSub)
    logFilePath = GLTi_assocGet('logFilePath logSub)
    logFilePath = GLTi_pathToAbsolute(logFilePath)
    maxLines    = GLTi_assocGet('maxLogLines logSub)
    unless(maxLines
      maxLines = 0
    )
    when(stringp(maxLines)
      maxLines = atoi(maxLines)
    )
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
;;           loadedPaths 为本次会话已成功加载的绝对路径集合（由前端持有）

;; 输入：sourceDirs — 源目录记录列表，existingScripts — 现有脚本记录，
;;       selfPath — 工具自身路径（排除）
;; 输出：(t info newScripts)；info 含 hint/scannedCount/addedCount/skippedCount/skippedInfo
procedure(GLTi_scanSkillScripts(sourceDirs existingScripts selfPath)
  let((allFiles existingPaths newScripts skippedInfo skippedCount scannedCount addedCount)
    allFiles = nil
    existingPaths = nil
    scannedCount = 0
    skippedCount = 0
    foreach(script existingScripts
      existingPaths = cons(GLTi_assocGet('path script) existingPaths)
    )
    foreach(dir sourceDirs
      when(GLTi_assocGet('enabled dir)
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
    foreach(script scriptList
      enabled = GLTi_assocGet('enabled script)
      path = GLTi_assocGet('path script)
      when(enabled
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

;; ========== backend/b_persistence.il ==========
;; b_persistence.il — 主配置与轻量化数据注册表持久化
;;
;; 职责：具名主配置读写、S-expression 语法预检、GLT_registry.dat 读写
;; 依赖：u_string.il、u_list_assoc.il、u_path.il、b_file_io.il
;; 对外函数：
;;   GLTi_defaultConfig()                     — 默认主配置
;;   GLTi_loadConfig(configFilePath)          — 加载主配置
;;   GLTi_saveConfig(configFilePath, config)  — 保存主配置
;;   GLTi_configCachePath(configFilePath, cacheDir) — 解析共享缓存目录
;;   GLTi_dataRegistryPath(configFilePath)    — 推导 GLT_registry.dat 路径
;;   GLTi_dataRegistryValueValid(value)       — 可序列化值白名单校验
;;   GLTi_dataRegistryLoad(configFilePath)    — 读取数据注册表
;;   GLTi_dataRegistrySave(configFilePath, entries) — 保存数据注册表

;; ---------- 默认配置 ----------
procedure(GLTi_defaultLogConfig()
  list(
    list('GLT_debug nil)
    list('logFilePath "./GLT.log")
    list('logToFile t)
    list('logToCIW t)
    list('maxLogLines 500)
  )
)
procedure(GLTi_defaultConfig()
  list(
    list('cacheDir "./cache/")
    list('cmdSavePath "./cmd/")
    list('logConfig GLTi_defaultLogConfig())
    list('skillSourceDirs nil)
    list('skillScripts nil)
    list('cmdPresets nil)
  )
)

;; ---------- 配置读取/写入辅助 ----------

;; 以默认 logConfig 为底，只覆盖已知日志子键
procedure(GLTi_mergeLogConfig(value)
  let((merged entry)
    merged = GLTi_defaultLogConfig()
    when(listp(value)
      foreach(entry value
        when(listp(entry) && length(entry) >= 2 &&
             member(car(entry) '(GLT_debug logFilePath logToFile logToCIW maxLogLines))
          merged = GLTi_assocSet(car(entry) cadr(entry) merged)
        )
      )
    )
    merged
  )
)

;; 取记录中指定键（缺失补 nil），丢弃未知字段
procedure(GLTi_configRecordProject(record keys)
  let((result)
    foreach(key keys
      result = append1(result list(key GLTi_assocGet(key record)))
    )
    result
  )
)

;; 投影列表中的每条记录
procedure(GLTi_configListProject(records keys)
  let((result)
    when(listp(records)
      foreach(entry records
        when(listp(entry)
          result = append1(result GLTi_configRecordProject(entry keys))
        )
      )
    )
    result
  )
)

;; 输入：filePath — S-expression 文件，label — 错误信息标签
;; 输出：(success info)
;; 功能：字符串/转义/注释感知的括号配对预检，覆盖缺失括号、多余括号与未闭合字符串
procedure(GLTi_persistencePrecheckSyntax(filePath label)
  prog((port readResult)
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

;; 输入：configFilePath — 配置文件路径
;; 输出：(success info config)
;;       文件不存在/为空返回 (t "" nil)；已有文件缺失 logConfig 或子键按默认值补齐
;; 功能：读取具名主配置（内存与磁盘同构）。未知顶层键/记录字段忽略。
procedure(GLTi_loadConfig(configFilePath)
  prog((existsResult syntaxResult port readResult config hadAny expr key val)
    existsResult = GLTi_fileExists(configFilePath)
    if(car(existsResult) then
      if(caddr(existsResult) then nil
        else return(list(t "" nil))
      )
    else
      return(list(nil cadr(existsResult) nil))
    )
    syntaxResult = GLTi_persistencePrecheckSyntax(configFilePath "config")
    unless(car(syntaxResult)
      return(list(nil cadr(syntaxResult) nil))
    )
    port = nil
    config = nil
    hadAny = nil
    readResult = errset(
      unwindProtect(
        prog(()
          port = infile(configFilePath)
          unless(port return(list(nil "cannot open config file" nil)))
          while(t
            expr = read(port)
            cond(
              (null(expr) return(t))
              (expr == t nil)  ; read 对注释行返回 t
              (t
                unless(listp(expr) && length(expr) == 2
                  return(list(nil "config syntax error" nil))
                )
                key = car(expr)
                val = cadr(expr)
                hadAny = t
                case(key
                  ('cacheDir
                    config = GLTi_assocSet('cacheDir val config)
                  )
                  ('cmdSavePath
                    config = GLTi_assocSet('cmdSavePath val config)
                  )
                  ('logConfig
                    config = GLTi_assocSet('logConfig GLTi_mergeLogConfig(val) config)
                  )
                  ('skillSourceDirs
                    config = GLTi_assocSet('skillSourceDirs
                      GLTi_configListProject(val '(path enabled)) config)
                  )
                  ('skillScripts
                    config = GLTi_assocSet('skillScripts
                      GLTi_configListProject(val '(enabled name path)) config)
                  )
                  ('cmdPresets
                    config = GLTi_assocSet('cmdPresets
                      GLTi_configListProject(val
                        '(name path type menuEnabled reminderEnabled executionCount lastModifiedTime))
                      config)
                  )
                )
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
        when(hadAny && !assoc('logConfig config)
          config = GLTi_assocSet('logConfig GLTi_defaultLogConfig() config)
        )
        return(list(t "" (if hadAny then config else nil)))
      else
        return(readResult)
      )
    else
      return(list(nil "config read failed" nil))
    )
  )
)

;; 输入：configFilePath — 配置文件路径，config — 具名主配置
;; 输出：(success info)
;; 功能：递归创建父目录并按固定顶层键顺序写出；记录仅写规范字段（过滤运行期/未知字段）
procedure(GLTi_saveConfig(configFilePath config)
  prog((dirPath dirResult port writeOk cacheDir cmdSavePath logConfig sources scripts presets)
    dirPath = GLTi_pathParent(configFilePath)
    when(!GLTi_strEqual(dirPath "") && !GLTi_strEqual(dirPath configFilePath)
      dirResult = GLTi_ensureDirectory(dirPath)
      if(car(dirResult) then nil
        else return(list(nil cadr(dirResult)))
      )
    )
    cacheDir = GLTi_assocGet('cacheDir config)
    cmdSavePath = GLTi_assocGet('cmdSavePath config)
    logConfig = GLTi_mergeLogConfig(GLTi_assocGet('logConfig config))
    sources = GLTi_configListProject(GLTi_assocGet('skillSourceDirs config) '(path enabled))
    scripts = GLTi_configListProject(GLTi_assocGet('skillScripts config) '(enabled name path))
    presets = GLTi_configListProject(GLTi_assocGet('cmdPresets config)
      '(name path type menuEnabled reminderEnabled executionCount lastModifiedTime))
    port = nil
    writeOk = errset(
      unwindProtect(
        prog(()
          port = outfile(configFilePath "w")
          if(port then nil else return(nil))
          fprintf(port "; GL_Tools config — auto-generated, do not edit\n\n")
          fprintf(port "(cacheDir %L)\n" cacheDir)
          fprintf(port "(cmdSavePath %L)\n" cmdSavePath)
          fprintf(port "(logConfig %L)\n" logConfig)
          fprintf(port "(skillSourceDirs %L)\n" sources)
          fprintf(port "(skillScripts %L)\n" scripts)
          fprintf(port "(cmdPresets %L)\n" presets)
          return(t)
        )
        prog(() when(port close(port)))
      )
      nil
    )
    if(writeOk then
      writeOk = car(writeOk)
      if(writeOk then return(list(t ""))
        else return(list(nil "cannot create config file"))
      )
    else
      return(list(nil "config write failed"))
    )
  )
)

;; 输入：configFilePath — 主配置文件路径，cacheDir — 生效配置中的缓存目录原串
;; 输出：绝对化且带尾随 / 的路径字符串；无法解析返回 nil
;; 功能：按配置文件目录解析 ./ 相对路径，不创建目录（由调用方按需创建）
procedure(GLTi_configCachePath(configFilePath cacheDir)
  let((dir path)
    cond(
      ((!stringp(cacheDir)) nil)
      (GLTi_strStartsWith(cacheDir "/") GLTi_pathEnsureTrailingSlash(cacheDir))
      (GLTi_strStartsWith(cacheDir "./")
        dir = GLTi_pathParent(configFilePath)
        when(GLTi_strEqual(dir "") && GLTi_strStartsWith(configFilePath "/")
          dir = "/"
        )
        path = GLTi_pathJoin(dir substring(cacheDir 3))
        GLTi_pathEnsureTrailingSlash(path)
      )
      (t nil)
    )
  )
)

;; 轻量化数据注册表（GLT_registry.dat）

;; 推导主配置同目录下的 GLT_registry.dat 路径
procedure(GLTi_dataRegistryPath(configFilePath)
  let((dir)
    dir = GLTi_pathParent(configFilePath)
    when(GLTi_strEqual(dir "") && GLTi_strStartsWith(configFilePath "/")
      dir = "/"
    )
    GLTi_pathJoin(dir "GLT_registry.dat")
  )
)

;; 可序列化值白名单：string/integer/float/symbol/nil 及递归纯 list
procedure(GLTi_dataRegistryValueValid(value)
  cond(
    (stringp(value) t)
    (numberp(value) t)
    (symbolp(value) t)
    (null(value) t)
    (listp(value)
      GLTi_dataRegistryValueValid(car(value)) &&
      GLTi_dataRegistryValueValid(cdr(value))
    )
    (t nil)
  )
)

;; 输入：configFilePath — 主配置文件路径
;; 输出：(success info entries)；不存在/为空返回 (t "" nil)
;; 功能：读取 GLT_registry.dat；损坏返回可读错误，不抛异常
procedure(GLTi_dataRegistryLoad(configFilePath)
  prog((registryPath existsResult syntaxResult port readResult entries expr key val)
    registryPath = GLTi_dataRegistryPath(configFilePath)
    existsResult = GLTi_fileExists(registryPath)
    unless(car(existsResult)
      return(list(nil cadr(existsResult) nil))
    )
    unless(caddr(existsResult)
      return(list(t "" nil))
    )
    syntaxResult = GLTi_persistencePrecheckSyntax(registryPath "data registry")
    unless(car(syntaxResult)
      return(list(nil cadr(syntaxResult) nil))
    )
    port = nil
    entries = nil
    readResult = errset(
      unwindProtect(
        prog(()
          port = infile(registryPath)
          unless(port return(list(nil "cannot open data registry file" nil)))
          while(t
            expr = read(port)
            cond(
              (null(expr) return(t))
              (expr == t nil)
              (t
                unless(listp(expr) && length(expr) == 2
                  return(list(nil "data registry syntax error: entry must be (key value)" nil))
                )
                key = car(expr)
                val = cadr(expr)
                unless(stringp(key) && strlen(GLTi_strTrim(key)) > 0
                  return(list(nil "data registry syntax error: key must be a non-empty string" nil))
                )
                unless(GLTi_dataRegistryValueValid(val)
                  return(list(nil "data registry contains unsupported value type" nil))
                )
                entries = GLTi_assocSet(key val entries)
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
      return(list(nil "data registry read failed" nil))
    )
  )
)

;; 输入：configFilePath — 主配置文件路径，entries — list((key value), ...)
;; 输出：(success info)
;; 功能：校验后即时写出 GLT_registry.dat（递归创建父目录）
procedure(GLTi_dataRegistrySave(configFilePath entries)
  prog((registryPath dirPath dirResult port writeOk)
    unless(listp(entries)
      return(list(nil "data registry entries must be a list"))
    )
    foreach(entry entries
      unless(listp(entry) && length(entry) == 2 &&
             stringp(car(entry)) && strlen(GLTi_strTrim(car(entry))) > 0
        return(list(nil "data registry entry must be (key value) with a non-empty string key"))
      )
      unless(GLTi_dataRegistryValueValid(cadr(entry))
        return(list(nil "value is not serializable (unsupported type)"))
      )
    )
    registryPath = GLTi_dataRegistryPath(configFilePath)
    dirPath = GLTi_pathParent(registryPath)
    when(!GLTi_strEqual(dirPath "") && !GLTi_strEqual(dirPath registryPath)
      dirResult = GLTi_ensureDirectory(dirPath)
      if(car(dirResult) then nil
        else return(list(nil cadr(dirResult)))
      )
    )
    port = nil
    writeOk = errset(
      unwindProtect(
        prog(()
          port = outfile(registryPath "w")
          if(port then nil else return(nil))
          fprintf(port "; GL_Tools lightweight data registry — auto-generated, do not edit\n\n")
          foreach(entry entries
            fprintf(port "(%L %L)\n" car(entry) cadr(entry))
          )
          return(t)
        )
        prog(() when(port close(port)))
      )
      nil
    )
    if(writeOk then
      writeOk = car(writeOk)
      if(writeOk then return(list(t ""))
        else return(list(nil "cannot write data registry file"))
      )
    else
      return(list(nil "data registry write failed"))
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
      when(GLTi_strEqual(path GLTi_assocGet('path preset)) pathHit = t)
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
      result = cons(if(GLTi_strEqual(GLTi_assocGet(field p) value) then newEntry else p) result)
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
                      GLTi_strEqual(GLTi_assocGet('path p) path))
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
    cmdSavePath = GLTi_pathToAbsolute(cmdSavePath)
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
      filePath = GLTi_pathToAbsolute(nth(i lines))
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
  errset(view(GLTi_pathToAbsolute(path)) nil)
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
    if(f hiReportGetSelectedItems(f) else nil)
  )
)
procedure(GLTf_reportChoices(page field)
  let((f)
    f = GLTf_fieldGet(page field)
    if(f f->choices else nil)
  )
)

;; 路径字段 Hint 刷新：text 为空 / 与已保存一致 / 可保存 / 非法
procedure(GLTf_pathHintRefresh(page field hintField value savedValue invalidText)
  let((text)
    cond(
      (GLTi_strEqual(value "") text = "Empty")
      (GLTi_strEqual(value savedValue)
        text = if(GLTi_pathIsValid(value) then "" else invalidText))
      (GLTi_pathIsValid(value) text = "Save required")
      (t text = invalidText)
    )
    GLTf_fieldSet(page hintField text)
  )
)

;; 路径字段输入校验：合法则规范化（可选补尾 /），否则回退已保存值
procedure(GLTf_pathFieldNormalize(page field ensureTrailing savedValue warnText)
  let((value finalValue)
    value = GLTf_fieldRead(page field)
    if(GLTi_pathIsValid(value) then
      finalValue = if(ensureTrailing then GLTi_pathEnsureTrailingSlash(value) else value)
    else
      GLTi_writeLog('WARN sprintf(nil "%s: %s" warnText savedValue))
      finalValue = savedValue
    )
    GLTf_fieldSet(page field finalValue)
    finalValue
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

;; ========== frontend/f_basic_config.il ==========
;; f_basic_config.il — Page1 Basic Config 控件回调与校验
;;
;; 依赖：u_string.il、u_path.il、b_file_io.il、b_log.il、f_widget_wrappers.il
;; 持有数据：GLTv_config.cacheDir、GLTv_config.logConfig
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
    t_latestTextValue GLTi_assocGet('cacheDir GLTv_config) "Invalid path format")
  t
)
procedure(GLTf_cacheDirFieldBlurCB(o_field g_scope)
  let((savedValue finalValue)
    savedValue = GLTi_assocGet('cacheDir GLTv_config)
    finalValue = GLTf_pathFieldNormalize('tabPage_Basic_Config 'cacheDirField t savedValue
      "Cache dir invalid, reverted to saved")
    GLTf_pathHintRefresh('tabPage_Basic_Config 'cacheDirField 'cacheDirHintLabel
      finalValue savedValue "Invalid path format")
  )
)
procedure(GLTf_logFileFieldChangedCB(o_field g_scope t_latestTextValue g_sourceOfChange)
  let((savedValue)
    savedValue = GLTi_assocGet('logFilePath GLTi_assocGet('logConfig GLTv_config))
    GLTf_pathHintRefresh('tabPage_Basic_Config 'logFileField 'logFileHintLabel
      t_latestTextValue savedValue "Invalid path format")
    t
  )
)
procedure(GLTf_logFileFieldBlurCB(o_field g_scope)
  let((savedValue finalValue)
    savedValue = GLTi_assocGet('logFilePath GLTi_assocGet('logConfig GLTv_config))
    finalValue = GLTf_pathFieldNormalize('tabPage_Basic_Config 'logFileField nil savedValue
      "Log file path invalid, reverted to saved")
    GLTf_pathHintRefresh('tabPage_Basic_Config 'logFileField 'logFileHintLabel
      finalValue savedValue "Invalid path format")
  )
)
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

;; ========== frontend/f_skill_management.il ==========
;; f_skill_management.il — Page2 Skill Management
;;
;; 记录结构：
;;   skillSourceDirs: ((path string) (enabled bool))
;;   skillScripts:    ((enabled bool) (name string) (path string))
;; 运行期 status 由 GLTv_registry.loadedPaths（已成功加载绝对路径集合）派生
;; 依赖：u_string.il、u_path.il、b_script.il、b_log.il、f_widget_wrappers.il
procedure(GLTf_skillSourceDirExists(path)
  let((found)
    foreach(d GLTi_assocGet('skillSourceDirs GLTv_config)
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
    if(GLTi_pathIsValid(value) then
      normalized = GLTi_pathEnsureTrailingSlash(value)
      if(GLTf_skillSourceDirExists(normalized) then
        GLTf_showWarningDialog("Duplicate" "Source directory already exists.")
        GLTi_writeLog('WARN sprintf(nil "Source dir already exists: %s" normalized))
      else
        GLTv_config = GLTi_assocSet('skillSourceDirs
          append1(GLTi_assocGet('skillSourceDirs GLTv_config)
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
      dirs = GLTi_assocGet('skillSourceDirs GLTv_config)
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
      GLTi_assocGet('skillSourceDirs GLTv_config) '(path) '(1))
    entry = car(rowItems)
    unless(entry
      GLTi_writeLog('DEBUG "Source dir double-click: row not found"))
    when(entry
      path = GLTi_assocGet('path entry)
      dirs = GLTi_assocGet('skillSourceDirs GLTv_config)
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
    foreach(d GLTi_assocGet('skillSourceDirs GLTv_config)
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
    sourceDirs = GLTi_assocGet('skillSourceDirs GLTv_config)
    existingScripts = GLTi_assocGet('skillScripts GLTv_config)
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
    if(GLTi_pathIsValid(value) then
      scripts = GLTi_assocGet('skillScripts GLTv_config)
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
      scripts = GLTi_assocGet('skillScripts GLTv_config)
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
procedure(GLTf_skillLoadScripts(force action)
  let((scripts result info failures loaded)
    scripts = GLTi_assocGet('skillScripts GLTv_config)
    result = GLTi_loadScripts(scripts force GLTi_assocGet('loadedPaths GLTv_registry))
    if(car(result) then
      info = cadr(result)
      loaded = caddr(result)
      GLTv_registry = GLTi_assocSet('loadedPaths loaded GLTv_registry)
      failures = GLTi_assocGet('failures info)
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
      GLTi_assocGet('skillScripts GLTv_config) '(path) '(3)))
    unless(entry
      GLTi_writeLog('DEBUG "Script double-click: row not found"))
    when(entry
      path = GLTi_assocGet('path entry)
      scripts = GLTi_assocGet('skillScripts GLTv_config)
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
    foreach(s GLTi_assocGet('skillScripts GLTv_config)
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
  if(member(GLTi_pathToAbsolute(GLTi_assocGet('path script))
           GLTi_assocGet('loadedPaths GLTv_registry))
    "loaded"
    "unloaded"
  )
)

;; ========== frontend/f_cmd_management.il ==========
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
procedure(GLTf_cmdSavePathFieldChangedCB(o_field g_scope t_latestTextValue g_sourceOfChange)
  GLTf_pathHintRefresh('tabPage_CMD_Management 'cmdSavePathField 'cmdSavePathHintLabel
    t_latestTextValue GLTi_assocGet('cmdSavePath GLTv_config) "Invalid dir path format")
  t
)
procedure(GLTf_cmdSavePathFieldBlurCB(o_field g_scope)
  let((savedValue finalValue)
    savedValue = GLTi_assocGet('cmdSavePath GLTv_config)
    finalValue = GLTf_pathFieldNormalize('tabPage_CMD_Management 'cmdSavePathField
      t savedValue "CMD save path invalid, reverted to saved")
    GLTf_pathHintRefresh('tabPage_CMD_Management 'cmdSavePathField 'cmdSavePathHintLabel
      finalValue savedValue "Invalid dir path format")
  )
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


procedure(GLTf_cmdCommandFieldChangedCB()
  t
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
  prog((content mode name cmdInput opts result answer)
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
        GLTf_fieldSet('tabPage_CMD_Management 'cmdNameField "")
        cmdInput = GLTf_buildCmdInput()
        GLTf_cmdAddMultiFileRound(GLTi_assocGet('cmdPresets GLTv_config) cmdInput)
      )
      ((mode == 'command)
        if(GLTi_strEqual(name "") then
          GLTi_writeLog('WARN "CMD add (command) rejected: name required")
          GLTf_fieldSet('tabPage_CMD_Management 'cmdHintLabel "Name is required")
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
      presets = GLTi_assocGet('cmdPresets GLTv_config)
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
              GLTi_deleteCmdFile(GLTi_assocGet('path p)))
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
      presets = GLTi_assocGet('cmdPresets GLTv_config)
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
    presets = GLTi_assocGet('cmdPresets GLTv_config)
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
    presets = GLTi_assocGet('cmdPresets GLTv_config)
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
      presets = GLTi_assocGet('cmdPresets GLTv_config)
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
      presets = GLTi_assocGet('cmdPresets GLTv_config)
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
    presets = GLTi_assocGet('cmdPresets GLTv_config)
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
      presets = GLTi_assocGet('cmdPresets GLTv_config)
      choices = GLTf_reportChoices('tabPage_CMD_Management 'cmdPresetsReportField)
      selPresets = GLTf_selectedRecords(selected choices presets '(name path) '(2 3))
      scripts = GLTi_assocGet('skillScripts GLTv_config)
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
              foreach(s scripts when(GLTi_strEqual(GLTi_assocGet('path s) path) dup = t))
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
;; 对外函数：GLTf_initSystemItems, GLTf_refreshCmdItems, GLTf_rebuildMenu, GLTf_menuBuildNode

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

;; 输入：无（隐式读取 GLTv_registry.menuItems 三栏）
;; 输出：t / nil
;; 功能：拼接 system → plugins → [动态分隔线] → cmd 三栏，传入渲染器构建 SKILL menu 对象，
;;       销毁旧 GLTv_menu 后写入新对象并插入 CIW banner 末尾
procedure(GLTf_rebuildMenu()
  prog((reg allItems menuItems ciwWindow bannerPos)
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
    presets = GLTi_assocGet('cmdPresets GLTv_config)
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
    presets = GLTi_assocGet('cmdPresets GLTv_config)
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
    presets = GLTi_assocGet('cmdPresets GLTv_config)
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
    presets = GLTi_assocGet('cmdPresets GLTv_config)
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

;; ========== frontend/f_ext_interface.il ==========
;; f_ext_interface.il — GLT_* 第三方扩展接口 + 轻量插件
;;
;; 职责：菜单注册/注销 + 轻量化插件构建（自动生成 HI 表单）
;; 依赖：u_string.il、u_list_assoc.il、f_menu.il、f_widget_wrappers.il、b_file_io.il、b_persistence.il
;; 持有变量：GLTv_registry、GLTv_litePluginForms
;;
;; 公共 API：
;;   GLT_addMenuItem(label [?callback] [?type] [?parent] [?id])
;;     => list(t/nil, info, result)
;;   GLT_removeMenuItem(id)
;;     => list(t/nil, info, result)
;;   GLT_litePlugin(label funcName paramSpecs [parent])
;;     => list(t/nil, info, result)
;;   GLT_getCacheDir()
;;   GLT_regGet(key [default])
;;   GLT_regSet(key value)
;;   GLT_regRemove(key)
;;   GLT_regKeys([prefix])


;; 占位回调：当用户未提供 callback 时自动绑定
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

;; 输入：pathStr — parent 路径字符串（如 "/Tools/Import/"）
;; 输出：nil（根层级）、list of string（路径段列表）、或 'error（格式非法）
;; 功能：校验 "/A/B/" 格式，剥去首尾 "/" 后按 "/" 拆分，返回段列表
;;       "/"、""、nil 均返回 nil（根层级）
procedure(GLTf_parseParentPath(pathStr)
  prog((str len inner)
    unless(stringp(pathStr)
      return(nil)
    )
    str = pathStr
    len = strlen(str)
    if(len == 0 then
      return(nil)
    )
    unless(substring(str 1 1) == "/"
      GLTi_writeLog('WARN sprintf(nil "GLTf_parseParentPath: '%s' must start with /" str))
      return('error)
    )
    unless(substring(str len 1) == "/"
      GLTi_writeLog('WARN sprintf(nil "GLTf_parseParentPath: '%s' must end with /" str))
      return('error)
    )
    if(len == 1 then
      return(nil)
    )
    inner = substring(str 2 len - 2)
    if(strlen(inner) == 0 then
      return(nil)
    )
    return(GLTi_strSplitBy(inner "/"))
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
;; 功能：清理 nodes 及其所有后代节点的轻量插件表单缓存。
;;       节点覆盖（reload）或删除时必须调用，确保新的 spec/funcName 立即生效。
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
;; 仅更新注册表，不重建菜单；菜单刷新由调用方或系统重建时机统一完成。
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
    return(list(t "" id))
  )
)


;; GLT_addMenuItem — 第三方菜单注册。item / separator 类型。
;; GLT_litePlugin   — 轻量插件注册。type='litePlugin，children 存 spec。
;; 两者均委托 GLTf_registerNode 完成实际注册。
;; 注册仅更新注册表，不自动重建菜单。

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
                       ('libName   if(cv then cv~>libName else ""))
                       ('cellName  if(cv then cv~>cellName else ""))
                       ('viewName  "schematic")
                       ('file  sprintf(nil "/share/%s/%s" getShellEnvVar("USER") GLTf_sanitizeName(label)))
                       ('dir   sprintf(nil "/share/%s/" getShellEnvVar("USER")))
                       (t      "")))
        fieldSym = concat(sprintf(nil "GLT_lp_%d" idx))
        promptWidth = if(member(psType list('libName 'cellName 'viewName)) then 60 else 0)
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
;; 输出：list(t / nil, info, result)
;;       status=t → 成功（即使 id 不存在也静默成功），info=""，result=""
;;       status=nil → id 不以 "GLT_Menu_ext_" 开头被拒绝
;; 功能：递归遍历注册表树按 id 精确删除节点。type='submenu 节点被删除时
;;       其整个 children 子树自动级联清理。仅更新注册表，不重建菜单；
;;       菜单刷新由 GLTf_rebuildMenu() 等系统重建时机统一完成。
procedure(GLT_removeMenuItem(id)
  prog((reg plugins newPlugins)
    unless(GLTi_strStartsWith(id "GLT_Menu_ext_")
      GLTi_writeLog('WARN sprintf(nil "GLT_removeMenuItem rejected: id '%L' must start with 'GLT_Menu_ext_'" id))
      return(list(nil sprintf(nil "id must start with 'GLT_Menu_ext_', got: %L" id) nil))
    )
    reg = GLTi_assocGet('menuItems GLTv_registry)
    plugins = GLTi_assocGet('plugins reg)
    ; --- 删除前同步失效被删节点（含级联子树）的轻量插件表单缓存 ---
    let((node)
      node = GLTf_findNodeById(plugins id)
      when(node
        GLTf_invalidateLitePluginFormsInTree(list(node))
      )
    )
    newPlugins = GLTf_removeFromTree(plugins id)
    reg = GLTi_assocSet('plugins newPlugins reg)
    GLTv_registry = GLTi_assocSet('menuItems reg GLTv_registry)
    GLTi_writeLog('INFO sprintf(nil "Menu item removed: %s" id))
    return(list(t "" ""))
  )
)


;; 内部：返回当前已初始化会话的主配置文件路径；未初始化返回 nil
procedure(GLTf_configFilePath()
  let((configPath)
    configPath = nil
    when(boundp('GLTv_bootstrap) && GLTv_bootstrap
      configPath = GLTi_assocGet('configFilePath GLTv_bootstrap)
    )
    if(stringp(configPath) && strlen(configPath) > 0 then configPath else nil)
  )
)

;; 内部：key 必须为非空字符串且不能是纯空白
procedure(GLTf_dataRegistryKeyValid(key)
  if(stringp(key) then
    strlen(GLTi_strTrim(key)) > 0
  else
    nil
  )
)

;; 获取已绝对化且带尾随 / 的插件共享缓存目录；不存在时自动递归创建
procedure(GLT_getCacheDir()
  prog((configPath cacheDir path dirResult makePath)
    configPath = GLTf_configFilePath()
    unless(configPath
      return(nil)
    )
    cacheDir = GLTi_assocGet('cacheDir GLTv_config)
    path = GLTi_configCachePath(configPath cacheDir)
    unless(path
      return(nil)
    )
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

;; 输入：key — 键名；default — 键不存在/非法/未初始化时的返回值
;; 输出：已存值或 default
;; 功能：读取轻量化数据注册表；任何读取或文件错误均按 default 返回，不抛异常。
procedure(GLT_regGet(key @optional default)
  prog((configPath loadResult entry)
    unless(GLTf_dataRegistryKeyValid(key)
      return(default)
    )
    configPath = GLTf_configFilePath()
    unless(configPath
      return(default)
    )
    loadResult = GLTi_dataRegistryLoad(configPath)
    unless(car(loadResult)
      GLTi_writeLog('WARN sprintf(nil "GLT_regGet failed: %s" cadr(loadResult)))
      return(default)
    )
    entry = assoc(key caddr(loadResult))
    return(if(entry then cadr(entry) else default))
  )
)

;; 输入：key — 键名；value — 可序列化纯值
;; 输出：(ok info)
;; 功能：校验 key/value 与保留前缀后更新内存条目并即时落盘。
procedure(GLT_regSet(key value)
  prog((configPath loadResult entries saveResult)
    unless(GLTf_dataRegistryKeyValid(key)
      return(list(nil "key must be a non-empty string"))
    )
    when(GLTi_strStartsWith(key "GLT/")
      return(list(nil "key prefix 'GLT/' is reserved for framework internals"))
    )
    unless(GLTi_dataRegistryValueValid(value)
      return(list(nil "value is not serializable (unsupported type)"))
    )
    configPath = GLTf_configFilePath()
    unless(configPath
      return(list(nil "GL_Tools not initialized"))
    )
    loadResult = GLTi_dataRegistryLoad(configPath)
    unless(car(loadResult)
      return(list(nil cadr(loadResult)))
    )
    entries = GLTi_assocSet(key value caddr(loadResult))
    saveResult = GLTi_dataRegistrySave(configPath entries)
    if(car(saveResult) then
      return(list(t ""))
    else
      return(list(nil cadr(saveResult)))
    )
  )
)

;; 输入：key — 键名
;; 输出：(ok info)
;; 功能：校验 key 与保留前缀后删除指定键并即时落盘；不存在时幂等成功。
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
    loadResult = GLTi_dataRegistryLoad(configPath)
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
      saveResult = GLTi_dataRegistrySave(configPath newEntries)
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

;; 输入：prefix — 可选前缀；非空字符串时仅返回以此开头的键
;; 输出：键名列表（无条目返回 nil）
procedure(GLT_regKeys(@optional prefix)
  prog((configPath loadResult keys key)
    configPath = GLTf_configFilePath()
    unless(configPath
      return(nil)
    )
    loadResult = GLTi_dataRegistryLoad(configPath)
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

procedure(GLT_debugOn()
  let((logSub)
    logSub = GLTi_assocGet('logConfig GLTv_config)
    when(logSub
      GLTv_config = GLTi_assocSet('logConfig
        GLTi_assocSet('GLT_debug t logSub) GLTv_config)
    )
    t
  )
)
procedure(GLT_debugOff()
  let((logSub)
    logSub = GLTi_assocGet('logConfig GLTv_config)
    when(logSub
      GLTv_config = GLTi_assocSet('logConfig
        GLTi_assocSet('GLT_debug nil logSub) GLTv_config)
    )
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

;; ========== frontend/f_window_lifecycle.il ==========
;; f_window_lifecycle.il — 配置窗口生命周期与整窗流程模块
;;
;; 职责：窗口创建、复用、关闭、整窗回填、整窗采集、整窗校验、OK/Apply/Cancel/Defaults、防重入
;; 依赖：u_string.il（GLTi_strEqual）, u_path.il（GLTi_pathIsValid）
;;       b_persistence.il（GLTi_loadConfig, GLTi_saveConfig）
;;       b_script.il（GLTi_loadScripts）
;;       f_basic_config.il, f_skill_management.il, f_cmd_management.il, f_menu.il
;; 持有变量：GLTv_windowForm, GLTv_doneInProgress

;; 按 (name, path) 键用旧 cmdPresets 的运行期字段覆盖新列表
procedure(GLTf_mergeCmdPresets(newPresets oldPresets)
  let((result old)
    foreach(p newPresets
      old = nil
      foreach(o oldPresets
        when(GLTi_strEqual(GLTi_assocGet('name p) GLTi_assocGet('name o)) &&
             GLTi_strEqual(GLTi_assocGet('path p) GLTi_assocGet('path o))
          old = o
        )
      )
      result = append1(result
        if(old then
          GLTi_assocSet('lastModifiedTime GLTi_assocGet('lastModifiedTime old)
            GLTi_assocSet('executionCount GLTi_assocGet('executionCount old) p))
        else p))
    )
    result
  )
)
procedure(GLTf_mergeDiskConfig(diskConfig oldConfig)
  if(oldConfig then
    GLTi_assocSet('cmdPresets
      GLTf_mergeCmdPresets(GLTi_assocGet('cmdPresets diskConfig)
        GLTi_assocGet('cmdPresets oldConfig))
      diskConfig)
  else
    diskConfig
  )
)

;; 打开配置窗口：首次创建或复用已有窗口；加载成功且非空时以磁盘配置为准并按 (name,path) 保留运行期字段
procedure(GLTf_openConfigForm()
  let((loadResult)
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
          GLTv_config = GLTi_assocGet('defaults GLTv_bootstrap)
          GLTi_writeLog('INFO "Config form created, using defaults")
        )
      else
        GLTi_writeLog('WARN "Config form created, load failed")
      )
    )
    GLTf_fillConfigForm()
    hiDisplayForm(GLTv_windowForm)
    t
  )
)

procedure(GLTf_createConfigForm()
  let((defaults logDefaults tabFields page1Fields page2Fields page3Fields)
    defaults = GLTi_assocGet('defaults GLTv_bootstrap)
    logDefaults = GLTi_assocGet('logConfig defaults)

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
        ?defValue ""
        ?changeCB 'GLTf_cmdCommandFieldChangedCB) 30:170 590:110 120)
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

;; 将 GLTv_config 中的数据回填到三页全部控件
procedure(GLTf_fillConfigForm()
  ; Page1
  GLTf_fieldSet('tabPage_Basic_Config 'configFileField GLTi_assocGet('configFilePath GLTv_bootstrap))
  GLTf_fieldSet('tabPage_Basic_Config 'cacheDirField GLTi_assocGet('cacheDir GLTv_config))
  let((logSub)
    logSub = GLTi_assocGet('logConfig GLTv_config)
    unless(logSub
      GLTi_writeLog('WARN "logConfig key missing during form fill"))
    when(logSub
      GLTf_fieldSet('tabPage_Basic_Config 'logFileField GLTi_assocGet('logFilePath logSub))
      GLTf_fieldSet('tabPage_Basic_Config 'logToFileCheck GLTi_assocGet('logToFile logSub))
      GLTf_fieldSet('tabPage_Basic_Config 'logToCIWCheck GLTi_assocGet('logToCIW logSub))
      GLTf_fieldSet('tabPage_Basic_Config 'maxLogLinesField GLTi_assocGet('maxLogLines logSub))
    )
  )
  ; Page2
  GLTf_sourceDirsReportFieldRefresh()
  GLTf_skillReportFieldRefresh()
  GLTf_fieldSet('tabPage_Skill_Management 'skillStatusLabel "")
  ; Page3
  GLTf_fieldSet('tabPage_CMD_Management 'cmdSavePathField GLTi_assocGet('cmdSavePath GLTv_config))
  GLTf_cmdPresetsReportFieldRefresh()
  ; 初始禁用按钮
  GLTf_fieldSetEnabled('tabPage_Skill_Management 'removeSourceButton nil)
  GLTf_fieldSetEnabled('tabPage_Skill_Management 'removeScriptButton nil)
  GLTf_fieldSetEnabled('tabPage_CMD_Management 'cmdRemoveButton nil)
  GLTf_fieldSetEnabled('tabPage_CMD_Management 'cmdTransferButton nil)
  GLTf_fieldSetEnabled('tabPage_CMD_Management 'cmdInsertToMenuButton nil)
  GLTf_fieldSetEnabled('tabPage_CMD_Management 'cmdRemoveFromMenuButton nil)
)

;; 从三页控件采集当前值，组装为 config 对象
procedure(GLTf_collectConfigData()
  let((logSub)
    logSub = GLTi_assocGet('logConfig GLTv_config)
    list(
      list('cacheDir GLTf_fieldRead('tabPage_Basic_Config 'cacheDirField))
      list('cmdSavePath GLTf_fieldRead('tabPage_CMD_Management 'cmdSavePathField))
      list('logConfig list(
        list('GLT_debug GLTi_assocGet('GLT_debug logSub))
        list('logFilePath GLTf_fieldRead('tabPage_Basic_Config 'logFileField))
        list('logToFile GLTf_fieldRead('tabPage_Basic_Config 'logToFileCheck))
        list('logToCIW GLTf_fieldRead('tabPage_Basic_Config 'logToCIWCheck))
        list('maxLogLines atoi(GLTf_fieldRead('tabPage_Basic_Config 'maxLogLinesField)))
      ))
      list('skillSourceDirs GLTi_assocGet('skillSourceDirs GLTv_config))
      list('skillScripts GLTi_assocGet('skillScripts GLTv_config))
      list('cmdPresets GLTi_assocGet('cmdPresets GLTv_config))
    )
  )
)

;; 配置字段校验：合法返回规范化值，非法回退已保存值
procedure(GLTf_valConfigField(fieldName value savedValue)
  cond(
    ((fieldName == 'cacheDir || fieldName == 'logFilePath || fieldName == 'cmdSavePath)
      let((str)
        str = if(stringp(value) then GLTi_strTrim(value) else "")
        if(GLTi_strEqual(str "") then savedValue
          else if(GLTi_strStartsWith(str "/") || GLTi_strStartsWith(str "./") then str else savedValue)
        )
      )
    )
    ((fieldName == 'maxLogLines)
      let((s checkStr)
        s = if(stringp(value) then GLTi_strTrim(value) else value)
        checkStr = if(fixp(s) then sprintf(nil "%d" s)
          else if(stringp(s) then s else ""))
        if(pcreMatchp("^(0|[1-9][0-9]*)$" checkStr) then s else savedValue)
      )
    )
    (t if(stringp(value) then GLTi_strTrim(value) else ""))
  )
)

;; 校验 config 对象各字段
procedure(GLTf_validateConfigData(config)
  let((validatedConfig key val savedVal logSub)
    validatedConfig = nil
    foreach(entry config
      key = car(entry)
      val = cadr(entry)
      cond(
        ((key == 'cacheDir || key == 'cmdSavePath)
          savedVal = GLTi_assocGet(key GLTv_config)
          validatedConfig = cons(list(key GLTf_valConfigField(key val savedVal)) validatedConfig)
        )
        ((key == 'logConfig)
          logSub = val
          validatedConfig = cons(
            list(
              key
              list(
                list('GLT_debug GLTi_assocGet('GLT_debug logSub))
                list('logFilePath
                  GLTf_valConfigField(
                    'logFilePath
                    GLTi_assocGet('logFilePath logSub)
                    GLTi_assocGet('logFilePath GLTi_assocGet('logConfig GLTv_config))
                  )
                )
                list('logToFile GLTi_assocGet('logToFile logSub))
                list('logToCIW GLTi_assocGet('logToCIW logSub))
                list('maxLogLines
                  GLTf_valConfigField(
                    'maxLogLines
                    GLTi_assocGet('maxLogLines logSub)
                    GLTi_assocGet('maxLogLines GLTi_assocGet('logConfig GLTv_config))
                  )
                )
              )
            )
            validatedConfig
          )
        )
        (t
          validatedConfig = cons(entry validatedConfig)
        )
      )
    )
    list(t reverse(validatedConfig))
  )
)

;; 窗口底部标准完成按钮统一回调（Apply / OK / Close / Quit）
procedure(GLTf_submitCB(form)
  prog((config validated saveResult answer loadResult)
    if(GLTv_doneInProgress then
      GLTi_writeLog('WARN "Submit blocked: already in progress")
      return(nil))
    GLTv_doneInProgress = t
    unwindProtect(
      prog(nil
        GLTf_cacheDirFieldBlurCB(nil nil)
        GLTf_logFileFieldBlurCB(nil nil)
        GLTf_cmdSavePathFieldBlurCB(nil nil)
        ; 字段规范化统一在 Submit 执行，避免 HI change/blur 联动

        config = GLTf_collectConfigData()
        validated = GLTf_validateConfigData(config)
        unless(car(validated)
          GLTi_writeLog('WARN "Submit aborted: validation failed")
          return(nil))

        config = cadr(validated)
        GLTv_config = config

        loadResult = GLTi_loadScripts(GLTi_assocGet('skillScripts config) nil
          GLTi_assocGet('loadedPaths GLTv_registry))
        when(car(loadResult)
          GLTv_registry = GLTi_assocSet('loadedPaths caddr(loadResult) GLTv_registry)
        )

        saveResult = GLTi_saveConfig(GLTi_assocGet('configFilePath GLTv_bootstrap) GLTv_config)
        unless(car(saveResult)
          GLTi_writeLog('ERROR sprintf(nil "Save failed: %s" cadr(saveResult)))
          answer = GLTf_askYesNoDialog("Save Failed" "Write failed. Retry?")
          unless(answer
            GLTi_writeLog('INFO "Save retry declined")
            return(nil))
          saveResult = GLTi_saveConfig(GLTi_assocGet('configFilePath GLTv_bootstrap) GLTv_config)
          unless(car(saveResult)
            GLTi_writeLog('ERROR sprintf(nil "Save failed on retry: %s, changes lost" cadr(saveResult)))
            return(nil))
        )

        GLTf_pathHintRefresh('tabPage_Basic_Config 'cacheDirField 'cacheDirHintLabel
          GLTf_fieldRead('tabPage_Basic_Config 'cacheDirField)
          GLTi_assocGet('cacheDir config) "Invalid path format")
        GLTf_pathHintRefresh('tabPage_Basic_Config 'logFileField 'logFileHintLabel
          GLTf_fieldRead('tabPage_Basic_Config 'logFileField)
          GLTi_assocGet('logFilePath GLTi_assocGet('logConfig config)) "Invalid path format")
        GLTf_pathHintRefresh('tabPage_CMD_Management 'cmdSavePathField 'cmdSavePathHintLabel
          GLTf_fieldRead('tabPage_CMD_Management 'cmdSavePathField)
          GLTi_assocGet('cmdSavePath config) "Invalid dir path format")

        GLTf_refreshCmdItems()
        GLTf_rebuildMenu()
        GLTi_writeLog('INFO "Submit completed")
        return(t)
      )
      GLTv_doneInProgress = nil
    )
  )
)

;; Cancel 按钮回调
procedure(GLTf_cancelCB(form)
  GLTi_writeLog('DEBUG "Config form cancelled")
  GLTv_windowForm = nil
  GLTv_doneInProgress = nil
  t
)

;; Defaults 按钮回调
procedure(GLTf_defaultsCB(form)
  let((defaults logDefaults)
    GLTi_writeLog('DEBUG "Defaults reset")
    defaults = GLTi_assocGet('defaults GLTv_bootstrap)
    logDefaults = GLTi_assocGet('logConfig defaults)

    GLTf_fieldSet('tabPage_Basic_Config 'cacheDirField GLTi_assocGet('cacheDir defaults))
    GLTf_fieldSet('tabPage_Basic_Config 'logFileField GLTi_assocGet('logFilePath logDefaults))
    GLTf_fieldSet('tabPage_Basic_Config 'logToFileCheck GLTi_assocGet('logToFile logDefaults))
    GLTf_fieldSet('tabPage_Basic_Config 'logToCIWCheck GLTi_assocGet('logToCIW logDefaults))
    GLTf_fieldSet('tabPage_Basic_Config 'maxLogLinesField GLTi_assocGet('maxLogLines logDefaults))
    GLTf_fieldSet('tabPage_CMD_Management 'cmdSavePathField GLTi_assocGet('cmdSavePath defaults))

    GLTf_fieldSet('tabPage_Skill_Management 'sourceDirInputField "")
    GLTf_fieldSet('tabPage_Skill_Management 'scriptPathField "")
    GLTf_fieldSet('tabPage_CMD_Management 'cmdNameField "")
    GLTf_fieldSet('tabPage_CMD_Management 'cmdReminderCheck nil)
    GLTf_fieldSet('tabPage_CMD_Management 'cmdCommandField "")

    GLTf_pathHintRefresh('tabPage_Basic_Config 'cacheDirField 'cacheDirHintLabel
      GLTf_fieldRead('tabPage_Basic_Config 'cacheDirField)
      GLTi_assocGet('cacheDir GLTv_config) "Invalid path format")
    GLTf_pathHintRefresh('tabPage_Basic_Config 'logFileField 'logFileHintLabel
      GLTf_fieldRead('tabPage_Basic_Config 'logFileField)
      GLTi_assocGet('logFilePath GLTi_assocGet('logConfig GLTv_config)) "Invalid path format")
    GLTf_pathHintRefresh('tabPage_CMD_Management 'cmdSavePathField 'cmdSavePathHintLabel
      GLTf_fieldRead('tabPage_CMD_Management 'cmdSavePathField)
      GLTi_assocGet('cmdSavePath GLTv_config) "Invalid dir path format")
    t
  )
)

;; ========== frontend/f_bootstrap.il ==========
;; f_bootstrap.il — 系统启动入口模块
;;
;; 职责：接收启动参数、准备默认值、启动时加载配置、启动时加载脚本、初始化菜单
;; 依赖：b_persistence.il（GLTi_loadConfig）
;;       b_script.il（GLTi_loadScripts）
;;       f_menu.il（GLTf_initSystemItems, GLTf_refreshCmdItems, GLTf_rebuildMenu）
;; 持有变量：GLTv_bootstrap

;; 输入：configFilePath — 配置文件绝对路径，loaderFilePath — 可选，不传则取 GLTv_bootstrap 预埋值
;; 输出：t / nil
;; 功能：系统初始化主流程：
;;   0. reload 检测（bootstrap 已有 configFilePath → 仅刷新菜单）
;;   1. 补齐 bootstrap 结构
;;   2. 加载配置（失败用默认值）
;;   3. 初始化菜单注册表（先于脚本加载，保证内置项就位）
;;   4. 加载已启用脚本（插件追加到已有注册表）
;;   5. 重建菜单对象并插入 CIW（异步，等 CIW 就绪）
;; 此为外部调用的唯一初始化入口
procedure(GLT_init(configFilePath @optional loaderFilePath)
  prog((loadResult)
    ; 0. 检查是否已初始化——bootstrap 中已有 configFilePath 则仅刷新菜单
    when(GLTv_bootstrap && GLTi_assocGet('configFilePath GLTv_bootstrap)
      GLTf_initSystemItems()
      GLTf_refreshCmdItems()
      GLTf_rebuildMenu()
      GLTi_writeLog('INFO "GL_Tools re-initialized (menu refreshed)")
      return(t)
    )
    ; loaderFilePath 默认取预埋值
    unless(loaderFilePath
      loaderFilePath = GLTi_assocGet('loaderFilePath GLTv_bootstrap)
      GLTi_writeLog('DEBUG sprintf(nil "loaderFilePath defaulted from bootstrap: %L" loaderFilePath))
    )
    ; 1. 构建 bootstrap 结构
    GLTv_bootstrap = list(
      list('configFilePath configFilePath)
      list('loaderFilePath loaderFilePath)
      list('defaults GLTi_defaultConfig())
    )
    ; 2. 从磁盘加载配置（失败用默认值）
    loadResult = GLTi_loadConfig(configFilePath)
    if(car(loadResult) then
      if(caddr(loadResult) then
        GLTv_config = caddr(loadResult)
        GLTi_writeLog('DEBUG sprintf(nil "Config loaded: %s" configFilePath))
      else
        GLTv_config = GLTi_assocGet('defaults GLTv_bootstrap)
        GLTi_writeLog('INFO "Config empty, using defaults")
      )
    else
      GLTv_config = GLTi_assocGet('defaults GLTv_bootstrap)
      GLTi_writeLog('WARN sprintf(nil "Config load failed: %s, using defaults" cadr(loadResult)))
    )
    ; 3. 初始化 system + cmd 栏（先于脚本加载，保证内置项就位后插件再追加）
    GLTf_initSystemItems()
    GLTf_refreshCmdItems()
    ; 4. 加载所有已启用脚本（插件 GLT_addMenuItem 追加到已有注册表）
    let((loadResult2)
      loadResult2 = GLTi_loadScripts(GLTi_assocGet('skillScripts GLTv_config) nil
        GLTi_assocGet('loadedPaths GLTv_registry))
      when(car(loadResult2)
        GLTv_registry = GLTi_assocSet('loadedPaths caddr(loadResult2) GLTv_registry)
        GLTi_writeLog('INFO sprintf(nil "Scripts loaded: %d" length(GLTi_assocGet('skillScripts GLTv_config))))
      )
    )
    ; 5. 重建菜单对象并插入 CIW
    hiEnqueueCmd("GLTf_rebuildMenu()")
    GLTi_writeLog('DEBUG "Menu rebuild enqueued")
    ; 6. 初始化完成
    GLTi_writeLog('INFO "GL_Tools initialized")
    return(t)
  )
)


;; ===================================================================
;; 预埋 loaderFilePath 到 bootstrap，configFilePath 由 GLT_init 补入
;; ===================================================================
GLTv_bootstrap = list(
  list('loaderFilePath simplifyFilename(get_filename(piport)))
)
