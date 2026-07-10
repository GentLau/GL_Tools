;; ===================================================================
;; full_lifecycle_special_tb.il — GL_Tools 完整生命周期端到端测试
;;
;; 测试流程：
;;   Phase1：无配置文件 → defaults 初始化 → 人工改值(P1) → OK 首次写磁盘
;;   Phase2：重新打开 → 验证 P1 值 → 人工改成另一组值(P2) → OK 覆盖磁盘
;;   Phase3：再次打开 → 验证 P2 覆盖后的值 → 确认覆盖写生效
;;
;; 用法：
;;   loadi("/home/jtliu/share/jtliu/GLT_env/tb/special/full_lifecycle_special_tb.il")
;; ===================================================================

GLT_tb_envRoot = "/share/jtliu/GLT_env"
TB_tempDir = "/share/jtliu/GLT_env/temp"
TB_configPath = strcat(TB_tempDir "/full_lifecycle_tb.cfg")

;; ---- 加载全部依赖（OK 回调走真实全流程）----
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
unless(boundp('GLT_init)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_bootstrap.il"))
)

;; ===================================================================
;; Phase1: 冷启动 → defaults → 改值 → OK 首次写磁盘
;; ===================================================================

procedure(TB_phase1()
  printf("\n########## Phase1: Cold Start -> Edit -> OK (first write) ##########\n")
  printf("TB_BUILD 2026-06-11 00:00:00\n")

  when(GLTv_windowForm hiFormCancel(GLTv_windowForm))
  GLTv_windowForm = nil

  when(isFile(TB_configPath) deleteFile(TB_configPath))
  printf("已删除旧配置文件。\n")

  GLTv_bootstrap = list(
    list('configFilePath TB_configPath)
    list('loaderFilePath strcat(TB_tempDir "/dummy_loader.il"))
    list('defaults GLTf_bootstrapBuildDefaults())
  )

  printf("文件不存在 → 走 defaults 初始化。\n\n")
  GLTf_openConfigForm()

  printf("[MANUAL] Phase1 三步：\n")
  printf("\n")
  printf("  [确认 defaults] 窗口应显示：\n")
  printf("    Cache Dir = ./cache/    Max Log Lines = 500\n")
  printf("    Log To File = 选中      Log To CIW = 选中\n")
  printf("    Log File = ./GLT.log    IL Save Path = ./cmd/\n")
  printf("\n")
  printf("  [改值为 P1] 手动改成：\n")
  printf("    Cache Dir      →  /TB_P1/cache/\n")
  printf("    Max Log Lines  →  111\n")
  printf("    Log To CIW     →  取消选中\n")
  printf("    IL Save Path   →  /TB_P1/cmd/\n")
  printf("\n")
  printf("  [保存] 点击 OK（真实 submitCB → saveConfig 首次写磁盘）\n")
  printf("\n")
  printf("[NEXT] 完成后在 CIW 输入：TB_phase2()\n")
  t
)

;; ===================================================================
;; Phase2: 重开 → 验证 P1 → 改成 P2 → OK 覆盖磁盘
;; ===================================================================

procedure(TB_phase2()
  printf("\n########## Phase2: Reopen -> Verify P1 -> Edit to P2 -> OK (overwrite) ##########\n")

  if(isFile(TB_configPath) then
    printf("配置文件存在（首次写入成功）。\n\n")
  else
    printf("[WARN] 配置文件不存在，Phase1 OK 可能未成功。\n\n")
  )

  GLTf_openConfigForm()

  printf("[MANUAL] Phase2 三步：\n")
  printf("\n")
  printf("  [验证 P1] 窗口应显示 Phase1 改入的值：\n")
  printf("    Cache Dir = /TB_P1/cache/   Max Log Lines = 111\n")
  printf("    Log To CIW = 未选中          IL Save Path = /TB_P1/cmd/\n")
  printf("    （如果正确，说明首次写入+回读成功）\n")
  printf("\n")
  printf("  [改值为 P2] 手动改成另一组值：\n")
  printf("    Cache Dir      →  /TB_P2/cache/\n")
  printf("    Max Log Lines  →  222\n")
  printf("    Log To CIW     →  重新选中\n")
  printf("    IL Save Path   →  /TB_P2/cmd/\n")
  printf("\n")
  printf("  [覆盖保存] 点击 OK（submitCB → saveConfig 覆盖同一文件）\n")
  printf("\n")
  printf("[NEXT] 完成后在 CIW 输入：TB_phase3()\n")
  t
)

;; ===================================================================
;; Phase3: 再次打开 → 验证 P2（覆盖写入生效）
;; ===================================================================

procedure(TB_phase3()
  printf("\n########## Phase3: Reopen -> Verify P2 (overwrite worked) ##########\n")

  GLTf_openConfigForm()

  printf("[MANUAL] 确认窗口显示 Phase2 的 P2 值（非 P1，证明覆盖写生效）：\n")
  printf("\n")
  printf("  字段           Phase1 (P1)    Phase2 (P2) 正确结果\n")
  printf("  --------------  --------------  ------------------------\n")
  printf("  Cache Dir       /TB_P1/cache/    /TB_P2/cache/\n")
  printf("  Max Log Lines   111              222\n")
  printf("  Log To CIW      未选中            选中\n")
  printf("  IL Save Path    /TB_P1/cmd/      /TB_P2/cmd/\n")
  printf("\n")
  printf("  如果全部显示 P2 值，说明：\n")
  printf("    首次写入(P1) ✓ → 回读验证 ✓ → 覆盖写入(P2) ✓ → 再次回读 ✓\n")
  printf("\n")
  printf("[DONE] 确认后截图，在 CIW 输入：TB_phase4()\n")
  t
)

;; ===================================================================
;; Phase4: 清理
;; ===================================================================

procedure(TB_phase4()
  printf("\n########## Phase4: Cleanup ##########\n")
  when(GLTv_windowForm hiFormCancel(GLTv_windowForm))
  GLTv_windowForm = nil
  when(isFile(TB_configPath) deleteFile(TB_configPath))
  printf("[DONE] full_lifecycle 端到端测试完成。\n")
  t
)

TB_phase1()
