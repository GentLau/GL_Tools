# GL_Tools 测试目录

> 本目录承接测试平台、测试流程与问题跟踪。

## 目录结构

| 路径 | 内容 |
| --- | --- |
| `tb/` | SKILL 测试文件（原仓库根 `tb/`），含 `nanotest/` 与 `plugins/` |
| `docs/` | 测试流程与测试依赖说明 |
| `bugs/` | Bug 卡（`未关闭/`、`待观察/`、`已关闭/`） |

## 运行

- 构建 release：`python tools/wsl/build.py`
- 部署并运行 20 个主测试：`.\tools\wsl\_run20.ps1`
- 测试文件中的 `GLT_tb_envRoot` 指向 Virtuoso/WSL 侧的 `GLT_env` 环境；该环境的测试目录仍为 `GLT_env/tb/`，与仓库内的 `test/tb/` 是“源文件与实际运行环境”的关系。

## 问题记录

新增或复现问题按 [`bugs/README.md`](bugs/README.md) 建卡、写证据和流转；最终关闭只能由销卡侧执行。
