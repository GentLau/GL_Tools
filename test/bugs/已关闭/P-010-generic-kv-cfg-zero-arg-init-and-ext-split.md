# P-010：通用 KV 配置引擎、零参 GLT_init 与 f_ext_interface 拆分

- **编号**：P-010
- **状态**：已关闭
- **当前责任人**：销卡侧
- **优先级**：P0
- **关联 Spec**：`SPEC-2026-12-16-r6`（`1-整体架构与分层契约.md` v1.5、`2-前端UI与交互契约.md` v1.4、`3-后端接口与持久化格式.md` v1.5、`4-公开API与插件扩展规范.md` v1.5）
- **开发铁律**：所有改动必须按 Day-1 全新干净设计落盘——**不做任何历史兼容、不做补丁式修补、减法优先**（旧刚性配置校验、旧强制传参断言、重复编解码代码直接删除，不保留兼容分支）。

---

## 1. 背景与架构目标

前序 `P-007` 与 `P-008` 已将主工程减重并补齐插件数据表，但架构上还留有三个需要一次理顺的结构问题：
1. **`GLT_init` 仍要求显式传入配置文件路径**：日常在 Virtuoso CIW 里最自然的启动方式就是零参 `GLT_init()`，直接以当前工作目录作为配置锚点。
2. **主配置 (`cfg`) 仍与固定 schema 强耦合，且与 `GLT_registry.dat` 存在重复的持久化逻辑**：配置层应该是一个通用、开放的 S-expression KV 容器，允许各个控件与功能模块按需存取自己的键，而不是由持久化层维护一份死板的业务字段白名单。
3. **`src/frontend/f_ext_interface.il` 膨胀至 1,226 行**：占核心代码近 1/4，把菜单扩展、`GLT_litePlugin` 声明式框架、`GLT_reg*`/`GLT_getCacheDir` 存储 API 和调试接口全揉在一个文件里，后续维护成本高。

`SPEC-2026-12-16-r6` 已完成上述三项架构升级，本卡负责代码、构建清单与测试体系的同步落盘。

---

## 2. 必须完成的改动

### 2.1 零参 `GLT_init(@optional configFilePath loaderFilePath)` 与工作目录锚定
- 将公开入口升级为 `GLT_init(@optional configFilePath loaderFilePath)`：
  - 当 `configFilePath` 省略、为 `nil` 或为空字符串时，默认使用 `<getWorkingDir()>/GLT_config.dat`。
  - 当 `configFilePath` 为相对路径时，**仅在 `GLT_init` 调用瞬间**基于启动时的 `getWorkingDir()` 归一化为绝对路径并冻结在运行期状态中。
  - 后续运行期间即使 CIW 当前工作目录发生切换（`changeWorkingDir` 等），配置读写、自动派生 cache 目录与热重载均严格使用已冻结的绝对路径，不发生路径漂移。
- 清理仓库内所有假定 `GLT_init` 必须传参的旧调用点、文档示例与旧测试断言。

### 2.2 通用 S-expression KV 持久化引擎（主配置与 `GLT_registry.dat` 共用，物理分文件）
- 在 `src/backend/b_persistence.il` 收敛出**一套**通用 S-expression KV 持久化引擎（读、写、原子落盘、类型安全序列化/反序列化），供主配置 (`GLT_config.dat` 或指定路径) 与插件数据表 (`<cacheDir>/GLT_registry.dat`) 共用。
- **物理分文件**：主配置与 `GLT_registry.dat` 依然是两个独立文件，互不混写。
- **持久化层去业务化**：
  - 不硬编码业务 key 清单，不做集中式字段白名单校验；
  - 读入合法 S-expression KV 文件后**原样保留所有键值**（包括未来新增控件、可选模块或外部写入的未知 key）；
  - 当某个控件/模块只更新自己的 key 并触发保存时，不得丢弃或覆盖文件中其他未知 key。
- **默认值与最小校验下沉到消费端**：
  - 各控件/业务模块（基础配置、脚本管理、命令管理、窗口状态等）在读取自身 key 时，自行处理缺失默认值与类型不匹配回退，记录非侵入提示而不阻断启动。
- **彻底做减法**：删除 `b_persistence.il` 及其他模块中仅为旧刚性配置 schema 服务的字段白名单、冗余校验器与重复的 S-expression 读写代码。

### 2.3 拆分 1,226 行 `src/frontend/f_ext_interface.il`
- 按职责干净拆分为三个高内聚模块（禁止留下纯透传的机械薄壳）：
  1. `src/frontend/f_ext_interface.il`：外部菜单/按钮扩展注册与调试入口；
  2. `src/frontend/f_lite_plugin.il`：`GLT_litePlugin` 声明式轻量插件框架、控件布局与状态绑定；
  3. `src/frontend/f_plugin_storage.il`：`GLT_getCacheDir` 与 `GLT_reg*` 插件数据表 API（直接调用 `b_persistence.il` 的通用 KV 引擎，消除独立读写逻辑）。
- 同步更新单一构建与加载清单（`tools/` 下的打包/加载清单）及 `release/GL_Tools.il`，确保开发态与发布态加载顺序一致、零重复符号定义。

---

## 3. 验收标准与验证要求

1. **零参启动与路径冻结**：
   - `GLT_init()` 无参、`GLT_init(nil)`、`GLT_init("")` 均正常启动并落在 `<getWorkingDir()>/GLT_config.dat`；
   - 传入相对路径后，在运行期切换工作目录再触发保存/重载/获取 cache 目录，路径仍锚定启动时的绝对路径。
2. **通用 KV 引擎与未知 key 保留**：
   - 在主配置文件中预置未注册的自定义 key（如 `customWidgetState`、`futureFlag`），经由常规业务模块修改并保存后，这些未知 key 在磁盘上完整无损保留；
   - 对已知业务 key 注入错误类型值时，对应消费模块优雅回退默认值，不抛出未捕获异常、不阻断初始化；
   - 主配置与 `GLT_registry.dat` 物理隔离，代码层面共用同一套 KV 引擎（无两套平行的文件编解码实现）。
3. **模块拆分与产物一致性**：
   - `f_ext_interface.il`、`f_lite_plugin.il`、`f_plugin_storage.il` 职责边界清晰，无循环依赖与重复实现；
   - 重新生成 `release/GL_Tools.il`，单一构建清单校验通过。
4. **全量回归与 Spec 一致性**：
   - `python3 tools/check_spec.py` 通过（与 `SPEC-2026-12-16-r6` 一致）；
   - Virtuoso 全量 TB 回归 **0 FAIL**（旧刚性配置校验与旧必传参测试直接替换为 `r6` 契约测试）。

---

## 4. 流转记录

- **2026-12-16（总指挥 / Spec 设计）**：配合 `SPEC-2026-12-16-r6` 建卡并指派给 `主设计` 执行；完成后流转 `主测试` 回归，再交 `销卡侧` 复核归档。
- **2026-12-17（主设计）**：P-010 实现完成，自测通过，流转 `主测试` 复验。
- **2026-12-17（C001 主设计）**：按 C001 修复 `f_plugin_storage.il::GLTf_registryLoad` 的 `let` 内非法 `return()`（改为 `prog` 并在末尾 `return(loadResult)`）；已重新装配并同步 `release/GL_Tools.il`。自测：注册表文件混入非字符串 key 时 `GLT_regGet` 返回默认值、`GLT_regSet` 返回可读错误且无运行时异常。请 `主测试` 补“注册表非字符串 key”负向用例复验后交 `销卡侧` 归档。
- **2026-12-17（主测试）**：完成 r6 回归与发布态冒烟（IC618/IC231），补注册表非字符串 key 负向用例；20 模块 1662 PASS / 0 FAIL，流转 `销卡侧`。

## 5. 实现与自测记录（主设计，2026-12-17）

- **零参初始化与路径冻结**：`GLT_init(@optional configFilePath loaderFilePath)` 已支持无参 / `nil` / 空串，默认 `<getWorkingDir()>/GLT_config.dat`；相对路径在首次调用时基于启动工作目录绝对化并冻结到 `GLTv_bootstrap.configFilePath`。后续切换工作目录后配置读写、日志、`./` 路径解析与 `GLT_getCacheDir()` 均锚定启动配置目录。`src/loader.il`、README 与用户手册中的旧必传参示例已清理。
- **通用 KV 引擎**：`b_persistence.il` 收敛为 `GLTi_kvLoad` / `GLTi_kvSave` 一套引擎（语法预检、可序列化类型校验、递归建父目录、临时文件 + `renameFile` 原子替换、未知键/顺序保留），不再硬编码主配置业务键、不做集中式字段白名单或 record 投影；`GLTi_saveConfig`/`GLTi_loadConfig` 仅作语义别名，注册表经 `f_plugin_storage` 直接复用同一引擎。主配置与 `GLT_registry.dat` 保持物理独立，注册表按 Normative `doc3 §3.5` 位于 `<configDir>/GLT_registry.dat`。
- **消费端默认与回退**：删除 `GLTi_defaultConfig` / `GLTi_mergeLogConfig` / 注册表专用读写与校验复制逻辑；日志默认归并下沉到 `b_log.il`（`GLTi_logConfigEffective`），cache/cmdSavePath 默认由 `f_basic_config.il`、`f_cmd_management.il`/`b_cmd.il` 消费端持有，skill/cmd 列表在消费端做类型守卫；窗口采集以内存配置为底，保留未知顶层键与 `logConfig` 未知子键。
- **模块拆分**：`f_ext_interface.il`（菜单扩展与调试 API，473 行）、`f_lite_plugin.il`（轻量插件框架，566 行）、`f_plugin_storage.il`（`GLT_getCacheDir` / `GLT_reg*`，179 行）职责分离，无重复符号；`tools/wsl/build.py` 装配顺序补入两个新模块并重建 `release/GL_Tools.il`。
- **自测**：
  - `python tools/check_spec.py` 通过。
  - Virtuoso 全量 17 模块回归：**1589 PASS / 0 FAIL**；22 个预期 CIW 错误（17 环境 + `b_script` 4 个故意坏脚本 + `b_cmd` 1 个故意语法错误）。
  - 新增/更新用例覆盖零参/相对路径启用与路径冻结、未知顶层键与日志子键保留、错误类型消费端回退、注册表经通用引擎读写及 `GLT_getCacheDir` 默认/递归/绝对路径。
  - `release/GL_Tools.il` 单文件加载 + 零参 `GLT_init()` 冒烟通过：配置路径为启动工作目录下 `GLT_config.dat`，切换工作目录后路径冻结，未知键保存后仍保留，`GLT_getCacheDir()` 返回启动配置目录下缓存路径。

## 6. 主测试复验记录（2026-12-17）

1. **静态与回归**：
   - `python tools/check_spec.py` 全部通过。
   - `python tools/ftp/lint.py src`：23 文件 0 告警；`python tools/ftp/lint.py test/tb`：24 文件 0 告警。
   - 20 个主测试模块全量回归：**1662 PASS / 0 FAIL**。预期错误仅为每模块 1 条环境级 `virtuoso-bridge/setup/virtuoso_setup.il` 缺失（20 条）、`b_script` 故意坏脚本 4 条与 `b_cmd` 语法错误用例 1 条。
2. **零参初始化与路径冻结**：
   - `f_bootstrap_tb` 60 PASS：新增覆盖 `GLT_init(nil)` / `GLT_init("")` 均落到 `<cwd>/GLT_config.dat`；相对路径初始化后切换 cwd，仍用冻结绝对路径完成 `GLTi_saveConfig`、`GLTi_loadConfig` 与 `GLT_getCacheDir()`，缓存目录仍位于启动配置目录下。
   - `release/GL_Tools.il` 发布态冒烟在 IC618 与 IC231 均通过：零参 `GLT_init()` 返回 `t`，配置路径为启动 cwd 下 `GLT_config.dat`；切换 cwd 后保存、重载、cache 路径均未漂移。
3. **通用 KV 引擎与未知键**：
   - `b_persistence_tb` 94 PASS：具名配置往返、未知顶层键与未知 `logConfig` 子键原样保留、缺失子键按消费端默认补齐、文件/注册表类型错误隔离。
   - `f_window_lifecycle_tb` 108 PASS：错误类型消费端回退（`cacheDir`/`cmdSavePath`/`logConfig`/`skillSourceDirs`/`skillScripts`/`cmdPresets`）无未捕获异常；未知顶层键与未知日志子键在采集/保存后保留。
   - 发布态冒烟在 IC618/IC231 均验证：磁盘预置 `customWidgetState` / `futureFlag` / `customLogSubkey`，切换 cwd 并保存后三者完整保留；`GLT_registry.dat` 独立落盘、未污染主配置。
4. **模块拆分与产物**：
   - `f_ext_interface.il`（473 行）、`f_lite_plugin.il`（566 行）、`f_plugin_storage.il`（179 行）职责分离；构建清单 19 文件，最终 `release/GL_Tools.il` 4882 行，IC618/IC231 加载同一哈希产物通过冒烟与 GUI 验收。
5. **C001 追加负向用例**：
   - 在拆分后的 `test/tb/f_plugin_storage_tb.il` 新增 `GLT_reg*(non-string key)`：注册表预置符号 key 后，`GLT_regGet` 返回默认值、`GLT_regKeys` 返回 nil、`GLT_regSet`/`GLT_regRemove` 返回可读错误且不覆盖损坏文件，全程无运行时异常。

**复验结论：通过，转销卡侧处理。**

## 7. 销卡记录（销卡侧 · 2026-12-17）

**复核结论：通过，准予销卡归档。**

1. **规范**：实现与 `SPEC-2026-12-16-r6` 一致；零参 `GLT_init(@optional configFilePath loaderFilePath)`、`b_persistence.il` 单一通用 KV 引擎、`f_ext_interface` 三模块拆分与构建清单均按 r6 落地。`GLT_registry.dat` 按 Normative `doc3 §3.5` 位于 `<configDir>/GLT_registry.dat`；卡 §2.2 文本中的 `<cacheDir>` 为建卡初稿表述，以规范与实现为准。
2. **验收 1（零参/路径冻结）**：`src/frontend/f_bootstrap.il` 已实现无参、`nil`、空串默认落在 `<getWorkingDir()>/GLT_config.dat`，相对路径首次调用即绝对化并冻结；`f_bootstrap_tb` 60 PASS 覆盖 `GLT_init(nil)`、`GLT_init("")`、相对路径初始化后切换 cwd 及缓存目录锚定。IC618/IC231 发布态冒烟按主测试复验记录通过。
3. **验收 2（KV 引擎）**：`b_persistence.il` 仅保留 `GLTi_kvLoad` / `GLTi_kvSave` 一套引擎（`GLTi_loadConfig` / `GLTi_saveConfig` 为语义别名）；`f_plugin_storage.il` 经同一引擎读写注册表，主配置与注册表物理分文件；`b_persistence_tb` 94 PASS、`f_window_lifecycle_tb` 108 PASS 覆盖未知顶层键/未知日志子键保留、类型错误回退与注册表非字符串 key 负向场景。
4. **验收 3/4（拆分/产物/回归）**：`f_ext_interface.il` 473 行、`f_lite_plugin.il` 566 行、`f_plugin_storage.il` 179 行；`tools/wsl/build.py` ORDER 19 文件，销卡时按当前源码重算装配体与 `release/GL_Tools.il` 完全一致（构建计数 4882 行）。复核 `report/detail/` 当前 20 模块日志按 `[PASS]` 行合计 **1662 PASS / 0 FAIL**；`python tools/ftp/lint.py src`（23 文件）与 `python tools/ftp/lint.py test/tb`（24 文件）均 0 告警；`python tools/check_spec.py` 全绿。
5. **文档**：README、用户手册与两份插件指南已在 P-012 同步 r6（零参启动、通用 KV、Cache Dir、`GLT_getCacheDir()` / `GLT_reg*`）；本卡无遗留文档变更。
6. **归档**：卡片移入 `test/bugs/已关闭/`，`test/bugs/README.md` 当前卡索引已同步。
