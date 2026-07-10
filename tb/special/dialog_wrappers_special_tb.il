;; ===================================================================
;; dialog_wrappers_special_tb.il — Dialog wrapper 专项测试
;;
;; 测试目标：
;;   测试 5 个 Dialog 包装函数是否能正确弹出对话框：
;;   GLTf_openFileView, GLTf_showWarningDialog, GLTf_showInfoDialog,
;;   GLTf_askYesNoDialog, GLTf_askOkCancelDialog
;;
;; 方式：
;;   Phase1 自动依次弹出每个对话框，人工观察截图反馈
;;
;; 用法：
;;   loadi("/home/jtliu/share/jtliu/GLT_env/tb/special/dialog_wrappers_special_tb.il")
;; ===================================================================

GLT_tb_envRoot = "/share/jtliu/GLT_env"

unless(boundp('GLTf_openFileView)
  loadi(strcat(GLT_tb_envRoot "/src/frontend/f_widget_wrappers.il"))
)

;; ===================================================================
;; Phase1: 依次弹出 5 个对话框
;; ===================================================================

procedure(TB_phase1()
  printf("\n########## Dialog Wrappers Test ##########\n")
  printf("TB_BUILD 2026-06-11 00:00:00\n\n")

  ; --- 1. showWarningDialog ---
  printf("第 1/5 步：测试 GLTf_showWarningDialog\n")
  printf("即将弹出 Warning 对话框。请确认：\n")
  printf("  1) 对话框标题为 \"Test Warning\"\n")
  printf("  2) 对话框内容为 \"This is a warning message.\"\n")
  printf("  3) 有一个 Close 按钮\n")
  printf("  4) 对话框类型图标为警告图标\n")
  printf("截图后点击 Close 关闭，然后继续下一步。\n\n")
  GLTf_showWarningDialog("Test Warning" "This is a warning message.")
  printf("[OK] showWarningDialog 已关闭，继续...\n\n")

  ; --- 2. showInfoDialog ---
  printf("第 2/5 步：测试 GLTf_showInfoDialog\n")
  printf("即将弹出 Information 对话框。请确认：\n")
  printf("  1) 对话框标题为 \"Test Info\"\n")
  printf("  2) 对话框内容为 \"This is an info message.\"\n")
  printf("  3) 有一个 Close 按钮\n")
  printf("  4) 对话框类型图标为信息图标\n")
  printf("截图后点击 Close 关闭，然后继续下一步。\n\n")
  GLTf_showInfoDialog("Test Info" "This is an info message.")
  printf("[OK] showInfoDialog 已关闭，继续...\n\n")

  ; --- 3. askYesNoDialog ---
  printf("第 3/5 步：测试 GLTf_askYesNoDialog\n")
  printf("即将弹出 Question 对话框。请确认：\n")
  printf("  1) 对话框标题为 \"Test Question\"\n")
  printf("  2) 对话框内容为 \"Do you want to continue?\"\n")
  printf("  3) 有 Yes 和 No 两个按钮\n")
  printf("  4) 对话框类型图标为问号图标\n")
  printf("先点击 Yes，程序将打印返回值；然后重新弹出，再点击 No 截图。\n\n")

  let((answer)
    answer = GLTf_askYesNoDialog("Test Question" "Do you want to continue?")
    printf("[RESULT] askYesNoDialog(Yes) returned => %L (应为 t)\n\n" answer)
  )

  printf("现在再次弹出，请点击 No：\n\n")
  let((answer)
    answer = GLTf_askYesNoDialog("Test Question" "Do you want to continue?")
    printf("[RESULT] askYesNoDialog(No) returned => %L (应为 nil)\n\n" answer)
  )

  ; --- 4. askOkCancelDialog ---
  printf("第 4/5 步：测试 GLTf_askOkCancelDialog\n")
  printf("即将弹出自定义按钮对话框。请确认：\n")
  printf("  1) 对话框标题为 \"Overwrite?\"\n")
  printf("  2) 对话框内容为 \"File already exists. Overwrite?\"\n")
  printf("  3) 按钮文字为 \"Overwrite\" 和 \"Cancel\"（非默认的 OK/Cancel）\n")
  printf("先点击 Overwrite，程序将打印返回值；然后重新弹出，再点击 Cancel 截图。\n\n")

  let((answer)
    answer = GLTf_askOkCancelDialog("Overwrite?" "File already exists. Overwrite?" "Overwrite")
    printf("[RESULT] askOkCancelDialog(Overwrite) returned => %L (应为 1)\n\n" answer)
  )

  printf("现在再次弹出，请点击 Cancel：\n\n")
  let((answer)
    answer = GLTf_askOkCancelDialog("Overwrite?" "File already exists. Overwrite?" "Overwrite")
    printf("[RESULT] askOkCancelDialog(Cancel) returned => %L (应为 2)\n\n" answer)
  )

  ; --- 5. openFileView ---
  printf("第 5/5 步：测试 GLTf_openFileView\n")
  printf("即将用 Virtuoso 编辑器打开 TB 自身文件。请确认：\n")
  printf("  1) 弹出了 Virtuoso 文本编辑器窗口\n")
  printf("  2) 窗口标题/路径包含 dialog_wrappers_special_tb.il\n")
  printf("\n")
  let((tbPath)
    tbPath = strcat(GLT_tb_envRoot "/tb/special/dialog_wrappers_special_tb.il")
    printf("打开文件: %s\n" tbPath)
    GLTf_openFileView(tbPath)
  )
  printf("[OK] openFileView 已调用。请截图编辑器窗口，确认文件正确打开。\n\n")

  printf("########## 全部 5 个 Dialog 测试完成 ##########\n")
  printf("请将以上每一步的截图反馈给我。\n")
  t
)

TB_phase1()
