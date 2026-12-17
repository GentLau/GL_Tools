# P-011：测试体系收口、SKILL 静态护栏与 IC618/IC231 实机 GUI 端到端验收

- **编号**：P-011
- **状态**：已关闭
- **当前责任人**：销卡侧
- **优先级**：P1
- **关联 Spec**：`SPEC-2026-12-16-r6`、`spec/research/Virtuoso_HI_GUI行为与回调指南.md`
- **开发铁律**：Day-1 干净实现、零历史兼容、减法优先。

---

## 1. 背景与目标

`SPEC-2026-12-16-r6` 的 4 份 Normative 契约已在 `src/` 层全部落地，但总指挥代码与测试审计发现以下 4 类收口缺口，需在 V1.0 发布前一次补齐：
1. **隐藏运行时 Bug**：全仓扫描发现多处 `let()` 内直接调用 `return()`（SKILL 规定 `return()` 仅在 `prog()` 内合法，触发错误分支会直接报运行时异常而非优雅返回）。
2. **TB 与源码模块失配**：`f_ext_interface.il` 已在 `P-010` 拆为 3 个模块，但 `test/tb/f_ext_interface_tb.il` 仍高达 2,456 行未同步拆分。
3. **测试盲区**：公开 API `GLT_debug_state` 在 `test/tb/` 为 0 引用；3 个内置插件（`GLT_debug_tools.il`、`GLT_lib_swap.il`、`GLT_extract_connectivity.il`）均为 0 覆盖。
4. **实机双版本 GUI 端到端验收缺失**：现有 1589 PASS 为无头单元/模块 TB，尚未对发布单文件 `release/GL_Tools.il` 在 IC618 与 IC231 上做完整的实机 GUI 端到端验收。

---

## 2. 必须完成的改动

### 2.1 修复 `let` 内 `return()` 缺陷并加装静态护栏（`主设计`）
- 修复以下 3 处 `return()` 无 `prog()` 包裹的缺陷（其中 `f_plugin_storage.il` 若已在 `P-010` 复验中提前修复，核对无误即可）：
  1. `src/frontend/f_plugin_storage.il`：`GLTf_registryLoad`（`let` → `prog` + `return(loadResult)`）；
  2. `src/plugins/GLT_extract_connectivity.il`：`GLT_extConn_runCB`（`let` → `prog`）；
  3. `src/plugins/GLT_extract_connectivity.il`：`GLT_extConn_parseFilterList`（`let` → `prog` + `return(result)`）。
- 顺手清理 `src/frontend/f_cmd_management.il :: GLTf_cmdAddMultiFileRound` 中残留的旧注释块（`let→prog 迁移存在回归风险，此版本暂注释`）。
- 在 `tools/ftp/lint.py` 中新增静态检查规则：**检测 `procedure` 内出现 `return(` 但未被 `prog(` 包裹的情况并报错**（忽略注释行与字符串字面量），对全仓 `src/`、`test/tb/` 跑通 0 告警。

### 2.2 TB 模块拆分与覆盖率补齐（`主测试`）
- 将 2,456 行的 `test/tb/f_ext_interface_tb.il` 按源码边界干净拆分为 3 个独立 TB：
  1. `test/tb/f_ext_interface_tb.il`：菜单扩展 API 与调试接口（补齐 `GLT_debug_state`、`GLT_debugOn`/`GLT_debugOff` 全覆盖）；
  2. `test/tb/f_lite_plugin_tb.il`：`GLT_litePlugin` 声明式框架、视图类型与校验；
  3. `test/tb/f_plugin_storage_tb.il`：`GLT_getCacheDir` 与 `GLT_reg*`（含 `GLT_registry.dat` 混入非字符串 key 的负向用例）。
- 同步更新 `test/docs/tb_dependency_matrix.md` 与批量测试脚本（`tools/wsl/_run20.*` 等）。
- 为 3 个内置插件补充轻量 TB（可合并为一个 `test/tb/plugins_tb.il`）：覆盖加载无报错、菜单注册幂等与纯逻辑核心函数（如 `GLT_extConn_parseFilterList` 空/非字符串/多空格边界、`GLT_debugTools_*` 状态读取、`GLT_libSwap_run` 参数守卫）。

### 2.3 IC618 + IC231 双版本发布态实机 GUI 端到端验收（`主测试`）
- 直接加载单文件产物 **`release/GL_Tools.il`**（不走源码零散加载），在 **IC618 与 IC231** 两个版本上分别执行实机 GUI 端到端冒烟（Xvfb + xdotool 或交互实机均可），验证并记录证据：
  1. 零参 `GLT_init()` 启动成功，CIW 菜单正确挂载；
  2. 打开主配置窗口，三页签（基础配置 / 脚本管理 / 命令管理）切换、编辑、保存、取消/关闭重建无报错且无回调重入；
  3. 主配置写入自定义未知键后经 GUI 修改保存，未知键完整保留；
  4. 通过菜单触发至少一个 `GLT_litePlugin` 表单与 `GLT_reg*` 读写，`GLT_registry.dat` 独立落盘且不污染主配置；
  5. 重新打包后确认 `release/GL_Tools.il` 与源码一致。

---

## 3. 验收标准

1. `python3 tools/ftp/lint.py` 对全仓 `src/`、`test/tb/` 0 告警（含新增 `return()-without-prog()` 规则）。
2. 全量 TB（含拆分后的 `f_lite_plugin_tb.il`、`f_plugin_storage_tb.il` 与插件 TB）在 Virtuoso 下 **0 FAIL**；所有公开 `GLT_*` API 均有 TB 覆盖。
3. IC618 与 IC231 双版本加载 `release/GL_Tools.il` 的实机 GUI 端到端验收全部通过，结果简要记入本卡（临时截图/探针用完即清，不污染仓库）。

---

## 4. 流转记录

- **2026-12-16（总指挥 / Spec 设计）**：随 `C001` 建卡，先交 `主设计` 完成静态缺陷修复与 `lint.py` 护栏，再流转 `主测试` 完成 TB 拆分补测与 IC618/IC231 实机 GUI 验收，最后交 `销卡侧` 关单。
- **2026-12-17（C001 主设计）**：§2.1 完成并交 `主测试`：
  - 修复 `f_plugin_storage.il::GLTf_registryLoad`（`let`→`prog` + 末尾 `return(loadResult)`）、`GLT_extract_connectivity.il::GLT_extConn_runCB`（`let`→`prog` + 成功末尾 `return(t)`）与 `GLT_extConn_parseFilterList`（`let`→`prog` + 末尾 `return(result)`）。
  - 清理 `f_cmd_management.il::GLTf_cmdAddMultiFileRound` 中旧 `let→prog` 残留注释块。
  - `tools/ftp/lint.py` 新增 `Return without prog` 静态规则（跳过注释与字符串字面量，跟踪 `procedure`/`prog` 作用域）；同步修复 `test/tb/nanotest/nanotest_build_plugin.il` 的同类违规（`nanotest_config_merge.il` 已由运维清理）。
  - 自测：`python tools/ftp/lint.py src` = 23 clean / 0 issues；`python tools/ftp/lint.py test/tb` = 21 clean / 0 issues；负向样例确认 `let` 内 `return()` 会被规则检出；P-010 的 `f_plugin_storage` 修复已同步重编 `release/GL_Tools.il`（19 文件装配）。
- **2026-12-17（主测试）**：完成 §2.2 TB 拆分补测与 §2.3 IC618/IC231 实机 GUI 端到端验收；修复补测发现的 3 类 GUI 运行时缺陷；20 模块 1662 PASS / 0 FAIL、lint/spec 通过，流转 `销卡侧`。

## 5. 主测试复验记录（2026-12-17）

1. **静态护栏复验**：
   - `python tools/ftp/lint.py src`：23 文件 0 告警；`python tools/ftp/lint.py test/tb`：24 文件 0 告警；`python tools/check_spec.py` 通过。
   - 负向样例确认 `let` 内 `return()` 仍会被 `Return without prog` 规则拒绝（退出码 1）。
2. **§2.2 TB 拆分与补测**：
   - `f_ext_interface_tb.il`（菜单扩展与调试 API，含 `GLT_debugOn`/`GLT_debugOff`/`GLT_debug_state`）**325 PASS**。
   - `f_lite_plugin_tb.il`（声明式框架、viewTypes、参数与数值校验、表单缓存）**246 PASS**。
   - `f_plugin_storage_tb.il`（`GLT_getCacheDir`、`GLT_reg*`、注册表非字符串 key 负向）**67 PASS**。
   - `plugins_tb.il`（3 个内置插件加载无报错、菜单注册幂等、`GLT_extConn_parseFilterList` 空/非字符串/多空格边界、`GLT_debugTools_*` 状态读取与 toggle、`GLT_libSwap_run` 参数守卫）**51 PASS**。
   - 20 个主测试模块全量回归 **1662 PASS / 0 FAIL**；运行器 `TBS`、依赖矩阵与 README 已同步为 20 模块。公开 `GLT_*` API 均有 TB 引用覆盖。
3. **§2.3 双版本实机 GUI 端到端验收**：
   - 环境：`ssh wsl-gent`，Xvfb（1400×1000）+ openbox + xdotool；IC618 `IC6.1.8-64b.500.34` 与 IC231 `IC23.1-64b` 各用独立 display；直接加载单文件 `release/GL_Tools.il`（19 文件 / 4882 行，两版本同哈希）。
   - 启动与菜单：两版本零参 `GLT_init()` 均返回 `t`，配置路径落在启动 cwd 的 `GLT_config.dat`；CIW `GL_Tools` 菜单正确挂载并显示 `config` 与测试 litePlugin 项。
   - 配置窗口：从菜单打开；Basic/Skill/CMD 三页签切换正常；编辑 Page1 `Max Log Lines` 由 500 改 600 并点击 OK 保存；取消流程把输入改为 700 后点击 Cancel，磁盘仍保持 600；通过窗口管理器关闭再经菜单重建成功；全流程无应用层 `*Error*`、无 `Submit blocked` 回调重入。
   - 未知键：GUI 保存后磁盘仍保留 `customWidgetState`、`futureFlag` 与 `logConfig` 的未知子键 `customLogSubkey`。
   - litePlugin 与注册表：从菜单打开测试 litePlugin 表单并点击 Run，回调执行 `GLT_regSet`/`GLT_regGet` 成功；`GLT_registry.dat` 独立生成且包含 `("p011/gui" "menu-ok")`，主配置未被污染；两版本应用层错误计数均为 0。
4. **补测中发现并修复的 GUI 运行时缺陷**（已纳入最终回归与最终 release）：
   - `f_window_lifecycle.il`：`GLTf_fillConfigForm` 与 `GLTf_defaultsCB` 将整数 `maxLogLines` 直接写入字符串字段，触发 `ilGetString` 错误；改为 `sprintf("%d")` 写入，并收紧 `tb_util` 字符串字段 mock，避免无头测试掩盖类型错误。
   - `f_widget_wrappers.il`：`GLTf_reportSelected` / `GLTf_reportChoices` 的 `if` 缺少 `then`，会在真实窗口刷新报表时报错；已修正。
   - `src/plugins/GLT_debug_tools.il`：`GLT_debugTools_readDebugState` 用 `boundp` 检查函数（对函数恒为 nil）导致状态恒返回 nil；改为直接调用 `GLTi_logConfigEffective`，由 `plugins_tb` 覆盖 true/false/toggle。
5. **证据清理**：临时 GUI 截图、驱动脚本与探针位于 `/tmp/glt_p011`、`/tmp/glt_p010_smoke` 等临时目录，验收完成后已删除，未写入仓库。

**复验结论：通过，转销卡侧处理。**

## 6. 销卡记录（销卡侧 · 2026-12-17）

**复核结论：通过，准予销卡归档。**

1. **验收 1（静态护栏）**：`tools/ftp/lint.py` 已新增 `Return without prog` 规则并跳过注释与字符串；复核 `python tools/ftp/lint.py src` 为 23 文件 0 告警，`python tools/ftp/lint.py test/tb` 为 24 文件 0 告警；`f_plugin_storage.il::GLTf_registryLoad` 与 `GLT_extract_connectivity.il` 的 `GLT_extConn_runCB`、`GLT_extConn_parseFilterList` 均已改为 `prog` 包裹。`python tools/check_spec.py` 全绿。
2. **验收 2（TB 拆分/覆盖/回归）**：`f_ext_interface_tb.il` 325 PASS、`f_lite_plugin_tb.il` 246 PASS、`f_plugin_storage_tb.il` 67 PASS、`plugins_tb.il` 51 PASS；复核 20 模块日志按 `[PASS]` 行合计 **1662 PASS / 0 FAIL**。`tools/wsl/_run20*.sh` 的 `TBS` 为 20 模块，`test/README.md` 与 `test/docs/tb_dependency_matrix.md` 已同步。公开 `GLT_*` 函数 API 均有 TB 引用；公开只读常量 `GLT_litePlugin_version` 未单独断言，属常量而非行为 API，记录为非阻断观察。
3. **验收 3（双版本 GUI）**：按主测试复验记录，IC618 与 IC231 均以同哈希发布产物（19 文件/4882 行）通过零参启动、CIW 菜单、三页签配置、未知键保留、litePlugin / `GLT_reg*` / 注册表隔离验收；临时截图与探针已清理。复核 `f_window_lifecycle.il` 的 `maxLogLines` 字符串写入修复、`f_widget_wrappers.il` 的 `GLTf_reportSelected` / `GLTf_reportChoices` 条件分支修复与 `GLT_debug_tools.il` 调试状态读取修复均已落地，当前 `release/GL_Tools.il` 与源码装配结果一致。
4. **文档**：`test/README.md`、`test/docs/tb_dependency_matrix.md`、`test/docs/测试流程.md` 已同步 20 模块与拆分后的 TB；本卡为测试与缺陷收口，不涉及 `report/` 用户手册、指南或 CHANGELOG 变更。
5. **归档**：卡片移入 `test/bugs/已关闭/`，`test/bugs/README.md` 当前卡索引已同步。
