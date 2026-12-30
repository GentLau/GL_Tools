# P-029：核心三张报表禁用列头排序（消除排序后行索引错位缺陷）

- **编号**：P-029
- **状态**：待复验
- **当前责任人**：主测试
- **目标版本**：`V1.1.1`
- **优先级**：P1
- **关联卡**：`P-027`（同类根因排查；`P-027`/`P-028` 归上游插件提供方维护，本卡仅处理 GL_Tools 核心代码）
- **位置**：`src/frontend/f_window_lifecycle.il`（`sourceDirsReportField`、`skillReportField`、`cmdPresetsReportField`）
- **平台口径**：仅需验证 **IC618**（不需要 IC231）。

---

## 1. 现象与根因

核心前端 `src/frontend/f_window_lifecycle.il` 的三张报表均将所有列头的 `sortable` 参数设为 `t`：
- L159：`sourceDirsReportField` → `?headers '(("Scan" 40 left string t) ("Source Dir" 480 left string t))`
- L176：`skillReportField` → `?headers '(("Use" 40 left string t) ("Name" 140 left string t) ("Status" 80 left string t) ("Path" 280 left string t))`
- L226：`cmdPresetsReportField` → `?headers '(("Menu" 55 left string t) ("Src" 45 left string t) ("Name" 130 left string t) ...)`

三张表的双击、移除、启用切换、菜单开关等回调均按 `hiReportGetSelectedItems` 返回的行索引定位底层配置列表；用户点击列头排序后显示顺序与配置列表顺序错位，会直接操作到错误条目（甚至在 CMD 页 `Remove` 时把错误的 `'cmd` 受管文件记入待删队列）。

---

## 2. 修复方案

1. 将 `src/frontend/f_window_lifecycle.il` 中 `sourceDirsReportField`、`skillReportField`、`cmdPresetsReportField` 全部列头的 `sortable` 参数统一改为 `nil`；
2. 严禁修改 `src/builtin_plugins/GLT_setup_manager.il`（该插件由提供方维护）；
3. 升级 GL_Tools 版本至 `V1.1.1`（`GLTv_version`、`README.md`、`report/CHANGELOG.md`）并重编 `release/GL_Tools.il`。

---

## 3. 验收标准

1. `src/frontend/f_window_lifecycle.il` 三张核心报表全部列头的 `sortable` 均为 `nil`；
2. `git diff d750dc20 -- src/builtin_plugins/GLT_setup_manager.il` 为空（未触碰外部提供方插件源码）；
3. 补齐单元测试验证三张核心报表列头不可排序，且 IC618 真机点击列头不改变行顺序、不导致选中错位；
4. `python3 tools/check_spec.py`、`python3 tools/ftp/lint.py src`、`python3 tools/ftp/lint.py test/tb` 与 **IC618** 全量 21 TB 模块 100% PASS；
5. 推送 `main` 并归档本卡，**暂不打 `v1.1.1` tag**，等待总设计复核。

---

## 4. 流转记录

- **2026-12-30（主设计）**：核心三张报表列头排序修复完成并交 `主测试`（仅 IC618，未自行打 `v1.1.1` tag）：
  - `src/frontend/f_window_lifecycle.il` 的 `sourceDirsReportField`（2 列）、`skillReportField`（4 列）、`cmdPresetsReportField`（7 列）全部列头 `sortable` 统一改为 `nil`；三张表不再支持点击列头改变显示顺序。
  - 主程序版本升至 `V1.1.1`；README、CHANGELOG、用户手册同步版本号；新增 `f_window_lifecycle_tb` 运行时表单列头检查，验证三张报表全部列头 `sortable=nil`，并同步 `tb_util` 版本常量。
  - `git diff d750dc20 -- src/builtin_plugins/GLT_setup_manager.il` 为空（外部提供方插件源码未触碰）；`release/GL_Tools.il` 重编并同步（20 core + 2 builtin，7256 行）。
  - 验证（仅 IC618）：21 个 TB 模块 **1848 PASS / 0 FAIL**（26 个预期 CIW 错误）；`tools/check_spec.py` 通过；`tools/ftp/lint.py src`（24 files）/ `test/tb`（25 files）均 0 issues。发布态冒烟确认 `GLTv_version="V1.1.1"` 且三张表单报表 headers 的所有列 `sortable` 均为 `nil`；人工点击列头的 IC618 E2E 待主测试复核。
