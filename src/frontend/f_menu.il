;; f_menu.il — 菜单注册表与菜单运行时模块
;;
;; 职责：三栏注册表维护（system/cmd/plugins）、菜单重建、cmd_* 运行时行为
;; 依赖：u_string.il（GLTi_strEqual）, u_list_assoc.il（GLTi_assocGet, GLTi_assocSet）
;;       b_file_io.il（GLTi_getFileModifiedTime）, b_cmd.il（GLTi_executeFile）
;; 持有变量：GLTv_registry、GLTv_menu
;; 读取变量：GLTv_config.cmdPresets

procedure(GLTf_menuCmdPresets()
  let((raw result)
    raw = GLTi_assocGet('cmdPresets GLTv_config)
    when(listp(raw)
      foreach(r raw
        when(listp(r)
          result = append1(result r)
        )
      )
    )
    result
  )
)
;; 对外函数：GLTf_initSystemItems, GLTf_refreshCmdItems, GLTf_rebuildMenu, GLTf_menuBuildNode,
;;           GLTf_scheduleMenuRebuild, GLTf_flushMenuRebuild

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

;; 运行期注册表变更后的延迟合并刷新：初始化完成后只在首次脏标记时入队一次
procedure(GLTf_scheduleMenuRebuild()
  when(boundp('GLTv_initDone) && GLTv_initDone
    unless(boundp('GLTv_menuDirty) && GLTv_menuDirty
      GLTv_menuDirty = t
      hiEnqueueCmd("GLTf_flushMenuRebuild()")
      GLTi_writeLog('DEBUG "Menu rebuild enqueued")
    )
  )
  t
)

;; 冲刷延迟队列：menuDirty 为真时重建一次，已清理的冗余队列项自动 no-op
procedure(GLTf_flushMenuRebuild()
  when(boundp('GLTv_menuDirty) && GLTv_menuDirty
    GLTv_menuDirty = nil
    GLTf_rebuildMenu()
  )
  t
)

;; 输入：无（隐式读取 GLTv_registry.menuItems 三栏）
;; 输出：t / nil
;; 功能：拼接 system → plugins → [动态分隔线] → cmd 三栏，传入渲染器构建 SKILL menu 对象，
;;       销毁旧 GLTv_menu 后写入新对象并插入 CIW banner 末尾
procedure(GLTf_rebuildMenu()
  prog((reg allItems menuItems ciwWindow bannerPos)
    when(boundp('GLTv_menuDirty) GLTv_menuDirty = nil)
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
    presets = GLTf_menuCmdPresets()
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
    presets = GLTf_menuCmdPresets()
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
    presets = GLTf_menuCmdPresets()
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
    presets = GLTf_menuCmdPresets()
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
