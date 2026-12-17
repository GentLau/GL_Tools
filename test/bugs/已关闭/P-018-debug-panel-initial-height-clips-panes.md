# P-018：Debug Panel 初始窗高不足，底部只读区被裁切

- **编号**：P-018
- **状态**：已关闭
- **当前责任人**：销卡侧
- **优先级**：P2
- **关联 Spec**：`SPEC-2026-12-17-r7`（`2-前端UI与交互契约.md`）
- **开发铁律**：Day-1 全新干净设计、零历史兼容、减法优先。

---

## 1. 背景与现象

`P-013` S6 实机点击 `GL_Tools → debug panel` 后，窗口初始高度为 425，四个只读区：

- `GLTv_bootstrap`
- `GLTv_config`
- `GLTv_registry`
- `Plugin Globals`

排成 2×2 布局，其中底部 `GLTv_registry` / `Plugin Globals` 两个区域只显示了上半部分，需要拖动右侧滚动条才能完整查看，属于初始窗高不足造成的只读内容遮挡。

## 2. 根因

`src/plugins/GLT_debug_tools.il :: GLT_debugTools_createForm` 在构建完底部第三行后使用：

```skill
?initialSize list(760 y + 110)
```

此时 `y` 已是第三行的起始纵坐标，字段实际延伸 `boxH`（180）到 `y + boxH`，而 `y + 110` 少于所需高度，导致底部区域被窗口初始高度裁切。

## 3. 修复要求

1. `initialSize` 高度必须覆盖第三行完整高度并保留底部边距；
2. 不改变字段位置、只读内容、Refresh / Debug Logging 回调与面板交互；
3. 重新生成 `release/GL_Tools.il`，实机确认四个只读区均无需滚动即可完整显示。

## 4. 验收标准

1. 打开 Debug Panel 后初始视图完整显示 `GLTv_bootstrap`、`GLTv_config`、`GLTv_registry`、`Plugin Globals`；
2. Debug Logging 开/关、Refresh、关闭重开均正常，无应用层 `*Error*`；
3. 全量 TB 0 FAIL、lint 0 告警、check_spec PASS。

## 5. 流转记录

- **2026-12-17（主测试 / P-013 验收）**：S6 实机点击中发现并现场修正初始高度，待主设计复核。
- **2026-12-17（主设计复核）**：确认 `GLT_debugTools_createForm` 的 `?initialSize` 高度已改为 `y + boxH + 20`，覆盖第三行只读区并保留底部边距；字段坐标、只读内容及 Refresh/Debug Logging 回调未改动。待最终 r8 release 上完成 P-013 S6 实机复验后归档。
- **2026-12-17（主测试最终复验，最终 r8 release `a5dc4aaa56b165e47498f0d5fcb9eff0cfcd103f86ef8536b4310a23d3df3efb`）**：S6 实机打开 Debug Panel 后 `GLTv_bootstrap`、`GLTv_config`、`GLTv_registry`、`Plugin Globals` 四区初始视图完整可见；Debug Logging t/nil、Refresh、关闭均正常。20 TB **1728 PASS / 0 FAIL**，lint 0，check_spec PASS。转 `销卡侧`。

## 6. 销卡记录（销卡侧 · 2026-12-17）

**复核结论：通过，准予销卡归档。**

1. **规范**：Debug Panel 初始窗高属可用性缺陷修复，不涉及规范变更；`check_spec.py` PASS。
2. **实现**：`src/plugins/GLT_debug_tools.il` 的 `GLT_debugTools_createForm` 已将 `?initialSize` 高度设为 `y + boxH + 20`，覆盖第三行只读区并保留底部边距；字段位置、内容与回调未改动。
3. **测试与实机**：当前 20 模块日志 **1728 PASS / 0 FAIL**，lint 0；P-013 S6 实机确认四区初始视图无需滚动完整可见，Debug Logging 开/关、Refresh、关闭重开正常且无应用层 `*Error*`。
4. **文档**：不涉及 `report/` 用户手册、指南或 CHANGELOG 同步。
5. **归档**：卡片移入 `test/bugs/已关闭/`，`test/bugs/README.md` 当前卡索引已同步。
