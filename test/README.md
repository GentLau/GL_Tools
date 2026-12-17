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
- 部署并运行主测试（当前 20 个模块，清单见 `tools/wsl/_run20_ssh.sh` 的 `TBS`，含拆分后的 litePlugin/插件存储与内置插件 TB）：`.\tools\wsl\_run20.ps1`
- SSH 部署并运行主测试（不依赖 `wsl.exe` / `\\wsl$`）：`.\tools\wsl\_run20_ssh.ps1`
  - 远端使用 `ssh wsl-gent`，环境根目录 `/share/jtliu/GLT_env`，日志 `/share/jtliu/logs_v20`
  - `virtuoso -nographE` 仍需要 X display，`_run20_ssh.sh` 会自动探测 `127.0.0.1:150-159` 上的 Xvfb；默认并发 5，可用 `-Parallel` 调整
  - 注意：`~/.cdsinit` 中若有失效的 `virtuoso-bridge` 加载项，每个日志会多出一条与 GL_Tools 无关的 `*Error* load: can't access file`，统计 `ERR` 时需辨别
- 测试文件中的 `GLT_tb_envRoot` 指向 Virtuoso/WSL 侧的 `GLT_env` 环境；该环境的测试目录仍为 `GLT_env/tb/`，与仓库内的 `test/tb/` 是“源文件与实际运行环境”的关系。

## 问题记录

新增或复现问题按 [`bugs/README.md`](bugs/README.md) 建卡、写证据和流转；最终关闭只能由销卡侧执行。
