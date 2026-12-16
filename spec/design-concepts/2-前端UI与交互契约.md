# 前端 UI 与交互契约

> 版本：v1.0
> 日期：2026-12-16
> Supersedes：`h_01_UI_design.md`、`h_补充_add_button_execution_paths.md`、`l_06_workflows.md`、`m_04_function_spec.md`
> 状态：Normative（配置窗口三页语义、路径/Hint 合同、CMD 三模式规则、窗口生命周期与 CIW 菜单契约唯一口径）
> 范围：定义前端对外可见的页面结构、交互契约与状态流转，不规定像素坐标与逐控件内部函数名；后端能力见[后端接口与持久化格式](3-后端接口与持久化格式.md)，插件注册见[公开API与插件扩展规范](4-公开API与插件扩展规范.md)。

## 1. 视觉基线与界面约定

界面排版与控件布局以 Virtuoso 实机截图为视觉基线（由测试/支持侧补齐至 `assets/`），本规范仅冻结字段绑定与交互语义：

| 视图 | 视觉基线图位 | 状态 |
| --- | --- | --- |
| Page 1 — Basic Config | [`assets/page1-basic-config.png`](assets/page1-basic-config.png) | 已补图（见 `P-002`） |
| Page 2 — Skill Management | [`assets/page2-skill-management.png`](assets/page2-skill-management.png) | 已补图（见 `P-002`） |
| Page 3 — CMD Management | [`assets/page3-cmd-management.png`](assets/page3-cmd-management.png) | 已补图（见 `P-002`） |
| CIW `GL_Tools` 菜单栏 | [`assets/ciw-menu.png`](assets/ciw-menu.png) | 已补图（见 `P-002`） |

### 1.1 视觉基线截图

> 截图环境：Virtuoso IC6.1.8-64b（WSL2，Xvfb + openbox），加载 `release/GL_Tools.il`（`V0.94Beta`）并使用合成演示配置；图中路径均为 `/tmp/glt/...` 中性路径，不含私人环境信息。

**Page 1 — Basic Config**

![Page 1 — Basic Config](assets/page1-basic-config.png)

**Page 2 — Skill Management**

![Page 2 — Skill Management](assets/page2-skill-management.png)

**Page 3 — CMD Management**

![Page 3 — CMD Management](assets/page3-cmd-management.png)

**CIW `GL_Tools` 菜单栏**

![CIW GL_Tools 菜单栏](assets/ciw-menu.png)

## 2. 配置窗口三页契约

配置窗口为单实例非阻塞 Tab 表单，底部提供标准按钮（`OK` / `Apply` / `Cancel` / `Defaults`）。

### 2.1 Page 1 — Basic Config

| 区域 | 字段 / 动作 | 绑定配置项 | 契约说明 |
| --- | --- | --- | --- |
| File Paths | Config File + `View` | `GLTv_bootstrap.configFilePath` | 只读展示当前配置文件路径；`View` 用外部只读视图打开 |
| File Paths | Cache Dir + Hint | `GLTv_config.cacheDir` | 目录路径；输入实时刷新 Hint，Submit 时规范化并校验 |
| Log Settings | Log File + `View` + Hint | `logConfig.logFilePath` | 文件路径；`View` 打开日志文件 |
| Log Settings | Log to File / Log to CIW | `logConfig.logToFile` / `logToCIW` | 布尔开关，分别控制文件与 CIW 双通道输出 |
| Log Settings | Max Log Lines | `logConfig.maxLogLines` | 非负整数（`0` 表示不限制轮转）；非法输入阻止提交 |

### 2.2 Page 2 — Skill Management

| 区域 | 字段 / 动作 | 绑定配置项 / 行为 |
| --- | --- | --- |
| Script Scan | 源目录输入 + `Add` / `Remove` + 源目录列表 + `Scan` | 维护 `skillSourceDirs`（`(path enabled)`）；列表双击切换启用态；`Scan` 仅扫描启用目录的一级 `.il`/`.ils` 文件，去重并排除工具自身后追加到脚本列表，同时更新状态提示 |
| Script Management | 单脚本路径输入 + `Add` / `Remove` + 脚本列表 | 维护 `skillScripts`（内存四元 `(enabled name status path)`）；双击切换启用态；新增脚本初始状态为 `"unloaded"` |
| Script Management | `Apply` / `Reload All` | `Apply` 仅加载已启用且未加载脚本；`Reload All` 强制重载全部已启用脚本；完成后同步 `GLTv_registry.loadedPaths` 并刷新列表状态，存在失败时弹窗汇总 |

### 2.3 Page 3 — CMD Management

| 区域 | 字段 / 动作 | 绑定配置项 / 行为 |
| --- | --- | --- |
| Path Setting | CMD Save Path + Hint | `GLTv_config.cmdSavePath`；用于存放「命令模式」生成的 `.il` 脚本文件 |
| CMD Setting | Name / Reminder / Command（多行）+ Hint | 录入或编辑 CMD；`Run` 直接试运行当前内容（空内容拦截），`Add` 按 §4 三模式规则入库，`Remove` 删除选中预设 |
| Commands | 预设列表 + `Refresh` / `Insert to Menu` / `Remove from Menu` / `Toggle All` / `Move to Skill` | 维护 `cmdPresets`；`Refresh` 刷新文件状态与计数显示；菜单开关控制 `menuEnabled`（Submit 后同步 CIW 菜单）；`Move to Skill` 将选中预设迁移至 `skillScripts`（已存在则跳过并提示） |

## 3. 路径输入与 Hint 合同

- **允许格式**：绝对路径（`/` 开头）或相对路径（`./` 开头，由后端消费时统一转为绝对路径）；目录类字段规范化为尾随 `/`。
- **Hint 状态集合**：对比当前表单值与 `GLTv_config` 已保存值，输出 `Empty` / 正常（空白或一致）/ `Save required`（合法但未保存）/ `Invalid path format`（或目录格式错误）。
- **Blur 触发边界**：为规避 Virtuoso HI symbol callback 下 `modifyCallback` 联动触发 `callback` 的平台缺陷，三个路径字段不绑定失焦回调，统一在窗口 **Submit 入口**集中执行规范化与非法值回退。

## 4. CMD Add 三模式真值表

点击 `Add` 时，按 Command 文本框非空行数与行内容自动判定模式（空内容直接拦截）：

| 判定条件 | 模式 | Name 约束 | 磁盘写入 | 冲突裁决与弹窗策略 |
| --- | --- | --- | --- | --- |
| 1 行且为文件路径格式 | **单行文件** | 可空（空则由文件名去后缀自动生成） | 不写盘 | 文件不存在→确认继续；`bothConflict`（同名同路）直接拒绝；`nameConflict`→询问覆盖；`pathConflict`→询问自动重命名 |
| ≥2 行且全部为文件路径格式 | **多行文件** | 忽略（不生效，逐行自动命名） | 不写盘 | 逐行处理：先过不存在文件、再过冲突项；成功项立即入库，失败/未确认项保留回填至 Command 框并弹窗汇总 |
| 其余情形（任意单行或多行非文件路径文本） | **命令模式** | **必填**且须符合合法标识 | 写入 `<cmdSavePath>/<name>.il` | 同名冲突询问覆盖；写盘成功后构造 preset 并刷新预设列表 |

- **成功后影响链**：更新内存 `GLTv_config.cmdPresets`（默认 `menuEnabled=t`、`executionCount=0`、记录当前 `mtime`）→ 刷新 Commands 列表 → 清空输入区（多行模式仅保留未通过项）→ 更新 `cmdHintLabel`。持久化与 CIW 菜单生效统一在窗口 Submit 时完成。

## 5. 窗口生命周期合同

1. **打开与复用（`GLTf_openConfigForm`）**：
   - 窗口未创建则新建，已存在则复用；每次打开均从磁盘重新加载配置，并通过掩码合并**保留内存中 `cmdPresets` 的运行期字段**（`executionCount` 与 `lastModifiedTime`），防止未落盘的执行计数丢失；加载失败时回退至默认配置或缓存配置。
   - 依据 `GLTv_registry.loadedPaths` 重建 `skillScripts` 状态列后再回填表单。
2. **提交（`OK` / `Apply` → `GLTf_submitCB`）**：
   - 受 `GLTv_doneInProgress` 防重入锁保护（`unwindProtect` 保证异常必释放）。
   - 严格按顺序执行：**路径规范化 → 整窗采集与校验（失败即中止）→ 更新 `GLTv_config` → 加载已启用未加载脚本并同步状态 → 写盘持久化（失败询问重试一次）→ 刷新路径 Hint → 重建 `cmd` 菜单栏与 CIW 菜单**。
3. **恢复默认（`Defaults`）**：仅将表单输入控件重置为 `GLTv_bootstrap.defaults` 并清空临时输入框、刷新 Hint，**不修改 `GLTv_config` 也不写盘**，用户需点击 `OK`/`Apply` 才会生效。
4. **取消（`Cancel` / 关闭窗口）**：销毁窗口句柄引用、释放重入锁，不写盘。

## 6. CIW 菜单栏契约

### 6.1 三栏拼装顺序

CIW Banner 栏挂载名为 `GL_Tools`（符号 `GLT_Menu`）的下拉菜单，渲染顺序固定为：

```text
system 栏（config + 分隔线） → plugins 栏（插件树，支持任意深度级联 submenu） → [plugins 非空时自动插入分隔线] → cmd 栏（已启用 CMD 预设）
```

- `submenu` 节点若 `children` 为空则在渲染阶段静默跳过（规避 `hiCreatePulldownMenu` 不接受空列表的平台限制）。
- 重建菜单时先从 CIW Banner 栏定位并移除旧 `GLT_Menu`，再插入新对象至末尾。

### 6.2 刷新时机与 CMD 运行期行为

- **重建触发点**：`GLT_init` 启动末尾（通过 `hiEnqueueCmd` 延迟执行以等待 CIW 就绪）、`GLT_init` 重复调用刷新、配置窗口 Submit 成功。
- **CMD 菜单项点击契约**：
  1. 查对应 preset（不存在则弹窗告警）；
  2. 读取文件最新 `mtime`：若与记录值不同，清零 `executionCount` 并更新 `mtime`；
  3. 若 `reminderEnabled=t` 且更新后的 `executionCount > 0`，弹窗确认是否重复执行，取消则中止；
  4. 调用后端执行文件：成功则 `executionCount + 1`；失败则弹窗展示真实错误信息。
