# P-023：SPEC r10 自然化收口（去 `/share/` 硬编码、CMD 运行态不落盘、API 统一）

- **编号**：P-023
- **状态**：已关闭
- **当前责任人**：销卡侧
- **目标版本**：`V1.0.1`（完成本卡后发 `v1.0.1`）
- **优先级**：P0（发 `v1.0.1` 前必须收口，消除开源仓私有路径与历史包袱）
- **关联 Spec**：`SPEC-2026-12-18-r10`
- **平台口径**：仅需验证 **IC618**（不需要 IC231）。
- **开发铁律**：减法优先、零历史兼容、第一天干净设计——删除无意义私人桩文件、剥离硬编码路径、清理无用返回位与冗余常量，同步更新 TB 与文档。

---

## 1. 必须完成的改动清单

### 1.1 彻底清零 `/share/` 硬编码与私人开发机路径
1. **删除 `src/loader.il`**（包含硬编码 `loadi("/share/jtliu/GLT_env/release/GL_Tools.il")`），并同步移除 `README.md` 目录树中对 `loader.il` 的引用；
2. **`src/frontend/f_lite_plugin.il`**：
   - `'file` 缺省默认值由 `sprintf(nil "/share/%s/%s" ...)` 改为 `""`（空串）；
   - `'dir` 缺省默认值由 `sprintf(nil "/share/%s/" ...)` 改为 `"./"`；
3. **`src/plugins/GLT_extract_connectivity.il`**：
   - 替换全部 5 处 `"/share/%s/..."` 硬编码默认输出路径，改为统一辅助函数：若 `GLT_getCacheDir()` 返回有效路径则输出到 `<cacheDir><cell>_netlist.txt`（无 cell 名时 `<cacheDir>netlist.txt`），否则回退 `"./<cell>_netlist.txt"` / `"./netlist.txt"`；
4. **全仓自检**：扫描 `src/`、`release/GL_Tools.il` 与 `report/` 正式手册，确认零 `/share/` 或私人用户名路径残留（历史已关闭卡与旧 CHANGELOG 记录除外）。

### 1.2 `cmdPresets` 运行期字段不落盘（与 `skillScripts` 同构）
1. 写盘序列化主配置时，`cmdPresets` 每条记录**仅落盘静态配置键**：`name`、`path`、`type`、`menuEnabled`、`reminderEnabled`——**不写入 `executionCount` 与 `lastModifiedTime`**；
2. 读盘/打开配置窗重载时：
   - 命中内存中同 `(name, path)` 的既有预设时，保留内存中的 `executionCount` 与 `lastModifiedTime`；
   - 未命中（如首次启动加载）时，自动以 `executionCount=0` 与关联文件当前 `mtime` 初始化内存态；
3. 菜单点击执行 CMD 仅更新内存态 `executionCount` / `lastModifiedTime`，逻辑彻底自洽。

### 1.3 公开 API 返回值与主版本常量统一
1. **`GLT_removeMenuItem(id)`**：返回值收口为 **2 元组 `(ok info)`**（成功 `(t "")`，拒绝 `(nil "<reason>")`），去掉无用的第 3 项 `payload`，与 `GLT_regSet` / `GLT_regRemove` 保持一致；
2. **移除冗余常量 `GLT_litePlugin_version`**：`src/frontend/f_globals.il` 中删除 `GLT_litePlugin_version`，核心装配体统一以 `GLTv_version` 为唯一主版本号常量（内置独立示例插件 `GLT_debugTools_version`、`GLT_extConn_version` 保持独立版本号不变）；同步清理相关 TB 与文档引用。

### 1.4 `GLT_init` 重复传入不同配置路径时输出 `WARN`
- 已初始化后再次调用 `GLT_init(configFilePath ...)` 仍保持幂等仅刷新菜单；
- 若显式传入了非空 `configFilePath`，且其经 CIW 原生规范化后与当前生效的 `configFilePath` 不同，向 CIW 输出可读 `WARN` 日志（例如提示 GL_Tools 已初始化、沿用原配置并忽略新路径）。

### 1.5 文档、测试与发布物同步
1. 同步更新 `test/tb/` 中受影响断言（`GLT_removeMenuItem` 2 元组、`cmdPresets` 落盘字段、`litePlugin` `'file`/`'dir` 缺省值、`GLTv_version`、`GLT_init` 重复调用告警等），并新增对应单元测试；
2. 同步更新 `README.md`、`report/CHANGELOG.md`（补充 `V1.0.1` 的 `r10` 项）及三份正式手册中涉及上述接口/字段/基线版本（`SPEC-2026-12-18-r10`）的说明；
3. 重新装配 `release/GL_Tools.il`（版本号保持 `"V1.0.1"`）。

---

## 2. 验收标准

1. `src/`、`release/GL_Tools.il` 与正式用户文档中 **0 处 `/share/` 或私人路径残留**，`src/loader.il` 已删除；
2. 主配置写盘产出的 `GLT_config.dat` 中 `cmdPresets` 不再含 `executionCount` / `lastModifiedTime`；
3. `GLT_removeMenuItem` 返回 2 元组 `(ok info)`；`GLT_litePlugin_version` 已删除；`GLT_init` 重复带不同路径调用输出 `WARN`；
4. `python3 tools/check_spec.py`、`python3 tools/ftp/lint.py src`、`python3 tools/ftp/lint.py test/tb` 全绿；
5. **IC618** 全量 20 TB 模块 100% PASS，且单文件 `release/GL_Tools.il` 实机冒烟通过（含 `GLT_extract_connectivity` 默认输出路径与 `GLT_litePlugin` `'file`/`'dir` 默认值验证）；
6. 推送 `main` 并归档本卡，**暂不打 `v1.0.1` tag**，等待总设计复核。

---

## 3. 流转记录

- **2026-12-18（总指挥 / Spec 设计）**：随 `C008` 的 r10 收口建卡，指派 `主设计`；完成自然化清理与发布物同步后交 `主测试` 回归确认。
- **2026-12-18（主设计）**：r10 改造完成并交 `主测试`（仅 IC618，未自行打 `v1.0.1` tag）：
  - 删除 `src/loader.il`，移除 README 目录树引用；`f_lite_plugin` 的 `'file` / `'dir` 缺省值改为 `""` / `"./"`；`GLT_extract_connectivity` 5 处默认输出改为 `GLT_extConn_defaultOutPath`（优先 `GLT_getCacheDir()`，否则回退当前目录）；`src/`、`release/GL_Tools.il` 与三份正式手册零 `/share/` 或私人路径残留。
  - `GLTi_saveConfig` 仅落盘 `cmdPresets` 静态字段（`name`、`path`、`type`、`menuEnabled`、`reminderEnabled`）；`GLT_init` 与配置窗重载时按 `(name, path)` 保留运行期字段，未命中项以执行计数 0 与文件当前 mtime 初始化；新增 `GLTf_initCmdPresetsRuntime` / `GLTf_initCmdPresetRuntime`。
  - `GLT_removeMenuItem` 返回值收口为 2 元组 `(ok info)`；删除 `GLT_litePlugin_version`；`GLT_init` 重复传入经 CIW 规范化后不同的非空配置路径时输出 WARN 并沿用原配置。
  - README、`CHANGELOG.md`（V1.0.1 的 r10 项）、三份正式手册同步 `SPEC-2026-12-18-r10` 与行为变化；TB 新增/更新持久化、运行态初始化、重复初始化 WARN、2 元组、lite 默认值、extract 默认输出路径等断言。
  - 验证：IC618 全量 20 TB 模块 **1719 PASS / 0 FAIL**（25 个预期 CIW 错误）；`tools/check_spec.py` 通过；`tools/ftp/lint.py src`（22 files）/ `test/tb`（24 files）均 0 issues；`release/GL_Tools.il` 重编为 19 文件 / 5097 行并同步。Release 冒烟确认：`GLT_extract_connectivity` 默认输出使用缓存目录且可回退 `./`，litePlugin `'file` / `'dir` 默认值为 `""` / `"./"`，`GLT_removeMenuItem` 返回长度 2，写盘配置无 `executionCount`。

## 4. 主测试回归确认（2026-12-18，r10）

- **最终产物**：`release/GL_Tools.il` 与源码重编一致（19 文件 / 5097 行），SHA256 `c8a88c5921394a61a32e9cef530095256f98722e2d0384263e8705cf86ba7242`；远端测试环境 release 哈希一致。
- **静态清理**：`src/loader.il` 已删除；`src/`、`release/GL_Tools.il`、README 与三份正式手册中 `/share/` 残留 0 处，个人开发机路径 token（`jtliu` / `tonxiao` / `ljt03`）0 处；`GLT_litePlugin_version` 已从 `src/` 与 release 中删除，`GLTv_version`、`GLT_debugTools_version`、`GLT_extConn_version` 保持 `V1.0.1`。
- **运行期字段不落盘**：`GLTi_configForSave` 仅保留 `cmdPresets` 的 `name`/`path`/`type`/`menuEnabled`/`reminderEnabled`；IC618 冒烟调用 `GLTi_saveConfig` 后实际配置中 `cmdPresets` 无 `executionCount` / `lastModifiedTime`。`b_persistence_tb` 102 PASS 覆盖该行为。
- **API 收口冒烟**：`GLT_addMenuItem` 返回 id 后 `GLT_removeMenuItem` 返回 `(t "")`，长度 **2**；重复 `GLT_init()` 传不同路径时在日志开启场景输出 WARN：`GL_Tools already initialized with config './GLT_config.dat'; ignoring new configFilePath ...`，并保持原配置路径。
- **litePlugin / extract 冒烟**：`GLT_litePlugin` 注册 `'file` / `'dir` 参数后表单字段默认值分别为 `""` / `"./"`；`GLT_extConn_defaultOutPath("cellA")` 在未初始化时回退 `"./cellA_netlist.txt"`、无 cell 时 `"./netlist.txt"`；初始化缓存目录后分别得到 `/tmp/p023/work/cache/cellA_netlist.txt` 与 `/tmp/p023/work/cache/netlist.txt`。
- **回归**：`python tools/check_spec.py` PASS（`SPEC-2026-12-18-r10`）；`python tools/ftp/lint.py src` 22 文件 0 issues，`python tools/ftp/lint.py test/tb` 24 文件 0 issues；IC618 全量 20 TB **1719 PASS / 0 FAIL**（25 个预期 CIW 错误）。
- **发布约束**：未创建 `v1.0.1` tag（当前仅 `v1.0.0`）；临时 `/tmp/p023*` 已清理；`git status` 干净。本卡转 `销卡侧`，推送 `main` 待总设计复核后发 tag。

## 5. 销卡记录（销卡侧 · 2026-12-18）

**复核结论：通过，准予销卡归档。**

1. **规范**：实现与 `SPEC-2026-12-18-r10` 一致；`python tools/check_spec.py` 通过（52 条相对链接、27 处跨文档章节引用）。
2. **自然化清理**：`src/loader.il` 已删除；`src/`（22 个 `.il` 文件）、`release/GL_Tools.il`、README 与三份正式手册均无 `/share/` 及 `jtliu`/`tonxiao`/`ljt03` 私人路径；`f_lite_plugin.il` 的 `'file` / `'dir` 缺省值为 `""` / `"./"`；`GLT_extract_connectivity.il` 默认输出经 `GLT_extConn_defaultOutPath` 优先使用 `GLT_getCacheDir()` 并回退 `./`。
3. **运行态与 API**：`GLTi_configForSave` 仅落盘 `cmdPresets` 的 `name`/`path`/`type`/`menuEnabled`/`reminderEnabled`，`b_persistence_tb` 102 PASS 覆盖 `executionCount`/`lastModifiedTime` 不落盘；`GLT_removeMenuItem` 返回 2 元组；`GLT_litePlugin_version` 已从 `src/` 与 release 清除；`GLT_init` 重复传入不同非空配置路径时输出 WARN 并保持原配置。
4. **测试与产物**：当前 20 模块日志按 `[PASS]` 行合计 **1719 PASS / 0 FAIL**，25 条 CIW 错误均为预期；`lint.py src`（22 文件）/`test/tb`（24 文件）0 告警；`release/GL_Tools.il` SHA256 `c8a88c59…7242` 与当前源码重编结果一致（19 文件、构建计数 5097 行）；当前 tag 仅 `v1.0.0`，未创建 `v1.0.1`。
5. **文档与归档**：README、`report/CHANGELOG.md`（V1.0.1 的 r10 项）与三份正式手册已同步 `SPEC-2026-12-18-r10`；按主测试复验记录，IC618 发布态冒烟通过（extract 默认输出、lite `'file`/`'dir` 默认值、`GLT_removeMenuItem` 2 元组、运行态字段不落盘）；临时夹具已清理。卡片移入 `test/bugs/已关闭/`，`test/bugs/README.md` 当前卡索引已同步。
