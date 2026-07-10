# GL_Tools 后端函数定义

> 日期：2026-06-02
> 版本：v9
> 基于：golden_01_UI_design.md / golden_02_backend_design.md / 补充_add_button_execution_paths.md
> 与 04_function_spec.md 配合使用，定义全部后端公开函数与后端小接口函数。

---

## 一、后端公开函数

### 1.1 文件操作

#### `GLTi_fileExists()`
- **输入**：`path`
- **输出**：`(success info exists)`
- **功能**：检查文件是否存在
- **被调用点**：`GLTf_configFileViewButtonCB`、`GLTf_logViewButtonCB`
- **调用点**：无

#### `GLTi_getFileModifiedTime()`
- **输入**：`path`
- **输出**：`(success info timeString)`
- **功能**：获取文件最后修改时间
- **被调用点**：`GLTf_cmdRefreshButtonCB`、`GLTi_addSingleFileCmd`、`GLTi_addMultiFileCmd`、`GLTi_addCommandCmd`
- **调用点**：无

#### `GLTi_readFileContent()`
- **输入**：`path`
- **输出**：`(success info content)`
- **功能**：读取完整文本
- **被调用点**：`GLTf_cmdPresetsReportFieldDoubleClickCB`
- **调用点**：无

#### `GLTi_writeCmdFile()`
- **输入**：`path`, `content`
- **输出**：`(success info)`
- **功能**：创建父目录并写入文件
- **被调用点**：`GLTi_addCommandCmd`
- **调用点**：无

#### `GLTi_deleteCmdFile()`
- **输入**：`path`
- **输出**：`(success info)`
- **功能**：删除指定文件
- **被调用点**：`GLTf_cmdRemoveButtonCB`
- **调用点**：无

### 1.2 脚本扫描与加载

#### `GLTi_scanSkillScripts()`
- **输入**：`sourceDirs`, `existingScripts`, `selfPath`
- **输出**：`(success info result)` — `info` 为 assoc list `(hint scannedCount addedCount skippedCount skippedInfo)`
- **功能**：扫描启用目录、排除自身、去重，返回新增脚本 + 跳过列表
- **被调用点**：`GLTf_scanButtonCB`
- **调用点**：无

#### `GLTi_loadScripts()`
- **输入**：`scriptList`, `forceReload`
- **输出**：`(success info result)`
- **功能**：逐条 `loadi` 脚本，更新 status，返回 failures
- **被调用点**：`GLTf_skillApplyButtonCB`、`GLTf_reloadAllButtonCB`、`GLTf_submitCB`、Bootstrap 初始化
- **调用点**：无

### 1.3 CMD Add

#### `GLTi_addSingleFileCmd()`
- **输入**：`existingPresets`, `cmdInput`, `opts`
- **输出**：`(success info presets)`
- **功能**：单行文件模式 Add：文件存在校验、自动命名、冲突检测、构造 preset
- **被调用点**：`GLTf_cmdAddButtonCB`
- **调用点**：`GLTi_getFileModifiedTime`

#### `GLTi_addMultiFileCmd()`
- **输入**：`existingPresets`, `cmdInput`, `opts`
- **输出**：`(success info presets)`
- **功能**：多行文件模式 Add：逐行处理、remaining 分类、部分成功落定
- **被调用点**：`GLTf_cmdAddButtonCB`
- **调用点**：`GLTi_getFileModifiedTime`

#### `GLTi_addCommandCmd()`
- **输入**：`cmdSavePath`, `existingPresets`, `cmdInput`, `opts`
- **输出**：`(success info presets)`
- **功能**：命令模式 Add：冲突检测、写物理文件、构造 preset
- **被调用点**：`GLTf_cmdAddButtonCB`
- **调用点**：`GLTi_writeCmdFile`、`GLTi_getFileModifiedTime`

### 1.4 CMD 执行

#### `GLTi_executeFile()`
- **输入**：`content`
- **输出**：`(success info result)` — `success` 至少一条成功为 `t`，全失败为 `nil`；`info` 为 hint 字符串供前端展示；`result` = `((path t/nil reason) ...)` 完整执行列表
- **功能**：逐行 `loadi` 文件路径，每行结果（路径、成败、返回值/错误）均记入 result
- **被调用点**：`GLTf_cmdRunButtonCB`、菜单 `cmd:<name>` 回调
- **调用点**：无

#### `GLTi_executeExpr()`
- **输入**：`content`
- **输出**：`(success info result)`
- **功能**：`evalstring` 执行 SKILL 表达式
- **被调用点**：`GLTf_cmdRunButtonCB`
- **调用点**：无

### 1.5 配置持久化

#### `GLTi_loadConfig()`
- **输入**：`configFilePath`
- **输出**：`(success info config)`
- **功能**：从磁盘读配置并组装 `GLTv_config` 结构
- **被调用点**：Bootstrap 初始化、`GLTf_openConfigForm`
- **调用点**：无

#### `GLTi_saveConfig()`
- **输入**：`configFilePath`, `config`
- **输出**：`(success info)`
- **功能**：将配置对象写回磁盘
- **被调用点**：`GLTf_submitCB`
- **调用点**：无

### 1.6 日志

#### `GLTi_writeLog()`
- **输入**：`level`, `msg`
- **输出**：`(success info)`
- **功能**：格式化日志并按 `GLTv_config.logConfig` 输出到 CIW / 文件
- **被调用点**：所有前端业务模块需要记录日志时
- **调用点**：无

---

## 二、后端小接口函数

### 2.1 String / Text

#### `GLTi_strEqual()`
- **输入**：`a`, `b`
- **输出**：`t/nil`
- **功能**：判断两个字符串是否相等
- **被调用点**：前端校验、后端比较
- **调用点**：无

#### `GLTi_strTrim()`
- **输入**：`text`
- **输出**：`trimmedText`
- **功能**：去首尾空白
- **被调用点**：前端内容预处理、后端必要清理
- **调用点**：无

#### `GLTi_strSplitLines()`
- **输入**：`text`
- **输出**：`lineList`
- **功能**：按换行拆分
- **被调用点**：前端模式判定、后端逐行处理
- **调用点**：无

#### `GLTi_strStartsWith()`
- **输入**：`text`, `prefix`
- **输出**：`t/nil`
- **功能**：前缀判断
- **被调用点**：路径行判定
- **调用点**：无

#### `GLTi_strEndsWith()`
- **输入**：`text`, `suffix`
- **输出**：`t/nil`
- **功能**：后缀判断
- **被调用点**：`.il/.ils` 判定、自动命名
- **调用点**：无

#### `GLTi_strIsValidName()`
- **输入**：`name`
- **输出**：`t/nil`
- **功能**：检查名称字符是否合法（字母/数字/下划线/连字符）
- **被调用点**：`GLTf_cmdNameFieldChangedCB`
- **调用点**：无

### 2.2 Path

#### `GLTi_pathIsValid()`
- **输入**：`path`
- **输出**：`t/nil`
- **功能**：校验路径格式（绝对 `/...`、相对 `./...`，排除 `../`）
- **被调用点**：所有路径类校验函数
- **调用点**：`GLTi_strStartsWith`、`GLTi_strEndsWith`

#### `GLTi_pathEnsureTrailingSlash()`
- **输入**：`dirPath`
- **输出**：`normalizedDirPath`
- **功能**：目录路径补尾 `/`
- **被调用点**：`GLTf_cacheDirFieldBlurCB`、`GLTf_cmdSavePathFieldBlurCB`
- **调用点**：无

#### `GLTi_pathIsFileLine()`
- **输入**：`line`
- **输出**：`t/nil`
- **功能**：判断一行是否是 `.il/.ils` 文件路径
- **被调用点**：`GLTf_classifyCmdMode`
- **调用点**：`GLTi_strStartsWith`、`GLTi_strEndsWith`

#### `GLTi_pathJoin()`
- **输入**：`dir`, `name`
- **输出**：`path`
- **功能**：拼接完整路径
- **被调用点**：命令模式需要完整路径时
- **调用点**：无

#### `GLTi_pathBasename()`
- **输入**：`path`
- **输出**：`basename`
- **功能**：从完整路径提取文件名
- **被调用点**：`GLTi_buildAutoName`
- **调用点**：无

#### `GLTi_pathStripExt()`
- **输入**：`path`
- **输出**：`nameWithoutExt`
- **功能**：去 `.il` / `.ils` 后缀
- **被调用点**：`GLTi_buildAutoName`
- **调用点**：无

### 2.3 Validation

#### `GLTi_valConfigField()`
- **输入**：`fieldName`, `value`, `savedValue`
- **输出**：`validatedValue`
- **功能**：配置类字段非法时回退到已保存值
- **被调用点**：`GLTf_validateConfigData`
- **调用点**：无

### 2.4 List / Assoc

#### `GLTi_listAppend()`
- **输入**：`list`, `item`
- **输出**：`newList`
- **功能**：列表追加
- **被调用点**：前后端均可
- **调用点**：无

#### `GLTi_listFilter()`
- **输入**：`list`, `predicate`
- **输出**：`filteredList`
- **功能**：列表过滤
- **被调用点**：前后端均可
- **调用点**：无

#### `GLTi_listUniqueBy()`
- **输入**：`list`, `keyFn`
- **输出**：`uniqueList`
- **功能**：按 key 去重
- **被调用点**：`GLTi_scanSkillScripts`
- **调用点**：无

#### `GLTi_assocGet()`
- **输入**：`key`, `alist`
- **输出**：`value`
- **功能**：读取 assoc 值
- **被调用点**：前后端均可
- **调用点**：无

#### `GLTi_assocSet()`
- **输入**：`key`, `value`, `alist`
- **输出**：`newAlist`
- **功能**：更新 assoc 值
- **被调用点**：前后端均可
- **调用点**：无

### 2.5 业务支持型小接口

#### `GLTi_buildAutoName()`
- **输入**：`path`
- **输出**：`name`
- **功能**：提取文件名 → 去后缀 → 非法字符 `_` → `untitled` 回退
- **被调用点**：`GLTi_addSingleFileCmd`、`GLTi_addMultiFileCmd`
- **调用点**：`GLTi_pathBasename`、`GLTi_pathStripExt`

#### `GLTi_detectCmdConflict()`
- **输入**：`existingPresets`, `name`, `path`
- **输出**：`conflictKind`
- **功能**：检测名称冲突 / 路径冲突 / 双冲突 / 无冲突
- **被调用点**：三个 Add 函数
- **调用点**：无

#### `GLTi_buildCmdPreset()`
- **输入**：`name`, `path`, `type`, `reminderEnabled`, `lastModifiedTime`
- **输出**：`preset`
- **功能**：构造统一七元 CMD preset
- **被调用点**：三个 Add 函数
- **调用点**：无

#### `GLTi_decodeSkillScriptDiskEntry()`
- **输入**：`(enabled name path)`
- **输出**：`(enabled name status path)`
- **功能**：skillScripts 三元 → 四元转换，补 `status="unloaded"`
- **被调用点**：`GLTi_loadConfig`
- **调用点**：无

#### `GLTi_encodeSkillScriptDiskEntry()`
- **输入**：`(enabled name status path)`
- **输出**：`(enabled name path)`
- **功能**：skillScripts 四元 → 三元转换，剥离 status
- **被调用点**：`GLTi_saveConfig`
- **调用点**：无
