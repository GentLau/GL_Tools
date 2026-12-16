# P-002 · 补齐配置窗口 3 页与 CIW 菜单实机 UI 截图

| 字段 | 值 |
|---|---|
| 级别 | P2 |
| 归属 | 主测试 |
| 当前责任人 | 主测试 |
| 状态 | 待补图 |
| 位置 | spec/design-concepts/2-前端UI与交互契约.md、spec/design-concepts/assets/ |
| 首报 | 2026-12-16 |
| 最近更新 | 2026-12-16 |

## 现象

当年因技术限制无法在 UI Spec 中附带截图，导致旧版 `h_01_UI_design.md` 用大量文字与控件统计表描述界面布局。新版 `2-前端UI与交互契约.md` 已砍掉像素与布局冗长描述，预留了 4 张实机视觉基线图位，需在 Virtuoso 实机环境截齐图片。

## 复现步骤

1. 在 Virtuoso CIW 加载 `release/GL_Tools.il` 并执行 `GLT_init(...)`。
2. 打开配置窗口，依次切换至 Page 1（Basic Config）、Page 2（Skill Management）、Page 3（CMD Management）截屏。
3. 展开 CIW Banner 栏的 `GL_Tools` 下拉菜单（包含 system、plugins 与 cmd 三栏）截屏。

## 证据

`2-前端UI与交互契约.md` §1 已约定 4 张图位：
- `assets/page1-basic-config.png`
- `assets/page2-skill-management.png`
- `assets/page3-cmd-management.png`
- `assets/ciw-menu.png`

## 根因与修复方向

由 `主测试`（或协调 `技术支持`）在 Virtuoso 实机截取清晰 PNG 图片并按上述文件名交付，由 `spec设计` 落盘至 `spec/design-concepts/assets/` 并在 `2-前端UI与交互契约.md` 中启用 Markdown 图片嵌入。

## 验收清单

- [ ] 4 张实机截图完整清晰，与当前 `V0.94Beta` 界面一致
- [ ] 截图落盘至 `spec/design-concepts/assets/` 且 `2-前端UI与交互契约.md` 内正确渲染
- [ ] 不含敏感路径或私人环境信息

---

> 本卡片是当前跟踪视图；已关闭卡由销卡侧移入 `已关闭/`（见 [README.md](../README.md)）。
> 状态变化请直接修改本卡片；卡片**可以手改**（补充现象、复现步骤、证据和验收清单）。
