# P-028 · Setup Manager Target 失焦后不自动保存

| 字段 | 值 |
| --- | --- |
| 级别 | P2 |
| 归属 | 主设计 |
| 当前责任人 | 主设计 |
| 状态 | 待修复 |
| 位置 | `src/builtin_plugins/GLT_setup_manager.il`（`smTarget` / `GLT_setupMgr_autoSaveCB`） |
| 首报 | 2026-12-30 |
| 最近更新 | 2026-12-30 |

## 现象

Manage 中手动修改 Target `vbgl.il` 路径后，按 Tab、Enter 或点击同窗体其他字段让输入框失焦，路径已经显示在输入框内，但没有触发自动保存。`GLT_registry.dat` 中 `setup_manager/config` 的 `vbgl_path` 仍是旧值，底部状态也不显示 `saved` 或 `invalid target`；只有之后执行 Add 等会全量保存的操作，才把新路径一并写入。只改 Target 就关闭窗口会丢失该修改。

## 复现步骤

1. 在 IC618 真实 GUI（Xvfb + openbox + xdotool）打开 Setup Manager，已有合法的 Target 和候选配置。
2. 在 Manage 将 Target 输入框替换为另一个已存在的 `vbgl.il` 路径（例如 `/tmp/glt-e2e4/alt/vbgl.il`）。
3. 按 Tab、Enter，或点击 `new id` 输入框使 Target 失焦。
4. 检查界面状态与磁盘 `GLT_registry.dat` 的 `vbgl_path`。
5. 作为对照，再点一次 Add 触发保存，复查路径。

## 证据

- 当前代码在创建字段后才赋值（约 L1415-L1421）：

  ```lisp
  tgt = hiCreateFileSelectorField(
    ?name 'smTarget
    ?mode 'existingFile
    ?prompt "vbgl.il"
    ?value GLT_setupMgr_vbglPath
    ?editable t)
  tgt->callback = 'GLT_setupMgr_autoSaveCB
  ```

- 真机把 Target 改为另一个已存在的 `vbgl.il` 并点击其他字段后，CIW 中 `smTarget->callback` 读回为 `GLT_setupMgr_autoSaveCB`，但 `GLT_registry.dat` 仍保留旧 `vbgl_path`，底部状态仍停留在上一条 `added ...`。
- 点击 Add 触发全量保存后，新路径才落盘。
- 主仓 `tools/autoload/GLT_setup_manager.il` 已按“创建时传入 `?callback`”方向验证：失焦即保存；非法路径会显示错误且不覆盖旧存储，供修复参考。

## 根因与修复方向

- `?callback` 在 `hiCreateFileSelectorField` 返回句柄之后才通过 `tgt->callback = ...` 赋值；IC618 中该文件选择器在失焦时没有调用这个后置回调。
- 建议在 `hiCreateFileSelectorField(...)` 调用中直接传入 `?callback 'GLT_setupMgr_autoSaveCB`，并删除后置的 `tgt->callback = ...`。
- 不涉及平台 spec 变更；需补充“失焦保存”和“非法目标不覆盖旧值”的回归与文档结论。

## 验收清单

- [ ] 修改 Target 后按 Tab、Enter 或点击其他字段即可写入 `setup_manager/config.vbgl_path`，底部状态可见。
- [ ] 非法/不存在 Target 不会覆盖旧 `vbgl_path`，并显示校验错误。
- [ ] 只改 Target 后关闭并重开窗口、或重启 CIW，路径保持。
- [ ] 回归测试与文档同步结论已注明。

## 流转记录

- 2026-12-30（总指挥 / C017）：归属插件提供方 `virtuoso-bridge-GL` 维护，等待上游给出新版 `GLT_setup_manager.il` 后直接替换并重编；本卡移入 `待观察/`，不阻塞 GL_Tools 核心发版。
