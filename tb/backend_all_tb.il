;; ===================================================================
;; backend_all_tb.il — backend 层总测试入口
;;
;; 用法：
;;   loadi("/home/jtliu/share/jtliu/GLT_env/tb/backend_all_tb.il")
;;
;; 说明：
;;   - 顺序加载全部 backend testbench
;;   - 每个子 tb 内部会自行加载依赖源码
;;   - 运行过程中看到 function ... redefined 属正常现象
;; ===================================================================

GLT_tb_envRoot = "/share/jtliu/GLT_env"

procedure(GLT_tb_run_all_backend()
  printf("\n========== backend_all_tb.il START ==========\n")
  printf("Loading b_file_io_tb.il ...\n")
  loadi(strcat(GLT_tb_envRoot "/tb/b_file_io_tb.il"))

  printf("Loading b_log_tb.il ...\n")
  loadi(strcat(GLT_tb_envRoot "/tb/b_log_tb.il"))

  printf("Loading b_script_tb.il ...\n")
  loadi(strcat(GLT_tb_envRoot "/tb/b_script_tb.il"))

  printf("Loading b_persistence_tb.il ...\n")
  loadi(strcat(GLT_tb_envRoot "/tb/b_persistence_tb.il"))

  printf("Loading b_cmd_tb.il ...\n")
  loadi(strcat(GLT_tb_envRoot "/tb/b_cmd_tb.il"))

  printf("========== backend_all_tb.il DONE ==========\n\n")
)

GLT_tb_run_all_backend()
