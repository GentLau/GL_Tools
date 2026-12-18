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
