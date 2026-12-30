;; f_builtin_plugins.il — 声明式内置插件登记与差量调度
;;
;; 职责：收集 src/builtin_plugins/*.il 的声明元数据，按配置开关启停内置插件
;; 依赖：u_string.il、u_list_assoc.il、b_log.il、f_ext_interface.il（GLT_removeMenuItem）
;; 持有数据：GLTv_builtinPlugins、GLTv_builtinActive（由 f_globals 声明）

;; 生成 Page 1 动态勾选框的稳定字段符号
procedure(GLTf_builtinPluginFieldSym(key)
  stringToSymbol(sprintf(nil "builtinPlugin_%s" key))
)

;; 公开 API：登记内置插件元数据；只登记，绝不启动、改菜单或写盘
procedure(GLT_registerBuiltinPlugin(key label enableFn @optional disableFn)
  prog((entry result existing)
    unless(boundp('GLTv_builtinPlugins) GLTv_builtinPlugins = nil)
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

;; 查询单个内置插件的目标开关
procedure(GLTf_builtinPluginTarget(config key)
  let((entry map)
    map = GLTf_builtinConfigMap(config)
    entry = assoc(key map)
    if(entry then equal(cadr(entry) t) else nil)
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
       ran result)
    newActive = nil
    unless(boundp('GLTv_builtinActive) GLTv_builtinActive = nil)
    foreach(p GLTv_builtinPlugins
      when(listp(p)
        key = GLTi_assocGet('key p)
        label = GLTi_assocGet('label p)
        enableFn = GLTi_assocGet('enableFn p)
        disableFn = GLTi_assocGet('disableFn p)
        target = GLTf_builtinPluginTarget(config key)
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
