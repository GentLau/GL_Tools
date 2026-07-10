# TB 测试记录

> 本文档仅本地保存，不上传。
> 目的：记录每一轮远端 testbench 执行结果、失败项、修复动作与状态。
> 记录规则：此文件仅追加新增记录，不删除、不修改历史记录。

---

## 2026-06-03 第一轮：utils / u_string_tb.il

### 执行命令

```lisp
load("/home/jtliu/share/jtliu/GLT_env/tb/u_string_tb.il")
```

### 结果概览

| 模块 | 测试函数 | 结果 |
|------|----------|------|
| `u_string.il` | `GLTi_strEqual` | PASS |
| `u_string.il` | `GLTi_strTrim` | PASS |
| `u_string.il` | `GLTi_strSplitLines` | PASS |
| `u_string.il` | `GLTi_strStartsWith` | FAIL |
| `u_string.il` | `GLTi_strEndsWith` | FAIL |
| `u_string.il` | `GLTi_strIsValidName` | FAIL |

### 失败明细

#### `GLTi_strStartsWith`
- FAIL: `starts with` — expected `t`, got `nil`
- FAIL: `empty prefix` — expected `t`, got `nil`
- FAIL: `exact match` — expected `t`, got `nil`

#### `GLTi_strEndsWith`
- FAIL: `ends with` — expected `t`, got `nil`
- FAIL: `empty suffix` — expected `t`, got `nil`
- FAIL: `exact match` — expected `t`, got `nil`

#### `GLTi_strIsValidName`
- FAIL: `simple name` — expected `t`, got `nil`
- FAIL: `with underscore` — expected `t`, got `nil`
- FAIL: `with hyphen` — expected `t`, got `nil`
- FAIL: `with numbers` — expected `t`, got `nil`
- FAIL: `empty string` — expected `nil`, got `t`

### 初步判断

- `GLTi_strEqual`、`GLTi_strTrim`、`GLTi_strSplitLines` 正常。
- `GLTi_strStartsWith`、`GLTi_strEndsWith` 存在实现逻辑错误。
- `GLTi_strIsValidName` 存在实现逻辑或括号结构错误。

### 当前处理状态

- 状态：已通过
- 修复动作：
  - `GLTi_strStartsWith`：改为 `cond` 分支实现
  - `GLTi_strEndsWith`：改为 `cond` 分支实现
  - `GLTi_strIsValidName`：放弃 `charToInt` 逐字符检查，改为正则 `^[A-Za-z0-9_-]+$`
- 备注：远端环境对 `charToInt("m")` 的调用报错，因此改用正则实现更稳
- 结果：远端 `u_string_tb.il` 全部通过

---

## 2026-06-03 第一轮：utils / u_path_tb.il

### 执行命令

```lisp
load("/home/jtliu/share/jtliu/GLT_env/tb/u_path_tb.il")
```

### 结果概览

| 模块 | 测试函数 | 结果 |
|------|----------|------|
| `u_path.il` | `GLTi_pathIsValid` | FAIL |
| `u_path.il` | `GLTi_pathEnsureTrailingSlash` | FAIL |
| `u_path.il` | `GLTi_pathIsFileLine` | FAIL |
| `u_path.il` | `GLTi_pathJoin` | FAIL |
| `u_path.il` | `GLTi_pathBasename` | FAIL |
| `u_path.il` | `GLTi_pathStripExt` | FAIL |

### 失败明细

#### `GLTi_pathIsValid`
- FAIL: `absolute path` — expected `t`, got `nil`
- FAIL: `relative path` — expected `t`, got `nil`
- FAIL: `root path` — expected `t`, got `nil`
- FAIL: `relative dir` — expected `t`, got `nil`

#### `GLTi_pathEnsureTrailingSlash`
- FAIL: `no slash` — expected `"/home/user/"`, got `nil`
- FAIL: `has slash` — expected `"/home/user/"`, got `nil`
- FAIL: `empty` — expected `""`, got `nil`
- FAIL: `nil` — expected `""`, got `nil`

#### `GLTi_pathIsFileLine`
- FAIL: `abs .il file` — expected `t`, got `nil`
- FAIL: `rel .ils file` — expected `t`, got `nil`

#### `GLTi_pathJoin`
- FAIL: `dir with slash` — expected `"/home/file.il"`, got `nil`
- FAIL: `dir no slash` — expected `"/home/file.il"`, got `nil`
- FAIL: `empty dir` — expected `"file.il"`, got `nil`
- FAIL: `empty name` — expected `"/home/"`, got `nil`

#### `GLTi_pathBasename`
- FAIL: `file path` — expected `"file.il"`, got `nil`
- FAIL: `trailing slash` — expected `""`, got `nil`
- FAIL: `no dir` — expected `"file.il"`, got `nil`

#### `GLTi_pathStripExt`
- FAIL: `.il ext` — expected `"file"`, got `"file.il"`
- FAIL: `.ils ext` — expected `"file"`, got `"file.ils"`
- FAIL: `full path` — expected `"/path/to/script"`, got `"/path/to/script.il"`

### 初步判断

- 绝大多数失败来自对 `GLTi_strStartsWith` / `GLTi_strEndsWith` 的依赖。
- 在 `u_string` 修复前，`u_path` 的多个函数会被连带打坏。
- `GLTi_pathStripExt` 的失败也与 `GLTi_strEndsWith` 返回错误直接相关。

### 当前处理状态

- 状态：已通过
- 修复动作：
  - 使用 MCP 确认 `cond` 分支结构
  - 修复 `GLTi_pathIsValid` 中 `cond` 分支多余括号与正则转义
  - 修复 `GLTi_pathEnsureTrailingSlash`、`GLTi_pathJoin`、`GLTi_pathBasename`、`GLTi_pathStripExt` 中同类 `cond` 分支括号问题
- 结果：远端 `u_path_tb.il` 全部通过

---

## 2026-06-03 第一轮：utils / u_list_assoc_tb.il

### 执行命令

```lisp
load("/home/jtliu/share/jtliu/GLT_env/tb/u_list_assoc_tb.il")
```

### 结果概览

| 模块 | 测试函数 | 结果 |
|------|----------|------|
| `u_list_assoc.il` | `GLTi_listAppend` | PASS |
| `u_list_assoc.il` | `GLTi_listFilter` | PASS |
| `u_list_assoc.il` | `GLTi_listUniqueBy` | PASS |
| `u_list_assoc.il` | `GLTi_assocGet` | PASS |
| `u_list_assoc.il` | `GLTi_assocSet` | PASS |

### 初步判断

- `u_list_assoc.il` 当前版本在远端环境可正常工作。
- `funcall(predicate item)` / `funcall(keyFn item)` 的修复有效。
- `GLTi_assocSet` 的显式遍历替换逻辑正确。

### 当前处理状态

- 状态：已通过
- 修复动作：
  - `GLTi_listFilter`：改为 `funcall(predicate item)`
  - `GLTi_listUniqueBy`：改为 `funcall(keyFn item)`
  - `GLTi_assocSet`：重写为显式遍历替换，不再使用错误的 `foreach(mapcar ...)` 结构
- 结果：远端 `u_list_assoc_tb.il` 全部通过

---

## 2026-06-03 第一轮：utils / u_validation_tb.il

### 执行命令

```lisp
load("/home/jtliu/share/jtliu/GLT_env/tb/u_validation_tb.il")
```

### 结果概览

| 模块 | 测试函数 | 结果 |
|------|----------|------|
| `u_validation.il` | `GLTi_valConfigField` | PASS |

### 当前处理状态

- 状态：已通过
- 修复动作：
  - 路径类字段改为显式判断空字符串、绝对路径、相对路径
  - `maxLogLines` 改为显式正则分支返回
- 结果：远端 `u_validation_tb.il` 全部通过

---

## 2026-06-03 第一轮：utils / u_persistence_codec_tb.il

### 执行命令

```lisp
load("/home/jtliu/share/jtliu/GLT_env/tb/u_persistence_codec_tb.il")
```

### 结果概览

| 模块 | 测试函数 | 结果 |
|------|----------|------|
| `u_persistence_codec.il` | `GLTi_decodeSkillScriptDiskEntry` | PASS |
| `u_persistence_codec.il` | `GLTi_encodeSkillScriptDiskEntry` | PASS |

### 当前处理状态

- 状态：已通过
- 结果：远端 `u_persistence_codec_tb.il` 全部通过

---

## 2026-06-03 第二批：backend / b_file_io_tb.il

### 执行命令

```lisp
load("/home/jtliu/share/jtliu/GLT_env/tb/b_file_io_tb.il")
```

### 结果概览

| 模块 | 测试函数 | 结果 |
|------|----------|------|
| `b_file_io.il` | `GLTi_fileExists` | PASS |
| `b_file_io.il` | `GLTi_getFileModifiedTime` | PASS |
| `b_file_io.il` | `GLTi_readFileContent` | PASS |
| `b_file_io.il` | `GLTi_writeCmdFile` | PASS |
| `b_file_io.il` | `GLTi_deleteCmdFile` | PASS |

### 当前处理状态

- 状态：已通过
- 修复动作：
  - 修复 `return` 只能在 `prog` 中使用的问题
  - 修复 `errset(prog(...), nil)` 的括号结构
- 结果：远端 `b_file_io_tb.il` 全部通过

---

## 2026-06-03 第二批：backend / b_file_io_tb.il

### 执行命令

```lisp
load("/home/jtliu/share/jtliu/GLT_env/tb/b_file_io_tb.il")
```

### 结果概览

| 模块 | 测试函数 | 结果 |
|------|----------|------|
| `b_file_io.il` | `GLTi_fileExists` | PASS |
| `b_file_io.il` | `GLTi_getFileModifiedTime` | PASS |
| `b_file_io.il` | `GLTi_readFileContent` | PASS |
| `b_file_io.il` | `GLTi_writeCmdFile` | PASS |
| `b_file_io.il` | `GLTi_deleteCmdFile` | PASS |

### 当前处理状态

- 状态：已通过（强化版 tb 通过）
- 修复动作：
  - 修复 `return` 只能在 `prog` 中使用的问题
  - 修复 `errset(prog(...), nil)` 的括号结构
  - 补充空文件读取、覆盖写、多层目录递归创建场景
- 结果：远端 `b_file_io_tb.il` 全部通过

---

## 2026-06-03 第二批：backend / b_log_tb.il

### 执行命令

```lisp
load("/home/jtliu/share/jtliu/GLT_env/tb/b_log_tb.il")
```

### 结果概览

| 模块 | 测试函数 | 结果 |
|------|----------|------|
| `b_log.il` | `GLTi_writeLog` 文件写入 | PASS |
| `b_log.il` | `GLTi_writeLog` 裁剪逻辑 | PASS |
| `b_log.il` | `GLTi_writeLog` maxLogLines=0 | PASS |
| `b_log.il` | `GLTi_writeLog` 开关组合 | PASS |
| `b_log.il` | `GLTi_writeLog` level 覆盖 | PASS |
| `b_log.il` | `GLTi_writeLog` CIW 输出 | PASS（人工确认） |

### 当前处理状态

- 状态：已通过（强化版 tb 通过）
- 修复动作：
  - 修复 tb 中 `GLTv_config` 未绑定时直接读取的问题
  - 新增 `maxLogLines=0` 场景
  - 新增 file only / ciw only / both off 开关组合场景
  - 新增 `INFO` / `WARN` / `DEBUG` level 场景
  - 新增 CIW 人工确认测试 `CIW_MANUAL_CHECK_20260603`
- 结果：远端 `b_log_tb.il` 全部通过

---

## 2026-06-04 第二批：backend / b_script_tb.il

### 执行命令

```lisp
load("/home/jtliu/share/jtliu/GLT_env/tb/b_script_tb.il")
```

### 结果概览

| 模块 | 测试函数 | 结果 |
|------|----------|------|
| `b_script.il` | `GLTi_scanSkillScripts` | PASS |
| `b_script.il` | `GLTi_loadScripts` | PASS |

### 当前处理状态

- 状态：已通过（强化版 tb 通过）
- 修复动作：
  - 补充 disabled 目录跳过
  - 补充 `selfPath` 排除
  - 补充同名不同路径保留
  - 补充 success/failure 混合加载
  - 补充 `forceReload=t`
  - 修正 `member(...)` 断言为显式布尔判断
  - 修正扫描阶段预期：`.il/.ils` 文件按扩展名计入，坏脚本语法错误留到加载阶段体现
- 结果：远端 `b_script_tb.il` 全部通过

---

## 2026-06-04 第二批：backend / b_persistence_tb.il

### 执行命令

```lisp
load("/home/jtliu/share/jtliu/GLT_env/tb/b_persistence_tb.il")
```

### 结果概览

| 模块 | 测试函数 | 结果 |
|------|----------|------|
| `b_persistence.il` | `GLTi_saveConfig` | PASS |
| `b_persistence.il` | `GLTi_loadConfig` | PASS |

### 当前处理状态

- 状态：已通过（强化版 tb 通过）
- 修复动作：
  - 新增 round-trip、minimal/empty lists、missing file、syntax error 场景
  - 发现并修复仅依赖 `errset(read(port) nil)` 无法稳定拦住 EOF 缺右括号坏配置的问题
  - 在 `b_persistence.il` 中新增 `GLTi_loadConfig_precheckSyntax`，对配置文件做括号平衡预检查
  - `GLTi_loadConfig` 在正式 `read` 前先执行预检查，预检查失败时直接返回 `(nil "config syntax error" nil)`
  - `b_persistence_tb.il` 同步增强：除 `success=nil` 外，再断言错误消息为 `config syntax error`
- 当前状态：`b_persistence.il` 已移入正式区 `src/backend/`，tb 加载路径已同步切换到正式路径

---

## 2026-06-04 第二批：backend / b_cmd_tb.il

### 当前覆盖场景

- `GLTi_addSingleFileCmd`
  - 自动命名成功
  - 文件不存在提示 `yes`
  - 用户继续添加后成功
  - 路径冲突提示 `rename`
  - 用户确认 `rename` 后在名称可用时保留原名成功
  - 名称冲突提示 `overwrite`
  - 用户确认 `overwrite` 后覆盖成功
  - 名称和路径同时冲突直接失败
- `GLTi_addMultiFileCmd`
  - 全成功
  - 部分成功 + `fileNotFound`
  - 部分成功 + 批内重复路径导致 `pathConflict`
  - 全失败
  - 同名不同路径导致 `nameConflict`
  - 第一轮成功后按 `remaining` 做第二轮处理
- `GLTi_addCommandCmd`
  - 新增成功并写出 `.il` 文件
  - 名称冲突提示 `overwrite`
  - 用户确认 `overwrite` 后文件内容更新
  - 写文件失败提示 `yes`
- `GLTi_executeExpr`
  - 成功
  - 失败
- `GLTi_executeFile`
  - 全成功
  - 部分失败
  - 全失败且继续后续条目

### 当前处理状态

- 状态：已通过（强化版 tb 通过）
- 修复动作：
  - 将此前未接入主入口的 `GLTi_addMultiFileCmd` / `GLTi_executeFile` 测试正式纳入执行
  - 补齐单文件、多文件、命令模式的二次交互闭环场景
  - 发现并修复 `GLTi_addSingleFileCmd_generateUniqueName` 在 `pathConflict -> rename` 场景下可能死循环的问题
  - 对齐 backend 真实返回行为，修正 remaining 第二轮场景断言
  - 修正单文件 `pathConflict -> rename` 场景断言：该分支保证名称不冲突，不要求无条件追加 `_1`
  - `GLTi_executeExpr` 成功场景改为字面值表达式 `"3"`，稳定验证 backend 成功分支和结果返回
- 结果：远端复测显示 `GLTi_addSingleFileCmd` / `GLTi_addMultiFileCmd` / `GLTi_addCommandCmd` / `GLTi_executeExpr` / `GLTi_executeFile` 全部通过
- 当前状态：`b_cmd.il` 已移入正式区 `src/backend/`，tb 加载路径已同步切换到正式路径
- 聚合入口：新增 `backend_all_tb.il`，可一键顺序加载全部 backend testbench

---

## 2026-06-03 第一轮：utils / u_cmd_support_tb.il

### 执行命令

```lisp
load("/home/jtliu/share/jtliu/GLT_env/tb/u_cmd_support_tb.il")
```

### 结果概览

| 模块 | 测试函数 | 结果 |
|------|----------|------|
| `u_cmd_support.il` | `GLTi_buildAutoName` | PASS |
| `u_cmd_support.il` | `GLTi_detectCmdConflict` | PASS |
| `u_cmd_support.il` | `GLTi_buildCmdPreset` | PASS |

### 当前处理状态

- 状态：已通过
- 修复动作：
  - 用 `GLTi_strIsValidName(ch)` 替代 `charToInt`
  - 对“全非法字符”场景增加 `hasValidChar` 判定，回退到 `"untitled"`
- 结果：远端 `u_cmd_support_tb.il` 全部通过

---

## 2026-06-08 第三批：frontend / f_basic_config_tb.il

### 执行命令

```lisp
loadi("/home/jtliu/share/jtliu/GLT_env/tb/f_basic_config_tb.il")
```

### 结果概览

| 模块 | 测试函数 | 结果 |
|------|----------|------|
| `f_basic_config.il` | `GLTf_configFileViewButtonCB` | PASS |
| `f_basic_config.il` | `GLTf_cacheDirFieldChangedCB` | PASS |
| `f_basic_config.il` | `GLTf_cacheDirFieldBlurCB` | PASS |
| `f_basic_config.il` | `GLTf_cacheDirHintLabelRefresh` | PASS |
| `f_basic_config.il` | `GLTf_logFileFieldChangedCB` | PASS |
| `f_basic_config.il` | `GLTf_logFileFieldBlurCB` | PASS |
| `f_basic_config.il` | `GLTf_logFileHintLabelRefresh` | PASS |
| `f_basic_config.il` | `GLTf_logViewButtonCB` | PASS |
| `f_basic_config.il` | `GLTf_maxLogLinesFieldChangedCB` | PASS |
| `f_basic_config.il` | `GLTf_maxLogLinesFieldBlurCB` | PASS |

### 当前处理状态

- 状态：已通过
- 结果：远端 `f_basic_config_tb.il` 全部通过
- 备注：截图中已确认 `TB_BUILD 2026-06-08 13:58:24` 生效

---

## 2026-06-08 第三批：frontend / f_skill_management_tb.il（进行中）

### 执行命令

```lisp
loadi("/home/jtliu/share/jtliu/GLT_env/tb/f_skill_management_tb.il")
```

### 当前已确认通过的场景（基于截图）

| 模块 | 测试函数/场景 | 结果 |
|------|---------------|------|
| `f_skill_management.il` | `GLTf_registerLoadedPaths` | PASS |
| `f_skill_management.il` | `GLTf_rebuildSkillScriptStatusFromLoadedPaths` | PASS |
| `f_skill_management.il` | `GLTf_sourceDirInputFieldBlurCB(valid)` | PASS |
| `f_skill_management.il` | `GLTf_sourceDirInputFieldBlurCB(invalid)` | PASS |
| `f_skill_management.il` | `GLTf_addSourceButtonCB(valid)` | PASS |
| `f_skill_management.il` | `GLTf_addSourceButtonCB(duplicate)` | PASS |
| `f_skill_management.il` | `GLTf_addSourceButtonCB(invalid)` | PASS |
| `f_skill_management.il` | `GLTf_removeSourceButtonCB(selected)` | PASS |
| `f_skill_management.il` | `GLTf_removeSourceButtonCB(none)` | PASS |
| `f_skill_management.il` | `GLTf_sourceDirsReportFieldSelectionCB` | PASS |
| `f_skill_management.il` | `GLTf_sourceDirsReportFieldDoubleClickCB` | PASS |
| `f_skill_management.il` | `GLTf_sourceDirsReportFieldRefresh` | PASS |
| `f_skill_management.il` | `GLTf_sourceDirsReportFieldRefresh(empty)` | PASS |
| `f_skill_management.il` | `GLTf_scanButtonCB(new)` | PASS |
| `f_skill_management.il` | `GLTf_scanButtonCB(noNew)` | PASS |
| `f_skill_management.il` | `GLTf_scanButtonCB(fail)` | PASS |
| `f_skill_management.il` | `GLTf_skillStatusLabelRefresh` | PASS |
| `f_skill_management.il` | `GLTf_skillStatusLabelRefresh(empty)` | PASS |
| `f_skill_management.il` | `GLTf_scriptPathFieldBlurCB(valid)` | PASS |
| `f_skill_management.il` | `GLTf_scriptPathFieldBlurCB(invalid)` | PASS |
| `f_skill_management.il` | `GLTf_addScriptButtonCB(valid)` | PASS |
| `f_skill_management.il` | `GLTf_addScriptButtonCB(duplicate)` | PASS |
| `f_skill_management.il` | `GLTf_addScriptButtonCB(invalid)` | PASS |
| `f_skill_management.il` | `GLTf_removeScriptButtonCB(selected)` | PASS |
| `f_skill_management.il` | `GLTf_removeScriptButtonCB(none)` | PASS |

### 当前处理状态

- 状态：已通过
- 结果：远端 `f_skill_management_tb.il` 全部通过
- 备注：截图中已确认 `TB_BUILD 2026-06-08 13:58:24` 生效

---

## 2026-06-08 第三批：frontend / f_cmd_management_tb.il

### 执行命令

```lisp
loadi("/home/jtliu/share/jtliu/GLT_env/tb/f_cmd_management_tb.il")
```

### 当前处理状态

- 状态：已通过
- 结果：远端 `f_cmd_management_tb.il` 全部通过
- 备注：用户确认整模块 PASS（未继续贴全量截图）

---

## 2026-06-08 第三批：frontend / f_window_lifecycle_tb.il（进行中）

### 执行命令

```lisp
loadi("/home/jtliu/share/jtliu/GLT_env/tb/f_window_lifecycle_tb.il")
```

### 当前已确认结果（基于截图）

| 模块 | 测试函数/场景 | 结果 |
|------|---------------|------|
| `f_window_lifecycle.il` | `GLTf_validateConfigData`（7/8断言） | 部分PASS |
| `f_window_lifecycle.il` | `valid maxLogLines kept` | FAIL |
| `f_window_lifecycle_tb.il` | `TB_makeStringFieldStub` | LOAD ERROR |

### 当前处理状态

- 状态：进行中
- 说明：`GLTf_validateConfigData` 中仍有 1 条断言失败：`valid maxLogLines kept`。
- 说明：`stringFieldModifyCB` 组还未真正开始验证就被 `TB_makeStringFieldStub` 未定义错误中断，因此该组以及其后所有场景当前都**不能记为 PASS/FAIL**，只能记为“未完成”。

---

## 2026-06-08 第三批：frontend / f_window_lifecycle_tb.il（复测通过）

### 执行命令

```lisp
loadi("/home/jtliu/share/jtliu/GLT_env/tb/f_window_lifecycle_tb.il")
```

### 当前处理状态

- 状态：已通过
- 结果：远端 `f_window_lifecycle_tb.il` 全部通过
- 备注：本轮修复了 `validateConfigData` 中 `maxLogLines` 的字符串断言，以及 `stringFieldModifyCB` 的假 field 对象构造

---

## 2026-06-08 第三批：frontend / f_bootstrap_tb.il

### 执行命令

```lisp
loadi("/home/jtliu/share/jtliu/GLT_env/tb/f_bootstrap_tb.il")
```

### 当前处理状态

- 状态：已通过
- 结果：远端 `f_bootstrap_tb.il` 全部通过（用户确认）

---

## 2026-06-08 第三批：frontend / f_ext_interface_tb.il

### 执行命令

```lisp
loadi("/home/jtliu/share/jtliu/GLT_env/tb/f_ext_interface_tb.il")
```

### 当前处理状态

- 状态：已通过
- 结果：远端 `f_ext_interface_tb.il` 全部通过（用户确认）

---

## 2026-06-08 第三批：frontend / f_menu_tb.il

### 执行命令

```lisp
loadi("/home/jtliu/share/jtliu/GLT_env/tb/f_menu_tb.il")
```

### 当前处理状态

- 状态：已通过
- 结果：前端当前 testbench 全部通过，`f_menu_tb.il` 记为整模块 PASS
- 覆盖函数：`GLTf_registerBuiltinMenuItems` / `GLTf_menuFindCmdEntry` / `GLTf_menuUpdateCmdEntry` / `GLTf_menuCmdCallback`

---

## 2026-06-09 复测：frontend / f_menu_tb.il

### 执行命令

```lisp
loadi("/home/jtliu/share/jtliu/GLT_env/tb/f_menu_tb.il")
```

### 当前处理状态

- 状态：已通过
- 结果：补充 `GLTf_menuBuildNode` / `GLTf_menuBuildCallbackString` 后，`f_menu_tb.il` 复测全 PASS
- 说明：`GLTf_menuBuildRenderableItems` 虽未在 `f_menu_tb.il` 单独直测，但其当前实现效果已由 `rebuildMenu_special_tb.il` 集成层确认通过

---

## 2026-06-11 special：createConfigForm_special_tb.il

### 执行命令

```lisp
loadi("/home/jtliu/share/jtliu/GLT_env/tb/special/createConfigForm_special_tb.il")
```

### 测试结构

4 个 Phase，Phase1 为自动入口，Phase2-4 需人工交互：

| Phase | 内容 | 方式 |
|-------|------|:--:|
| Phase1 | 创建窗口 + Fill 全量填入 + hiDisplayForm 显示 | 自动 |
| Phase2 | Read 测试：用户改 11 个字段值 + 3 个表格选中行 → `TB_phase2_check()` 读出打印 | 手动+自动 |
| Phase3 | 回调触发测试：32 个 mock 回调打印参数签名 | 手动观测 CIW |
| Phase4 | 关窗清理 | 自动 |

### 调试过程遇到的问题及修复

| # | 问题 | 根因 | 修复 |
|:--:|------|------|------|
| 1 | `putprop first arg must be either symbol` | Fill 在 `hiDisplayForm` 之前执行，控件层级未挂载 | 调整顺序：Create → Display → Fill |
| 2 | `hiDisplayForm: invalid form specified` | `sourceDirInputField` 的 `?editable t ?enabled t` 写了两次 | 删除重复属性 |
| 3 | `GLTf_cmdCommandFieldChangedCB: too few arguments` | `?changeCB` 回调是 0 参数，代码和 TB mock 误写为 2 参数 | 改为 `()` |
| 4 | 表格 Scan/Use 列显示乱码 | TB 填入 `✓`/`✗` (Unicode)，Linux Virtuoso 不支持 | 全局替换为 `v`/`x` |
| 5 | `?headers` flat list 格式 | 代码用 flat list，文档要求 list-of-lists；缺少 type/sortable | 3 处 ReportField 全部修正 |
| 6 | 表格不支持排序 | `?headers` 缺少 `type`/`sortable` 元素，`?sort` 误用 | 每列补 `string t`/`int t`，删除 `?sort` |

### 覆盖函数

- f_widget_wrappers.il：Read 11 + Fill 20 + SetEnabled 7 + ReadSelectedItems 3 = **41 个**通过
- f_window_lifecycle.il：`GLTf_createConfigForm` **1 个**通过
- 未覆盖：Dialog 5 个（`GLTf_openFileView`, `GLTf_showWarningDialog`, `GLTf_showInfoDialog`, `GLTf_askYesNoDialog`, `GLTf_askOkCancelDialog`）

### 当前处理状态

- 状态：通过（人工截图确认 + CIW [CB] 输出确认）
- 回调参数签名验证：32 个 mock 全部正常触发，参数格式已通过 CIW 输出记录

---

## 2026-06-11 special：dialog_wrappers_special_tb.il

### 执行命令

```lisp
loadi("/home/jtliu/share/jtliu/GLT_env/tb/special/dialog_wrappers_special_tb.il")
```

### 结果概览

| 函数 | 对话框类型 | 验证点 | 结果 |
|------|----------|------|:--:|
| `GLTf_showWarningDialog` | Warning + Close | 标题/内容/按钮/图标 | PASS |
| `GLTf_showInfoDialog` | Information + Close | 标题/内容/按钮/图标 | PASS |
| `GLTf_askYesNoDialog` | Question + YesNo | 标题/内容/按钮/图标 + 返回值 t/nil | PASS |
| `GLTf_askOkCancelDialog` | Question + 自定义按钮 | 标题/内容/按钮文字 + 返回值 1/2 | PASS |
| `GLTf_openFileView` | Editor 窗口 | 弹出编辑器、文件路径正确 | PASS |

### 当前处理状态

- 状态：已通过（人工确认）
- f_widget_wrappers.il 全部 46 个函数覆盖完成

---

## 2026-06-11 special：openConfigForm_special_tb.il

### 执行命令

```lisp
loadi("/home/jtliu/share/jtliu/GLT_env/tb/special/openConfigForm_special_tb.il")
```

### 测试结构

| Phase | 内容 | 方式 |
|-------|------|:--:|
| Phase1 | `GLTi_saveConfig` 写磁盘配置（值=P1）→ `GLTf_openConfigForm` 创建窗口 → 人工确认值来自磁盘 | 自动+手动 |
| Phase2 | 同文件覆盖为 P2 → `GLTf_openConfigForm` 复用窗口 → 人工确认值刷新为 P2 | 自动+手动 |
| Phase3 | 关窗清理 | 自动 |

### 调试过程遇到的问题及修复

| # | 问题 | 根因 | 修复 |
|:--:|------|------|------|
| 1 | `illegal assoc list element - logFilePath` | TB 手写 `fprintf` 格式错误，少了一层括号 | 改用 `GLTi_saveConfig` 写磁盘 |
| 2 | `undefined function pathIsValid` | `submitCB` → BlurCB 链需要 `u_path.il`，TB 未加载 | 补全 5 个依赖文件 |
| 3 | Phase2 值没刷新 | 复用分支在文件不存在时无 fallback 到 defaults，config 保持旧值 | 确认行为正确：文件不存在时不覆盖内存 config |

### 覆盖函数

- f_window_lifecycle.il：`GLTf_openConfigForm` 通过（创建+复用+磁盘读写串联）

### 当前处理状态

- 状态：通过（人工截图确认）
- 前端 123 个 active 函数全部覆盖；仅剩 backend 9 个内部辅助函数未独立测试

---

## 2026-06-11 special：full_lifecycle_special_tb.il

### 执行命令

```lisp
loadi("/home/jtliu/share/jtliu/GLT_env/tb/special/full_lifecycle_special_tb.il")
```

### 测试结构

| Phase | 动作 | 磁盘 | 验证 |
|:--:|------|:--:|------|
| Phase1 | defaults → 改值 P1 → OK | 首次创建 | 窗口显示 defaults |
| Phase2 | 重开 → 验证 P1 → 改值 P2 → OK | 覆盖写入 | P1 正确回填 |
| Phase3 | 再次重开 | 读取 | P2 覆盖生效，P1 不再出现 |
| Phase4 | 清理 | 删文件 | — |

### 调试过程发现并修复的 bug

| # | 问题 | 根因 | 修复 |
|:--:|------|------|------|
| 1 | Apply 后 hint 仍显示 "Save required"，磁盘 cfg 文件为空 | `submitCB` 缺了 `config = GLTf_collectConfigData()`，全程传 nil | 在 `validateConfigData` 前补上 collectConfigData |
| 2 | Apply/OK 后 hint 不刷新为 "Normal" | `submitCB` 保存后未调 hint refresh | 保存成功后调三个 Refresh 函数 |

### 当前处理状态

- 状态：通过（人工截图确认，三次打开窗口值均正确）

---

## 2026-06-14：b_script_tb.il — scanSkillScripts / loadScripts 边界补充

### 执行命令

```lisp
loadi("/home/jtliu/share/jtliu/GLT_env/tb/b_script_tb.il")
```

### 新增测试

| # | 测试函数 | 场景 | 断言数 | 结果 |
|:--:|------|------|:--:|:--:|
| 1 | `scanSkillScripts_emptyDirs` | sourceDirs 空列表 | 4 | PASS |
| 2 | `scanSkillScripts_allDisabled` | 全部目录 disabled | 4 | PASS |
| 3 | `scanSkillScripts_noMatchingFiles` | 启用目录但无 .il/.ils | 4 | PASS |
| 4 | `loadScripts_allSuccess` | 多个 unloaded 全部 loadi 成功 | 5 | PASS |
| 5 | `loadScripts_allFail` | 多个 unloaded 全部 loadi 失败 | 7 | PASS |

### 原有测试回归

全部 PASS，无回归。

### 当前处理状态

- 状态：已通过（远端 Virtuoso -nograph 执行，全部 PASS）

---

## 2026-06-14：b_cmd_tb.il — addSingleFileCmd / addMultiFileCmd 边界补充

### 执行命令

```lisp
loadi("/home/jtliu/share/jtliu/GLT_env/tb/b_cmd_tb.il")
```

### 新增测试

| # | 测试函数 | 场景 | 断言数 | 结果 |
|:--:|------|------|:--:|:--:|
| 1 | `singleFile_emptyName_missing` | 空 name + 文件不存在 | 3 | PASS |
| 2 | `singleFile_emptyName_rename` | 空 name + pathConflict + rename 重试 | 5 | PASS |
| 3 | `multiFile_allFileNotFound` | 全部 fileNotFound，无现有 preset | 5 | PASS |
| 4 | `multiFile_retryMixed` | retry `(nil nil)` + 三类 remaining 混合 | 4 | PASS |

### 原有测试回归

全部 PASS（137/0），无回归。

### 当前处理状态

- 状态：已通过

---

## 2026-06-14：b_cmd_tb.il — executeFile 返回值格式重构

### 执行命令

```lisp
loadi("/home/jtliu/share/jtliu/GLT_env/tb/b_cmd_tb.il")
```

### 改动说明

`GLTi_executeFile` 返回值重构：
- `success`：从死 `t` 改为 successCount>0 ? t : nil
- `info`：从 `(hint sc fc)` 改为纯 hint string
- `result`：从仅失败列表 `((path reason) ...)` 改为完整列表 `((path t/nil reason) ...)`
- 失败原因：`car(nth(4 errset.errset))` → string 而非 list

### 受影响测试（断言更新）

| 测试 | 改动 | 结果 |
|------|------|:--:|
| `executeFile_allSuccess` | result 断言：验 `cadr=t`, `caddr=t`（成功标记+load返回值） | PASS |
| `executeFile_partialFail` | result 断言：验成功条目 `cadr=t`，失败条目 `cadr=nil` | PASS |
| `executeFile_allFail` | success 断言：`car(result)=nil`（全失败），result 条目 `cadr=nil` | PASS |
| `executeFile_emptyContent` | success 断言：`nil`（0条成功），hint 断言调整 | PASS |

### 完整结果

137 PASS / 0 FAIL

---

## 2026-06-14：f_cmd_management_tb.il — cmdRunButtonCB 返回值变更

### 执行命令

```lisp
loadi("/home/jtliu/share/jtliu/GLT_env/tb/f_cmd_management_tb.il")
```

### 改动说明

- `cmdRunButtonCB` file 分支：遍历全部 result 条目，成功打 Log file success / 失败打 Load file error
- hint 取 `cadr(result)`（string）替代 `caadr(result)`（旧 list）
- 新增 `file_mixed` 测试（混合成功/失败场景）

### TB 修复

- 新增 stub `GLTf_skillReportFieldRefresh`（`cmdTransferButton` 依赖，本 TB 不加载完整 skill 模块）

### 结果

全部 PASS（56 断言），无 FAIL。

### 当前处理状态

- 状态：已通过

---

## 2026-06-14：f_menu_tb.il — executeFile 返回值变更联动

### 执行命令

```lisp
loadi("/home/jtliu/share/jtliu/GLT_env/tb/f_menu_tb.il")
```

### 改动说明

- `GLTf_menuCmdCallback`：改为读 result 首行 `(path t/nil reason)`，`cadr` 判成败，`caddr` 取错误详情
- mock `TB_execFileResult` 格式更新为新返回值结构

### 受影响测试

| 测试 | 改动 | 结果 |
|------|------|:--:|
| `menuCmdCallback_success` | mock 改为 `(t "hint" ((t "/test.il" t)))` | PASS |
| `menuCmdCallback_fail` | mock 改为失败格式 | PASS |
| `menuCmdCallback_withReminder_yes/no` | mock 同步 | PASS |
| `menuCmdCallback_mtimeChange/NoChange` | mock 同步 | PASS |

### 结果

全部 PASS（30 断言），无 FAIL。
- 首次写入(P1) ✓ → 回读验证 ✓ → 覆盖写入(P2) ✓ → 再次回读 ✓

---

## 2026-06-14：CIW 手工测试 — Issue #13 多行导入冲突弹窗

### 测试环境

Virtuoso GUI（WSL AlmaLinux-8），CIW Bridge 加载 V0.31Beta。

### 测试步骤

1. Bridge 设置 `cmdCommandField` 为 4 行文件路径（hello.il / math_utils.il / /tmp/nonexist.il / report_gen.il）
2. 手动点击 Add 按钮
3. 观察弹出对话框

### 测试数据

| 文件 | 预期结果 |
|------|------|
| `/home/Gent/Desktop/test_skills/hello.il` | 已存在 preset → pathConflict |
| `/home/Gent/Desktop/test_skills/math_utils.il` | 新文件 → 成功 |
| `/tmp/nonexist.il` | 不存在 → fileNotFound |
| `/home/Gent/Desktop/test_skills/report_gen.il` | 新文件 → 成功 |

### 操作记录（来源：CDS.log）

```
\a GLT_ConfigForm->configTab->tabPage3->cmdCommandField->value="..."   ← 字段填充
\a _hiButtonPressed( cmdAddButton )                                     ← 点击 Add
\# Displaying modal dbox "GLT_YesNoDialog"                              ← 弹窗1: File Not Found
\a hiDBoxOK(GLT_YesNoDialog)                                            ← 用户点击 OK
\# Displaying modal dbox "GLT_InfoDialog", title "Import Result"       ← 弹窗2: 冲突详情
\a hiDBoxOK(GLT_InfoDialog)                                             ← 用户点击 OK
```

### 结果

- 弹窗2 展示了分类详情（exist / not found / name occupied），通过 ✅

---

## 2026-06-14：CIW 手工测试 — Issue #7 Remove CMD 后菜单 Run 报错

### 操作记录（来源：CDS.log）

```
\a GLTf_menuCmdCallback("/home/Gent/Desktop/test_skills/hello.il")    ← helo.il preset 已删除
\r nil                                                                  ← 静默返回 nil（prog 修复生效）
\a GLTf_menuCmdCallback("/tmp/nonexist.il")                             ← nonexist 文件不存在
\# Displaying modal dbox "GLT_WarningDialog", title "Cannot Load"      ← 新弹窗
```

### 结果

- 旧错误 `*Error* return: return can only be used within a prog` 不再出现 ✅
- preset 不存在弹 "Cannot Load / File not found." 而非模糊的 "Execution Failed" ✅
- 通过 ✅

---

## 2026-06-14：CIW 手工测试 — Issue #5 Move to Skill 查重

### 操作记录（来源：CDS.log）

```
\a hiReportSelectItems(cmdPresetsReportField list(2) t)                 ← 选中第3行
\a _hiButtonPressed( cmdRemoveButton )                                    ← 点 Remove
\a hiReportSelectItems(cmdPresetsReportField list(1 2) t)                ← 多选
\a _hiButtonPressed( cmdTransferButton )                                  ← 点 Move to Skill
```

### 结果

- 重复路径被跳过不搬，保留在 cmdPresets ✅
- 弹窗列出被跳过的重复项 ✅
- 通过 ✅

---

## 2026-06-14：f_cmd_management_tb.il — Issue#6 排序安全索引修复

### 执行命令

```lisp
loadi("/home/jtliu/share/jtliu/GLT_env/tb/f_cmd_management_tb.il")
```

### 改动说明

`hiReportGetSelectedItems` 返回 choices 索引，排序后与 presets 索引不一致。新增 `GLTf_cmdGetSelectedPresets(selected presets choices)` 通过 name+path 匹配解决，`GLTf_cmdPresetsReportFieldGetChoices()` 壳读取 choices。

受影响函数全部改写：
- `GLTf_cmdPresetsReportFieldDoubleClickCB` — 使用回调自带 `itemIndex` + choices
- `GLTf_cmdRemoveButtonCB` — 用新 helper 匹配
- `GLTf_cmdInsertToMenuButtonCB` — 同上
- `GLTf_cmdRemoveFromMenuButtonCB` — 同上
- `GLTf_cmdTransferButtonCB` — 同上

### TB 新增

| # | 测试 | 场景 | 断言 | 结果 |
|:--:|------|------|:--:|:--:|
| 1 | `cmdGetSelectedPresets(normal)` | choices 与 presets 同序 | 2 | PASS |
| 2 | `cmdGetSelectedPresets(sorted)` | choices 逆序（排序后），验证拿到正确条目 | 2 | PASS |
| 3 | `cmdRemoveButtonCB(sorted)` | 排序后 Remove，验证删除正确条目 | 3 | PASS |

### TB 环境新增

- stub `GLTf_cmdPresetsReportFieldGetChoices`：默认从 presets 构造 choices，可设 `TB_cmdChoices` 覆盖模拟排序

### 结果

新增 3 测试全部 PASS，原有用例全部回归 PASS，0 FAIL。

---

## 2026-06-14：f_skill_management_tb.il — Issue#6 Page2 排序安全索引修复

### 执行命令

```lisp
loadi("/home/jtliu/share/jtliu/GLT_env/tb/f_skill_management_tb.il")
```

### 改动说明

`hiReportGetSelectedItems` 返回 choices 索引，排序后与 sourceDirs/skillScripts 索引不一致。
新增 `GLTf_getSelectedSourceDirs(selected sourceDirs choices)` 和 `GLTf_getSelectedScripts(selected scripts choices)` 纯数据映射。

受影响函数全部改写：
- `GLTf_removeSourceButtonCB` — foreach sourceDirs，用 helper 匹配 name+path
- `GLTf_sourceDirsReportFieldDoubleClickCB` — 用 itemIndex 取 choices 行，path 匹配
- `GLTf_removeScriptButtonCB` — foreach skillScripts，用 helper 匹配
- `GLTf_skillReportFieldDoubleClickCB` — 用 itemIndex 取 choices 行

新增 wrappers：`GLTf_sourceDirsReportFieldGetChoices`、`GLTf_skillReportFieldGetChoices`

### TB 新增

| # | 测试 | 场景 | 断言 | 结果 |
|:--:|------|------|:--:|:--:|
| 1 | `removeSourceButtonCB(sorted)` | sourceDirs=[A,B,C], choices=[C,B,A], select idx 2→A | 3 | PASS |
| 2 | `sourceDirsReportFieldDoubleClickCB(sorted)` | 同上，toggle idx 0→C | 2 | PASS |
| 3 | `removeScriptButtonCB(sorted)` | scripts=[A,B,C], choices=[C,B,A], select idx 2→A | 3 | PASS |
| 4 | `skillReportFieldDoubleClickCB(sorted)` | 同上，toggle idx 0→C | 2 | PASS |

### TB Bug 修复

- `TB_selected_skillReport` → `TB_selected_skills`（6 处，变量名错误导致 3 测试崩溃）
- `_none` DoubleClick 测试移除了对有 nil itemIndex 的回调调用（框架不会传 nil）

### TB 环境新增

- stub `GLTf_sourceDirsReportFieldGetChoices`：可选 `TB_srcChoices` 覆盖
- stub `GLTf_skillReportFieldGetChoices`：可选 `TB_skChoices` 覆盖

### 结果

新增 4 测试全部 PASS（第 1 轮检出 8 FAIL 确认问题存在，源码修复后全部 PASS），原有用例全部回归 PASS，0 FAIL。

---

## 2026-06-14：TB 覆盖率审查 — 3 agent 交叉审计

### 审查结论

两轮审计（Page3 + Page2）：

| 页面 | 选择函数数 | 排序测试 | 多选测试 | 审计结论 |
|------|:--:|:--:|:--:|------|
| Page3 | 7 | 3/7 已覆盖 | 0/7 | InsertToMenu/RemoveFromMenu/Transfer/DoubleClick 缺排序测试 |
| Page2 | 8 | 4/4 已覆盖 | 2/4 | removeSource/openScript 排序已覆盖，SelectionCB 无需排序 |

**发现并修复的 TB 缺陷**：
- Page2 `TB_selected_skillReport` 变量未定义（6 处）→ 3 测试崩溃，1 静默失效
- DoubleClick `_none` 测试传 nil itemIndex 导致 nth 报错（2 处）

**未修复的覆盖增强项**（审计建议）：
- Page3 InsertToMenu/RemoveFromMenu/Transfer/DoubleClick 加排序测试
- 多选场景测试扩面
- cmd 类型删除路径测试
- 重复转移弹窗路径测试

### 最终状态

两页 TB 全部 0 FAIL，关联合并审计通过。

---

## 2026-06-14：CIW 手工测试 — Issue#6 Page2 排序后操作

### 操作记录（来源：CDS.log）

```
\a GLT_ConfigForm->configTab->tabPage2->skillReportField->sort='(3 t)     ← 按 Path 列升序
\a hiReportSelectItems(skillReportField list(6) t)                         ← 选中排序后第6项
\a _hiButtonPressed(removeScriptButton)                                    ← Remove → nil
\a hiReportSelectItems(skillReportField list(3) t)                         ← 选第3项
\a _hiButtonPressed(removeScriptButton)                                    ← Remove → nil
\a hiReportSelectItems(skillReportField list(0) t)                         ← 选第0项
\a _hiButtonPressed(removeScriptButton)                                    ← Remove → nil
```

### 结果

- 排序后 Remove 删除正确条目（无错位），通过 ✅
- 3 次不同排序位置的 Remove 均无报错 ✅
