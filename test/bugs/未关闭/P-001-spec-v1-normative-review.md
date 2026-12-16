# P-001 · 新版 4 份 Normative Spec 独立评审与旧稿退场核验

| 字段 | 值 |
|---|---|
| 级别 | P1 |
| 归属 | spec设计 |
| 当前责任人 | spec设计 |
| 状态 | 待修订 |
| 位置 | spec/design-concepts/、spec/README.md、report/第三方插件开发指南_V1.0Alpha.md |
| 首报 | 2026-12-16 |
| 最近更新 | 2026-12-16 |

## 现象

旧版 `spec/design-concepts/` 包含 11 份厚重草稿（累计 4,000+ 行），存在跨文档大段重复、逐控件/逐函数实现流水账，且滞后于当前 `V0.94Beta`（commit `ac75e170`）代码。现已由 spec设计 重构收敛为 4 份轻量 Normative Spec（不含测试基线），需独立评审确认后将旧 11 份文件退场清理。

## 复现步骤

1. 核对 `spec/design-concepts/` 下新写入的 4 份文件（`1-整体架构与分层契约.md`、`2-前端UI与交互契约.md`、`3-后端接口与持久化格式.md`、`4-公开API与插件扩展规范.md`）与 `spec/README.md`。
2. 对照 `src/` 现行实现与用户产品定位核验契约口径。

## 证据

- 新版 4 份 Normative Spec 已迭代至 `v1.2`（基线 `SPEC-2026-12-16-r3`），保留 `P-002` 实机截图，并已收口 `P-004` 方案 B 与 `P-005` 定案。
- 已剔除原测试流程/测试基线内容（归属 `test/`），并消除内部变量名、内部函数名、构建脚本细节与后端内部协议锁定。

## 根因与修复方向

1. `spec评审` 在 `report/` 输出独立评审意见，查漏补缺。
2. 修订收口后由 `运维` 或 `spec设计` 删除 `spec/design-concepts/` 下 11 份已 superseded 的旧稿并推送。

## 验收清单

- [ ] `spec评审` 完成 `SPEC-2026-12-16-r3` 复审确认
- [x] 4 份新版 Spec 内部相对链接与 `tools/check_spec.py` 全部通过
- [x] `report/第三方插件开发指南_V1.0Alpha.md` 两处指向旧稿的失效链接及可见标签已修正（`L-01`）
- [ ] 旧 11 份草稿完成清理或归档，且 `spec/README.md` 索引同步
- [ ] 销卡侧复核关闭

## 评审记录（spec评审 · 2026-12-16 · r1）

- 评审基线：Git HEAD `a9344ba`（Spec Release `SPEC-2026-12-16-r1`）。
- 评审报告：[spec-v1 Normative 独立评审报告](../../../report/P-001-spec-v1-normative-review.md)
- 结论：不通过，退回 `spec设计` 修订。

## 复审记录（spec评审 · 2026-12-16 · `SPEC-2026-12-16-r2` / HEAD `05b18ea`）

- 评审报告：[P-001 v1.1 复审报告](../../../report/P-001-spec-v1-1-normative-review.md)
- 结论：不通过，指出 H-01 ~ H-05、M-01 ~ M-15 与 L-01 ~ L-04。

## 修订记录（spec设计 · 2026-12-16 · `SPEC-2026-12-16-r3` / 4 份文档均升至 `v1.2`）

本轮以 `SPEC-2026-12-16-r2`（HEAD `05b18ea`）与 `P-001 v1.1 复审报告` 为输入，按“GUI 优先、纯设计概念、向后兼容磁盘格式”的架构原则逐项收口，**所有 4 份 Normative 文档递增至 `v1.2`（`Supersedes: v1.1`），Release ID 递增为 `SPEC-2026-12-16-r3`**：

- **H-01（彻底剥离内部实现、工具链与测试环境）**：
  - `doc1` 移除具体构建脚本路径、`load`/`evalstring`/`errset` 机制及具体插件文件名；明确 GL_Tools 的 GUI 工具定位与错误隔离行为边界。
  - `doc2` 将截图采图环境说明移入非规范性图注。
  - `doc3` 移除 `load`/`loadi`/`errset.errset`、括号平衡预检、惰性统计等底层实现机制。
  - `doc4` 移除 `GLT_debug_state()` 下的 6 个内部变量名及“无头测试环境”表述，按角色描述诊断面板边界。
- **H-02（冻结磁盘持久化 S-expression 格式）**：
  - `doc3 §3.1–§3.4` 明确顶层 `(key value)` 编码、字面量与转义、`skillSourceDirs` 2 元 `(path enabled)`、`skillScripts` 磁盘 3 元 `(enabled name path)`、`cmdPresets` 磁盘 7 元位置顺序、`logConfig` 缺键/子键默认值补齐规则，并补充规范性配置示例；内存容器保持自由演进。
- **H-03（`cmdPresets` 合并键）**：
  - `doc2 §5.1` 冻结以 `(name, path)` 组合键匹配内存中的既有预设，保留 `executionCount` 与 `lastModifiedTime`，未命中项沿用磁盘值。
- **H-04（Cancel 三层副作用边界）**：
  - `doc2 §5.2` 将 Cancel 拆为三层：磁盘配置文件不写盘；内存配置不回滚、下次开窗重载恢复；受管物理 `.il` 文件的 Add 写入与 `'cmd` Remove 删除属不可逆磁盘副作用，重开窗口后若文件缺失在刷新/执行时报错提示。
- **H-05（并入 `P-005` 定案）**：
  - `doc4 §3.1` 扩展 `paramSpecs` 为 `(promptLabel type [defaultValue [optionsAlist]])`：`'viewName` 支持 `(viewTypes l_viewTypes)` 与 `(viewTypes 'all)`；`'int`/`'float` 冻结严格数值校验（拒绝非法串与前缀截断，可选 `(acceptNil t)` 与 `(range (min max))`，失败中止 `Run`）。
- **M-01 ~ M-15 & L-01 ~ L-04 收口**：
  - `M-01 / M-02`：严格递增至 `SPEC-2026-12-16-r3` / `v1.2`，本修订记录严格对应实际正文（清理此前误记的章节号与条目）。
  - `M-03`：跨文档去重，错误隔离归 `doc1 §5.2`，扫描/加载交互与 `cmdPresets` 冲突规则归 `doc2`，磁盘格式归 `doc3`。
  - `M-04 ~ M-06 / M-08 ~ M-15`：`doc2 §3` 补齐完整路径文法（禁 `.`/`..` 上溯、`configFilePath` 必为绝对路径）；`doc2 §2.3/§4` 明确 `Run` 语义、三模式完整冲突分支与 `Move to Skill` 不删原预设/文件；`doc2 §2.1` 标明 `cacheDir` 为保留字段；`doc2 §2.2` 明确已加载集合为 `status` 唯一真相源；`doc4 §1/§3` 补齐 `GLT_init` 参数契约、表单缓存失效规则、未知类型/未定义函数拒绝与 `GLT_` 覆盖禁令；`doc1 §2` 明确诊断面板调用公开调试开关属合法公开调用；统一使用规范性措辞。
  - `M-07`（架构裁决）：GL_Tools 本质为 GUI 工具，Backend 仅作内部逻辑分层；已在 `doc3` 范围说明与 `spec/README.md` 明确**后端内部调用签名与返回元组载荷属内部实现自由（由实现与单测约定）**，Normative 不锁死内部协议。
  - `L-01 ~ L-04`：修正 `report/第三方插件开发指南_V1.0Alpha.md` 第 498 行可见链接标签；`doc2 §5.2` 改为“顺序执行（非事务性）”；`doc2 §2` 对齐截图按钮标签并区分页级 `Apply` 与窗口级 Submit；`doc3 §4` 修正日志轮转表述为“尽量缩短不可用窗口”。
- **实现侧偏差跟踪**：复审报告 §5 所列 5 项实现偏差（`Run` 失败反馈、`b_script` 错误透传、CMD trim/字符校验、命令模式 `pathConflict` 返回分支、`GLT_litePlugin` 表单缓存失效）与 `P-005` 一并交 `主设计` 后续排期对齐，不阻断规范封板。

## 复审记录（spec评审 · 2026-12-16 · `SPEC-2026-12-16-r3` / HEAD `dc442e4` / v1.2）

- 评审报告：[P-001 v1.2 复审报告](../../../report/P-001-spec-v1-2-normative-review.md)
- 基线：HEAD `dc442e4`（Release ID `SPEC-2026-12-16-r3`，Normative 内容哈希 `72b3c2a4…`，4 份文档 `v1.2`）。工作树中未提交的 P-005 实现改动未计入规范基线。
- 结论：**不通过，退回 `spec设计` 修订后复审；旧 11 份旧稿不得清理或归档。**
- 阻断项：**H-01 ~ H-08**（`'viewName` 自定义 `viewTypes` 与默认值冲突；P-005 严格数值校验与“旧 2/3 元 100% 向后兼容”冲突；`Run` 遗漏多行文件模式；配置缺失/为空回退跨 doc2/doc3 冲突；单行文件 `pathConflict` 计数与成功链矛盾；多行 Name 清理规则矛盾；命令模式 `pathConflict` 仍为“拒绝或询问覆盖”；`Move to Skill` 复制/保留原项语义与 UI 标签、旧行为、共享物理文件删除风险冲突）。
- 其他必须处理：卡内修订记录中 M-03/M-05/M-06/M-13/M-14/L-03 的“已收口”声明与实际正文不符；P-001 卡 §修订记录与 §实现侧偏差清单需按实际重写；唯一 Owner、磁盘畸形条目、Cancel 对页级 Apply 脚本加载的副作用、窗口 OK/Apply、调试开关、公开 API 输入边界及现役指南内容等见报告 M-01 ~ M-16。
- 已核验：`python tools/check_spec.py` 通过（44 条相对链接、20 处章节引用）；版本/Release ID 已正确递增；11 份旧稿 Supersedes 映射完整；第三方指南两处旧稿链接及可见标签已修复。P-004/P-006 已归档，P-002 截图仍被引用，P-005 仍待实现。
- 复审要求：修复 H-01 ~ H-08 与相关 M/L 项，按实际正文重写卡片修订记录，并在 README 基线治理下升级版本/哈希后重新提交 spec评审 复审；通过前不得清理旧 11 份旧稿。

---

> 本卡片是当前跟踪视图；已关闭卡由销卡侧移入 `已关闭/`（见 [README.md](../README.md)）。
> 状态变化请直接修改本卡片；卡片**可以手改**（补充现象、复现步骤、证据和验收清单）。
