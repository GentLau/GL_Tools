# P-023：SPEC r10 自然化收口（去 `/share/` 硬编码、CMD 运行态不落盘、API 统一）

- **编号**：P-023
- **状态**：待处理
- **当前责任人**：主设计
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
