# P-008 · 主项目按 SPEC-2026-12-16-r5 执行“第一天干净设计”重构与减法收口

| 字段 | 值 |
|---|---|
| 级别 | P1 |
| 归属 | 主设计 |
| 当前责任人 | 销卡侧 |
| 状态 | 已关闭 |
| 位置 | src/frontend/、src/backend/、src/utils/、test/tb/、tools/ |
| 首报 | 2026-12-16 |
| 最近更新 | 2026-12-17 |

## 现象

项目确立了全工程（特别是主项目）最高开发铁律：**不留历史兼容、不做妥协（包括旧版配置格式、旧接口空壳参数与旧测试桩）、干净卫生实现（像第一天就是这样设计）、减法为主、严禁补丁式实现**。当前主项目源码存在位置元组编解码补丁、大量纯透传包装函数、重复目录/路径/hint 逻辑、4 处真实边界偏差以及双装配脚本漂移，需一次性治本重构收口。

## 复现步骤

1. 对照 `SPEC-2026-12-16-r5`（4 份 Normative Spec）核对 `src/` 全仓代码与 `tools/` 装配脚本。
2. 对照 `P-006` 调研报告中的重复代码与冗余包装清单。

## 证据

- `doc3 §3` 已将主配置条目升级为具名记录（磁盘与内存同构），旧位置元组与 `src/utils/u_persistence_codec.il` 不再需要。
- `doc4 §1/§2.1` 已移除 `GLT_addMenuItem` 与菜单节点中的空壳 `enabled` 字段。
- `P-006` 调研指出：`f_widget_wrappers.il` 存在 36+ 个纯字段路径单行透传包装（原仅因怕动旧 TB 桩而保留）；`b_file_io.il` 与 `b_persistence.il` 重复实现了递归建目录；存在多处父路径提取、hint 刷新与选中项映射重复、死函数与废弃回调注释；`tools/ftp/assemble.py` 与 `tools/wsl/build.py` 存在 ORDER 与尾部初始化块漂移。

## 根因与修复方向（总指挥实施指令）

请 `主设计`（装配脚本部分协同 `运维`）按以下 4 项直接做减法重构，**严禁打补丁，严禁为旧配置或旧测试桩留兼容分支**：

### 1. 主配置全面具名同构（直接消灭位置下标与编解码补丁）
- 将 `skillSourceDirs`、`skillScripts`、`cmdPresets` 在内存与磁盘上统一改为 `doc3 §3.1–§3.4` 具名记录（`((key val) ...)`），全仓消灭 `nth()` 魔法下标。
- **直接删除 `src/utils/u_persistence_codec.il`** 及其对应旧单测；写盘前仅在 `b_persistence.il` 过滤掉非落盘键（若有），不保留任何旧位置元组兼容代码。
- `b_persistence.il` 读盘缺失 `logConfig` 或其子键时自动按默认值补齐，防止日志能力失效。

### 2. 彻底剥离冗余代码与机械包装（大做减法）
- **砍掉空壳字段**：从 `GLT_addMenuItem` 签名、菜单节点结构及菜单构建逻辑中彻底删除未使用的 `enabled` 字段。
- **剥离 `f_widget_wrappers.il` 机械包装**：将 36+ 个仅做单行 `GLTv_windowForm->configTab->...->value` 读写的包装函数收口为极简的通用表单字段读写/使能 helper（仅保留确有复用价值的文件/对话框薄封装）；**不必迁就旧测试桩，同步精简/重写受影响的 TB 桩**。
- **合并重复工具与微型碎文件**：
  - 合并 `b_file_io.il` 与 `b_persistence.il` 重复的递归建目录逻辑与 3 处父路径提取逻辑（统一归口一处）；
  - 抽取 3 处重复路径 hint 刷新与 3 处列表选中项映射为公共前端 helper；
  - 删除 `b_cmd.il` 无引用死函数与各文件废弃回调注释块；
  - 评估单消费者的微型 `u_cmd_support.il`、`u_validation.il`，如合并进对应模块更干净则直接内聚删除碎文件（保持 `Frontend → Backend → Utils` 单向依赖不变）。
- **保留底线**：不得恢复字段级 `?callback` 失焦规范化（`P-006` 实机已证明在 HI 下会触发事件死循环），仍坚持 Submit 入口统一规范化。

### 3. 治本修复主项目 4 处真实边界偏差
- `f_window_lifecycle.il`：窗口重载 `cmdPresets` 改按 **`(name, path)` 组合键**合并 `executionCount` 与 `lastModifiedTime`，彻底替代原行下标合并。
- `b_script.il`：脚本加载失败透传真实 `errset` 错误信息，不再丢弃并硬编码 `"load failed"`。
- `b_cmd.il`：补齐命令模式 `pathConflict + overwrite` 返回分支（消除可能返回 `nil` 的漏洞）。
- 核对 `Move to Skill`、单行/多行 CMD 冲突与 `Run` 逻辑干净一致，无死分支。

### 4. 收口双装配入口（协同 `运维`）
- 将 `tools/ftp/assemble.py` 与 `tools/wsl/build.py` 收口为**单一装配源/统一文件顺序与尾部初始化块**，消除两处手动同步漂移；重新生成 `release/GL_Tools.il`。

## 验证要求（给 `主测试`）

1. **测试随新设计同步重构**：删除对已淘汰位置元组、`u_persistence_codec.il`、空壳 `enabled` 与已剥离机械包装函数的旧断言，改按 `SPEC-2026-12-16-r5` 行为契约与新具名结构编写干净用例。
2. **必测项**：
   - 具名配置文件往返读写（含缺失 `logConfig` 子键自动补齐、`skillScripts` 不落盘运行期状态）；
   - `cmdPresets` 增删/重排后窗口重载按 `(name, path)` 正确保留 `executionCount`/`mtime`（不串项）；
   - `b_script` 加载失败返回真实错误文本；`b_cmd` 命令模式 `pathConflict + overwrite` 返回结构化结果；
   - Virtuoso `-nographE` 全量 TB 回归 0 FAIL，外加单文件装配体 `release/GL_Tools.il` 加载与基本初始化冒烟通过。

## 验收清单

- [x] 主配置切换为 `doc3 §3` 具名结构，`u_persistence_codec.il` 已删除，无旧格式兼容残留
- [x] 空壳 `enabled`、死函数、重复建目录/hint 逻辑与冗余机械包装已剥离干净
- [x] 4 处边界偏差修复到位，双装配脚本已收口并重编 `release/GL_Tools.il`
- [x] `主测试` 按新设计完成 TB 同步更新与全量回归（0 FAIL）后转 `销卡侧` 关闭
- [x] `销卡侧` 完成销卡门禁复核并归档（2026-12-17）

## 实现与自测记录（主设计，2026-12-16）

- **具名同构**：`skillSourceDirs` / `skillScripts` / `cmdPresets` 在内存与磁盘统一为具名记录；删除 `u_persistence_codec.il`、`u_cmd_support.il`、`u_validation.il` 及对应旧 TB，功能分别内聚到 `b_persistence.il`、`b_cmd.il`、`f_window_lifecycle.il`（`GLTf_valConfigField`）；`b_persistence.il` 补齐缺失 `logConfig`/子键，`skillScripts` 运行期状态不落盘。
- **减法收口**：`f_widget_wrappers.il` 收口为通用字段/报表/文件/对话框 helper；删除菜单 `enabled` 字段；删除 `b_cmd` 死函数、重复建目录/父路径/hint/选中映射逻辑与废弃回调注释；`f_window_lifecycle.il` 的旧 mask 行列合并替换为按 `(name, path)` 合并。
- **体量**：`src/` 现为 21 文件 5606 行；基线 `84ae6f5` 为 23 文件 5689 行，P-008 收口前快照 `1d8cd41` 为 24 文件 6441 行，净减 835 行且低于基线。
- **边界偏差**：`f_window_lifecycle` 运行期字段按 `(name,path)` 保留；`b_script` 失败原因取真实 `errset` 信息；`b_cmd` 命令模式已补 `pathConflict + overwrite` 分支并结构化返回；`Move to Skill` 仅复制路径到 `skillScripts`，保留原 CMD 预设与文件，按路径去重并提示。
- **装配**：`tools/ftp/assemble.py` 已删除，`tools/wsl/build.py` 为唯一装配源，ORDER 去除三个已删除文件；`release/GL_Tools.il` 重新装配为 17 文件 / 4914 行。
- **自测**：
  - `GLT_PARALLEL=5 bash -l /share/jtliu/_run20_ssh.sh`：17 个模块 **1574 PASS / 0 FAIL**；22 个预期 CIW 错误为环境 `virtuoso_setup.il` 缺失（17）、`b_script` 故意加载坏脚本（4）与 `b_cmd` 语法错误用例（1）。
  - `release/GL_Tools.il` 单文件加载 + `GLT_init` 冒烟：`RELEASE_LOADED version="V0.94Beta"`、`GLT_init` 返回 `t`、配置键 6 项、`GLT_getCacheDir()` 返回已创建路径。

## 主测试复验记录（2026-12-16）

1. **测试体系同步**：
   - 删除 `u_validation_tb`、`u_cmd_support_tb`、`u_persistence_codec_tb`；运行器 `TBS` 从 20 缩减为 17 模块，同步更新 `test/README.md`、`test/docs/tb_dependency_matrix.md`、`test/docs/测试流程.md`。
   - 删除旧逐字段包装桩：`tb_util.il` 改为按 `(page field)` 的通用 mock（`GLTf_fieldRead/Set/SetEnabled/SetText/reportFill/reportSelected/reportChoices`）；删除旧包装函数、旧 choices getter 桩、`TB_comboTestsEnabled` 与非条件跳过分支。
   - 配置类测试全面改用新具名记录（`skillSourceDirs` / `skillScripts` / `cmdPresets`），删除位置下标断言与 status 落盘断言；`f_skill_management_tb` 按 `loadedPaths` 派生 status 重写；`b_cmd_tb`、`f_cmd_management_tb`、`f_window_lifecycle_tb`、`f_menu_tb` 同步重写/精简；删除 `?enabled` 断言。
2. **必测项结果**：
   - `b_persistence_tb` 93 PASS：具名配置往返、缺失 `logConfig` 及子键按默认值补齐、`skillScripts` 运行期状态不落盘（磁盘无 status/loaded/unloaded 字段）。
   - `f_window_lifecycle_tb` 95 PASS：`GLTf_mergeCmdPresets` / `GLTf_mergeDiskConfig` 按 `(name,path)` 合并 executionCount / mtime；用不同顺序的 old/new 列表 + 新增/删除项验证不串项；并覆盖 `GLTf_valConfigField`、collect/fill/defaults/submit/cancel。
   - `b_script_tb` 73 PASS：失败原因非硬编码 `"load failed"`，携带宿主真实错误 `error while loading file`；覆盖 `loadedPaths` 去重、forceReload、disabled 跳过。
   - `b_cmd_tb` 80 PASS：命令模式 `pathConflict + overwrite` 返回结构化结果并保留旧 menuEnabled；三模式 Add、冲突裁决与执行结果覆盖。
   - `f_cmd_management_tb` 87 PASS：`Move to Skill` 按 SPEC r5 保留原 CMD 预设、将路径复制到 `skillScripts`，按路径去重并提示。
3. **全量回归**：17 个主测试模块 **1574 PASS / 0 FAIL**；错误项仅 17 条环境 `virtuoso_setup.il` 缺失、`b_script` 4 条预期坏脚本、`b_cmd` 1 条预期语法错误、`f_cmd` 1 条预期负向表达式语法输出。
4. **release 冒烟**：`python tools/wsl/build.py` 输出 17 文件 / 4914 行；隔离环境 `loadi(release)` + `GLT_init` 返回 `t`，`GLTv_version="V0.94Beta"`，配置加载、`GLT_getCacheDir()`、`GLT_reg*` 正常，无解析警告。
5. **旧兼容清理确认**：`src/utils/u_persistence_codec.il`、`u_cmd_support.il`、`u_validation.il` 已删除且无引用；`GLT_addMenuItem` / 菜单节点无 `enabled`；`f_widget_wrappers` 无逐字段包装；`tb_util` 无旧桩；`test/tb` 无位置元组旧断言。

**复验结论：通过，转销卡侧处理。**

## 销卡记录（销卡侧 · 2026-12-17）

**复核结论：通过，准予销卡归档。**

1. **规范**：本卡按 `SPEC-2026-12-16-r5` 执行主项目的干净重构；`SPEC-2026-12-16-r6` 的零参 `GLT_init`、通用 KV 配置引擎与 `f_ext_interface` 拆分已另建 `P-010` 跟踪，不阻断本卡。
2. **实现**：复核当前仓库：`src/utils/u_persistence_codec.il`、`u_cmd_support.il`、`u_validation.il` 与 `tools/ftp/assemble.py` 均已删除；`tools/wsl/build.py` 是唯一装配源（`ORDER` 17 项），`tools/release.py` 通过该脚本装配；`src/` 为 21 个 `.il` 文件（`splitlines` 计 5606 行），`release/GL_Tools.il` 含 17 个源文件段（构建输出 4914 行）。`f_widget_wrappers.il` 已收口为通用字段/报表/文件/对话框 helper；`b_script` 真实错误透传、`b_cmd` 的 `pathConflict` 分支、`f_window_lifecycle` 的 `(name, path)` 合并实现均存在。
3. **测试**：复核 `report/detail/`（2026-12-16 20:47 批次）：17 个模块日志按 `[PASS]` 行合计 **1574 PASS / 0 FAIL**；关键模块 `b_cmd` 80、`b_persistence` 93、`b_script` 73、`f_cmd_management` 87、`f_window_lifecycle` 95、`f_ext_interface` 626，与卡内主测试复验记录一致；无 `[FAIL]` 行。release 冒烟与卡内记录一致。
4. **文档**：`test/README.md`（17 模块）与 `test/docs/tb_dependency_matrix.md`、`test/docs/测试流程.md` 已同步删除旧测试模块与旧桩；插件开发指南相关契约已由 spec设计在 r5/r6 同步。`report/内部辅助函数记录.md` 为 2026-06-02 的历史内部记录，仍列出若干已删除 helper 名，建议后续单独清理（非用户手册/指南/CHANGELOG，不阻断本卡）。
5. **归档**：卡片移入 `test/bugs/已关闭/`，`test/bugs/README.md` 当前卡索引已同步。

---

> 本卡片是当前跟踪视图；已关闭卡由销卡侧移入 `已关闭/`（见 [README.md](../README.md)）。
> 状态变化请直接修改本卡片；卡片**可以手改**（补充现象、复现步骤、证据和验收清单）。
