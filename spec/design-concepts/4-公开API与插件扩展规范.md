# 公开 API 与插件扩展规范

> 版本：v1.1
> 日期：2026-12-16
> Supersedes：`v1.0`；旧稿 `m_06_interface_spec.md`、`插件接口开发.md`、`轻量化注册方式设计方案.md`、`统一注册节点函数设计方案.md`
> 状态：Normative（全部核心公开 `GLT_*` API、层次化菜单模型、冲突裁决与 `GLT_litePlugin` 唯一口径）
> 范围：定义 GL_Tools 面向用户脚本与第三方插件的全部对外稳定契约，不锁死内部辅助函数与缓存变量名；整体架构与诊断例外见[整体架构 §2](1-整体架构与分层契约.md)，CIW 菜单拼装与重建触发点见[前端 §6](2-前端UI与交互契约.md)。

## 1. 核心公开 API 与常量清单

以下为 GL_Tools **核心公开稳定接口**（与插件自定义 `GLT_<模块>_*` 命名空间区分，见 §4）：

| 符号与签名 | 返回值 | 契约说明 |
| --- | --- | --- |
| `GLT_init(configFilePath @optional loaderFilePath)` | 恒返回 `t` | 系统唯一初始化入口；已初始化时重复调用仅刷新菜单（幂等，**忽略**新传入的 `configFilePath` / `loaderFilePath`） |
| `GLT_addMenuItem(label @key (callback ...) (type 'item) (enabled t) (parent "/") (id nil))` | `(ok info id)` | 向 `plugins` 栏注册菜单项（`'item`）或分隔线（`'separator`），返回最终节点 `id` |
| `GLT_removeMenuItem(id)` | `(ok info payload)` | 按 `id` 精确删除扩展节点（删除 `submenu` 时级联清理子树）；成功返回 `(t "" "")`，拒绝返回 `(nil "<reason>" nil)` |
| `GLT_litePlugin(label funcName paramSpecs @optional parent)` | `(ok info id)` | 轻量化插件注册：按参数声明自动生成交互表单并在点击 `Run` 时调用 `funcName` |
| `GLT_debugOn()` / `GLT_debugOff()` | `t` | **内存临时开关**：动态开启/关闭当前会话调试日志，不写盘（重开配置窗口会从磁盘重载覆盖，直至 Submit 才持久化） |
| `GLT_debug_state()` | 打印输出 | 诊断命令：在 CIW 打印 6 项核心运行态快照（bootstrap、config、registry、version、logLineCount、menu） |
| `GLT_litePlugin_version` | string 常量 | 只读公开常量，标识轻量插件模块版本（当前 `"V1.0Alpha"`） |

- **前置前提**：调用菜单或插件注册接口前须已加载 GL_Tools 使注册表结构就绪（不强制要求 `GLT_init` 已完成），否则拒绝注册并返回结构化错误。

## 2. 层次化菜单模型与路径契约

### 2.1 节点语义模型

`plugins` 栏为支持任意深度嵌套的树形结构，每个节点包含：`id`（唯一标识）、`label`（显示文本）、`type`（`'item` / `'separator` / `'submenu` / `'litePlugin`）、`callback`（回调规格）、`enabled`（启用布尔字段）与 `children`（子树或插件元数据）。

- `callback` 支持函数符号、带参调用列表或原始 SKILL 回调字符串；未提供时绑定无副作用的占位提示回调。
- `submenu` 节点仅作为分组容器，不绑定点击回调，由 `parent` 路径按需自动创建。
- **`enabled` 字段语义**：当前作为**保留字段**存储于节点中，菜单渲染器现阶段不读取该字段（`enabled=nil` 仍可点击；如需禁用灰显将在后续版本立项实现）。

### 2.2 `parent` 路径与 `id` 安全规则

- **路径格式**：根层级接受 `"/"`、`""` 或 `nil`；嵌套子菜单路径**必须同时以 `/` 开头且以 `/` 结尾**（如 `"/Tools/"`、`"/Tools/Layout/"`），缺少前导或尾随 `/` 均判为非法路径并拒绝注册（返回 `Invalid parent path`）。
- **标识安全与删除保护**：自动生成的节点 `id` 固定以 `"GLT_Menu_ext_"` 为前缀，路径段与 `label` 中的非 `[A-Za-z0-9_]` 字符统一清洗为 `_`。`GLT_removeMenuItem(id)` 强制校验 `id` 必须以 `"GLT_Menu_ext_"` 开头以防误删内置项（目标 `id` 不存在时幂等成功）；**注册接口不校验显式自定义 `id` 前缀，因此需支持后续注销的自定义 `id` 必须自行以 `"GLT_Menu_ext_"` 开头**。

### 2.3 冲突裁决与刷新契约

| 场景 | 裁决行为 |
| --- | --- |
| 中间路径段不存在 | 自动补建 `submenu` 分组节点 |
| 中间路径段已存在且为 `submenu` | 复用该分组并挂载子节点 |
| 中间路径段已存在但**不是** `submenu` | 拒绝注册，返回路径类型冲突错误 |
| 目标位置已存在同 `label` 节点（即便传入全新 `id`） | 静默覆盖旧节点，旧 `id` 失效，若旧节点含子树则一并丢弃 |
| 显式 `id` 冲突且位于同一位置同 `label` | 视为脚本重载（reload），放行覆盖 |
| 显式 `id` 冲突但位于不同位置 | 拒绝注册，返回 `id` 冲突错误 |
| 自动生成 `id` 冲突 | 同位置重载复用原 `id`；不同位置自动消歧 |

- **菜单刷新定案（`P-004` 方案 B）**：`GLT_addMenuItem`、`GLT_litePlugin` 与 `GLT_removeMenuItem` **仅更新内存中的 `plugins` 菜单注册表，不自动触发 CIW 菜单重建**；菜单重建统一在[前端 §6.2](2-前端UI与交互契约.md)规定的触发点执行。

## 3. 轻量化插件契约（`GLT_litePlugin`）

面向无需手写 UI 的纯 SKILL 函数：点击菜单项时惰性创建并复用非阻塞参数表单，点击 `Run` 按声明顺序采集并转换参数后调用 `apply(funcName args)`。

### 3.1 `paramSpecs` 参数规格

每项格式为 `(promptLabel type [defaultValue])`：

| `type` | 交互控件语义 | 缺省默认值 | `Run` 传参类型 |
| --- | --- | --- | --- |
| `'string` | 单行文本输入 | `""` | string |
| `'int` | 整数输入 | `""` | integer（经整数解析） |
| `'float` | 浮点输入 | `""` | float（经浮点解析） |
| `'boolean` | 布尔开关 | 缺省空/未选 | `t` / `nil` |
| `'file` | 文件选择器 | 用户共享目录下按安全名生成默认路径 | string |
| `'dir` | 目录选择器 | 用户共享目录路径 | string |
| `'libName` | Library 下拉选择 | 当前编辑 cellView 的 `libName`（无则空） | string |
| `'cellName` | Cell 下拉选择 | 当前编辑 cellView 的 `cellName`（无则空） | string |
| `'viewName` | View 下拉选择（现行仅筛选 schematic；多视图扩展见 `P-005`） | `"schematic"` | string |

### 3.2 LCV（Library / Cell / View）联动契约

1. **自动补齐上游筛选项**：声明了 `'cellName` 或 `'viewName` 但未声明 `'libName` 时自动在顶部补齐 Library 筛选项；声明了 `'viewName` 但未声明 `'cellName` 时自动补齐 Cell 筛选项（且该自动 Cell 恒绑定至上游已声明或自动插入的 Library）。自动补齐项仅用于下拉筛选，不传给目标函数。
2. **邻接联动规则**：按声明顺序，**仅在 LCV 类型参数之间判定邻接**（中间夹杂普通非 LCV 参数不打断联动）：`'cellName` 紧邻 `'libName`（或存在自动 Library）则建立 `lib → cell` 联动；`'viewName` 紧邻 `'cellName`（或存在自动 Cell）则建立 `cell → view` 联动；不相邻的额外 `'libName` 保持独立不串联。
3. **无头环境兼容**：不含 LCV 联动链的纯参数插件必须支持在无完整图形界面的环境中构建表单。

## 4. 插件命名空间与加载生命周期

- **命名空间区分**：第三方与内置示例插件函数建议使用 `GLT_<模块名>_<函数名>`（如 `GLT_libSwap_run`），属于插件自有命名空间，不属于 §1 核心稳定 API。
- **加载路径边界**：单文件发布产物 `release/GL_Tools.il` **不包含** `src/plugins/`；`GLT_init` 仅自动加载配置中已登记在 `skillScripts` 且启用的脚本，放置于 `skillSourceDirs` 中的插件需经 `Scan & Add` 进入清单并通过 `Apply`/`Submit` 加载后方完成自注册。
- **权限隔离**：常规示例插件（`GLT_extract_connectivity.il`、`GLT_lib_swap.il`）仅使用核心公开 API；`GLT_debug_tools.il` 为[整体架构 §2](1-整体架构与分层契约.md)声明的受控只读诊断例外。
