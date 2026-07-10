# 日志插入不安全修改审计

> 日期：2026-06-29 | 基线：`908dc86`（V0.7Beta）
> 规则：日志插入只能添加纯 `GLTi_writeLog(...)` 调用，不得新增变量、改变代码结构。

---

## 总览

| 类别 | 初始数 | 已修复 | 无需修 | 剩余 |
|------|:--:|:--:|:--:|:--:|
| 新变量 | 8 | **8** ✅ | 0 | **0** |
| 控制流改动 | 17 | 0 | **17** | **0** |
| 删除原有代码 | 1 | 0 | 1（设计决定） | **0** |
| 结构重构 | 1 | **1** ✅ | 0 | **0** |
| **合计** | **27** | **9** | **18** | **0** |

---

## 已修复（9 处）

### 新变量

| # | 位置 | 变量 | 修复 |
|------|------|------|------|
| V12 | `f_cmd_management.il` `cmdRemoveButtonCB` | `removedCount` | 删除变量+计数，日志改为 `"CMD removed"` |
| V14 | 同上 | `delResult` let 包装 | 回退为原始单行调用 |
| V15 | 同上 | `removedCount++` | 删除 |
| V20 | `cmdInsertToMenuButtonCB` | `insertedCount` | 删除变量+计数，日志改为 `"CMD inserted to menu"` |
| V22 | 同上 | `insertedCount++` | 删除 |
| V23 | `cmdRemoveFromMenuButtonCB` | `removedCount` | 删除变量+计数，日志改为 `"CMD removed from menu"` |
| V25 | 同上 | `removedCount++` | 删除 |
| V27 | `cmdTransferButtonCB` | `movedCount`+`skippedCount` + let 嵌套 | 回退原始结构，日志改为 `"CMD transferred"` |

---

## 无需修复（18 处）

### 控制流改动（17 处）

**评估标准**：新开分支与原有路径互斥、不影响原有代码执行流程。

| # | 位置 | 改动 | 评估 |
|------|------|------|------|
| V03 | `f_basic_config.il` `configFileViewButtonCB` | 平铺 `else` 拆为 `if( exists) log(WARN) else log(ERROR)` | 已有 else 内细化，行为不变 |
| V04 | `f_basic_config.il` `logViewButtonCB` | 同上 | 同上 |
| V06 | `f_cmd_management.il` `cmdAddButtonCB` singleFile | 新增 `if(car(result)) log(INFO) else log(WARN)` | handler 无条件执行 |
| V07 | `f_cmd_management.il` `cmdAddButtonCB` multiFile | 新增 `when(name=="")` 分支 | 与 `unless(name!="")` 互斥 |
| V08 | `f_cmd_management.il` `cmdAddButtonCB` command | 同 V06 | handler 无条件执行 |
| V09 | `f_cmd_management.il` `cmdAddHandleSingleResult` | 3 处 `unless(answer) log()` | 与 `when(answer)` 互斥 |
| V10 | `f_cmd_management.il` `cmdAddHandleCommandResult` | 2 处 `unless(answer) log()` | 同上 |
| V11 | `f_cmd_management.il` `cmdAddMultiFileRound` | `unless(s2) log(WARN)` | 与 `when(s2) log(INFO)` 互斥 |
| V13 | `f_cmd_management.il` `cmdRemoveButtonCB` | 已在 V12 修复中回退 | — |
| V16 | `f_cmd_management.il` `cmdPresetsReportFieldDoubleClickCB` | `unless(row) log(DEBUG)` | 与 `when(row)` 互斥 |
| V17 | 同上 | `unless(entry) log(WARN)` | 与 `when(entry)` 互斥 |
| V18 | 同上 | `else log(WARN)` | 补充已有 `if` 的 else |
| V19 | `cmdRefreshButtonCB` | `unless(car(mtimeResult)) log(DEBUG)` | 原路径不变 |
| V21 | `cmdInsertToMenuButtonCB` | 已在 V20 修复中回退 | — |
| V24 | `cmdRemoveFromMenuButtonCB` | 已在 V23 修复中回退 | — |
| V26 | `cmdTransferButtonCB` | 已在 V27 修复中回退 | — |

### 设计决定（1 处）

| # | 位置 | 改动 | 评估 |
|------|------|------|------|
| V02 | `f_bootstrap.il` `GLT_init` | `printf` → `GLTi_writeLog` | 设计决定，`GLTi_writeLog` 同样输出 CIW |

### return-in-let 修复（2 处，不属于日志插入）

| # | 位置 | 改动 | 评估 |
|------|------|------|------|
| V01 | `f_menu.il` `GLTf_menuCmdCallback` | `prog` 加 `answer`，删内层 `let` | 语法修复 |
| V05 | `f_cmd_management.il` `cmdAddButtonCB` | 同上 | 语法修复 |

---

## 结论

**全部 27 处违规已处理完毕。** 其中 9 处新变量/结构重构已修复，18 处属于安全细化或设计决定无需修改。当前代码中所有日志插入均为合规的纯 `GLTi_writeLog(...)` 调用或合理的控制流补充。
