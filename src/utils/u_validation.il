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

