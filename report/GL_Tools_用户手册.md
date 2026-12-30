# GL_Tools 用户手册

> **版本**：V1.1.1
> **日期**：2026-12-30
> **面向读者**：Cadence Virtuoso EDA 用户、SKILL 脚本开发者
> **规范基线**：`SPEC-2026-12-29-r11`

---

## 目录

1. [概述](#一概述)
2. [快速开始](#二快速开始)
3. [界面说明](#三界面说明)
   - [3.1 菜单栏](#31-菜单栏)
   - [3.2 Basic Config — 基础配置](#32-basic-config--基础配置)
   - [3.3 Skill Management — 脚本管理](#33-skill-management--脚本管理)
   - [3.4 CMD Management — 命令管理](#34-cmd-management--命令管理)
   - [3.5 窗口级按钮](#35-窗口级按钮)
4. [操作指南](#四操作指南)
   - [4.1 初始配置](#41-初始配置)
   - [4.2 扫描与管理脚本](#42-扫描与管理脚本)
   - [4.3 创建 CMD 预设](#43-创建-cmd-预设)
   - [4.4 执行命令](#44-执行命令)
   - [4.5 日志查看与排错](#45-日志查看与排错)
5. [配置文件](#五配置文件)
6. [插件与扩展](#六插件与扩展)
7. [常见问题](#七常见问题)
8. [版本信息](#八版本信息)

---

## 一、概述

**GL_Tools** 是一个面向 Cadence Virtuoso 平台的 **SKILL 脚本管理与命令执行工具**，直接集成到 CIW（Command Interpreter Window）的菜单栏中。它提供一个三页配置窗口，帮助你：

- **集中管理 SKILL 脚本**：配置源目录、扫描 `.il` / `.ils` 文件、按需启用/禁用、一键加载或重载
- **创建可复用的命令预设**：将常用的文件路径或 SKILL 表达式封装为命名 CMD，支持单文件、批量文件、命令表达式三种模式
- **从 CIW 菜单快速执行**：启用的 CMD 预设自动出现在菜单栏中，一键执行，并跟踪执行计数和文件修改时间
- **接入第三方工具**：其他 SKILL 工具可通过插件接口把自己的菜单挂到 GL_Tools 菜单下（见[插件与扩展](#六插件与扩展)）
- **声明式内置插件**：打包内置插件默认全关，在 Basic Config 中动态勾选启停，Submit 时自动同步菜单
- **完整的日志系统**：支持同时输出到 CIW 和文件，自动轮转避免日志无限增长
- **持久化配置**：所有设置为 S-expression 格式的配置文件，可维护多套配置在不同项目间切换

### 适用场景

| 场景 | 如何使用 |
|------|---------|
| 日常 EDA 脚本集合 | 将多个脚本目录加入源目录，Scan 后统一管理加载 |
| 项目切换 | 维护不同的 `.dat` 配置文件，启动 Virtuoso 时指定不同配置 |
| 快捷命令入口 | 把常用 `load` 路径或 SKILL 表达式做成 CMD 预设，菜单一键执行 |
| 团队工具分发 | 第三方工具通过插件接口挂载到 GL_Tools 菜单，随脚本加载自动出现 |

---

## 二、快速开始

### 2.1 环境要求

- **平台**：Cadence Virtuoso IC6.1.8+（需 CIW 支持 `hiCreatePulldownMenu` 等 SKILL UI 函数）
- **文件**：`GL_Tools.il`（单文件装配体，约 7300 行，含自动打包的内置插件）

### 2.2 安装

将 `GL_Tools.il` 放到 Virtuoso 可访问的路径，然后在 CIW 中输入：

```lisp
loadi("/path/to/GL_Tools.il")
GLT_init()
```

零参 `GLT_init()` 默认使用 `./GLT_config.dat`（由 CIW 原生解析）；也可显式传入配置文件路径（如 `GLT_init("/path/to/your/GLT_config.dat")`）。加载时会自动把装配体自身路径登记好，无需额外参数。

> **提示**：也可以将上述两行加入你的 `~/.cdsinit` 文件，每次启动 Virtuoso 时自动加载 GL_Tools。菜单项通过延时机制注册，确保在 GUI 事件循环启动后正确挂载。

### 2.3 首次运行

首次运行时，如果配置文件不存在或为空，各功能模块使用以下默认值工作；在配置窗口首次提交后生成或写入配置文件：

| 配置项 | 默认值 |
|--------|--------|
| `cacheDir` | `./cache/` |
| `cmdSavePath` | `./cmd/` |
| `logFilePath` | `./GLT.log` |
| `logToFile` | `true` |
| `logToCIW` | `true` |
| `maxLogLines` | `500` |
| `skillSourceDirs` / `skillScripts` / `cmdPresets` / `builtinPlugins` | 空（内置插件全部关闭） |

> 默认路径与所有用户路径统一交由 CIW / 操作系统原生解析，支持相对路径、`./`、`../`、`~/`、环境变量与绝对路径；配置持久化保留用户输入路径原串。
>
> 相对路径按 CIW 当前工作目录由宿主原生解析。`GLT_getCacheDir()` 会通过 `simplifyFilename` 返回规范绝对路径。

初始化成功后，CIW 日志中会打印 `GL_Tools initialized`，同时 CIW 菜单栏末尾出现 **GL_Tools** 下拉菜单。

> **注意**：同一 Virtuoso 会话内重复执行 `GLT_init` 只会刷新菜单，**不会切换配置文件**；若显式传入与当前配置不同的非空路径，会在 CIW 输出 `WARN` 并沿用原配置。切换配置需要重启 Virtuoso 后指定新的 `.dat` 路径。

---

## 三、界面说明

### 3.1 菜单栏

| 菜单项 | 说明 |
|--------|------|
| **config** | 打开配置窗口 |
| `———` (分隔线) | 分割固定项与扩展项 |
| **第三方工具项** | 由插件通过 `GLT_addMenuItem` / `GLT_litePlugin` 注册，可带多级子菜单 |
| `———` (分隔线) | 仅当存在第三方工具项时显示 |
| **CMD 预设** | 启用了菜单的 CMD 预设，动态生成，显示为 CMD 名称 |

点击 CMD 菜单项时的行为：

1. 检查目标文件是否被外部修改（对比修改时间）。若有变化，则清零执行计数并更新记录
2. 若该 CMD 启用了"再次执行确认"，且执行次数 > 0，则弹出确认对话框
3. 执行命令内容（文件通过 `load` 执行，SKILL 表达式通过 `evalstring` 执行）
4. 成功后执行计数 +1；失败则弹出失败原因，不增加计数

### 3.2 Basic Config — 基础配置

```
┌─ File Paths ──────────────────────────────────┐
│ Config File: [/path/to/GLT_config.dat ]  [View]│
│ Cache Dir:   [/path/to/cache      ] [Browse]  │
│ [cache dir hint text                     ]    │
└────────────────────────────────────────────────┘
┌─ Log Settings ────────────────────────────────┐
│ Log File:    [/path/to/log        ] [Browse]  │
│ [log state hint text                     ]    │
│ [v] Log To File         [v] Log To CIW        │
│ Max Log Lines: [500                    ]      │
└────────────────────────────────────────────────┘
┌─ Built-in Plugins ────────────────────────────┐
│ [ ] Debug Panel      [ ] Setup Manager        │
└────────────────────────────────────────────────┘
```

这一页设置文件路径和日志参数。

**File Paths（文件路径）**

- **Config File**：当前使用的配置文件路径（只读，由首次 `GLT_init` 参数决定；零参时为 `./GLT_config.dat`）。
- **View**：点击打开配置文件查看（不存在时弹窗提示）。
- **Cache Dir**：插件共享临时缓存目录，支持绝对路径、相对路径、`./`、`../`、`~/` 与环境变量路径。插件通过 `GLT_getCacheDir()` 获取经 CIW 原生 `simplifyFilename` 规范化的绝对路径并自动创建；输入框自带 **Browse** 目录选择按钮，下方提示告诉你路径状态：
  - `Empty` — 未填写
  - （空白）— 与已保存值一致
  - `Save required` — 已修改但未保存
  - `Invalid path format` — 格式非法（窗口级 Submit 会弹窗指出字段并中止，不会静默回退）

**Log Settings（日志设置）**

- **Log File**：日志文件路径，支持绝对路径或各类相对路径（不得以 `/` 结尾），自带 **Browse** 文件选择按钮。
- **View**：点击打开日志文件查看（若文件不存在会提示）。
- **Log To File** / **Log To CIW**：勾选控制日志输出目标。两个独立开关，可以只开一个或同时开启。
- **Max Log Lines**：日志文件最大行数。设为 `0` 表示不限制。超过上限时当前日志自动重命名为 `.bak`，新日志从头开始写入。

**路径格式规则**：路径统一交由 CIW 原生解析，支持普通相对路径、`./`、`../`、`~/`、环境变量与绝对路径。最小形态守卫仅要求目录类路径非空并自动补尾随 `/`，文件类路径非空且不得以 `/` 结尾；为空或文件以 `/` 结尾时，点击底部 OK/Apply 会弹窗指明字段并中止提交。

**Built-in Plugins（内置插件）**

- 勾选框组由当前装配体内的内置插件声明元数据动态生成，不硬编码具体插件名称；首批为 Debug Panel、Setup Manager。
- 所有内置插件**默认关闭**；勾选/取消只是窗口草稿。点击 **Defaults** 会将全部内置插件置为未勾选（不改内存与磁盘，Submit 后生效）；**Cancel** 完整回滚，不改变当前生效插件与菜单。
- 窗口级 **OK/Apply** 才按 `(key, bool)` 采集 `builtinPlugins` 配置并执行差量同步：新启用项调用 `enableFn` 并同步菜单，取消勾选项自动移除其全部菜单并调用可选 `disableFn`；已启用且未变化的插件不会重复初始化。

### 3.3 Skill Management — 脚本管理

```
┌─ Script Scan ─────────────────────────────────┐
│ Source Dir: [_____________________] [Browse]   │
│ [Add Source] [Remove Source]                   │
│ ┌─ Scan Source Dirs ─────────────────────────┐ │
│ │ Scan  Source Dir               (可排序)    │ │
│ │  v    /skills/dir1        ⇔ 双击切换使能   │ │
│ │  x    /skills/dir2                         │ │
│ └────────────────────────────────────────────┘ │
│ [Scan & Add]   [Scanned N, Added M, Skipped K] │
└────────────────────────────────────────────────┘
┌─ Script Management ──────────────────────────┐
│ Script Path: [_____________________] [Browse]  │
│ [Add Script] [Remove Script] [Apply] [Reload All] │
│ ┌─ Skills ───────────────────────────────────┐ │
│ │ Use  Name   Status    Path       (可排序)  │ │
│ │  v   a.il   loaded    /sk/dir1/a.il   ⇔    │ │
│ │  x   b.il   unloaded  /sk/dir2/b.il        │ │
│ └────────────────────────────────────────────┘ │
└────────────────────────────────────────────────┘
```

这一页管理你的 SKILL 脚本：指定源目录、扫描脚本、按需加载。

**Script Scan（脚本扫描）**

- **Source Dir**：输入脚本所在的目录路径（可 Browse 选择），点击 **Add Source** 加入源目录列表。重复路径会弹窗提示。
- 源目录报表：列出所有已添加的源目录。`Scan` 列显示 `v`（参与扫描）或 `x`（跳过），**双击行**可切换。单击列标题可排序。
- **Remove Source**：选中报表中的源目录后点击移除（不影响已扫描到的脚本）。
- **Scan & Add**：扫描所有 `Scan=v` 的目录下**一级**的 `.il` / `.ils` 文件（排除 GL_Tools 自身），与已有列表去重后加入下方脚本列表。新脚本默认启用、状态为"未加载"，等 Apply 时才真正加载。扫描完成后统计标签显示 `Scanned N, Added M, Skipped K`，有跳过项时弹窗列出原因（非普通文件 / 已在列表中）。

**Script Management（脚本管理）**

- **Script Path**：也可以手动输入或 Browse 选择单个脚本路径，点击 **Add Script** 直接加入列表。
- 脚本报表：四列：`Use`（启用/禁用，**双击切换**）、`Name`（文件名）、`Status`（`unloaded` 未加载 / `loaded` 最近一次加载成功 / `failed` 最近一次 Apply 或 Reload All 失败）、`Path`（完整路径）。所有列可排序。
- **Remove Script**：选中报表中的脚本后移除。
- **Apply**：加载所有启用但尚未加载的脚本。只加载新增的，不重复加载已有脚本。
- **Reload All**：强制重新加载所有启用的脚本（含已加载的）。适合脚本代码被修改后需要刷新的场景。

> Apply 和 Reload All 都会在加载失败时弹窗列出失败项，失败脚本在列表内标记 `failed`（仍不阻塞后续脚本）。
>
> 页内 Apply / Reload All 加载的新插件脚本在注册成功后会自动合并刷新 CIW 菜单，无需再点窗口底部 OK。

### 3.4 CMD Management — 命令管理

```
┌─ Path Setting ────────────────────────────────┐
│ IL Save Path: [____________________] [Browse]  │
│ [save path hint text                     ]    │
└────────────────────────────────────────────────┘
┌─ CMD Setting ─────────────────────────────────┐
│ Name:    [___________]  [v] Confirm on re-run │
│ Command: [________________________]  [Run]    │
│          [________________________]           │
│ [ Add ]  [ Remove ]  [hint text          ]    │
└────────────────────────────────────────────────┘
┌─ Commands ────────────────────────────────────┐
│ [Insert to Menu] [Remove from Menu] [Refresh] │
│ ┌─┬───┬──────┬──────────┬───┬──────────┬──┐   │
│ │Menu│Src│Name│ Path    │Cnt│ Modified │Rem│   │
│ │ v │cmd│LoadEM│/save/EM.il│3│2026-05-15│ v│   │
│ └─┴───┴──────┴──────────┴───┴──────────┴──┘   │
│ [Insert All to Menu]        [Move to Skill]   │
└────────────────────────────────────────────────┘
```

这一页创建和管理可复用的命令预设（CMD）。创建的 CMD 可以出现在 GL_Tools 菜单中，点击即可执行。

**Path Setting（路径设置）**

- **IL Save Path**：命令模式下生成的 `.il` 文件保存到哪里（自带 Browse 目录选择）。点击 Add 时直接读取当前框内规范化路径；框内路径非法会提示并拦截，不会写往旧目录。

**CMD Setting（命令设置）**

- **Name**：给 CMD 起个名字。单文件模式自动从文件名提取，多文件模式自动生成，命令模式需要手动填写。
- **Confirm on re-run**：勾选后，该 CMD 从菜单第 2 次执行起会弹出确认框，防止误操作。
- **Command**：三行输入区。在这里写入文件路径或 SKILL 代码，然后点 **Add** 创建预设，或点 **Run** 直接执行（不创建预设，不计次数）。

**Add 的三种模式**

根据 Command 内容自动判定：

| 模式 | 什么时候触发 | 效果 |
|------|------------|------|
| 单行文件 | 恰好一行文件路径（以 `/` 或 `./` 开头、以 `.il`/`.ils` 结尾） | 创建一个指向该文件的 CMD，Name 留空时自动从文件名提取 |
| 多行文件 | 两行及以上，且每行都是文件路径 | 批量创建多个 CMD，Name 自动生成。各条目独立处理，成功的入库，失败的分类回填 |
| 命令表达式 | 不符合以上两条（如 `printf("hello")`） | 将内容存为 `.il` 文件（保存到 IL Save Path），然后创建指向它的 CMD。**Name 必填** |

> 多行模式下如果你填了 Name，会弹窗提醒 Name 将被忽略（因为每行各自从文件名命名）。

**冲突处理**

Add 时可能遇到冲突，会弹出对话框让你选择：

| 遇到什么 | 可以怎么处理 |
|---------|------------|
| 文件路径不存在 | 继续添加（Yes）或取消（No） |
| 名称已被占用 | 覆盖旧 CMD（Overwrite）或取消（Cancel） |
| 文件路径已被其他 CMD 引用 | 自动换一个新名称再添加（Rename）或取消（Cancel） |
| 命令模式写文件失败 | 重试（Yes）或取消（No） |
| 多行导入部分失败 | 成功的先入库，失败条目按"不存在 / 名称占用 / 已存在"分类回填到输入框并弹窗展示详情 |

**Commands（命令报表）**

这里列出所有已创建的 CMD 预设。七列：`Menu`（菜单中是否显示）、`Src`（`cmd`=命令文件 / `file`=外部文件）、`Name`、`Path`、`Cnt`（已执行次数）、`Modified`（文件最后修改时间）、`Rem`（是否开启再次确认）。所有列可排序。

- **双击某一行**：将该 CMD 的信息回填到上方编辑区（Name、Reminder、Command），方便修改后重新 Add。
- **Insert to Menu / Remove from Menu**：控制选中的 CMD 是否出现在菜单中。注意这只是标记，**实际菜单在 OK 或 Apply 时才更新**。
- **Insert All to Menu**：一键将所有 CMD 加入菜单（全部已加入时按钮变为 **Remove All from Menu**，一键全部移除）。
- **Refresh**：刷新所有 CMD 的文件修改时间。如果文件被外部修改过，执行计数会归零。
- **Remove**：从当前窗口草稿移除选中的 CMD。文件类仅移除引用；命令类将对应 `.il` 文件记入待删队列，只有底部 OK/Apply 提交成功才真正删除，点 Cancel/关闭窗口则恢复预设且保留文件。
- **Move to Skill**：将选中的 CMD 转移到脚本管理页的脚本列表（状态为 unloaded），后续可用 Apply 加载。已在脚本列表中的会跳过并弹窗提示。

### 3.5 窗口级按钮

窗口底部按钮对三页内容统一生效（窗口为**单实例、非模态**——打开期间可以继续操作 Virtuoso）：

| 按钮 | 作用 |
|------|------|
| **OK** | 保存所有修改（加载脚本 → 写配置文件 → 更新菜单），然后关闭窗口 |
| **Apply** | 同 OK，但不关闭窗口，可以继续编辑 |
| **Cancel**（含 X / Esc） | 恢复打开窗口（或上次提交）时的配置快照，清空待删队列；不删除任何被临时 Remove 的 `.il` 文件 |
| **Defaults** | 将所有输入框恢复为默认值并清空输入区。**不写盘**——点 OK 或 Apply 才会保存 |

> OK / Apply 保存时：路径类配置字段为空或非法会弹窗明确指出字段与原因并中止提交、留在窗口内；写盘失败会弹窗询问是否重试。保存成功后 CIW 菜单立即更新。
>
> 打开配置窗口时会重新从磁盘读取配置（**保留本次会话中的执行计数与修改时间**），因此菜单执行 CMD 累计的计数不会因为打开窗口而丢失。`executionCount` 与 `lastModifiedTime` 属于运行期内存状态，不写入 `.dat`；重启 Virtuoso 后新条目以 `executionCount=0` 与关联文件当前 `mtime` 初始化。

---

## 四、操作指南

### 4.1 初始配置

1. 打开 **GL_Tools → config**
2. 在 **Basic Config** 页设置缓存目录、日志文件路径和日志参数
3. 点击 **Apply** 保存（不关闭窗口，可继续配置其他页）

### 4.2 扫描与管理脚本

1. 切换到 **Skill Management** 页
2. 在 **Source Dir** 输入或 Browse 选择你的 SKILL 脚本目录路径，点击 **Add Source**
3. 重复步骤 2 添加所有需要管理的目录
4. 点击 **Scan & Add**：GL_Tools 自动扫描所有启用目录中的 `.il` / `.ils` 文件，去重后加入脚本列表
5. 在脚本报表中，双击不需要的脚本将其禁用（`Use` 列变为 `x`）
6. 点击 **Apply** 加载启用的脚本。状态列会更新为 `loaded`
7. 点击 **OK** 保存配置并关闭窗口

> **后续维护**：源目录中添加新脚本后，再次打开配置窗口 → Scan & Add 即可增量更新。修改后的脚本点击 **Reload All** 强制重载。

### 4.3 创建 CMD 预设

#### 场景 A：为单个脚本文件创建快捷入口

1. 切换到 **CMD Management** 页
2. 在 **Command** 区域输入或粘贴脚本文件的完整路径
3. 点击 **Add**（Name 自动提取，模式自动判定为单行文件）
4. 在报表中选中新 CMD，点击 **Insert to Menu**
5. 点击 **OK** 提交，菜单中出现该 CMD 项

#### 场景 B：批量导入多个脚本

1. 在 **Command** 区域粘贴多个文件路径（每行一个）
2. 点击 **Add**。Name 字段被忽略，每个文件路径自动命名
3. 成功的条目直接入库；失败/冲突的条目通过对话框处理并回填到输入区
4. 完成后点击 **OK** 提交

#### 场景 C：创建 SKILL 表达式快捷命令

1. 设置 **IL Save Path**（命令文件保存目录）
2. 在 **Name** 输入一个有意义的名称（必填，仅允许字母、数字、下划线、连字符）
3. 在 **Command** 输入 SKILL 表达式，如 `printf("Hello GL_Tools\n")`
4. 点击 **Add**：GL_Tools 将表达式写入 `<IL Save Path>/<Name>.il`，以文件引用方式创建 CMD
5. 勾选 **Confirm on re-run** 可启用执行确认
6. 在报表中点击 **Insert to Menu**
7. 点击 **OK** 提交

### 4.4 执行命令

有两种执行方式：

| 方式 | 操作 | 适用场景 |
|------|------|---------|
| **菜单点击** | CIW 菜单 → CMD 名称 | 最快捷，日常使用 |
| **直接 Run** | 在 Command 输入内容，或双击报表回填后 → 点击 **Run** | 测试、临时执行、不创建预设 |

Run 按钮按内容自动判定模式：文件路径逐行 `load`（每行结果打印到 CIW）；其他内容按 SKILL 表达式执行并打印返回值。Run 不计数、不创建预设。

### 4.5 日志查看与排错

- 日志同时输出到 CIW 和文件时，格式为带时间戳和级别的前缀：`[时间][级别] 内容`
- 日志级别：`ERROR` > `WARN` > `INFO` > `DEBUG`
- DEBUG 级别日志默认关闭，可在 CIW 中调用 `GLT_debugOn()` 开启、`GLT_debugOff()` 关闭；该开关为当前会话内存态，重开配置窗口时不会被磁盘旧值覆盖，窗口级 Submit 后才持久化 `GLT_debug`
- 日志文件达到 `maxLogLines` 后自动轮转为 `.bak`，避免文件无限增长
- 在 Basic Config 页点击 **View** 可快速打开日志文件

### 调试接口

| 函数 | 说明 |
|------|------|
| `GLT_debugOn()` | 开启 DEBUG 级别日志 |
| `GLT_debugOff()` | 关闭 DEBUG 级别日志 |
| `GLT_debug_state()` | 打印核心运行态的只读摘要到 CIW（启动环境、配置、注册表、版本、日志计数、菜单句柄） |

---

## 五、配置文件

GL_Tools 的所有设置、脚本列表和 CMD 预设都保存在 `.dat` 配置文件中。你可以在不同项目间维护多套配置：

```lisp
; 项目 A 的 .cdsinit：
loadi("/path/to/GL_Tools.il")
GLT_init("/home/user/project_a/GLT_config.dat")

; 项目 B 的 .cdsinit：
GLT_init("/home/user/project_b/GLT_config.dat")
```

> **注意**：
> - 配置文件由 GL_Tools 自动生成和维护，请通过配置窗口操作，不要手动编辑。如果配置文件损坏，删除后重启 Virtuoso 重新 `GLT_init` 即可用默认值重建。
> - 同一会话内无法用 `GLT_init` 切换配置（重复调用只会刷新菜单；显式传入不同非空路径会输出 WARN 并沿用原配置），切换配置需要重启 Virtuoso。
> - 主配置是通用 S-expression KV 表（每行 `(key value)`）。持久化层不绑定业务键，未知顶层键与 `logConfig` 未知子键在窗口保存时原样保留；各控件模块自行处理缺失键和非法类型的默认值回退。
> - `cmdPresets` 的 `executionCount` / `lastModifiedTime` 为运行期字段，不落盘；重载时按 `(name, path)` 保留内存态，新条目从 0 与文件当前 `mtime` 初始化。
> - `builtinPlugins` 保存内置插件启停开关表 `((key bool) ...)`；缺失的 key 一律视作关闭，未声明的未知 key 原样保留。
> - 插件轻量键值独立保存在同目录的 `GLT_registry.dat`，通过 `GLT_regGet` / `GLT_regSet` / `GLT_regRemove` / `GLT_regKeys` 即时代存，不会污染主配置。

---

## 六、插件与扩展

GL_Tools 提供两套面向第三方工具/脚本的接入方式，都通过 CIW 菜单使用：

| 方式 | 适合场景 | 文档 |
|------|---------|------|
| **GLT_addMenuItem** | 自定义表单、自定义逻辑的完整工具 | [第三方插件开发指南](第三方插件开发指南.md) |
| **GLT_litePlugin** | 只需"填参数 → 调函数"的表单式小工具，一行注册 | [轻量化插件开发指南](轻量化插件开发指南.md) |

第三方工具注册的菜单项出现在 GL_Tools 菜单的 `config` 分隔线之后，可组织为多级子菜单。如果你使用团队分发的插件脚本，只需把它们放进源目录扫描加载即可；也可以在 CIW 中直接 `load` 插件文件。

随单文件装配体分发、默认关闭并在 Basic Config 中启停的内置插件位于 `src/builtin_plugins/*.il`。文件末尾只调用 `GLT_registerBuiltinPlugin(key label enableFn @optional disableFn)` 登记元数据；加载阶段不挂菜单、不读配置、不安装运行期钩子。启用后由框架以 `errset` 隔离调用回调并自动同步菜单。

`src/plugins/` 下的 Extract Connectivity、Lib Swap A->B 是独立外部示例插件，不打包进单文件；需要时用 `load` 或 Skill Management 加载，文件自身调用 `GLT_addMenuItem` / `GLT_litePlugin` 完成自注册。

> 会话中途 `load` 的插件会在当前批处理结束后自动合并刷新到 CIW 菜单；初始化前 `load` 的插件在首次 `GLT_init()` 时统一出现。窗口内 CMD 页的菜单草稿修改仍在底部 OK/Apply 提交后统一生效。

插件数据与缓存接口：

| 接口 | 用途 |
|------|------|
| `GLT_getCacheDir()` | 返回已绝对化且带尾随 `/` 的插件共享缓存目录（不存在时自动创建） |
| `GLT_regGet` / `GLT_regSet` / `GLT_regRemove` / `GLT_regKeys` | 读写配置文件同目录的 `GLT_registry.dat` 中的扁平键值（即时落盘） |
| `GLT_registerBuiltinPlugin(key label enableFn @optional disableFn)` | 登记声明式内置插件元数据，返回 `(ok info)`；只登记、不启动 |

---

## 七、常见问题

### Q: 菜单没有出现？

A: GL_Tools 使用延迟注册机制。如果从 `.cdsinit` 加载，菜单会在 GUI 启动后自动出现。若仍不出现，可检查插件注册返回值，或在 CIW 中重复执行 `GLT_init()` 强制幂等刷新菜单。

### Q: 插件 load 后菜单项没有出现？

A: 初始化完成后，插件通过 `GLT_addMenuItem` / `GLT_litePlugin` / `GLT_removeMenuItem` 成功修改注册表会自动触发延迟合并刷新；Skill Management 页内 Apply / Reload All 加载插件后也会自动更新 CIW 菜单，无需再点底部 OK。

### Q: CMD 的执行次数为什么被清零了？

A: 这是设计行为——GL_Tools 会对比 CMD 指向文件的修改时间，一旦发现文件在外部被修改，就清零计数并重新记录时间，避免"改了文件还在沿用旧计数"。

### Q: 脚本加载后状态仍显示 unloaded / failed？

A: `failed` 表示最近一次 Apply / Reload All 加载失败，可在加载结果弹窗查看原因；`unloaded` 表示脚本尚未加载或刚被禁用。检查脚本文件是否存在、路径是否正确，并可用 `GLT_debugOn()` 开启调试日志查看详细过程。

### Q: 配置文件被手动改坏了怎么办？

A: 删除或重命名配置文件，重启 Virtuoso 后重新执行 `GLT_init("新路径.dat")` 会用默认值创建全新配置。

### Q: 如何在不同项目间切换配置？

A: 维护多个 `.dat` 文件，在 `.cdsinit` 中指定不同路径。注意：同一会话内重复 `GLT_init` 不会切换配置，切换前需重启 Virtuoso。

### Q: 日志文件会不会无限变大？

A: 不会。达到 `maxLogLines` 上限后自动轮转为 `.bak` 重新开始。设为 `0` 表示不限制。

---

## 八、版本信息

| 版本 | 日期 | 说明 |
|------|------|------|
| **V0.9Beta** | 2026-06-30 | 首个发布版本 |
| **V0.94Beta** | 2026-08 | 插件接口（`GLT_addMenuItem` 关键字参数）、轻量化插件（`GLT_litePlugin`）、层级子菜单等 |
| **V1.0.0** | 2026-12-18 | 原生 CIW 路径解析、r8 体验收口、菜单自动合并刷新与死代码清理 |
| **V1.0.1** | 2026-12-18 | 正式文档常青命名与 CHANGELOG 补全；r10 清除私人路径、`cmdPresets` 运行态不落盘、公开 API 返回值收口 |
| **V1.1.0** | 2026-12-30 | 声明式内置插件机制（默认全关、Page 1 动态启停、自动装配 `src/builtin_plugins/`） |
| **V1.1.1** | 2026-12-30 | 当前版本：核心三张报表改用不可排序列头，消除排序后行索引错位 |

---

> **GL_Tools V1.1.1** — 让 SKILL 脚本管理变得简单。
