# P-017：`GLT_litePlugin` 非 boolean 参数 prompt 标签不显示/被截断

- **编号**：P-017
- **状态**：已关闭
- **当前责任人**：销卡侧
- **优先级**：P2
- **关联 Spec**：`SPEC-2026-12-17-r7`（`4-公开API与插件扩展规范.md` §3.1 `promptLabel`）
- **开发铁律**：Day-1 全新干净设计、零历史兼容、减法优先。

---

## 1. 背景与现象

`P-013` S5/S7 实机检查发现 litePlugin 自动生成的表单存在参数标签不可见问题：

1. S5 测试插件的 `Name`（string）、`Count`（int）、`Ratio`（float）三行左侧均没有任何 `promptLabel`，用户只能看到值 `alpha`、`3`、`0.5`，无法辨认字段含义；
2. 内置插件 `Lib Swap A->B` 的 LCV 字段 `Source Lib (A)`、`Target Lib (B)` 标签被截断为 `Source Lib (A`、`Target Lib (B`；
3. `file` / `dir` 参数同样使用 `promptWidth=0`，标签不可见。

`promptLabel` 是公开 `GLT_litePlugin` 参数声明的必填字段（paramSpecs 第 1 项），表单应可读地展示该标签。

## 2. 根因

`src/frontend/f_lite_plugin.il :: GLTf_litePlugin_createForm` 固定使用：

```skill
promptWidth = if(member(psType list('libName 'cellName 'viewName)) then 60 else 0)
```

非 LCV 类型（string/int/float/file/dir）的 prompt 宽度为 0，HI 不绘制标签；LCV 类型固定 60，无法容纳较长标签。

## 3. 修复要求

1. boolean 仍使用 `buttonText` 展示标签，promptWidth 可为 0；
2. 其余所有参数类型必须预留可见的 prompt 宽度（至少能容纳普通长度标签，且 `Source Lib (A)` / `Target Lib (B)` 不被截断）；
3. 表单宽度需保持可用，不能因加宽 prompt 造成控件遮挡；
4. 重新生成 `release/GL_Tools.il`，并在实机确认 S5 与 S7 表单标签可读。

## 4. 验收标准

1. S5 表单可见 `Name`、`Count`、`Ratio`、`Enabled`、`Library`、`Cell`、`View` 标签且值正常；
2. S7 表单的 `Source Lib (A)`、`Target Lib (B)` 标签完整显示；
3. 全量 TB 0 FAIL、lint 0 告警、check_spec PASS。

## 5. 流转记录

- **2026-12-17（主测试 / P-013 验收）**：S5/S7 实机点击中发现并记录；现场将非 boolean 参数的 promptWidth 统一调整为可用宽度，回归测试及实机复验后待主设计复核。
- **2026-12-17（主设计复核）**：确认 `GLTf_litePlugin_createForm` 对全部非 boolean 类型统一使用 `promptWidth=110`，boolean 仍用 buttonText 且宽度 0，覆盖 string/int/float/file/dir/LCV 及自动插入字段；不改变表单宽度与控件位置。待最终 r8 release 上完成 P-013 S5/S7 标签可读性复验后归档。
- **2026-12-17（主测试最终复验，最终 r8 release `a5dc4aaa56b165e47498f0d5fcb9eff0cfcd103f86ef8536b4310a23d3df3efb`）**：S5 表单 `Name`、`Count`、`Ratio` 及 `Enabled`、`Library`、`Cell`、`View` 标签完整可见；S7 `Source Lib (A)`、`Target Lib (B)` 标签完整可见。20 TB **1728 PASS / 0 FAIL**，lint 0，check_spec PASS。转 `销卡侧`。

## 6. 销卡记录（销卡侧 · 2026-12-17）

**复核结论：通过，准予销卡归档。**

1. **规范**：属 `promptLabel` 可见性既有契约（`r7`/现行 `r8`）的实现缺陷修复，不涉及规范变更；`check_spec.py` PASS。
2. **实现**：`src/frontend/f_lite_plugin.il` 的 `GLTf_litePlugin_createForm` 对非 boolean 参数统一使用 `promptWidth=110`，boolean 仍使用 `buttonText` 且宽度 0；未改变表单宽度与控件位置。
3. **测试与实机**：当前 20 模块日志 **1728 PASS / 0 FAIL**，lint 0；P-013 S5 与 S7 实机确认 `Name`/`Count`/`Ratio`/`Enabled`/`Library`/`Cell`/`View` 及 `Source Lib (A)`/`Target Lib (B)` 标签完整可见。
4. **文档**：不涉及 `report/` 用户手册、指南或 CHANGELOG 同步（修复与既有参数声明语义一致）。
5. **归档**：卡片移入 `test/bugs/已关闭/`，`test/bugs/README.md` 当前卡索引已同步。
