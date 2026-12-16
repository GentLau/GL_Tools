# GL_Tools Spec

> 日期：2026-12-16
> 结构：`design-concepts/` 与 `research/`；不设 `demo/` 目录。

## 目录

### design-concepts

| 文件 | 内容 |
| --- | --- |
| [h_01_UI_design.md](design-concepts/h_01_UI_design.md) | 配置窗口 UI 设计 |
| [h_02_backend_design.md](design-concepts/h_02_backend_design.md) | 后端接口设计 |
| [h_补充_add_button_execution_paths.md](design-concepts/h_补充_add_button_execution_paths.md) | CMD Add 执行路径补充设计 |
| [l_03_module_matrix.md](design-concepts/l_03_module_matrix.md) | 模块矩阵与依赖 |
| [l_06_workflows.md](design-concepts/l_06_workflows.md) | 用户操作流程 |
| [m_04_function_spec.md](design-concepts/m_04_function_spec.md) | 前端函数定义 |
| [m_05_function_spec.md](design-concepts/m_05_function_spec.md) | 后端函数定义 |
| [m_06_interface_spec.md](design-concepts/m_06_interface_spec.md) | 对外接口定义 |
| [插件接口开发.md](design-concepts/插件接口开发.md) | 第三方菜单与插件接口设计 |
| [轻量化注册方式设计方案.md](design-concepts/轻量化注册方式设计方案.md) | 轻量化插件注册方案 |
| [统一注册节点函数设计方案.md](design-concepts/统一注册节点函数设计方案.md) | 统一注册节点函数方案 |

### research

| 文件 | 内容 |
| --- | --- |
| [互动输入方式调研报告.md](research/互动输入方式调研报告.md) | HI 交互输入方式调研 |
| [GLT_buildPlugin_调研报告.md](research/GLT_buildPlugin_调研报告.md) | 轻量插件构建函数调研 |
| [GLT_挂载LayoutXL_SchematicXL_调研报告.md](research/GLT_挂载LayoutXL_SchematicXL_调研报告.md) | LayoutXL/SchematicXL 菜单挂载调研 |

## 使用约定

- `design-concepts/` 保存设计、规范和实现约束；`research/` 保存调研背景与证据。
- 两者冲突时，以 `design-concepts/` 中的现行设计为准；`research/` 不作为现行规范。
- 当前文件是既有设计的归档与收敛起点；后续整理的目标是把规范收敛为轻量、可评审的文档，详细实现由代码与测试承担。
- 规范、流程与团队协作的权限边界见 [GL_Tools开发团队Agent人员名单.md](../report/GL_Tools开发团队Agent人员名单.md)。
