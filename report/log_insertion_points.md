# 日志插入点分析报告

> 仅记录，不修改。基于 V0.53Beta 源码。

---

## 一、现有 printf 直写（需替换，7 处）

| # | 文件 | 行 | 当前代码 | 替换等级 | 建议消息 |
|---|------|:--:|------|:--:|------|
| 1 | `f_bootstrap.il` | 55 | `printf("GL_Tools initialized.\n")` | INFO | `"GL_Tools initialized successfully"` |
| 2 | `f_cmd_management.il` | 100 | `printf("Load file success: %s\n" ...)` | INFO | `"CMD file loaded: %s" car(r)` |
| 3 | `f_cmd_management.il` | 102 | `printf("Load file error: %s\n  %s\n" ...)` | ERROR | `"CMD file load failed: %s — %s" car(r) caddr(r)` |
| 4 | `f_cmd_management.il` | 110 | `printf("GL_Tools Run =>\n%L\n" ...)` | INFO | `"CMD expression executed, result: %L" caddr(result)` |
| 5 | `f_cmd_management.il` | 112 | `printf("GL_Tools Run Error:\n%s\n" ...)` | ERROR | `"CMD expression execution error: %s" caddr(result)` |
| 6 | `f_ext_interface.il` | 17 | `printf("GLT_addMenuItem: id must...")` | ERROR | `"GLT_addMenuItem rejected: invalid prefix, got %s" id` |
| 7 | `f_ext_interface.il` | 46 | `printf("GLT_removeMenuItem: id must...")` | ERROR | `"GLT_removeMenuItem rejected: invalid prefix, got %s" id` |

---

## 二、新增日志插入点（104 处）

### f_bootstrap.il — 启动序列

| # | 函数 | 等级 | 说明 |
|---|------|:--:|------|
| 8 | `GLT_init` — 配置加载成功 | DEBUG | 配置文件路径确认 |
| 9 | `GLT_init` — 配置文件存在但为空 | WARN | 回退到默认值 |
| 10 | `GLT_init` — 配置加载失败 | ERROR | 语法错误或 IO 错误 |
| 11 | `GLT_init` — 脚本加载完成 | INFO | 报告加载失败数 |
| 12 | `GLT_init` — 注册表已初始化 | DEBUG | 路径条数 |
| 13 | `GLT_init` — 注册内置菜单项 | DEBUG | 追踪初始化步骤 |

### b_persistence.il — 配置加载/保存

| # | 函数 | 等级 | 说明 |
|---|------|:--:|------|
| 14 | `GLTi_loadConfig` — 配置文件不存在 | INFO | 首次运行预期 |
| 15 | `GLTi_loadConfig` — 语法检查失败 | ERROR | 括号不匹配 |
| 16 | `GLTi_loadConfig` — 无法打开文件 | ERROR | 权限或锁 |
| 17 | `GLTi_loadConfig` — 解析错误 | ERROR | 中间解析失败 |
| 18 | `GLTi_loadConfig` — 加载成功 | INFO | 报告条目数 |
| 19 | `GLTi_loadConfig_precheckSyntax` — 无法打开 | ERROR | 权限问题 |
| 20 | `GLTi_loadConfig_precheckSyntax` — 括号不匹配 | ERROR | 具体位置 |
| 21 | `GLTi_saveConfig` — 无法创建目录 | ERROR | 目录创建失败 |
| 22 | `GLTi_saveConfig` — 无法创建文件 | ERROR | 写权限问题 |
| 23 | `GLTi_saveConfig` — 保存成功 | INFO | 持久化确认 |

### b_script.il — 脚本扫描/加载

| # | 函数 | 等级 | 说明 |
|---|------|:--:|------|
| 24 | `GLTi_scanSkillScripts` — getDirFiles 失败 | ERROR | 目录不可读 |
| 25 | `GLTi_scanSkillScripts` — 跳过非普通文件 | WARN | 符号链接等 |
| 26 | `GLTi_scanSkillScripts` — 扫描完成 | INFO | 统计扫描数/新增数 |
| 27 | `GLTi_loadScripts` — 逐个加载 | DEBUG | 每个文件路径 |
| 28 | `GLTi_loadScripts` — 加载失败 | ERROR | 具体文件错误 |
| 29 | `GLTi_loadScripts` — 加载完成 | INFO | 成功/失败统计 |

### f_menu.il — 菜单重建

| # | 函数 | 等级 | 说明 |
|---|------|:--:|------|
| 30 | `GLTf_rebuildMenu` — 销毁旧菜单 | DEBUG | 追踪生命周期 |
| 31 | `GLTf_rebuildMenu` — 菜单插入完成 | INFO | 插入位置确认 |
| 32 | `GLTf_registerBuiltinMenuItems` — 注册完成 | DEBUG | 条目统计 |
| 33 | `GLTf_menuCmdCallback` — preset 不存在 | ERROR | 运行时异常 |
| 34 | `GLTf_menuCmdCallback` — 无法获取修改时间 | WARN | 文件缺失 |
| 35 | `GLTf_menuCmdCallback` — 计数归零 | INFO | 文件被修改 |
| 36 | `GLTf_menuCmdCallback` — 用户取消重跑 | INFO | 操作记录 |
| 37 | `GLTf_menuCmdCallback` — 执行失败 | ERROR | 文件无法加载 |

### f_window_lifecycle.il — 窗口生命周期

| # | 函数 | 等级 | 说明 |
|---|------|:--:|------|
| 38 | `GLTf_openConfigForm` — 进入 | DEBUG | 新建/复用判断 |
| 39 | `GLTf_openConfigForm` — 复用窗口 | INFO | 配置从磁盘重载 |
| 40 | `GLTf_openConfigForm` — 新建窗口 | INFO | 首次创建 |
| 41 | `GLTf_openConfigForm` — 配置加载失败 | WARN | 使用默认值 |
| 42 | `GLTf_submitCB` — 进入 | DEBUG | 防重入锁 |
| 43 | `GLTf_submitCB` — 校验失败 | ERROR | 拒绝保存 |
| 44 | `GLTf_submitCB` — 脚本加载有失败 | WARN | 失败数统计 |
| 45 | `GLTf_submitCB` — 保存失败（首次） | ERROR | 错误原因 |
| 46 | `GLTf_submitCB` — 保存失败（重试） | ERROR | 放弃修改 |
| 47 | `GLTf_submitCB` — 提交完成 | INFO | 保存+菜单重建 |
| 48 | `GLTf_cancelCB` — 取消 | DEBUG | 窗口释放 |
| 49 | `GLTf_defaultsCB` — 触发 | INFO | 全部字段重置 |

### f_cmd_management.il — CMD 管理（14 处，不含 4 处printf替换）

| # | 函数 | 等级 | 说明 |
|---|------|:--:|------|
| 50 | `GLTf_cmdAddButtonCB` — 内容为空 | WARN | 拒绝添加 |
| 51 | `GLTf_cmdAddButtonCB` — 命令模式缺名称 | WARN | 拒绝添加 |
| 52 | `GLTf_cmdAddHandleSingleResult` — 添加成功 | INFO | 记录结果 |
| 53 | `GLTf_cmdAddMultiFileRound` — 批量导入结果 | INFO | 部分/全部成功 |
| 54 | `GLTf_cmdAddHandleCommandResult` — 命令添加成功 | INFO | 记录结果 |
| 55 | `GLTf_cmdRemoveButtonCB` — 删除 CMD | INFO | 文件删除记录 |
| 56 | `GLTf_cmdPresetsReportFieldDoubleClickCB` — 无法读取 | WARN | 文件读取失败 |
| 57 | `GLTf_cmdRefreshButtonCB` — 修改时间获取失败 | WARN | 保留旧时间戳 |
| 58 | `GLTf_cmdRefreshButtonCB` — 时间变化 | DEBUG | 计数归零追踪 |
| 59 | `GLTf_cmdInsertToMenuButtonCB` — 插入完成 | INFO | 条目数 |
| 60 | `GLTf_cmdRemoveFromMenuButtonCB` — 移除完成 | INFO | 条目数 |
| 61 | `GLTf_cmdToggleAllButtonCB` — 全部切换 | INFO | 状态记录 |
| 62 | `GLTf_cmdTransferButtonCB` — 转移完成 | INFO | 移动数/重复数 |
| 63 | `GLTf_cmdTransferButtonCB` — 重复项跳过 | WARN | 已存在 |

### f_skill_management.il — 技能管理

| # | 函数 | 等级 | 说明 |
|---|------|:--:|------|
| 64 | `GLTf_addSourceButtonCB` — 重复 | WARN | 目录已存在 |
| 65 | `GLTf_addSourceButtonCB` — 成功 | INFO | 目录已注册 |
| 66 | `GLTf_addSourceButtonCB` — 空路径 | WARN | 拒绝添加 |
| 67 | `GLTf_removeSourceButtonCB` — 完成 | INFO | 删除数量 |
| 68 | `GLTf_sourceDirsReportFieldDoubleClickCB` — 切换 | DEBUG | 启用/禁用追踪 |
| 69 | `GLTf_scanButtonCB` — 扫描完成 | INFO | 扫描统计 |
| 70 | `GLTf_addScriptButtonCB` — 重复 | WARN | 脚本已存在 |
| 71 | `GLTf_addScriptButtonCB` — 成功 | INFO | 新脚本注册 |
| 72 | `GLTf_removeScriptButtonCB` — 完成 | INFO | 删除数量 |
| 73 | `GLTf_skillApplyButtonCB` — 应用完成 | INFO | 成功/失败统计 |
| 74 | `GLTf_skillApplyButtonCB` — 有失败 | WARN | 非零失败 |
| 75 | `GLTf_reloadAllButtonCB` — 重载完成 | INFO | 成功/失败统计 |
| 76 | `GLTf_reloadAllButtonCB` — 有失败 | WARN | 非零失败 |
| 77 | `GLTf_skillReportFieldDoubleClickCB` — 切换 | DEBUG | 启用/禁用追踪 |
| 78 | `GLTf_registerLoadedPaths` — 逐个注册 | DEBUG | 每个路径 |

### f_ext_interface.il — 公共 API（3 处，不含 2 处printf替换）

| # | 函数 | 等级 | 说明 |
|---|------|:--:|------|
| 79 | `GLT_addMenuItem` — 覆盖已存在 | DEBUG | 替换追踪 |
| 80 | `GLT_addMenuItem` — 注册成功 | INFO | 记录 id/label/type |
| 81 | `GLT_removeMenuItem` — 移除成功 | INFO | 记录 id |

### b_cmd.il — 后端命令操作

| # | 函数 | 等级 | 说明 |
|---|------|:--:|------|
| 82 | `GLTi_addSingleFileCmd` — 文件不存在 | ERROR | 校验失败 |
| 83 | `GLTi_addSingleFileCmd` — 双冲突 | ERROR | 名称+路径均冲突 |
| 84 | `GLTi_addSingleFileCmd` — 待用户决策 | WARN | 等待覆写/重命名 |
| 85 | `GLTi_addSingleFileCmd` — 添加成功 | INFO | 新 CMD 已创建 |
| 86 | `GLTi_addSingleFileCmd` — 覆写成功 | INFO | 已有 CMD 被覆写 |
| 87 | `GLTi_addSingleFileCmd` — 重命名成功 | INFO | 已重命名 |
| 88 | `GLTi_addSingleFileCmd` — 修改时间获取失败 | WARN | 使用空时间戳 |
| 89 | `GLTi_addMultiFileCmd` — 文件缺失跳过 | WARN | 跳过 |
| 90 | `GLTi_addMultiFileCmd` — 冲突分类 | WARN | 冲突类型记录 |
| 91 | `GLTi_addMultiFileCmd` — 批量成功 | INFO | 各类统计 |
| 92 | `GLTi_addMultiFileCmd` — 全失败 | ERROR | 全部失败 |
| 93 | `GLTi_addCommandCmd` — 名称冲突等待 | WARN | 等待决策 |
| 94 | `GLTi_addCommandCmd` — 写文件失败 | ERROR | 物理写入失败 |
| 95 | `GLTi_addCommandCmd` — 命令添加成功 | INFO | 新命令 |
| 96 | `GLTi_addCommandCmd` — 命令覆写成功 | INFO | 已有命令被覆写 |
| 97 | `GLTi_executeFile` — 加载失败 | ERROR | 错误详情 |
| 98 | `GLTi_executeExpr` — 执行成功 | INFO | 表达式结果 |
| 99 | `GLTi_executeExpr` — 执行失败 | ERROR | 错误详情 |

### b_file_io.il — 文件系统操作

| # | 函数 | 等级 | 说明 |
|---|------|:--:|------|
| 100 | `GLTi_fileExists` — isFile 信号 | WARN | 文件存在但可能损坏 |
| 101 | `GLTi_getFileModifiedTime` — 信号 | WARN | 文件系统异常 |
| 102 | `GLTi_readFileContent` — 读取失败 | WARN | 部分失败 |
| 103 | `GLTi_readFileContent` — 无法打开 | ERROR | 权限或不存在 |
| 104 | `GLTi_writeCmdFile` — 目录创建失败 | ERROR | 无法创建父目录 |
| 105 | `GLTi_writeCmdFile` — 写入失败 | ERROR | fprintf 失败 |
| 106 | `GLTi_writeCmdFile` — 无法创建文件 | ERROR | 权限问题 |
| 107 | `GLTi_deleteCmdFile` — 删除失败 | WARN | 权限问题 |

### u_validation.il — 配置校验

| # | 函数 | 等级 | 说明 |
|---|------|:--:|------|
| 108 | `GLTi_valConfigField` — 空值 | DEBUG | 保留旧值追踪 |
| 109 | `GLTi_valConfigField` — 格式非法 | WARN | 路径格式被拒绝 |
| 110 | `GLTi_valConfigField` — 数字非法 | WARN | 非法数字被拒绝 |

### b_log.il — 日志自身

| # | 函数 | 等级 | 说明 |
|---|------|:--:|------|
| 111 | `GLTi_writeLog` — logConfig 缺失 | ERROR | 自身配置丢失 |
| 112 | `GLTi_writeLog` — 追加失败 | WARN | 降级到仅 CIW |
| 113 | `GLTi_writeLog` — 轮转触发 | DEBUG | 轮转记录 |
| 114 | `GLTi_writeLog` — 惰性计数完成 | DEBUG | 初始化行数 |

---

## 三、汇总

| 分类 | 数量 |
|------|:--:|
| 现有 printf 需替换 | 7 |
| 新增 ERROR | 32 |
| 新增 WARN | 25 |
| 新增 INFO | 33 |
| 新增 DEBUG | 17 |
| **总计** | **114** |

| 文件 | 插入点 |
|------|:--:|
| `f_cmd_management.il` | 20（含 4 处替换） |
| `b_cmd.il` | 18 |
| `f_skill_management.il` | 15 |
| `f_window_lifecycle.il` | 13 |
| `b_persistence.il` | 10 |
| `f_menu.il` | 8 |
| `b_file_io.il` | 8 |
| `f_bootstrap.il` | 7（含 1 处替换） |
| `b_script.il` | 6 |
| `f_ext_interface.il` | 5（含 2 处替换） |
| `b_log.il` | 4 |
| `u_validation.il` | 3 |

## 四、实施建议

1. **第一优先**：替换 7 处 `printf` 为 `GLTi_writeLog`（基线清理）
2. **第二优先**：所有 ERROR + WARN（57 处），影响诊断和运维多
3. **第三优先**：所有 INFO（33 处），提供操作叙事
4. **第四优先**：所有 DEBUG（17 处），调试详情在 debug 模式按需可见
