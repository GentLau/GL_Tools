# 已实现日志细节恢复评估

> 仅评估已实现（✅）中因"无新变量"丢失细节的条目。

---

| 编号 | 当前位置 | 简化后 | 可恢复 | 已有变量 |
|------|------|------|:--:|------|
| D1 | `cmdRemoveButtonCB` | `"CMD removed"` | ✅ | `length(presets) - length(newPresets)` |
| T3 | `cmdInsertToMenuButtonCB` | `"CMD inserted to menu"` | ✅ | `length(selPresets)` |
| T4 | `cmdRemoveFromMenuButtonCB` | `"CMD removed from menu"` | ✅ | `length(selPresets)` |
| T6 | `cmdTransferButtonCB` | `"CMD transferred"` | ✅ | `length(selPresets)-length(dups)` / `length(dups)` |

4 处全部可恢复，0 处需新变量。其他已实现条目均使用已有变量或纯字符串，无需改。
