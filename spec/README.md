# GL_Tools Spec

> 日期：2026-12-16
> 状态：Normative 导航索引（已收敛为 4 份轻量基线，不含测试规范）
> 结构：`design-concepts/`（现行规范基线）与 `research/`（调研背景，不作现行规范）；测试文档与问题卡归 [`../test/`](../test/README.md)。

## 现行规范（`design-concepts/`）

| 文件 | 唯一口径（Owner） |
| --- | --- |
| [1-整体架构与分层契约.md](design-concepts/1-整体架构与分层契约.md) | 三层架构、单向依赖、核心数据流、`GLTv_*` 全局状态归属、命名与装配边界 |
| [2-前端UI与交互契约.md](design-concepts/2-前端UI与交互契约.md) | 配置窗口三页控件与配置绑定、路径与 Hint 合同、CMD 三模式真值表、窗口生命周期与 CIW 菜单契约 |
| [3-后端接口与持久化格式.md](design-concepts/3-后端接口与持久化格式.md) | 后端无状态契约、6 组能力边界、返回元组约定、S-expression 配置 Schema 与日志轮转合同 |
| [4-公开API与插件扩展规范.md](design-concepts/4-公开API与插件扩展规范.md) | `GLT_*` 公开 API、层次化菜单注册表、冲突裁决规则、`GLT_litePlugin` 契约与插件约定 |

## 调研文档（`research/`）

| 文件 | 内容 |
| --- | --- |
| [互动输入方式调研报告.md](research/互动输入方式调研报告.md) | HI 交互输入方式调研 |
| [GLT_buildPlugin_调研报告.md](research/GLT_buildPlugin_调研报告.md) | 轻量插件构建函数调研 |
| [GLT_挂载LayoutXL_SchematicXL_调研报告.md](research/GLT_挂载LayoutXL_SchematicXL_调研报告.md) | LayoutXL/SchematicXL 菜单挂载调研 |

## 使用约定

- **唯一口径**：每条契约仅在对应文档定义一次，跨文档通过相对链接引用，不重复抄写；详细实现以 `src/` 代码为准，测试策略以 `test/` 为准。
- **规范与调研边界**：`design-concepts/` 与 `research/` 冲突时，一律以 `design-concepts/` 为准。
- **团队权限**：规范维护、评审与销卡权限见 [GL_Tools开发团队Agent人员名单.md](../report/GL_Tools开发团队Agent人员名单.md)。
