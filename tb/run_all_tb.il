;; ===================================================================
;; run_all_tb.il — 前端 testbench 辅助串跑入口
;;
;; 主推荐方式：逐个 loadi("f_xxx_tb.il") 独立运行
;; 本文件仅作为一次加载全部 tb 的辅助入口
;; ===================================================================

printf("Loading GL_Tools frontend testbench framework...\n")

printf("  tb_util.il\n")
load("./tb_util.il")

printf("\nAll tb files:\n")
printf("  loadi(\"f_basic_config_tb.il\")\n")
printf("  loadi(\"f_skill_management_tb.il\")\n")
printf("  loadi(\"f_cmd_management_tb.il\")\n")
printf("  loadi(\"f_window_lifecycle_tb.il\")\n")
printf("  loadi(\"f_bootstrap_tb.il\")\n")
printf("  loadi(\"f_ext_interface_tb.il\")\n")
printf("  loadi(\"f_menu_tb.il\")\n")
