# P-026：V1.1.0 首批内置插件精简为 2 个（Debug Panel + Setup Manager）

- **编号**：P-026
- **状态**：待处理
- **当前责任人**：主设计
- **目标版本**：`V1.1.0`
- **优先级**：P1
- **关联 Spec**：`SPEC-2026-12-29-r11`（本卡不改 Spec）
- **平台口径**：仅需验证 **IC618**（不需要 IC231）。
- **核心验证约束**：**核心代码（`src/frontend/*`、`src/backend/*`、`src/utils/*`）与 `tools/wsl/build.py` 零改动**，仅靠目录文件增删与 `build.py` 重编即完成内置插件数量调整。

---

## 1. 必须完成的改动清单

### 1.1 调整内置插件与外部示例插件目录
1. **`src/builtin_plugins/` 仅保留 2 个内置插件**：
   - `src/builtin_plugins/GLT_debug_tools.il`（`Debug Panel`）
   - `src/builtin_plugins/GLT_setup_manager.il`（`Setup Manager`）
2. **将另外 2 个示例插件迁回 `src/plugins/`（不打包进单文件，作为独立外部插件示例）**：
   - `git mv src/builtin_plugins/GLT_extract_connectivity.il src/plugins/GLT_extract_connectivity.il`：恢复文件末尾独立的 `GLT_addMenuItem("connectivity" ?callback 'GLT_extConn_openForm ?parent "/Extract/")` 自注册（**保留** `P-024` 已完成的去除内部 `GLTi_*` 依赖清理）；
   - `git mv src/builtin_plugins/GLT_lib_swap.il src/plugins/GLT_lib_swap.il`：恢复文件末尾独立的 `GLT_litePlugin("Lib Swap A->B" ... "/Tools/")` 自注册。

### 1.2 重编单文件发布物
- 执行 `python3 tools/wsl/build.py`，确认输出为 **20 core + 2 builtin files**（不再包含 `GLT_extract_connectivity` 与 `GLT_lib_swap`）。

### 1.3 同步测试与文档
1. 更新 `test/tb/plugins_tb.il`（及受影响的 TB/测试文档 `test/docs/tb_dependency_matrix.md`）：
   - `src/builtin_plugins/` 2 个内置插件验证零自启 + `enable`/`disable`；
   - `src/plugins/` 2 个外部示例插件验证独立 `load` 自注册与业务功能；
2. 同步更新 `README.md`、`report/CHANGELOG.md`（`V1.1.0` 章节）、`report/GL_Tools_用户手册.md`、`report/第三方插件开发指南.md`、`report/轻量化插件开发指南.md` 中对“内置插件列表（2 个：Debug Panel、Setup Manager）”与“外部示例插件目录（`src/plugins/`）”的描述，确保全仓零失效相对链接。

---

## 2. 验收标准

1. `git diff bea1559b -- src/frontend src/backend src/utils tools/wsl/build.py` 为空（0 行改动）；
2. `release/GL_Tools.il` 自动装配为 20 core + 2 builtin；零参 `GLT_init()` 后 `GLTv_builtinPlugins` 恰好为 2 项（`debugTools`、`setupManager`），默认均为 `nil`、菜单 0 插件项、`VBGLStatusHook` 未绑定；
3. `python3 tools/check_spec.py`、`python3 tools/ftp/lint.py src`、`python3 tools/ftp/lint.py test/tb` 全绿 0 告警；
4. **IC618** 全量 21 TB 模块 100% PASS + 发布态冒烟确认 2 个内置插件启停闭环；
5. 推送 `main` 并归档本卡，**暂不打 `v1.1.0` tag**，等待总设计复核。
