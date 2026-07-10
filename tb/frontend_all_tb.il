;; ===================================================================
;; frontend_all_tb.il — frontend 层总测试入口
;;
;; 用法：
;;   loadi("/home/jtliu/share/jtliu/GLT_env/tb/frontend_all_tb.il")
;;
;; 说明：顺序加载全部前端 tb，每个 tb 文件会自行运行。
;; ===================================================================

GLT_tb_envRoot = "/share/jtliu/GLT_env"

procedure(TB_run_frontend_all()
  printf("\n========== frontend_all_tb.il START ==========\n")
  printf("TB_BUILD 2026-06-08 16:05:00\n")

  printf("\n[1/7] f_basic_config_tb.il\n")
  loadi(strcat(GLT_tb_envRoot "/tb/f_basic_config_tb.il"))

  printf("\n[2/7] f_skill_management_tb.il\n")
  loadi(strcat(GLT_tb_envRoot "/tb/f_skill_management_tb.il"))

  printf("\n[3/7] f_cmd_management_tb.il\n")
  loadi(strcat(GLT_tb_envRoot "/tb/f_cmd_management_tb.il"))

  printf("\n[4/7] f_window_lifecycle_tb.il\n")
  loadi(strcat(GLT_tb_envRoot "/tb/f_window_lifecycle_tb.il"))

  printf("\n[5/7] f_bootstrap_tb.il\n")
  loadi(strcat(GLT_tb_envRoot "/tb/f_bootstrap_tb.il"))

  printf("\n[6/7] f_ext_interface_tb.il\n")
  loadi(strcat(GLT_tb_envRoot "/tb/f_ext_interface_tb.il"))

  printf("\n[7/7] f_menu_tb.il\n")
  loadi(strcat(GLT_tb_envRoot "/tb/f_menu_tb.il"))

  printf("\n========== frontend_all_tb.il DONE ==========\n\n")
)

TB_run_frontend_all()
