# P-026：V1.1.0 首批内置插件精简为 2 个（Debug Panel + Setup Manager）

- **编号**：P-026
- **状态**：已关闭
- **当前责任人**：销卡侧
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

---

## 3. 流转记录

- **2026-12-30（总指挥 / Spec 设计）**：建卡指派 `主设计`，要求仅通过目录文件增删与 `build.py` 重编把首批内置插件精简为 2 个，核心代码与 `build.py` 零改动。
- **2026-12-30（主设计）**：完成精简并交 `主测试`（仅 IC618，未自行打 `v1.1.0` tag）：
  - `src/builtin_plugins/` 仅保留 `GLT_debug_tools.il`、`GLT_setup_manager.il`；`GLT_extract_connectivity.il`、`GLT_lib_swap.il` 迁回 `src/plugins/`，恢复末尾 `GLT_addMenuItem` / `GLT_litePlugin` 独立自注册；保留 P-024 的 extract 零 `GLTi_*` 清理。
  - 核心代码与 `tools/wsl/build.py` 零改动：与 `bea1559b` 对照 `git diff --name-only -- src/frontend src/backend src/utils tools/wsl/build.py` 为空；`release/GL_Tools.il` 重编为 **20 core + 2 builtin**、7256 行并同步。
  - 更新 `plugins_tb`（2 个内置零自启/启停 + 2 个外部示例独立自注册与业务回归）、`f_builtin_plugins_tb`（2 个内置启停闭环、Page 1 动态三字段）、`test/docs/tb_dependency_matrix.md` 及 README/CHANGELOG/三份正式手册的插件列表与 `src/plugins/` 说明。
  - 验证（仅 IC618）：21 个 TB 模块 **1831 PASS / 0 FAIL**（26 个预期 CIW 错误）；`tools/check_spec.py` 通过；`tools/ftp/lint.py src`（24 files）/ `test/tb`（25 files）均 0 issues；README/手册/测试文档相对链接 0 断链；`TBS` 21 = 矩阵 21。
  - Release 单文件冒烟：`GLT_init()` 后元数据 2 项（`debugTools`、`setupManager`）、插件菜单 0 项、`VBGLStatusHook` 未绑定、Page 1 动态字段 3 个；启用两者后 active=2 且钩子安装，关闭后 active=nil、钩子清理；随后加载两个外部示例插件均独立自注册成功。

## 4. 主测试复验记录（2026-12-30，IC618）

- **最终产物**：`release/GL_Tools.il` 由 20 core + 2 builtin 自动装配，共 7256 行，SHA256 `017d522d166044140d4d3be5f7a291b7d940850d8249fa286f475e38e6ceffaa`；与源码重编一致，远端测试环境哈希一致。
- **核心零改动**：`git diff --name-only bea1559b -- src/frontend src/backend src/utils tools/wsl/build.py` 为空（0 文件）；仅插件文件迁移与构建重编改变内置数量。
- **插件目录与洁净度**：`src/builtin_plugins/` 仅剩 `GLT_debug_tools.il`、`GLT_setup_manager.il`；`src/plugins/` 仅含 `GLT_extract_connectivity.il`、`GLT_lib_swap.il`；外部插件末尾恢复独立 `GLT_addMenuItem` / `GLT_litePlugin` 自注册，无 `enable`/`disable` 内置残留或旧内置注释；extract 保留零 `GLTi_*` 依赖清理；内置/外部目录与文档说明一致。
- **回归**：`python tools/check_spec.py` PASS；`tools/ftp/lint.py src` 24 文件 0 issues，`test/tb` 25 文件 0 issues；IC618 全量 **21 个 TB 模块 1831 PASS / 0 FAIL**（26 个预期 CIW 错误）；`TBS` 21 = 依赖矩阵 21。
- **发布态冒烟**：`GLT_init()` 后 `GLTv_builtinPlugins` 元数据恰好为 2 项（`debugTools` / `setupManager`），`GLTv_builtinActive=nil`、插件菜单 0 项、`VBGLStatusHook` 未绑定、Page 1 动态字段 3 个；启用两者后 active=2、菜单注册与 `VBGLStatusHook=GLT_setupMgr_refresh` 正常，关闭后 active=nil、hook=nil；独立加载两个 `src/plugins/` 外部示例均自注册成功（Extract > connectivity、Tools > Lib Swap A->B）。
- **文档/约束**：README 与三份正式手册明确 2 个内置插件与 `src/plugins/` 外部示例；README、手册、test/README、test/docs 相对链接共 23 条、0 失效；活跃文档无旧 4 插件或旧内置路径引用。未创建 `v1.1.0` tag（当前 tag 仅 `v1.0.0` / `v1.0.1`）；临时 `/tmp/p026*` 已清理；`git status` 干净。本卡转 `销卡侧`，推送 `main` 待总设计复核。

## 5. 销卡记录（销卡侧 · 2026-12-30）

**复核结论：通过，准予销卡归档。**

1. **核心零改动**：`git diff --name-only bea1559b -- src/frontend src/backend src/utils tools/wsl/build.py` 为空，核心代码与装配脚本未改；内置插件数量调整仅通过 `src/builtin_plugins/` 与 `src/plugins/` 文件迁移及重编完成。
2. **目录与代码洁净度（一票否决项）**：`src/builtin_plugins/` 仅含 `GLT_debug_tools.il`、`GLT_setup_manager.il`；`src/plugins/` 仅含 `GLT_extract_connectivity.il`、`GLT_lib_swap.il`。两个外部示例已恢复文件末尾独立 `GLT_addMenuItem` / `GLT_litePlugin` 自注册，无 `GLT_registerBuiltinPlugin`、`enable`/`disable` 内置残留；两个内置插件顶层仅调用 `GLT_registerBuiltinPlugin`；extract 仍无 `GLTi_*` 依赖。未发现补丁式兼容分支或旧内置路径残留。
3. **产物与回归**：`release/GL_Tools.il` 自动装配为 20 个核心文件 + 2 个内置插件，当前按源码重算与产物一致（构建计数 7256 行，SHA256 `017d522d…ffaa`）；复核 21 个模块日志按 `[PASS]` 行合计 **1831 PASS / 0 FAIL**，26 条 CIW 错误均为预期；`lint.py src`（24 文件）/ `test/tb`（25 文件）0 告警；`python tools/check_spec.py` PASS（52 条相对链接、27 处跨文档引用）。
4. **文档与约束**：README、`report/CHANGELOG.md`（V1.1.0 章节）、用户手册、两份插件指南及 `test/README.md`、`test/docs/tb_dependency_matrix.md` 已同步 2 个内置插件与 `src/plugins/` 外部示例说明；`TBS` 21 项与依赖矩阵 21 行一致，活跃文档相对链接 23 条、0 失效；版本保持 `V1.1.0`，未创建 `v1.1.0` tag（当前仅 `v1.0.0` / `v1.0.1`）。发布态冒烟按主测试 IC618 复验记录通过（2 个内置插件默认关闭/启停闭环、2 个外部示例独立自注册）。
5. **归档**：卡片移入 `test/bugs/已关闭/`，`test/bugs/README.md` 当前卡索引已同步。
