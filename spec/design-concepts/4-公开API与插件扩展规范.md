# 公开 API 与插件扩展规范

> 版本：v1.1
> 日期：2026-12-16
> Supersedes：v1.0（剥离内部辅助函数、内部缓存变量与底层 HI API 实现细节，聚焦外部稳定契约）
> 状态：Normative（全部 `GLT_*` 公开 API、层次化菜单模型、冲突裁决与 `GLT_litePlugin` 唯一口径）
> 范围：定义 GL_Tools 面向用户脚本与第三方插件的全部对外稳定接口；整体架构见[整体架构与分层契约](1-整体架构与分层契约.md)，CIW 菜单拼装见[前端 §6](2-前端UI与交互契约.md)。

## 1. 公开 API 清单

全部对外稳定入口统一使用 `GLT_` 前缀：

| 函数签名 | 返回值 | 用途 |
| --- | --- | --- |
| `GLT_init(configFilePath @optional loaderFilePath)` | `t` / `nil` | 系统唯一初始化入口；已初始化时重复调用仅刷新菜单（幂等） |
| `GLT_addMenuItem(label @key (callback ...) (type 'item) (enabled t) (parent "/") (id nil))` | `(ok info id)` | 向 `plugins` 栏注册菜单项或分隔线，返回最终分配的节点 `id` |
| `GLT_removeMenuItem(id)` | `(ok info "")` | 按 `id` 精确删除扩展节点（删除子菜单分组时级联清理其整棵子树） |
| `GLT_litePlugin(label funcName paramSpecs @optional parent)` | `(ok info id)` | 轻量化插件注册：按参数声明自动生成交互表单并在提交时调用 `funcName` |
| `GLT_debugOn()` / `GLT_debugOff()` | `t` | 运行期动态开启/关闭调试日志开关 |
| `GLT_debug_state()` | 打印输出 | 诊断命令：在 CIW 打印核心运行态快照 |

- **前置前提**：调用菜单或插件注册接口前必须已完成 GL_Tools 初始化，否则拒绝注册并返回结构化错误。

## 2. 层次化菜单模型与路径契约

### 2.1 节点语义模型

`plugins` 栏为支持任意深度嵌套的树形结构，每个节点包含：`id`（唯一标识）、`label`（显示文本）、`type`（`item` / `separator` / `submenu` / `litePlugin`）、`callback`（回调规格）、`enabled`（启用态）与 `children`（子树或插件元数据）。

- `callback` 支持三种形态：函数符号、带参调用列表或原始 SKILL 回调字符串；未提供时自动绑定无副作用的占位提示回调。
- `submenu` 节点仅作为分组容器，不绑定点击回调，由 `parent` 路径按需自动创建。

### 2.2 `parent` 路径与 `id` 安全规则

- **路径格式**：以 `/` 分隔（`"/"` 或缺省表示挂在 `plugins` 顶层；`"/Tools/"` 或 `"/Tools/Layout"` 表示嵌套子菜单）；非法路径直接拒绝。
- **标识安全**：自动生成的节点 `id` 固定以 `"GLT_Menu_ext_"` 为前缀，路径段与 `label` 中的非 `[A-Za-z0-9_]` 字符统一清洗为 `_`，保证满足宿主符号合法性。
- **删除保护**：`GLT_removeMenuItem(id)` 仅允许删除 `"GLT_Menu_ext_"` 前缀的扩展节点，防止误删 `system` 或 `cmd` 栏内置项；目标 `id` 不存在时幂等返回成功。

### 2.3 冲突裁决表

| 场景 | 裁决行为 |
| --- | --- |
| 中间路径段不存在 | 自动补建 `submenu` 分组节点 |
| 中间路径段已存在且为 `submenu` | 复用该分组并挂载子节点 |
| 中间路径段已存在但**不是** `submenu` | 拒绝注册，返回路径类型冲突错误 |
| 显式 `id` 冲突且位于同一位置同 `label` | 视为脚本重载（reload），放行覆盖 |
| 显式 `id` 冲突但位于不同位置 | 拒绝注册，返回 `id` 冲突错误 |
| 自动生成 `id` 冲突 | 同位置重载复用原 `id`；不同位置自动消歧 |

> 注：运行期动态调用 `GLT_addMenuItem` / `GLT_removeMenuItem` 是否自动触发 CIW 菜单重建待核定（见 `P-004`）。

## 3. 轻量化插件契约（`GLT_litePlugin`）

面向无需手写 UI 的纯 SKILL 函数：点击菜单项时惰性创建并复用非阻塞参数表单，点击 `Run` 按声明顺序采集并转换参数后调用 `apply(funcName args)`。

### 3.1 `paramSpecs` 参数规格

每项格式为 `(promptLabel type [defaultValue])`：

| `type` | 交互控件语义 | 缺省默认值 | `Run` 传参类型 |
| --- | --- | --- | --- |
| `'string` | 单行文本输入 | `""` | string |
| `'int` | 整数输入 | `""` | integer |
| `'float` | 浮点输入 | `""` | float |
| `'boolean` | 布尔开关 | `nil` | `t` / `nil` |
| `'file` | 文件选择器 | 用户共享目录下按安全名生成默认路径 | string |
| `'dir` | 目录选择器 | 用户共享目录路径 | string |
| `'libName` | Library 下拉选择 | 当前编辑 cellView 的 `libName`（无则空） | string |
| `'cellName` | Cell 下拉选择 | 当前编辑 cellView 的 `cellName`（无则空） | string |
| `'viewName` | View 下拉选择（多视图扩展待 `P-005` 调研） | `"schematic"` | string |

### 3.2 LCV（Library / Cell / View）联动契约

1. **自动补齐上游筛选项**：声明了 `'cellName` 或 `'viewName` 但未声明 `'libName` 时，界面自动补齐 Library 筛选项；声明了 `'viewName` 但未声明 `'cellName` 时自动补齐 Cell 筛选项。自动补齐项仅用于下拉筛选，不传给目标函数。
2. **邻接联动规则**：按声明顺序，紧邻上游的 `'libName → 'cellName → 'viewName`（或对应自动筛选项）自动建立级联筛选；不相邻的额外 `'libName` 字段（如源库/目标库对比场景）保持独立不串联。
3. **无头环境兼容**：不含 LCV 联动链的纯参数插件必须支持在无完整图形界面的测试环境中构建表单。

## 4. 插件开发约定

- 内置示例插件位于 `src/plugins/`，第三方插件置于用户源目录，随加载流程自注册。
- 插件符号建议使用 `GLT_<模块名>_<函数名>` 命名，避免与核心内部前缀冲突。
