# P-013：全功能场景“模拟人类点击”实机 GUI 端到端验收（禁止调回调充数）

- **编号**：P-013
- **状态**：待复验
- **当前责任人**：主测试
- **优先级**：P0（V1.0.0 正式发版前最终门禁）
- **关联 Spec**：`SPEC-2026-12-16-r6`、`SPEC-2026-12-17-r7`（P-014 联动验证）、`spec/research/Virtuoso_HI_GUI行为与回调指南.md`

> **2026-12-17 范围调整（用户指令）**：本轮 P-013 只执行 **IC618 全套 S1～S8**；IC231 立即停止、不纳入本次验收结论。下文第 1 节第 3 点与第 3 节第 2 点中的 IC231 要求暂缓，不在本次关单范围内。

> **2026-12-17 C005 暂停说明**：主设计正在修复 P-015 的 3 处边界 Bug（Submit 误删新建同名 `.il`、空 `id`、Cancel 冲掉外部运行态/重复开窗重载）并将重编最终 `release/GL_Tools.il`。当前基于旧 release 的复验已停止，不作为最终结果；待最终 release 就绪后一次性重跑 P-013（仅 IC618）/P-014/P-015/P-016～P-019。

---

## 1. 验收铁律（红线）

本卡是 `v1.0.0` 打 Tag 前的最终人类视角实机验收，**严格禁止走捷径**：
1. **必须加载发布态单文件产物**：统一加载 `release/GL_Tools.il`（以及 3 个内置插件 `src/plugins/GLT_*.il`），不走开发态零散源码加载。
2. **必须是真实的“模拟人类鼠标点击 + 键盘输入”——直接调回调不算**：
   - 所有 UI 交互（点开 CIW 下拉菜单、切页签、点击输入框、键盘输入文本、勾选/取消复选框、点击列表选中行、点击功能按钮、点击 `OK`/`Apply`/`Cancel`/`Defaults`、点击弹窗 `Yes`/`No`/`Close`、点击窗口关闭 `X`）**必须通过 X11 真实鼠标与键盘事件驱动（Xvfb + openbox + `xdotool` 等）**。
   - **严禁**用 SKILL 直接调用 `GLTf_*CB(...)`、`hiFormDone(...)`、`hiFormCancel(...)` 或直接给 `form->field->value` 赋值来冒充用户操作！SKILL 脚本仅允许用于启动加载以及每步操作后的只读状态/磁盘文件断言。
3. **双版本实机覆盖**：
   - **IC618** 必须完整跑通下方全部 **S1～S8** 场景；
   - **IC231** 须完整跑通（或至少覆盖 S1～S5 + 任一内置插件交互，建议两版本均全套跑满），确认两版本均 **0 应用层错误**。
4. **见 Bug 必修、不准放水**：
   - 任何点击流中暴露出的 `*Error*`、弹窗卡死/重入、焦点错乱、按钮无响应、菜单不同步、落盘异常或明显控件遮挡，必须立即记录复现步骤交 `主设计` 按 Day-1 干净原则修复并重编 `release/GL_Tools.il`，直到全套场景零报错通过。
5. **仓库卫生**：
   - 临时 Xvfb 驱动脚本、测试用临时库/脚本与截图统一放在 `/tmp/`，验收完毕后清理干净，**不得提交进仓库**；仅将结构化验收记录写入本卡。

---

## 2. 必须覆盖的 8 大人类使用场景

### S1 · 零参启动、CIW 菜单、窗口生命周期与工作目录冻结
- 启动 Virtuoso 后加载 `release/GL_Tools.il`，执行零参 `GLT_init()`；
- 鼠标点击 CIW 顶栏 `GL_Tools` 菜单 → 点击 `GL_Tools Config` 打开主配置窗；
- 依次实测底部 `Apply`、`Cancel`、`Defaults`、`OK` 及窗口右上角 `X` 关闭后再从菜单点开（验证单实例复用、无残影、无重入）；
- 磁盘预置未知顶层键与 `logConfig` 未知子键，在运行期切换工作目录后通过 GUI 点 `OK` 保存，验证仍写入启动时的 `<cwd>/GLT_config.dat` 且未知键完整保留。

### S2 · Page 1（Basic Config）全控件点击与文件查看
- 鼠标聚焦并键盘修改 `Cache Dir:`、`Log File:`、`Max Log Lines:`（包含先键入非法非数字值测试拦截/回退，再改为合法值）；
- 鼠标点击切换 `Log To File`、`Log To CIW` 复选框；
- 分别点击 `Config File:` 与 `Log File:` 旁的 **`View`** 按钮，验证查看器窗口正常弹出并点击关闭；
- 点击 `OK` 保存，断言磁盘配置文件与日志文件按预期落地。

### S3 · Page 2（Skill Management）目录扫描、增删脚本、Apply 与 Reload All
- 准备含多个 `.il` 测试脚本（含 1 个故意语法错误的坏脚本）的临时目录；
- 鼠标点击切换到 Skill 页签 → 在 `Source Dir:` 键入目录路径 → 点 **`Add Source`** → 点击选中该目录行 → 点 **`Scan & Add`**；
- 在 `Script Path:` 键入单个脚本路径 → 点 **`Add Script`**；
- 点 **`Apply`**（验证合法脚本加载成功、坏脚本报错不拖垮 GUI）；
- 鼠标选中脚本行与目录行，分别点 **`Remove Script`**、**`Remove Source`**；
- 点 **`Reload All`** 验证全量重载并刷新状态，点 `OK` 落盘。

### S4 · Page 3（CMD Management）三模式、执行确认、菜单同步与 Move to Skill
- 切换到 CMD 页签；
- **单行/自定义命令**：输入 `Name:`、`Command:`，鼠标勾选 `Confirm on re-run`，点 **`Add`** → 列表选中该条目 → 点 **`Run`** 验证执行；再次点 **`Run`** 验证弹出二次确认框，分别实测人工点击 **`No`**（取消不执行）与 **`Yes`**（确认执行）；
- **多文件导入与异常弹窗**：输入包含“存在文件 + 不存在文件 + 同名冲突”的多行路径，点 **`Add`**，在弹出的 `File Not Found` / 冲突确认框中真实点击 **`Yes`** / **`No`**，验证剩余内容回填与结果一致；
- **CIW 菜单联动**：选中命令点 **`Insert to Menu`** → 真实点开 CIW `GL_Tools` 菜单确认该命令已挂载并鼠标点击执行 → 回到配置窗分别实测 **`Remove from Menu`**、**`Insert All to Menu`**、**`Refresh`** 并核对 CIW 菜单同步；
- **Move to Skill**：填入合法 `IL Save Path:`，选中命令点 **`Move to Skill`**，验证 `.il` 文件生成且自动切入/同步到 Page 2 脚本列表；
- 选中条目点 **`Remove`** 并 `OK` 保存。

### S5 · 声明式轻量插件（`GLT_litePlugin`）与数据注册表（`GLT_reg*`）
- 加载一个使用 `GLT_litePlugin` 注册的测试插件（覆盖 `string`、`int`、`float`、`boolean`、`cyclic` 及数值范围校验）；
- 从 CIW 菜单点击打开该插件表单 → 先故意键入越界数值点 **`Run`**（验证拦截/提示且不执行回调）→ 改为合法值点 **`Run`**；
- 验证回调调用 `GLT_getCacheDir()`、`GLT_regSet`/`GLT_regGet` 正常，`GLT_registry.dat` 与缓存目录独立落盘且不污染主配置；
- 关闭表单后从菜单再次点开，验证重建/复用正常。

### S6 · 内置插件 1：`GLT_debug_tools`（调试面板）
- 加载 `src/plugins/GLT_debug_tools.il`，从 CIW 菜单点击打开 `GL_Tools Debug Panel`；
- 鼠标点击切换 **`Debug Logging`** 复选框（验证真实开启/关闭调试日志并反映到状态）、点 **`Refresh`**；
- 鼠标依次点击切换面板内各只读状态页（`GLTv_bootstrap`、`GLTv_config`、`GLTv_registry`、`Plugin Globals`），核对 `Version:`、`Log Lines:` 正常显示，最后点关闭。

### S7 · 内置插件 2：`GLT_lib_swap`（库替换插件）
- 加载 `src/plugins/GLT_lib_swap.il`，从 CIW 菜单点击打开该插件表单；
- 实测空参数与合法参数下鼠标点击 **`Run`**（在无真实目标库或临时测试库下均不得触发未捕获异常），验证提示与表单关闭/重开正常。

### S8 · 内置插件 3：`GLT_extract_connectivity`（连接性提取插件）
- 加载 `src/plugins/GLT_extract_connectivity.il`，从 CIW 菜单点击打开 `Extract Connectivity` 表单；
- **负向弹窗流**：清空 `Library`/`Cell`/`View` 点 **`Run`** → 验证弹出 `Error` 弹窗并人工点击 **`Close`**；再填不存在的 lib/cell/view 点 **`Run`** → 验证弹出 `Error` 弹窗并点 **`Close`**；填不存在的 `Output File:` 点 **`View`** → 验证弹出 `File Not Found` 弹窗并点 **`Close`**；
- **正向/过滤参数流**：键入 `Filter Pins (space-separated):`、`Skip Libraries (space-separated):` 与 `Output File:`（若环境具备可用测试 cellView 则跑完整提取并点击 **`View`** 查看输出文件，并在卡片记录所用测试 cellView），验证全流程 0 未捕获异常。

---

## 3. 验收标准

1. **S1～S8 全部通过真实鼠标点击 + 键盘输入驱动完成**（卡片中明确列明每个场景的驱动方式、点击路径与断言结果，零“调回调替代”）。
2. IC618（全套 S1～S8）与 IC231（全套或核心交叉）均 **0 应用层 `*Error*`**、0 弹窗死锁、0 回调重入。
3. 若期间修过任何缺陷：同步回归全部 20 个 TB（0 FAIL）、`tools/ftp/lint.py`（0 告警）、`tools/check_spec.py`（PASS）并重新生成 `release/GL_Tools.il`。
4. `/tmp/` 临时文件不污染仓库，`git status` 干净。

---

## 4. 流转记录

- **2026-12-16（总指挥 / Spec 设计）**：随 `C002` 建卡指派 `主测试`，作为 `v1.0.0` 正式发版前最终人类交互实机门禁；完成后交 `销卡侧` 复核归档。

## 5. 验收执行记录（2026-12-17，IC618 全套 S1～S8）

> **注意**：以下为 C005 暂停前旧 release 阶段的执行记录，已被 C005 覆盖，不作为最终验收结论；最终结果待新 release 重跑后替换。

### 5.1 环境、方法与产物

- **版本**：IC618 `6.1.8-64b`；X11 环境 `Xvfb 127.0.0.1:169`（1400×1000×24）+ `openbox`。
- **真实交互**：所有 UI 操作均由 `xdotool` 绝对坐标鼠标点击 + 键盘输入驱动；SKILL 仅用于启动加载、只读状态/磁盘断言和 S1 要求的运行期 `changeWorkingDir` 环境切换，未调用任何 `GLTf_*CB` / `hiFormDone` / `hiFormCancel` 或直接给表单字段赋值。
- **发布产物**：`release/GL_Tools.il`（19 个源文件装配，最终 SHA256 `bc671dc00a9277fa2d48586d82bcfc5647d0decb1711668299bb0456ff729330`）+ 3 个内置插件 `GLT_debug_tools.il` / `GLT_extract_connectivity.il` / `GLT_lib_swap.il`。
- **启动方式**：`virtuoso -replay` 驱动加载上述产物，执行零参 `GLT_init()`；测试插件通过 `GLT_litePlugin` 注册并由 CIW 菜单真实打开。
- **IC231**：按 2026-12-17 用户指令停止相关工作，未纳入本轮验收结论。

### 5.2 S1～S8 实机结果

| 场景 | 真实鼠标/键盘操作与关键断言 | 结果 |
|---|---|---|
| **S1** | 菜单点击 `GL_Tools Config`；依次点击 `Apply` / `Cancel` / `Defaults` / `OK` 及标题栏 `X`；再次从菜单打开验证单实例复用；CIW 键盘切换工作目录后点 `OK` | 通过。Apply 保存且窗口保持打开；Cancel 丢弃未保存修改；Defaults 恢复默认；OK 关闭；`X` 关闭后重开无残影/无重入。运行期工作目录切到 `/tmp/p013/IC618/away` 后保存仍只写启动目录 `run/GLT_config.dat`，`away/` 无落盘；预置未知键 `customWidgetState="keep-me"`、`futureFlag=t`、`logConfig.customLogSubkey="keep-log"` 均保留；无 `Submit blocked`、无应用层 `*Error*` |
| **S2** | 点击并键入 `Cache Dir`、`Log File`、`Max Log Lines`；先输 `abc` 再输合法 `650`；点击 `Log To File` / `Log To CIW`；点击 `Config File` 与 `Log File` 的 `View`；关闭查看器后点 `OK` | 通过。`abc` 被拦截/回退，`650` 生效；两个复选框均切换为 `t`；`Config File` 查看器打开并关闭，`Apply` 后 `Log File` 查看器打开 `logs/gui.log` 并关闭；OK 后磁盘 `cacheDir="/tmp/p013/IC618/rescache/"`、`logFilePath="/tmp/p013/IC618/logs/gui.log"`、`maxLogLines=650`、`logToFile=t`、`logToCIW=t`，日志文件正常追加 `Submit completed` |
| **S3** | 切 Skill 页；输入源目录→`Add Source`→选中目录行→`Scan & Add`；输入 `extra/extra.il`→`Add Script`；点 `Apply`；关闭 `Load Result`；选中坏脚本→`Remove Script`；选中目录行→`Remove Source`；点 `Reload All`；`OK` 保存 | 通过。`Scan & Add` 状态 `Scanned 3, Added 3, Skipped 0`；`Apply` 加载 3 个合法脚本并弹出 `Load Result`（1 failure，坏脚本 `bad.il`），关闭后 GUI 正常；移除坏脚本与目录后 `Reload All` 显示 `3 scripts, 0 failed`；OK 落盘 `skillSourceDirs=nil`、3 条 `skillScripts`，未知键保留。坏脚本产生的 `*Error* eval: undefined function - this` 为故意夹具的预期加载错误，不是应用异常 |
| **S4** | CMD 页设 `IL Save Path=/tmp/p013/IC618/cmd/`；输入 `Name=P013Cmd`、`Command=printf("P013CMD\n")`、勾选 `Confirm on re-run`；`Add`；`Run`；多文件导入并处理 `File Not Found` 的 Yes/No 分支；在 CIW 菜单执行命令并处理 `Confirm Re-run` 的 No/Yes；依次验证 `Remove from Menu`、`Insert All to Menu`、`Refresh` 的 CIW 菜单同步；`Move to Skill`；`Remove`；`OK` 保存 | 通过。Add 生成 `/tmp/p013/IC618/cmd/P013Cmd.il` 并执行成功；`Run` 二次确认验证：按 r7 规范页面 `Run` 为试运行（不计 `executionCount`、不弹确认），确认弹窗在 CIW 菜单执行 `P013Cmd` 时验证（首执 `executionCount=1`；再次执行弹 `Confirm Re-run`，点 `No` 取消且计数仍 1，点 `Yes` 后执行且计数 2）；多文件导入中 `File Not Found` 点 `Yes` 后剩余同名冲突行回填、再点 `No` 分支同样回填剩余行；Insert/Remove/Insert All/Refresh 后 CIW 菜单项与列表同步，Refresh 使 `executionCount` 归零；`Move to Skill` 将 `P013Cmd.il` 同步到 Page 2 脚本列表且 `.il` 已存在，`Remove` 删除条目并 OK 落盘；无应用层 `*Error*` |
| **S5** | 菜单点击打开测试插件；对 `Name/Count/Ratio/Enabled/Library/Cell/View` 表单操作；先键入越界 `Count=99` 点 `Run`，再改合法值 `beta/5/0.25`、勾选 Enabled 点 `Run`；验证 `GLT_registry.dat` 与缓存；关闭后从菜单重开 | 通过。越界输入被 HI 数值范围当场告警并回退为之前合法值，回调未收到越界值；合法运行回调收到 `name="beta" count=5 ratio=0.25 enabled=t lib="example_lib_ref" cell="inv" view="schematic"`，`GLT_getCacheDir()` 返回 `/tmp/p013/IC618/rescache/`，`GLT_registry.dat` 写入 `p013/lite`，主配置未被污染；关闭重开表单复用/值正常。规范无 `'cyclic` 参数类型，按 LCV 联动字段覆盖 |
| **S6** | 菜单点击打开 Debug Panel；点击 `Debug Logging` 开/关、`Refresh`；点击四个只读状态区；关闭 | 通过。`Debug Logging` 状态由 `t` 切回 `nil`；Refresh 正常；`Version=V0.94Beta`、`Log Lines` 正常显示；`GLTv_bootstrap`、`GLTv_config`、`GLTv_registry`、`Plugin Globals` 四个只读区完整可见并可点击；关闭正常；无应用层 `*Error*` |
| **S7** | 菜单点击打开 Lib Swap；空参数点 `Run`；选择有效库/单元和无效目标库后点 `Run`；关闭后从菜单重开 | 通过。空参数与有效库/单元下 `Run` 均完成且无未捕获异常；日志输出 `GLT_libSwap: ... 共替换 0 个器件`；关闭/重开正常。`Source Lib (A)` / `Target Lib (B)` 标签完整显示 |
| **S8** | 菜单点击打开 Extract Connectivity；清空 Library/Cell/View 点 `Run`、填不存在 lib/cell/view 点 `Run`、填不存在 Output File 点 `View`，分别点击 `Error` / `File Not Found` 弹窗 `Close`；正向输入 `Filter Pins`、`Skip Libraries`、`Output File`，对 `TEST_LIB/div_pins` 点 `Run` 并点击 `View` | 通过。负向弹窗均正常弹出并人工 `Close`，无卡死；正向提取 `TEST_LIB/div_pins/schematic` 成功，输出 `Instances: 2 / Connections: 4`，生成 `M div_pins`、`P`、`I res`、`E` 网表，`Extraction Complete` 点击 `Close` 关闭，`View` 查看器打开并关闭；无应用层 `*Error*` |

### 5.3 本轮发现并修复的业务缺陷卡

- **P-016**：`GLT_litePlugin` boolean 缺省 `nil` 被错误回退为空字符串，导致 `hiCreateBooleanButton` 报错、S5 表单无法打开；已修复并补表单/校验回归测试。
- **P-017**：`GLT_litePlugin` 非 boolean 参数的 `promptLabel` 因 `promptWidth=0` 不显示、LCV 长标签被截断；已调整 prompt 宽度并在 S5/S7 实机复验。
- **P-018**：Debug Panel 初始窗高不足，底部 `GLTv_registry` / `Plugin Globals` 被滚动裁切；已修正 `initialSize` 并在 S6 实机复验四区完整可见。
- **P-019**：Extract Connectivity 遇到未绑定实例/缺失 master 时 `it~>term~>name` 为 nil，`upperCase(nil)` 触发 `*Error*` 中断提取；已对 nil instTerm 与字符串过滤 helper 加防护，并实机复验无未绑定实例的设计可完成提取且无应用层 `*Error*`。

### 5.4 回归、构建与卫生

- 全量 20 个 TB 模块：**1683 PASS / 0 FAIL**（25 个预期 CIW 错误为测试环境/故意坏脚本，不计业务 FAIL）。
- `python tools/ftp/lint.py src`：23 文件、0 issues；`python tools/ftp/lint.py test/tb`：24 文件、0 issues。
- `python tools/check_spec.py`：PASS。
- 重新生成 `release/GL_Tools.il`；最终 SHA256 与上述产物一致。
- `/tmp/p013*`、临时 Xvfb 会话、测试库与截图按要求清理；最终 `git status` 干净。

### 5.5 验收差异说明（非业务代码缺陷）

- **S4 卡片“再次点 Run 验证确认”与规范不一致**：`SPEC-2026-12-17-r7` 明确规定页面 `Run` 是试运行、不计 `executionCount`；二次确认由页面外执行入口（CIW 菜单）触发。本次按规范在 CIW 菜单完成 No/Yes 真实点击验证，未改动规范。
- **S4 `Move to Skill`**：实测将预设路径同步到 Page 2 脚本列表；规范只要求复制到 `skillScripts`，未要求自动切页，故以同步结果验收。
- **S5 数值范围拦截**：HI 在输入阶段即告警并回退，`Run` 使用回退后的合法值；未将越界值传给回调。`'cyclic` 不是规范参数类型，按 LCV 联动覆盖。
- **S6 只读区形态**：实际为四个同时可见的只读文本框（2×2），非标签页；逐区点击核对实现同等覆盖。
- **S8 环境说明**：早期临时 `cds.lib` 缺少 tsmc18 依赖触发过 PDK `libInit` 环境级 `*Error*`；补齐依赖并改用只依赖 `basic`/`analogLib` 的 `TEST_LIB/div_pins` 后正向验收零应用层错误。P-019 的未绑定实例场景另行复验通过。

### 5.6 结论

IC618 全套 S1～S8 已通过真实鼠标点击 + 键盘输入完成，无应用层 `*Error*`、无弹窗死锁/回调重入；本轮 4 个业务缺陷已修复、报卡（P-016～P-019）并完成 20 TB / lint / check_spec / release 重编回归。按用户指令 IC231 不纳入本轮。现交 `销卡侧` 复核归档。

- **2026-12-17（主测试）**：完成 IC618 S1～S8 实机验收并更新本节；缺陷卡 P-016～P-019 已建，回归与清理完成，流转 `销卡侧`。
