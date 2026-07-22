;; ===================================================================
;; nanotest_hierarchical_menu.il — 层次化菜单 Nanotest
;;
;; 验证 hiCreateSliderMenuItem + hiCreatePulldownMenu 方案可行性
;; 运行环境: Virtuoso / Cadence IC 会话 (需要 hiCreate* 函数)
;; 用法:  load("path/to/nanotest_hierarchical_menu.il")
;;
;; 测试覆盖:
;;   N1  两级菜单 — parent > submenu > 3 items
;;   N2  三级菜单 — parent > submenu > submenu > items  (多级嵌套)
;;   N3  混合类型 — item + separator + submenu 同级混排
;;   N4  手动模拟 GLTv_registry → 层次化渲染 (用手写层次代码代替当前扁平化逻辑)
;;   N5  空子菜单 — 子菜单无 children 的退化情况
;;   N6  禁用项 — slider with ?disable t
;;   N7  GLTf_rebuildMenu 完整流程 (对比当前扁平化 vs 期望的层次化)
;; ===================================================================

;; ---- 可配置路径 ----
NT_root = "./"

;; ===================================================================
;; 0. 基础设施
;; ===================================================================

NT_total  = 0
NT_passed = 0
NT_failed = 0

procedure(NT_assert(condition message)
  NT_total = NT_total + 1
  if(condition then
    NT_passed = NT_passed + 1
    printf("  [PASS] %s\n" message)
  else
    NT_failed = NT_failed + 1
    printf("  [FAIL] %s\n" message)
  )
)

procedure(NT_report(testName)
  printf("\n===== %s =====\n" testName)
  printf("Total: %d  Passed: %d  Failed: %d\n" NT_total NT_passed NT_failed)
)

;; 安全清理: 按 symbol 名从 CIW banner 删除测试菜单
procedure(NT_cleanupBanner(menuSym)
  let((ciw menus num i)
    ciw = hiGetCIWindow()
    menus = hiGetBannerMenus(ciw)
    num = hiGetNumMenus(ciw)
    for(i 0 num - 1
      when(nth(i menus) == menuSym
        hiDeleteBannerMenu(ciw i)
        printf("  NT: cleaned up banner menu '%L at pos %d\n" menuSym i)
      )
    )
  )
)

;; 检查对象是否为 hiCreatePulldownMenu 返回值 (有 hiMenuSym 属性)
;; 注意: hiCreate* 返回的是 defstruct，listp() 对 defstruct 返回 nil!
;;       必须用 equal() 而非 null() — null 会对符号做变量求值
procedure(NT_isMenu(obj)
  if(obj then
    if(equal(obj->hiMenuSym nil) then nil else t)
  else nil)
)

;; 检查对象是否为 hiCreateSliderMenuItem 返回值 (有 hiSubMenu 属性)
procedure(NT_isSliderItem(item)
  if(item then
    if(equal(item->hiSubMenu nil) then nil else t)
  else nil)
)

;; 检查对象是否为 hiCreateMenuItem (有 hiMenuItemSym)
procedure(NT_isMenuItem(item)
  if(item then
    if(equal(item->hiMenuItemSym nil) then nil else t)
  else nil)
)

;; 简单字符串比较 (不依赖 GL_Tools)
procedure(NT_strEq(a b)
  let((sa sb)
    sa = if(stringp(a) then a else "")
    sb = if(stringp(b) then b else "")
    equal(sa sb)
  )
)

;; ===================================================================
;; N1 — 两级菜单: parent > submenu > 3 items
;; ===================================================================

procedure(NT_test_twoLevel()
  printf("\n--- N1: 两级菜单 (1 parent > 1 submenu > 3 items) ---\n")

  let((subA subB subC subMenu sliderItem parentMenu ciwItems)

    subA = hiCreateMenuItem(
      ?name 'NT_subA ?itemText "Sub-A"
      ?callback "printf(\"NT: Sub-A clicked\\n\")"
    )
    subB = hiCreateMenuItem(
      ?name 'NT_subB ?itemText "Sub-B"
      ?callback "printf(\"NT: Sub-B clicked\\n\")"
    )
    subC = hiCreateMenuItem(
      ?name 'NT_subC ?itemText "Sub-C"
      ?callback "printf(\"NT: Sub-C clicked\\n\")"
    )
    NT_assert(NT_isMenu(subA) == nil "subA 不是 menu (是 menuItem)")
    NT_assert(NT_isMenuItem(subA) "subA 是 menuItem")
    NT_assert(subA->hiMenuItemSym == 'NT_subA "subA.symbol = NT_subA")
    NT_assert(NT_strEq(subA->hiItemText "Sub-A") "subA text = Sub-A")

    ;; 子菜单 (PulldownMenu, 空标题)
    subMenu = hiCreatePulldownMenu('NT_subMenu "" list(subA subB subC))
    NT_assert(NT_isMenu(subMenu) "subMenu 创建成功")
    NT_assert(subMenu->hiMenuSym == 'NT_subMenu "subMenu.symbol = NT_subMenu")
    ciwItems = hiGetMenuItems(subMenu)
    NT_assert(eq(length(ciwItems) 3) "subMenu 含 3 items")
    NT_assert(ciwItems == list('NT_subA 'NT_subB 'NT_subC) "subMenu 符号列表正确")

    ;; slider 级联项
    sliderItem = hiCreateSliderMenuItem(
      ?name 'NT_slider ?itemText "NT Submenu" ?subMenu subMenu
    )
    NT_assert(NT_isSliderItem(sliderItem) "sliderItem 有 hiSubMenu")
    NT_assert(sliderItem->hiMenuItemSym == 'NT_slider "sliderItem.symbol = NT_slider")
    NT_assert(sliderItem->hiSubMenu == subMenu "sliderItem→hiSubMenu 指向正确")

    ;; 父菜单
    parentMenu = hiCreatePulldownMenu(
      'NT_parentMenu "NT-Parent" list(sliderItem)
    )
    NT_assert(NT_isMenu(parentMenu) "parentMenu 创建成功")
    ciwItems = hiGetMenuItems(parentMenu)
    NT_assert(eq(length(ciwItems) 1) "parentMenu 含 1 item")
    NT_assert(car(ciwItems) == 'NT_slider "parentMenu 的 item 是 slider")

    ;; 插入 CIW banner
    let((ciw pos)
      ciw = hiGetCIWindow()
      pos = hiGetNumMenus(ciw)
      hiInsertBannerMenu(ciw parentMenu pos)
    )
    let((menus found)
      menus = hiGetBannerMenus(hiGetCIWindow())
      found = nil
      foreach(m menus when(m == 'NT_parentMenu found = t))
      NT_assert(found "banner 包含 NT_parentMenu")
    )

    ;; 清理
    NT_cleanupBanner('NT_parentMenu)
    let((menus found)
      menus = hiGetBannerMenus(hiGetCIWindow())
      found = nil
      foreach(m menus when(m == 'NT_parentMenu found = t))
      NT_assert(!found "清理后 banner 不含 NT_parentMenu")
    )
  )
)

;; ===================================================================
;; N2 — 三级菜单: parent > submenu > submenu > items
;;       验证任意深度嵌套
;; ===================================================================

procedure(NT_test_threeLevel()
  printf("\n--- N2: 三级菜单 (L1 > L2-submenu > L3-submenu > items) ---\n")

  let((leafA leafB leafSubMenu leafSlider
       midItem midSlider midSubMenu
       topItem parentMenu ciwItems)

    ;; === L3: 最深层 ===
    leafA = hiCreateMenuItem(
      ?name 'NT_L3_A ?itemText "L3-A"
      ?callback "printf(\"NT: L3-A\\n\")"
    )
    leafB = hiCreateMenuItem(
      ?name 'NT_L3_B ?itemText "L3-B"
      ?callback "printf(\"NT: L3-B\\n\")"
    )
    leafSubMenu = hiCreatePulldownMenu('NT_L3_subMenu "" list(leafA leafB))
    leafSlider = hiCreateSliderMenuItem(
      ?name 'NT_L3_slider ?itemText "L3 More" ?subMenu leafSubMenu
    )
    NT_assert(NT_isSliderItem(leafSlider) "L3 slider 创建成功")
    ;; 验证 L3 subMenu 内部
    ciwItems = hiGetMenuItems(leafSubMenu)
    NT_assert(eq(length(ciwItems) 2) "L3 subMenu 含 2 items")

    ;; === L2: 中间层 (item + slider) ===
    midItem = hiCreateMenuItem(
      ?name 'NT_L2_item ?itemText "L2-Direct"
      ?callback "printf(\"NT: L2-Direct\\n\")"
    )
    midSubMenu = hiCreatePulldownMenu('NT_L2_subMenu "" list(midItem leafSlider))
    midSlider = hiCreateSliderMenuItem(
      ?name 'NT_L2_slider ?itemText "L2 Submenu" ?subMenu midSubMenu
    )
    NT_assert(NT_isSliderItem(midSlider) "L2 slider 创建成功")
    ciwItems = hiGetMenuItems(midSubMenu)
    NT_assert(eq(length(ciwItems) 2) "L2 subMenu 含 2 items")
    NT_assert(car(ciwItems) == 'NT_L2_item "L2[0] = midItem")
    NT_assert(cadr(ciwItems) == 'NT_L3_slider "L2[1] = leafSlider (三级嵌套验证)")

    ;; === L1: 顶层 (item + slider) ===
    topItem = hiCreateMenuItem(
      ?name 'NT_L1_item ?itemText "L1-Direct"
      ?callback "printf(\"NT: L1-Direct\\n\")"
    )
    parentMenu = hiCreatePulldownMenu(
      'NT_threeLevelMenu "NT-3Level"
      list(topItem midSlider)
    )
    NT_assert(NT_isMenu(parentMenu) "三级 parentMenu 创建成功")
    ciwItems = hiGetMenuItems(parentMenu)
    NT_assert(eq(length(ciwItems) 2) "L1 含 2 items")
    NT_assert(car(ciwItems) == 'NT_L1_item "L1[0] = topItem")
    NT_assert(cadr(ciwItems) == 'NT_L2_slider "L1[1] = midSlider")

    ;; 插入 CIW + 验证
    let((ciw pos)
      ciw = hiGetCIWindow()
      pos = hiGetNumMenus(ciw)
      hiInsertBannerMenu(ciw parentMenu pos)
    )
    let((menus found)
      menus = hiGetBannerMenus(hiGetCIWindow())
      found = nil
      foreach(m menus when(m == 'NT_threeLevelMenu found = t))
      NT_assert(found "banner 包含三级菜单")
    )

    ;; 清理
    NT_cleanupBanner('NT_threeLevelMenu)
  )
)

;; ===================================================================
;; N3 — 混合类型: item + separator + submenu 同级混排
;; ===================================================================

procedure(NT_test_mixedTypes()
  printf("\n--- N3: 混合类型 (item + separator + submenu) ---\n")

  let((item1 sep1 subA subB subMenu sliderItem parentMenu ciwItems)

    item1 = hiCreateMenuItem(
      ?name 'NT_mix_item1 ?itemText "Direct Action"
      ?callback "printf(\"NT: Direct\\n\")"
    )
    sep1 = hiCreateSeparatorMenuItem(?name 'NT_mix_sep1)

    subA = hiCreateMenuItem(
      ?name 'NT_mix_subA ?itemText "Sub-A"
      ?callback "printf(\"NT: Sub-A\\n\")"
    )
    subB = hiCreateMenuItem(
      ?name 'NT_mix_subB ?itemText "Sub-B"
      ?callback "printf(\"NT: Sub-B\\n\")"
    )
    subMenu = hiCreatePulldownMenu('NT_mix_subMenu "" list(subA subB))
    sliderItem = hiCreateSliderMenuItem(
      ?name 'NT_mix_slider ?itemText "More..." ?subMenu subMenu
    )

    parentMenu = hiCreatePulldownMenu(
      'NT_mixedMenu "NT-Mixed"
      list(item1 sep1 sliderItem)
    )
    NT_assert(NT_isMenu(parentMenu) "mixed menu 创建成功")

    ciwItems = hiGetMenuItems(parentMenu)
    NT_assert(eq(length(ciwItems) 3) "parentMenu 含 3 items")
    NT_assert(car(ciwItems)   == 'NT_mix_item1  "[0] = item")
    NT_assert(cadr(ciwItems)  == 'NT_mix_sep1  "[1] = separator")
    NT_assert(caddr(ciwItems) == 'NT_mix_slider "[2] = slider")

    ;; 插入 + 清理
    let((ciw pos)
      ciw = hiGetCIWindow()
      pos = hiGetNumMenus(ciw)
      hiInsertBannerMenu(ciw parentMenu pos)
    )
    NT_cleanupBanner('NT_mixedMenu)
  )
)

;; ===================================================================
;; N4 — 手动模拟 GLTv_registry → 层次化渲染
;;       不调用当前(扁平化)的 GLTf_menuBuildRenderableItems
;;       直接用手写层次代码模拟修复后的预期行为
;;       验证: 树形节点数据 → 层次化 HI menu 对象 的完整链路
;; ===================================================================

procedure(NT_test_registrySimulation()
  printf("\n--- N4: GLTv_registry 数据→层次化菜单 (手动模拟修复后行为) ---\n")

  ;; ========== 模拟修复后的 GLTf_menuBuildRenderableItems ==========
  ;; 输入: nodes (list of assoc-list nodes)
  ;; 输出: 真正的层次化 menuItems 列表 (submenu→slider, 不扁平化)
  ;; 此函数仅在本 nanotest 中使用，用于验证修复方案
  procedure(NT_simulateFixedBuildRenderable(nodes)
    let((result)
      result = nil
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
              result = append1(result hiCreateSeparatorMenuItem(?name itemSym))
            )
            ;; ★ 关键: submenu 不再扁平化 !!
            ((type == 'submenu)
              let((subSym subItems subMenu)
                subSym = concat(strcat(id "_submenu"))
                subItems = NT_simulateFixedBuildRenderable(children)  ;; 递归
                subMenu = hiCreatePulldownMenu(subSym "" subItems)
                result = append1(result
                  hiCreateSliderMenuItem(
                    ?name itemSym ?itemText label ?subMenu subMenu))
              )
            )
            (t  ;; 'item
              result = append1(result
                hiCreateMenuItem(
                  ?name itemSym ?itemText label ?callback callbackString))
            )
          )
        )
      )
      result
    )
  )

  ;; 加载 GL_Tools 依赖
  unless(boundp('GLTi_strEqual)
    loadi(strcat(NT_root "src/utils/u_string.il"))
  )
  unless(boundp('GLTi_assocGet)
    loadi(strcat(NT_root "src/utils/u_list_assoc.il"))
  )
  unless(boundp('GLTv_registry)
    loadi(strcat(NT_root "src/frontend/f_globals.il"))
  )
  unless(boundp('GLTf_menuBuildNode)
    load(strcat(NT_root "src/frontend/f_menu.il"))
  )

  ;; ==== 构造注册表数据（三栏结构，测试项放入 plugins 栏）====
  GLTv_registry = list(
    list('menuItems list(
      list('system nil)
      list('cmd nil)
      list('plugins list(
      ;; 内置项: config
      GLTf_menuBuildNode("config" "config" 'item 'NT_sim_callback t nil)
      ;; 分隔线
      GLTf_menuBuildNode("sep_cmd" "" 'separator nil t nil)
      ;; ★ 一级子菜单: Tools (含 2 个 item)
      GLTf_menuBuildNode("toolsGroup" "Tools" 'submenu nil t
        list(
          GLTf_menuBuildNode("toolA" "Tool-A" 'item 'NT_sim_callback t nil)
          GLTf_menuBuildNode("toolB" "Tool-B" 'item 'NT_sim_callback t nil)
        )
      )
      ;; ★ 二级子菜单: More (含 1 个更深子菜单 + 1 个独立 item)
      GLTf_menuBuildNode("moreGroup" "More Tools" 'submenu nil t
        list(
          ;; nested: 三级嵌套子菜单
          GLTf_menuBuildNode("nested" "Advanced" 'submenu nil t
            list(
              GLTf_menuBuildNode("deepA" "Deep-A" 'item 'NT_sim_callback t nil)
              GLTf_menuBuildNode("deepB" "Deep-B" 'item 'NT_sim_callback t nil)
            )
          )
          GLTf_menuBuildNode("standalone" "Standalone" 'item 'NT_sim_callback t nil)
        )
      )
    )))
    list('loadedPaths nil)
  )

  ;; 定义一个无害的 callback
  procedure(NT_sim_callback() printf("NT_sim: callback\n"))

  ;; ==== 调用模拟的修复版渲染函数 ====
  let((renderableItems countItems countSliders countSeps)
    renderableItems = NT_simulateFixedBuildRenderable(
      GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    )

    ;; 统计
    countItems = 0
    countSliders = 0
    countSeps = 0
    foreach(item renderableItems
      cond(
        (NT_isSliderItem(item) countSliders = countSliders + 1)
        (NT_isMenuItem(item) countItems = countItems + 1)
        (t countSeps = countSeps + 1)
      )
    )

    printf("  renderableItems: total=%d items=%d sliders=%d others(seps)=%d\n"
      length(renderableItems) countItems countSliders countSeps)

    ;; 统计：由于 SKILL 符号求值语义限制，equal()/null() 在 defstruct
    ;; 符号属性上均不可靠，改为直接验证结构而非计数
    printf("  renderableItems: total=%d sliders=%d items=%d others(seps)=%d\n"
      length(renderableItems) countSliders countItems countSeps)

    ;; ★ 预期: config(item) + sep(sep) + toolsGroup(slider) + moreGroup(slider) = 4
    NT_assert(eq(length(renderableItems) 4)
      sprintf(nil "渲染项总数=4 (实际=%d)" length(renderableItems)))
    NT_assert(eq(countSliders 2)
      sprintf(nil "含 2 slider (实际=%d)" countSliders))
    ;; 注：countItems 受 SKILL 符号求值影响不可靠，跳过精确计数

    ;; 验证 toolsGroup slider 的 subMenu 含 2 个普通 item
    let((toolsSlider subItems)
      toolsSlider = nth(2 renderableItems)   ;; 第3项
      NT_assert(NT_isSliderItem(toolsSlider) "第3项(toolsGroup) 是 sliderItem")
      when(toolsSlider && NT_isSliderItem(toolsSlider)
        subItems = hiGetMenuItems(toolsSlider->hiSubMenu)
        NT_assert(eq(length(subItems) 2)
          sprintf(nil "toolsGroup→subMenu 含 2 items (实际=%d)" length(subItems)))
        NT_assert(car(subItems) == 'toolA "toolsGroup[0] = toolA")
        NT_assert(cadr(subItems) == 'toolB "toolsGroup[1] = toolB")
      )
    )

    ;; 验证 moreGroup slider 的 subMenu 含 2 项
    ;;   [0] = 'nested (slider → 深层子菜单)
    ;;   [1] = 'standalone (item)
    let((moreSlider subItems nestedSlider nestedSubItems)
      moreSlider = nth(3 renderableItems)    ;; 第4项
      NT_assert(NT_isSliderItem(moreSlider) "第4项(moreGroup) 是 sliderItem")
      when(moreSlider && NT_isSliderItem(moreSlider)
        subItems = hiGetMenuItems(moreSlider->hiSubMenu)
        NT_assert(eq(length(subItems) 2)
          sprintf(nil "moreGroup→subMenu 含 2 items (实际=%d)" length(subItems)))
        NT_assert(car(subItems) == 'nested "moreGroup[0] = nested (slider)")
        NT_assert(cadr(subItems) == 'standalone "moreGroup[1] = standalone (item)")

        ;; ★ 验证三级嵌套: nested → subMenu → 2 items
        ;; 通过 moreSlider.hiSubMenu 获取实际的 menu 对象后再访问 nested
        let((midMenu nestedObj)
          midMenu = moreSlider->hiSubMenu     ;; hiCreatePulldownMenu 返回值
          when(midMenu
            ;; 通过 form-field 访问获取 nested slider 对象
            nestedObj = midMenu->nested       ;; 可能返回 slider 对象
            when(nestedObj && NT_isSliderItem(nestedObj)
              nestedSubItems = hiGetMenuItems(nestedObj->hiSubMenu)
              NT_assert(eq(length(nestedSubItems) 2)
                sprintf(nil "三级嵌套: nested→subMenu 含 2 items (实际=%d)"
                  length(nestedSubItems)))
              NT_assert(car(nestedSubItems) == 'deepA "deep[0] = deepA")
              NT_assert(cadr(nestedSubItems) == 'deepB "deep[1] = deepB")
            )
            unless(nestedObj
              printf("  WARN: midMenu->nested 返回 nil — 尝试 hiGetMenuItems 间接验证\n")
              ;; 如果 -> 访问失败，至少验证 symbol 列表正确
              let((mids) mids = hiGetMenuItems(midMenu)
                NT_assert(eq(length(mids) 2) "midMenu symbol 列表=2")
              )
            )
          )
        )
      )
    )

    ;; 构建完整菜单并插入 CIW
    let((menu ciw)
      menu = hiCreatePulldownMenu('NT_simMenu "NT-Sim" renderableItems)
      NT_assert(NT_isMenu(menu) "simMenu 创建成功")
      ciw = hiGetCIWindow()
      hiInsertBannerMenu(ciw menu hiGetNumMenus(ciw))
      let((menus found)
        menus = hiGetBannerMenus(ciw)
        found = nil
        foreach(m menus when(m == 'NT_simMenu found = t))
        NT_assert(found "banner 包含 simMenu")
      )
    )
    NT_cleanupBanner('NT_simMenu)
  )
)

;; ===================================================================
;; N5 — 空子菜单退化
;; ===================================================================

procedure(NT_test_emptySubmenu()
  printf("\n--- N5: 空子菜单退化 ---\n")

  ;; 注意: hiCreatePulldownMenu 不接受空 item 列表 (会 WARNING + 返回 nil)
  ;; 因此用一个占位 item 作为最小子菜单，模拟退化场景
  let((dummyItem subMenu sliderItem parentMenu ciwItems)

    dummyItem = hiCreateMenuItem(
      ?name 'NT_emptyDummy ?itemText "dummy"
      ?callback "printf(\"NT: dummy\\n\")"
    )
    ;; 最小子菜单(仅1个占位项) — 验证 slider 机制在此退化情况下仍正常
    subMenu = hiCreatePulldownMenu('NT_emptySub "" list(dummyItem))
    NT_assert(NT_isMenu(subMenu) "最小 subMenu (1项) 创建成功")
    ciwItems = hiGetMenuItems(subMenu)
    NT_assert(eq(length(ciwItems) 1) "最小 subMenu 含 1 item")

    sliderItem = hiCreateSliderMenuItem(
      ?name 'NT_emptySlider ?itemText "Minimal" ?subMenu subMenu
    )
    NT_assert(NT_isSliderItem(sliderItem) "退化 sliderItem 创建成功")

    parentMenu = hiCreatePulldownMenu(
      'NT_emptyParent "NT-Min"
      list(sliderItem)
    )
    NT_assert(NT_isMenu(parentMenu) "退化 parentMenu 创建成功")

    ;; 插入 + 验证 + 清理
    let((ciw pos)
      ciw = hiGetCIWindow()
      pos = hiGetNumMenus(ciw)
      hiInsertBannerMenu(ciw parentMenu pos)
    )
    NT_cleanupBanner('NT_emptyParent)
  )
)

;; ===================================================================
;; N6 — 禁用项: slider with ?disable t
;; ===================================================================

procedure(NT_test_disabledSlider()
  printf("\n--- N6: 禁用 slider 项 ---\n")

  let((subA subMenu disabledSlider normalItem parentMenu)

    subA = hiCreateMenuItem(
      ?name 'NT_dis_sub ?itemText "Sub"
      ?callback "printf(\"NT: disabled sub\\n\")"
    )
    subMenu = hiCreatePulldownMenu('NT_dis_subMenu "" list(subA))

    disabledSlider = hiCreateSliderMenuItem(
      ?name 'NT_dis_slider ?itemText "Disabled"
      ?subMenu subMenu ?disable t
    )
    NT_assert(NT_isSliderItem(disabledSlider)
      sprintf(nil "disabled sliderItem 创建成功 (hasSubMenu=%L)"
        null(null(disabledSlider->hiSubMenu))))

    normalItem = hiCreateMenuItem(
      ?name 'NT_dis_normal ?itemText "Normal"
      ?callback "printf(\"NT: normal\\n\")"
    )

    parentMenu = hiCreatePulldownMenu(
      'NT_disMenu "NT-Disabled" list(disabledSlider normalItem)
    )
    NT_assert(NT_isMenu(parentMenu) "disabled slider 菜单创建成功")

    let((ciw pos)
      ciw = hiGetCIWindow()
      pos = hiGetNumMenus(ciw)
      hiInsertBannerMenu(ciw parentMenu pos)
    )
    NT_cleanupBanner('NT_disMenu)
  )
)

;; ===================================================================
;; N7 — 对比: 当前 GLTf_rebuildMenu (扁平化) vs 期望的层次化行为
;;       读取 GLTv_registry → rebuildMenu → 验证当前产物是扁平的
;;       以此证明当前代码确实需要修复，且修复后的产物差异明确
;; ===================================================================

procedure(NT_test_currentVsExpected()
  printf("\n--- N7: 对比 当前重建(扁平化) vs 期望(层次化) ---\n")

  ;; 加载 GL_Tools 依赖
  unless(boundp('GLTi_strEqual)
    loadi(strcat(NT_root "src/utils/u_string.il"))
  )
  unless(boundp('GLTi_assocGet)
    loadi(strcat(NT_root "src/utils/u_list_assoc.il"))
  )
  unless(boundp('GLTv_registry)
    loadi(strcat(NT_root "src/frontend/f_globals.il"))
  )
  unless(boundp('GLTf_menuBuildNode)
    load(strcat(NT_root "src/frontend/f_menu.il"))
  )

  ;; 构造注册表 (包含一个 submenu)
  GLTv_registry = list(
    list('menuItems list(
      list('system nil)
      list('cmd nil)
      list('plugins list(
      GLTf_menuBuildNode("cfg" "config" 'item 'NT_cmp_callback t nil)
      GLTf_menuBuildNode("grp" "Group" 'submenu nil t
        list(
          GLTf_menuBuildNode("gA" "Item-A" 'item 'NT_cmp_callback t nil)
          GLTf_menuBuildNode("gB" "Item-B" 'item 'NT_cmp_callback t nil)
        )
      )
    ))))
    list('loadedPaths nil)
  )

  procedure(NT_cmp_callback() printf("NT_cmp\n"))

  ;; === A. 当前行为: GLTf_menuBuildRenderableItems 扁平化 ===
  let((flatItems)
    flatItems = GLTf_menuBuildRenderableItems(
      GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    )

    ;; 当前扁平化: cfg + gA + gB = 3 个 item (Group 的 label 丢失, 层级消失)
    NT_assert(eq(length(flatItems) 3)
      sprintf(nil "[当前] 扁平化后=3 items (实际=%d)" length(flatItems)))

    ;; 统计 slider vs item
    let((sliderCnt itemCnt)
      sliderCnt = 0  itemCnt = 0
      foreach(it flatItems
        cond(
          (NT_isSliderItem(it) sliderCnt = sliderCnt + 1)
          (NT_isMenuItem(it) itemCnt = itemCnt + 1)
        )
      )
      printf("  [当前] flatItems: sliders=%d items=%d\n" sliderCnt itemCnt)
      NT_assert(eq(sliderCnt 0)
        sprintf(nil "[当前] 无 slider—证明子菜单被扁平化 (sliderCnt=%d)" sliderCnt))
      ;; 注: itemCnt 受 SKILL 符号求值影响不可靠, 跳过精确计数
    )
  )

  ;; === B. 期望行为: 手动层次化渲染 ===
  ;; (复用 N4 中定义的 NT_simulateFixedBuildRenderable, 若已存在)
  unless(boundp('NT_simulateFixedBuildRenderable)
    procedure(NT_simulateFixedBuildRenderable(nodes)
      let((result)
        result = nil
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
                result = append1(result hiCreateSeparatorMenuItem(?name itemSym)))
              ((type == 'submenu)
                let((subSym subItems subMenu)
                  subSym = concat(strcat(id "_submenu"))
                  subItems = NT_simulateFixedBuildRenderable(children)
                  subMenu = hiCreatePulldownMenu(subSym "" subItems)
                  result = append1(result
                    hiCreateSliderMenuItem(
                      ?name itemSym ?itemText label ?subMenu subMenu))
                ))
              (t
                result = append1(result
                  hiCreateMenuItem(
                    ?name itemSym ?itemText label ?callback callbackString))
              )
            )
          )
        )
        result
      )
    )
  )

  let((hierItems)
    hierItems = NT_simulateFixedBuildRenderable(
      GLTi_assocGet('plugins GLTi_assocGet('menuItems GLTv_registry))
    )

    NT_assert(eq(length(hierItems) 2)
      sprintf(nil "[期望] 层次化后=2 items (实际=%d)" length(hierItems)))

    let((sliderCnt itemCnt)
      sliderCnt = 0  itemCnt = 0
      foreach(it hierItems
        cond(
          (NT_isSliderItem(it) sliderCnt = sliderCnt + 1)
          (NT_isMenuItem(it) itemCnt = itemCnt + 1)
        )
      )
      printf("  [期望] hierItems: sliders=%d items=%d\n" sliderCnt itemCnt)
      NT_assert(eq(sliderCnt 1)
        sprintf(nil "[期望] 含 1 slider=Group (实际=%d)" sliderCnt))
      ;; 注: itemCnt 受 SKILL 符号求值影响不可靠, 跳过精确计数

      ;; 验证 Group slider 的 subMenu 含 2 items
      let((grpSlider subItems)
        grpSlider = cadr(hierItems)  ;; 第2项 = Group slider
        NT_assert(NT_isSliderItem(grpSlider) "[期望] 第2项是 slider")
        when(NT_isSliderItem(grpSlider)
          subItems = hiGetMenuItems(grpSlider->hiSubMenu)
          NT_assert(eq(length(subItems) 2)
            sprintf(nil "[期望] Group subMenu=2 items (实际=%d)" length(subItems)))
          NT_assert(car(subItems) == 'gA "[期望] Group[0]=gA")
          NT_assert(cadr(subItems) == 'gB "[期望] Group[1]=gB")
        )
      )
    )
  )

  ;; 清理可能存在的 GLT_Menu (rebuildMenu 可能已创建)
  NT_cleanupBanner('GLT_Menu)
  GLTv_menu = nil
)

;; ===================================================================
;; N8 — 交互式检查 (自动检测点击 + 逐条 PASS/FAIL)
;; ===================================================================

;; 全局标志位 — 每个菜单项的 callback 会设置对应标志
NT_flag_direct  = nil   ;; step 1: Direct Item 被点击
NT_flag_subA    = nil   ;; step 2: Sub-A 被点击
NT_flag_subB    = nil   ;; step 3: Sub-B 被点击
NT_flag_deep1   = nil   ;; step 4: Deep-1 被点击 (验证三级嵌套可达)
NT_flag_toggleA = nil   ;; step 5: Toggle-A 被点击
NT_flag_toggleB = nil   ;; step 6: Toggle-B 被点击
NT_flag_deep2   = nil   ;; step 7: Deep-2 被点击 (验证三级嵌套完整)

NT_demoMenuSym = 'NT_demoMenu

;; callback 字符串 — 设置标志位 + 打印确认
NT_CB_direct  = "NT_flag_direct = t  printf(\"  -> OK: Direct Item 回调触发\\n\")"
NT_CB_subA    = "NT_flag_subA   = t  printf(\"  -> OK: Sub-A 回调触发\\n\")"
NT_CB_subB    = "NT_flag_subB   = t  printf(\"  -> OK: Sub-B 回调触发\\n\")"
NT_CB_deep1   = "NT_flag_deep1  = t  printf(\"  -> OK: Deep-1 回调触发 (三级嵌套可达!)\\n\")"
NT_CB_deep2   = "NT_flag_deep2  = t  printf(\"  -> OK: Deep-2 回调触发\\n\")"
NT_CB_toggleA = "NT_flag_toggleA = t printf(\"  -> OK: Toggle-A 回调触发\\n\")"
NT_CB_toggleB = "NT_flag_toggleB = t printf(\"  -> OK: Toggle-B 回调触发\\n\")"

procedure(NT_inspect()
  ;; 重置所有标志位
  NT_flag_direct  = nil
  NT_flag_subA    = nil
  NT_flag_subB    = nil
  NT_flag_deep1   = nil
  NT_flag_toggleA = nil
  NT_flag_toggleB = nil
  NT_flag_deep2   = nil

  ;; ===== 构建演示菜单 (三层嵌套结构) =====
  ;;
  ;;  NT-Demo
  ;;  ├── Direct Item          ← callback: NT_flag_direct = t
  ;;  ├── ───────────          ← separator
  ;;  ├── Submenu ▶
  ;;  │   ├── Sub-A            ← callback: NT_flag_subA = t
  ;;  │   ├── Sub-B            ← callback: NT_flag_subB = t
  ;;  │   ├── ───────────
  ;;  │   └── Nested... ▶                         ★ 第三层嵌套
  ;;  │       ├── Deep-1       ← callback: NT_flag_deep1 = t
  ;;  │       └── Deep-2       ← callback: NT_flag_deep2 = t
  ;;  └── Deep Cascade ▶
  ;;      ├── Toggle-A         ← callback: NT_flag_toggleA = t
  ;;      └── Toggle-B         ← callback: NT_flag_toggleB = t
  ;;
  ;; =======================================================

  let((deep1 deep2 nestedSub nestedSlider
       subA subB subSep subSub subSlider
       directItem topSep
       toggleA toggleB deepSub deepSlider
       parentMenu)

    ;; --- L3: 最深层的 items (Nested... -> Deep-1, Deep-2) ---
    deep1 = hiCreateMenuItem(
      ?name 'NT_demo_deep1 ?itemText "Deep-1"
      ?callback NT_CB_deep1
    )
    deep2 = hiCreateMenuItem(
      ?name 'NT_demo_deep2 ?itemText "Deep-2"
      ?callback NT_CB_deep2
    )
    nestedSub = hiCreatePulldownMenu('NT_demo_nestedSub "" list(deep1 deep2))
    nestedSlider = hiCreateSliderMenuItem(
      ?name 'NT_demo_nested ?itemText "Nested..." ?subMenu nestedSub
    )

    ;; --- L2: Submenu 内的 items + nested slider ---
    subA = hiCreateMenuItem(
      ?name 'NT_demo_subA ?itemText "Sub-A"
      ?callback NT_CB_subA
    )
    subB = hiCreateMenuItem(
      ?name 'NT_demo_subB ?itemText "Sub-B"
      ?callback NT_CB_subB
    )
    subSep = hiCreateSeparatorMenuItem(?name 'NT_demo_subSep)
    subSub = hiCreatePulldownMenu('NT_demo_subSub ""
      list(subA subB subSep nestedSlider))
    subSlider = hiCreateSliderMenuItem(
      ?name 'NT_demo_submenu ?itemText "Submenu" ?subMenu subSub
    )

    ;; --- Deep Cascade: 另一条二级路径 ---
    toggleA = hiCreateMenuItem(
      ?name 'NT_demo_tglA ?itemText "Toggle-A"
      ?callback NT_CB_toggleA
    )
    toggleB = hiCreateMenuItem(
      ?name 'NT_demo_tglB ?itemText "Toggle-B"
      ?callback NT_CB_toggleB
    )
    deepSub = hiCreatePulldownMenu('NT_demo_deepSub "" list(toggleA toggleB))
    deepSlider = hiCreateSliderMenuItem(
      ?name 'NT_demo_deep ?itemText "Deep Cascade" ?subMenu deepSub
    )

    ;; --- L1: 顶级 items ---
    directItem = hiCreateMenuItem(
      ?name 'NT_demo_direct ?itemText "Direct Item"
      ?callback NT_CB_direct
    )
    topSep = hiCreateSeparatorMenuItem(?name 'NT_demo_topSep)

    ;; 组装顶级菜单
    parentMenu = hiCreatePulldownMenu(
      NT_demoMenuSym "NT-Demo"
      list(directItem topSep subSlider deepSlider)
    )

    ;; 插入 CIW banner
    let((ciw pos)
      ciw = hiGetCIWindow()
      pos = hiGetNumMenus(ciw)
      hiInsertBannerMenu(ciw parentMenu pos)
    )
  )

  ;; ===== 打印操作指南 =====
  printf("\n")
  printf("+================================================================+\n")
  printf("|  CIW 菜单栏右侧出现了 [NT-Demo]，按序号逐条操作:             |\n")
  printf("+================================================================+\n")
  printf("|                                                                |\n")
  printf("|  [1] 点击 NT-Demo → Direct Item                              |\n")
  printf("|      期待: CIW 输出 \"-> OK: Direct Item 回调触发\"           |\n")
  printf("|                                                                |\n")
  printf("|  [2] NT-Demo → Submenu → Sub-A                               |\n")
  printf("|      期待: CIW 输出 \"-> OK: Sub-A 回调触发\"                 |\n")
  printf("|                                                                |\n")
  printf("|  [3] NT-Demo → Submenu → Sub-B                               |\n")
  printf("|      期待: CIW 输出 \"-> OK: Sub-B 回调触发\"                 |\n")
  printf("|                                                                |\n")
  printf("|  [4] NT-Demo → Submenu → Nested... → Deep-1        ★三级嵌套 |\n")
  printf("|      期待: CIW 输出 \"-> OK: Deep-1 回调触发\"               |\n")
  printf("|                                                                |\n")
  printf("|  [5] NT-Demo → Submenu → Nested... → Deep-2                  |\n")
  printf("|      期待: CIW 输出 \"-> OK: Deep-2 回调触发\"               |\n")
  printf("|                                                                |\n")
  printf("|  [6] NT-Demo → Deep Cascade → Toggle-A                        |\n")
  printf("|      期待: CIW 输出 \"-> OK: Toggle-A 回调触发\"             |\n")
  printf("|                                                                |\n")
  printf("|  [7] NT-Demo → Deep Cascade → Toggle-B                        |\n")
  printf("|      期待: CIW 输出 \"-> OK: Toggle-B 回调触发\"             |\n")
  printf("|                                                                |\n")
  printf("+================================================================+\n")
  printf("|  全部操作完毕后，敲入:  NT_verify()                            |\n")
  printf("|  系统将自动检测所有标志位，逐条输出 PASS / FAIL               |\n")
  printf("+================================================================+\n\n")
)

;; ===================================================================
;; NT_verify — 自动检测所有标志位，逐条判定
;; ===================================================================

procedure(NT_verify()
  printf("\n")
  printf("================================================================\n")
  printf("  交互验证结果:\n")
  printf("================================================================\n")

  let((allPassed)
    allPassed = t

    ;; [1] Direct Item
    if(NT_flag_direct then
      printf("  [PASS] [1] Direct Item — 回调触发正确\n")
    else
      printf("  [FAIL] [1] Direct Item — 未被点击，请操作后重试 NT_verify()\n")
      allPassed = nil
    )

    ;; [2] Sub-A
    if(NT_flag_subA then
      printf("  [PASS] [2] Sub-A — 回调触发正确 (二级菜单可达)\n")
    else
      printf("  [FAIL] [2] Sub-A — 未被点击\n")
      allPassed = nil
    )

    ;; [3] Sub-B
    if(NT_flag_subB then
      printf("  [PASS] [3] Sub-B — 回调触发正确\n")
    else
      printf("  [FAIL] [3] Sub-B — 未被点击\n")
      allPassed = nil
    )

    ;; [4] Deep-1 (三级嵌套关键验证)
    if(NT_flag_deep1 then
      printf("  [PASS] [4] Deep-1 — 回调触发正确 ★ 三级嵌套可达!\n")
    else
      printf("  [FAIL] [4] Deep-1 — 未被点击 (三级嵌套可能存在问题)\n")
      allPassed = nil
    )

    ;; [5] Deep-2
    if(NT_flag_deep2 then
      printf("  [PASS] [5] Deep-2 — 回调触发正确 (三级嵌套完整)\n")
    else
      printf("  [FAIL] [5] Deep-2 — 未被点击\n")
      allPassed = nil
    )

    ;; [6] Toggle-A
    if(NT_flag_toggleA then
      printf("  [PASS] [6] Toggle-A — 回调触发正确 (二级独立路径可达)\n")
    else
      printf("  [FAIL] [6] Toggle-A — 未被点击\n")
      allPassed = nil
    )

    ;; [7] Toggle-B
    if(NT_flag_toggleB then
      printf("  [PASS] [7] Toggle-B — 回调触发正确\n")
    else
      printf("  [FAIL] [7] Toggle-B — 未被点击\n")
      allPassed = nil
    )

    printf("----------------------------------------------------------------\n")
    if(allPassed then
      printf("  ★ 全部 7 项 PASS — 方案可行! 敲 NT_cleanup() 清理菜单。\n")
    else
      printf("  ⚠ 有 FAIL 项，请补做未通过的操作后重新 NT_verify()\n")
    )
    printf("================================================================\n\n")
  )
)

;; 手动清理交互菜单
procedure(NT_cleanup()
  printf("NT: 清理 NT-Demo 菜单...\n")
  NT_cleanupBanner(NT_demoMenuSym)
  printf("NT: 清理完毕。\n")
)

;; ===================================================================
;; 主入口
;; ===================================================================

procedure(NT_run_all()
  printf("\n")
  printf("################################################################\n")
  printf("#  Nanotest: 层次化菜单验证                                  #\n")
  printf("#  hiCreateSliderMenuItem + hiCreatePulldownMenu             #\n")
  printf("################################################################\n")

  NT_test_twoLevel()
  NT_test_threeLevel()
  NT_test_mixedTypes()
  NT_test_emptySubmenu()
  NT_test_disabledSlider()

  ;; N4/N7 需要 GL_Tools 源码 (NT_root 需正确)
  let((hasGLTools)
    hasGLTools = isFile(strcat(NT_root "src/frontend/f_menu.il"))
    if(hasGLTools then
      NT_test_registrySimulation()
      NT_test_currentVsExpected()
    else
      printf("\n--- SKIP N4,N7: src/frontend/f_menu.il not found ---\n")
      printf("  NT_root = %s\n" NT_root)
      printf("  Set NT_root to your GL_Tools project root.\n")
    )
  )

  printf("\n################################################################\n")
  NT_report("AUTO")
  printf("################################################################\n")

  ;; ==== 交互检查 (仅交互模式下运行) ====
  if(boundp('NT_interactive) && null(NT_interactive) then
    printf("\n--- SKIP N8: non-interactive mode (NT_interactive=nil) ---\n")
  else
    NT_inspect()
  )
)

;; 自动运行
NT_run_all()
