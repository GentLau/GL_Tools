# 公开 API 与插件扩展规范

> 版本：v1.0
> 日期：2026-12-16
> Supersedes：`m_06_interface_spec.md`、`插件接口开发.md`、`轻量化注册方式设计方案.md`、`统一注册节点函数设计方案.md`
> 状态：Normative（全部 `GLT_*` 公开 API、层次化菜单注册表、冲突裁决与 `GLT_litePlugin` 唯一口径）
> 范围：定义 GL_Tools 面向用户脚本与第三方插件的全部公开接口（对齐 `V0.94Beta` 现行实现）；整体架构见[整体架构与分层契约](1-整体架构与分层契约.md)，CIW 菜单渲染见[前端 §6](2-前端UI与交互契约.md)。

## 1. 公开 API 清单

全部对外稳定入口使用 `GLT_` 前缀：

| 函数签名 | 返回值 | 用途 |
| --- | --- | --- |
| `GLT_init(configFilePath @optional loaderFilePath)` | `t` / `nil` | 系统唯一初始化入口；已初始化时再次调用仅刷新菜单（幂等） |
| `GLT_addMenuItem(label @key (callback 'GLTf_emptyCallback) (type 'item) (enabled t) (parent "/") (id nil))` | `(ok info id)` | 向 `plugins` 栏注册菜单项或分隔线，返回最终分配的节点 `id` |
| `GLT_removeMenuItem(id)` | `(ok info "")` | 按 `id` 精确删除节点（`submenu` 级联删除整棵子树） |
| `GLT_litePlugin(label funcName paramSpecs @optional parent)` | `(ok info id)` | 轻量化插件注册：自动生成参数表单并在点击 `Run` 时调用 `funcName` |
| `GLT_debugOn()` / `GLT_debugOff()` | `t` | 运行期动态开启/关闭 `GLTv_config.logConfig.GLT_debug` |
| `GLT_debug_state()` | 打印输出 | 诊断工具：在 CIW 打印全部核心 `GLTv_*` 全局变量快照 |

- **前置前提**：调用菜单/插件注册接口前必须已加载并初始化 GL_Tools（`GLTv_registry` 已就绪），否则返回 `(nil "GL_Tools not initialized ..." nil)`。

## 2. 层次化菜单注册表与路径契约

### 2.1 节点数据结构

`GLTv_registry.menuItems.plugins` 为树形列表，每个节点为 6 键关联列表：

```lisp
((id "<string>") (label "<string>") (type item|separator|submenu|litePlugin)
 (callback <symbol|list|string|nil>) (enabled t|nil) (children <list|nil>))
```

- `callback` 支持三种形态：函数符号 `'myFunc`、带参调用列表 `'(myFunc arg1 arg2)` 或原始 SKILL 回调字符串；未传时默认绑定占位回调 `GLTf_emptyCallback`。
- `type='submenu` 节点不绑定回调，仅由 `parent` 路径自动创建并承载 `children`；`type='litePlugin` 在 `children` 中保存 `((funcName ...) (paramSpecs ...))` 元数据。

### 2.2 `parent` 路径与 `id` 规则

- **路径格式**：以 `/` 分隔（`"/"` 或 `nil` 表示挂在 `plugins` 顶层；`"/Tools/"` 或 `"/Tools/Layout"` 表示嵌套子菜单）。非法路径直接拒绝。
- **命名安全**：`id` 自动生成时采用 `GLT_Menu_ext_<路径段与label清洗结果>`，非 `[A-Za-z0-9_]` 字符统一替换为 `_`，确保满足 HI 控件符号合法性。
- **删除保护**：`GLT_removeMenuItem(id)` 强制校验 `id` 必须以 `"GLT_Menu_ext_"` 开头，防止误删 `system` 或 `cmd` 栏内置项；目标 `id` 不存在时静默返回成功 `(t "" "")`。

### 2.3 冲突裁决表

| 场景 | 裁决行为 |
| --- | --- |
| 中间路径段不存在 | 自动补建 `type='submenu` 中间节点 |
| 中间路径段已存在且为 `submenu` | 复用该分组，向其 `children` 挂载 |
| 中间路径段已存在但**不是** `submenu` | 拒绝注册，返回 `Cannot mount under '<parent>': '<seg>' is not a submenu` |
| 显式传入 `id` 与已有节点冲突（同位置同 `label`） | 视为脚本 reload，放行并覆盖 |
| 显式传入 `id` 与已有节点冲突（不同位置） | 拒绝注册，返回 `id already exists: <id>` |
| 自动生成 `id` 冲突 | 同位置 reload 复用原 `id`；不同位置按策略消歧 |

> 注：当前实现中 `GLT_addMenuItem` / `GLT_removeMenuItem` 仅更新 `GLTv_registry.menuItems.plugins`，启动期由 `GLT_init` 末尾统一重建菜单；运行期动态增删是否自动触发 `GLTf_rebuildMenu()` 待核定（见 `P-004`）。

## 3. 轻量化插件契约（`GLT_litePlugin`）

`GLT_litePlugin(label funcName paramSpecs @optional parent)` 面向无需手写 HI 界面的纯函数脚本，点击菜单项时惰性创建并复用非阻塞参数表单（缓存于 `GLTv_litePluginForms[id]`），点击 `Run` 按声明顺序采集并转换参数后执行 `apply(funcName args)`。

### 3.1 `paramSpecs` 参数规格

每项格式为 `(promptLabel type [defaultValue])`：

| `type` | HI 控件类型 | 缺省默认值 | `Run` 传参转换 |
| --- | --- | --- | --- |
| `'string` | 文本输入框 | `""` | 原样字符串 |
| `'int` | 文本输入框 | `""` | 字符串经 `atoi` 转整数 |
| `'float` | 文本输入框 | `""` | 字符串经 `atof` 转浮点 |
| `'boolean` | 布尔复选框 | `nil` | 规范为 `t` / `nil` |
| `'file` | 文件选择器（`anyFile`） | `/share/$USER/<safeLabel>` | 字符串路径 |
| `'dir` | 目录选择器（`directoryOnly`） | `/share/$USER/` | 字符串路径 |
| `'libName` | Library 下拉框 | 当前编辑 cellView 的 `libName`（无则 `""`） | 字符串 |
| `'cellName` | Cell 下拉框 | 当前编辑 cellView 的 `cellName`（无则 `""`） | 字符串 |
| `'viewName` | View 下拉框（现行固定 `viewTypes='("schematic")`） | `"schematic"` | 字符串 |

### 3.2 LCV（Library / Cell / View）联动契约

1. **自动补齐上游筛选项**：若 `paramSpecs` 声明了 `'cellName` 或 `'viewName` 但未声明 `'libName`，表单自动在顶部插入隐藏传参的 Library 筛选项；声明了 `'viewName` 但未声明 `'cellName` 时自动插入 Cell 筛选项（自动插入项仅用于下拉筛选，不作为参数传给 `funcName`）。
2. **邻接联动规则**：按声明顺序，`'cellName` 若紧邻 `'libName`（或存在自动 Library 项）则建立 `lib → cell` 联动；`'viewName` 若紧邻 `'cellName`（或存在自动 Cell 项）则建立 `cell → view` 联动；不相邻的额外 `'libName` 字段（如源库/目标库）保持独立不串联。
3. **链接顺序**：存在任意 LCV 联动链时，先调用 `hiInstantiateForm(form)` 再调用 `ddHiLinkFields(...)`；无联动链的纯文本插件不强制实例化，兼容无头测试环境。

## 4. 内置与第三方插件约定

- 插件脚本放置于 `src/plugins/`（内置示例）或用户配置的 `skillSourceDirs` 中，随 `GLT_init` 或 Skill Management 加载时自注册。
- 命名建议：`GLT_<模块名>_<函数名>`，避免与核心前缀 `GLTf_`/`GLTi_`/`GLTv_` 冲突。
- 现有内置示例：`GLT_debug_tools.il`（状态诊断表单）、`GLT_extract_connectivity.il`（自定义 HI 表单插件）、`GLT_lib_swap.il`（`GLT_litePlugin` 轻量插件示例）。
