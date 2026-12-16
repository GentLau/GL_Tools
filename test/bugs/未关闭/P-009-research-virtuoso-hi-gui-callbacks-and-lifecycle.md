# P-009 · 调研 Virtuoso HI 表单生命周期、控件回调与 IC618/IC231 实机行为

| 字段 | 值 |
|---|---|
| 级别 | P2 |
| 归属 | 技术支持 |
| 当前责任人 | 技术支持 |
| 状态 | 待调研 |
| 位置 | spec/research/Virtuoso_HI_GUI行为与回调指南.md（新建） |
| 首报 | 2026-12-16 |
| 最近更新 | 2026-12-16 |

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

- [ ] 提交 `spec/research/Virtuoso_HI_GUI行为与回调指南.md`，覆盖上述 5 大模块且均有手册或 IC618/IC231 实机探针依据
- [ ] 在 `spec/README.md` 的“调研文档（`research/`）”表中补充该文档索引（不影响 Normative 哈希，`python tools/check_spec.py` 需保持全绿）
- [ ] 结论可直接指导 `主设计` 实施 `P-008` 与后续 GUI 开发，完成后流转 `spec设计` 复核并交 `销卡侧` 关闭

---

> 本卡片是当前跟踪视图；已关闭卡由销卡侧移入 `已关闭/`（见 [README.md](../README.md)）。
> 状态变化请直接修改本卡片；卡片**可以手改**（补充现象、复现步骤、证据和验收清单）。
