# P-002 · 补齐配置窗口 3 页与 CIW 菜单实机 UI 截图

| 字段 | 值 |
|---|---|
| 级别 | P2 |
| 归属 | 主测试 |
| 当前责任人 | 销卡侧 |
| 状态 | 已关闭 |
| 位置 | spec/design-concepts/2-前端UI与交互契约.md、spec/design-concepts/assets/ |
| 首报 | 2026-12-16 |
| 最近更新 | 2026-12-16 |

## 现象

当年因技术限制无法在 UI Spec 中附带截图，导致旧版 `h_01_UI_design.md` 用大量文字与控件统计表描述界面布局。新版 `2-前端UI与交互契约.md` 已砍掉像素与布局冗长描述，预留了 4 张实机视觉基线图位，需在 Virtuoso 实机环境截齐图片。

> 注（2026-12-16 销卡复核）：`h_01_UI_design.md` 等旧稿已 superseded，以现行 `2-前端UI与交互契约.md` 为唯一规范口径；此处仅作历史背景引用。

## 复现步骤

1. 在 Virtuoso CIW 加载 `release/GL_Tools.il` 并执行 `GLT_init(...)`。
2. 打开配置窗口，依次切换至 Page 1（Basic Config）、Page 2（Skill Management）、Page 3（CMD Management）截屏。
3. 展开 CIW Banner 栏的 `GL_Tools` 下拉菜单（包含 system、plugins 与 cmd 三栏）截屏。

## 证据

4 张实机截图已落盘至 `spec/design-concepts/assets/`，并已在 `2-前端UI与交互契约.md` §1 启用 Markdown 嵌入：

| 图位 | 尺寸 | 说明 |
| --- | --- | --- |
| `assets/page1-basic-config.png` | 772×755 | Page 1（Basic Config），配置窗口含标题栏与 OK/Apply/Cancel/Defaults/Help |
| `assets/page2-skill-management.png` | 772×755 | Page 2（Skill Management），源目录列表 + 脚本列表（loaded/unloaded 状态） |
| `assets/page3-cmd-management.png` | 772×755 | Page 3（CMD Management），保存路径、CMD 设置与预设列表（含 Menu/Src/Cnt/Modified/Rem） |
| `assets/ciw-menu.png` | 810×270 | CIW `GL_Tools` 菜单展开：system（config）→ plugins（debug panel / Extract / Tools）→ cmd（4 个预设） |

## 处理记录（2026-12-16，主测试）

1. 在 WSL（`wsl-gent`，Virtuoso IC6.1.8-64b）用 `Xvfb :191` + `openbox` 启动 GUI Virtuoso，执行 `loadi("/share/jtliu/GLT_env/release/GL_Tools.il")` 与 `GLT_init(...)`。
2. 演示配置为合成数据（`/tmp/glt/GLT_config.cfg`：2 个源目录启用 + 1 个禁用、5 个 skillScripts、3 个插件、4 个 CMD 预设）；不读取或展示任何真实用户配置。
3. Page 1/2/3 通过 `GLTv_windowForm->configTab->value = 1/2/3` 切换后截图；菜单通过点击 CIW Banner 的 `GL_Tools` 展开后截图。
4. 4 张 PNG 已 `-strip` 去除元数据；图中仅出现 `/tmp/glt/...` 中性路径和 `/tmp/glt/shot.log` 日志名。
5. 仅改 `assets/` 与 `2-前端UI与交互契约.md` §1；未改动界面实现。请 spec设计 复核图片与规范口径，由销卡侧执行最终关闭。

## 根因与修复方向

由 `主测试`（或协调 `技术支持`）在 Virtuoso 实机截取清晰 PNG 图片并按上述文件名交付，由 `spec设计` 落盘至 `spec/design-concepts/assets/` 并在 `2-前端UI与交互契约.md` 中启用 Markdown 图片嵌入。

## 验收清单

- [x] 4 张实机截图完整清晰，与当前 `V0.94Beta` 界面一致
- [x] 截图落盘至 `spec/design-concepts/assets/` 且 `2-前端UI与交互契约.md` 内正确渲染
- [x] 不含敏感路径或私人环境信息
- [x] `销卡侧` 完成销卡门禁复核并归档（2026-12-16）

## 销卡记录（销卡侧 · 2026-12-16）

**复核结论：通过，准予销卡归档。**

1. **规范**：`spec设计` 已在提交 `2d00bfa` 中将 4 张截图落盘至 `spec/design-concepts/assets/` 并嵌入 [2-前端UI与交互契约.md](../../../spec/design-concepts/2-前端UI与交互契约.md) §1 视觉基线；当前 `SPEC-2026-12-16-r4` 仍保留该基线，`python tools/check_spec.py` 全项通过（4 份 Normative 文件头有效、50 条相对链接、26 处章节引用）。卡内旧稿引用已按 P-001 r3 评审 L-04 补充取代注记。
2. **实现与证据**：4 张 PNG 均已随 `2d00bfa` 入库，尺寸与卡内记录一致（Page 1/2/3 为 772×755，CIW 菜单为 810×270）。逐张目视核对：Page 1/2/3 的字段、按钮、列表及 `loaded/unloaded` 状态列，以及 CIW 菜单的 system/plugins/cmd 三栏，均与 `2-前端UI与交互契约.md` 及卡内证据表一致；`2d00bfa` 之后仅 `d980496` 改动 `src/frontend/f_ext_interface.il`（P-005 litePlugin 表单），未改变配置窗口三页与 CIW 菜单布局。
3. **敏感信息**：截图中仅出现 `/tmp/glt/...` 中性演示路径与 `/tmp/glt/shot.log`；PNG 块为 `IHDR`、`tIME`、`IDAT`、`IEND`，无 `tEXt`/`iTXt`/`zTXt`/`eXIf`/ICC 等附加元数据（`tIME` 仅为修改时间戳，不含环境信息）。
4. **文档**：本卡为规范视觉基线补图，不涉及 `report/` 用户手册、开发指南或 CHANGELOG 同步。
5. **归档**：卡片移入 `test/bugs/已关闭/`，`test/bugs/README.md` 当前卡索引已同步；本卡无其他文档按路径引用，无断链。

---

> 本卡片是当前跟踪视图；已关闭卡由销卡侧移入 `已关闭/`（见 [README.md](../README.md)）。
> 状态变化请直接修改本卡片；卡片**可以手改**（补充现象、复现步骤、证据和验收清单）。
