# P-024：声明式内置插件机制与首批 4 个内置插件整合（V1.1.0）

- **编号**：P-024
- **状态**：已关闭
- **当前责任人**：销卡侧
- **目标版本**：`V1.1.0`
- **优先级**：P1
- **关联 Spec**：`SPEC-2026-12-29-r11`
- **平台口径**：仅需验证 **IC618**（不需要 IC231）。
- **开发铁律**：减法优先、核心零硬编码、打包零自启——以后新增/更新内置插件只需往 `src/builtin_plugins/` 放文件并重编，核心代码一行不用改。

---

## 1. 目标与总体设计

为 GL_Tools 引入声明式内置插件机制（见 `SPEC-2026-12-29-r11` 各规范章节）：
- 所有随单文件装配体打包的内置插件统一放在 `src/builtin_plugins/*.il`；
- 打包进 `release/GL_Tools.il` 的任何内置插件**绝不默认启动**（加载时仅登记元数据，不挂菜单、不建表单、不读注册表、不挂运行期钩子）；
- 全部内置插件**默认关闭（`nil`）**，在 `Page 1 — Basic Config` 底部的 `Built-in Plugins` 动态勾选框组中按需启停；
- 持久化直接复用通用 KV 引擎（`builtinPlugins` 键），`b_persistence.il` 零改动。

---

## 2. 必须完成的任务清单

### 2.1 新增内置插件调度模块 `src/frontend/f_builtin_plugins.il`
1. 在 `src/frontend/f_globals.il` 中集中声明运行期状态：
   - `GLTv_builtinPlugins`：有序元数据列表，每项为 `((key sym) (label str) (enableFn sym) (disableFn sym-or-nil))`；
   - `GLTv_builtinActive`：当前已激活的内置插件列表，每项为 `(key menuIdsList)`。
2. 实现公开 API `GLT_registerBuiltinPlugin(key label enableFn @optional disableFn)`：
   - 校验：`key` 为非 `nil` 符号、`label` 为非空字符串、`enableFn` 为非 `nil` 符号（`disableFn` 可选为 `nil` 或符号），非法时返回 `(nil "<reason>")`；
   - 合法时按 `key` 去重（已存在则原位更新元数据，不存在则追加），返回 `(t "")`；
   - **严格禁止**在登记阶段调用 `enableFn`、修改菜单或写盘。
3. 实现内部同步辅助过程：
   - `GLTf_builtinConfigMap(config)`：从 `config` 的 `builtinPlugins` 键读取开关表（缺省 `nil`，所有未列出的 `key` 均视为 `nil`）；
   - `GLTf_syncBuiltinPlugins(config)`：按 `GLTv_builtinPlugins` 声明顺序与 `GLTv_builtinActive` 做差量同步：
     - 目标为 `t` 且未激活 → 在 `errset` 保护下调用 `funcall(enableFn)`，将返回值规范化为 `id` 字符串列表（单个字符串包成单元素列表，列表过滤出字符串，其它为 `nil`）记入 `GLTv_builtinActive`；调用失败记 `ERROR` 日志且不中断主流程；
     - 目标为 `nil` 且已激活 → 先对记录的全部菜单 `id` 调用 `GLT_removeMenuItem`，再在 `errset` 保护下调用 `disableFn`（若非 `nil`），从 `GLTv_builtinActive` 移除；
     - 状态未变化 → 跳过不重复触发。
   - 在 `GLT_init()` 加载配置后（`GLTf_rebuildMenu` 之前）以及配置窗口 Submit 更新 `GLTv_config` 后（`GLTf_rebuildMenu` 之前）调用 `GLTf_syncBuiltinPlugins(GLTv_config)`。

### 2.2 `Page 1 — Basic Config` 动态渲染 `Built-in Plugins` 勾选组
1. 在 `src/frontend/f_basic_config.il` 与 `src/frontend/f_window_lifecycle.il` 中，于 Page 1 底部新增 `Built-in Plugins` 区块（若 `GLTv_builtinPlugins` 为空则安全跳过）；
2. 遍历 `GLTv_builtinPlugins` 动态创建勾选框（建议两列紧凑排版，如 4 个插件占 2 行，确保 IC618 窗口高度充足、无裁切重叠），**严禁在前端硬编码任何具体内置插件的 `key` 或 `label`**；
3. 表单生命周期完整接入：
   - 打开/回填：按 `GLTf_builtinConfigMap(config)` 回填各勾选框（缺省 `nil`）；
   - 采集（Submit）：采集为 `((key bool) ...)` 写入 `builtinPlugins` 键并触发 `GLTf_syncBuiltinPlugins`；
   - `Defaults`：全部内置插件勾选框置为 `nil`（不改内存与磁盘，Submit 后生效）；
   - `Cancel`：不改生效状态与菜单，完整回滚至开窗快照。

### 2.3 构建脚本自动打包 `src/builtin_plugins/*.il`
1. 更新 `tools/wsl/build.py`：
   - 在核心 `ORDER` 中适当位置加入 `frontend/f_builtin_plugins.il`（在 `f_ext_interface.il` 之后、`f_basic_config.il` / `f_window_lifecycle.il` / `f_bootstrap.il` 之前）；
   - 核心文件拼装完毕后，自动扫描 `src/builtin_plugins/*.il`（按文件名升序排序），依次拼入 `release/GL_Tools.il`（位于 `INIT_BLOCK` 之前）；
   - 以后增删 `src/builtin_plugins/` 下的文件无需修改 `build.py` 的 `ORDER`。

### 2.4 整合首批 4 个内置插件（统一收口至 `src/builtin_plugins/`）
1. **`src/builtin_plugins/GLT_setup_manager.il`**：已随本包预置（v37，含 `GLT_setupMgr_enable` / `GLT_setupMgr_disable` 与 `GLT_registerBuiltinPlugin`）；请用 `lint.py` 检查并确保在 IC618 装载零告警；
2. **迁移 `src/plugins/` 下既有 3 个插件至 `src/builtin_plugins/`**（使用 `git mv` 避免重复副本，空目录 `src/plugins/` 移除）：
   - `GLT_debug_tools.il`：将末尾顶层 `GLT_addMenuItem("debug panel" ...)` 改为 `GLT_debugTools_enable` + `GLT_registerBuiltinPlugin('debugTools "Debug Panel" 'GLT_debugTools_enable)`；
   - `GLT_extract_connectivity.il`：将末尾顶层 `GLT_addMenuItem("connectivity" ...)` 改为 `GLT_extConn_enable` + `GLT_registerBuiltinPlugin('extractConn "Extract Connectivity" 'GLT_extConn_enable)`；顺手把 `GLT_extConn_defaultOutPath` 中的内部调用 `GLTi_strTrim` 替换为原生 SKILL 字符串裁剪，严守插件零依赖 `GLTi_*` 规范；
   - `GLT_lib_swap.il`：将末尾顶层 `GLT_litePlugin("Lib Swap A->B" ...)` 改为 `GLT_libSwap_enable` + `GLT_registerBuiltinPlugin('libSwap "Lib Swap A->B" 'GLT_libSwap_enable)`。
3. **验证零自启**：加载 `release/GL_Tools.il` 后，在未启用任何内置插件的情况下，`GLTv_registry` 中 `plugins` 栏为空、`VBGLStatusHook` 未被设置、CIW 无插件加载刷屏。

### 2.5 版本号升至 `V1.1.0`、文档与测试同步
1. 版本常量与文档同步升级至 **`V1.1.0`**（`GLTv_version`、内置插件版本常量、`README.md`、`report/CHANGELOG.md` 新增 `V1.1.0` 章节、`report/GL_Tools_用户手册.md`、`report/第三方插件开发指南.md`、`report/轻量化插件开发指南.md` 同步更新 `SPEC-2026-12-29-r11` 与 `src/builtin_plugins/` 说明）；
2. 重新装配 `release/GL_Tools.il`；
3. 新增单元测试 `test/tb/f_builtin_plugins_tb.il` 并更新受影响的 TB（如 `plugins_tb.il`、`f_window_lifecycle_tb.il` 等），全面覆盖：
   - 登记校验、重复 `key` 幂等、零自启保证；
   - `GLT_init` 按 `builtinPlugins` 配置启停、默认全关；
   - 差量同步（开→关卸载菜单与调 `disableFn`，关→开激活，已开不重复调用，`enableFn` 异常隔离）；
   - 配置窗 `Defaults` 全关、`Cancel` 回滚、`OK`/`Apply` 落盘与菜单同步；
   - 4 个内置插件各自的 `enable` / `disable` 闭环。

---

## 3. 验收标准

1. `python3 tools/check_spec.py`、`python3 tools/ftp/lint.py src`、`python3 tools/ftp/lint.py test/tb` 全绿 0 告警；
2. `release/GL_Tools.il` 自动包含核心模块 + 4 个 `src/builtin_plugins/*.il`；零参 `GLT_init()` 启动后默认 0 个内置插件菜单项、`VBGLStatusHook` 未被污染；
3. **IC618** 全量 TB 模块 100% PASS；
4. **IC618 实机人手点击 E2E 冒烟（基于单文件 `release/GL_Tools.il`）**：
   - 打开配置窗 Page 1，`Built-in Plugins` 4 个勾选框清晰可见无裁切、默认全未勾选；
   - 勾选部分内置插件后点 `Cancel`，菜单无新增、重开窗口仍为未勾选；
   - 勾选 `Debug Panel` + `Setup Manager` 等后点 `OK`，CIW 菜单立即出现对应项且点击可正常打开表单；
   - 取消勾选后点 `OK`，对应菜单项从 CIW 菜单干净消失；
5. 推送 `main` 并归档本卡，**暂不自行打 `v1.1.0` tag**，等待总设计独立复核。

---

## 4. 流转记录

- **2026-12-30（总指挥 / Spec 设计）**：随 `SPEC-2026-12-29-r11` 建卡指派 `主设计`；完成声明式内置插件与发布物同步后交 `主测试`。
- **2026-12-30（主设计）**：r11 改造完成并交 `主测试`（仅 IC618，未自行打 `v1.1.0` tag）：
  - 新增 `f_builtin_plugins.il`：公开 `GLT_registerBuiltinPlugin`、配置映射、`errset` 隔离的声明式差量同步；`f_globals` 声明 `GLTv_builtinPlugins` / `GLTv_builtinActive`；`GLT_init` 与窗口 Submit 均在 `GLTf_rebuildMenu` 前同步内置插件。
  - Basic Config 页新增完全由元数据驱动的 `Built-in Plugins` 两列紧凑勾选组：填表回填、Defaults 全关、Cancel 回滚、Submit 采集 `builtinPlugins` 并差量同步菜单；核心 UI 无任何内置插件硬编码。
  - `tools/wsl/build.py` 自动按文件名升序打包 `src/builtin_plugins/*.il`；`src/plugins/` 旧目录删除，3 个既有插件迁移至 `src/builtin_plugins/`；Debug Panel、Extract Connectivity、Lib Swap A->B、Setup Manager 均改为 `enableFn` + 结尾 `GLT_registerBuiltinPlugin` 登记，加载零菜单、零钩子、零刷屏；extract 默认输出路径去除内部 `GLTi_*` 依赖。
  - 版本升级 `V1.1.0`（主程序 + 4 个内置插件常量），README、CHANGELOG、用户手册、第三方插件开发指南、轻量化插件开发指南同步 `SPEC-2026-12-29-r11` 与 `src/builtin_plugins/`/`Built-in Plugins` 说明。
  - 新增 `test/tb/f_builtin_plugins_tb.il` 并扩展 `plugins_tb`、`f_window_lifecycle_tb`、`f_bootstrap_tb`；测试运行脚本加入第 21 个模块。验证（仅 IC618）：**1828 PASS / 0 FAIL**（26 个预期 CIW 错误）；`tools/check_spec.py` 通过；`tools/ftp/lint.py src`（24 files）/ `test/tb`（25 files）均 0 issues；`release/GL_Tools.il` 自动装配 20 core + 4 builtin 共 7792 行并同步。
  - Release 单文件冒烟：`GLT_init()` 后 `GLTv_builtinPlugins` 长度 4、`plugins` 菜单 0 项、`VBGLStatusHook` 未绑定、Page 1 动态字段 5 个；启用 Setup Manager + Debug Panel 后 active=2 且 `VBGLStatusHook='GLT_setupMgr_refresh`；关闭后 active=nil 且钩子清理。人工点击 E2E 场景待主测试在 IC618 上复核。

## 5. 主测试复验记录（2026-12-30，IC618）

- **最终产物**：`release/GL_Tools.il` 由 20 core + 4 `src/builtin_plugins/*.il` 自动装配，共 7792 行，SHA256 `d4c2e4c11ce1b010725ba1202e09c34dcc04bfdea0d27ec5cc4987751fa50796`；与源码重编一致，远端测试环境哈希一致。
- **静态/洁净度审查**：`src/` 核心层无 4 个内置插件的 key/label 硬编码；旧 `src/plugins/` 目录已删除，仅保留 `src/builtin_plugins/` 下 4 个插件；`build.py` 自动按文件名升序打包，无插件名硬编码；`GLT_extract_connectivity` 插件默认输出路径不再依赖 `GLTi_*`；内置插件顶层仅 `GLT_registerBuiltinPlugin`，未发现补丁式兼容分支/死代码。活跃测试文档中仍存在 20 模块与旧 `src/plugins/*.il` 引用，已按洁净度要求另报 **P-025**，不影响本卡生产代码与 E2E 结论。
- **零自启**：最终 release 零参 `GLT_init()` 后 `GLTv_builtinPlugins` 元数据为 4 项（Debug Panel / Extract Connectivity / Lib Swap A->B / Setup Manager），`GLTv_builtinActive=nil`、`GLTv_registry.menuItems.plugins=nil`、`VBGLStatusHook` 未绑定；Page 1 的 4 个动态勾选框默认全部 `nil`。
- **Cancel 回滚**：人工勾选 `Debug Panel` + `Setup Manager` 后点击 Cancel，菜单与 hook 无新增；重新打开配置窗 4 个勾选框仍全部未勾选。
- **启用与表单打开**：人工勾选全部 4 项并点击 OK 后，`GLTv_builtinActive` 记录 4 个插件及其菜单 id，CIW 菜单立即出现 Debug Panel / Extract / Tools 项；真实点击 Debug Panel、Extract Connectivity、Lib Swap A->B、Setup Manager 均成功打开对应表单（Setup Manager 启用后 `VBGLStatusHook=GLT_setupMgr_refresh`）。
- **关闭清理**：取消勾选全部 4 项并点击 OK 后 `GLTv_builtinActive=nil`、`VBGLStatusHook=nil`，实际渲染的 CIW 菜单仅剩 `config`（内部空父节点不渲染）；磁盘配置 `builtinPlugins` 四项均为 `nil`。
- **回归**：`tools/check_spec.py` PASS（`SPEC-2026-12-29-r11`）；`tools/ftp/lint.py src` 24 文件 0 issues，`test/tb` 25 文件 0 issues；IC618 全量 **21 个 TB 模块 1828 PASS / 0 FAIL**（26 个预期 CIW 错误）。
- **版本/发布约束**：主程序与 4 个内置插件版本常量均为 `V1.1.0`，README / CHANGELOG / 三份正式手册已更新；未创建 `v1.1.0` tag（当前 tag 仅 `v1.0.0` / `v1.0.1`）。临时 `/tmp/p024*` 与 IC618 会话已清理；`git status` 干净。本卡转 `销卡侧`，待总设计独立复核后发 tag。

## 6. 销卡记录（销卡侧 · 2026-12-30）

**复核结论：通过，准予销卡归档。**

1. **规范**：实现与 `SPEC-2026-12-29-r11` 一致；`python tools/check_spec.py` 通过（52 条相对链接、27 处跨文档章节引用）。
2. **代码洁净度（一票否决项）**：`f_builtin_plugins.il` 为声明式登记与差量调度，`f_basic_config.il` / `f_window_lifecycle.il` 的动态字段与 `tools/wsl/build.py` 按目录排序自动发现 `src/builtin_plugins/*.il` 均无具体插件 key/label 硬编码；4 个内置插件顶层均仅调用 `GLT_registerBuiltinPlugin` 登记，无自动菜单、配置读取或运行期钩子；旧 `src/plugins/` 目录已删除且无重复副本；extract 插件无 `GLTi_*` 依赖。未发现补丁式兼容分支或死别名。
3. **产物与回归**：`release/GL_Tools.il` 由 20 个核心文件 + 4 个内置插件自动装配，当前按源码重算结果与产物完全一致（构建计数 7792 行，SHA256 `d4c2e4c1…0796`）；复核 21 个模块日志按 `[PASS]` 行合计 **1828 PASS / 0 FAIL**，26 条 CIW 错误均为预期；`lint.py src`（24 文件）/`test/tb`（25 文件）0 告警。零参 `GLT_init()` 默认零菜单/零钩子、Page 1 动态勾选框、Cancel 回滚、OK 启用/关闭清理与 4 个内置插件表单按主测试 IC618 复验记录通过。
4. **版本与文档**：主程序与 4 个内置插件版本常量均为 `V1.1.0`；README、`report/CHANGELOG.md`（V1.1.0 章节）、用户手册与两份插件指南已对齐 r11 与 `src/builtin_plugins/`；当前 tag 仅 `v1.0.0` / `v1.0.1`，未创建 `v1.1.0`。
5. **归档**：卡片移入 `test/bugs/已关闭/`，`test/bugs/README.md` 当前卡索引已同步。
