# TB 依赖矩阵

> 每个 tb 文件独立启动 Virtuoso 运行，需加载特定源码文件和 test/tb/tb_util.il（前端 tb 共用）。

---

## 一、Utils (6 tb)

| TB | u_string | u_path | u_list_assoc | u_validation | u_cmd_support | u_persistence_codec |
|:---|:--:|:--:|:--:|:--:|:--:|:--:|
| `u_string_tb` | ● | | | | | |
| `u_path_tb` | ● | ● | | | | |
| `u_list_assoc_tb` | | | ● | | | |
| `u_validation_tb` | ● | | | ● | | |
| `u_cmd_support_tb` | ● | ● | | | ● | |
| `u_persistence_codec_tb` | ● | | | | | ● |

**注**：utils tb 不依赖 `tb_util.il`，使用自带的 `GLT_tb_expect`。

---

## 二、Backend (5 tb)

| TB | 源码依赖 | tb_util |
|:---|------|:--:|
| `b_file_io_tb` | `u_string`、`b_file_io` | — |
| `b_log_tb` | `u_string`、`u_list_assoc`、`b_log` | — |
| `b_script_tb` | `u_string`、`u_path`、`b_script` | — |
| `b_persistence_tb` | `u_string`、`u_list_assoc`、`u_persistence_codec`、`b_persistence` | — |
| `b_cmd_tb` | `u_string`、`u_path`、`u_list_assoc`、`b_file_io`、`u_cmd_support`、`b_cmd` | — |

---

## 三、Frontend (9 tb)

| TB | 源码依赖（除公用外） | tb_util |
|:---|------|:--:|
| `f_basic_config_tb` | `u_string`, `u_path`, `u_list_assoc`, `b_file_io`, `f_widget_wrappers`, `f_basic_config` | ● |
| `f_basic_config_debug_tb` | 同 f_basic_config_tb | ● |
| `f_skill_management_tb` | `u_string`, `u_path`, `u_list_assoc`, `f_globals`, `f_widget_wrappers`, `f_skill_management` | ● |
| `f_cmd_management_tb` | `u_string`, `u_path`, `u_list_assoc`, `b_file_io`, `u_cmd_support`, `b_cmd`, `f_widget_wrappers`, `f_cmd_management` | ● |
| `f_window_lifecycle_tb` | `u_string`, `u_path`, `u_list_assoc` (×2), `u_validation`, `f_widget_wrappers`, `f_window_lifecycle` | ● |
| `f_bootstrap_tb` | `u_string`, `u_list_assoc`, `f_bootstrap` | ● |
| `f_ext_interface_tb` | `u_string`, `f_ext_interface` | ● |
| `f_menu_tb` | `u_string`, `u_list_assoc`, `f_globals`, `b_file_io`, `f_widget_wrappers`, `f_menu` | ● |
| `f_special_promoted_tb` | `u_string`, `u_list_assoc`, `u_validation`, `b_persistence`, `b_script`, `f_globals`, `f_skill_management`, `f_menu`, `special_mock`, `f_window_lifecycle`, `f_bootstrap`, `f_ext_interface` | ● |

---

## 四、Special (5 tb)

| TB | 源码依赖 | tb_util |
|:---|------|:--:|
| `createConfigForm_special_tb` | `u_list_assoc`, `u_string`, `f_globals`, `f_window_lifecycle`, `f_basic_config`, `f_skill_management`, `f_cmd_management`, `f_widget_wrappers` | — |
| `dialog_wrappers_special_tb` | `f_widget_wrappers` | — |
| `full_lifecycle_special_tb` | `u_string`, `u_path`, `u_list_assoc`, `u_validation`, `f_globals`, `b_file_io`, `b_script`, `b_persistence`, `f_widget_wrappers`, `f_basic_config`, `f_skill_management`, `f_cmd_management`, `f_menu`, `f_window_lifecycle`, `f_bootstrap` | — |
| `openConfigForm_special_tb` | `u_string`, `u_path`, `u_list_assoc`, `u_validation`, `f_globals`, `b_file_io`, `b_script`, `b_persistence`, `f_widget_wrappers`, `f_basic_config`, `f_skill_management`, `f_cmd_management`, `f_menu`, `f_window_lifecycle` | — |
| `rebuildMenu_special_tb` | `f_globals`, `u_list_assoc`, `f_menu` | — |

---

## 五、聚合 TB (4 tb)

| TB | 子 TB / 说明 |
|:---|------|
| `utils_all_tb` | u_string, u_path, u_list_assoc, u_validation, u_persistence_codec, u_cmd_support |
| `backend_all_tb` | b_file_io, b_log, b_script, b_persistence, b_cmd |
| `frontend_all_tb` | f_basic_config, f_skill_management, f_cmd_management, f_window_lifecycle, f_bootstrap, f_ext_interface, f_menu |
| `run_all_tb` | 加载 `tb_util.il`，打印全部前端 TB 的 `loadi(...)` 提示（辅助串跑入口，非聚合执行） |

---

## 六、源码文件被依赖次数（仅统计独立 TB，不含聚合 TB）

| 源码 | 被依赖次数 | 依赖的 TB |
|------|:--:|------|
| `u_string` | 22 | 几乎所有 |
| `u_list_assoc` | 16 | |
| `f_widget_wrappers` | 13 | 所有前端 tb + 4 special |
| `u_path` | 11 | |
| `tb_util` | 9 | 所有前端 tb |
| `f_globals` | 7 | f_skill_management, f_menu, f_special_promoted + 4 special |
| `b_file_io` | 6 | |
| `f_basic_config` | 5 | |
| `f_window_lifecycle` | 5 | |
| `f_skill_management` | 5 | |
| `f_menu` | 5 | |
| `u_validation` | 5 | |
| `f_cmd_management` | 4 | |
| `b_persistence` | 4 | |
| `b_script` | 4 | |
| `f_bootstrap` | 3 | |
| `u_cmd_support` | 3 | |
| `b_cmd` | 2 | b_cmd, f_cmd_management |
| `f_ext_interface` | 2 | f_ext_interface, f_special_promoted |
| `u_persistence_codec` | 2 | |
| `b_log` | 1 | b_log |
| `special_mock` | 1 | f_special_promoted |

> **结论**：修改 `u_string` 或 `u_list_assoc` 影响几乎所有 TB（22/16 个）。修改单个后端模块（如 `b_log`）仅影响对应 TB（1 个）。前端 TB 全部依赖 `tb_util`（mock 桩层）。
