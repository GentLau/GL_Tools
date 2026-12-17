;; u_path.il — 路径处理小接口
;;
;; 职责：提供无状态的路径校验与操作
;; 依赖：u_string.il（GLTi_strEqual, GLTi_strStartsWith, GLTi_strEndsWith）
;; 对外函数：
;;   GLTi_pathIsValid(path)               — 路径格式校验
;;   GLTi_pathNormalize(path)             — 路径文法校验并补全 ./ 前缀
;;   GLTi_pathNormalizeDir(path)          — 规范化目录路径（补尾 /）
;;   GLTi_pathNormalizeFile(path)         — 规范化文件路径（拒绝尾 /）
;;   GLTi_pathEnsureTrailingSlash(dirPath) — 目录路径补尾 /
;;   GLTi_pathToAbsolute(path)             — 相对路径→绝对路径
;;   GLTi_pathIsFileLine(line)            — 判定单行是否为 .il/.ils 文件路径
;;   GLTi_pathJoin(dir, name)             — 路径拼接
;;   GLTi_pathParent(path)                — 提取父目录
;;   GLTi_pathBasename(path)              — 提取文件名
;;   GLTi_pathStripExt(path)              — 去 .il/.ils 后缀

;; 输入：path — 待校验路径字符串
;; 输出：t 或 nil
;; 功能：校验路径文法。校验前去除首尾空白：
;;       合法：/ 开头绝对路径；./ 开头或普通相对路径（如 cache/、GLT.log）
;;       非法：空串、裸 .、./、..、../、任意位置含 .. 上溯段
procedure(GLTi_pathIsValid(path)
  prog((str)
    unless(stringp(path)
      return(nil)
    )
    str = GLTi_strTrim(path)
    return(cond(
      (GLTi_strEqual(str "") nil)
      (GLTi_strEqual(str ".") nil)
      (GLTi_strEqual(str "./") nil)
      (GLTi_strEqual(str "..") nil)
      (GLTi_strStartsWith(str "../") nil)
      (pcreMatchp("(^|/)\\.\\.(/|$)" str) nil)
      (t t)
    ))
  )
)

;; 输入：path — 待规范化路径字符串
;; 输出：合法路径的规范化字符串（普通相对路径自动补 ./ 前缀并去首尾空白）；否则 nil
procedure(GLTi_pathNormalize(path)
  prog((str)
    when(stringp(path)
      str = GLTi_strTrim(path)
      when(GLTi_pathIsValid(str)
        unless(GLTi_strStartsWith(str "/") || GLTi_strStartsWith(str "./")
          str = strcat("./" str)
        )
        return(str)
      )
    )
    return(nil)
  )
)

;; 输入：path — 目录路径
;; 输出：规范化后的目录路径（保证尾随 /），非法返回 nil
procedure(GLTi_pathNormalizeDir(path)
  let((p)
    p = GLTi_pathNormalize(path)
    if(p then GLTi_pathEnsureTrailingSlash(p) else nil)
  )
)

;; 输入：path — 文件路径
;; 输出：规范化后的文件路径（拒绝尾随 /），非法返回 nil
procedure(GLTi_pathNormalizeFile(path)
  let((p)
    p = GLTi_pathNormalize(path)
    if(p && !GLTi_strEndsWith(p "/") then p else nil)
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
  let((str)
    str = if(stringp(line) then GLTi_strTrim(line) else "")
    if(GLTi_pathIsValid(str) && !GLTi_strEndsWith(str "/") then
      if(GLTi_strEndsWith(str ".il") || GLTi_strEndsWith(str ".ils") then
        t
      else
        nil
      )
    else
      nil
    )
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
;; 输出：基于 baseDir 解析非绝对路径后的绝对路径字符串
;; 功能：剥离前导 ./ 后与 baseDir 拼接；绝对路径原样返回
procedure(GLTi_pathResolveFrom(path baseDir)
  let((p base rel)
    p = if(stringp(path) then path else "")
    cond(
      (GLTi_strEqual(p "") "")
      (GLTi_strStartsWith(p "/") p)
      (t
        base = if(stringp(baseDir) then baseDir else "")
        rel = p
        while(GLTi_strStartsWith(rel "./")
          rel = substring(rel 3)
        )
        GLTi_pathJoin(base rel)
      )
    )
  )
)

;; 输入：path — 路径字符串
;; 输出：非绝对路径（含普通相对路径）拼入 config 文件目录返回绝对路径，绝对路径原样返回
;; 特许读取：GLTv_bootstrap.configFilePath
procedure(GLTi_pathToAbsolute(path)
  let((configPath dir p rel)
    p = if(stringp(path) then GLTi_strTrim(path) else "")
    cond(
      (GLTi_strStartsWith(p "/") p)
      (GLTi_strEqual(p "") "")
      ((!GLTi_pathIsValid(p) && !GLTi_strEqual(p "./")) p)
      (t
        configPath = if(boundp('GLTv_bootstrap) then
          GLTi_assocGet('configFilePath GLTv_bootstrap)
        else
          nil)
        dir = GLTi_pathParent(configPath)
        when(GLTi_strEqual(dir "") && GLTi_strStartsWith(configPath "/")
          dir = "/"
        )
        rel = p
        when(GLTi_strStartsWith(rel "./")
          rel = substring(rel 3)
        )
        if(GLTi_strEqual(rel "") then
          GLTi_pathEnsureTrailingSlash(dir)
        else
          GLTi_pathJoin(dir rel)
        )
      )
    )
  )
)
