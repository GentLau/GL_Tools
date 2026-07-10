#!/usr/bin/env bash
# GL_Tools TB 测试 — 用法: bash run_tb_tests.sh v071e
V="${1:-v071e}"; L="/share/jtliu/logs_${V}"; T="/share/jtliu/GLT_env/tb"

MSYS_NO_PATHCONV=1 wsl mkdir -p $L

MSYS_NO_PATHCONV=1 wsl bash -l -c "cd $T && virtuoso -nographE -replay u_string_tb.il             -log $L/u_str.log    && virtuoso -nographE -replay u_path_tb.il               -log $L/u_path.log    && virtuoso -nographE -replay u_list_assoc_tb.il         -log $L/u_list.log    && virtuoso -nographE -replay u_validation_tb.il         -log $L/u_val.log     && virtuoso -nographE -replay u_cmd_support_tb.il        -log $L/u_cmd.log     && virtuoso -nographE -replay u_persistence_codec_tb.il  -log $L/u_codec.log    && echo U_DONE"

MSYS_NO_PATHCONV=1 wsl bash -l -c "cd $T && virtuoso -nographE -replay b_file_io_tb.il    -log $L/b_file_io.log  && virtuoso -nographE -replay b_log_tb.il        -log $L/b_log.log      && virtuoso -nographE -replay b_script_tb.il     -log $L/b_script.log   && virtuoso -nographE -replay b_persistence_tb.il -log $L/b_persist.log  && virtuoso -nographE -replay b_cmd_tb.il        -log $L/b_cmd.log       && echo B_DONE"

MSYS_NO_PATHCONV=1 wsl bash -l -c "cd $T && virtuoso -nographE -replay f_basic_config_tb.il       -log $L/f_basic.log   && virtuoso -nographE -replay f_basic_config_debug_tb.il -log $L/f_debug.log   && virtuoso -nographE -replay f_skill_management_tb.il   -log $L/f_skill.log   && virtuoso -nographE -replay f_cmd_management_tb.il     -log $L/f_cmd.log     && virtuoso -nographE -replay f_window_lifecycle_tb.il   -log $L/f_win.log      && echo F1_DONE"

MSYS_NO_PATHCONV=1 wsl bash -l -c "cd $T && virtuoso -nographE -replay f_bootstrap_tb.il        -log $L/f_boot.log    && virtuoso -nographE -replay f_ext_interface_tb.il    -log $L/f_ext.log     && virtuoso -nographE -replay f_menu_tb.il             -log $L/f_menu.log    && virtuoso -nographE -replay f_special_promoted_tb.il -log $L/f_special.log  && echo ALL_DONE"

# --- grep ---
mkdir -p "$(dirname "$0")/report/detail/${V}"
MSYS_NO_PATHCONV=1 wsl cp $L/*.log "/mnt/c/Users/ljt03/Desktop/workspace/skill/GL_Tools/report/detail/${V}/"
echo "=== $V ==="
for f in "$(dirname "$0")/report/detail/${V}"/*.log; do
  n="$(basename "$f")"
  p=$(grep -c '\o.*PASS' "$f" 2>/dev/null)
  e=$(grep -c '\e.*\*Error\*' "$f" 2>/dev/null)
  o=$(grep -c '\o.*\*Error\*' "$f" 2>/dev/null)
  [ "$e" != "0" ] || [ "$o" != "0" ] && echo "  $n  PASS=$p  E=$e  O=$o"
done
