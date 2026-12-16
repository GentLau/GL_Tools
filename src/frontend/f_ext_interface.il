;; ===================================================================
;; f_ext_interface.il — GLT_* 第三方扩展接口 + 轻量插件
;;
;; 职责：菜单注册/注销 + 轻量化插件构建（自动生成 HI 表单）
;; 依赖：u_string.il、u_list_assoc.il、f_menu.il、f_widget_wrappers.il、b_persistence.il
;; 持有变量：GLTv_registry、GLTv_litePluginForms
;;
;; 公共 API：
;;   GLT_addMenuItem(label [?callback] [?type] [?enabled] [?parent] [?id])
;;     => list(t/nil, info, result)
;;   GLT_removeMenuItem(id)
;;     => list(t/nil, info, result)
;;   GLT_litePlugin(label funcName paramSpecs [parent])
;;     => list(t/nil, info, result)
;;   GLT_regGet(key [default])
;;   GLT_regSet(key value)
;;   GLT_regRemove(key)
;;   GLT_regKeys([prefix])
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

;; ===== 轻量化数据注册表（GLT_reg*） =====

;; 内部：返回当前已初始化会话的主配置文件路径；未初始化返回 nil
procedure(GLTf_dataRegistryConfigPath()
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

;; 输入：key — 键名；default — 键不存在/非法/未初始化时的返回值
;; 输出：已存值或 default
;; 功能：读取轻量化数据注册表；任何读取或文件错误均按 default 返回，不抛异常。
procedure(GLT_regGet(key @optional default)
  prog((configPath loadResult entry)
    unless(GLTf_dataRegistryKeyValid(key)
      return(default)
    )
    configPath = GLTf_dataRegistryConfigPath()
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
    configPath = GLTf_dataRegistryConfigPath()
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
    configPath = GLTf_dataRegistryConfigPath()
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
    configPath = GLTf_dataRegistryConfigPath()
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
