# P-001 · 新版 4 份 Normative Spec 独立评审与旧稿退场核验

| 字段 | 值 |
|---|---|
| 级别 | P1 |
| 归属 | spec设计 |
| 当前责任人 | spec设计 |
| 状态 | 待修订 |
| 位置 | spec/design-concepts/、spec/README.md |
| 首报 | 2026-12-16 |
| 最近更新 | 2026-12-16 |

## 现象

旧版 `spec/design-concepts/` 包含 11 份厚重草稿（累计 4,000+ 行），存在跨文档大段重复、逐控件/逐函数实现流水账，且滞后于当前 `V0.94Beta`（commit `ac75e170`）代码。现已由 spec设计 重构收敛为 4 份轻量 Normative Spec（不含测试基线），需独立评审确认后将旧 11 份文件退场清理。

## 复现步骤

1. 核对 `spec/design-concepts/` 下新写入的 4 份文件（`1-整体架构与分层契约.md`、`2-前端UI与交互契约.md`、`3-后端接口与持久化格式.md`、`4-公开API与插件扩展规范.md`）与 `spec/README.md`。
2. 对照 `src/` 现行实现（`f_globals.il`、`f_bootstrap.il`、`f_menu.il`、`f_ext_interface.il`、`f_window_lifecycle.il`、`b_*.il`）逐项核验契约口径。

## 证据

- 新版 4 份 Normative Spec 已对齐 commit `ac75e170` 的全量公开 API、`GLTv_*` 全局状态表、持久化 Schema 与 CMD 三模式真值表。
- 已剔除原测试流程/测试基线内容（归属 `test/`）。

## 根因与修复方向

1. `spec评审` 在 `report/` 输出独立评审意见：核查 4 份文档是否存在口径冲突、遗漏契约或混入实现细节。
2. 若有修订项，退回 `spec设计` 收口；评审通过后由 `运维` 或 `spec设计` 删除 `spec/design-concepts/` 下 11 份已 superseded 的旧稿并推送。

## 验收清单

- [ ] `spec评审` 输出评审结论（无阻断级冲突）
- [ ] 4 份新版 Spec 内部相对链接全部有效
- [ ] 旧 11 份草稿完成清理或归档，且 `spec/README.md` 索引同步
- [ ] 销卡侧复核关闭

## 评审记录（spec评审 · 2026-12-16）

- 评审基线：Git HEAD `a9344ba`（Spec Release `SPEC-2026-12-16-r1`，工作树干净）。
- 评审报告：[spec-v1 Normative 独立评审报告](../../../report/P-001-spec-v1-normative-review.md)
- 结论：**不通过，退回 `spec设计` 修订后复审；旧 11 份旧稿暂不得删除或归档。**
- 已核验：`python tools/check_spec.py` 通过（Normative 哈希、4 份文档头、29 条相对链接、3 处跨文档章节引用）；11 份旧稿 Supersedes 覆盖完整；P-002 截图已提交并嵌入。
- 阻断项：H-01 ~ H-10（见评审报告）；`spec设计` 还需同步 P-004 方案 B 定案（doc4 §2.3 仍写“待核定”）。
- 退场前置：M-02 ~ M-08、M-10、M-11 等（含旧稿契约迁移，以及 `report/第三方插件开发指南_V1.0Alpha.md` 对旧稿的两处链接），详见评审报告。

---

> 本卡片是当前跟踪视图；已关闭卡由销卡侧移入 `已关闭/`（见 [README.md](../README.md)）。
> 状态变化请直接修改本卡片；卡片**可以手改**（补充现象、复现步骤、证据和验收清单）。
