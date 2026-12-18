# GL_Tools

> Cadence Virtuoso SKILL 脚本管理与命令执行工具集  
> 版本：V0.94Beta | 更新：2026-12-18（对齐 SPEC-2026-12-18-r9）

---

## 概述

**GL_Tools** 是面向 Cadence Virtuoso IC 平台的 SKILL 工具集，直接集成到 CIW 菜单栏中，提供统一的脚本管理、命令预设与快捷执行能力。

- 🗂️ **集中管理 SKILL 脚本**：配置源目录、扫描 `.il`/`.ils` 文件、按需启用/禁用、一键加载
- ⚡ **命令预设系统**：将常用路径或 SKILL 表达式封装为命名 CMD，支持单文件、批量文件、表达式三种模式
- 📋 **CIW 菜单快速执行**：启用的 CMD 自动出现在菜单栏，一键执行并跟踪计数与文件变更
- 📝 **完整日志系统**：同时输出到 CIW 与文件，自动轮转防止日志膨胀
- 💾 **通用 KV 配置**：主配置与插件数据表采用统一的 S-expression KV 引擎，未知键原样保留；插件数据通过 `GLT_reg*` 与 `GLT_getCacheDir()` 独立存取
- 🧭 **用户优先交互**：Cancel 真回滚、路径非法 Submit 明拦、脚本状态三态反馈、插件 parent/id 自动归一化；路径统一交由 CIW 原生解析

---

## 环境要求

| 项目 | 说明 |
|------|------|
| 平台 | Cadence Virtuoso IC6.1.8+ |
| 依赖 | CIW 标准 SKILL UI 函数（`hiCreatePulldownMenu` 等） |
| 发布文件 | `release/GL_Tools.il`（单文件装配体） |

---

## 快速开始

1. 将 `release/GL_Tools.il` 放到 Virtuoso 可访问路径
2. 在 CIW 中输入：

```lisp
loadi("/path/to/GL_Tools.il")
GLT_init()
```

零参 `GLT_init()` 默认使用 `./GLT_config.dat`，路径统一交由 CIW 原生解析；也可以显式传入配置文件路径（如 `GLT_init("/path/to/GLT_config.dat")`）。

也可以将上述两行加入 `~/.cdsinit`，随 Virtuoso 启动自动加载。

初始化成功后 CIW 打印：
```
GL_Tools initialized
```

---

## 项目结构

```
GL_Tools/
├── README.md                  # 本文件
├── .gitignore
├── release/
│   └── GL_Tools.il            # ★ 装配体单文件
├── src/
│   ├── loader.il              # 快速启动脚本（零参 GLT_init）
│   ├── frontend/              # UI 前端（菜单、窗口、配置、扩展接口）
│   │   ├── f_bootstrap.il
│   │   ├── f_basic_config.il
│   │   ├── f_globals.il
│   │   ├── f_skill_management.il
│   │   ├── f_cmd_management.il
│   │   ├── f_menu.il
│   │   ├── f_widget_wrappers.il
│   │   ├── f_ext_interface.il
│   │   ├── f_lite_plugin.il
│   │   ├── f_plugin_storage.il
│   │   └── f_window_lifecycle.il
│   ├── backend/               # 业务后端（文件IO、通用 KV 持久化、脚本、CMD、日志）
│   │   ├── b_file_io.il
│   │   ├── b_log.il
│   │   ├── b_cmd.il
│   │   ├── b_script.il
│   │   └── b_persistence.il   # 通用 S-expression KV 引擎
│   ├── utils/                 # 工具函数（字符串、路径、关联表）
│   │   ├── u_path.il
│   │   ├── u_string.il
│   │   └── u_list_assoc.il
│   └── plugins/               # 内置示例插件
│       ├── GLT_extract_connectivity.il
│       ├── GLT_debug_tools.il
│       └── GLT_lib_swap.il
├── test/
│   ├── tb/                    # SKILL 测试平台
│   ├── docs/                  # 测试流程与依赖矩阵
│   └── bugs/                  # Bug 卡：未关闭/待观察/已关闭
├── spec/
│   ├── README.md              # 规范目录索引
│   ├── design-concepts/       # 设计、规范与实现约束
│   └── research/              # 调研与证据
├── report/                    # 报告与手册
│   ├── GL_Tools_用户手册_V0.9Beta.md
│   ├── CHANGELOG.md
│   ├── V0.9Beta用户测试问题记录.md
│   └── ...
├── tools/                     # 辅助脚本
│   ├── check_spec.py          # Spec 基线检查
│   ├── release.py             # 版本更新/发布（调用 build.py）
│   ├── ftp/                   # lint.py / parens.py / sync.py
│   └── wsl/                   # build.py 单一装配源与批量测试运行脚本
└── ref/                       # 参考文档
    ├── sklangref/             # SKILL 语言参考手册 (HTML)
    └── skuiref/               # SKILL UI 参考手册
```

---

## 使用文档

详细操作说明请参阅 [GL_Tools 用户手册 (V0.9Beta)](report/GL_Tools_用户手册_V0.9Beta.md)。

- 规范与调研目录：[spec/README.md](spec/README.md)
- 测试与 Bug 卡：[test/README.md](test/README.md)、[test/bugs/README.md](test/bugs/README.md)
- Agent 岗位与权限：[GL_Tools开发团队Agent人员名单](report/GL_Tools开发团队Agent人员名单.md)

---

## License

Private — 内部使用
