# P-016：`GLT_litePlugin` boolean 缺省值 nil 导致表单无法打开

- **编号**：P-016
- **状态**：已关闭
- **当前责任人**：销卡侧
- **优先级**：P1
- **关联 Spec**：`SPEC-2026-12-17-r7`（`4-公开API与插件扩展规范.md` §3.1）
- **开发铁律**：Day-1 全新干净设计、零历史兼容、减法优先。

---

## 1. 背景与现象

`P-013` 实机人类点击验收的 S5 插件表单覆盖 string/int/float/boolean/LCV 多种参数。测试插件中 `Enabled` 参数按规范声明为：

```skill
list("Enabled" 'boolean nil)
```

真实鼠标点击 `GL_Tools → P013 Lite Probe` 时，表单没有打开，CIW 报错：

```text
*Error* hiCreateBooleanButton: value must be t or nil. If ?partialSelect is t, value could be set to 'partial.
* Field is "GLT_lp_3" *
```

规范 §3.1 明确规定 boolean 的缺省默认值为 `nil`（未勾选），因此合法的 `paramSpecs` 却无法创建表单，属于业务代码缺陷。

## 2. 根因

`src/frontend/f_lite_plugin.il :: GLTf_litePlugin_createForm` 计算缺省值时：

```skill
psDefault = if(nth(2 ps) then nth(2 ps)
             else case(psType
               ('int nil)
               ('float nil)
               ...
               (t "")))
```

boolean 的缺省值 `nil` 与“未声明默认值”在 `nth(2 ps)` 上无法区分，落入最后一个分支变为空字符串 `""`，随后传给 `hiCreateBooleanButton(?value "")` 直接报错。注册阶段也没有校验 boolean 默认值必须为 `t` 或 `nil`。

## 3. 修复要求

1. `createForm` 的缺省回退分支必须为 `'boolean` 返回 `nil`，不能落入空字符串分支；
2. `GLTf_litePlugin_validateParamSpecs` 增加 boolean 默认值校验：缺省或 `t`/`nil` 合法，其他值在注册阶段拒绝并给出可读错误；
3. 补充回归测试：boolean 缺省 `nil` 时表单字段可创建且 value 为 `nil`；非法 boolean 默认值被拒绝；
4. 重新生成 `release/GL_Tools.il`，并在 IC618/IC231 实机确认该表单可打开、Run 能传递 `nil`/`t`。

## 4. 验收标准

1. S5 测试插件表单在 boolean 缺省 `nil` 时正常显示，`Enabled` 未勾选，鼠标点击 Run 传给回调的 boolean 为 `nil`；
2. 全量 TB 0 FAIL、`tools/ftp/lint.py src` 与 `test/tb` 0 告警、`python tools/check_spec.py` PASS；
3. 实机 S5 日志无应用层 `*Error*`。

## 5. 流转记录

- **2026-12-17（主测试 / P-013 验收）**：在 S5 实机人类点击验收中复现并定位根因；按 P-013 C002 要求现场提交修复与回归测试，待主设计复核并流转销卡。
- **2026-12-17（主设计复核）**：`f_lite_plugin.il` 已将 boolean 缺省分支固定为 `nil`，并在 `GLTf_litePlugin_validateParamSpecs` 拒绝非 `t`/`nil` 默认值；`f_lite_plugin_tb` 覆盖缺省 nil 建表单与非法默认值拒绝，全量 TB 通过。代码修复正确，待最终 r8 release 上完成 P-013 S5 实机复验后归档。
- **2026-12-17（主测试最终复验，最终 r8 release `a5dc4aaa56b165e47498f0d5fcb9eff0cfcd103f86ef8536b4310a23d3df3efb`）**：S5 实机表单在 `Enabled` 缺省 `nil` 时正常打开，首轮 Run 回调收到 `enabled=nil`，勾选后收到 `enabled=t`；无 `hiCreateBooleanButton` 错误。20 TB **1728 PASS / 0 FAIL**，lint 0，check_spec PASS。转 `销卡侧`。

## 6. 销卡记录（销卡侧 · 2026-12-17）

**复核结论：通过，准予销卡归档。**

1. **规范**：属现有 boolean 契约（`r7`/现行 `r8`）的实现缺陷修复，不涉及规范变更；`check_spec.py` PASS。
2. **实现**：`f_lite_plugin.il` 的 `GLTf_litePlugin_createForm` 已将 boolean 缺省回退固定为 `nil`，`GLTf_litePlugin_validateParamSpecs` 拒绝非 `t`/`nil` 默认值。
3. **测试与实机**：`f_lite_plugin_tb.il` 已覆盖 boolean 缺省 `nil` 建表单、字段 value 为 `nil` 及非法默认值注册期拒绝；当前 20 模块日志 **1728 PASS / 0 FAIL**，lint 0；P-013 S5 实机确认缺省 `nil` 与勾选 `t` 的回调值，无 `hiCreateBooleanButton` 错误。
4. **文档**：不涉及 `report/` 用户手册、指南或 CHANGELOG 同步（修复与现行契约及文档一致）。
5. **归档**：卡片移入 `test/bugs/已关闭/`，`test/bugs/README.md` 当前卡索引已同步。
