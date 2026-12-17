# P-009 · 调研 Virtuoso HI 表单生命周期、控件回调与 IC618/IC231 实机行为

| 字段 | 值 |
|---|---|
| 级别 | P2 |
| 归属 | 技术支持 |
| 当前责任人 | 销卡侧 |
| 状态 | 已关闭 |
| 位置 | spec/research/Virtuoso_HI_GUI行为与回调指南.md |
| 首报 | 2026-12-16 |
| 最近更新 | 2026-12-17 |

## 现象

`spec/research/` 现有 3 份调研文档仅覆盖“选什么控件（文件选择、LCV 联动、菜单挂载）”，缺少一份系统化的 **Virtuoso HI 回调机制与表单生命周期实机行为手册**。在 `P-006` 实机探测中已暴露出隐蔽大坑（例如符号形式 `?modifyCallback` + `?callback` 同时绑定时，敲字即触发 `callback`，回写字段直接引发 792 对事件死循环；字符串 `?modifyCallback` 在 IC618 报内部错误）。为支撑 `P-008` 主项目减法重构及后续所有 GUI 开发，需一次性把 HI 底层实机行为摸透并沉淀为常驻参考手册。

## 复现步骤

1. 结合 `ref/skuiref/` 手册与 `wsl-gent` 实机环境（`IC618` 与 `IC231`，含 `-nographE` 及 `Xvfb + openbox + xdotool` 交互探针），对下文 5 大主题逐项实测取证。
2. 临时探针放 `/tmp/p009_probe/`，不污染仓库与共享测试环境。

## 证据

- `spec/research/` 当前仅含 `互动输入方式调研报告.md`、`GLT_buildPlugin_调研报告.md`、`GLT_挂载LayoutXL_SchematicXL_调研报告.md`。
- `report/P-006_调研报告_src代码瘦身与重构可行性.md` §2.3 探针 GUI1–GUI4 与 GUI-IC231 已证实 HI 回调存在显著反直觉行为，亟需系统梳理成册。

## 根因与修复方向（总指挥调研指令）

请 `技术支持` 产出 **`spec/research/Virtuoso_HI_GUI行为与回调指南.md`**（面向 `主设计` 与插件开发者的常驻红宝书，结论优先、表格清晰、只写实测确凿事实，不堆砌冗长日志），必须覆盖以下 5 块内容：

1. **控件回调格式与触发时机矩阵**：
   - 覆盖 `hiCreateStringField`、`hiCreateFileSelectorField`、`hiCreateIntField`、`hiCreateFloatField`、`hiCreateBooleanButton`、`hiCreateButton`、`hiCreateReportField`、`hiCreateTabField`、`ddHiCreate*ComboField`；
   - 对比 **符号回调（`'fn`）vs 函数对象 vs 字符串回调（`"fn()"`）** 的精确参数签名、触发时机（输入时 vs 失焦时 vs 编程改值时）及已知雷区（如 `modifyCallback` 与 `callback` 混用禁忌）。
2. **`hiCreateAppForm` 生命周期与按钮行为**：
   - 实测 `OK` / `Apply` / `Cancel` / 窗口右上角 `X` / `Defaults` 分别触发的回调链与返回语义；
   - 实测 `?dontBlock t` 下的单实例复用、`hiIsForm` / `hiIsFormDisplayed` / `hiDisplayForm` / `hiFormCancel` / `hiDeleteForm` 的安全调用顺序与防重入建议。
3. **动态字段操作与通用属性访问边界（直接服务 `P-008` 剥离机械包装）**：
   - 实测 `ReportField`（`choices`/`value` 索引格式、单选/多选/双击回调入参）、`TabField` 切页与子页字段访问、`?enabled`/`?invisible` 动态切换；
   - 给出用通用属性路径访问 helper 替代 `f_widget_wrappers.il` 机械包装函数的推荐写法与边界注意事项。
4. **弹窗与非阻塞对话框安全边界**：
   - `hiDisplayAppDBox`（信息/确认/警告/重试）按钮布局与精确返回值；
   - 在表单回调（`modifyCallback` / `buttonCB` / `doneCB`）内部弹窗是否会引发重入、焦点丢失或阻塞异常，给出安全写法。
5. **IC618 vs IC231 实机差异对照表**：
   - 汇总上述 1–4 项在 IC618 与 IC231 上完全一致的稳定行为，以及存在版本差异的避坑项。

## 验收清单

- [x] 提交 `spec/research/Virtuoso_HI_GUI行为与回调指南.md`，覆盖上述 5 大模块且均有手册或 IC618/IC231 实机探针依据
- [x] 在 `spec/README.md` 的“调研文档（`research/`）”表中补充该文档索引（不影响 Normative 哈希，`python tools/check_spec.py` 需保持全绿）
- [x] 结论可直接指导 `主设计` 实施 `P-008` 与后续 GUI 开发，完成后流转 `spec设计` 复核并交 `销卡侧` 关闭
- [x] `销卡侧` 完成销卡门禁复核并归档（2026-12-17）

## 交付记录（2026-12-16，技术支持）

- 已交付：[Virtuoso_HI_GUI行为与回调指南.md](../../../spec/research/Virtuoso_HI_GUI行为与回调指南.md)（401 行，Research 性质，非 Normative）。
- 已更新：[spec/README.md](../../../spec/README.md) 的“调研文档（`research/`）”索引表；`python tools/check_spec.py` 全绿（Normative 哈希仍为 `31605a6e5958e538af604a54bd114910cdd4a0526c1a2ab3621a116d4ebd4007`）。
- 证据范围：`ref/skuiref/` 手册 + IC618（`IC6.1.8-64b.500.34`）与 IC231（`IC23.1-64b.ISR13.25`）实机探针（`-nographE` 与 Xvfb + openbox + xdotool）；临时探针位于 `/tmp/p009_probe/`，未修改仓库源码/测试；IC617 未安装、未验证。
- 指南覆盖：控件回调格式与触发时机矩阵、AppForm 按钮/生命周期、ReportField/TabField/通用路径 helper、hiDisplayAppDBox 返回与回调内弹窗、IC618/IC231 对照；未在 IC231 复测项及手册/实现差异已在指南 §6.2/§6.3 明列。
- 关键实测提醒：type-in 的 `?modifyCallback` 与 `?callback` 混用会在键入时提前触发 callback（P-006 实测写回字段可形成级联）；程序化 `form->field->value` 赋值也会触发回调，必须用实例化 form 句柄并考虑重入；表单 `hiDeleteForm`/`hiFormCancel`/`hiFormDone` 的调用时序需按指南 §3 处理。
- 权限口径：本卡由总指挥调研指令明确要求技术支持产出 `spec/research/` 文档并补 `spec/README.md` 索引；本次按本卡专项指令执行，不改变 `report/GL_Tools开发团队Agent人员名单.md` 中技术支持对 `spec/` 的常态只读边界。
- 交接：移交 `spec设计` 做规范边界复核；复核通过后由 `主设计` 按指南实施/验收，并由 `销卡侧` 关闭本卡。技术支持继续可对指南中未复测项做补充探针。

## 销卡记录（销卡侧 · 2026-12-17）

**复核结论：通过，准予销卡归档（Research 文档，不改变 Normative 契约）。**

1. **规范与复核**：`SPEC-2026-12-16-r6` 同步提交 `21bc1e1` 中已修订指南的证据标记、未复测项与索引，并清理 `.p009_work/`；总指挥 2026-12-17 派单确认交付并要求复核归档。本卡为 Research 性质，不改变 Normative 行为契约；当前 `python tools/check_spec.py` 全项通过（4 份 Normative 文件头有效、53 条相对链接、28 处跨文档章节引用，哈希 `ce04f429…`）。
2. **交付物**：[Virtuoso_HI_GUI行为与回调指南.md](../../../spec/research/Virtuoso_HI_GUI行为与回调指南.md) 已交付（401 行），覆盖控件回调矩阵、表单生命周期、动态字段与通用路径 helper、弹窗安全边界、IC618/IC231 对照及 P-008 落地检查表；`spec/README.md` 调研索引已收录。仓库内 `.p009_work/` 已删除（当前不受版本控制），临时探针仅在 `/tmp/p009_probe/`，未改动源码/测试。
3. **验收**：本卡验收第 3 项按 r6 派单与本复核收口；本卡无业务代码/测试变更需要复跑。
4. **归档**：卡片移入 `test/bugs/已关闭/`，`test/bugs/README.md` 当前卡索引已同步。

> 文档同步提示（非阻塞，需 spec 维护岗位后续处理）：指南首部“关联卡片”仍指向 `test/bugs/未关闭/P-009-research-virtuoso-hi-gui-callbacks-and-lifecycle.md`，归档后需改为 `已关闭/` 路径；销卡侧不修改 `spec/`。

---

> 本卡片是当前跟踪视图；已关闭卡由销卡侧移入 `已关闭/`（见 [README.md](../README.md)）。
> 状态变化请直接修改本卡片；卡片**可以手改**（补充现象、复现步骤、证据和验收清单）。
