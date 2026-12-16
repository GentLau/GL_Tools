# GL_Tools 前端设计 — 配置窗口 UI

> 日期：2026-06-09
> 版本：v3
> 职责：控件布局、交互行为、视觉反馈。所有数据操作通过调用后端接口完成。

---

## 零、前端设计准则

**命名规范**：

| 类别 | 前缀 | 示例 | 说明 |
|------|------|------|------|
| 前端函数 | `GLTf_` | `GLTf_createConfigForm` | 所有 UI 回调、控件创建、数据处理函数 |
| 前端变量 | `GLTv_` | `GLTv_config` | 前端持有的全部全局变量（配置数据、菜单状态、窗口对象等） |
| 后端函数 | `GLTi_` | `GLTi_loadConfig` | 后端提供的纯函数，前端调用时传入数据、获取结果。后端不持有状态 |
| 第三方扩展接口 | `GLT_` | `GLT_addMenuItem` | 暴露给第三方工具的扩展接口（仅菜单注册等明确开放的能力），详见 [§5.6 接口](#56-接口) |

> 前端直接调用 `GLTi_*` 函数，传入 `GLTv_*` 变量获取或更新数据。

**设计准则**：

1. **前端持有全部全局变量**：所有持久化数据（配置、脚本列表、CMD 预设等）和运行时状态（菜单、窗口对象、防重入标志位）均由 `GLTv_*` 变量持有。后端 `GLTi_*` 为无状态纯函数，不持有任何全局数据
2. **数据合法性由前端保障**：前端负责格式校验与偶尔的简单修复（如补尾 `/`、去首尾空白），提供给后端的数据必须合法。遇到非法数据应在提交前拦截，后端不再重复做格式校验
3. **前端负责全部 UI 交互**：弹窗确认（覆写、删除、提醒等）在前端完成，后端接口不包含任何 UI 操作
4. **数据单向流动**：采集时前端读控件值打包交给后端处理，回填时前端从后端取返回数据解包写入控件
5. **防重入前端管**：OK/Apply 的防重入检查、标志位清除、异常兜底均由前端负责，后端不参与
6. **配置类与填写类分离**：对应持久化配置的字段非法时回退已保存值；一次性操作参数字段非法时保留用户原始输入

---

## 一、窗口全局

| 属性 | 值 |
|------|-----|
| 窗口标题 | `"GL_Tools Config"` |
| 初始尺寸 | 780 × 760 |
| 按钮布局 | OK / Cancel / Defaults / Apply |
| Tab 结构 | 三页 |
| Tab 名称 | "Basic Config" / "Skill Management" / "CMD Management" |
| 窗口实例 | 单实例：同一时间仅一个配置窗口。首次打开时创建，后续复用。Cancel 后清空，下次打开重新创建并从磁盘加载 |

### 1.1 窗口级按钮行为

| 按钮 | 行为 | 数据需求 | 后端需求 |
|------|------|---------|---------|
| **OK** | 1. 防重入检查（若前一次未完成则静默忽略）<br>2. 采集表单全部字段<br>3. 校验：配置类字段（cacheDir/logFile/cmdSavePath/maxLogLines）非法回退已保存值不阻塞；填写类字段非法停止并提示<br>4. 打包数据<br>5. 调后端加载脚本（跳过已 loaded），写回 status → 写盘<br>6. 写盘失败则弹窗"重试/放弃"：重试→重新写盘；放弃→调后端从磁盘重载配置到 `GLTv_config` → 前端重建菜单 → 关闭窗口（结束 OK 流程，不再执行步骤 7-8）<br>7. 写盘成功后前端重建菜单<br>8. 关闭窗口<br>9. 清除防重入标志位<br><br>**异常兜底**：任何步骤异常时清除防重入标志位，确保永不残留 | 读 `GLTv_config` 全部<br>写 `GLTv_config`（后端返回含 status）<br>读/写 `GLTv_doneInProgress`<br>读/写 `GLTv_registry.menuItems`<br>写 `GLTv_menu` | 1. 加载已启用但未 loaded 的脚本（失败不阻塞）<br>2. 写盘持久化 |
| **Apply** | 与 OK 完全相同，但**不关闭窗口** | 同上 | 同上 |
| **Cancel** | 清空窗口对象、防重入标志，放弃所有未保存修改。关闭窗口 | 写 `GLTv_windowForm = nil`<br>写 `GLTv_doneInProgress = nil` | 无 |
| **Defaults** | 从 `GLTv_bootstrap.defaults` 读取默认值，填入三页各控件（输入控件直接回填）。**报表列表数据（skillSourceDirs / skillScripts / cmdPresets）一律清空**，对应报表显示为空、依赖选中行的按钮全部禁用。仅刷新表单，不写盘 | 读 `GLTv_bootstrap.defaults` | 无 |
| X / Esc | 同 Cancel | 同上 | 无 |

### 1.2 表单采集规则

采集时从三页所有控件中提取当前值，组装为数据对象：

| 来源 | 字段 | 采集内容 |
|------|------|---------|
| Page1 | cacheDirField | 当前输入值 |
| Page1 | logFileField | 当前输入值 |
| Page1 | logToFileCheck | 勾选状态（布尔） |
| Page1 | logToCIWCheck | 勾选状态（布尔） |
| Page1 | maxLogLinesField | 当前输入值 |
| Page3 | cmdSavePathField | 当前输入值 |

> 报表数据（skillSourceDirs、skillScripts、cmdPresets）的所有变更通过 add/remove/toggle 操作实时写入 `GLTv_config`，采集时直接从 `GLTv_config` 读取，无需从报表控件采集。

采集完毕后逐字段校验，任一字段校验不通过则停止并提示用户。校验全部通过后打包交给后端。

### 1.3 系统初始化

系统启动时按以下顺序执行：

1. 接收配置文件路径参数，写入 `GLTv_bootstrap.configFilePath` 和 `GLTv_bootstrap.loaderFilePath`
2. 将前端硬编码的默认值常量结构体写入 `GLTv_bootstrap.defaults`（结构与 config 一致）
3. 调后端从磁盘加载配置 → 若返回 nil 则用 `GLTv_bootstrap.defaults` 填入 `GLTv_config`；否则直接写入
4. 调后端加载所有已启用脚本（跳过已 loaded），将返回的 status 写回 `GLTv_config`，并将 status="loaded" 的路径注册到 `GLTv_registry.loadedPaths`
5. 向 `GLTv_registry.menuItems` 写入 system 栏（`"config"` + `"sep_cmd"`）→ 拼接三栏 → 构建 SKILL menu 对象写入 `GLTv_menu` → 插入 CIW banner 末尾
6. 标记初始化完成

---

## 二、页面1 — Basic Config

```
┌──────────────────────────────────────────────────────────┐
│  Basic Config | Skill Management | CMD Management        │
│                                                          │
│  ┌─ File Paths ────────────────────────────────────────┐ │
│  │ Config File: [/path/to/config.cfg        ]  [View]  │ │
│  │ Cache Dir:   [/path/to/cache             ]          │ │
│  │ [cache dir hint text                     ]          │ │
│  └──────────────────────────────────────────────────────┘ │
│  ┌─ Log Settings ──────────────────────────────────────┐ │
│  │ Log File:    [/path/to/log               ]  [View]  │ │
│  │ [log state hint text                     ]          │ │
│  │ [v] Log To File         [v] Log To CIW             │ │
│  │ Max Log Lines: [500                        ]        │ │
│  └──────────────────────────────────────────────────────┘ │
└──────────────────────────────────────────────────────────┘
```

### Frame 1: File Paths

| 控件 | 类型 | 行为 | 数据需求 | 后端需求 |
|------|------|------|---------|---------|
| configFileViewButton | Button | 点击调后端检查文件是否存在 → 不存在弹 Warning；存在用 `view` 打开 | 读 `GLTv_bootstrap.configFilePath` | 检查文件是否存在 |
| cacheDirHintLabel | Label | 显示路径状态：前端校验格式 + 对比 `GLTv_` 已保存值 → 输出 Empty / 正常 / Save required / Invalid path format | 读 `GLTv_config.cacheDir` | 无 |
| configFileField | StringField | **只读**，窗口打开时回填配置文件完整路径 | 无 | 无 |
| cacheDirField | StringField | 每次按键前端校验路径格式 → 刷新 hint label。失焦合法补尾 `/` 写回，非法回退 `GLTv_` 已保存值 | 读 `GLTv_config.cacheDir`（回退用） | 无 |

### Frame 2: Log Settings

| 控件 | 类型 | 行为 | 数据需求 | 后端需求 |
|------|------|------|---------|---------|
| logToFileCheck | BooleanButton | 勾选日志写入文件，不勾选则不写入 | 无 | 无 |
| logToCIWCheck | BooleanButton | 勾选日志输出到 CIW，不勾选则不输出 | 无 | 无 |
| logViewButton | Button | 点击调后端检查文件是否存在 → 不存在弹 Warning；存在用 `view` 打开 | 读 `GLTv_config.logConfig.logFilePath` | 检查文件是否存在 |
| logFileHintLabel | Label | 显示路径状态：前端校验格式 + 对比 `GLTv_` 已保存值 → 输出 Empty / 正常 / Save required / Invalid path format | 读 `GLTv_config.logConfig.logFilePath` | 无 |
| logFileField | StringField | 每次按键前端校验路径格式 → 刷新 hint label。失焦合法规范化写回，非法回退 `GLTv_` 已保存值 | 读 `GLTv_config.logConfig.logFilePath`（回退用） | 无 |
| maxLogLinesField | StringField | 每次按键前端拦截非数字字符，空值允许。失焦若为空或非法重置为 `GLTv_bootstrap.defaults.logConfig.maxLogLines` 的值。0 = 不限制 | 无 | 无 |

### 2.1 路径格式规则

| 路径形式 | 允许 | 说明 |
|---------|------|------|
| `/abs/path/...` | ✅ | 绝对路径 |
| `./relative/...` | ✅ | 当前目录相对路径 |
| `../relative/...` | ❌ | 父目录相对路径（本版不支持上溯） |
| `.` | ❌ | 当前目录本身 |
| `./` | ❌ | 当前目录本身 |
| `..` | ❌ | 父目录本身 |
| `bare` | ❌ | 裸名（无路径前缀） |

> 路径规范化后若结果指向当前目录之外或路径任意位置含 `../`，均视为非法。

### 2.2 本页路径字段分类

| 字段 | 分类 | 格式 | 非法处理 |
|------|------|------|---------|
| cacheDirField | **配置类** | 目录路径 | 回退到已保存合法值 |
| logFileField | **配置类** | 文件路径 | 回退到已保存合法值 |

- **配置类**：字段对应持久化配置项，非法时自动回退已知合法值

---

## 三、页面2 — Skill Management

```
┌──────────────────────────────────────────────────────────┐
│  Basic Config | Skill Management | CMD Management        │
│                                                          │
│  ┌─ Script Scan ───────────────────────────────────────┐ │
│  │ Source Dir: [____________________________]           │ │
│  │ [Add Source] [Remove Source]                        │ │
│  │ ┌──────────────────────────────────────────────────┐ │ │
│  │ │ Scan Source Dirs                  ▴ click→sort   │ │ │
│  │ │ ┌────┬──────────────────────────────────────────┐ │ │ │
│  │ │ │Scan│ Source Dir                               │ │ │ │
│  │ │ │ 40 │ 480                                      │ │ │ │
│  │ │ ├────┼──────────────────────────────────────────┤ │ │ │
│  │ │ │ v  │ /skills/dir1       ⇔ 双击切换使能       │ │ │ │
│  │ │ │ x  │ /skills/dir2       ⇔ 双击切换使能       │ │ │ │
│  │ │ └────┴──────────────────────────────────────────┘ │ │ │
│  │ └──────────────────────────────────────────────────┘ │ │
│  │ [Scan & Add]  [Scripts found: N              ]      │ │
│  └──────────────────────────────────────────────────────┘ │
│  ┌─ Script Management ────────────────────────────────┐ │
│  │ Script Path: [____________________________]         │ │
│  │ [Add Script] [Remove Script]   [Apply] [Reload All]  │ │
│  │ ┌──────────────────────────────────────────────────┐ │ │
│  │ │ Skills                             ▴ click→sort  │ │ │
│  │ │ ┌────┬──────┬────────┬──────────────────────────┐ │ │ │
│  │ │ │Use │ Name │ Status │ Path                     │ │ │ │
│  │ │ │ 40 │ 140  │ 80     │ 280                      │ │ │ │
│  │ │ ├────┼──────┼────────┼──────────────────────────┤ │ │ │
│  │ │ │ v  │ a.il │ loaded │ /sk/dir1/a.il        ⇔   │ │ │ │
│  │ │ │ x  │ b.il │ unload │ /sk/dir2/b.il        ⇔   │ │ │ │
│  │ │ └────┴──────┴────────┴──────────────────────────┘ │ │ │
│  │ └──────────────────────────────────────────────────┘ │ │
│  └──────────────────────────────────────────────────────┘ │
└──────────────────────────────────────────────────────────┘
```

### Frame 1: Script Scan

| 控件 | 类型 | 行为 | 数据需求 | 后端需求 |
|------|------|------|---------|---------|
| sourceDirInputField | StringField | 输入目录路径。Add 按钮点击时前端校验路径格式，合法补尾 `/`，非法弹 Warning。失焦不做额外处理 | 无 | 无 |
| addSourceButton | Button("Add Source") | 读输入框 → 前端校验路径格式 → 前端查 `GLTv_config.skillSourceDirs` 检查重复 → 重复弹 Warning；不重复追加（立即生效）→ 刷新报表 → 清空输入框 | 读/写 `GLTv_config.skillSourceDirs` | 无 |
| removeSourceButton | Button("Remove Source") | **默认禁用**。报表有选中时启用。点击从 `GLTv_config.skillSourceDirs` 移除选中目录 → 刷新报表 → 列表空则禁用自身。源目录移除不影响已添加脚本 | 写 `GLTv_config.skillSourceDirs` | 无 |
| scanButton | Button("Scan & Add") | 调后端扫描启用目录下的 `.il`/`.ils` 文件（排除自身、去重），传入源目录列表、已有脚本列表和自身路径。新脚本默认启用、状态未加载。刷新报表和统计标签 | 读 `GLTv_config.skillSourceDirs`<br>读 `GLTv_config.skillScripts`<br>读 `GLTv_bootstrap.loaderFilePath`<br>写 `GLTv_config.skillScripts` | 扫描源目录下脚本文件（排除自身、去重、返回扫描数和新增数） |
| skillStatusLabel | Label | 显示扫描结果：`"Scanned N, Added M, Skipped K"`。Scan 操作时从后端返回的 `info.hint` 直接取值 | 读 Scan 返回的 info | 无 |
| sourceDirsReportField | ReportField | 标题 "Scan Source Dirs"，extended 模式（普通点击单选，Ctrl+click 追加，Shift+click 范围选择）。单击列标题排序。双击行切换扫描使能（v↔x），即时生效。有选中行→启用 Remove Source | 写 `GLTv_config.skillSourceDirs[selected].enabled` | 无 |

**列定义**：

| 列 | 宽度 | 说明 |
|----|------|------|
| Scan | 40 | v=参与扫描，x=跳过。双击切换 |
| Source Dir | 480 | 目录绝对路径 |

### Frame 2: Script Management

| 控件 | 类型 | 行为 | 数据需求 | 后端需求 |
|------|------|------|---------|---------|
| scriptPathField | StringField | 失焦前端校验路径格式，非法拒绝写入保留原始输入 | 无 | 无 |
| addScriptButton | Button("Add Script") | 读输入框 → 前端校验路径格式 → 前端查 `GLTv_config.skillScripts` 检查重复 → 重复弹 Warning；不重复追加 → 刷新报表 → 清空输入框 | 读/写 `GLTv_config.skillScripts` | 无 |
| removeScriptButton | Button("Remove Script") | **默认禁用**。报表有选中时启用。点击从 `GLTv_config.skillScripts` 移除选中脚本 → 刷新报表 → 列表空则禁用自身 | 写 `GLTv_config.skillScripts` | 无 |
| skillApplyButton | Button("Apply") | 采集当前脚本启用状态 → 调后端加载新启用脚本（跳过已 loaded）→ 返回更新 status 后的列表（含失败信息和卸载警告）→ 写回 `GLTv_` → 将 status="loaded" 的路径注册到 `GLTv_registry.loadedPaths` → 刷新报表。后端返回的 errorMsg 含警告时弹窗提示用户 | 读 `GLTv_config.skillScripts`<br>写 `GLTv_config.skillScripts[].status` | 加载已启用但未 loaded 的脚本（失败不阻塞）；已 loaded 被禁用时通过 errorMsg 返回提示 |
| reloadAllButton | Button("Reload All") | 调后端强制加载所有已启用脚本（含已 loaded）→ 返回更新 status 后的列表（含失败信息）→ 写回 `GLTv_` → 将 status="loaded" 的路径注册到 `GLTv_registry.loadedPaths` → 刷新 Status 列。若有失败则弹窗提示用户（含失败脚本名和原因） | 读 `GLTv_config.skillScripts`<br>写 `GLTv_config.skillScripts[].status` | 加载所有已启用脚本（失败不阻塞，返回失败列表） |
| skillReportField | ReportField | 标题 "Skills"，extended 模式（普通点击单选，Ctrl+click 追加，Shift+click 范围选择）。单击列标题排序。双击行切换启用标记（v↔x），等 Apply 统一执行。**注意**：已 loaded 脚本被标记为禁用时，Apply 时由后端返回提示信息 | 写 `GLTv_config.skillScripts[selected].enabled` | 无 |

**列定义**：

| 列 | 宽度 | 说明 |
|----|------|------|
| Use | 40 | v=启用，x=禁用。双击切换，Apply 时统一加载 |
| Name | 140 | 脚本文件名 |
| Status | 80 | loaded / unloaded。不落盘。前端渲染时查 `GLTv_registry.loadedPaths`：路径在表中→loaded，不在→unloaded |
| Path | 280 | 脚本完整路径 |

### 本页路径字段分类

| 字段 | 分类 | 格式 | 非法处理 |
|------|------|------|---------|
| sourceDirInputField | **填写类** | 目录路径 | 合法补尾 `/` 写回；非法保留原始输入；按钮点击时再校验 |
| scriptPathField | **填写类** | 文件路径 | 拒绝写入，保留用户原始输入 |

- **填写类**：字段用于一次性操作参数，非法时保留原始输入让用户修正

---

## 四、页面3 — CMD Management

```
┌──────────────────────────────────────────────────────────┐
│  Basic Config | Skill Management | CMD Management        │
│                                                          │
│  ┌─ Path Setting ──────────────────────────────────────┐ │
│  │ IL Save Path: [____________________________]         │ │
│  │ [save path hint text                       ]         │ │
│  └──────────────────────────────────────────────────────┘ │
│  ┌─ CMD Setting ───────────────────────────────────────┐ │
│  │ Name:    [_______________]  [v] Confirm on re-run   │ │
│  │ Command: [____________________________]  [Run]      │ │
│  │          [____________________________]             │ │
│  │ [ Add ]  [ Remove ]  [hint text             ]       │ │
│  └──────────────────────────────────────────────────────┘ │
│  ┌─ Commands ──────────────────────────────────────────┐ │
│  │ [Insert to Menu] [Remove from Menu]     [Refresh]     │ │
│  │ ┌─┬───┬──────┬────────────────────┬───┬──────────┬──┐ │ │
│  │ │Menu│Src│ Name▾│ Path▾             │Cnt▾│ Modified▾│R▾│ │ │
│  │ │ │ 30│ 140  │ 250                 │ 50 │ 130      │em│ │ │
│  │ ├─┼───┼──────┼────────────────────┼───┼──────────┼──┤ │ │
│  │ │v│cmd│LoadEM│ /save/EM.il         │ 3 │2026-05-15│ v│ │ │
│  │ │x│file│IRDrop│ /skills/IR.il       │ 0 │          │ v│ │ │
│  │ └─┴───┴──────┴────────────────────┴───┴──────────┴──┘ │ │
│  │ [Insert All to Menu]          [Move to Skill]        │ │
│  └──────────────────────────────────────────────────────┘ │
└──────────────────────────────────────────────────────────┘
```

### Frame 1: Path Setting

| 控件 | 类型 | 行为 | 数据需求 | 后端需求 |
|------|------|------|---------|---------|
| cmdSavePathField | StringField | 每次按键前端校验路径格式 → 刷新 hint label。失焦合法补尾 `/` 写回，非法回退 `GLTv_` 已保存值 | 读 `GLTv_config.cmdSavePath`（回退用） | 无 |
| cmdSavePathHintLabel | Label | 显示路径状态：前端校验格式 + 对比 `GLTv_` 已保存值 → 输出 Empty / 正常 / Save required / Invalid dir path format | 读 `GLTv_config.cmdSavePath` | 无 |

### 本页路径字段分类

| 字段 | 分类 | 格式 | 非法处理 |
|------|------|------|---------|
| cmdSavePathField | **配置类** | 目录路径 | 回退到已保存合法值 |

- **配置类**：字段对应持久化配置项，非法时自动回退已知合法值

### 内容模式判定规则

前端对 `cmdCommandField` 做预处理（去首尾空白、按行分割、忽略空行），随后按以下规则判定三种模式：

- **单行文件模式**：仅有 1 个非空行，且该行以 `/` 或 `./` 开头，并以 `.il` 或 `.ils` 结尾
- **多行文件模式**：有 2 个及以上非空行，且每一行都以 `/` 或 `./` 开头，并以 `.il` 或 `.ils` 结尾
- **命令模式**：不符合以上两条时，整体按 SKILL 命令内容处理

判定结果用于选择调用的后端函数：

- 单行文件模式 → `GLTi_addSingleFileCmd`
- 多行文件模式 → `GLTi_addMultiFileCmd`
- 命令模式 → `GLTi_addCommandCmd`

### Frame 2: CMD Setting

| 控件 | 类型 | 行为 | 数据需求 | 后端需求 |
|------|------|------|---------|---------|
| cmdNameField | StringField | 每次按键前端拦截非法字符（仅允许字母数字下划线连字符）。无失焦回调 | 无 | 无 |
| cmdReminderCheck | BooleanButton("Confirm on re-run") | 勾选后该 CMD 非首次执行时弹窗确认 | 无 | 无 |
| cmdCommandField | MLTextField（3行） | 输入文件路径或 SKILL 代码。无失焦回调 | 无 | 无 |
| cmdRunButton | Button("Run") | 前端判断内容模式 → 整体内容传给后端执行接口。不计数。执行失败时弹窗显示失败信息（含失败项列表） | 无 | 单行/多行文件模式：后端逐行执行并返回完整列表（每条含路径、t/nil、返回值或错误详情），前端打印全部结果；命令模式：执行并返回结果 |
| cmdHintLabel | Label | 实时反馈提示：<br>· Command 为空 → `"Command is required"`<br>· 命令模式且 Name 为空 → `"Name is required"`<br>· Add 流程结束后 → 显示后端返回的 `info.hint` | 无 | 无 |
| cmdAddButton | Button("Add") | 前端校验 → 判定三种模式 → 构造 `cmdInput` 与 `opts` → 调对应后端函数，详见 [CMD Add 流程](#cmd-add-流程) | 写 `GLTv_config.cmdPresets` | 见 CMD Add 流程 |
| cmdRemoveButton | Button("Remove") | **默认禁用**。报表有选中时启用。点击从 `GLTv_config.cmdPresets` 移除选中 CMD：命令类调后端删物理文件（失败不阻塞）；文件类仅移除引用。刷新报表 | 写 `GLTv_config.cmdPresets` | 命令类需删物理文件 |

#### CMD Add 流程

**前端校验**（任一不通过则拦截，不调后端）：

- Command 内容为空 → `"Command is required"`
- 命令模式且 Name 为空 → `"Name is required"`
- 多行文件模式且 Name 非空 → 弹窗确认 `"Name will be ignored in multi-line import. Names will be auto-generated from file names. Continue?"`；用户选取消则终止，选继续则 `cmdInput.name` 置空后继续

**统一参数结构**：

前端根据当前控件值构造：
- `cmdInput` = `(name "<name>" content "<content>" reminderEnabled t/nil)`
- `opts` = `(validateFileExistence t/nil action nil/overwrite/rename)`

返回值统一为 `(success info presets)`：
- `success` = `t` 或 `nil`
- `info` = `(mode (opts ...) hint popupMessage popupType)`，始终存在（popupType 取值：`yes` / `overwrite` / `rename` / `info` / `nil`；多行模式额外包含 `remaining` 子列表）
- `presets` = 成功时为完整 `cmdPresets` 列表（已有+新增合并），失败时为 `nil`

**各模式主流程**：

**单行文件模式**：
1. 调用 `GLTi_addSingleFileCmd(existingPresets, cmdInput, '(t nil))`
2. 文件不存在 (`popupType=yes`) → 弹窗 `"File does not exist. Continue adding?"` [yes] [no]；yes → 重试 `'(nil nil)`；no → 终止
3. 冲突处理（按 popupType 分流）：
   - 名称冲突 (`popupType=overwrite`) → 弹窗 `"Name already exists. Overwrite existing CMD?"` [overwrite] [cancel]；overwrite → 重试 `'(nil overwrite)`
   - 路径冲突 (`popupType=rename`) → 弹窗 `"File path already exists. Rename this CMD?"` [rename] [cancel]；rename → 重试 `'(nil rename)`
   - 名称+路径同时冲突 (`popupType=nil`) → 仅显示 hint `"CMD <name> already exists"`，不弹窗
4. 成功 → `GLTv_config.cmdPresets ← presets` → 刷新报表 → `cmdHintLabel ← info.hint`
5. 菜单项注册和菜单重建延迟到 OK/Apply 时统一执行

**多行文件模式**：
1. 调用 `GLTi_addMultiFileCmd(existingPresets, cmdInput, '(t nil))`，逐条处理
2. 无失败 → 同成功
3. 有 `fileNotFound` → 弹窗1 `"<m> succeeded, but some files do not exist. Continue?"` [yes] [no]
   - no → 应用成功的 presets → 失败条目回填 `cmdCommandField` → 弹窗2（info）展示详情
   - yes → 第二次调用 `GLTi_addMultiFileCmd(existingPresets, cmdInput, '(nil nil))` → 同上
4. 无 `fileNotFound` 但有冲突 → 弹窗2（info）展示 `name occupied` / `already exist` 详情 [OK]
5. `remaining` 三级分类（`fileNotFound` / `nameConflict` / `pathConflict`）全部回填到 `cmdCommandField`

**命令模式**：
1. 调用 `GLTi_addCommandCmd(cmdSavePath, existingPresets, cmdInput, '(nil nil))`
2. 名称冲突 (`popupType=overwrite`) → 弹窗 `"Name already exists. Overwrite existing CMD?"` [overwrite] [cancel]；overwrite → 重试 `'(nil overwrite)`
3. 写文件失败 (`popupType=yes`) → 弹窗 `"Write failed: <reason>. Retry?"` [yes] [no]；yes → 重试 `'(nil nil)`
4. 成功 → 同单行模式

### Frame 3: Commands

| 控件 | 类型 | 行为 | 数据需求 | 后端需求 |
|------|------|------|---------|---------|
| cmdPresetsReportField | ReportField | 标题 "Commands"，多选模式，所有列可排序。双击行回填编辑区：Name 填 preset.name，Reminder 填 preset.reminderEnabled。命令类调后端读取物理文件内容填入 Command；文件类填 preset.path。有选中行→启用 Remove、Transfer、Insert to Menu、Remove from Menu | 无 | 读取 CMD 物理文件内容（命令类） |
| cmdInsertToMenuButton | Button("Insert to Menu") | **默认禁用**。报表有选中行时启用。点击将选中 CMD 的菜单启用标记置为 true → 刷新报表 | 写 `GLTv_config.cmdPresets[].menuEnabled` | 无 |
| cmdRemoveFromMenuButton | Button("Remove from Menu") | **默认禁用**。报表有选中行时启用。点击将选中 CMD 的菜单启用标记置为 false → 刷新报表 | 写 `GLTv_config.cmdPresets[].menuEnabled` | 无 |
| cmdRefreshButton | Button("Refresh") | 遍历所有 CMD，逐条调后端检查文件修改时间，有变化清零计数并更新时间，刷新页面 | 读 `GLTv_config.cmdPresets`<br>读 `GLTv_config.cmdSavePath`<br>写 `GLTv_config.cmdPresets[].executionCount`、`lastModifiedTime` | 检查文件修改时间 |
| cmdToggleAllButton | Button(动态文字) | **CMD 总数为 0 时禁用**。全部启用↔全部禁用切换。动态按钮文字：有启用项 "Remove All from Menu" / 全部禁用 "Insert All to Menu"。刷新报表 | 写 `GLTv_config.cmdPresets[].menuEnabled` | 无 |
| cmdTransferButton | Button("Move to Skill") | **默认禁用**。报表有选中行时启用。点击逐条检查 `GLTv_config.skillScripts` 是否已有相同路径：不重复的移入（enabled=t, status="unloaded", name和path直接搬），重复的跳过不搬。全部处理完刷新双方报表；有重复时弹窗提示被跳过项 | 写 `GLTv_config.cmdPresets`<br>写 `GLTv_config.skillScripts` | 无 |

**列定义**：

| 列 | 宽度 | 说明 |
|----|------|------|
| Menu | 55 | 菜单启用：v=启用，x=禁用 |
| Src | 45 | 来源：cmd=代码文本，file=外部文件路径 |
| Name | 130 | CMD 名称 |
| Path | 225 | IL 文件完整路径 |
| Cnt | 45 | 累计执行次数 |
| Modified | 115 | 脚本文件最后修改时间 |
| Rem | 35 | 提醒：v=启用，x=禁用 |

---

## 五、菜单栏

### 5.1 菜单结构

```
CIW 顶部菜单栏
└── GL_Tools  (下拉菜单)
    ├── config          (system 栏)
    ├── ──────────────  (sep_cmd，system 栏)
    ├── <扩展项1>        (plugins 栏)
    ├── <扩展项2>
    ├── ...
    ├── ──────────────  (plugins 栏非空时自动渲染的动态分隔线)
    ├── <CMD 动态项1>    (cmd 栏)
    ├── <CMD 动态项2>
    └── ...
```

> 渲染拼接顺序：`system ++ plugins ++ [动态分隔线] ++ cmd`。其中动态分隔线仅在 `plugins` 非空时插入，不存储在注册表中。

### 5.2 设计原则

注册表按**来源**分为三栏，渲染时按 `system → plugins → cmd` 顺序拼接为统一列表。各栏独立维护、互不干扰：

| 栏 | 内容 | 维护方式 |
|----|------|---------|
| `system` | `config` + `sep_cmd` | init 时写入，之后不变 |
| `cmd` | `cmd_*` 动态项 | Submit 时全量刷新 |
| `plugins` | `GLT_Menu_ext_*` 扩展项 | 仅通过 `GLT_addMenuItem` / `GLT_removeMenuItem` 操作 |

### 5.3 注册表数据结构

```
GLTv_registry.menuItems        ; 三栏注册表
  (
    (system   list)            ; 固定项（有序）
    (cmd      list)            ; CMD 动态项（有序）
    (plugins  list)            ; 第三方扩展项（树形，有序）
  )
```

每栏均为节点列表，节点结构统一：

```
(
  (id          string)
  (label       string)
  (type        'item / 'separator / 'submenu)
  (callback    string / nil)
  (enabled     t / nil)
  (children    list / nil)      ; 仅 plugins 栏的 type='submenu 节点使用
)
```

约束：

- **id**：`system` 栏使用 `"config"` / `"sep_cmd"`；`cmd` 栏使用 `"cmd_<name>"`；`plugins` 栏使用 `"GLT_Menu_ext_<path>_<label>"`。id 仅允许 `[A-Za-z0-9_]`，`:` 等特殊字符禁止
- **label**：type='separator 时忽略
- **callback**：仅 type='item 时使用
- **enabled**：nil 时显示为灰色
- **children**：仅 type='submenu 时使用，结构同本栏节点。system 和 cmd 栏不使用 children

渲染时拼接顺序：`system ++ plugins ++ [分隔线，plugins 非空时] ++ cmd`。菜单外观与单树结构完全一致。

### 5.4 system 栏 — 固定项

系统初始化时写入 `menuItems.system`，之后不变：

| id | label | type | 行为 |
|----|------|------|------|
| `"config"` | "config" | item | 若窗口对象不存在则创建，存在则复用。调后端从磁盘重载配置 → 写回 `GLTv_config` → 填入各控件 → 显示窗口 |
| `"sep_cmd"` | — | separator | 固定分隔线 |

### 5.4.1 cmd 栏 — CMD 动态项

`menuItems.cmd` 由 Submit 时全量刷新，从 `GLTv_config.cmdPresets` 中 `menuEnabled=t` 的条目生成：

| id | label | type | 行为 |
|----|------|------|------|
| `"cmd_<name>"` | CMD 名称 | item | 点击执行：查修改时间 → 有变化清零计数 → 需提醒则弹窗 → 执行文件 → 成功计数+1 |

CMD 项仅通过 Submit 刷新，CMD Add / Remove / 菜单启停操作**不更新 `menuItems.cmd`**。

### 5.5 菜单项字段语义

| 字段 | 值 | 默认 | 说明 |
|------|------|------|------|
| `id` | string | 无 | 全局唯一标识 |
| `label` | string | `""` | 显示文本；separator 时忽略 |
| `type` | `'item` / `'separator` / `'submenu` | `'item` | 普通项 / 分隔线 / 子菜单 |
| `callback` | string 或 nil | nil | 仅 type=`'item` 时使用，必须是公开菜单 API 可接受的 callback string |
| `enabled` | t / nil | t | 项是否可点击；nil 时显示为灰色 |
| `children` | list 或 nil | nil | 仅 type=`'submenu` 时使用，结构同 `GLTv_registry.menuItems` |
| `tooltip` | string 或 nil | nil | 鼠标悬停提示文本（若 SKILL UI 支持） |
| `accelerator` | string 或 nil | nil | 快捷键描述（若 SKILL UI 支持） |

未来可在不改变接口的前提下扩展更多字段。未识别的字段由菜单系统忽略。

### 5.6 接口

前端内部使用 `GLTf_*` 函数管理各栏、拼接渲染、刷新 CIW 菜单。

对外提供 `GLT_*` 扩展接口，操作 `menuItems.plugins` 栏：

- `GLT_addMenuItem`：写入 `plugins` 栏；id 由系统自动生成为 `GLT_Menu_ext_<path>_<label>`（仅含 `[A-Za-z0-9_]`，`:` 禁止）
- `GLT_removeMenuItem`：从 `plugins` 栏按 id 删除；仅接受 `GLT_Menu_ext_` 前缀的 id
- 调用后菜单重建由接口内部自动完成

### 5.7 菜单刷新时机

| 时机 | 操作 |
|------|------|
| 系统初始化 | system 栏写入 config + sep_cmd → 重建菜单 |
| OK / Apply | cmd 栏全量重建（从 `GLTv_config.cmdPresets` 读 `menuEnabled=t` 条目） → 重建菜单。system 和 plugins 栏不动 |
| `GLT_addMenuItem` / `GLT_removeMenuItem` | plugins 栏变更 → 接口内部自动触发重建 |
| CMD Add / Remove / 菜单启停 | **不更新注册表，不触发重建**。仅更新 `GLTv_config.cmdPresets` |

---

## 六、控件统计

| 页面 | StringField | MLTextField | BooleanButton | Button | Label | ReportField |
|------|------------|-------------|---------------|--------|-------|-------------|
| Basic Config | 4 | 0 | 2 | 2 | 2 | 0 |
| Skill Management | 2 | 0 | 0 | 7 | 1 | 2 |
| CMD Management | 2 | 1 | 1 | 8 | 2 | 1 |
| **合计** | **8** | **1** | **3** | **17** | **5** | **3** |

---

## 七、布局约束

- 所有控件必须置于分组框内，无控件游离在分组框之外
- 页面1：2 个分组框（File Paths / Log Settings）
- 页面2：2 个分组框（Script Scan / Script Management）
- 页面3：3 个分组框（Path Setting / CMD Setting / Commands）

---

## 八、全局变量

共 **8 个**，按功能模块分六组。

### 8.0 Version — 软件版本

| 变量 | 类型 | 说明 |
|------|------|------|
| `GLTv_version` | string | 软件版本号全局常量，不落盘。`release.py` 发布时更新 |

### 8.1 Bootstrap — 启动环境

| 变量 | 类型 | 说明 |
|------|------|------|
| `GLTv_bootstrap` | assoc-list | 启动时一次性写入，之后全文件只读 |

结构：

```lisp
GLTv_bootstrap =
'(
  (configFilePath  "/path/to/config.cfg")   ; 配置文件绝对路径
  (loaderFilePath  "/path/to/loader.il")    ; loader 自身文件路径（扫描时排除自身）
  (defaults                                 ; 前端硬编码默认值，结构与 GLTv_config 完全一致
    (cacheDir       "./cache/")
    (cmdSavePath    "./cmd/")
    (logConfig
      (GLT_debug    nil)                    ; DEBUG 日志开关（nil=关闭，t=开启）
      (logFilePath  "./GLT.log")
      (logToFile    t)
      (logToCIW     t)
      (maxLogLines  500)
    )
    (skillSourceDirs  nil)
    (skillScripts     nil)
    (cmdPresets       nil)
  )
)
```

### 8.2 Config — 当前配置

| 变量 | 类型 | 说明 |
|------|------|------|
| `GLTv_config` | assoc-list | 当前配置数据，所有持久化信息的内存载体。加载配置、Defaults 回填、OK/Apply 落盘均通过此变量 |

结构：

```lisp
GLTv_config =
'(
  ; version 由 GLTv_version 全局常量管理，不落盘、不写入 GLTv_config
  (cacheDir        string)       ; 缓存目录
  (cmdSavePath     string)       ; CMD 文件保存目录
  (logConfig                      ; 日志配置（日志模块可直接取整组）
    (GLT_debug     t/nil)        ;   DEBUG 开关（GLT_debugOn / GLT_debugOff 切换）
    (logFilePath   string)       ;   日志文件路径
    (logToFile     t/nil)        ;   日志写文件开关
    (logToCIW      t/nil)        ;   日志输出 CIW 开关
    (maxLogLines   int)          ;   最大日志行数（0=不限制）
  )
  (skillSourceDirs list)         ;  ((path enabled) ...)
  (skillScripts    list)         ;  ((enabled name status path) ...)
  (cmdPresets      list)         ;  ((name path type menuEnabled reminderEnabled executionCount lastModifiedTime) ...)
)
```

> `skillScripts[].status` 不落盘，前端渲染时查 `GLTv_registry.loadedPaths` 判定（路径在表中 → `"loaded"`，不在 → `"unloaded"`）。`cmdPresets[].type` 为符号 `cmd` / `file`。

### 8.3 Window — 窗口运行时

| 变量 | 类型 | 说明 |
|------|------|------|
| `GLTv_windowForm` | form / nil | 窗口单实例对象，nil 表示未创建。首次打开时创建，后续复用。Cancel 后清空（下次打开重建） |
| `GLTv_doneInProgress` | t / nil | OK/Apply 防重入标志位。OK/Apply 开始时置 t，结束时（含异常兜底）置 nil |

### 8.4 Registry — 注册表

| 变量 | 类型 | 说明 |
|------|------|------|
| `GLTv_registry` | assoc-list | 内存索引容器，不落盘。聚合菜单注册表与脚本加载路径两个子键，统一管理运行时注册数据 |

结构：

```lisp
GLTv_registry =
'(
  (menuItems                                  ; 三栏注册表
    (system   list)                           ; 固定项（config + sep_cmd）
    (cmd      list)                           ; CMD 动态项
    (plugins  list)                           ; 第三方扩展项（树形）
  )
  (loadedPaths   list)                        ; 已成功 load 的脚本路径列表
)
```

示例：

```lisp
GLTv_registry =
'(
  (menuItems
    (system list(
      list(
        list('id "config")
        list('label "config")
        list('type 'item)
        list('callback GLTf_openConfigForm)
        list('enabled t)
        list('children nil)
      )
      list(
        list('id "sep_cmd")
        list('label "")
        list('type 'separator)
        list('callback nil)
        list('enabled t)
        list('children nil)
      )
    ))
    (cmd list(
      list(
        list('id "cmd_LoadEM")
        list('label "LoadEM")
        list('type 'item)
        list('callback GLTf_menuCmdCallback "/skills/EM.il")
        list('enabled t)
        list('children nil)
      )
    ))
    (plugins list(
      list(
        list('id "GLT_Menu_ext_Extract_connectivity")
        list('label "connectivity")
        list('type 'item)
        list('callback GLT_extConn_openForm)
        list('enabled t)
        list('children nil)
      )
    ))
  )
  (loadedPaths list("/path/to/loaded.il"))
)
```

### 8.5 Log — 日志计数器

| 变量 | 类型 | 说明 |
|------|------|------|
| `GLTv_logLineCount` | int / nil | 当前日志文件行数计数器。nil 表示尚未初始化（惰性初始化：首次写文件时从磁盘逐行读取计数）。用于配合 maxLogLines 实现日志轮转。不落盘 |

### 8.6 Menu — 菜单控件

> 说明：此结构只做 UI 设计稿参考使用，实际代码实现可能会出现如兼容 symbol、不兼容 string 的情况，具体实现以 SKILL 语法与可用公开 API 为准。

| 变量 | 类型 | 说明 |
|------|------|------|
| `GLTv_menu` | object / nil | 渲染后的 SKILL menu 对象。每次 `GLTv_registry.menuItems` 变更后销毁旧对象重新构建。两者在每次重建结束时同步，其余时间以 `GLTv_registry.menuItems` 为唯一数据源 |
