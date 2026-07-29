;; ===================================================================
;; f_ext_interface.il — GLT_* 第三方扩展接口
;;
;; 职责：提供第三方工具注册/注销菜单项的能力
;; 依赖：u_string.il（GLTi_strEqual, GLTi_strStartsWith, GLTi_strEndsWith, GLTi_strSplitBy）
;;       u_list_assoc.il（GLTi_assocGet, GLTi_assocSet）
;;       f_menu.il（GLTf_menuBuildNode, GLTf_menuBuildCallbackString, GLTf_rebuildMenu）
;; 持有变量：GLTv_registry（通过 f_menu.il 间接操作）
;;
;; 公共 API：
;;   GLT_addMenuItem(label [?callback] [?type] [?enabled] [?parent])
;;     => list(t/nil, info, result)
;;   GLT_removeMenuItem(id)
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
;; 输出：无冲突的 id 字符串（可能与输入相同，也可能加 _2、_3 后缀）
;; 功能：检查 id 是否已在注册表树中存在；若存在则递增数字后缀直到不冲突
procedure(GLTf_resolveIdConflict(menuItems id)
  let((candidate suffix)
    candidate = id
    suffix = 2
    while(GLTf_findNodeById(menuItems candidate)
      candidate = strcat(id "_" sprintf(nil "%d" suffix))
      suffix = suffix + 1
    )
    candidate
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
      subId = GLTf_resolveIdConflict(rootMenuItems subId)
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

;; ===== 公共 API =====

;; 输入：label    — 菜单栏显示文本（必须，string）
;;       callback — 回调（@key，默认 GLTf_emptyCallback）
;;       type     — 菜单项类型（@key，默认 'item；'submenu 不对外暴露）
;;       enabled  — 启用状态（@key，默认 t）
;;       parent   — 挂载路径（@key，默认 "/"，"/A/B/" 格式）
;;       id       — 强制指定 id（@key，默认 nil；nil 则自动生成）
;; 输出：list(t / nil, info, result)
;;       status=t → info=""，result=生成的 id
;;       status=nil → info=错误描述，result=nil
;; 功能：向 GLTv_registry.menuItems.plugins 注册新菜单项。系统自动解析 parent 路径、
;;       创建缺失的中间 submenu 容器、生成唯一 id（冲突加后缀 _2, _3...）、
;;       处理同位置覆盖（同 parent + 同 label → 覆盖旧项），最后自动重建菜单。
;;       若外部传入 id，跳过自动生成，直接使用传入 id；若与已有 id 冲突则拒绝。
procedure(GLT_addMenuItem(label @key (callback 'GLTf_emptyCallback) (type 'item) (enabled t) (parent "/") (id nil))
  prog((segments menuItems newNode ensureResult errorSeg)
    ; --- 归一化 parent：nil / "" / "/" 均为根层级 ---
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
    unless(type == 'item || type == 'separator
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
    ; --- id：外部传入则直接使用，否则自动生成 ---
    if(id then
      ; 外部 id → 冲突检查
      when(GLTf_findNodeById(menuItems id)
        return(list(nil sprintf(nil "id already exists: %s" id) nil))
      )
    else
      id = GLTf_generateId(segments label)
      id = GLTf_resolveIdConflict(menuItems id)
    )
    ; --- 构造新节点 ---
    newNode = GLTf_menuBuildNode(id label type callback enabled nil)
    ; --- 路径确保 + 插入 ---
    ensureResult = GLTf_ensurePathExists(menuItems segments newNode)
    unless(cadr(ensureResult)
      errorSeg = caddr(ensureResult)
      return(list(nil
        sprintf(nil "Cannot mount under '%s': '%s' is not a submenu" parent errorSeg)
        nil))
    )
    menuItems = car(ensureResult)
    ; --- 写回 plugins 栏（重建由系统在确定性时机统一触发） ---
    let((reg) reg = GLTi_assocGet('menuItems GLTv_registry)
      reg = GLTi_assocSet('plugins menuItems reg)
      GLTv_registry = GLTi_assocSet('menuItems reg GLTv_registry))
    GLTi_writeLog('INFO sprintf(nil "Menu item added: %s (parent=%s)" id parent))
    return(list(t "" id))
  )
)

;; 输入：id — 待移除菜单项的唯一标识（必须以 "GLT_Menu_ext_" 开头）
;; 输出：list(t / nil, info, result)
;;       status=t → 成功（即使 id 不存在也静默成功），info=""，result=""
;;       status=nil → id 不以 "GLT_Menu_ext_" 开头被拒绝
;; 功能：递归遍历注册表树按 id 精确删除节点。type='submenu 节点被删除时
;;       其整个 children 子树自动级联清理。删除后自动重建菜单。
procedure(GLT_removeMenuItem(id)
  prog((reg plugins newPlugins)
    unless(GLTi_strStartsWith(id "GLT_Menu_ext_")
      GLTi_writeLog('WARN sprintf(nil "GLT_removeMenuItem rejected: id '%L' must start with 'GLT_Menu_ext_'" id))
      return(list(nil sprintf(nil "id must start with 'GLT_Menu_ext_', got: %L" id) nil))
    )
    reg = GLTi_assocGet('menuItems GLTv_registry)
    plugins = GLTi_assocGet('plugins reg)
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
