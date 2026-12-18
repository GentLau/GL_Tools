# P-020：彻底抛弃自解析路径，统一交由 CIW 原生解析（`SPEC-2026-12-18-r9`）

- **编号**：P-020
- **状态**：已关闭
- **当前责任人**：销卡侧
- **优先级**：P0
- **关联 Spec**：`SPEC-2026-12-18-r9`（`1-整体架构与分层契约.md` v1.6、`2-前端UI与交互契约.md` v1.7、`3-后端接口与持久化格式.md` v1.7、`4-公开API与插件扩展规范.md` v1.8）
- **开发铁律**：Day-1 干净减法设计、零历史兼容——彻底删除自造的“相对 cfg 目录解析”逻辑与旧测试断言，不保留兼容开关。

---

## 1. 背景与目标

历史设计曾规定所有 `./` 相对路径以 `GLT_config.dat` 所在目录为基准，并在 `u_path.il` / `b_persistence.il` 中自写了一套路径解析、强制 `./` 补全与 `..` 上溯禁令。从真实 IC 工程师视角看，这既违背 Virtuoso/Linux 下 `./` 指向 CIW 当前工作目录的直觉，又会在“家目录/共享目录放统一 cfg、不同工程目录启动 Virtuoso”的场景下引发日志/缓存/脚本路径错位甚至只读报错。

`SPEC-2026-12-18-r9` 已决定**彻底抛弃工具自解析路径，所有路径统一交由宿主 CIW 原生解析**。

---

## 2. 必须完成的减法与改动

### 2.1 `src/utils/u_path.il` 大瘦身（删除自解析与人造禁令）
- **彻底删除**以 `GLTv_bootstrap.configFilePath` 目录重算相对路径的逻辑（`GLTi_pathToAbsolute` 的 cfg 锚定逻辑、`GLTi_pathResolveFrom` 等），消除 Backend/Utils 对 `GLTv_bootstrap` 的第二处全局读取例外；
- **放开合理路径形态**：去掉对 `..`、`../`、`~/`、环境变量路径的人造拦截，不再强行给相对路径补 `./` 前缀；
- 路径基本校验收敛为最小形态守卫：
  - `GLTi_pathNormalizeDir(path)`：去首尾空白后非空，确保尾随 `/`；
  - `GLTi_pathNormalizeFile(path)`：去首尾空白后非空，且不以 `/` 结尾；
- 需要规范化路径以做**身份比对/去重**（如 `loadedPaths` / `failedPaths`、脚本去重、排除工具自身、CMD 待删路径比对）或返回绝对目录（`GLT_getCacheDir()`）时，统一直接调用宿主 CIW 原生 `simplifyFilename(path)`（不自造解析器）。

### 2.2 清理各层旧锚定代码
- **`src/backend/b_persistence.il`**：删除 `GLTi_configCachePath`；`GLTi_dataRegistryPath(configFilePath)` 仅基于 `configFilePath` 的父目录拼接 `GLT_registry.dat`（当无父目录时直接 `"GLT_registry.dat"` 或 `"./GLT_registry.dat"`，由 CIW 原生解析）。
- **`src/frontend/f_bootstrap.il`**：`GLT_init(@optional configFilePath loaderFilePath)` 省略/`nil`/空串时默认 `"./GLT_config.dat"`，直接交由 CIW 原生解析，不再手拼 `getWorkingDir()` 强制固化。
- **`src/frontend/f_plugin_storage.il`**：`GLT_getCacheDir()` 直接用 CIW 原生 `simplifyFilename(cacheDir)` 规范化并保证尾随 `/`，自动递归创建后返回。
- **`src/frontend/f_basic_config.il` / `f_cmd_management.il` / `f_window_lifecycle.il` / `b_cmd.il` / `b_log.il` / `b_script.il`**：所有文件读写、目录扫描、脚本加载均直接把路径原串（或 `simplifyFilename`）交给 CIW 原生函数，不再先转 cfg 相对基准；CMD 单行/多行文件行判定改为“去首尾空白后非空、不含空白、不以 `/` 结尾且以 `.il`/`.ils` 结尾”。

### 2.3 文档、测试与发布产物同步
- 更新 `README.md` 与 `report/` 全部手册（彻底删掉“相对 cfg 目录解析 / 禁止 `..`”过时描述，改为“路径统一交由 CIW 原生解析，支持 `./`、`../`、`~/` 与绝对路径”）；
- 更新 `test/tb/`（`u_path_tb.il`、`f_bootstrap_tb.il`、`b_persistence_tb.il`、`f_basic_config_tb.il`、`f_cmd_management_tb.il`、`f_window_lifecycle_tb.il`、`f_plugin_storage_tb.il` 等）：
  - 删除旧“相对 cfg 锚定 / 切 cwd 不漂移 / 拒绝 `../`”断言；
  - 补充 CIW 原生解析测试：普通相对路径、`./`、`../`、`~/`、绝对路径均正常工作；`GLT_getCacheDir()` 经 CIW 原生 `simplifyFilename` 返回规范绝对路径；脚本去重与待删路径比对在 `./a.il` 与 `a.il` 混用时仍能正确识别为同一文件。
- 重新生成 `release/GL_Tools.il`。

---

## 3. 验收标准

1. `python3 tools/check_spec.py` 通过（`SPEC-2026-12-18-r9`）；`python3 tools/ftp/lint.py src` 与 `test/tb` 均 **0 告警**。
2. `src/` 中零残留自造“相对 cfg 目录重算相对路径”代码（`GLTi_configCachePath`、`GLTi_pathResolveFrom` 等已彻底删除），Backend/Utils 不再读取 `GLTv_bootstrap.configFilePath`。
3. 全部 20 个 TB 模块回归 **0 FAIL**；在 IC618 实机加载新版 `release/GL_Tools.il` 完成核心路径场景冒烟（零参 `GLT_init()`、`cache/` / `../` 相对路径、配置保存、Skill 加载、CMD 执行与 `GLT_getCacheDir()` 均 0 应用层错误）。

---

## 4. 流转记录

- **2026-12-17（总指挥 / Spec 设计）**：随 `C006`（`SPEC-2026-12-18-r9`）建卡指派 `主设计`；实现并重编 `release/GL_Tools.il` 后交 `主测试` 回归与 IC618 实机复验，再由 `销卡侧` 归档。
- **2026-12-18（主设计）**：r9 原生路径改造完成并交 `主测试`：
  - `u_path.il` 大瘦身：删除 `GLTi_pathToAbsolute`、`GLTi_pathResolveFrom`、`GLTi_pathIsValid`、通用 `GLTi_pathNormalize`；仅保留 `NormalizeDir`/`NormalizeFile` 最小形态守卫、文件名/父目录工具与 `GLTi_pathSame`（直接调用 `simplifyFilename` 做身份比对）。允许普通相对路径、`./`、`../`、`~/`、环境变量路径，不再强制补 `./` 或禁止上溯。
  - 删除 `b_persistence.GLTi_configCachePath`；`GLTi_dataRegistryPath` 基于配置路径父目录拼接（无父目录时输出 `GLT_registry.dat`）；`GLTi_kvLoad`/`GLTi_kvSave` 使用原生 `simplifyFilename` 进行 I/O。`b_file_io`、`b_log`、`b_script`、`b_cmd`、`f_basic_config`、`f_cmd_management`、`f_skill_management`、`f_window_lifecycle`、`f_plugin_storage` 全部改用 CIW 原生路径解析或在身份比对处使用 `simplifyFilename`；Backend/Utils 已无 `GLTv_bootstrap` 读取。
  - `GLT_init` 缺省配置路径改为 `"./GLT_config.dat"`（省略/nil/空串），不再调用 `getWorkingDir()` 强制固化；`GLT_getCacheDir()` 使用 `simplifyFilename(cacheDir)` 返回规范绝对目录。
  - README、用户手册、第三方插件开发指南、轻量化插件开发指南同步 r9 原生路径语义；TB 删除旧“相对 cfg 锚定 / cwd 冻结 / 禁止 `..`”断言，补充普通相对路径、`./`、`../`、`~/`、环境变量、绝对路径、原生身份去重与待删路径比对用例。
  - 验证：20 个 TB 模块 **1723 PASS / 0 FAIL**（25 个预期 CIW 错误）；`tools/ftp/lint.py src` / `test/tb` 0 issues；`tools/check_spec.py` 通过；最终 r9 `release/GL_Tools.il` 已重编并同步。Release 冒烟确认 `GLT_init("cfg/GLT_config.dat")` 保留原始路径、`GLT_getCacheDir()` 经 `simplifyFilename` 返回绝对目录，`../cache` / `~/GLT.log` 等路径通过最小守卫。

## 5. 主测试最终复验记录（2026-12-18，r9）

### 5.1 静态与回归

- **最终产物**：`release/GL_Tools.il` 与源码重编一致，19 文件装配，SHA256 `8c5b7534040bdf826eefb01bb375e54099170bc80ce6727c0ba2119093c91412`；测试环境 release 哈希一致。
- **静态残留**：`src/` 中 `GLTi_configCachePath`、`GLTi_pathResolveFrom`、`GLTi_pathToAbsolute`、`GLTi_pathIsValid`、`GLTi_pathNormalize` 均无残留；`src/backend`、`src/utils` 对 `GLTv_bootstrap` / `configFilePath` 无读取。
- **lint/规范**：`python tools/ftp/lint.py src` 23 文件 0 issues；`python tools/ftp/lint.py test/tb` 24 文件 0 issues；`python tools/check_spec.py` PASS（`SPEC-2026-12-18-r9`）。
- **全量 TB**：20 模块 **1723 PASS / 0 FAIL**（25 个预期 CIW 错误：20 环境 + `b_script` 4 故意坏脚本 + `b_cmd` 1 故意语法错误）。

### 5.2 IC618 实机核心路径冒烟

- 环境：IC618 `6.1.8-64b`，Xvfb `127.0.0.1:169`（1400×1000×24）+ openbox；在 `/tmp/p020/IC618/work` 启动 CIW，真实键盘加载 `release/GL_Tools.il` 并执行零参 `GLT_init()`。
- **零参初始化**：`GLTv_bootstrap.configFilePath="./GLT_config.dat"`，保留原生相对路径而未固化绝对路径；`GLT_init()` 返回 t。
- **Skill 加载**：配置中的相对脚本 `skills/p020_skill.il` 由初始化加载，日志出现 `P020_SKILL_LOADED`。
- **`cache/` 相对路径**：配置 `cacheDir="cache/"`；`GLT_getCacheDir()` 经 CIW 原生 `simplifyFilename` 返回 `/tmp/p020/IC618/work/cache/`，目录自动创建。
- **`../` 相对路径**：配置 `logFilePath="../GLT.log"`；日志实际写入父目录 `/tmp/p020/IC618/GLT.log`（含 `Scripts loaded`、`GL_Tools initialized`、`Submit completed`），未按 cfg 目录重算。
- **配置保存**：鼠标打开配置窗，显示 Config File `./GLT_config.dat`、Cache Dir `cache/`、Log File `../GLT.log`；将 `Max Log Lines` 从 500 改为 600 并点击 `OK`，磁盘配置保留相对路径且 `maxLogLines=600`；窗口正常关闭。
- **CMD 执行**：配置预置相对命令路径 `cmds/p020_cmd.il`；从 CIW `GL_Tools` 菜单真实点击 `P020Cmd`，日志出现 `P020_CMD_RAN` 与 `CMD executed: cmds/p020_cmd.il`。
- **错误**：最终 IC618 冒烟日志 0 应用层 `*Error*`、0 `Submit blocked`，无弹窗死锁；IC231 未执行。

### 5.3 结论

r9 最终 release 的 20 TB、lint、check_spec、静态残留检查与 IC618 核心路径冒烟全部通过；`/tmp/p020*` 临时夹具、Xvfb/IC618 会话与截图已清理。本卡转 `销卡侧` 复核归档。

## 6. 销卡记录（销卡侧 · 2026-12-18）

**复核结论：通过，准予销卡归档。**

1. **规范**：实现与 `SPEC-2026-12-18-r9` 一致；`python tools/check_spec.py` 通过（4 份 Normative 文件头有效、51 条相对链接、26 处跨文档章节引用）。
2. **实现**：复核 `src/`：`GLTi_configCachePath`、`GLTi_pathResolveFrom`、`GLTi_pathToAbsolute`、`GLTi_pathIsValid`、通用 `GLTi_pathNormalize` 均已无残留；`src/backend`、`src/utils` 无 `GLTv_bootstrap` 读取；`GLT_init` 缺省配置路径为 `./GLT_config.dat`，`GLT_getCacheDir()` 使用 `simplifyFilename`，`b_persistence` / `b_file_io` / `b_log` / `b_script` / `b_cmd` 的 I/O 与身份比对改用 CIW 原生解析；`u_path.il` 仅保留最小形态守卫与路径工具。
3. **测试与产物**：当前 20 模块日志按 `[PASS]` 行合计 **1723 PASS / 0 FAIL**，25 条 CIW 错误均为预期（20 环境 + `b_script` 4 + `b_cmd` 1）；`lint.py src`（23 文件）/`test/tb`（24 文件）0 告警；`release/GL_Tools.il` SHA256 `8c5b7534…1412` 与当前源码重编结果一致（19 文件、构建计数 5117 行）。
4. **实机与文档**：按主测试复验记录，最终 r9 release 在 IC618 上完成零参 `GLT_init()`、`cache/` / `../` 相对路径、配置保存、Skill 加载、CMD 执行与 `GLT_getCacheDir()` 冒烟，0 应用层 `*Error*`；`README.md`、用户手册与两份插件指南已同步 CIW 原生路径语义，现役文档无旧 cfg 锚定/禁止 `..` 表述。
5. **归档**：卡片移入 `test/bugs/已关闭/`，`test/bugs/README.md` 当前卡索引已同步。
