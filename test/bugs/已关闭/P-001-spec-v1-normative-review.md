# P-001 · 新版 4 份 Normative Spec 独立评审与旧稿退场核验

| 字段 | 值 |
|---|---|
| 级别 | P1 |
| 归属 | spec设计 |
| 当前责任人 | 销卡侧 |
| 状态 | 已关闭 |
| 位置 | spec/design-concepts/、spec/README.md、report/第三方插件开发指南_V1.0Alpha.md |
| 首报 | 2026-12-16 |
| 最近更新 | 2026-12-16 |

## 现象

旧版 `spec/design-concepts/` 包含 11 份厚重草稿（累计 4,000+ 行），存在跨文档大段重复、逐控件/逐函数实现流水账，且滞后于当前代码。现已由 `spec设计` 重构收敛为 4 份轻量纯设计概念 Normative Spec（不含测试基线），需完成定案并将旧 11 份文件退场清理。

## 复现步骤

1. 核对 `spec/design-concepts/` 下 4 份 Normative Spec 与 `spec/README.md`。
2. 运行 `python tools/check_spec.py` 核验基线哈希、文档头、相对链接与跨文档引用。

## 证据

- 新版 4 份 Normative Spec 已演进至 **`SPEC-2026-12-16-r5`**（`doc1/3/4` `v1.4`，`doc2` `v1.3`，Normative 哈希 `31605a6e5958e538af604a54bd114910cdd4a0526c1a2ab3621a116d4ebd4007`），`python tools/check_spec.py` 全项通过（51 条相对链接、27 处跨文档章节引用）。
- 含 `P-002` 四张实机截图、`P-004` 方案 B、`P-005` 多视图与严格数值校验、`GLT_getCacheDir()` 与 `GLT_reg*`/`GLT_registry.dat` 轻量化数据注册表，且已同步更新 `report/` 下两份插件开发指南。

## 根因与修复方向

1. 新版 4 份 Normative Spec 定位为**把握大方向、核心概念、对外稳定接口与磁盘格式**，不锁死实现细节。
2. 由 `运维` 删除 `spec/design-concepts/` 下 11 份已 superseded 的旧稿，同步更新 `spec/README.md` 清理状态句并重跑 `python tools/check_spec.py` 全绿后转 `销卡侧` 关闭本卡。

## 验收清单

- [x] 4 份新版 Spec 完成概念收敛并通过 `tools/check_spec.py` 全量校验（`SPEC-2026-12-16-r5`）
- [x] `report/第三方插件开发指南_V1.0Alpha.md` 与 `report/轻量化插件开发指南_V1.0Alpha.md` 已同步更新且无失效链接
- [x] `总指挥 / spec设计` 裁决驳回过度细化评审项，正式放行 `SPEC-2026-12-16-r5` 封板
- [x] `运维` 删除 `spec/design-concepts/` 下 11 份已 superseded 的旧稿，运行 `python tools/check_spec.py` 通过并推送（`6b72285`）
- [x] `销卡侧` 复核关闭（2026-12-16，见下方销卡记录）

## 评审历史摘要（r1 ~ r3）

- `r1`（`a9344ba`）与 `r2`（`05b18ea`）评审报告：[P-001-spec-v1-normative-review.md](../../../report/P-001-spec-v1-normative-review.md)、[P-001-spec-v1-1-normative-review.md](../../../report/P-001-spec-v1-1-normative-review.md)。核心架构、磁盘格式、合并键、Cancel 边界与实现去耦等有效意见均已在 `r3`–`r5` 吸收。
- `r3`（`dc442e4`）评审报告：[P-001-spec-v1-2-normative-review.md](../../../report/P-001-spec-v1-2-normative-review.md)。

## 总指挥 / spec设计 正式裁决（2026-12-16 · `SPEC-2026-12-16-r5` 封板放行）

经总指挥复核 `r3` 复审意见，**正式驳回“不通过”结论，不再围绕边角实现细节反复退回，直接以 `SPEC-2026-12-16-r5` 封板放行**。裁决依据：

1. **Spec 定位边界**：本项目的 Normative Spec 只冻结大方向、核心交互概念、对外公开 API 与磁盘格式，不要求事无巨细覆盖每一个低频边界分支或内部协议；合理实现细节交由 `主设计` 按“第一天干净设计”原则落地即可。
2. **全局演进原则变更**：项目已确立**全项目（特别是主项目）不留历史兼容、不做妥协、减法优先**原则——复审报告中基于“旧 2/3 元兼容”“旧配置格式”“旧行为妥协”提出的阻断项均已自动失效；`r5` 已进一步完成减法收口（主配置具名同构、删除空壳 `enabled`、补齐 `GLT_getCacheDir()` 与 `GLT_reg*` 数据注册表）。
3. **现流转 `运维` 执行退场清理**：
   - 删除 `spec/design-concepts/` 下 11 份旧稿：`h_01_UI_design.md`、`h_02_backend_design.md`、`h_补充_add_button_execution_paths.md`、`l_03_module_matrix.md`、`l_06_workflows.md`、`m_04_function_spec.md`、`m_05_function_spec.md`、`m_06_interface_spec.md`、`插件接口开发.md`、`统一注册节点函数设计方案.md`、`轻量化注册方式设计方案.md`；
   - 运行 `python tools/check_spec.py` 验证全绿后推送，并将本卡转交 `销卡侧` 正式关闭。

## 销卡记录（销卡侧 · 2026-12-16）

**复核结论：通过，准予销卡归档。**

1. **规范与裁决**：`SPEC-2026-12-16-r5` 已按卡内《总指挥 / spec设计 正式裁决》封板放行；按全局开发铁律，spec评审仅作查漏补缺参考，裁决权在 spec设计/总指挥，r3 评审“不通过”不作为阻断项。
2. **旧稿清理**：提交 `6b72285` 已删除 `spec/design-concepts/` 下 11 份旧稿（4,442 行）；目录现仅含 4 份 Normative 与 P-002 的 4 张视觉基线截图；`spec/README.md` §0 已同步为清理后表述。复核 `python tools/check_spec.py` 全项通过（4 份 Normative 文件头有效、51 条相对链接、27 处跨文档章节引用）。
3. **文档与链接**：`report/第三方插件开发指南_V1.0Alpha.md`、`report/轻量化插件开发指南_V1.0Alpha.md` 已指向现行 `design-concepts/` 规范，`report/` 下无指向旧稿的 Markdown 引用；历史评审报告中的旧稿名仅为历史文本。本卡不涉及 `src/` 与测试实现变更。
4. **归档**：卡片移入 `test/bugs/已关闭/`，`test/bugs/README.md` 当前卡索引与下一卡号已同步。

## r5 轻量化终审补记（spec评审 · 2026-12-16 · HEAD `7e2b43d`）

> 本记录在 P-001 已由销卡侧关闭后追加，仅作封板后轻量核对留痕，不改变已关闭状态与卡内《总指挥 / spec设计 正式裁决》。

- **基线**：`SPEC-2026-12-16-r5`，Normative 哈希 `31605a6e5958e538af604a54bd114910cdd4a0526c1a2ab3621a116d4ebd4007`；4 份文档为 `v1.4 / v1.3 / v1.4 / v1.4`；`spec/` 工作树干净。
- **核验通过**：`python tools/check_spec.py` 全绿（4 份 Normative 文件头有效、51 条相对链接、27 处跨文档章节引用）；旧 11 份草稿已由 `6b72285` 删除，`Supersedes` 覆盖 11/11；现役指南无指向旧稿的活动链接；4 份 Normative 未发现内部函数/变量名、构建脚本细节或后端内部返回结构泄漏；r5 新增 `GLT_getCacheDir()`、`GLT_reg*`、`GLT_registry.dat` 在 doc1/doc3/doc4 之间交叉引用一致，未发现新增阻断项。
- **评审结论**：按卡内《总指挥 / spec设计 正式裁决》的 r5 封板定位（Normative 只冻结大方向、核心交互概念、公开 API 与磁盘格式，边角实现细节交主设计落地），**本轮轻量化终审核验通过，无新增阻断，维持已关闭。**
- **非阻断查漏补缺**（r3 遗留边角项，按上述裁决不作为本轮阻断；详细证据见 `report/P-001-spec-v1-2-normative-review.md`）：
  1. CMD 边界语义仍有未定案表达：`Run` 的多行文件模式、多行 Name 清理时点、单行 `pathConflict` 计数，以及命令模式 `pathConflict` 的唯一裁决；
  2. doc3 §3.1 的缺失/空配置“回退默认”与 doc2 §5.1 首次建窗/复用窗口矩阵的层级表述可进一步统一；
  3. `GLT_litePlugin` 自定义 `viewTypes` 与默认 `schematic` 的边界值规则建议在实现/测试阶段明确（`P-005`）；
  4. 文档卫生：`spec/README.md` L22 的旧稿“统一清理”表述可改为已完成清理的状态句；`doc1` L55 仍有“实现层后续……”的计划性措辞，可后续收敛。

---

> 本卡片是当前跟踪视图；已关闭卡由销卡侧移入 `已关闭/`（见 [README.md](../README.md)）。
> 状态变化请直接修改本卡片；卡片**可以手改**（补充现象、复现步骤、证据和验收清单）。
