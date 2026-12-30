#!/usr/bin/env bash
#=============================================================================
# _run20.sh — 在 WSL 内并行运行主测试模块 Virtuoso testbench 并输出统计
#
# 仅负责测试执行，部署/日志回收由 _run20.ps1 在 Win 端完成。
# 用法（必须在 PowerShell 中用 bash -l 调用以加载 EDA 许可证）：
#   wsl bash -l /share/jtliu/_run20.sh
#=============================================================================

set -euo pipefail

WSL_ENV="/share/jtliu/GLT_env"
WSL_LOGDIR="/share/jtliu/logs_v20"

# 主测试模块  tb文件名:日志短名
TBS="u_string_tb:u_str u_path_tb:u_path u_list_assoc_tb:u_list b_file_io_tb:b_file_io b_log_tb:b_log b_script_tb:b_script b_persistence_tb:b_persist b_cmd_tb:b_cmd f_basic_config_tb:f_basic f_basic_config_debug_tb:f_debug f_skill_management_tb:f_skill f_cmd_management_tb:f_cmd f_window_lifecycle_tb:f_win f_bootstrap_tb:f_boot f_ext_interface_tb:f_ext f_lite_plugin_tb:f_lite f_plugin_storage_tb:f_storage plugins_tb:plugins f_menu_tb:f_menu f_special_promoted_tb:f_special f_builtin_plugins_tb:f_builtin"

# ── 并行启动主测试 virtuoso ───────────────────────────────
rm -rf "${WSL_LOGDIR}"
mkdir -p "${WSL_LOGDIR}"

for entry in ${TBS}; do
  tb="${entry%%:*}"
  log="${entry##*:}"
  cd "${WSL_ENV}/tb"
  virtuoso -nographE -replay "${tb}.il" -log "${WSL_LOGDIR}/${log}.log" &
done

echo "waiting for all..."
wait
echo "ALL_DONE"

# ── 统计输出（STAT 格式，方便外部解析） ─────────────────────
for entry in ${TBS}; do
  log="${entry##*:}"
  f="${WSL_LOGDIR}/${log}.log"

  if [ -f "$f" ]; then
    p=$(grep -c '\o.*\[PASS\]' "$f" 2>/dev/null || true)
    fa=$(grep -c '\o.*\[FAIL\]' "$f" 2>/dev/null || true)
    er=$(grep -c '\e.*\*Error\*' "$f" 2>/dev/null || true)
  else
    p=0; fa=0; er=0
  fi
  p=${p:-0}; fa=${fa:-0}; er=${er:-0}
  printf "STAT %s %s %s %s\n" "${p}" "${fa}" "${er}" "${log}"
done
