;; ========== frontend/f_globals.il ==========
;; ===================================================================
;; f_globals.il — 前端全局变量声明
;;
;; 职责：声明并初始化全部 GLTv_* 全局变量（8 个）
;; 依赖：无
;; 说明：本文件仅做变量声明与初始值设定，具体赋值由各前端模块完成
;; ===================================================================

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
;; ===================================================================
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
;; ===================================================================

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
;; ===================================================================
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
;;   GLTi_pathBasename(path)              — 提取文件名
;;   GLTi_pathStripExt(path)              — 去 .il/.ils 后缀
;; ===================================================================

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
  if(GLTi_strStartsWith(path "./") then
    GLTi_pathJoin(
      pcreReplace(pcreCompile("[^/]+$") GLTi_assocGet('configFilePath GLTv_bootstrap) "" 0)
      substring(path 3))
  else
    path
  )
)

;; ========== utils/u_list_assoc.il ==========
;; ===================================================================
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
;; ===================================================================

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

;; ========== utils/u_validation.il ==========
;; ===================================================================
;; u_validation.il — 配置校验小接口
;;
;; 职责：配置类字段的基础校验与回退支持
;; 依赖：u_string.il（GLTi_strTrim）
;; 对外函数：
;;   GLTi_valConfigField(fieldName, value, savedValue) — 校验并返回合法值
;; ===================================================================

;; 输入：fieldName — 字段名（符号），value — 当前输入值，savedValue — 已保存的合法值
;; 输出：合法值（当前值有效则返回当前值，否则返回已保存值）
;; 功能：配置类字段校验。当前值非法时回退到已保存值，不阻塞流程。
;;       路径类字段（cacheDir, logFilePath, cmdSavePath）校验格式合法 + 非空
;;       maxLogLines 校验为非负整数字符串
procedure(GLTi_valConfigField(fieldName value savedValue)
  cond(
    ((fieldName == 'cacheDir || fieldName == 'logFilePath || fieldName == 'cmdSavePath)
      let((str)
        str = if(stringp(value) then GLTi_strTrim(value) else "")
        if(GLTi_strEqual(str "") then
          savedValue
        else
          if(GLTi_strStartsWith(str "/") || GLTi_strStartsWith(str "./") then
            str
          else
            savedValue
          )
        )
      )
    )
    ((fieldName == 'maxLogLines)
      let((orig checkStr s)
        s = if(stringp(value) then GLTi_strTrim(value) else value)
        orig = s
        checkStr = if(fixp(s) then sprintf(nil "%d" s)
                else if(stringp(s) then s
                else ""))
        if(pcreMatchp("^(0|[1-9][0-9]*)$" checkStr) then
          orig
        else
          savedValue
        )
      )
    )
    (t if(stringp(value) then GLTi_strTrim(value) else ""))
  )
)

;; ========== utils/u_cmd_support.il ==========
;; ===================================================================
;; u_cmd_support.il — CMD 业务支持小接口
;;
;; 职责：CMD Add 流程中可复用的无状态支撑函数
;; 依赖：u_string.il, u_path.il, u_list_assoc.il
;; 对外函数：
;;   GLTi_buildAutoName(path)                              — 从路径自动生成名称
;;   GLTi_detectCmdConflict(existingPresets, name, path)   — 冲突检测
;;   GLTi_buildCmdPreset(name, path, type, reminderEnabled, lastModifiedTime)
;;                                                         — 构造 CMD preset
;; ===================================================================

;; 输入：path — 文件路径
;; 输出：自动生成的合法 CMD 名称
;; 功能：提取文件名 → 去 .il/.ils 后缀 → 非法字符替换为 _ → 全非法回退 "untitled"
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
    if(GLTi_strEqual(result "") || !hasValidChar then
      "untitled"
    else
      result
    )
  )
)

;; 输入：existingPresets — 现有 CMD preset 列表，name — 候选名称，path — 候选路径
;; 输出：冲突类型符号 'nameConflict / 'pathConflict / 'bothConflict，无冲突返回 nil
;; 功能：检测新 CMD 的 name 和 path 是否与已有 preset 冲突
procedure(GLTi_detectCmdConflict(existingPresets name path)
  let((hasNameConflict hasPathConflict)
    hasNameConflict = nil
    hasPathConflict = nil
    foreach(preset existingPresets
      ; preset 格式: (name path type menuEnabled reminderEnabled executionCount lastModifiedTime)
      let((existingName existingPath)
        existingName = nth(0 preset)
        existingPath = nth(1 preset)
        when(GLTi_strEqual(name existingName)
          hasNameConflict = t
        )
        when(GLTi_strEqual(path existingPath)
          hasPathConflict = t
        )
      )
    )
    cond(
      (hasNameConflict && hasPathConflict 'bothConflict)
      (hasNameConflict 'nameConflict)
      (hasPathConflict 'pathConflict)
      (t nil)
    )
  )
)

;; 输入：name — CMD 名称，path — CMD 路径，type — 'cmd 或 'file，
;;       reminderEnabled — 提醒开关 t/nil，lastModifiedTime — 文件修改时间字符串
;; 输出：七元 CMD preset 列表
;;       格式：(name path type menuEnabled reminderEnabled executionCount lastModifiedTime)
;; 功能：构造统一结构的 CMD preset 条目
procedure(GLTi_buildCmdPreset(name path type reminderEnabled lastModifiedTime)
  list(name path type t reminderEnabled 0 lastModifiedTime)
)

;; ========== utils/u_persistence_codec.il ==========
;; ===================================================================
;; u_persistence_codec.il — 持久化编解码小接口
;;
;; 职责：skillScripts 磁盘三元与内存四元之间的格式转换
;; 依赖：无
;; 对外函数：
;;   GLTi_decodeSkillScriptDiskEntry(diskEntry) — 三元 → 四元
;;   GLTi_encodeSkillScriptDiskEntry(memoryEntry) — 四元 → 三元
;; ===================================================================

;; 输入：diskEntry — 磁盘三元列表 (enabled name path)
;; 输出：内存四元列表 (enabled name status path)，status 固定为 "unloaded"
;; 功能：从磁盘加载脚本条目时，补齐 status 字段
procedure(GLTi_decodeSkillScriptDiskEntry(diskEntry)
  let((enabled name path)
    enabled = nth(0 diskEntry)
    name = nth(1 diskEntry)
    path = nth(2 diskEntry)
    list(enabled name "unloaded" path)
  )
)

;; 输入：memoryEntry — 内存四元列表 (enabled name status path)
;; 输出：磁盘三元列表 (enabled name path)，status 字段被剥离
;; 功能：写盘时从脚本条目中移除 status 字段
procedure(GLTi_encodeSkillScriptDiskEntry(memoryEntry)
  let((enabled name path)
    enabled = nth(0 memoryEntry)
    name = nth(1 memoryEntry)
    path = nth(3 memoryEntry)
    list(enabled name path)
  )
)

;; ========== backend/b_file_io.il ==========
;; ===================================================================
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
;; ===================================================================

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
    dirPath = pcreReplace(pcreCompile("/[^/]+$") path "" 0)
    when(!GLTi_strEqual(dirPath "") && !GLTi_strEqual(dirPath path)
      createResult = GLTi_writeCmdFile_createDirs(dirPath)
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

;; 内部函数：递归创建目录树
;; 输入：dirPath — 目录路径
;; 输出：(success info) — 成功 (t "")，失败 (nil "<reason>")
;; 功能：从上到下逐级创建不存在的父目录。已存在视为成功
procedure(GLTi_writeCmdFile_createDirs(dirPath)
  prog((parent ok dirResult createResult)
    dirPath = GLTi_pathToAbsolute(dirPath)
    dirResult = errset(isDir(dirPath) nil)
    if(dirResult then
      dirResult = car(dirResult)
      if(dirResult then return(list(t "")) else nil)
    else
      return(list(nil "isDir signal"))
    )
    parent = pcreReplace(pcreCompile("/[^/]+$") dirPath "" 0)
    when(!GLTi_strEqual(parent "") && !GLTi_strEqual(parent dirPath)
      createResult = GLTi_writeCmdFile_createDirs(parent)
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
;; ===================================================================
;; b_log.il — 日志输出模块
;;
;; 职责：日志格式化、CIW/文件双通道输出、append 写入 + rename 轮转
;; 依赖：u_string.il（GLTi_strEqual）, u_list_assoc.il（GLTi_assocGet）, u_path.il（GLTi_pathToAbsolute）
;; 特许访问：GLTv_config.logConfig（直接读取全局日志配置）
;; 读写全局：GLTv_logLineCount（当前日志文件行数计数器）
;; 对外函数：
;;   GLTi_writeLog(level, msg) — 写日志
;; ===================================================================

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

;; ========== backend/b_persistence.il ==========
;; ===================================================================
;; b_persistence.il — 配置持久化模块
;;
;; 职责：配置加载、配置写盘、磁盘格式与内存格式转换
;; 依赖：u_string.il（GLTi_strEqual）
;;       u_list_assoc.il（GLTi_assocGet）
;;       u_persistence_codec.il（GLTi_decodeSkillScriptDiskEntry, GLTi_encodeSkillScriptDiskEntry）
;;       b_file_io.il（GLTi_fileExists）
;; 对外函数：
;;   GLTi_loadConfig(configFilePath)        — 从磁盘加载配置
;;   GLTi_saveConfig(configFilePath, config) — 将配置写回磁盘
;; ===================================================================

;; 输入：configFilePath — 配置文件路径
;; 输出：(success info config) — 成功 (t "" config)（文件不存在时 config=nil 视为成功），
;;       失败 (nil "<reason>" nil)
;; 功能：用 read 逐 S 表达式解析配置，通用读取所有顶层 (key value) 字段。
;;       skillScripts 磁盘三元 → 内存四元自动补齐 status="unloaded"
procedure(GLTi_loadConfig(configFilePath)
  prog((existsResult syntaxCheck port readResult)
    ; 文件不存在视为成功（通过已封装的 GLTi_fileExists）
    existsResult = GLTi_fileExists(configFilePath)
    if(car(existsResult) then
      if(caddr(existsResult) then nil
        else return(list(t "" nil)))
    else
      return(list(nil cadr(existsResult) nil))
    )
    syntaxCheck = GLTi_loadConfig_precheckSyntax(configFilePath)
    if(car(syntaxCheck) then nil
      else return(list(nil cadr(syntaxCheck) nil))
    )
    port = nil
    readResult = errset(
      unwindProtect(
        prog((config key val decodedList entry expr)
          port = infile(configFilePath)
          if(port then nil else return(list(nil "cannot open config file" nil)))
          config = nil
          while(t
            expr = read(port)
            if(expr then nil
              else return(list(t "" reverse(config))))
            when(listp(expr) && length(expr) >= 2
              key = car(expr)
              val = cadr(expr)
              cond(
                ; skillScripts：磁盘三元 → 内存四元
                ((key == 'skillScripts)
                  decodedList = nil
                  foreach(entry val
                    when(listp(entry) && length(entry) >= 3
                      decodedList = cons(GLTi_decodeSkillScriptDiskEntry(entry) decodedList))
                  )
                  config = cons(list('skillScripts reverse(decodedList)) config)
                )
                ; 其余字段：原样存储
                (t
                  config = cons(list(key val) config)
                )
              )           ; close cond
            )             ; close when
          )               ; close while
        )
        prog(() when(port close(port)))
      )
      nil)
    if(readResult then
      readResult = car(readResult)
      return(readResult)
    else
      return(list(nil "config read failed" nil))
    )
  )
)

procedure(GLTi_loadConfig_precheckSyntax(configFilePath)
  prog((readResult port)
    port = nil
    readResult = errset(
      unwindProtect(
        prog((line idx len ch parenDepth)
          port = infile(configFilePath)
          unless(port return(list(nil "cannot open config file")))
          parenDepth = 0
          while(gets(line port)
            len = strlen(line)
            for(idx 1 len
              ch = substring(line idx 1)
              when(GLTi_strEqual(ch "(")
                parenDepth = parenDepth + 1)
              when(GLTi_strEqual(ch ")")
                parenDepth = parenDepth - 1
                when(parenDepth < 0
                  return(list(nil "config syntax error"))))
            )
          )
          return(if(parenDepth == 0 then list(t "")
            else list(nil "config syntax error")))
        )
        prog(() when(port close(port)))
      )
      nil)

    if(readResult then
      readResult = car(readResult)
      return(readResult)
    else
      return(list(nil "config syntax check failed")))
  )
)

;; 输入：configFilePath — 配置文件路径，config — 配置对象 list((key value), ...)
;; 输出：(success info) — 成功 (t "")，失败 (nil "<reason>")
;; 功能：确保目录存在 → 按 S 表达式格式写配置（自定义 writer：注释分组 + 键值对齐）。
;;       skillScripts 内存四元 → 磁盘三元自动剥离 status。
;;       值用 print 转义（空格、双引号、多行等自动处理）
procedure(GLTi_saveConfig(configFilePath config)
  prog((port dirPath dirResult writeOk)
    ; 确保父目录存在
    dirPath = pcreReplace(pcreCompile("/[^/]+$") configFilePath "" 0)
    when(!GLTi_strEqual(dirPath configFilePath) && !GLTi_strEqual(dirPath "")
      dirResult = GLTi_saveConfig_ensureDir(dirPath)
      if(car(dirResult) then nil
        else return(list(nil cadr(dirResult)))
      )
    )
    port = nil
    writeOk = errset(
      unwindProtect(
        prog(()
          port = outfile(configFilePath "w")
          if(port then nil else return(nil))
          fprintf(port "; GL_Tools config — auto-generated, do not edit\n\n")
          GLTi_saveConfig_writeSection(port "Paths" config '(cacheDir cmdSavePath))
          GLTi_saveConfig_writeSection(port "Log" config '(logConfig))
          GLTi_saveConfig_writeSection(port "CMD Presets" config '(cmdPresets))
          GLTi_saveConfig_writeSection(port "Skill Sources" config '(skillSourceDirs))
          GLTi_saveConfig_writeSection(port "Skill Scripts" config '(skillScripts))
          return(t)
        )
        prog(() when(port close(port)))
      )
      nil
    )
    if(writeOk then
      writeOk = car(writeOk)
      if(writeOk then return(list(t ""))
        else return(list(nil "cannot create config file")))
    else
      return(list(nil "config write failed")))
  )
)

;; 内部：确保目录存在（递归）
;; 输出：(success info) — 成功 (t "")，失败 (nil "<reason>")
;; 功能：从上到下逐级创建不存在的父目录。已存在视为成功
procedure(GLTi_saveConfig_ensureDir(dirPath)
  prog((parent ok dirResult createResult)
    dirResult = errset(isDir(dirPath) nil)
    if(dirResult then
      dirResult = car(dirResult)
      if(dirResult then return(list(t "")) else nil)
    else
      return(list(nil "isDir signal"))
    )
    parent = pcreReplace(pcreCompile("/[^/]+$") dirPath "" 0)
    when(!GLTi_strEqual(parent dirPath) && !GLTi_strEqual(parent "")
      createResult = GLTi_saveConfig_ensureDir(parent)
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

;; 内部：写出一个配置分组
;; 输入：port, sectionName, config, keys
;; 功能：写出分节注释 → 依次写出对应 key 的 (key value) 对
procedure(GLTi_saveConfig_writeSection(port sectionName config keys)
  let((val)
    fprintf(port ";; ── %s ──\n" sectionName)
    foreach(key keys
      val = GLTi_assocGet(key config)
      when(val
        cond(
            ; skillScripts：内存四元 → 磁盘三元
            ((key == 'skillScripts)
              let((encodedList script)
                encodedList = nil
                foreach(script val
                  when(listp(script) && length(script) >= 4
                    encodedList = cons(GLTi_encodeSkillScriptDiskEntry(script) encodedList)
                  )
                )
                GLTi_saveConfig_writeKeyValue(port key reverse(encodedList))
              )
            )
            (t
              GLTi_saveConfig_writeKeyValue(port key val)
            )
          )
      )
    )
    fprintf(port "\n")
  )
)

;; 内部：写出单个 (key value) 对，键宽12字符左对齐，值用 print 格式
procedure(GLTi_saveConfig_writeKeyValue(port key val)
  if(stringp(key) then
    fprintf(port "(%s" key)
    fprintf(port " %L)\n" val)
  else
    fprintf(port "(%-12s" sprintf(nil "%s" key))
    fprintf(port " %L)\n" val)
  )
)

;; ========== backend/b_cmd.il ==========
;; ===================================================================
;; b_cmd.il — CMD 业务规则与执行模块
;;
;; 职责：三种 Add 规则处理、CMD 文件生成、冲突判定、remaining 分类、执行
;; 依赖：u_string.il（GLTi_strEqual），u_path.il（GLTi_pathToAbsolute）
;;       u_path.il（GLTi_pathBasename）
;;       u_list_assoc.il（GLTi_assocGet）
;;       u_cmd_support.il（GLTi_buildAutoName, GLTi_detectCmdConflict, GLTi_buildCmdPreset）
;;       b_file_io.il（GLTi_fileExists, GLTi_getFileModifiedTime, GLTi_writeCmdFile）
;; 对外函数：
;;   GLTi_addSingleFileCmd(existingPresets, cmdInput, opts)  — 单行文件 Add
;;   GLTi_addMultiFileCmd(existingPresets, cmdInput, opts)   — 多行文件 Add
;;   GLTi_addCommandCmd(cmdSavePath, existingPresets, cmdInput, opts) — 命令 Add
;;   GLTi_executeFile(content)                               — 逐文件执行
;;   GLTi_executeExpr(content)                               — 表达式执行
;; ===================================================================

;; 输入：existingPresets — 现有 preset 列表，cmdInput — (name content reminderEnabled)，
;;       opts — (validateFileExistence action)
;; 输出：(success info presets)
;; 功能：单行文件模式 Add — 文件存在校验、自动命名、冲突检测、构造 preset、合并返回
procedure(GLTi_addSingleFileCmd(existingPresets cmdInput opts)
  prog((name content reminderEnabled validateFileExistence action
        filePath autoName conflictKind mtime preset
        existsResult popupType msg hint menuEnabled mtimeResult newLine)
    name = GLTi_assocGet('name cmdInput)
    content = GLTi_assocGet('content cmdInput)
    reminderEnabled = GLTi_assocGet('reminderEnabled cmdInput)
    validateFileExistence = GLTi_assocGet('validateFileExistence opts)
    action = GLTi_assocGet('action opts)

    filePath = GLTi_strTrim(content)

    ; 1. 文件存在校验
    when(validateFileExistence
      existsResult = GLTi_fileExists(filePath)
      unless(car(existsResult) && caddr(existsResult)
        return(list(nil
          GLTi_addSingleFileCmd_buildInfo(opts
            "File does not exist" "File does not exist. Continue adding?" 'yes)
          nil))
      )
    )

    ; 2. 名称处理
    if(GLTi_strEqual(name "") then
      autoName = GLTi_buildAutoName(filePath)
    else
      autoName = name
    )

    ; 3. 冲突检测与分流
    conflictKind = GLTi_detectCmdConflict(existingPresets autoName filePath)

    ; bothConflict 不论 action 如何直接拒绝
    if(conflictKind == 'bothConflict then
      return(list(nil GLTi_addSingleFileCmd_buildInfo(opts
        sprintf(nil "CMD %s already exists" autoName) "" nil) nil))
    else nil)

    ; rename 前置：算新名
    if(conflictKind == 'pathConflict && action == 'rename then
      autoName = GLTi_addSingleFileCmd_generateUniqueName(existingPresets autoName filePath)
    else nil)

    ; 冲突无 action → 弹窗
    if(conflictKind && !action then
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
      return(list(nil GLTi_addSingleFileCmd_buildInfo(opts hint msg popupType) nil))
    else nil)

    ; 4. 公共: 取 menuEnabled + 获取 mtime + 构造 newLine
    menuEnabled = t
      when(conflictKind
        foreach(p existingPresets
          when(
            (conflictKind == 'nameConflict && GLTi_strEqual(nth(0 p) autoName)) ||
            (conflictKind == 'pathConflict && GLTi_strEqual(nth(1 p) filePath))
            menuEnabled = nth(3 p)
          )
        )
      )
      mtimeResult = GLTi_getFileModifiedTime(filePath)
      mtime = if(car(mtimeResult) then caddr(mtimeResult) else "")
      newLine = list(autoName filePath 'file menuEnabled reminderEnabled 0 mtime)

      ; 5. 出口
      cond(
        ((!conflictKind)
          return(list(t
            GLTi_addSingleFileCmd_buildInfo(opts
              if(GLTi_strEqual(name "") then
                sprintf(nil "CMD added successfully, auto-named as %s" autoName)
              else
                sprintf(nil "CMD %s added successfully" autoName)
              ) "" nil)
            append1(existingPresets newLine)))
        )
        ((conflictKind == 'nameConflict && action == 'overwrite)
          existingPresets = GLTi_presetReplace(existingPresets 0 autoName newLine)
          return(list(t
            GLTi_addSingleFileCmd_buildInfo(opts
              sprintf(nil "CMD %s updated successfully" autoName) "" nil)
            existingPresets))
        )
        ((conflictKind == 'pathConflict && action == 'rename)
          existingPresets = GLTi_presetReplace(existingPresets 1 filePath newLine)
          return(list(t
            GLTi_addSingleFileCmd_buildInfo(opts
              sprintf(nil "CMD renamed to %s successfully" autoName) "" nil)
            existingPresets))
        )
      )
  )
)

;; 内部：构造 info 结构
;; 返回：(mode (opts ...) hint popupMessage popupType)
procedure(GLTi_addSingleFileCmd_buildInfo(opts hint popupMessage popupType)
  list(list('mode list('opts opts))
       list('hint hint)
       list('popupMessage popupMessage)
       list('popupType popupType))
)

;; 内部：按名称移除 preset
procedure(GLTi_addSingleFileCmd_removeByName(presets name)
  let((result)
    result = nil
    foreach(p presets
      unless(GLTi_strEqual(nth(0 p) name)
        result = cons(p result)
      )
    )
    reverse(result)
  )
)

;; 内部：按字段匹配替换 preset 条目，保持列表顺序
;; matchIdx: 0=name, 1=path
procedure(GLTi_presetReplace(presets matchIdx matchVal newEntry)
  let((result)
    result = nil
    foreach(p presets
      result = cons(if(GLTi_strEqual(nth(matchIdx p) matchVal) then newEntry else p) result)
    )
    reverse(result)
  )
)

;; 内部：生成不重复的名称（末尾追加 _N）
procedure(GLTi_addSingleFileCmd_generateUniqueName(presets baseName path)
  let((candidate counter hasNameConflict)
    candidate = baseName
    counter = 1
    hasNameConflict = t
    while(hasNameConflict
      hasNameConflict = nil
      foreach(p presets
        when(GLTi_strEqual(nth(0 p) candidate)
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

;; 输入：existingPresets — 现有 preset 列表，cmdInput — (name content reminderEnabled)，
;;       opts — (validateFileExistence action)
;; 输出：(success info presets)
;; 功能：多行文件模式 Add — 逐行处理、remaining 分类、部分成功落定。
;;       至少一条成功即 success=t，全部失败 success=nil
;; 内部处理流程（逐条）：
;;   1. 文件存在校验 → 不存在则记入 remaining.fileNotFound
;;   2. 名称处理 → 从路径自动提取
;;   3. 冲突检测 → 名称冲突记入 nameConflict，路径冲突记入 pathConflict
;;   4. 获取修改时间 → 失败使用 ""
;;   5. 构造 preset → 合并到 working presets
procedure(GLTi_addMultiFileCmd(existingPresets cmdInput opts)
  prog((reminderEnabled validateFileExistence action
        lines workingPresets fileNotFound nameConflict pathConflict
        succeededCount i len filePath existsResult
        autoName conflictKind mtime preset)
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
      ; 确定本条是否可以处理
      let((canProcess fileMissing)
        canProcess = t
        fileMissing = nil
        ; 1. 文件存在校验
        if(validateFileExistence then
          existsResult = GLTi_fileExists(filePath)
          unless(car(existsResult) && caddr(existsResult)
            canProcess = nil
            fileMissing = t
          )
        else nil)
        if(canProcess then
          ; 2. 名称处理：从文件路径自动提取
          autoName = GLTi_buildAutoName(filePath)
          ; 3. 冲突检测
          conflictKind = GLTi_detectCmdConflict(workingPresets autoName filePath)
          if(conflictKind then
            ; 冲突 → 分类记录
            cond(
              ((conflictKind == 'nameConflict)
                nameConflict = cons(filePath nameConflict))
              ((conflictKind == 'pathConflict || conflictKind == 'bothConflict)
                pathConflict = cons(filePath pathConflict))
            )
          else
            ; 4. 获取修改时间
            mtime = ""
            let((mtimeResult)
              mtimeResult = GLTi_getFileModifiedTime(filePath)
              when(car(mtimeResult)
                mtime = caddr(mtimeResult)
              )
            )
            ; 5. 构造 preset 并合并
            preset = GLTi_buildCmdPreset(autoName filePath 'file reminderEnabled mtime)
            workingPresets = append1(workingPresets preset)
            succeededCount = succeededCount + 1
          )
        else
          ; 文件缺失
          if(fileMissing then
            fileNotFound = cons(filePath fileNotFound)
          else nil)
        )
      )
    )
    ; 翻转列表
    fileNotFound = reverse(fileNotFound)
    nameConflict = reverse(nameConflict)
    pathConflict = reverse(pathConflict)
    ; 构造返回值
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

;; 输入：cmdSavePath — 保存目录，existingPresets — 现有 preset 列表，
;;       cmdInput — (name content reminderEnabled)，opts — (validateFileExistence action)
;; 输出：(success info presets)
;; 功能：命令模式 Add — 名称冲突检测、写物理文件、获取修改时间、构造 preset、合并返回
procedure(GLTi_addCommandCmd(cmdSavePath existingPresets cmdInput opts)
  prog((name content reminderEnabled action conflictKind
        filePath writeResult mtime preset
        menuEnabled mtimeResult newLine)
    name = GLTi_assocGet('name cmdInput)
    content = GLTi_assocGet('content cmdInput)
    reminderEnabled = GLTi_assocGet('reminderEnabled cmdInput)
    action = GLTi_assocGet('action opts)
    ; 1. 冲突检测（仅名称）
    cmdSavePath = GLTi_pathToAbsolute(cmdSavePath)
    filePath = sprintf(nil "%s%s.il" cmdSavePath name)
    conflictKind = GLTi_detectCmdConflict(existingPresets name filePath)
    if(conflictKind && !action then
      return(list(nil
        GLTi_addSingleFileCmd_buildInfo(opts
          "Name already exists" "Name already exists. Overwrite existing CMD?" 'overwrite)
        nil))
    else nil)

    ; 2. 写物理文件（新增和覆盖都执行）
    writeResult = GLTi_writeCmdFile(filePath content)
    unless(car(writeResult)
      return(list(nil
        GLTi_addSingleFileCmd_buildInfo(opts
          cadr(writeResult) sprintf(nil "Write failed: %s. Retry?" cadr(writeResult)) 'yes)
        nil))
    )

    ; 3. 公共: 取 menuEnabled + 获取 mtime + 构造 newLine
    menuEnabled = t
      when(conflictKind
        foreach(p existingPresets
          when(GLTi_strEqual(nth(0 p) name) menuEnabled = nth(3 p))
        )
      )
      mtimeResult = GLTi_getFileModifiedTime(filePath)
      mtime = if(car(mtimeResult) then caddr(mtimeResult) else "")
      newLine = list(name filePath 'cmd menuEnabled reminderEnabled 0 mtime)

      ; 4. 出口
      cond(
        ((!conflictKind)
          return(list(t
            GLTi_addSingleFileCmd_buildInfo(opts
              sprintf(nil "CMD %s added successfully" name) "" nil)
            append1(existingPresets newLine)))
        )
        (((conflictKind == 'nameConflict || conflictKind == 'bothConflict) && action == 'overwrite)
          existingPresets = GLTi_presetReplace(existingPresets 0 name newLine)
          return(list(t
            GLTi_addSingleFileCmd_buildInfo(opts
              sprintf(nil "CMD %s updated successfully" name) "" nil)
            existingPresets))
        )
      )
  )
)

;; 输入：content — 文件路径列表文本（每行一个路径）
;; 输出：(success info result)
;;       success = t（至少一条成功） / nil（全部失败）
;;       info = hint 字符串供前端展示
;;       result = ((path t/nil reason) ...) — t 时 reason=t, nil 时 reason=errset 错误详情
;; 功能：逐行 load 文件路径，每行结果记入 result 并继续后续行
;; 注意：使用 load + errset 检测失败
procedure(GLTi_executeFile(content)
  let((lines i len filePath loadResult errInfo successCount failCount results)
    lines = GLTi_strSplitLines(content)
    successCount = 0
    failCount = 0
    results = nil
    len = length(lines)
    for(i 0 len - 1
      filePath = nth(i lines)
      filePath = GLTi_pathToAbsolute(filePath)
      loadResult = errset(load(filePath) nil)
      errInfo = errset.errset  ; 紧挨 errset 立即捕获，防止后续操作污染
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

;; 输入：content — SKILL 表达式文本
;; 输出：(success info result) — 成功 (t "<hint>" <result>)，失败 (nil "<hint>" <error>)
;; 功能：整体 evalstring 执行
procedure(GLTi_executeExpr(content)
  let((result)
    result = errset(evalstring(content) nil)
    if(result then
      result = car(result)
      list(t "Execution completed, check CIW for result" result)
    else
      list(nil "Execution failed, check CIW for details" car(nth(4 errset.errset)))
    )
  )
)

;; 内部：构造多行模式的 info 结构
;; 四段式 hint：<m> succeeded[, <k1> file not found][, <k2> name occupied][, <k3> already exist]
procedure(GLTi_addMultiFileCmd_buildInfo(succeededCount fileNotFound nameConflict pathConflict)
  let((hint popupMessage popupType k1 k2 k3)
    k1 = length(fileNotFound)
    k2 = length(nameConflict)
    k3 = length(pathConflict)
    ; 四段式 hint，零值段省略
    hint = sprintf(nil "%d succeeded" succeededCount)
    when(k1 > 0
      hint = strcat(hint sprintf(nil ", %d file not found" k1)))
    when(k2 > 0
      hint = strcat(hint sprintf(nil ", %d name occupied" k2)))
    when(k3 > 0
      hint = strcat(hint sprintf(nil ", %d already exist" k3)))
    ; popupType 判定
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
    ; 构造 remaining 子列表
    list(list('mode list('opts list(list('validateFileExistence t) list('action nil))))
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
;; ===================================================================
;; f_widget_wrappers.il — Frontend widget wrapper module
;;
;; Responsibility: centralize all widget Read / Fill / SetEnabled wrappers,
;; as well as file-view / dialog wrappers.
;; Dependency: f_globals.il (GLTv_windowForm), u_path.il (GLTi_pathToAbsolute)
;; Note: this file only contains wrappers, no business logic and no CB.
;; ===================================================================

;; ===== file view / dialog wrappers =====

procedure(GLTf_openFileView(path)
  let((result)
    path = GLTi_pathToAbsolute(path)
    result = errset(view(path) nil)
    if(result then
      result = car(result)
      nil
    else
      nil  ;; TODO: 日志点位 — view 打开文件失败
    )
  )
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
  eq(
    hiDisplayUserDBox(
      ?name 'GLT_OkCancelDialog
      ?dialogType hicQuestionDialog
      ?dialogStyle 'modal
      ?dboxBanner title
      ?dboxText message
      ?buttons list(okText "Cancel")
      ?defaultButton 1
    )
    1
  )
)

;; ===== Page1: Basic Config =====

procedure(GLTf_configFileFieldFill(value)
  GLTv_windowForm->configTab->tabPage_Basic_Config->configFileField->value = value
)

procedure(GLTf_cacheDirFieldRead()
  GLTv_windowForm->configTab->tabPage_Basic_Config->cacheDirField->value
)

procedure(GLTf_cacheDirFieldFill(value)
  GLTv_windowForm->configTab->tabPage_Basic_Config->cacheDirField->value = value
)

procedure(GLTf_cacheDirHintLabelFill(value)
  GLTv_windowForm->configTab->tabPage_Basic_Config->cacheDirHintLabel->value = value
)

procedure(GLTf_logFileFieldRead()
  GLTv_windowForm->configTab->tabPage_Basic_Config->logFileField->value
)

procedure(GLTf_logFileFieldFill(value)
  GLTv_windowForm->configTab->tabPage_Basic_Config->logFileField->value = value
)

procedure(GLTf_logFileHintLabelFill(value)
  GLTv_windowForm->configTab->tabPage_Basic_Config->logFileHintLabel->value = value
)

procedure(GLTf_logToFileCheckRead()
  GLTv_windowForm->configTab->tabPage_Basic_Config->logToFileCheck->value
)

procedure(GLTf_logToFileCheckFill(value)
  GLTv_windowForm->configTab->tabPage_Basic_Config->logToFileCheck->value = value
)

procedure(GLTf_logToCIWCheckRead()
  GLTv_windowForm->configTab->tabPage_Basic_Config->logToCIWCheck->value
)

procedure(GLTf_logToCIWCheckFill(value)
  GLTv_windowForm->configTab->tabPage_Basic_Config->logToCIWCheck->value = value
)

procedure(GLTf_maxLogLinesFieldRead()
  GLTv_windowForm->configTab->tabPage_Basic_Config->maxLogLinesField->value
)

procedure(GLTf_maxLogLinesFieldFill(value)
  GLTv_windowForm->configTab->tabPage_Basic_Config->maxLogLinesField->value = if(stringp(value) then value else sprintf(nil "%d" value))
)

;; ===== Page2: Skill Management =====

procedure(GLTf_sourceDirInputFieldRead()
  GLTv_windowForm->configTab->tabPage_Skill_Management->sourceDirInputField->value
)

procedure(GLTf_sourceDirInputFieldFill(value)
  GLTv_windowForm->configTab->tabPage_Skill_Management->sourceDirInputField->value = value
)

procedure(GLTf_removeSourceButtonSetEnabled(flag)
  GLTv_windowForm->configTab->tabPage_Skill_Management->removeSourceButton->enabled = flag
)

procedure(GLTf_sourceDirsReportFieldFill(data)
  GLTv_windowForm->configTab->tabPage_Skill_Management->sourceDirsReportField->choices = data
  GLTv_windowForm->configTab->tabPage_Skill_Management->sourceDirsReportField->value = nil
)

procedure(GLTf_sourceDirsReportFieldReadSelectedItems()
  hiReportGetSelectedItems(GLTv_windowForm->configTab->tabPage_Skill_Management->sourceDirsReportField)
)

procedure(GLTf_sourceDirsReportFieldGetChoices()
  GLTv_windowForm->configTab->tabPage_Skill_Management->sourceDirsReportField->choices
)

procedure(GLTf_skillStatusLabelFill(value)
  GLTv_windowForm->configTab->tabPage_Skill_Management->skillStatusLabel->value = value
)

procedure(GLTf_scriptPathFieldRead()
  GLTv_windowForm->configTab->tabPage_Skill_Management->scriptPathField->value
)

procedure(GLTf_scriptPathFieldFill(value)
  GLTv_windowForm->configTab->tabPage_Skill_Management->scriptPathField->value = value
)

procedure(GLTf_removeScriptButtonSetEnabled(flag)
  GLTv_windowForm->configTab->tabPage_Skill_Management->removeScriptButton->enabled = flag
)

procedure(GLTf_skillReportFieldFill(data)
  GLTv_windowForm->configTab->tabPage_Skill_Management->skillReportField->choices = data
  GLTv_windowForm->configTab->tabPage_Skill_Management->skillReportField->value = nil
)

procedure(GLTf_skillReportFieldReadSelectedItems()
  hiReportGetSelectedItems(GLTv_windowForm->configTab->tabPage_Skill_Management->skillReportField)
)

procedure(GLTf_skillReportFieldGetChoices()
  GLTv_windowForm->configTab->tabPage_Skill_Management->skillReportField->choices
)

;; ===== Page3: CMD Management =====

procedure(GLTf_cmdSavePathFieldRead()
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdSavePathField->value
)

procedure(GLTf_cmdSavePathFieldFill(value)
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdSavePathField->value = value
)

procedure(GLTf_cmdSavePathHintLabelFill(value)
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdSavePathHintLabel->value = value
)

procedure(GLTf_cmdNameFieldRead()
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdNameField->value
)

procedure(GLTf_cmdNameFieldFill(value)
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdNameField->value = value
)

procedure(GLTf_cmdReminderCheckRead()
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdReminderCheck->value
)

procedure(GLTf_cmdReminderCheckFill(value)
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdReminderCheck->value = value
)

procedure(GLTf_cmdCommandFieldRead()
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdCommandField->value
)

procedure(GLTf_cmdCommandFieldFill(value)
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdCommandField->value = value
)

procedure(GLTf_cmdHintLabelFill(value)
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdHintLabel->value = value
)

procedure(GLTf_cmdRemoveButtonSetEnabled(flag)
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdRemoveButton->enabled = flag
)

procedure(GLTf_cmdPresetsReportFieldFill(data)
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdPresetsReportField->choices = data
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdPresetsReportField->value = nil
)

procedure(GLTf_cmdPresetsReportFieldReadSelectedItems()
  hiReportGetSelectedItems(GLTv_windowForm->configTab->tabPage_CMD_Management->cmdPresetsReportField)
)

procedure(GLTf_cmdPresetsReportFieldGetChoices()
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdPresetsReportField->choices
)

procedure(GLTf_cmdInsertToMenuButtonSetEnabled(flag)
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdInsertToMenuButton->enabled = flag
)

procedure(GLTf_cmdRemoveFromMenuButtonSetEnabled(flag)
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdRemoveFromMenuButton->enabled = flag
)

procedure(GLTf_cmdToggleAllButtonSetEnabled(flag label)
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdToggleAllButton->enabled = flag
  when(label
    GLTv_windowForm->configTab->tabPage_CMD_Management->cmdToggleAllButton->buttonText = label
  )
)

procedure(GLTf_cmdTransferButtonSetEnabled(flag)
  GLTv_windowForm->configTab->tabPage_CMD_Management->cmdTransferButton->enabled = flag
)

;; ========== frontend/f_basic_config.il ==========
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

;; ========== frontend/f_skill_management.il ==========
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

;; ========== frontend/f_cmd_management.il ==========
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

;; ========== frontend/f_menu.il ==========
;; ===================================================================
;; f_menu.il — 菜单注册表与菜单运行时模块
;;
;; 职责：三栏注册表维护（system/cmd/plugins）、菜单重建、cmd_* 运行时行为
;; 依赖：u_string.il（GLTi_strEqual）, u_list_assoc.il（GLTi_assocGet, GLTi_assocSet）
;;       b_file_io.il（GLTi_getFileModifiedTime）, b_cmd.il（GLTi_executeFile）
;; 持有变量：GLTv_registry、GLTv_menu
;; 读取变量：GLTv_config.cmdPresets
;; 对外函数：GLTf_initSystemItems, GLTf_refreshCmdItems, GLTf_rebuildMenu, GLTf_menuBuildNode
;; ===================================================================

;; 内部：构造菜单节点
procedure(GLTf_menuBuildNode(id label type callback enabled children)
  list(
    list('id id)
    list('label label)
    list('type type)
    list('callback callback)
    list('enabled enabled)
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
        GLTf_menuBuildNode("sep_plugins" "" 'separator nil t nil))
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
        GLTf_menuBuildNode("config" "config" 'item 'GLTf_openConfigForm t nil)
        GLTf_menuBuildNode("sep_cmd" "" 'separator nil t nil)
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
        when(nth(3 p)  ; menuEnabled=t
          let((cmdName cmdPath)
            cmdName = nth(0 p)
            cmdPath = nth(1 p)
            cmdItems = append1(cmdItems
              GLTf_menuBuildNode(sprintf(nil "cmd_%s" cmdName) cmdName 'item
                list('GLTf_menuCmdCallback cmdPath) t nil))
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
      when(GLTi_strEqual(nth(1 p) cmdPath)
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
        oldMtime = nth(6 entry)
        unless(GLTi_strEqual(newMtime oldMtime)
          ; 有变化 → 清零计数 + 更新时间
          GLTi_writeLog('DEBUG sprintf(nil "CMD modified, count reset: %s" cmdPath))
          GLTf_menuUpdateCmdEntry(cmdPath nil newMtime)
          entry = GLTf_menuFindCmdEntry(cmdPath)
        )
      )
    )
    ; 2. 提醒检查
    when(nth(4 entry) && nth(5 entry) > 0  ; reminderEnabled && executionCount > 0
      answer = GLTf_askYesNoDialog("Confirm Re-run" sprintf(nil "This command has been executed %d time(s). Continue?" nth(5 entry)))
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
        GLTf_menuUpdateCmdEntry(cmdPath t nth(6 entry))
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
      when(GLTi_strEqual(nth(1 p) cmdPath)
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
      if(GLTi_strEqual(nth(1 p) cmdPath) then
        newPresets = cons(list(
          nth(0 p) nth(1 p) nth(2 p) nth(3 p) nth(4 p)
          if(incrementCount then nth(5 p) + 1 else 0)
          if(newMtime then newMtime else nth(6 p)
        )) newPresets)
      else
        newPresets = cons(p newPresets)
      )
    )
    GLTv_config = GLTi_assocSet('cmdPresets reverse(newPresets) GLTv_config)
  )
)

;; ========== frontend/f_ext_interface.il ==========
;; ===================================================================
;; f_ext_interface.il — GLT_* 第三方扩展接口 + 轻量插件
;;
;; 职责：菜单注册/注销 + 轻量化插件构建（自动生成 HI 表单）
;; 依赖：u_string.il、u_list_assoc.il、f_menu.il、f_widget_wrappers.il
;; 持有变量：GLTv_registry、GLTv_litePluginForms
;;
;; 公共 API：
;;   GLT_addMenuItem(label [?callback] [?type] [?enabled] [?parent] [?id])
;;     => list(t/nil, info, result)
;;   GLT_removeMenuItem(id)
;;     => list(t/nil, info, result)
;;   GLT_litePlugin(label funcName paramSpecs [parent])
;;     => list(t/nil, info, result)
;; ===================================================================

;; ===== 内部原子函数 =====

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
        result = append1(result
          GLTf_menuBuildNode(
            GLTi_assocGet('id node)
            GLTi_assocGet('label node)
            GLTi_assocGet('type node)
            GLTi_assocGet('callback node)
            GLTi_assocGet('enabled node)
            newChildren
          )
        )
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
      subNode = GLTf_menuBuildNode(subId carSeg 'submenu nil t nil)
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
              result = append1(result
                GLTf_menuBuildNode(
                  GLTi_assocGet('id node)
                  GLTi_assocGet('label node)
                  GLTi_assocGet('type node)
                  GLTi_assocGet('callback node)
                  GLTi_assocGet('enabled node)
                  newChildren
                )
              )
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

;; ===== 内部：统一注册节点 =====
;; 向 GLTv_registry.menuItems.plugins 写入节点。type 接受 'item / 'separator / 'litePlugin。
;; children=nil 时为标准节点；非 nil 则作为 children 字段写入（如 litePlugin 的 spec）。
;; 仅更新注册表，不重建菜单；菜单刷新由调用方或系统重建时机统一完成。

procedure(GLTf_registerNode(label type callback enabled parent id children)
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
    newNode = GLTf_menuBuildNode(id label type callback enabled children)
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

;; ===== 公共 API =====

;; GLT_addMenuItem — 第三方菜单注册。item / separator 类型。
;; GLT_litePlugin   — 轻量插件注册。type='litePlugin，children 存 spec。
;; 两者均委托 GLTf_registerNode 完成实际注册。
;; 注册仅更新注册表，不自动重建菜单。

;; ===================================================================
;; litePlugin 内部函数
;; ===================================================================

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
      list('GLTf_litePluginCB id) t parent id
      list(list('funcName funcName) list('paramSpecs paramSpecs))))
  )
)

;; ===================================================================
;; 公共 API
;; ===================================================================

procedure(GLT_addMenuItem(label @key (callback 'GLTf_emptyCallback) (type 'item) (enabled t) (parent "/") (id nil))
  prog(()
    unless(type == 'item || type == 'separator
      return(list(nil sprintf(nil "Invalid type '%L': must be 'item or 'separator" type) nil))
    )
    return(GLTf_registerNode(label type callback enabled parent id nil))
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

;; ===== 调试开关 =====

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
;; ===================================================================
;; f_window_lifecycle.il — 配置窗口生命周期与整窗流程模块
;;
;; 职责：窗口创建、复用、关闭、整窗回填、整窗采集、整窗校验、OK/Apply/Cancel/Defaults、防重入
;; 依赖：u_string.il（GLTi_strEqual）, u_path.il（GLTi_pathIsValid）
;;       u_validation.il（GLTi_valConfigField）
;;       b_persistence.il（GLTi_loadConfig, GLTi_saveConfig）
;;       b_script.il（GLTi_loadScripts）
;;       f_basic_config.il, f_skill_management.il, f_cmd_management.il, f_menu.il
;; 持有变量：GLTv_windowForm, GLTv_doneInProgress
;; ===================================================================

;; 打开配置窗口（若不存在则创建，存在则复用并从磁盘重载）
procedure(GLTf_openConfigForm()
  let((loadResult preserveMask)
    loadResult = GLTi_loadConfig(GLTi_assocGet('configFilePath GLTv_bootstrap))
    preserveMask = list(list('cmdPresets 0 6) list('cmdPresets 0 7))   ; 保留executionCount + mtime
    if(GLTv_windowForm then
      ; 复用已有窗口：从磁盘重载配置（保留内存中的 cmdPresets 计数）
      if(car(loadResult) && caddr(loadResult) then
        GLTv_config = GLTf_configMerge(caddr(loadResult), GLTv_config, preserveMask)
        GLTi_writeLog('DEBUG "Config form reused, config reloaded from disk")
      else
        GLTi_writeLog('WARN "Config form reused, load failed, using cached")
      )
    else
      ; 首次打开：创建窗口
      GLTf_createConfigForm()
      GLTi_writeLog('DEBUG "Config form created")
      if(car(loadResult) then
        if(caddr(loadResult) then
          GLTv_config = GLTf_configMerge(caddr(loadResult), GLTv_config, preserveMask)
          GLTi_writeLog('DEBUG "Config form created, config loaded fresh")
        else
          GLTv_config = GLTi_assocGet('defaults GLTv_bootstrap)
          GLTi_writeLog('INFO "Config form created, using defaults")
        )
      else
        GLTi_writeLog('WARN "Config form created, load failed")
      )
    )
    GLTf_rebuildSkillScriptStatusFromLoadedPaths()
    GLTf_fillConfigForm()
    hiDisplayForm(GLTv_windowForm)
    t
  )
)


;; 以 newConfig 为底，mask 指定的行列从 oldConfig 保留
;; mask: list of (field row col) — row/col 均为 1-based, 0=全部
;;   (field 0 0) → 整字段; (field 0 N) → 所有行第N列; (field N 0) → 第N行; (field N M) → 第N行第M列
;; mask = nil 或 oldConfig = nil 时直接返回 newConfig
procedure(GLTf_configMerge(newConfig oldConfig mask)
  prog((merged field row col newList oldList mergedList i)
    unless(oldConfig return(newConfig))
    merged = newConfig
    foreach(entry mask
      field = nth(0 entry)
      row   = nth(1 entry)
      col   = nth(2 entry)
      newList = GLTi_assocGet(field merged)   ; 读累积结果,非原始new,保证多mask累加
      oldList = GLTi_assocGet(field oldConfig)
      cond(
        ; (field 0 0) 整字段替换
        (eq(row 0) && eq(col 0)
          merged = GLTi_assocSet(field GLTi_assocGet(field oldConfig) merged)
        )
        ; (field 0 col) 所有行第col列
        (eq(row 0) && newList && oldList
          mergedList = nil
          for(i 0 length(newList) - 1
            mergedList = append1(mergedList
              if(i < length(oldList) then
                GLTf_replaceCell(nth(i newList) nth(i oldList) col)
              else nth(i newList))
            )
          )
          merged = GLTi_assocSet(field mergedList merged)
        )
        ; (field row 0) 第row行全部
        (eq(col 0) && newList && oldList
          mergedList = nil
          for(i 0 length(newList) - 1
            mergedList = append1(mergedList
              if(eq(i + 1 row) && i < length(oldList) then nth(i oldList)
              else nth(i newList))
            )
          )
          merged = GLTi_assocSet(field mergedList merged)
        )
        ; (field row col) 第row行第col列
        (newList && oldList
          mergedList = nil
          for(i 0 length(newList) - 1
            mergedList = append1(mergedList
              if(eq(i + 1 row) && i < length(oldList) then
                GLTf_replaceCell(nth(i newList) nth(i oldList) col)
              else nth(i newList))
            )
          )
          merged = GLTi_assocSet(field mergedList merged)
        )
      )
    )
    return(merged)
  )
)

;; 以 newRow 为底，第 col 列取 oldRow 的值（col: 1-based）
procedure(GLTf_replaceCell(newRow oldRow col)
  let((result i)
    result = nil
    i = 0
    foreach(v newRow
      result = append1(result
        if(eq(i + 1 col) then nth(i oldRow) else v))
      i = i + 1
    )
    result
  )
)

;; 注意：各 StringField 的 ?callback（原 BlurCB）已移除。
;; 规避 modify→blur 联动 bug，改为 GLTf_submitCB 内手动触发。
;; 详见 report/已知问题_历史.md。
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
; ====== END OLD createConfigForm ======


;; 将 GLTv_config 中的数据回填到三页全部控件
procedure(GLTf_fillConfigForm()
  ; Page1
  GLTf_configFileFieldFill(GLTi_assocGet('configFilePath GLTv_bootstrap))
  GLTf_cacheDirFieldFill(GLTi_assocGet('cacheDir GLTv_config))
  let((logSub)
    logSub = GLTi_assocGet('logConfig GLTv_config)
    unless(logSub
      GLTi_writeLog('WARN "logConfig key missing during form fill"))
    when(logSub
      GLTf_logFileFieldFill(GLTi_assocGet('logFilePath logSub))
      GLTf_logToFileCheckFill(GLTi_assocGet('logToFile logSub))
      GLTf_logToCIWCheckFill(GLTi_assocGet('logToCIW logSub))
      GLTf_maxLogLinesFieldFill(GLTi_assocGet('maxLogLines logSub))
    )
  )
  ; Page2
  GLTf_sourceDirsReportFieldRefresh()
  GLTf_skillReportFieldRefresh()
  GLTf_skillStatusLabelFill("")
  ; Page3
  GLTf_cmdSavePathFieldFill(GLTi_assocGet('cmdSavePath GLTv_config))
  GLTf_cmdPresetsReportFieldRefresh()
  ; 初始禁用按钮
  GLTf_removeSourceButtonSetEnabled(nil)
  GLTf_removeScriptButtonSetEnabled(nil)
  GLTf_cmdRemoveButtonSetEnabled(nil)
  GLTf_cmdTransferButtonSetEnabled(nil)
  GLTf_cmdInsertToMenuButtonSetEnabled(nil)
  GLTf_cmdRemoveFromMenuButtonSetEnabled(nil)
)

;; 从三页控件采集当前值，组装为 config 对象
procedure(GLTf_collectConfigData()
  let((logSub)
    logSub = GLTi_assocGet('logConfig GLTv_config)
    list(
      list('cacheDir GLTf_cacheDirFieldRead())
      list('cmdSavePath GLTf_cmdSavePathFieldRead())
      list('logConfig list(
        list('GLT_debug GLTi_assocGet('GLT_debug logSub))
        list('logFilePath GLTf_logFileFieldRead())
        list('logToFile GLTf_logToFileCheckRead())
        list('logToCIW GLTf_logToCIWCheckRead())
        list('maxLogLines atoi(GLTf_maxLogLinesFieldRead()))
      ))
      list('skillSourceDirs GLTi_assocGet('skillSourceDirs GLTv_config))
      list('skillScripts GLTi_assocGet('skillScripts GLTv_config))
      list('cmdPresets GLTi_assocGet('cmdPresets GLTv_config))
    )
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
          validatedConfig = cons(list(key GLTi_valConfigField(key val savedVal)) validatedConfig)
        )
        ((key == 'logConfig)
          logSub = val
          validatedConfig = cons(
            list(
              key
              list(
                list('GLT_debug GLTi_assocGet('GLT_debug logSub))
                list('logFilePath
                  GLTi_valConfigField(
                    'logFilePath
                    GLTi_assocGet('logFilePath logSub)
                    GLTi_assocGet('logFilePath GLTi_assocGet('logConfig GLTv_config))
                  )
                )
                list('logToFile GLTi_assocGet('logToFile logSub))
                list('logToCIW GLTi_assocGet('logToCIW logSub))
                list('maxLogLines
                  GLTi_valConfigField(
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
        ; ==== 以上 BlurCB 手动触发 ====
        ; 规避 modify→blur 联动 bug，不再通过字段 ?callback 绑定。
        ; 改为 Submit 时统一执行，确保合法值规范化、非法值回退在保存前完成。

        config = GLTf_collectConfigData()
        validated = GLTf_validateConfigData(config)
        unless(car(validated)
          GLTi_writeLog('WARN "Submit aborted: validation failed")
          return(nil))

        config = cadr(validated)
        GLTv_config = config

        loadResult = GLTi_loadScripts(GLTi_assocGet('skillScripts config) nil)
        when(car(loadResult)
          GLTv_config = GLTi_assocSet('skillScripts caddr(loadResult) GLTv_config)
        )
        GLTf_registerLoadedPaths()
        GLTf_rebuildSkillScriptStatusFromLoadedPaths()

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

        GLTf_cacheDirHintLabelRefresh(GLTf_cacheDirFieldRead(), GLTi_assocGet('cacheDir config))
        let((logSub)
          logSub = GLTi_assocGet('logConfig config)
          GLTf_logFileHintLabelRefresh(GLTf_logFileFieldRead(), GLTi_assocGet('logFilePath logSub))
        )
        GLTf_cmdSavePathHintLabelRefresh(GLTf_cmdSavePathFieldRead(), GLTi_assocGet('cmdSavePath config))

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

    GLTf_cacheDirFieldFill(GLTi_assocGet('cacheDir defaults))
    GLTf_logFileFieldFill(GLTi_assocGet('logFilePath logDefaults))
    GLTf_logToFileCheckFill(GLTi_assocGet('logToFile logDefaults))
    GLTf_logToCIWCheckFill(GLTi_assocGet('logToCIW logDefaults))
    GLTf_maxLogLinesFieldFill(GLTi_assocGet('maxLogLines logDefaults))
    GLTf_cmdSavePathFieldFill(GLTi_assocGet('cmdSavePath defaults))

    GLTf_sourceDirInputFieldFill("")
    GLTf_scriptPathFieldFill("")
    GLTf_cmdNameFieldFill("")
    GLTf_cmdReminderCheckFill(nil)
    GLTf_cmdCommandFieldFill("")

    GLTf_cacheDirHintLabelRefresh(GLTf_cacheDirFieldRead(), GLTi_assocGet('cacheDir GLTv_config))
    GLTf_logFileHintLabelRefresh(GLTf_logFileFieldRead(), GLTi_assocGet('logFilePath GLTi_assocGet('logConfig GLTv_config)))
    GLTf_cmdSavePathHintLabelRefresh(GLTf_cmdSavePathFieldRead(), GLTi_assocGet('cmdSavePath GLTv_config))
    t
  )
)

;; ========== frontend/f_bootstrap.il ==========
;; ===================================================================
;; f_bootstrap.il — 系统启动入口模块
;;
;; 职责：接收启动参数、准备默认值、启动时加载配置、启动时加载脚本、初始化菜单
;; 依赖：b_persistence.il（GLTi_loadConfig）
;;       b_script.il（GLTi_loadScripts）
;;       f_skill_management.il（GLTf_registerLoadedPaths, GLTf_rebuildSkillScriptStatusFromLoadedPaths）
;;       f_menu.il（GLTf_initSystemItems, GLTf_refreshCmdItems, GLTf_rebuildMenu）
;; 持有变量：GLTv_bootstrap
;; ===================================================================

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
      list('defaults GLTf_bootstrapBuildDefaults())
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
    let((loadResult2 updatedScripts)
      loadResult2 = GLTi_loadScripts(GLTi_assocGet('skillScripts GLTv_config) nil)
      when(car(loadResult2)
        updatedScripts = caddr(loadResult2)
        GLTv_config = GLTi_assocSet('skillScripts updatedScripts GLTv_config)
        GLTf_registerLoadedPaths()
        GLTf_rebuildSkillScriptStatusFromLoadedPaths()
        GLTi_writeLog('INFO sprintf(nil "Scripts loaded: %d" length(updatedScripts)))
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

;; 内部：构造默认配置结构
procedure(GLTf_bootstrapBuildDefaults()
  list(
    list('cacheDir "./cache/")
    list('cmdSavePath "./cmd/")
    list('logConfig list(
      list('GLT_debug nil)
      list('logFilePath "./GLT.log")
      list('logToFile t)
      list('logToCIW t)
      list('maxLogLines 500)
    ))
    list('skillSourceDirs nil)
    list('skillScripts nil)
    list('cmdPresets nil)
  )
)


;; ===================================================================
;; 预埋 loaderFilePath 到 bootstrap，configFilePath 由 GLT_init 补入
;; ===================================================================
GLTv_bootstrap = list(
  list('loaderFilePath simplifyFilename(get_filename(piport)))
)
