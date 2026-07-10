;; ===================================================================
;; utils_all_tb.il — utils 层总测试入口
;;
;; 用法：
;;   loadi("/home/jtliu/share/jtliu/GLT_env/tb/utils_all_tb.il")
;;
;; 说明：
;;   - 顺序加载全部 utils testbench
;;   - 每个子 tb 内部会自行加载依赖源码
;;   - 运行过程中看到 function ... redefined 属正常现象
;; ===================================================================

GLT_tb_envRoot = "/share/jtliu/GLT_env"

procedure(GLT_tb_run_all_utils()
  printf("\n========== utils_all_tb.il START ==========\n")
  printf("Loading u_string_tb.il ...\n")
  loadi(strcat(GLT_tb_envRoot "/tb/u_string_tb.il"))

  printf("Loading u_path_tb.il ...\n")
  loadi(strcat(GLT_tb_envRoot "/tb/u_path_tb.il"))

  printf("Loading u_list_assoc_tb.il ...\n")
  loadi(strcat(GLT_tb_envRoot "/tb/u_list_assoc_tb.il"))

  printf("Loading u_validation_tb.il ...\n")
  loadi(strcat(GLT_tb_envRoot "/tb/u_validation_tb.il"))

  printf("Loading u_persistence_codec_tb.il ...\n")
  loadi(strcat(GLT_tb_envRoot "/tb/u_persistence_codec_tb.il"))

  printf("Loading u_cmd_support_tb.il ...\n")
  loadi(strcat(GLT_tb_envRoot "/tb/u_cmd_support_tb.il"))

  printf("========== utils_all_tb.il DONE ==========\n\n")
)

GLT_tb_run_all_utils()
