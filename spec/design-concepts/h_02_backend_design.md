# GL_Tools 后端设计 — 接口

> 日期：2026-05-28
> 版本：v2
> 职责：文件系统操作、脚本加载、写盘持久化。纯函数，不持有状态。

---

## 一、架构原则

- **后端无状态**：所有数据由前端 `GLTv_*` 持有。后端函数接收参数、返回结果，不持有任何持久化状态
- **不涉及 UI**：不弹窗、不操作控件、不输出 hint 文本。CIW 控制台输出（printf/println）属日志管道，非 UI 交互
- **不做格式校验**：前端保证传入数据合法
- **特许访问**：日志函数可直接读取全局日志配置：`GLTv_config.logConfig`，无需通过参数传递。其余函数不得访问前端全局变量

---

## 二、接口清单

### 2.1 文件操作

#### `GLTi_fileExists`
- **输入**：`path` — 文件路径
- **输出**：`(success info exists)` — 成功 `(t "" bool)`，失败 `(nil "<reason>" nil)`
- **逻辑**：检查文件是否存在

#### `GLTi_getFileModifiedTime`
- **输入**：`path` — 文件路径
- **输出**：`(success info timeString)` — 成功 `(t "" "<timestamp>")`，文件不存在 `(nil "file not found" "")`
- **逻辑**：读取文件的最后修改时间

#### `GLTi_readFileContent`
- **输入**：`path` — 文件完整路径
- **输出**：`(success info content)` — 成功 `(t "" "<content>")`（文件为空时 `(t "" "")`），失败 `(nil "<reason>" "")`
- **逻辑**：读取指定路径的全部文本

#### `GLTi_writeCmdFile`
- **输入**：`path` — 文件完整路径，`content` — 文件内容
- **输出**：`(success info)` — 成功 `(t "")`，失败 `(nil "<reason>")`
- **逻辑**：递归创建父目录 → 写入指定路径

#### `GLTi_deleteCmdFile`
- **输入**：`path` — 文件完整路径
- **输出**：`(success info)` — 成功或文件不存在 `(t "")`，失败 `(nil "<reason>")`
- **逻辑**：删除指定路径的文件

### 2.2 脚本扫描

#### `GLTi_scanSkillScripts`
- **输入**：`sourceDirs` — `list((path, enabled), ...)`，`existingScripts` — `list((enabled, name, status, path), ...)`，`selfPath` — 自身 loader 文件路径（用于排除）
- **输出**：`(success info result)`
  - `info` 为 assoc list：`(hint scannedCount addedCount skippedCount skippedInfo)` — `hint` 为 `"Scanned N, Added M, Skipped K"` 供前端直接展示；`scannedCount` 扫描总数；`addedCount` 新增数；`skippedCount` 跳过数；`skippedInfo` 为 `list(list(name reason) ...)`，reason 取值 `"already loaded"`（路径去重） / `"not a regular file"`（isFile 返回 nil） / `"isFile signal"`（isFile 系统异常）
  - `result` = `scriptList` — 新增脚本列表 `list((enabled, name, status, path), ...)`，失败时为 `nil`
- **逻辑**：遍历 `enabled=true` 的源目录 → 收集一级 `.il`/`.ils` 文件（不递归、不跟符号链接）→ 排除 `selfPath` 指向的文件 → 与已有列表按路径去重 → 新脚本默认 `enabled=t`、`status="unloaded"`（仅标记不加载，等 Apply 或 OK 时统一 loadi）

### 2.3 脚本加载

#### `GLTi_loadScripts`
- **输入**：`scriptList` — `list((enabled, name, status, path), ...)`，`forceReload` — `t` 时全部加载，`nil` 时跳过 status="loaded"
- **输出**：`(success info result)`
  - `info` = `(hint failures)` — `hint` 始终为字符串（成功 `""`）；`failures` = `list((path reason), ...)`，无失败时为空列表
  - `result` = `updatedList` — 更新 status 后的完整脚本列表 `list((enabled, name, status, path), ...)`，失败时为 `nil`
- **逻辑**：遍历 `enabled=t` 的脚本逐条 `loadi`。成功 status→loaded；失败记入 `info.failures` 列表。不写盘

### 2.4 CMD 管理

三个 Add 函数统一参数结构：

- `cmdInput` = `(name "<name>" content "<content>" reminderEnabled t/nil)` — 用户输入数据
- `opts` = `(validateFileExistence t/nil action nil/overwrite/rename)` — 行为配置

返回值统一为 `(success info presets)`：成功时 `presets` 为已有+新增合并后的完整 `cmdPresets` 列表；失败时 `presets` 为 `nil`。`info` 始终存在，包含 `(mode (opts ...) hint popupMessage popupType)`（popupType 取值：`yes` / `overwrite` / `rename` / `info` / `nil`），多行模式额外包含 `remaining` 子列表。

#### `GLTi_addSingleFileCmd`
- **输入**：`existingPresets`, `cmdInput`, `opts`
- **输出**：`(success info presets)` — 成功 `(t info (preset))`；文件不存在/冲突 `(nil info nil)`
- **逻辑**：文件校验 → 名称处理 → 冲突检测与分流。详细流程参考 `h_补充_add_button_execution_paths.md` §2.4。

#### `GLTi_addMultiFileCmd`
- **输入**：`existingPresets`, `cmdInput`, `opts`
- **输出**：`(success info presets)` — 至少一条成功即 `t`；全部失败 `nil`
- **逻辑**：逐条处理，冲突按类型分流到 `info.remaining`。详细流程参考 `h_补充_add_button_execution_paths.md` §3。

#### `GLTi_addCommandCmd`
- **输入**：`cmdSavePath`, `existingPresets`, `cmdInput`, `opts`
- **输出**：`(success info presets)` — 成功 `(t info (preset))`；冲突/失败 `(nil info nil)`
- **逻辑**：名称冲突检测 → 写物理文件 → 构造 preset。详细流程参考 `h_补充_add_button_execution_paths.md` §4。
- **注**：`opts.validateFileExistence` 固定 `nil`（命令模式不涉及文件校验）

#### `GLTi_presetReplace`
- **输入**：`presets`, `matchIdx`, `matchVal`, `newEntry`
- **输出**：替换后的 `presets` 列表
- **逻辑**：遍历 presets，匹配 `nth(matchIdx p) == matchVal` 的条目替换为 `newEntry`，其余保留。列表顺序不变。被 `GLTi_addSingleFileCmd`（overwrite/rename）和 `GLTi_addCommandCmd`（overwrite）共用。

#### `GLTi_executeFile`
- **输入**：`content` — 文件路径内容（可多行，每行一个文件路径）
- **输出**：`(success info result)`
  - `success` — 至少一条成功为 `t`，全部失败为 `nil`
  - `info` — hint 字符串，供前端直接展示（如 `"3 succeeded, 0 failed"` / `"1 succeeded, 2 failed, check CIW for details"`）
  - `result` — 完整执行列表 `((path t/nil reason) ...)`，保留执行顺序。`t` 时 reason 为 load 返回值，`nil` 时 reason 为 errset 错误详情
- **逻辑**：逐行 `loadi`，每行结果均记入 result，继续后续行

#### `GLTi_executeExpr`
- **输入**：`content` — SKILL 表达式文本
- **输出**：`(success info result)` — 成功 `(t "" <evaluation-result>)`，失败 `(nil "<error>" nil)`
- **逻辑**：整体 `evalstring` 执行

### 2.5 配置持久化

#### `GLTi_loadConfig`
- **输入**：`configFilePath` — 配置文件路径
- **输出**：`(success info config)` — 成功 `(t "" config)`（文件不存在时返回 `(t "" nil)` 视为成功）；失败 `(nil "<reason>" nil)`
- **逻辑**：读磁盘文件 → 逐行 `read` 解析 S 表达式 → 通用读取所有顶层 `(key value)` 形式字段并组装为 config 返回。`skillScripts` 内部统一使用四元表 `(enabled name status path)`：磁盘为三元 `(enabled name path)`，读入时自动补齐 `status="unloaded"`。文件不存在时返回 `(t "" nil)`，由前端填入 `GLTv_bootstrap.defaults`

#### `GLTi_saveConfig`
- **输入**：`configFilePath` — 配置文件路径，`config` — 配置对象，格式 `list((key value) ...)`
- **输出**：`(success info)` — 成功 `(t "")`，失败 `(nil "<reason>")`
- **逻辑**：确保目录存在 → 按 S 表达式格式写配置（自定义 writer：注释分组 + 键值对齐，值用 `print` 转义）→ 通用透传所有 `(key value)` 字段。`skillScripts` 内部为四元 `(enabled name status path)`，写入磁盘时自动剥离 `status` 存储为三元 `(enabled name path)`

### 2.6 日志

#### `GLTi_writeLog`
- **输入**：`level` — `'INFO`/`'WARN`/`'DEBUG`，`msg` — 日志内容
- **输出**：`(success info)` — 成功 `(t "")`，失败 `(nil "<reason>")`
- **逻辑**：特许读取 `GLTv_config.logConfig` 获取日志配置 → 格式化日志行（含时间戳和级别前缀）→ 若 `logToCIW=t` 输出到 CIW → 若 `logToFile=t` 追加到日志文件（超出 `maxLogLines` 裁剪旧行；`maxLogLines=0` 时跳过裁剪，不限制行数）

---

## 三、配置持久化格式

**读写方式**：`read` 逐行解析 S 表达式，自定义 writer 写出带注释和缩进的 S 表达式。值用 `print` 转义（空格、双引号、多行等自动处理）。

```
; GL_Tools config v4 — auto-generated, do not edit

;; ── Paths ──
(cacheDir     "/path/to/cache")
(cmdSavePath  "/path/to/cmd")

;; ── Log ──
(logConfig
  (logFilePath  "/path/to/log")
  (logToFile    t)
  (logToCIW     t)
  (maxLogLines  500)
)

;; ── CMD Presets ──
(cmdPresets
  ("LoadEM"  "/save/EM.il"     cmd  t  nil  3  "2026-05-28 10:00")
  ("IRDrop"  "/skills/IR.il"   file t  t    0  ""))

;; ── Skill Sources ──
(skillSourceDirs
  ("/dir1"  t)
  ("/dir2"  nil))

;; ── Skill Scripts ──
(skillScripts
  (t  "a.il"  "/dir1/a.il")
  (nil "b.il"  "/dir2/b.il"))
```

**列表字段编码**（仅列出与磁盘格式不同的特例，其余字段按 `(key value)` 通用透传）：
- cmdPresets: `(name path type menuEnabled reminderEnabled executionCount lastModifiedTime)`，type 为符号 `cmd`/`file`
- skillSourceDirs: `(path enabled)`
- skillScripts: `(enabled name path)`，status 不落盘（内部四元表转换见 §2.5 load/save）

---

## 四、接口总览

```
前端调用 GLTi_*：
  ├── 文件操作: fileExists, getFileModifiedTime, readFileContent,
  │             writeCmdFile, deleteCmdFile
  ├── 脚本:     scanSkillScripts, loadScripts
  ├── CMD:      addSingleFileCmd, addMultiFileCmd, addCommandCmd, executeFile, executeExpr
  ├── 配置:     loadConfig, saveConfig
  └── 日志:     writeLog（特许直接读全局日志配置）

前端自行处理（不经过后端）：
  路径校验、字符串处理、报表格式化、菜单安装与重建、
  防重入、弹窗确认、数据打包解包
```
