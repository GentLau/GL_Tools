# P-005 · 调研 GLT_litePlugin 的 viewName 多视图支持与数值参数前置校验

| 字段 | 值 |
|---|---|
| 级别 | P3 |
| 归属 | 技术支持 |
| 当前责任人 | 技术支持 |
| 状态 | 待调研 |
| 位置 | src/frontend/f_ext_interface.il、spec/research/ |
| 首报 | 2026-12-16 |
| 最近更新 | 2026-12-16 |

## 现象

当前 `GLT_litePlugin` 存在两项已知能力边界：(1) `'viewName` 类型硬编码了 `?viewTypes '("schematic")`，无法通用于版图（`layout`）或符号（`symbol`）等视图插件；(2) `'int`/`'float` 字段使用普通字符串框并在 `Run` 时直接 `atoi`/`atof`，缺少前置格式校验，非法输入会静默转 0 或异常。

## 复现步骤

1. 查看 `src/frontend/f_ext_interface.il` 中 `GLTf_litePlugin_createForm` 与 `GLTf_litePluginRunCB`。
2. 尝试用 `GLT_litePlugin` 注册需要选择 `layout` 视图或需要严格整数校验的插件。

## 证据

- `f_ext_interface.il` 中 `ddHiCreateViewComboField` 固定传 `?viewTypes '("schematic")`。
- `GLTf_litePluginRunCB` 直接对字符串调用 `atoi(raw)` / `atof(raw)`，无前置校验。

## 根因与修复方向

请 `技术支持` 在 Virtuoso 实机及 `ref/skuiref` 中调研：
1. `ddHiCreateViewComboField` 省略 `?viewTypes` 或传入多视图列表时的筛选行为，以及 `paramSpecs` 扩展语法建议（保持向后兼容）；
2. HI 原生 `hiCreateIntField`/`hiCreateFloatField` 与字符串框前置校验的利弊对比（含 headless 测试兼容性）。
产出调研报告写入 `report/`，供后续 Spec 演进评审。

## 验收清单

- [ ] 在 `report/` 提交调研报告（含实机/手册证据与向后兼容方案建议）
- [ ] 结论反馈给 `spec设计`，明确是否进入下一版 Spec 迭代

---

> 本卡片是当前跟踪视图；已关闭卡由销卡侧移入 `已关闭/`（见 [README.md](../README.md)）。
> 状态变化请直接修改本卡片；卡片**可以手改**（补充现象、复现步骤、证据和验收清单）。
