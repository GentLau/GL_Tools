;; ===================================================================
;; rebuildMenu_special_tb.il — GLTf_rebuildMenu 真实菜单专项测试
;;
;; 用法：
;;   loadi("/home/jtliu/share/jtliu/GLT_env/tb/special/rebuildMenu_special_tb.il")
;;
;; 说明：
;;   - 本文件不走兼容壳，直接调用真实菜单 API
;;   - 加载后自动执行 Phase1
;;   - 截图反馈后，在 CIW 手动执行 TB_rebuildMenu_phase2()
;; ===================================================================

GLT_tb_envRoot = "/share/jtliu/GLT_env"

unless(boundp('GLTv_menu)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_globals.il"))
)
unless(boundp('GLTi_assocGet)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_list_assoc.il"))
)
unless(boundp('GLTf_rebuildMenu)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_menu.il"))
)

procedure(TB_rebuildMenu_dummyCB()
  printf("TB_rebuildMenu_dummyCB invoked.\n")
  t
)

procedure(TB_rebuildMenu_countMenuSymbol(menus sym)
  let((count)
    count = 0
    foreach(m menus
      when(m == sym
        count = count + 1
      )
    )
    count
  )
)

procedure(TB_rebuildMenu_reportBanner(tag)
  let((ciw menus count)
    ciw = hiGetCIWindow()
    menus = hiGetBannerMenus(ciw)
    count = TB_rebuildMenu_countMenuSymbol(menus 'GLT_Menu)
    printf("[%s] GLT_Menu count = %d\n" tag count)
    printf("[%s] banner menus = %L\n" tag menus)
    count
  )
)

procedure(TB_rebuildMenu_setPhase1Items()
  GLTv_registry = GLTi_assocSet('menuItems list(
    GLTf_menuBuildNode("config" "config" 'item 'TB_rebuildMenu_dummyCB t nil)
    GLTf_menuBuildNode("sep:cmd" "" 'separator nil t nil)
    GLTf_menuBuildNode("cmd:Alpha" "Alpha" 'item 'TB_rebuildMenu_dummyCB t nil)
    GLTf_menuBuildNode("cmd:Beta" "Beta" 'item 'TB_rebuildMenu_dummyCB t nil)
    GLTf_menuBuildNode("ext:Tools" "Tools" 'submenu nil t list(
      GLTf_menuBuildNode("ext:Tools:modelValidation" "Model Validation" 'item 'TB_rebuildMenu_dummyCB t nil)
      GLTf_menuBuildNode("ext:Tools:schematicModelGenerator" "Schematic Model Generator" 'item 'TB_rebuildMenu_dummyCB t nil)
    ))
  ) GLTv_registry)
)

procedure(TB_rebuildMenu_setPhase2Items()
  GLTv_registry = GLTi_assocSet('menuItems list(
    GLTf_menuBuildNode("config" "config" 'item 'TB_rebuildMenu_dummyCB t nil)
    GLTf_menuBuildNode("sep:cmd" "" 'separator nil t nil)
    GLTf_menuBuildNode("cmd:Gamma" "Gamma" 'item 'TB_rebuildMenu_dummyCB t nil)
  ) GLTv_registry)
)

procedure(TB_rebuildMenu_phase1()
  printf("\n########## rebuildMenu special tb / Phase1 ##########\n")
  printf("TB_BUILD 2026-06-09 00:00:00\n")
  printf("SPECIAL_TB_BUILD 2026-06-09 00:00:00\n")
  TB_rebuildMenu_setPhase1Items()
  TB_rebuildMenu_reportBanner("before phase1")
  GLTf_rebuildMenu()
  TB_rebuildMenu_reportBanner("after phase1")
  printf("\n[MANUAL] 现在请展开 CIW 末尾的 GL_Tools 菜单并截图。\n")
  printf("[MANUAL] Phase1 预期可见顺序：config / separator / Alpha / Beta / Model Validation / Schematic Model Generator\n")
  printf("[MANUAL] 当前版本不支持真实 submenu，Tools 自身不显示，其 children 会被直接平铺展开。\n")
  printf("[NEXT] 截图后在 CIW 执行：TB_rebuildMenu_phase2()\n\n")
  t
)

procedure(TB_rebuildMenu_phase2()
  printf("\n########## rebuildMenu special tb / Phase2 ##########\n")
  TB_rebuildMenu_setPhase2Items()
  TB_rebuildMenu_reportBanner("before phase2")
  GLTf_rebuildMenu()
  TB_rebuildMenu_reportBanner("after phase2")
  printf("\n[MANUAL] 现在请再次展开 CIW 末尾的 GL_Tools 菜单并截图。\n")
  printf("[MANUAL] Phase2 预期可见顺序：config / separator / Gamma\n")
  printf("[MANUAL] 这里重点确认旧的 Alpha / Beta / Model Validation / Schematic Model Generator 已消失，没有重复 GL_Tools 菜单。\n")
  printf("[DONE] 如需清理，可在 CIW 执行：TB_rebuildMenu_cleanup()\n\n")
  t
)

procedure(TB_rebuildMenu_cleanup()
  let((ciw menus numMenus i)
    ciw = hiGetCIWindow()
    menus = hiGetBannerMenus(ciw)
    numMenus = hiGetNumMenus(ciw)
    for(i 0 numMenus - 1
      when(nth(i menus) == 'GLT_Menu
        hiDeleteBannerMenu(ciw i)
      )
    )
    GLTv_menu = nil
    printf("TB_rebuildMenu_cleanup done.\n")
    TB_rebuildMenu_reportBanner("after cleanup")
    t
  )
)

TB_rebuildMenu_phase1()
