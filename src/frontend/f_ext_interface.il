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
;; 输出：list(t / nil, info, result)
;;       status=t → 成功（即使 id 不存在也静默成功），info=""，result=""
;;       status=nil → id 不以 "GLT_Menu_ext_" 开头被拒绝
;; 功能：递归遍历注册表树按 id 精确删除节点。type='submenu 节点被删除时
;;       其整个 children 子树自动级联清理。成功删除后触发运行期合并刷新。
procedure(GLT_removeMenuItem(id)
  prog((reg plugins newPlugins node)
    unless(GLTi_strStartsWith(id "GLT_Menu_ext_")
      GLTi_writeLog('WARN sprintf(nil "GLT_removeMenuItem rejected: id '%L' must start with 'GLT_Menu_ext_'" id))
      return(list(nil sprintf(nil "id must start with 'GLT_Menu_ext_', got: %L" id) nil))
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
    return(list(t "" ""))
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
