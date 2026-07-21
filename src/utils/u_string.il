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
