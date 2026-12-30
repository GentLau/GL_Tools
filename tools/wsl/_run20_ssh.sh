#!/usr/bin/env bash
#=============================================================================
# _run20_ssh.sh — 在 WSL 内通过 SSH 运行主测试模块 Virtuoso testbench 并输出统计
#
# 与 _run20.sh 的区别：
#   - 不依赖 Windows 侧的 wsl.exe / \\wsl$ 共享（使用 ssh wsl-gent）
#   - `virtuoso -nographE` 仍需要 X display：脚本自动探测存活的 Xvfb TCP display
#   - 默认并发 5，避免与机器上其他 Virtuoso 进程争抢内存（可用 GLT_PARALLEL 覆盖）
#
# 用法（Windows 侧）：
#   ssh wsl-gent "bash -l /share/jtliu/_run20_ssh.sh"
# 可选环境变量：
#   GLT_ENV_ROOT  测试环境根目录（默认 /share/jtliu/GLT_env）
#   GLT_LOG_DIR   日志输出目录（默认 /share/jtliu/logs_v20，运行前清空）
#   GLT_PARALLEL  并发数（默认 5）
#   DISPLAY       X display（默认自动探测 127.0.0.1:<150-159>）
#=============================================================================

set -uo pipefail

WSL_ENV="${GLT_ENV_ROOT:-/share/jtliu/GLT_env}"
LOG_DIR="${GLT_LOG_DIR:-/share/jtliu/logs_v20}"
PAR="${GLT_PARALLEL:-5}"

# 主测试模块  tb文件名:日志短名
TBS="u_string_tb:u_str u_path_tb:u_path u_list_assoc_tb:u_list b_file_io_tb:b_file_io b_log_tb:b_log b_script_tb:b_script b_persistence_tb:b_persist b_cmd_tb:b_cmd f_basic_config_tb:f_basic f_basic_config_debug_tb:f_debug f_skill_management_tb:f_skill f_cmd_management_tb:f_cmd f_window_lifecycle_tb:f_win f_bootstrap_tb:f_boot f_ext_interface_tb:f_ext f_lite_plugin_tb:f_lite f_plugin_storage_tb:f_storage plugins_tb:plugins f_menu_tb:f_menu f_special_promoted_tb:f_special f_builtin_plugins_tb:f_builtin"

# ── X display：-nographE 仍需要 X，优先已有的 DISPLAY ─────────
if [ -z "${DISPLAY:-}" ] || ! xset -display "${DISPLAY}" q >/dev/null 2>&1; then
  for d in 150 151 152 155 156 157 158 159; do
    if xset -display "127.0.0.1:${d}" q >/dev/null 2>&1; then
      export DISPLAY="127.0.0.1:${d}"
      break
    fi
  done
fi
if [ -z "${DISPLAY:-}" ] || ! xset -display "${DISPLAY}" q >/dev/null 2>&1; then
  echo "ERROR: no usable X display (start Xvfb first or export DISPLAY)" >&2
  exit 2
fi
echo "DISPLAY=${DISPLAY}"

# ── 清空日志目录 ────────────────────────────────────────────
rm -rf "${LOG_DIR}"
mkdir -p "${LOG_DIR}"

# ── 并行启动主测试 virtuoso ────────────────────────────────
export WSL_ENV LOG_DIR
printf '%s\n' ${TBS} | xargs -P "${PAR}" -I{} bash -c '
  entry="$1"
  tb="${entry%%:*}"
  short="${entry##*:}"
  cd "${WSL_ENV}/tb" || exit 1
  timeout 900 virtuoso -nographE -replay "${tb}.il" -log "${LOG_DIR}/${short}.log" \
    >"${LOG_DIR}/${short}.out" 2>&1
  rc=$?
  [ ${rc} -eq 0 ] || echo "WARN ${short} exit=${rc}" >&2
' _ {}

echo "ALL_DONE"

# ── 统计输出（STAT 格式，方便外部解析） ─────────────────────
for entry in ${TBS}; do
  short="${entry##*:}"
  f="${LOG_DIR}/${short}.log"

  if [ -f "$f" ]; then
    # 只统计 Virtuoso 输出行（\o）与错误行（\e），避免把回显的 TB 源码（\i）算进去
    p=$(grep -cE '^.o.*\[PASS\]' "$f" 2>/dev/null || true)
    fa=$(grep -cE '^.o.*\[FAIL\]' "$f" 2>/dev/null || true)
    er=$(grep -cE '^.e.*\*Error\*' "$f" 2>/dev/null || true)
  else
    p=0; fa=0; er=0
  fi
  p=${p:-0}; fa=${fa:-0}; er=${er:-0}
  printf "STAT %s %s %s %s\n" "${p}" "${fa}" "${er}" "${short}"
done
