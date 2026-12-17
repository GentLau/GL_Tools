# P-019：Extract Connectivity 遇到未绑定实例 pin 时 `upperCase` 收到 nil 报错

- **编号**：P-019
- **状态**：已关闭
- **当前责任人**：销卡侧
- **优先级**：P1
- **关联 Spec**：`SPEC-2026-12-17-r7`
- **开发铁律**：Day-1 全新干净设计、零历史兼容、减法优先。

---

## 1. 背景与现象

`P-013` S8 实机提取时，先使用依赖库暂未补全的 `example_lib_ref/inv` cellView，运行 Extract Connectivity 触发：

```text
*Error* upperCase: argument #1 should be either a string or a symbol (type template = "S") - nil
```

提取在输出文件已创建后中断，未弹出 `Extraction Complete`，需要人工补 `cds.lib` 依赖后重跑。该错误说明插件对未绑定实例/缺失 master 的 instTerm 缺少防御，真实工程中库依赖缺失或部分加载时也会触发未捕获异常。

## 2. 根因

`src/plugins/GLT_extract_connectivity.il :: GLT_extConn_runCB` 直接取：

```skill
pinName = it~>term~>name
```

随后把 `pinName` 传入 `GLT_extConn_strInListNoCase`，其实现无条件调用 `upperCase(str)`。当 `it~>term` 为 nil 时，`pinName` 为 nil，插件抛出 `*Error*` 并中断整个提取。

## 3. 修复要求

1. `GLT_extConn_runCB` 对没有 `term` 的 instTerm 跳过，不把 nil 当成有效 pin 写入网表；
2. `GLT_extConn_strInListNoCase` 对 nil/非 string/symbol 输入返回 nil，绝不抛异常；
3. 补充回归测试：nil/非字符串输入 helper 返回 nil；有效提取结果不回归；
4. 重新生成 `release/GL_Tools.il`，实机验证有缺失 master 的 cellView 不再触发应用层 `*Error*`，有效 cellView 仍能完成提取。

## 4. 验收标准

1. 存在未绑定实例的 cellView 运行 Extract Connectivity 完成且无 `*Error*`；无效 pin 不进入输出网表；
2. 有效设计提取输出、计数和完成弹窗与修复前一致；
3. 全量 TB 0 FAIL、lint 0 告警、check_spec PASS。

## 5. 流转记录

- **2026-12-17（主测试 / P-013 验收）**：S8 实机提取发现；现场为 instTerm 增加 nil 防护并使大小写过滤 helper nil-safe，待主设计复核。
- **2026-12-17（主设计复核）**：确认 `GLT_extConn_runCB` 对无 `term` 的 instTerm 跳过（不写 nil pin），`GLT_extConn_strInListNoCase` 对 nil/非 string/symbol 返回 nil；`plugins_tb` 已补 helper 负向断言，全量 TB 通过。修复符合 P-019 要求，待最终 r8 release 上完成 S8 实机复验后归档。
- **2026-12-17（主测试最终复验，最终 r8 release `a5dc4aaa56b165e47498f0d5fcb9eff0cfcd103f86ef8536b4310a23d3df3efb`）**：S8 对缺 master 的 `example_lib_ref/inv/schematic` 实机提取完成，无 `upperCase(nil)` 错误；有效 `TEST_LIB/div_pins/schematic` 提取仍为 `Instances: 2 / Connections: 4`。20 TB **1728 PASS / 0 FAIL**，lint 0，check_spec PASS。转 `销卡侧`。

## 6. 销卡记录（销卡侧 · 2026-12-17）

**复核结论：通过，准予销卡归档。**

1. **规范**：插件健壮性缺陷修复，不涉及规范变更；`check_spec.py` PASS。
2. **实现**：`src/plugins/GLT_extract_connectivity.il` 的 `GLT_extConn_runCB` 对无 `term` 的 instTerm 取 nil 后跳过写入；`GLT_extConn_strInListNoCase` 对 nil/非 string/symbol 返回 nil，不抛异常。
3. **测试与实机**：`plugins_tb.il` 已含 helper 的 nil/非字符串负向断言；当前 20 模块日志 **1728 PASS / 0 FAIL**，lint 0；P-013 S8 实机确认缺 master 的 `example_lib_ref/inv/schematic` 提取完成且无 `upperCase(nil)`，有效 `TEST_LIB/div_pins/schematic` 仍输出 `Instances: 2 / Connections: 4`。
4. **文档**：不涉及 `report/` 用户手册、指南或 CHANGELOG 同步。
5. **归档**：卡片移入 `test/bugs/已关闭/`，`test/bugs/README.md` 当前卡索引已同步。
