# GL_Tools Spec

- **Release ID**：`SPEC-2026-12-16-r2`
- **日期**：2026-12-16
- **Normative 内容哈希**：`bd0453cd51ad8cc744a01d82a799908751b47b5e1376e3a050010db2eb3cdb83`

> 状态：Normative 导航索引（已收敛为 4 份纯设计概念基线，不含测试规范）
> 结构：`design-concepts/`（现行规范基线）与 `research/`（调研背景，不作现行规范）；测试文档与问题卡归 [`../test/`](../test/README.md)。
>
> 基线变更历史见 `git log -- spec/`；各 Normative 文档自身文件头的 `> 版本 / 日期 / Supersedes` 是唯一版本源（不在本文重复维护 Manifest）。修改 Normative 文档后执行 `python tools/check_spec.py --update`（升基线加 `--bump`）自动同步上方基线哈希并完成全量校验。

## 0. 版本治理（替代“文件修改时间优先”）

本目录不用文件 mtime 判优先级。冲突消解遵循以下确定性规则：

1. **Normative（唯一规范源）**：仅下节表中标为 Normative 的 4 份文件是正式规范，每个主题只有一个 owner；
2. **Research（仅作背景）**：`research/` 不作现行规范；
3. 主题冲突时只认其 Normative owner；其余副本若与 owner 不一致，一律以 owner 为准；
4. 各 Normative 文档变更须在自身文件头递增 `版本` 并记录 `Supersedes`；基线哈希由 `tools/check_spec.py` 按 4 份 Normative 文件（相对 `spec/` 排序、LF 归一化）聚合 SHA-256 校验；
5. **非 owner 不得复制完整定义**：只有一句摘要 + 链接；完整算法/枚举/状态机/矩阵只允许出现在唯一 owner 中（见下节 owner 表）；
6. **行为契约与实现边界**：本目录 4 份 Normative 文档定义系统对外与跨层行为契约；未在规范中锁定的内部实现细节（如内部函数名、具体变量名、控件像素坐标）以 `src/` 现行代码为准；若 `src/` 与 Normative 行为契约冲突，通过问题卡交由 `spec设计` 与 `主设计` 裁决收口；
7. 旧版 11 份草稿已 superseded，待 P-001 复审通过后统一清理，不纳入基线、不作现行规范。

## 现行规范（`design-concepts/`）

| 文件 | 唯一口径（Owner） |
| --- | --- |
| [1-整体架构与分层契约.md](design-concepts/1-整体架构与分层契约.md) | 三层架构、单向依赖、启动装配与核心数据流、四类概念状态域、命名空间隔离与纯设计边界 |
| [2-前端UI与交互契约.md](design-concepts/2-前端UI与交互契约.md) | 配置窗口三页信息架构与配置绑定、实机视觉基线、路径与 Hint 合同、CMD 三模式真值表、窗口生命周期与 CIW 菜单契约 |
| [3-后端接口与持久化格式.md](design-concepts/3-后端接口与持久化格式.md) | 后端无状态与异常收敛契约、6 组能力边界、统一返回元组、S-expression 配置 Schema、路径合并与日志轮转合同 |
| [4-公开API与插件扩展规范.md](design-concepts/4-公开API与插件扩展规范.md) | `GLT_*` 公开 API、层次化菜单注册表（方案 B 定案）、冲突裁决规则、`GLT_litePlugin` 契约与插件开发约定 |

## 调研文档（`research/`）

| 文件 | 内容 |
| --- | --- |
| [互动输入方式调研报告.md](research/互动输入方式调研报告.md) | HI 交互输入方式调研 |
| [GLT_buildPlugin_调研报告.md](research/GLT_buildPlugin_调研报告.md) | 轻量插件构建函数调研 |
| [GLT_挂载LayoutXL_SchematicXL_调研报告.md](research/GLT_挂载LayoutXL_SchematicXL_调研报告.md) | LayoutXL/SchematicXL 菜单挂载调研 |

## 使用约定

- **唯一口径**：每条契约仅在对应文档定义一次，跨文档通过相对链接引用，不重复抄写；测试策略与用例归属 [`../test/`](../test/README.md)。
- **规范与调研边界**：`design-concepts/` 与 `research/` 冲突时，一律以 `design-concepts/` 为准。
- **团队权限**：规范维护、评审与销卡权限见 [GL_Tools开发团队Agent人员名单.md](../report/GL_Tools开发团队Agent人员名单.md)。
