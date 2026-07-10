# 日志插入执行计划

> 日期：2026-06-21 | 版本：V0.7Beta
> 原则：**ERROR/WARN/INFO 全前端**。后端只写前端 info（第二返回值）无法直接拿到的循环/遍历逐条明细 DEBUG。

---

## 零、设计准则

| 等级 | 含义 |
|:--:|------|
| **ERROR** | 严重故障、数据丢失风险，必须关注 |
| **WARN** | 异常路径有保底/fallback，建议排查 |
| **INFO** | 关键里程碑，运维追溯 |
| **DEBUG** | 内部状态/细节，`debug` 开关控制 |

- **ERROR**：文件系统故障 + 数据丢失风险 + 正常操作不会走到
- **WARN**：异常但有保底 / 用户操作问题 / 部分失败不影响整体
- **INFO**：按钮回调完成 / 关键流程节点 / 操作成功结果
- **DEBUG**：不满足以上 / 内部遍历 / 防御性分支

1. **后端尽量少写日志** — 只写返回值无法携带的内部遍历 DEBUG
2. **所有操作有迹可循** — 每个用户操作有 INFO，每条异常有 WARN/ERROR，杜绝静默失败
3. **日志内部不自调用** — `b_log.il` 内部错误只能 `printf` CIW
4. **DEBUG 快速路径** — `debug` 开关未开时立即返回
5. **即时反馈不归日志** — Run 输出等保留 `printf` 直写
6. **ERROR 不降级** — 文件系统故障 + 数据丢失一律 ERROR

---

## 一、现有 printf 直写（保留不变）

| 文件:行 | 函数 | 消息 | 状态 |
|------|------|------|:--:|
| `f_cmd_management.il` | `cmdRunButtonCB` | 逐文件执行成功 | ⬜ |
| `f_cmd_management.il` | `cmdRunButtonCB` | 逐文件执行失败 | ⬜ |
| `f_cmd_management.il` | `cmdRunButtonCB` | evalstring 成功 | ⬜ |
| `f_cmd_management.il` | `cmdRunButtonCB` | evalstring 失败 | ⬜ |

---

## 二、后端 DEBUG（定稿）

| 编号 | 文件 | 函数 | 条件 | 等级 | 消息 | 状态 |
|------|------|------|------|:--:|------|:--:|
| B1 | `b_script.il` | `loadScripts` | load 成功 | **DEBUG** | `"Loaded: %s"` | ✅ |
| B2 | `b_script.il` | `loadScripts` | load 失败 | **DEBUG** | `"Load failed: %s"` | ✅ |
| B3 | `b_script.il` | `loadScripts` | 跳过已加载 | **DEBUG** | `"Skipping: %s (already loaded)"` | ✅ |
| B4 | `b_script.il` | `scanSkillScripts` | getDirFiles 整目录失败 | **DEBUG** | `"getDirFiles failed for %s"` | ✅ |
| B5 | `b_cmd.il` | `executeFile` | load 成功 | **DEBUG** | `"Executed: %s"` | ✅ |
| B6 | `b_cmd.il` | `executeFile` | load 失败 | **DEBUG** | `"Execute failed: %s"` | ✅ |

---

## 三、前端 — f_bootstrap.il（定稿）

| 编号 | 函数 | 条件 | 等级 | 消息 | 状态 |
|------|------|------|:--:|------|:--:|
| F1 | `GLT_init` | loaderFilePath 取预埋值 | **DEBUG** | `"loaderFilePath defaulted from bootstrap: %s"` | ✅ |
| F2 | `GLT_init` | 配置正常加载 | **DEBUG** | `"Config loaded: %s"` | ✅ |
| F3 | `GLT_init` | 配置为空 | **INFO** | `"Config empty, using defaults"` | ✅ |
| F4 | `GLT_init` | 配置加载失败 | **WARN** | `"Config load failed: %s, using defaults"` | ✅ |
| F5 | `GLT_init` | 脚本加载完成 | **INFO** | `"Scripts loaded: %d"` | ✅ |
| F6 | `GLT_init` | 入队异步重建菜单 | **DEBUG** | `"Menu rebuild enqueued"` | ✅ |
| F7 | `GLT_init` | 初始化完成 | **INFO** | `"GL_Tools initialized"`（替换 printf） | ✅ |

---

## 四、b_persistence.il — 后端返回值映射参考

> 后端不写日志。此处记录各返回分支对应等级，供前端调用方使用。

### GLTi_loadConfig 返回

| 返回值 | 调用方日志等级 |
|--------|:--:|
| `(t "" config)` | **INFO** / **DEBUG** |
| `(t "" nil)` | **INFO** "Config empty" |
| `(nil "config syntax error" nil)` | **WARN** |
| `(nil "cannot open config file" nil)` | **WARN** |
| `(nil "config read failed" nil)` | **WARN** |
| `(nil "isFile signal" nil)` | **ERROR** |

### GLTi_saveConfig 返回

| 返回值 | 调用方日志等级 |
|--------|:--:|
| `(t "")` | **INFO** |
| `(nil "cannot create config file")` | **ERROR** |
| `(nil "config write failed")` | **ERROR** |
| `(nil "cannot create directory")` | **ERROR** |

---

## 五、前端 — f_basic_config.il（待讨论）

### configFileViewButtonCB (L17-27)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| C1 | `car && caddr=t` | **DEBUG** | `"Config file viewed: %s"` | ✅ |
| C2 | `car=nil` | **ERROR** | `"Config file check failed: %s"` | ✅ |
| C3 | `car=t && !caddr` | **WARN** | `"Config file not found: %s"` | ✅ |

### logViewButtonCB (L130-140)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| C4 | `car && caddr=t` | **DEBUG** | `"Log file viewed: %s"` | ✅ |
| C5 | `car=nil` | **ERROR** | `"Log file check failed: %s"` | ✅ |
| C6 | `car=t && !caddr` | **WARN** | `"Log file not found: %s"` | ✅ |

### 字段校验 + BlurCB

| 编号 | 函数 | 条件 | 等级 | 消息 | 状态 |
|------|------|------|:--:|------|:--:|
| C7 | `maxLogLinesFieldChangedCB` | 非法输入 | **WARN** | `"Invalid maxLogLines input rejected: %s"` | ✅ |
| C8 | `cacheDirFieldBlurCB` | 非法值回退 | **WARN** | `"Cache dir invalid, reverted to saved: %s"` | ✅ |
| C9 | `logFileFieldBlurCB` | 同上 | **WARN** | `"Log file path invalid, reverted to saved: %s"` | ✅ |
| C10 | `cmdSavePathFieldBlurCB`（在 `f_cmd_management.il`） | 同上 | **WARN** | `"CMD save path invalid, reverted to saved: %s"` | ✅ |

---

## 六、前端 — f_cmd_management.il（待讨论）

### cmdRunButtonCB (L91-118)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| R1 | file 模式完成 | **INFO** | `"CMD Run (file): %s" cadr(result)` | ✅ |
| R2 | command 成功 | **INFO** | `"CMD Run (command) => %L" caddr(result)` | ✅ |
| R3 | command 失败 | **WARN** | `"CMD Run (command) failed: %s" caddr(result)` | ✅ |

### cmdAddButtonCB (L122-167)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| A1 | content 空 | **WARN** | `"CMD add rejected: empty content"` | ✅ |
| A2 | singleFile 入口 | **DEBUG** | `"CMD add (singleFile): %s"` | ✅ |
| A3 | singleFile `car=t` | **INFO** | `"CMD add (singleFile) ok"` | ✅ |
| A4 | singleFile `car=nil` | **WARN** | `"CMD add (singleFile) failed: %s"` | ✅ |
| A5 | multiFile name 非空, 确认 | **DEBUG** | `"CMD add (multiFile): name declined, %d lines"` | ✅ |
| A6 | multiFile name 非空, 取消 | **INFO** | `"CMD add (multiFile) cancelled"` | ✅ |
| A7 | multiFile name 空, 入口 | **DEBUG** | `"CMD add (multiFile): %d lines"` | ✅ |
| A8 | command name 空 | **WARN** | `"CMD add (command) rejected: name required"` | ✅ |
| A9 | command 入口 | **DEBUG** | `"CMD add (command): %s"` | ✅ |
| A10 | command `car=t` | **INFO** | `"CMD add (command) ok"` | ✅ |
| A11 | command `car=nil` | **WARN** | `"CMD add (command) failed: %s"` | ✅ |

### cmdAddHandleSingleResult (L170-224)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| S1 | `success=t` | **INFO** | `"CMD added: %s"` | ✅ |
| S2 | popupType='yes 拒绝 | **INFO** | `"CMD add retry declined (file not found)"` | ✅ |
| S3 | popupType='overwrite 拒绝 | **INFO** | `"CMD add overwrite declined"` | ✅ |
| S4 | popupType='rename 拒绝 | **INFO** | `"CMD add rename declined"` | ✅ |
| S5 | cond 默认（未知冲突） | **WARN** | `"CMD add failed: unexpected conflict"` | ✅ |

### cmdAddHandleCommandResult (L292-338)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| H1 | `success=t` | **INFO** | `"Command CMD added: %s"` | ✅ |
| H2 | popupType='overwrite 拒绝 | **INFO** | `"Command CMD overwrite declined"` | ✅ |
| H3 | `success=nil && popupType='yes` | **ERROR** | `"Command CMD write failed: %s"` | ✅ |
| H4 | popupType='yes 拒绝重试 | **INFO** | `"Command CMD write retry declined"` | ✅ |
| H5 | cond 默认（未知冲突） | **WARN** | `"Command CMD add failed: unexpected conflict"` | ✅ |

### cmdAddMultiFileRound (L227-289)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| M1 | `success=t` | **INFO** | `"Multi-file add: %s"` | ✅ |
| M2 | fileNotFound 用户接受重试后 | **INFO** | `"Multi-file add retry: %s"` | ✅ |
| M3 | 用户拒绝 fileNotFound 重试 | **INFO** | `"Multi-file add retry declined"` | ✅ |
| M4 | 全部失败 | **WARN** | `"Multi-file add all failed: %s"` | ✅ |
| M5 | 有 name/path 冲突 | **WARN** | `"Multi-file add conflicts: %d name, %d path"` | ✅ |

### cmdRemoveButtonCB (L382-407)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| D1 | `selected` 为空 | **DEBUG** | `"Remove: no selection"` | ✅ |
| D2 | 完成 | **INFO** | `"CMD removed: %d"`（用 `length(presets)-length(newPresets)`） | ✅ |

### cmdPresetsReportFieldDoubleClickCB (L440-468)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| P1 | `when(row)` row=nil | **DEBUG** | `"CMD double-click: row not found"` | ✅ |
| P2 | preset 未找到 | **WARN** | `"CMD entry not found on double-click: %s"` | ✅ |
| P3 | `car(readResult)=nil` | **WARN** | `"Cannot read CMD file: %s"` | ✅ |
| P4 | 成功 | **INFO** | `"CMD preset loaded: %s"` | ✅ |

### cmdRefreshButtonCB (L577-597)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| T1 | 完成 | **INFO** | `"CMD refreshed: %d entries"` | ✅ |
| T2 | `car(mtimeResult)=nil` 逐条 | **DEBUG** | `"Refresh: mtime unavailable for %s"` | ✅ |

### cmdInsertToMenuButtonCB (L599-623)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| T3 | `selected` 为空 | **DEBUG** | `"Insert to menu: no selection"` | ✅ |
| T4 | 完成 | **INFO** | `"CMD inserted to menu: %d"`（用 `length(selPresets)`） | ✅ |

### cmdRemoveFromMenuButtonCB (L627-651)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| T5 | `selected` 为空 | **DEBUG** | `"Remove from menu: no selection"` | ✅ |
| T6 | 完成 | **INFO** | `"CMD removed from menu: %d"`（用 `length(selPresets)`） | ✅ |

### cmdToggleAllButtonCB (L655-667)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| T7 | 完成 | **INFO** | `"CMD menu toggled: all %s"` | ✅ |

### cmdTransferButtonCB (L671-705)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| T8 | `selected` 为空 | **DEBUG** | `"Transfer: no selection"` | ✅ |
| T9 | 完成 | **INFO** | `"CMD transfer: %d moved, %d skipped"`（用 `length(selPresets)-length(dups)`, `length(dups)`） | ✅ |

### cmdNameFieldChangedCB (L63-71)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| N1 | 非法名称 | **WARN** | `"Invalid CMD name rejected: %s"` | ✅ |

---

## 七、前端 — f_skill_management.il（待讨论）

### scanButtonCB (L165-193)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| SC1 | `car=t` | **INFO** | `"Scan: scanned %d, added %d, skipped %d"` | ✅ |
| SC2 | `car=nil` | **WARN** | `"Scan failed: %s"` | ✅ |

### applyButtonCB (L278-295)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| AP1 | `car=t` | **INFO** | `"Apply: %d scripts, %d failed"` | ✅ |
| AP2 | `car=nil` | **WARN** | `"Apply failed: %s"` | ✅ |

### reloadAllButtonCB (L299-316)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| RL1 | `car=t` | **INFO** | `"Reload All: %d scripts, %d failed"` | ✅ |
| RL2 | `car=nil` | **WARN** | `"Reload All failed: %s"` | ✅ |

### addSourceButtonCB (L30-53)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| AS1 | 路径为空 | **WARN** | `"Source dir rejected: empty"` | ✅ |
| AS2 | 路径无效 | **WARN** | `"Source dir rejected: invalid path"` | ✅ |
| AS3 | 重复 | **WARN** | `"Source dir already exists: %s"` | ✅ |
| AS4 | 成功 | **INFO** | `"Source dir added: %s"` | ✅ |

### removeSourceButtonCB (L100-119)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| RS1 | `selected` 为空 | **DEBUG** | `"Source remove: no selection"` | ✅ |
| RS2 | 完成 | **INFO** | `"Source dirs removed: %d"` | ✅ |

### addScriptButtonCB (L220-239)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| AD1 | 路径无效 | **WARN** | `"Script rejected: invalid path"` | ✅ |
| AD2 | 重复 | **WARN** | `"Script already exists: %s"` | ✅ |
| AD3 | 成功 | **INFO** | `"Script added: %s"` | ✅ |

### removeScriptButtonCB (L255-274)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| RM1 | `selected` 为空 | **DEBUG** | `"Script remove: no selection"` | ✅ |
| RM2 | 完成 | **INFO** | `"Scripts removed: %d"` | ✅ |

### sourceDirsReportFieldDoubleClickCB (L135-153)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| DC1 | row=nil | **DEBUG** | `"Source dir double-click: row not found"` | ✅ |
| DC2 | entry=nil | **WARN** | `"Source dir entry not found on double-click: %s"` | ✅ |
| DC3 | toggle 成功 | **INFO** | `"Source dir toggled: %s — %s"` | ✅ |

### skillReportFieldDoubleClickCB (L361-376)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| DC4 | row=nil | **DEBUG** | `"Script double-click: row not found"` | ✅ |
| DC5 | entry=nil | **WARN** | `"Script entry not found on double-click: %s"` | ✅ |
| DC6 | toggle 成功 | **INFO** | `"Script toggled: %s — %s"` | ✅ |

### registerLoadedPaths (L397-411) — 逐路径注册

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| RG1 | 逐条 | **DEBUG** | `"Registering path: %s"` | ✅ |

---

## 八、前端 — f_menu.il（待讨论）

### menuCmdCallback (L153-203)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| MC1 | `unless(found)` | **WARN** | `"CMD preset not found: %s"` | ✅ |
| MC2 | `car(mtimeResult)=nil` | **DEBUG** | `"mtime unavailable, using old value: %s"` | ✅ |
| MC3 | mtime 变化 | **DEBUG** | `"CMD modified, count reset: %s"` | ✅ |
| MC4 | 用户取消 | **INFO** | `"CMD re-run cancelled: %s"` | ✅ |
| MC5 | 执行成功 | **INFO** | `"CMD executed: %s"` | ✅ |
| MC6 | 执行失败 | **WARN** | `"CMD execution failed: %s"` | ✅ |

### rebuildMenu (L88-112)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| RB1 | 销毁旧菜单 | **DEBUG** | `"Destroying old menu"` | ✅ |
| RB2 | 未找到旧菜单标记 | **ERROR** | `"Old menu marker not found in banner"` | ✅ |
| RB3 | 完成 | **INFO** | `"Menu rebuilt, pos=%d"` | ✅ |

### registerBuiltinMenuItems (L118-146)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| RG1 | presets=nil | **DEBUG** | `"No CMD presets to register"` | ✅ |
| RG2 | 逐条注册 | **DEBUG** | `"Registering CMD menu item: %s"` | ✅ |
| RG3 | 注册完成 | **DEBUG** | `"Registered %d menu items"` | ✅ |

---

## 九、前端 — f_ext_interface.il（待讨论）

### GLT_addMenuItem (L14-39)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| EX1 | id 格式非法 | **WARN** | `"GLT_addMenuItem rejected: bad id %s"` | ✅ |
| EX3 | 注册成功 | **INFO** | `"Menu item added: %s"` | ✅ |

### GLT_removeMenuItem (L45-57)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| EX4 | id 格式非法 | **WARN** | `"GLT_removeMenuItem rejected: bad id %s"` | ✅ |
| EX6 | 移除成功 | **INFO** | `"Menu item removed: %s"` | ✅ |

---

## 十、前端 — f_window_lifecycle.il（待讨论）

### openConfigForm (L14-39)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| W1 | 复用+加载成功 | **DEBUG** | `"Config form reused, config reloaded from disk"` | ✅ |
| W2 | 复用+加载失败 | **WARN** | `"Config form reused, load failed, using cached"` | ✅ |
| W3 | 新建窗口 | **DEBUG** | `"Config form created"` | ✅ |
| W4 | 新建+加载成功 | **DEBUG** | `"Config form created, config loaded fresh"` | ✅ |
| W5 | 新建+加载为空 | **INFO** | `"Config form created, using defaults"` | ✅ |
| W6 | 新建+加载失败 | **WARN** | `"Config form created, load failed"` | ✅ |

### submitCB (L289-339)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| W8 | 重入阻断 | **WARN** | `"Submit blocked: already in progress"` | ✅ |
| W9 | 校验失败 | **WARN** | `"Submit aborted: validation failed"` | ✅ |
| W10 | 首次保存失败 | **ERROR** | `"Save failed: %s"` | ✅ |
| W11 | 拒绝重试 | **INFO** | `"Save retry declined"` | ✅ |
| W12 | 重试仍失败 | **ERROR** | `"Save failed on retry: %s, changes lost"` | ✅ |
| W13 | 提交成功 | **INFO** | `"Submit completed"` | ✅ |

### cancelCB / defaultsCB

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| W14 | Cancel | **DEBUG** | `"Config form cancelled"` | ✅ |
| W15 | Defaults | **DEBUG** | `"Defaults reset"` | ✅ |

### fillConfigForm (L188-215)

| 编号 | 条件 | 等级 | 消息 | 状态 |
|------|------|:--:|------|:--:|
| W7 | `logSub`=nil | **WARN** | `"logConfig key missing during form fill"` | ✅ |

---

## 进度统计

| 状态 | 数量 |
|:--|:--:|
| ✅ 已实现 | 123 |
| ⬜ printf 保留 | 4 |

### 按文件

| 文件 | 已实现 | 待定 |
|------|:--:|:--:|
| `b_script.il` | 4 | 0 |
| `b_cmd.il` | 2 | 0 |
| `f_bootstrap.il` | 7 | 0 |
| `f_basic_config.il` | 10 | 0 |
| `f_cmd_management.il` | 45 | 0 |
| `f_skill_management.il` | 24 | 0 |
| `f_menu.il` | 12 | 0 |
| `f_ext_interface.il` | 4 | 0 |
| `f_window_lifecycle.il` | 15 | 0 |
| **合计** | **117** | — |

> 后端 6 + 前端 117 = 123 已实现。4 条 printf 保留不计入。
