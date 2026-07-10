;; ===================================================================
;; openConfigForm_special_tb.il — GLTf_openConfigForm 磁盘读写串联测试
;;
;; 测试目标：
;;   1. 写磁盘配置文件 → openConfigForm 创建窗口 → 验证回填值来自磁盘
;;   2. 覆盖磁盘配置文件 → openConfigForm 复用窗口 → 验证旧值被刷新为新磁盘值
;;   3. 回调（OK/Apply/Cancel/Defaults）使用真实业务逻辑，不 mock
;;
;; 用法：
;;   loadi("/home/jtliu/share/jtliu/GLT_env/tb/special/openConfigForm_special_tb.il")
;; ===================================================================

GLT_tb_envRoot = "/share/jtliu/GLT_env"
TB_tempDir = "/share/jtliu/GLT_env/temp"

;; ---- 加载依赖（完整加载，不 mock；OK/Apply/Defaults 会走真实回调全流程）----
unless(boundp('GLTi_strEqual)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_string.il"))
)
unless(boundp('GLTi_pathToAbsolute)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_path.il"))
)
unless(boundp('GLTi_assocGet)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_list_assoc.il"))
)
unless(boundp('GLTi_valConfigField)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_validation.il"))
)
unless(boundp('GLTv_menu)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_globals.il"))
)
unless(boundp('GLTi_fileExists)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_file_io.il"))
)
unless(boundp('GLTi_loadScripts)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_script.il"))
)
unless(boundp('GLTi_loadConfig)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_persistence.il"))
)
unless(boundp('GLTf_cacheDirFieldRead)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_widget_wrappers.il"))
)
unless(boundp('GLTf_cacheDirFieldChangedCB)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_basic_config.il"))
)
unless(boundp('GLTf_skillReportFieldRefresh)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_skill_management.il"))
)
unless(boundp('GLTf_cmdSavePathFieldChangedCB)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_cmd_management.il"))
)
unless(boundp('GLTf_rebuildMenu)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_menu.il"))
)
unless(boundp('GLTf_openConfigForm)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_window_lifecycle.il"))
)

;; ===================================================================
;; 辅助：构造 config 对象并调用 GLTi_saveConfig 写出
;; ===================================================================

procedure(TB_writeConfig(path cacheDir logFile logToFile logToCIW maxLines cmdSavePath)
  let((config)
    config = list(
      list('cacheDir cacheDir)
      list('cmdSavePath cmdSavePath)
      list('logConfig list(
        list('logFilePath logFile)
        list('logToFile logToFile)
        list('logToCIW logToCIW)
        list('maxLogLines maxLines)
      ))
      list('skillSourceDirs nil)
      list('skillScripts nil)
      list('cmdPresets nil)
    )
    GLTi_saveConfig(path config)
    printf("[WRITE] config saved via GLTi_saveConfig -> %s\n" path)
    t
  )
)

;; ===================================================================
;; Phase1: 写磁盘 → 创建窗口 → 验证值来自磁盘
;; ===================================================================

procedure(TB_phase1()
  printf("\n########## Phase1: Write Config -> Open Form ##########\n")
  printf("TB_BUILD 2026-06-11 00:00:00\n")

  ; 清理
  when(GLTv_windowForm hiFormCancel(GLTv_windowForm))
  GLTv_windowForm = nil

  let((cfgPath)
    cfgPath = strcat(TB_tempDir "/openConfigForm_tb_phase1.cfg")

    ; Phase1 写入磁盘配置文件（不同于 defaults 的值）
    TB_writeConfig(cfgPath
      "/share/jtliu/GLT_env/temp/cache_P1"
      "/share/jtliu/GLT_env/temp/log_P1.log"
      t   ; logToFile = t
      nil ; logToCIW  = nil (注意：与 defaults 不同，用于区分)
      111 ; maxLogLines = 111
      "/share/jtliu/GLT_env/temp/cmd_P1"
    )

    ; 设置 bootstrap（configFilePath 指向刚才写的文件）
    ; defaults 设成明显不同的值，以验证最终用的是磁盘值而非 defaults
    GLTv_bootstrap = list(
      list('configFilePath cfgPath)
      list('loaderFilePath strcat(TB_tempDir "/dummy_loader.il"))
      list('defaults list(
        list('cacheDir "/DEFAULT_NOT_USED/cache")
        list('cmdSavePath "/DEFAULT_NOT_USED/cmd")
        list('logConfig list(
          list('logFilePath "/DEFAULT_NOT_USED/GL_Tools.log")
          list('logToFile nil)
          list('logToCIW t)
          list('maxLogLines 999)
        ))
        list('skillSourceDirs nil)
        list('skillScripts nil)
        list('cmdPresets nil)
      ))
    )

    printf("已写入配置文件: %s\n" cfgPath)
    printf("调用 GLTf_openConfigForm() —— 应读取磁盘文件，显示磁盘值而非 defaults。\n\n")
    GLTf_openConfigForm()
  )

  printf("[MANUAL] 逐项确认，正确结果（= 磁盘文件 Phase1 值）：\n")
  printf("\n")
  printf("  字段              正确结果（磁盘值）                defaults 值（不应出现）\n")
  printf("  ----------------  -------------------------------  --------------------------\n")
  printf("  Cache Dir         /share/jtliu/GLT_env/temp/cach... DEFAULT_NOT_USED/cache\n")
  printf("  Log File          .../temp/log_P1.log               DEFAULT_NOT_USED/GL_Tools.log\n")
  printf("  Log To File       选中（t）                          未选中（nil）\n")
  printf("  Log To CIW        未选中（nil）                       选中（t）\n")
  printf("  Max Log Lines     111                               999\n")
  printf("  IL Save Path      .../temp/cmd_P1                   DEFAULT_NOT_USED/cmd\n")
  printf("\n  标题 GL_Tools Config，三 tab 可见，底部按钮齐全。\n")
  printf("\n[NEXT] 不要关窗！截图后在 CIW 输入：TB_phase2()\n")
  t
)

;; ===================================================================
;; Phase2: 覆盖磁盘 → 复用窗口 → 验证值从磁盘刷新
;; ===================================================================

procedure(TB_phase2()
  printf("\n########## Phase2: Overwrite Config -> Reopen Form ##########\n")

  let((cfgPath)
    cfgPath = strcat(TB_tempDir "/openConfigForm_tb_phase1.cfg")

    ; Phase2 覆盖同一配置文件，值全部不同
    TB_writeConfig(cfgPath
      "/share/jtliu/GLT_env/temp/cache_P2"
      "/share/jtliu/GLT_env/temp/log_P2.log"
      nil ; logToFile = nil（与 P1 相反）
      t   ; logToCIW  = t  （与 P1 相反）
      222 ; maxLogLines = 222（P1 是 111）
      "/share/jtliu/GLT_env/temp/cmd_P2"
    )

    printf("已覆盖配置文件: %s（值全部改为 Phase2）\n" cfgPath)
    printf("调用 GLTf_openConfigForm() —— 应复用窗口，值从磁盘刷新。\n\n")
    GLTf_openConfigForm()
  )

  printf("[MANUAL] 逐项确认，正确结果（= 磁盘文件 Phase2 值，与 Phase1 不同）：\n")
  printf("\n")
  printf("  字段              Phase1 值     →  正确结果（Phase2 磁盘值）\n")
  printf("  ----------------  --------------    --------------------------\n")
  printf("  Cache Dir         .../cache_P1  →  .../cache_P2\n")
  printf("  Log To File       选中（t）      →  未选中（nil）\n")
  printf("  Log To CIW        未选中（nil）   →  选中（t）\n")
  printf("  Max Log Lines     111           →  222\n")
  printf("  IL Save Path      .../cmd_P1    →  .../cmd_P2\n")
  printf("\n  窗口只有一个（没有弹出第二个）。\n")
  printf("\n确认后截图。\n")
  printf("[DONE] 全部测试完成后，请在 CIW 输入：TB_phase3()\n")
  t
)

;; ===================================================================
;; Phase3: 清理
;; ===================================================================

procedure(TB_phase3()
  printf("\n########## Phase3: Cleanup ##########\n")
  when(GLTv_windowForm hiFormCancel(GLTv_windowForm))
  GLTv_windowForm = nil
  printf("[DONE] openConfigForm 磁盘串联测试完成。\n")
  t
)

TB_phase1()
