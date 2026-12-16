# P-004 · 核定 GLT_addMenuItem 与 GLT_removeMenuItem 运行期是否自动重建菜单

| 字段 | 值 |
|---|---|
| 级别 | P2 |
| 归属 | 主设计 |
| 当前责任人 | 主设计 |
| 状态 | 待确认 |
| 位置 | src/frontend/f_ext_interface.il（GLTf_registerNode、GLT_removeMenuItem） |
| 首报 | 2026-12-16 |
| 最近更新 | 2026-12-16 |

## 现象

`GLT_removeMenuItem` 的函数头注释明确写明“删除后自动重建菜单”，但实际代码（第 722–737 行）仅写回 `GLTv_registry` 并返回 `(t "" "")`，并未调用 `GLTf_rebuildMenu()`；同时 `GLT_addMenuItem` 在 `GLT_init` 之后于运行期动态调用时，也不会自动重建 CIW 菜单，导致注释、预期行为与实际实现不一致。

## 复现步骤

1. 在已完成 `GLT_init` 的 CIW 会话中手动调用 `GLT_addMenuItem("Demo" ?callback 'GLTf_emptyCallback)` 或 `GLT_removeMenuItem(id)`。
2. 观察 CIW `GL_Tools` 菜单栏是否即时刷新。

## 证据

- `src/frontend/f_ext_interface.il` 第 720 行注释：`删除后自动重建菜单。`
- 第 722–737 行实现未调用 `GLTf_rebuildMenu()`；`GLTf_registerNode`（第 335–408 行）亦未调用 `GLTf_rebuildMenu()`。

## 根因与修复方向

1. 由 `主设计` 评估方案 A（在 `GLT_addMenuItem`/`GLT_removeMenuItem` 运行期自动触发重建，且注意初始化批量加载脚本期间避免重复抖动）与方案 B（保持仅更新注册表、由调用方或 `GLT_init` 刷新，修正函数注释）。
2. 定案后同步 `spec设计` 更新 `4-公开API与插件扩展规范.md` §2.3 备注，并补对应 TB 用例。

## 验收清单

- [ ] `主设计` 明确行为定案并完成代码/注释同步
- [ ] `spec设计` 同步更新 `4-公开API与插件扩展规范.md` 对应条款
- [ ] `主测试` 补充/通过对应 `f_ext_interface_tb.il` 用例

---

> 本卡片是当前跟踪视图；已关闭卡由销卡侧移入 `已关闭/`（见 [README.md](../README.md)）。
> 状态变化请直接修改本卡片；卡片**可以手改**（补充现象、复现步骤、证据和验收清单）。
