# P-015：用户视角体验彻底收口（`SPEC-2026-12-17-r8`）

- **编号**：P-015
- **状态**：已关闭
- **当前责任人**：销卡侧
- **优先级**：P0
- **关联 Spec**：`SPEC-2026-12-17-r8`（`2-前端UI与交互契约.md` v1.6、`3-后端接口与持久化格式.md` v1.6、`4-公开API与插件扩展规范.md` v1.7）
- **开发铁律**：Day-1 全新干净设计、零历史兼容、减法优先——直接替换旧的反直觉逻辑与旧测试断言，不保留兼容分支。

---

## 1. 背景与目标

从真实 Virtuoso 用户与插件开发者视角全面审视 `SPEC` 与现行源码后，定位出 6 处把内部实现偷懒转嫁给用户的反直觉体验，已在 `SPEC-2026-12-17-r8` 一次性定案，本卡负责代码、文档与测试同步落盘。

---

## 2. 必须完成的 6 项改动

### 2.1 真正的 `Cancel`（开窗快照回滚 + `'cmd` 删文件延迟到 Submit）
- 打开配置窗口时（从磁盘重载/合并后），记录当前 `GLTv_config` 的深拷贝快照，并初始化窗口会话级待删物理文件列表（如 `pendingDeleteFiles = nil`）。
- CMD 页点击 `Remove` 删除 `'cmd` 类型预设时：仅从表单/草稿移除条目并将对应受管物理 `.il` 文件路径记入 `pendingDeleteFiles`，**不立即删除磁盘文件**。
- 点击窗口底部 **`OK` / `Apply`（Submit）** 成功后，统一执行 `pendingDeleteFiles` 物理删除并清空队列，同时更新开窗快照为已提交配置。
- 点击 **`Cancel` / 窗口关闭 `X`** 时：立即将 `GLTv_config` 恢复为开窗快照、清空 `pendingDeleteFiles`、不删任何磁盘 `.il` 文件，彻底消灭“假取消”与“幽灵预设”。

### 2.2 相对路径宽容归一化 + 非法路径 Submit 明拦（绝不静默丢弃输入）
- 路径文法（`u_path.il` / 前端校验）：去首尾空白后，除 `/`（绝对）与 `./`（相对）外，**允许普通相对路径**（如 `cache/`、`GLT.log`、`scripts/a.il`，只要不含 `..` 上溯段、非裸 `.`/`./`），内部自动规范化补全为 `./cache/`、`./GLT.log`、`./scripts/a.il`。
- 窗口级 Submit 校验 `Cache Dir` / `Log File` / `IL Save Path` 时：若存在空值或非法路径，**明确弹窗指出具体字段与原因并中止提交、留在窗口内供用户修改**（彻底废止“静默回退旧值然后关窗成功”的旧逻辑）。

### 2.3 Page 3 `IL Save Path` 所见即所得
- 命令模式点击 `Add` 时，直接读取并规范化当前 `IL Save Path` 框内路径作为 `.il` 落盘目录；若框内路径非法则明确拦截提示，不再无视框内新值偷偷写进旧目录。

### 2.4 Skill Management `status` 列三态真实反馈
- 将运行期加载状态从“只增不删二态”升级为三态：`"unloaded"`（未加载）、`"loaded"`（最近一次加载成功）、`"failed"`（最近一次 `Apply` / `Reload All` 加载失败），仍仅存运行期内存、不落盘；`Reload All` 失败的脚本在列表内立即显示 `"failed"`。

### 2.5 `GLT_addMenuItem` 的 `parent` 自动归一化与 `id` 前缀闭环
- `parent` 路径自动归一化：`""`/`nil`/`"/"` → 根；`"Tools"`、`"/Tools"`、`"/Tools/"` → `"/Tools/"`；仅拒绝包含空段（如 `"//"`）或纯空白段的非法路径。
- 显式传入自定义 `id` 时：若未以 `"GLT_Menu_ext_"` 开头，自动补全前缀 `"GLT_Menu_ext_"` 并在 `(t "" finalId)` 中返回最终 `id`，保证任何注册成功的节点均可被 `GLT_removeMenuItem(finalId)` 正常注销（彻底消灭“能加不能删”的孤儿节点）。

### 2.6 `GLT_debugOn()` / `GLT_debugOff()` 会话态不被开窗覆盖
- 重开配置窗口从磁盘重载配置时，保留当前会话的 `GLT_debug` 开关状态（与 `cmdPresets` 运行期字段类似），不再因为用户“仅仅打开看一眼配置窗”就把刚开启的调试日志悄悄覆盖回 `nil`。

---

## 3. 验收标准

1. `python3 tools/check_spec.py` 通过（`SPEC-2026-12-17-r8`）；`python3 tools/ftp/lint.py src` 与 `test/tb` 均 **0 告警**。
2. 同步更新相关 TB（删除旧“假取消 / 静默回退 / 强双斜杠 / 仅二态 / 孤儿 id”旧断言，替换为 `r8` 6 项新契约验证），全量 20 个 TB 模块 **0 FAIL**。
3. 同步更新 `README.md` 与 `report/` 手册中涉及上述 6 项行为的描述，重新生成 `release/GL_Tools.il`。
4. 在 `P-013` 人类点击实机验收中顺带验证这 6 项改动在真实 GUI 下的顺畅度（`Cancel` 真正回滚、输错路径拦住提示、普通相对路径自动补全、`Reload All` 失败标 `"failed"`、`IL Save Path` 所见即所得）。

---

## 4. 流转记录

- **2026-12-17（总指挥 / Spec 设计）**：随 `C004`（`SPEC-2026-12-17-r8`）建卡指派 `主设计`；完成后交 `主测试` 回归与 `P-013` 实机验收，再由 `销卡侧` 归档。
- **2026-12-17（主设计）**：六项改动实现完成，与 P-014 合并交付：
  - `f_window_lifecycle.il` / `f_globals.il`：打开窗口记录 `GLTv_configSnapshot` 深拷贝并清空 `GLTv_pendingDeleteFiles`；Cancel/X 恢复快照且不删文件；Submit 成功后才批量删除 `'cmd` 待删队列并刷新快照；窗口启用 `?unmapAfterCB t`，校验失败用 `hiSetCallbackStatus(form nil)` 留在窗口、成功才允许关闭；`GLT_debug` 通过 `GLTf_mergeDiskConfig` 保留会话态，空磁盘配置也保留 debug 状态。
  - `u_path.il`：路径文法支持 `./` 与普通相对路径（自动补 `./`），新增 `GLTi_pathNormalize*`；`GLTi_pathToAbsolute` 支持普通相对路径。Submit 对 Cache Dir / Log File / IL Save Path 逐项校验，空/非法弹窗指明字段与原因并中止；字段 blur 不再静默回退。
  - `f_cmd_management.il` / `b_cmd.il`：命令模式 Add 直接读取当前 `IL Save Path` 框并规范化，非法拦截；Remove 的 `'cmd` 文件进入待删队列而非立即删除。
  - `f_skill_management.il` / `f_globals.il`：`failedPaths` 运行期索引与 `unloaded/loaded/failed` 三态；Apply / Reload All / Submit 加载后更新，Reload All 失败立即标 `failed`。
  - `f_ext_interface.il`：`parent` 支持 `""`/nil/`/`/无斜杠/缺尾斜杠自动归一化，仅拒绝空段与纯空白段；显式 `id` 自动补 `GLT_Menu_ext_` 前缀并返回最终 id。
  - 同步更新 README、用户手册、第三方插件开发指南、轻量化插件开发指南至 r8；同步更新 u_path/f_basic/f_skill/f_cmd/f_window/f_ext/litePlugin 相关 TB 旧断言并补 r8 用例。
  - 验证：20 个 TB 模块 **1711 PASS / 0 FAIL**（25 个预期 CIW 错误）；`tools/ftp/lint.py src` 与 `test/tb` 0 issues；`tools/check_spec.py` 通过。最终 `release/GL_Tools.il` 已与 P-013/P-014 修复合并重编，待主测试在 r8 release 上一次性完成 P-013/P-014/P-015 复验。
- **2026-12-17（C005 主设计审查修复，并入 P-015）**：
  - `GLTf_submitCB` 删除 `GLTv_pendingDeleteFiles` 前按 `GLTv_config.cmdPresets` 比对 `GLTi_pathToAbsolute(path)`，仍被任一预设引用则跳过删除；`f_cmd_management.il` 新增 `GLTf_cmdPresetPathReferenced` / `GLTf_cmdPrunePendingDeleteFiles`，命令模式 Add 成功后同步移除已重新引用的待删路径。
  - `GLTf_registerNode` 对显式 `id` 先 trim 再校验非空；`""` / 纯空白返回 `(nil "id must be a non-empty string" nil)` 且不写注册表。
  - `GLTf_cancelCB` 恢复快照时改为 `GLTf_mergeDiskConfig(GLTi_deepCopy(GLTv_configSnapshot) GLTv_config)`，保留开窗期间外部 `GLT_debugOn/Off` 与 CMD `executionCount`，同时回滚窗口草稿；`GLTf_openConfigForm` 在窗口已显示时仅 `hiDisplayForm` 返回，不重载清空未提交编辑。
  - 新增 3 组单测：Remove→命令模式 Add 同名→Submit 保留新文件与内容；空/纯空白显式 id 拒绝且不入注册表；开窗期间 `GLT_debugOn()` + 草稿预设后 Cancel，debug 与外部计数保留、草稿回滚。另补 Submit 无效路径拦截与待删队列执行覆盖。
  - 验证：20 个 TB 模块 **1728 PASS / 0 FAIL**（25 个预期 CIW 错误）；`tools/ftp/lint.py src` / `test/tb` 0 issues；`tools/check_spec.py` 通过；最终 r8 `release/GL_Tools.il` 已重编并同步测试环境。
- **2026-12-17（主测试最终复验，最终 r8 release `a5dc4aaa56b165e47498f0d5fcb9eff0cfcd103f86ef8536b4310a23d3df3efb`）**：在 P-013 IC618 S1～S8 中实机确认 r8 六项改动及 C005 边界修复：真 Cancel（草稿回滚且保留外部 `GLT_debugOn()`）、重复开窗不重载未提交编辑、非法路径弹窗拦截、普通相对路径自动补全、`Reload All` 失败标 `failed`、`IL Save Path` 所见即所得、Remove→同名 Add→Submit 保留新文件、Remove→Cancel 不删 pending cmd 文件；空/纯空白 id 拒绝与外部 executionCount 保留由全量 TB 覆盖。全量 20 TB **1728 PASS / 0 FAIL**，lint 0，check_spec PASS。转 `销卡侧`。

## 5. 销卡记录（销卡侧 · 2026-12-17）

**复核结论：通过，准予销卡归档。**

1. **规范**：`SPEC-2026-12-17-r8` 已同步 6 项用户视角收口（当前 doc2 v1.6 / doc3 v1.6 / doc4 v1.7）；`check_spec.py` PASS。
2. **实现**：`f_window_lifecycle.il` 的开窗快照、待删物理文件队列、`hiSetCallbackStatus` 留窗与 `GLT_debug` 会话态保留；`u_path.il` 普通相对路径归一化；`f_cmd_management.il` / `b_cmd.il` 即时读取 `IL Save Path` 与待删队列；`f_skill_management.il` `failedPaths` 三态；`f_ext_interface.il` `parent` 归一化与显式 `id` 前缀补全均已落地。
3. **测试与实机**：当前 20 模块日志 **1728 PASS / 0 FAIL**；P-013 S1～S4 在最终 r8 release 上确认真 Cancel、重复开窗不重载未提交编辑、非法路径弹窗拦截、普通相对路径自动补全、`Reload All` 失败 `failed`、`IL Save Path` 所见即所得、Remove→同名 Add→Submit 保留新文件及 Remove→Cancel 不删文件；C005 的空/纯空白 `id` 拒绝与外部 `executionCount` 保留由全量 TB 覆盖。
4. **文档**：`README.md`、用户手册、第三方插件开发指南、轻量化插件开发指南已同步 r8 六项行为；`lint.py` 0 告警。
5. **归档**：卡片移入 `test/bugs/已关闭/`，`test/bugs/README.md` 当前卡索引已同步。
