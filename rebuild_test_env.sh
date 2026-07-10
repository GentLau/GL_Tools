#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
FLAT_ROOT="${SCRIPT_DIR}"
ENV_ROOT="${FLAT_ROOT}/GLT_env"
SRC_ROOT="${ENV_ROOT}/src"
TB_ROOT="${ENV_ROOT}/tb"
TEMP_ROOT="${ENV_ROOT}/temp"
RELEASE_ROOT="${ENV_ROOT}/release"

mkdir -p "${SRC_ROOT}/utils"
mkdir -p "${SRC_ROOT}/backend"
mkdir -p "${SRC_ROOT}/frontend"
mkdir -p "${TB_ROOT}"
mkdir -p "${TB_ROOT}/special"
mkdir -p "${TEMP_ROOT}"
mkdir -p "${RELEASE_ROOT}"

move_if_exists() {
  local src="${FLAT_ROOT}/$1"
  local dst="$2"
  if [ -f "${src}" ]; then
    mv -f "${src}" "${dst}"
    echo "moved: $(basename "${src}") -> ${dst}"
  else
    echo "missing: $(basename "${src}")"
  fi
}

# ==============================
# 源码 -> src/
# ==============================
move_if_exists "b_cmd.il" "${SRC_ROOT}/backend/b_cmd.il"
move_if_exists "b_file_io.il" "${SRC_ROOT}/backend/b_file_io.il"
move_if_exists "b_log.il" "${SRC_ROOT}/backend/b_log.il"
move_if_exists "b_persistence.il" "${SRC_ROOT}/backend/b_persistence.il"
move_if_exists "b_script.il" "${SRC_ROOT}/backend/b_script.il"
move_if_exists "f_basic_config.il" "${SRC_ROOT}/frontend/f_basic_config.il"
move_if_exists "f_bootstrap.il" "${SRC_ROOT}/frontend/f_bootstrap.il"
move_if_exists "f_cmd_management.il" "${SRC_ROOT}/frontend/f_cmd_management.il"
move_if_exists "f_ext_interface.il" "${SRC_ROOT}/frontend/f_ext_interface.il"
move_if_exists "f_globals.il" "${SRC_ROOT}/frontend/f_globals.il"
move_if_exists "f_menu.il" "${SRC_ROOT}/frontend/f_menu.il"
move_if_exists "f_skill_management.il" "${SRC_ROOT}/frontend/f_skill_management.il"
move_if_exists "f_widget_wrappers.il" "${SRC_ROOT}/frontend/f_widget_wrappers.il"
move_if_exists "f_window_lifecycle.il" "${SRC_ROOT}/frontend/f_window_lifecycle.il"
move_if_exists "loader.il" "${SRC_ROOT}/loader.il"
move_if_exists "u_cmd_support.il" "${SRC_ROOT}/utils/u_cmd_support.il"
move_if_exists "u_list_assoc.il" "${SRC_ROOT}/utils/u_list_assoc.il"
move_if_exists "u_path.il" "${SRC_ROOT}/utils/u_path.il"
move_if_exists "u_persistence_codec.il" "${SRC_ROOT}/utils/u_persistence_codec.il"
move_if_exists "u_string.il" "${SRC_ROOT}/utils/u_string.il"
move_if_exists "u_validation.il" "${SRC_ROOT}/utils/u_validation.il"

# ==============================
# testbench -> tb/
# ==============================
move_if_exists "b_cmd_tb.il" "${TB_ROOT}/b_cmd_tb.il"
move_if_exists "b_file_io_tb.il" "${TB_ROOT}/b_file_io_tb.il"
move_if_exists "b_log_tb.il" "${TB_ROOT}/b_log_tb.il"
move_if_exists "b_persistence_tb.il" "${TB_ROOT}/b_persistence_tb.il"
move_if_exists "b_script_tb.il" "${TB_ROOT}/b_script_tb.il"
move_if_exists "backend_all_tb.il" "${TB_ROOT}/backend_all_tb.il"
move_if_exists "f_basic_config_debug_tb.il" "${TB_ROOT}/f_basic_config_debug_tb.il"
move_if_exists "f_basic_config_tb.il" "${TB_ROOT}/f_basic_config_tb.il"
move_if_exists "f_bootstrap_tb.il" "${TB_ROOT}/f_bootstrap_tb.il"
move_if_exists "f_cmd_management_tb.il" "${TB_ROOT}/f_cmd_management_tb.il"
move_if_exists "f_ext_interface_tb.il" "${TB_ROOT}/f_ext_interface_tb.il"
move_if_exists "f_menu_tb.il" "${TB_ROOT}/f_menu_tb.il"
move_if_exists "f_skill_management_tb.il" "${TB_ROOT}/f_skill_management_tb.il"
move_if_exists "f_special_promoted_tb.il" "${TB_ROOT}/f_special_promoted_tb.il"
move_if_exists "f_window_lifecycle_tb.il" "${TB_ROOT}/f_window_lifecycle_tb.il"
move_if_exists "frontend_all_tb.il" "${TB_ROOT}/frontend_all_tb.il"
move_if_exists "run_all_tb.il" "${TB_ROOT}/run_all_tb.il"
move_if_exists "createConfigForm_special_tb.il" "${TB_ROOT}/special/createConfigForm_special_tb.il"
move_if_exists "dialog_wrappers_special_tb.il" "${TB_ROOT}/special/dialog_wrappers_special_tb.il"
move_if_exists "full_lifecycle_special_tb.il" "${TB_ROOT}/special/full_lifecycle_special_tb.il"
move_if_exists "openConfigForm_special_tb.il" "${TB_ROOT}/special/openConfigForm_special_tb.il"
move_if_exists "rebuildMenu_special_tb.il" "${TB_ROOT}/special/rebuildMenu_special_tb.il"
move_if_exists "special_mock.il" "${TB_ROOT}/special_mock.il"
move_if_exists "tb_util.il" "${TB_ROOT}/tb_util.il"
move_if_exists "u_cmd_support_tb.il" "${TB_ROOT}/u_cmd_support_tb.il"
move_if_exists "u_list_assoc_tb.il" "${TB_ROOT}/u_list_assoc_tb.il"
move_if_exists "u_path_tb.il" "${TB_ROOT}/u_path_tb.il"
move_if_exists "u_persistence_codec_tb.il" "${TB_ROOT}/u_persistence_codec_tb.il"
move_if_exists "u_string_tb.il" "${TB_ROOT}/u_string_tb.il"
move_if_exists "u_validation_tb.il" "${TB_ROOT}/u_validation_tb.il"
move_if_exists "utils_all_tb.il" "${TB_ROOT}/utils_all_tb.il"

# ==============================
# release
# ==============================
move_if_exists "GL_Tools.il" "${RELEASE_ROOT}/GL_Tools.il"

cat <<'EOF'

rebuild complete.

expected layout:
  /share/jtliu/GLT_env/src/backend/b_cmd.il
  /share/jtliu/GLT_env/src/backend/b_file_io.il
  /share/jtliu/GLT_env/src/backend/b_log.il
  /share/jtliu/GLT_env/src/backend/b_persistence.il
  /share/jtliu/GLT_env/src/backend/b_script.il
  /share/jtliu/GLT_env/src/frontend/f_basic_config.il
  /share/jtliu/GLT_env/src/frontend/f_bootstrap.il
  /share/jtliu/GLT_env/src/frontend/f_cmd_management.il
  /share/jtliu/GLT_env/src/frontend/f_ext_interface.il
  /share/jtliu/GLT_env/src/frontend/f_globals.il
  /share/jtliu/GLT_env/src/frontend/f_menu.il
  /share/jtliu/GLT_env/src/frontend/f_skill_management.il
  /share/jtliu/GLT_env/src/frontend/f_widget_wrappers.il
  /share/jtliu/GLT_env/src/frontend/f_window_lifecycle.il
  /share/jtliu/GLT_env/src/loader.il
  /share/jtliu/GLT_env/src/utils/u_cmd_support.il
  /share/jtliu/GLT_env/src/utils/u_list_assoc.il
  /share/jtliu/GLT_env/src/utils/u_path.il
  /share/jtliu/GLT_env/src/utils/u_persistence_codec.il
  /share/jtliu/GLT_env/src/utils/u_string.il
  /share/jtliu/GLT_env/src/utils/u_validation.il
  /share/jtliu/GLT_env/tb
  /share/jtliu/GLT_env/temp
  /share/jtliu/GLT_env/release/GL_Tools.il

SCRIPT_VERSION: 2026-07-08T16:11:34
LAST_SYNC_BATCH: autogenerated-by-sync_test_env.py
EOF
