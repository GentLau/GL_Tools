# 公开 API 与插件扩展规范

> 版本：v1.10
> 日期：2026-12-29
> Supersedes：`v1.9`；旧稿 `m_06_interface_spec.md`、`插件接口开发.md`、`轻量化注册方式设计方案.md`、`统一注册节点函数设计方案.md`
> 状态：Normative（全部核心公开 `GLT_*` API、层次化菜单模型、冲突裁决、`GLT_litePlugin`、轻量化数据注册表与插件缓存目录接口唯一口径）
> 范围：定义 GL_Tools 面向用户脚本与第三方插件的全部对外稳定契约，不锁死内部辅助函数与缓存变量名；整体架构与诊断例外见[整体架构 §2](1-整体架构与分层契约.md)，CIW 菜单拼装与重建触发点见[前端 §6](2-前端UI与交互契约.md)，持久化格式见[后端 §3](3-后端接口与持久化格式.md)。

## 1. 核心公开 API 与常量清单

以下为 GL_Tools **核心公开稳定接口**（第三方与内置插件不得定义同名符号覆盖，见 §4）：

| 符号与签名 | 返回值 | 契约说明 |
| --- | --- | --- |
| `GLT_init(@optional configFilePath loaderFilePath)` | 恒返回 `t` | 系统唯一初始化入口，支持零参开箱即用：`configFilePath` 省略、为 `nil` 或空串时默认使用 `"./GLT_config.dat"`，所有路径均交由宿主 CIW 原生解析（见[后端 §1](3-后端接口与持久化格式.md)）；`loaderFilePath` 可选，缺省由装配体预埋的自身路径提供，用于脚本扫描排除工具自身。已初始化后重复调用保持幂等仅刷新菜单；若显式传入与当前配置不同的非空 `configFilePath`，须向 CIW 输出 `WARN` 提示已初始化并沿用原配置 |
| `GLT_addMenuItem(label @key (callback ...) (type 'item) (parent "/") (id nil))` | `(ok info id)` | 向 `plugins` 栏注册菜单项（`'item`）或分隔线（`'separator`），返回最终节点 `id` |
| `GLT_removeMenuItem(id)` | `(ok info)` | 按 `id` 精确删除扩展节点（删除 `submenu` 时级联清理子树，并失效关联轻量插件表单缓存）；成功返回 `(t "")`，拒绝返回 `(nil "<reason>")` |
| `GLT_litePlugin(label funcName paramSpecs @optional parent)` | `(ok info id)` | 轻量化插件注册：按参数声明自动生成交互表单并在点击 `Run` 时调用 `funcName` |
| `GLT_registerBuiltinPlugin(key label enableFn @optional disableFn)` | `(ok info)` | 声明式内置插件登记：仅记录元数据，绝不自动启动；启停由配置开关统一调度（见 §6） |
| `GLT_getCacheDir()` | string 或 `nil` | 获取已绝对路径化且带尾随 `/` 的插件共享临时缓存目录（不存在时自动创建，见 §5） |
| `GLT_regGet(key @optional default)` | 值或 `default` | 轻量化数据注册表读取（见 §5） |
| `GLT_regSet(key value)` | `(ok info)` | 轻量化数据注册表写入并即时落盘（见 §5） |
| `GLT_regRemove(key)` | `(ok info)` | 轻量化数据注册表删除指定键并即时落盘（见 §5） |
| `GLT_regKeys(@optional prefix)` | key 列表 | 列出轻量化数据注册表中的全部键（或按前缀过滤，见 §5） |
| `GLT_debugOn()` / `GLT_debugOff()` | `t` | **会话运行态开关**：动态开启/关闭当前会话调试日志，不主动写盘，且**重开配置窗口时保留当前会话态**（不被打开配置窗静默覆盖回磁盘旧值），直至再次调用开关或在窗口提交修改 |
| `GLT_debug_state()` | 打印输出 | 诊断命令：在 CIW 打印核心运行态只读摘要（启动环境、生效配置、菜单与加载索引、版本、日志计数与菜单句柄） |
| `GLTv_version` | string 常量 | 只读公开常量，标识 GL_Tools 主程序版本（轻量插件作为核心内置模块不再单设独立版本号） |

- **前置前提**：调用菜单或插件注册接口前必须已加载 GL_Tools 使注册表就绪（不强制要求 `GLT_init` 已完成），否则拒绝注册并返回结构化失败；调用 `GLT_getCacheDir()` 与 `GLT_reg*` 接口前需已完成 `GLT_init` 以确定配置目录位置。

## 2. 层次化菜单模型与路径契约

### 2.1 节点语义模型

`plugins` 栏为支持任意深度嵌套的树形结构，每个节点包含：`id`（唯一标识）、`label`（显示文本）、`type`（`'item` / `'separator` / `'submenu` / `'litePlugin`）、`callback`（回调规格）与 `children`（子树或插件元数据）。

- `callback` 支持函数符号、带参调用列表或原始 SKILL 回调字符串；未提供时绑定无副作用的占位提示回调。
- `submenu` 节点仅作为分组容器，不绑定点击回调，由 `parent` 路径按需自动创建。

### 2.2 `parent` 路径与 `id` 安全规则

- **路径自动归一化**：根层级接受 `"/"`、`""` 或 `nil`；嵌套子菜单路径自动补齐起止 `/`（如 `"Tools"`、`"/Tools"`、`"/Tools/"` 均归一化为 `"/Tools/"`），仅拒绝包含空段（如 `"//"`）或纯空白段的非法路径（返回 `Invalid parent path`）。
- **标识安全与删除闭环**：自动生成的节点 `id` 固定以 `"GLT_Menu_ext_"` 为前缀，路径段与 `label` 中的非 `[A-Za-z0-9_]` 字符统一清洗为 `_`。显式传入自定义 `id` 若未以 `"GLT_Menu_ext_"` 开头，框架**自动补全 `"GLT_Menu_ext_"` 前缀**并在返回值中返回最终 `id`，保证所有注册成功的扩展节点均可通过 `GLT_removeMenuItem(finalId)` 安全注销（目标 `id` 不存在时幂等成功），彻底消灭“可注册但无法删除”的孤儿节点。

### 2.3 冲突裁决与刷新契约

| 场景 | 裁决行为 |
| --- | --- |
| 中间路径段不存在 | 自动补建 `submenu` 分组节点 |
| 中间路径段已存在且为 `submenu` | 复用该分组并挂载子节点 |
| 中间路径段已存在但**不是** `submenu` | 拒绝注册，返回路径类型冲突错误 |
| 目标位置已存在同 `label` 节点（即便传入全新 `id`） | 静默覆盖旧节点，旧 `id` 失效，旧子树与轻量插件表单缓存一并清理 |
| 显式 `id` 冲突且位于同一位置同 `label` | 视为脚本重载（reload），放行覆盖并失效旧表单缓存 |
| 显式 `id` 冲突但位于不同位置 | 拒绝注册，返回 `id` 冲突错误 |
| 自动生成 `id` 冲突 | 同位置重载复用原 `id` 并失效旧表单缓存；不同位置自动消歧 |

- **菜单自动合并刷新契约**：初始化完成后，`GLT_addMenuItem`、`GLT_litePlugin` 与 `GLT_removeMenuItem` 在成功修改 `plugins` 菜单注册表时**自动触发延迟合并刷新**——同一批次内多次注册/注销合并为单次 CIW 菜单重建（0 抖动、不递归），使运行期手工 `load` 插件或 Skill Management 页内 `Apply`/`Reload All` 均可即时呈现；初始化前调用仅写入注册表，待首次 `GLT_init` 统一构建（详见[前端 §6.2](2-前端UI与交互契约.md)）。

## 3. 轻量化插件契约（`GLT_litePlugin`）

面向无需手写 UI 的纯 SKILL 函数：点击菜单项时惰性创建并复用非阻塞参数表单，点击 `Run` 按声明顺序采集并校验参数后调用目标函数。

- **注册校验与表单缓存生命周期**：
  - `paramSpecs` 中出现未知 `type` 时，注册阶段必须拒绝并返回可读错误；
  - 点击 `Run` 时若目标 `funcName` 未定义或不可调用，必须拦截并报告可读错误，不得向宿主裸抛异常；
  - 节点被重载覆盖或通过 `GLT_removeMenuItem` 移除时，**必须使对应表单缓存失效**，确保重载后的新 `paramSpecs` 或 `funcName` 立即生效。

### 3.1 `paramSpecs` 参数规格（含 `P-005` 定案）

每项格式为 `(promptLabel type [defaultValue [optionsAlist]])`（第 3 项默认值与第 4 项扩展选项关联表均可选）：

| `type` | 交互控件语义 | 缺省默认值 | `Run` 传参类型与校验契约 |
| --- | --- | --- | --- |
| `'string` | 单行文本输入 | `""` | string |
| `'int` | 整数输入 | `nil`（空） | integer（若 `optionsAlist` 声明 `(acceptNil t)` 则允许空值传 `nil`）。**严格校验**：必须拒绝非法字符串与数字前缀截断（如 `"12abc"`、`"12.9"`）；若声明 `(range (min max))` 则校验闭区间范围；校验失败时中止 `Run` 并给出错误提示，禁止静默截断或向目标函数传入意外 `nil` |
| `'float` | 浮点输入 | `nil`（空） | float（支持 `(acceptNil t)` 与 `(range (min max))`；同样必须严格校验，禁止静默前缀截断，校验失败中止 `Run`） |
| `'boolean` | 布尔开关 | `nil`（未勾选） | `t` / `nil` |
| `'file` | 文件选择器 | `""`（空串，由用户自行填写或浏览选择，不伪造不存在的默认文件名） | string |
| `'dir` | 目录选择器 | `"./"`（当前 CIW 工作目录，禁止硬编码任何私有/共享目录前缀） | string |
| `'libName` | Library 下拉选择 | 当前编辑 cellView 的 `libName`（无则 `""`） | string |
| `'cellName` | Cell 下拉选择 | 当前编辑 cellView 的 `cellName`（无则 `""`） | string |
| `'viewName` | View 下拉选择 | `"schematic"` | string。默认仅过滤 DFII view type `'("schematic")`；支持在 `optionsAlist` 中指定 `(viewTypes l_viewTypes)`（按 DFII view type 过滤，如 `'("schematic" "schematicSymbol" "maskLayout")`）或 `(viewTypes 'all)`（关闭过滤显示全部视图）。注：DFII 过滤匹配的是 view type 而非 view 名称，若传入全部未注册的 view type，宿主 HI 会忽略过滤并回退显示全部视图 |

### 3.2 LCV（Library / Cell / View）联动契约

1. **自动补齐上游筛选项**：声明了 `'cellName` 或 `'viewName` 但未声明 `'libName` 时自动在顶部补齐 Library 筛选项；声明了 `'viewName` 但未声明 `'cellName` 时自动补齐 Cell 筛选项（且该自动 Cell 恒绑定至上游已声明或自动插入的 Library）。自动补齐项仅用于下拉筛选，不传给目标函数。
2. **邻接联动规则**：按声明顺序，**仅在 LCV 类型参数之间判定邻接**（中间夹杂普通非 LCV 参数不打断联动）：`'cellName` 紧邻 `'libName`（或存在自动 Library）则建立 `lib → cell` 联动；`'viewName` 紧邻 `'cellName`（或存在自动 Cell）则建立 `cell → view` 联动；不相邻的额外 `'libName` 保持独立不串联。

## 4. 插件命名空间与加载生命周期

- **命名空间区分**：第三方与内置示例插件函数应使用 `GLT_<模块名>_<函数名>`（如 `GLT_libSwap_run`），严禁覆盖 §1 核心公开 API 符号。
- **加载路径边界**：`src/builtin_plugins/` 下的声明式内置插件随构建自动打包进单文件装配体，但加载时不自启，仅当用户在 `builtinPlugins` 配置中显式启用后才激活；外部第三方插件仍经 `skillScripts` 或 CIW 动态加载并自注册。
- **权限隔离**：常规插件仅允许使用 §1 核心公开 API；系统内置诊断面板遵循[整体架构 §2](1-整体架构与分层契约.md)声明的受控只读诊断例外。

## 5. 插件数据与缓存接口契约（唯一 Owner）

GL_Tools 为插件提供两类职责正交的存储能力，均与菜单节点 `id` 和脚本文件路径解耦：

- **临时文件 / 中间产物** → `GLT_getCacheDir()`（用户可随时清理的临时目录）；
- **轻量持久化键值** → `GLT_regGet` / `GLT_regSet` / `GLT_regRemove` / `GLT_regKeys`（无身份代存扁平表，独立落盘 `<configDir>/GLT_registry.dat`，格式见[后端 §3.5](3-后端接口与持久化格式.md)）。

### 5.1 键名约定与体量红线

- `key` 必须为非空字符串（禁止空白串或非字符串类型）。
- 建议插件按 `"<模块名>/<键名>"`（如 `"lib_swap/lastLib"`）自行加前缀以防撞车；跨插件共享数据可自由约定公共前缀（如 `"common/outDir"`）。
- **`"GLT/"` 前缀保留给框架内部功能使用**（如后续轻量插件参数记忆），第三方插件不得写入或删除 `"GLT/"` 开头键。
- **轻量化体量约定**：数据注册表仅用于 KB 级偏好与小型状态；中间网表、报告、临时大文件一律写入 `GLT_getCacheDir()`。

### 5.2 接口行为契约

| 接口 | 行为与返回契约 |
| --- | --- |
| `GLT_getCacheDir()` | 将生效配置中的 `cacheDir` 交由宿主 CIW 原生规范化为绝对路径（保证尾随 `/`），目录不存在时自动递归创建；成功返回路径字符串，未初始化或创建失败返回 `nil`（不抛异常）。建议插件在其下自建子目录（如 `<cacheDir><模块名>/`）隔离临时文件 |
| `GLT_regGet(key @optional default)` | 按 `key` 读取已存值；键不存在、`key` 非法或未初始化时返回 `default`（缺省 `nil`），绝不抛异常 |
| `GLT_regSet(key value)` | 校验 `key` 合法且不以 `"GLT/"` 开头（框架内部调用除外）、`value` 满足[后端 §3.5](3-后端接口与持久化格式.md)可序列化白名单后，更新内存并**即时落盘**；成功返回 `(t "")`，拒绝或写盘失败返回 `(nil "<reason>")` |
| `GLT_regRemove(key)` | 删除指定 `key` 并**即时落盘**（目标键不存在时幂等成功，返回 `(t "")`）；非法键、保留前缀或写盘失败返回 `(nil "<reason>")` |
| `GLT_regKeys(@optional prefix)` | 返回当前全部键名列表（无条目返回 `nil`）；传入非空字符串 `prefix` 时仅返回以该前缀开头的键名列表 |

## 6. 声明式内置插件契约（`GLT_registerBuiltinPlugin`）

面向随单文件装配体一并分发、由用户在配置窗按需开关的内置插件，遵循**“目录即打包、声明即注册、默认全关闭、核心零硬编码”**原则：

1. **目录与自动装配**：内置插件存放于 `src/builtin_plugins/*.il`，由构建脚本按文件名顺序自动拼入单文件装配体尾部；新增、更新或移除内置插件**无需修改核心源码或 UI 代码**。
2. **零自启红线**：内置插件文件顶层**严禁**直接调用 `GLT_addMenuItem`、`GLT_litePlugin`、读取磁盘配置或挂载运行期钩子；文件末尾仅允许调用一次 `GLT_registerBuiltinPlugin(key label enableFn @optional disableFn)` 登记元数据。
3. **参数与回调契约**：
   - `key`：非空 `symbol`（如 `'debugTools`、`'setupManager`），作为 `builtinPlugins` 持久化配置中的唯一键；重复登记同 `key` 时原位覆盖元数据（幂等）；
   - `label`：非空字符串，作为 `Basic Config → Built-in Plugins` 勾选框显示标签；
   - `enableFn`：零参可调用函数符号，在插件从关闭切为开启（或 `GLT_init` 读到配置为 `t`）时调用；负责注册菜单及初始化，并返回所注册的菜单 `id`（单个字符串或 `id` 列表，无菜单可返回 `nil`）；
   - `disableFn`（可选）：零参可调用函数符号，在插件从开启切为关闭时调用，用于清理额外运行期钩子或状态；无论是否提供 `disableFn`，框架都会自动对 `enableFn` 返回的全部菜单 `id` 调用 `GLT_removeMenuItem` 完成菜单卸载。
4. **差量同步与错误隔离**：
   - 全部内置插件默认关闭（`nil`）；
   - 启用/停用回调均须在 `errset` 保护下执行，单个内置插件启停异常时记录 `ERROR` 日志，不得阻断 `GLT_init` 或窗口 Submit 主流程；
   - 状态未变化的已启用插件在重复 Submit 时不得重复调用 `enableFn`。
