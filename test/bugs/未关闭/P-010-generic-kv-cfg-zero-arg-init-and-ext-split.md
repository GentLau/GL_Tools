# P-010：通用 KV 配置引擎、零参 GLT_init 与 f_ext_interface 拆分

- **编号**：P-010
- **状态**：待处理
- **当前责任人**：主设计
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
