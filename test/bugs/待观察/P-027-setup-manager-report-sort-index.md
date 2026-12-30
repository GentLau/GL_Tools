# P-027 · Setup Manager Manage 报表排序后行操作命中错误候选

| 字段 | 值 |
| --- | --- |
| 级别 | P1 |
| 归属 | 主设计 |
| 当前责任人 | 主设计 |
| 状态 | 待修复 |
| 位置 | `src/builtin_plugins/GLT_setup_manager.il`（Manage 报表列头与行操作） |
| 首报 | 2026-12-30 |
| 最近更新 | 2026-12-30 |

## 现象

Manage 的 daemon 报表 `1st` / `Daemon ID` 两列可排序。点击列头改变显示顺序后，选中某一行执行 `Toggle 1st`、双击、`Remove` 或 `^`/`v` 时，实际操作到另一条候选，不是界面高亮的那条。

## 复现步骤

1. 在 IC618 真实 GUI（Xvfb + openbox + xdotool 鼠标/键盘）打开 Setup Manager，配置合法的 `vbgl.il`。
2. 在 Manage 连续添加 `daemon_01` 到 `daemon_17`；第一页满 16，`daemon_17` 默认隐藏。
3. 点击 `Daemon ID` 列头排序（例如降序）。
4. 点击排序后显示为第二行的 `daemon_16`，再点 `Toggle 1st`。
5. 查看底部结果和磁盘 `GLT_registry.dat` 中的 `first_page_ids`。

## 证据

- 当前报表列头源码（约 L1450-L1455）为：

  ```lisp
  ?headers '(("1st" 40 left string t) ("Daemon ID" 380 left string t))
  ```

  每一列最后一个参数为 `t`，表示列可排序。
- 排序后点击显示为第二行的 `daemon_16`，CIW 日志为 `hiReportSelectItems(... list(1) ...)`；执行 Toggle 后底部显示 `hidden from 1st page: daemon_02`，`GLT_registry.dat` 的 `first_page_ids` 中 `daemon_02` 被移除。
- 行操作从 `hiReportGetSelectedItems` / `doubleClickCB` 取得报表行号，再按 `GLT_setupMgr_candidates` 原顺序取值；列排序只改变显示顺序，不改变该候选列表，因此两者错位。
- 该候选顺序同时是用户用 `^`/`v` 维护、并用于自动回退的顺序，不应被列头排序改变。

## 根因与修复方向

- 列头允许排序，但行回调按候选列表位置解释选中/双击索引；排序状态下索引对应显示顺序，导致操作命中错误候选。
- 建议把两列 header 的 sortable 设为 `nil`（候选顺序已有 `^`/`v` 显式维护，不需要列排序）。若保留排序，则必须把排序后的行号稳定映射回候选位置，并同时覆盖双击与所有行操作；建议采用前者并补一条“点击列头不改变行映射”的回归。
- 不涉及平台 spec 变更；内置 Setup Manager 的测试/文档同步结论待维护方补充。

## 验收清单

- [ ] 点击 `1st` / `Daemon ID` 列头不改变列表顺序（或排序后所有行操作仍指向同一候选）。
- [ ] 17 候选场景下，选中显示行 `daemon_16` 执行 Toggle/双击/Remove/Up/Down 只影响 `daemon_16`。
- [ ] 回归测试覆盖“排序后报表选择索引与候选索引一致”，测试命令与结果写入卡内。
- [ ] 相关文档/测试同步结论已注明。

## 流转记录

- 2026-12-30（总指挥 / C017）：归属插件提供方 `virtuoso-bridge-GL` 维护，等待上游给出新版 `GLT_setup_manager.il` 后直接替换并重编；本卡移入 `待观察/`，不阻塞 GL_Tools 核心发版。
