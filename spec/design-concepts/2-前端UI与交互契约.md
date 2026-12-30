# 前端 UI 与交互契约

> 版本：v1.9
> 日期：2026-12-29
> Supersedes：`v1.8`；旧稿 `h_01_UI_design.md`、`h_补充_add_button_execution_paths.md`、`l_06_workflows.md`、`m_04_function_spec.md`
> 状态：Normative（配置窗口三页功能语义、路径文法与校验合同、CMD 三模式规则、窗口生命周期与 CIW 菜单契约唯一口径）
> 范围：定义用户可见的界面功能、字段语义、交互规则与菜单契约，不规定像素坐标、内部回调函数名或控件封装方式；后端持久化格式见[后端接口与持久化格式](3-后端接口与持久化格式.md)，插件接入见[公开API与插件扩展规范](4-公开API与插件扩展规范.md)。

## 1. 视觉基线与界面约定

界面排版与控件布局以 Virtuoso 实机截图为视觉基线（存放于 `assets/`），本规范冻结功能与交互语义：

| 视图 | 视觉基线图位 | 状态 |
| --- | --- | --- |
| Page 1 — Basic Config | [`assets/page1-basic-config.png`](assets/page1-basic-config.png) | 已补图（见 `P-002`） |
| Page 2 — Skill Management | [`assets/page2-skill-management.png`](assets/page2-skill-management.png) | 已补图（见 `P-002`） |
| Page 3 — CMD Management | [`assets/page3-cmd-management.png`](assets/page3-cmd-management.png) | 已补图（见 `P-002`） |
| CIW `GL_Tools` 菜单栏 | [`assets/ciw-menu.png`](assets/ciw-menu.png) | 已补图（见 `P-002`） |

### 1.1 视觉基线截图

**Page 1 — Basic Config**

![Page 1 — Basic Config](assets/page1-basic-config.png)

**Page 2 — Skill Management**

![Page 2 — Skill Management](assets/page2-skill-management.png)

**Page 3 — CMD Management**

![Page 3 — CMD Management](assets/page3-cmd-management.png)

**CIW `GL_Tools` 菜单栏**

![CIW GL_Tools 菜单栏](assets/ciw-menu.png)

> 注（非规范性）：以上截图采自 Virtuoso 实机中性演示配置（不含私人路径），仅作视觉排版参考。

## 2. 配置窗口三页功能契约

配置窗口为单实例非阻塞三页表单，底部提供窗口级按钮：`OK` / `Apply`（窗口级提交）/ `Cancel` / `Defaults`（以及宿主标准布局自带的 `Help` 按钮）。为避免歧义，下文将窗口底部提交动作统称为**窗口级 `OK`/`Apply`（Submit）**，将 Page 2 内的加载按钮称为**页级 `Apply`（加载脚本）**。

### 2.1 Page 1 — Basic Config

| 功能组 | 可见字段 / 按钮 | 行为契约 |
| --- | --- | --- |
| File Paths | `Config File` + `View` | 只读展示当前配置文件路径；`View` 打开只读文件查看窗口 |
| File Paths | `Cache Dir` + 状态提示 | **插件共享临时缓存目录**（经公开 API `GLT_getCacheDir()` 对外提供，见[公开API §5](4-公开API与插件扩展规范.md)）；输入实时刷新状态提示，Submit 时按 §3 校验 |
| Log Settings | `Log File` + `View` + 状态提示 | 日志文件路径；`View` 打开日志文件查看 |
| Log Settings | `Log to File` / `Log to CIW` | 双通道独立开关，分别控制文件与 CIW 控制台输出 |
| Log Settings | `Max Log Lines` | 非负整数（`0` 表示不限制轮转）；非法字符/数值必须在输入阶段即时拦截 |
| Built-in Plugins | 动态勾选框组（由内置插件声明清单生成） | 展示所有已打包内置插件的启停开关，**全部默认关闭（`nil`）**；勾选/取消为窗口草稿，`Defaults` 全置关闭，`Cancel` 完整回滚，窗口级 Submit 时按差量调用插件启停回调并自动同步 CIW 菜单 |

### 2.2 Page 2 — Skill Management

| 功能组 | 可见字段 / 按钮 | 行为契约 |
| --- | --- | --- |
| Script Scan | 源目录输入 + `Add Source` / `Remove Source` + 目录列表 + `Scan & Add` | 维护源目录及启用态（双击切换）；`Scan & Add` 仅扫描启用目录的一级 `.il`/`.ils` 普通文件，排除工具自身并按路径去重后追加至脚本列表，同步展示扫描统计提示 |
| Script Management | 单脚本路径输入 + `Add` / `Remove` + 脚本列表 | 维护脚本列表及启用态（双击切换）；脚本列表的 `status` 列如实反映本次会话最近一次加载结果，为运行期三态（不落盘）：`"unloaded"`（未加载）、`"loaded"`（最近一次加载成功）、`"failed"`（最近一次 `Apply` 或 `Reload All` 加载失败）；重载失败的脚本在列表内直接标 `"failed"` |
| 加载控制 | 页级 `Apply` / `Reload All` | 页级 `Apply` 仅加载已启用且未在已加载集合中的脚本；`Reload All` 强制重载全部已启用脚本；存在加载失败时必须弹窗汇总失败脚本与可读错误原因 |

### 2.3 Page 3 — CMD Management

| 功能组 | 可见字段 / 按钮 | 行为契约 |
| --- | --- | --- |
| Path Setting | `IL Save Path` + 状态提示 | 命令模式生成 `.il` 脚本的保存目录；**所见即所得**——点击 `Add` 时直接使用当前输入框经 §3 规范化后的合法路径落盘（若当前输入非法则明确弹窗/提示拦截），不再无视新输入写往旧目录 |
| CMD Setting | `Name` / `Confirm on re-run`（重跑提醒）/ `Command`（多行）+ 状态提示 | `Run`：复用 §4 文件行判定试运行当前内容（空内容拦截、**不计入 `executionCount`**；单行文件行直接加载执行，其余文本按 SKILL 表达式求值；失败时必须报告可读错误，反馈方式可为状态提示/CIW 输出或错误弹窗）。`Add`：按 §4 三模式规则入库。`Remove`：从当前窗口草稿移除选中预设——**`'file` 类型仅移除配置引用，`'cmd` 类型将对应受管物理 `.il` 文件记入待删队列，延迟至窗口级 Submit 成功时统一删除**（点 `Cancel` 时取消删除，彻底避免幽灵预设；删文件失败不阻断移除条目） |
| Commands | 预设列表 + `Refresh` / `Insert to Menu` / `Remove from Menu` / `Insert All to Menu`（全开时切为 `Remove All from Menu`）/ `Move to Skill` | 双击列表行将 `Name`/`Confirm on re-run`/`Command` 回填至编辑区（`'cmd` 类型读取物理文件内容回填）；`Refresh` 检查各预设文件修改时间，若变更则清零 `executionCount` 并刷新显示；菜单开关在窗口级 Submit 后同步至 CIW；`Move to Skill` 将选中预设的关联路径复制到 `skillScripts`（默认 `enabled=t`，按路径去重，已存在则跳过并弹窗提示；**不删除原 CMD 预设，也不删除关联 `.il` 文件**） |

## 3. 路径文法与字段校验合同（唯一口径）

- **路径解析与最小形态守卫（彻底交由 CIW 原生解析）**：
  1. **不自造路径解析规则**：所有路径（相对路径、`./`、`../`、`~/`、绝对路径等）统一交由宿主 CIW / 操作系统原生解析（见[后端 §1](3-后端接口与持久化格式.md)），不再以配置文件目录重算相对路径，也不设 `..` 上溯禁令或强制 `./` 前缀；
  2. 校验前先去除首尾空白；空串视为 `Empty`；
  3. 目录类路径（`Cache Dir`、`IL Save Path`、源目录）需非空，拼接子路径时保证尾随 `/`；文件类路径需非空且不得以 `/` 结尾；
  4. `GLT_init` 缺省配置文件路径为 `"./GLT_config.dat"`，由 CIW 原生解析（见[公开API §1](4-公开API与插件扩展规范.md)）。
- **提示状态语义**：实时对比当前输入与已保存配置，区分：`Empty` / 正常（一致）/ `Save required`（合法未提交）/ 格式非法。
- **三类输入校验策略**（由各控件/消费模块自行持有，不耦合底层持久化）：
  1. **路径字段**（`Cache Dir` / `Log File` / `IL Save Path`）：不依赖失焦事件，统一在窗口级 Submit 入口规范化；**若为空或格式非法，必须弹窗明确指出错误字段并中止提交、留在窗口内供用户修改**，严禁静默回退旧值后关窗；
  2. **数值字段**（`Max Log Lines`）：在输入变更阶段即时拒绝非法输入；
  3. **动作级输入**（Add / Run / Scan 等按钮）：在按钮触发入口校验，不合法时通过状态提示或弹窗拦截。

## 4. CMD Add 三模式真值表

点击 `Add` 时，按 `Command` 文本框非空行数与行内容判定模式（空内容直接拦截）。**文件行判定**：去首尾空白后非空、不含空白字符、不以 `/` 结尾且以 `.il` 或 `.ils` 结尾。**合法名称字符集**：`^[A-Za-z0-9_-]+$`；**自动命名**：取文件名去扩展名，非法字符替换为 `_`，全非法或为空则回退 `"untitled"`。

| 判定条件 | 模式 | Name 约束 | 磁盘写入 | 冲突裁决与弹窗策略 |
| --- | --- | --- | --- | --- |
| 1 行且为文件行 | **单行文件**（`type='file`） | 可空（空则自动命名） | 不写盘 | 文件不存在→弹窗确认是否继续；`bothConflict`（同名同路）直接拒绝；`nameConflict`（同名异路）→询问覆盖原条目；`pathConflict`（同路异名）→询问将已有条目的名称更新为新名（保留原路径与计数） |
| ≥2 行且全部为文件行 | **多行文件**（`type='file`） | 忽略；若非空则弹窗确认忽略并清空 Name | 不写盘 | 逐行独立判定（先筛不存在文件，再判冲突；`bothConflict` 归入 `pathConflict` 剩余桶）；无冲突项立即入库，未通过项按“不存在 / 重名 / 重路径”汇总弹窗并将剩余行回填至 `Command` 框供用户修改后再次 Add |
| 其余情形（任意单行或多行非文件行文本） | **命令模式**（`type='cmd`） | **必填**且满足合法字符集 | 立即写入 `<当前规范化 cmdSavePath>/<name>.il`（若当前 `IL Save Path` 非法则先拦截提示；写盘失败弹窗询问重试） | `bothConflict` 与 `nameConflict` 统一按同名冲突询问覆盖（重写物理 `.il` 文件并重置计数）；`pathConflict`（目标物理路径已被其他名称引用）拒绝或询问覆盖；写盘成功后登记预设 |

- **成功后影响链**：更新内存 `cmdPresets`（默认开启菜单挂载、`executionCount=0`、记录当前 `mtime`）→ 刷新 Commands 列表 → 更新状态提示；**单行文件、命令模式与多行全部成功时不清空 Name/Command 输入区**（仅多行存在未通过项时将剩余项回填至 `Command` 框）。配置落盘与 CIW 菜单生效统一在窗口级 Submit 时完成。

## 5. 窗口生命周期合同

### 5.1 打开与复用回退矩阵

配置窗口为单实例复用；每次打开先从磁盘尝试加载配置，并依据本次会话已加载集合刷新脚本状态列后再回填：

| 磁盘加载结果 | 首次创建窗口 | 复用已有窗口 |
| --- | --- | --- |
| 加载成功且非空 | 载入磁盘配置，并按合并键保留内存中的运行期字段 | 同左 |
| 文件不存在或内容为空 | 回退至默认配置 | 保留当前内存配置并记告警日志 |
| 语法/读取失败 | 记告警日志并保留当前内存配置 | 保留当前内存配置并记告警日志 |

- **运行期字段保留口径**：`cmdPresets` 的 `executionCount` 与 `lastModifiedTime` 属于本次会话运行期状态（不落盘，见[后端 §3.3](3-后端接口与持久化格式.md)）。从磁盘重载配置时：(1) `cmdPresets` 以 **`(name, path)` 组合键**匹配内存既有预设，命中时保留内存中的 `executionCount` 与 `lastModifiedTime`（未命中项按 `executionCount=0` 与文件当前 `mtime` 初始化，仅在内存而不在磁盘中的条目随重载丢弃）；(2) 当前会话经 `GLT_debugOn()`/`GLT_debugOff()` 切换的调试日志状态在重开窗口时予以保留，不因打开窗口被磁盘旧值静默覆盖。

### 5.2 提交（`OK` / `Apply`）、`Defaults` 与 `Cancel`

1. **窗口级提交（`OK` / `Apply`）**：
   - 具备防重入保护（异常退出必须释放锁）。
   - **顺序执行**：路径字段规范化与校验（非法则弹窗拦截并中止，不修改状态）→ 整窗采集 → 更新内存生效配置 → 差量同步内置插件启停状态 → 加载已启用未加载脚本并更新运行期三态 → 持久化写盘（失败弹窗询问重试一次）→ 执行本会话 `'cmd` 待删物理 `.il` 文件队列并更新开窗快照 → 刷新路径提示 → 刷新 CMD 栏并重建 CIW 菜单。
   - **写盘失败边界**：因内存更新与脚本加载在写盘之前完成，若写盘失败且用户拒绝重试或重试仍失败，中止后续刷新且不回滚内存配置（内存暂时领先磁盘，直至下次成功保存或重开窗口重载）。
2. **恢复默认（`Defaults`）**：仅将表单输入控件重置为默认值、清空临时输入框并刷新路径提示，**不得修改内存生效配置，也不得写盘**；用户点击窗口级 `OK`/`Apply` 后才生效。
3. **取消（`Cancel` / 关闭窗口）——真取消语义**：
   - **磁盘配置文件**：**不写盘**，磁盘配置文件保持原样；
   - **内存配置**：**立即回滚至打开配置窗口（或上次窗口级 Submit 成功）时保存的快照**，释放窗口句柄与防重入锁；
   - **受管物理 `.il` 文件**：清空本会话 `'cmd` 待删队列，**不删除任何被临时 Remove 的 `.il` 文件**（确保点 `Cancel` 后零幽灵预设；仅命令模式 `Add` 已落盘的新文件保留于磁盘）。

## 6. CIW 菜单栏契约

### 6.1 三栏拼装顺序

CIW Banner 栏挂载名为 `GL_Tools` 的下拉菜单，渲染顺序固定为：

```text
system 栏（config + 分隔线） → plugins 栏（插件树，支持任意深度级联子菜单） → [plugins 非空时自动插入分隔线] → cmd 栏（已启用 CMD 预设）
```

- 空子菜单分组在渲染阶段静默跳过；菜单重建采用“移除旧实例 + 插入新实例”的幂等替换语义。

### 6.2 重建触发点与 CMD 运行期行为

- **菜单重建与自动合并刷新契约**：严格区分**草稿编辑态**与**运行期注册表变更**——
  - **草稿态不刷新**：配置窗口内未点击底部 `OK` / `Apply` 提交前的 CMD 菜单勾选与增删属于窗口草稿，不修改 CIW 菜单（点 `Cancel` 完整回滚；提交成功时统一重建）；
  - **系统级重建点**：首次 `GLT_init` 末尾（异步等待 CIW 就绪）、重复调用 `GLT_init`、配置窗口底部 Submit 成功；
  - **运行期自动合并刷新**：初始化完成后，凡通过 `GLT_addMenuItem`、`GLT_litePlugin` 或 `GLT_removeMenuItem` 成功修改运行期 `plugins` 菜单注册表（含 Skill Management 页内 `Apply` / `Reload All` 加载插件、CIW 手工 `load` 插件或直接调用菜单 API），均自动触发一次**延迟合并重建**——同一批次内连续多次注册/注销合并为单次 CIW 菜单重建（0 抖动、不递归）；初始化前调用仅写入注册表，待首次 `GLT_init` 统一构建（见[公开API §2.3](4-公开API与插件扩展规范.md)）。
- **CMD 菜单项点击契约**：
  1. 查找对应预设（不存在则弹窗告警）；
  2. 对比文件最新 `mtime`：若文件缺失则报错中止；若已变更则清零 `executionCount` 并更新 `mtime`；
  3. 若开启 `Confirm on re-run` 且更新后的 `executionCount > 0`，弹窗二次确认，取消则中止；
  4. 执行文件：成功则 `executionCount + 1`；失败则弹窗展示可读错误信息。
