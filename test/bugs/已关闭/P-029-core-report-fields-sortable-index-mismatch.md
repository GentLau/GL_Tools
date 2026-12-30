# P-029：核心三张报表禁用列头排序（消除排序后行索引错位缺陷）

- **编号**：P-029
- **状态**：已关闭
- **当前责任人**：销卡侧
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
- **2026-12-30（主测试复验，IC618）**：基于最终 `release/GL_Tools.il` 独立复验通过，本卡转 `销卡侧`。
  - **最终产物**：`release/GL_Tools.il` 由 20 core + 2 builtin 自动装配（仅 `GLT_debug_tools.il`、`GLT_setup_manager.il`），共 7256 行，SHA256 `1847085058cbe4ee748a3d90ca70a264f86415abd2d61eae7db0d14dd353e01a`；`build.py` 重编前后字节一致，远端测试环境哈希一致，`GLTv_version="V1.1.1"`。
  - **列头静态核对**：`src/frontend/f_window_lifecycle.il` 的 `sourceDirsReportField` 2 列、`skillReportField` 4 列、`cmdPresetsReportField` 7 列，共 13 个列头 `sortable` 全部为 `nil`；相对 `d750dc20` 的源码改动仅 `f_globals.il` 版本号与 `f_window_lifecycle.il` 的 8 行 `sortable` 标志，无补丁式分支、兼容残留或死代码。`test/tb/f_window_lifecycle_tb.il` 新增运行时表单测试，直接读取三张表单报表 `headers` 并断言列数与 `sortable=nil`，`tb_util` 版本常量同步 `V1.1.1`。
  - **IC618 列头点击 E2E**：在真实配置窗夹具中准备三组乱序数据（源目录 `zdir/`、`adir/`、`mdir/`；脚本 `z_skill.il`、`a_skill.il`、`m_skill.il`；CMD 预设 `zCmd`、`aCmd`、`mCmd`），对源目录 `Source Dir`、脚本 `Name`、CMD `Name` 三张报表列头逐一点击核对：点击前后 `sourceChoices` / `skillChoices` / `cmdChoices` 行序与内容完全不变；未选中时点击列头仍为无选中；先选中第 2 行（索引 1）再点击列头，三张表选中索引均保持 `(1)`，行数据与底层配置一一对应。E2E 会话日志应用层 `*Error*`/`Submit blocked` 为 0 条。
  - **回归与静态检查**：IC618 全量 21 个 TB 模块 **1848 PASS / 0 FAIL**（其中 `f_win` 161 PASS，较 P-026 增加 17 条列头测试；26 个预期 CIW 错误）；`python tools/check_spec.py` PASS；`tools/ftp/lint.py src` 24 文件 0 issues，`tools/ftp/lint.py test/tb` 25 文件 0 issues。
  - **约束**：`git diff d750dc20 -- src/builtin_plugins/GLT_setup_manager.il` 为空（0 文件）；未创建 `v1.1.1` tag（当前 tag 仅为 `v1.1.0` / `v1.0.1` / `v1.0.0`）；临时 `/tmp/p029*`、本地夹具/截图与 IC618 会话已清理；`git status` 干净。本卡推送 `main` 并转 `销卡侧`，待总设计复核归档。

## 5. 销卡记录（销卡侧 · 2026-12-30）

**复核结论：通过，准予销卡归档。**

1. **规范**：本卡不改 Spec；`python tools/check_spec.py` 通过（52 条相对链接、27 处跨文档章节引用）。
2. **代码洁净度（一票否决项）**：相对 `d750dc20` 的核心源码改动仅 `f_globals.il` 的版本号与 `f_window_lifecycle.il` 的 8 行列头 `sortable` 标志（13 个列头：源报表 2 + 脚本报表 4 + CMD 报表 7，全部改为 `nil`）；无补丁式分支、兼容残留或死代码；`src/builtin_plugins/GLT_setup_manager.il` diff 为空，未触碰外部提供方插件。
3. **测试与产物**：新增的运行时表头测试验证三张核心报表列序与 `sortable=nil`，该组 17 PASS；复核当前 21 个模块日志按 `[PASS]` 行合计 **1848 PASS / 0 FAIL**，26 条 CIW 错误均为预期；`lint.py src`（24 文件）/`test/tb`（25 文件）0 告警；`release/GL_Tools.il` SHA256 `18470850…e01a` 与当前源码重编结果一致（20 core + 2 builtin，构建计数 7256 行）。
4. **版本与文档**：主程序 `GLTv_version="V1.1.1"`，README、`report/CHANGELOG.md`（V1.1.1 章节）与用户手册已同步；活跃文档相对链接检查 23 条、0 失效；插件指南与内置/外部插件版本常量保持 `V1.1.0`（本卡未涉及插件行为）；当前 tag 仅 `v1.0.0` / `v1.0.1` / `v1.1.0`，未创建 `v1.1.1`。
5. **归档**：按主测试 IC618 复验记录，真实列头点击前后行序与选中索引不变、应用层错误为 0，临时夹具已清理；卡片移入 `test/bugs/已关闭/`，`test/bugs/README.md` 当前卡索引已同步。
