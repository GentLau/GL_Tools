# P-007 · 实现插件数据注册表（GLT_reg* / GLT_registry.dat）与缓存目录接口（GLT_getCacheDir）

| 字段 | 值 |
|---|---|
| 级别 | P2 |
| 归属 | 主设计 |
| 当前责任人 | 销卡侧 |
| 状态 | 已关闭 |
| 位置 | src/backend/、src/frontend/f_ext_interface.il、test/tb/ |
| 首报 | 2026-12-16 |
| 最近更新 | 2026-12-17 |

## 现象

新版规范 `SPEC-2026-12-16-r5` 为插件提供两类正交存储接口：(1) 轻量化持久化键值注册表（`GLT_regGet` / `GLT_regSet` / `GLT_regRemove` / `GLT_regKeys`，独立落盘 `<configDir>/GLT_registry.dat`）；(2) 插件共享临时缓存目录入口 `GLT_getCacheDir()`（将配置中的 `cacheDir` 绝对化并自动建目录对外暴露）。现需按“第一天干净设计、减法优先、不做补丁式实现”原则完成实现与测试。

## 复现步骤

1. 查阅 `spec/design-concepts/3-后端接口与持久化格式.md` §3.5（`GLT_registry.dat` 磁盘格式与可序列化值白名单）。
2. 查阅 `spec/design-concepts/4-公开API与插件扩展规范.md` §1 与 §5（`GLT_getCacheDir` 与 `GLT_reg*` 契约、`"GLT/"` 保留前缀规则）。

## 证据

- `SPEC-2026-12-16-r5` 已将 `GLT_getCacheDir()`、`GLT_reg*` 4 个公开 API 与 `<configDir>/GLT_registry.dat` 磁盘格式定案写入 Normative Spec，并已同步至 `report/` 插件开发指南。

## 根因与修复方向

1. **后端注册表存储**：实现 `<configDir>/GLT_registry.dat`（非 `.il` 后缀）的 S-expression 读写、递归建父目录、可序列化值白名单校验（允许 `string`/`integer`/`float`/`t`/`nil`/`symbol`/纯嵌套 `list`，拒绝 `dbObject`/句柄/函数/`table`/`defstruct`）及异常隔离。
2. **公开 API 层**：
   - `GLT_getCacheDir()`：按 `configFilePath` 所在目录将生效配置中的 `cacheDir` 绝对化（保证尾随 `/`），不存在时自动递归创建，失败返回 `nil`；
   - `GLT_regGet(key @optional default)`、`GLT_regSet(key value)`、`GLT_regRemove(key)`、`GLT_regKeys(@optional prefix)`：校验非空字符串键与 `"GLT/"` 外部写入拦截，写/删操作即时落盘且不耦合配置窗口 Submit/Cancel。
3. **测试与装配**：按新契约编写干净的 TB 单测，同步更新装配清单后交 `主测试` 回归。

## 验收清单

- [x] `GLT_getCacheDir()`、`GLT_regGet` / `GLT_regSet` / `GLT_regRemove` / `GLT_regKeys` 符合 `SPEC-2026-12-16-r5`（`doc3 §3.5` 与 `doc4 §5`）
- [x] `GLT_registry.dat` 独立落盘于主配置同级目录，不污染主配置，不被 `Scan & Add` 误扫
- [x] 补齐对应 TB 用例并通过全量回归，由 `主测试` 复验后转 `销卡侧` 关闭
- [x] `销卡侧` 完成销卡门禁复核并归档（2026-12-17）

## 实现与自测记录（主设计，2026-12-16）

- `b_persistence.il` 提供注册表路径推导、白名单校验、读写与错误隔离；`f_ext_interface.il` 提供 4 个公开 `GLT_reg*` API 与 `GLT_getCacheDir()`，写/删即时落盘，`"GLT/"` 前缀外部写入/删除拦截。
- `f_ext_interface_tb.il` 新增 `GLT_getCacheDir` 用例（未初始化、缺失缓存目录、相对/递归/绝对路径、自动建目录），并保留 `GLT_reg*` 未初始化/白名单/往返/前缀/损坏文件用例。
- 全量回归 17 模块 **1574 PASS / 0 FAIL**；`f_ext_interface_tb` 626 PASS。`release/GL_Tools.il` 冒烟中 `GLT_getCacheDir()` 返回 `/share/jtliu/GLT_env/temp/tb_release_smoke/cache/`。

## 主测试复验记录（2026-12-16）

1. **复验环境**：`ssh wsl-gent`，Virtuoso IC6.1.8 `-nographE` + Xvfb；使用隔离环境 `/tmp/glt_dev`（当前源码 + 当前 TB，envRoot 仅做路径重定位）避免共享环境被并行修改干扰。
2. **公开 API 用例**：`f_ext_interface_tb` **626 PASS / 0 FAIL**，其中：
   - `GLT_getCacheDir` 8/8：未初始化、缺失目录、相对/递归/绝对路径与自动建目录；
   - `GLT_reg*(uninitialized/validation)` 15/15、`GLT_reg*(roundtrip/prefix)` 31/31、`GLT_reg*(corrupt file)` 4/4（含 `"GLT/"` 保留前缀拦截、白名单、即时落盘与损坏文件隔离）。
3. **release 冒烟**：重装 `release/GL_Tools.il`（17 文件、4914 行）后隔离环境加载并 `GLT_init` 成功；`GLT_getCacheDir()` 返回已创建目录；`GLT_regSet/Get/Keys/Remove` 均成功；`GLT_registry.dat` 生成于主配置同级目录；`GLTi_pathIsFileLine` 判定该文件非脚本，扫描不会误扫。
4. **全量回归**：17 个主测试模块 **1574 PASS / 0 FAIL**；预期错误为 17 条环境 `virtuoso_setup.il` 缺失、`b_script` 4 条、`b_cmd` 1 条、`f_cmd` 1 条负向表达式语法输出。

**复验结论：通过，转销卡侧处理。**

## 销卡记录（销卡侧 · 2026-12-17）

**复核结论：通过，准予销卡归档。**

1. **规范**：本卡按 `SPEC-2026-12-16-r5` 的 `GLT_getCacheDir()`、`GLT_reg*` 与主配置同级目录 `GLT_registry.dat` 契约验收；当前 `SPEC-2026-12-16-r6` 将主配置与数据表进一步收敛为通用 KV 引擎、迁移注册表目录并拆分 `f_ext_interface`，由新卡 `P-010` 跟踪落盘，不影响本卡已完成范围。
2. **实现**：`GLT_getCacheDir()` 与 `GLT_regGet` / `GLT_regSet` / `GLT_regRemove` / `GLT_regKeys` 已在 `src/frontend/f_ext_interface.il` 定义；`src/backend/b_persistence.il` 提供注册表路径推导、白名单校验、读写与错误隔离（`GLTi_dataRegistryPath` 等），`GLT_registry.dat` 独立于主配置。复核当前 HEAD 与卡内实现记录一致。
3. **测试**：复核 `report/detail/`（2026-12-16 20:47 批次，17 模块）：`f_ext_interface_tb` 626 条 `[PASS]`，其中 `GLT_getCacheDir` 8/8、`GLT_reg*(uninitialized/validation)` 15/15、`GLT_reg*(roundtrip/prefix)` 31/31、`GLT_reg*(corrupt file)` 4/4；17 模块按 `[PASS]` 行合计 **1574 PASS / 0 FAIL**。release 冒烟（17 文件装配体加载、`GLT_init`、`GLT_reg*`、`GLT_getCacheDir()`）与卡内主测试记录一致。
4. **文档**：`report/第三方插件开发指南_V1.0Alpha.md` 与 `report/轻量化插件开发指南_V1.0Alpha.md` 已包含 `GLT_getCacheDir()`、`GLT_reg*` 与 `GLT_registry.dat` 说明；本卡不涉及用户手册或 CHANGELOG 变更。
5. **归档**：卡片移入 `test/bugs/已关闭/`，`test/bugs/README.md` 当前卡索引已同步。

---

> 本卡片是当前跟踪视图；已关闭卡由销卡侧移入 `已关闭/`（见 [README.md](../README.md)）。
> 状态变化请直接修改本卡片；卡片**可以手改**（补充现象、复现步骤、证据和验收清单）。
