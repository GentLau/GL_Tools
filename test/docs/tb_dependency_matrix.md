# TB 依赖矩阵

> 当前主测试模块 17 个（清单见 `tools/wsl/_run20_ssh.sh` 的 `TBS`），每个 TB 独立启动 Virtuoso 运行。
> 源码依赖按各 TB 的 `loadi` 声明自动统计；前端 TB 在加载 `f_widget_wrappers` 后加载 `tb_util`（统一无头表单/对话框 mock）。

## 一、Utils（3）

| TB | 源码依赖 |
|:---|:---|
| `u_string_tb` | `u_string` |
| `u_path_tb` | `u_string`、`u_path` |
| `u_list_assoc_tb` | `u_list_assoc` |

## 二、Backend（5）

| TB | 源码依赖 | tb_util |
|:---|:---|:--:|
| `b_file_io_tb` | `u_string`、`u_path`、`u_list_assoc`、`b_file_io` | — |
| `b_log_tb` | `u_string`、`u_path`、`u_list_assoc`、`b_log` | — |
| `b_script_tb` | `u_string`、`u_path`、`u_list_assoc`、`b_file_io`、`b_log`、`b_script` | — |
| `b_persistence_tb` | `u_string`、`u_path`、`u_list_assoc`、`b_file_io`、`b_persistence` | — |
| `b_cmd_tb` | `u_string`、`u_path`、`u_list_assoc`、`b_file_io`、`b_log`、`b_cmd` | — |

## 三、Frontend（9）

| TB | 源码依赖 | tb_util |
|:---|:---|:--:|
| `f_basic_config_tb` | `u_string`、`u_path`、`u_list_assoc`、`b_file_io`、`b_log`、`f_widget_wrappers`、`f_basic_config` | ● |
| `f_basic_config_debug_tb` | 同 `f_basic_config_tb` + `f_globals` | ● |
| `f_skill_management_tb` | `u_string`、`u_path`、`u_list_assoc`、`b_file_io`、`b_log`、`b_script`、`f_globals`、`f_widget_wrappers`、`f_skill_management` | ● |
| `f_cmd_management_tb` | `u_string`、`u_path`、`u_list_assoc`、`b_file_io`、`b_log`、`b_cmd`、`f_globals`、`f_widget_wrappers`、`f_cmd_management` | ● |
| `f_window_lifecycle_tb` | `u_string`、`u_path`、`u_list_assoc`、`b_file_io`、`b_log`、`b_script`、`b_persistence`、`b_cmd`、`f_globals`、`f_widget_wrappers`、`f_basic_config`、`f_cmd_management`、`f_window_lifecycle` | ● |
| `f_bootstrap_tb` | `u_string`、`u_path`、`u_list_assoc`、`b_file_io`、`b_log`、`b_persistence`、`b_script`、`f_globals`、`f_bootstrap`、`f_menu` | ● |
| `f_ext_interface_tb` | `u_string`、`u_path`、`u_list_assoc`、`b_file_io`、`b_log`、`b_persistence`、`f_globals`、`f_ext_interface`、`f_lite_plugin`、`f_plugin_storage`、`f_menu` | ● |
| `f_menu_tb` | `u_string`、`u_path`、`u_list_assoc`、`b_file_io`、`b_log`、`f_globals`、`f_widget_wrappers`、`f_menu` | ● |
| `f_special_promoted_tb` | 前端全链路 + `special_mock`（见文件头 load 区） | ● |

## 说明

- `u_validation_tb`、`u_cmd_support_tb`、`u_persistence_codec_tb` 已删除：对应源码文件在 P-008 中内聚到 `f_window_lifecycle.il`、`b_cmd.il`、`b_persistence.il`，不再保留独立模块与旧壳。
- 前端表单交互统一经 `f_widget_wrappers` 通用 helper（`GLTf_fieldRead/Set/...`、`GLTf_report*`）；`tb_util` 只提供这些 helper 的无头 mock，不再存在逐字段包装桩。
