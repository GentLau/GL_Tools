# P-003 · 修复 src/plugins/GLT_lib_swap.il 尾部重复注册代码块

| 字段 | 值 |
|---|---|
| 级别 | P2 |
| 归属 | 主设计 |
| 当前责任人 | 主设计 |
| 状态 | 待修复 |
| 位置 | src/plugins/GLT_lib_swap.il（第 39–71 行） |
| 首报 | 2026-12-16 |
| 最近更新 | 2026-12-16 |

## 现象

静态代码审计发现 `src/plugins/GLT_lib_swap.il` 文件末尾存在两段完全相同的 `GLT_litePlugin("Lib Swap A->B" ...)` 注册代码，加载该插件时会重复注册两次并在 CIW 打印两次 `Loaded: GLT_lib_swap.il`。

## 复现步骤

1. 查看 `src/plugins/GLT_lib_swap.il` 第 39–55 行与第 57–71 行。
2. 在 Virtuoso CIW 执行 `loadi("src/plugins/GLT_lib_swap.il")`，观察重复输出与二次注册日志。

## 证据

commit `ac75e170` 中 `src/plugins/GLT_lib_swap.il` 第 39–71 行包含两个一模一样的 `let((ret) ret = GLT_litePlugin(...))` 块。

## 根因与修复方向

由 `主设计` 删除尾部重复的注册代码块，保留单次注册，并在实机/回归测试中验证加载与菜单挂载正常。本项属实现缺陷修复，不涉及规范变更。

## 验收清单

- [ ] 删除 `GLT_lib_swap.il` 重复注册代码块
- [ ] 实测单次 `loadi` 仅注册一次、菜单项 `Tools > Lib Swap A->B` 正常工作
- [ ] 不涉及规范变更（已确认）

---

> 本卡片是当前跟踪视图；已关闭卡由销卡侧移入 `已关闭/`（见 [README.md](../README.md)）。
> 状态变化请直接修改本卡片；卡片**可以手改**（补充现象、复现步骤、证据和验收清单）。
