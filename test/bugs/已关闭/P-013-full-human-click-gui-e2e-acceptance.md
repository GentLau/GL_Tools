# P-013：全功能场景“模拟人类点击”实机 GUI 端到端验收（禁止调回调充数）

- **编号**：P-013
- **状态**：已关闭
- **当前责任人**：销卡侧
- **优先级**：P0（V1.0.0 正式发版前最终门禁）
- **关联 Spec**：`SPEC-2026-12-16-r6`、`SPEC-2026-12-17-r7`、`SPEC-2026-12-17-r8`、`spec/research/Virtuoso_HI_GUI行为与回调指南.md`

> **2026-12-17 范围调整（用户指令）**：本轮 P-013 只执行 **IC618 全套 S1～S8**；IC231 立即停止、不纳入本次验收结论。下文第 1 节第 3 点与第 3 节第 2 点中的 IC231 要求暂缓，不在本次关单范围内。

> **2026-12-17 C005 最终复验**：主设计已修复 3 处边界 Bug 并重编最终 r8 release（SHA256 `a5dc4aaa56b165e47498f0d5fcb9eff0cfcd103f86ef8536b4310a23d3df3efb`）。本轮已在该最终 release 上一次性完成 IC618 S1～S8 及 P-014/P-015/P-016～P-019 实机复验。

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

- **2026-12-17（主测试最终复验）**：在 C005 修复后的最终 r8 release 上完成 IC618 S1～S8 真实鼠标/键盘复验，并联动复验 P-014、P-015、P-016～P-019；全部通过，P-014/P-015/P-016～P-019 与本卡一并转 `销卡侧`。

## 5. 最终验收执行记录（2026-12-17，IC618 全套 S1～S8）

### 5.1 环境、方法与产物

- **版本**：IC618 `6.1.8-64b`；X11 环境 `Xvfb 127.0.0.1:169`（1400×1000×24）+ `openbox`。
- **真实交互**：全部 UI 操作由 `xdotool` 真实鼠标点击 + 键盘输入驱动；SKILL 仅用于启动加载、只读断言和 S1 要求的运行期 `changeWorkingDir` 环境切换，未调用 `GLTf_*CB` / `hiFormDone` / `hiFormCancel` 或直接给表单字段赋值。
- **最终产物**：`release/GL_Tools.il`（`python tools/wsl/build.py` 装配 19 文件，SHA256 `a5dc4aaa56b165e47498f0d5fcb9eff0cfcd103f86ef8536b4310a23d3df3efb`，与源码重编结果一致）+ 3 个内置插件；远端测试环境 release 哈希与本地一致。
- **IC231**：按 2026-12-17 用户指令不执行、不纳入本轮结论。

### 5.2 S1～S8 实机结果

| 场景 | 真实鼠标/键盘操作与关键断言 | 结果 |
|---|---|---|
| **S1** | 菜单打开配置窗；点 `Defaults` / `Cancel` / `Apply` / `OK` / 标题栏 `X`，重开验证；运行期切到 `/tmp/p013/IC618/away` 后点 `OK` | **通过**。Defaults 将 `Log To File`/`Log To CIW` 置为 `t`、Cancel 后重新打开恢复磁盘 `nil`；Apply 保存且窗口保持；OK 关闭；X 关闭后重开单窗口无残影；运行期 cwd=away 后保存仍只写启动目录 `run/GLT_config.dat`，`away/` 为空；`customWidgetState="keep-me"`、`futureFlag=t`、`logConfig.customLogSubkey="keep-log"` 全部保留；无 `Submit blocked`、无应用层 `*Error*` |
| **S2** | 编辑 Cache/Log/Max；非法 `../bad/` 点 OK；普通相对路径 `cache_rel/` 点 Apply；`abc` 点 Max；两个复选框；Config/Log `View`；OK | **通过**。非法 Cache Dir 触发 `Invalid Configuration` 弹窗 “Cache Dir: invalid directory path”，窗口保持且不提交；`cache_rel/` 自动归一化为 `./cache_rel/`；`abc` 被拦截回退，改 `650` 生效；复选框均 `t`；Config File / Log File 查看器分别打开并关闭；最终磁盘 `cacheDir="/tmp/p013/IC618/rescache/"`、`logFilePath="/tmp/p013/IC618/logs/gui.log"`、`maxLogLines=650`、`logToFile=t`、`logToCIW=t`，日志正常写入 `Submit completed` |
| **S3** | Skill 页添加源目录→选中→`Scan & Add`；加 `extra.il`；`Apply`；关闭 `Load Result`；`Reload All`；移除坏脚本与源目录；再 `Reload All`；OK | **通过**。扫描 `Scanned 3, Added 3, Skipped 0`；Apply 后 `good1/good2/extra=loaded`、`bad=failed`（`failedPaths` 含 bad）；坏脚本导致 `Load Result` 1 failure，GUI 存活；`Reload All` 仍将 bad 标为 `failed`；移除坏脚本与源目录后 `Reload All` 当前 3 脚本全部 `loaded`；OK 落盘 `skillSourceDirs=nil`、3 条 `skillScripts`，未知键保留。坏脚本的 `*Error* eval: undefined function - this` 为故意夹具预期错误，不是应用异常 |
| **S4** | CMD 页设路径、加 `P013Cmd`、Remove→同名 Add→Submit；页内 `Run`；`Insert to Menu`→Apply；CIW 菜单真实执行，确认框 No/Yes；`Remove from Menu`/`Insert All`/`Refresh`；`Move to Skill`；多文件导入 Yes/No；Remove `P013Tmp` 后 OK；另验证 Remove→Cancel | **通过**。`IL Save Path=/tmp/p013/IC618/cmd_wysiwyg/` 所见即所得，Add 立即生成该目录下 `P013Cmd.il`；Remove 后文件仍在（进入待删队列），同名重新 Add 后待删路径清除，Submit 后新内容 `printf("P013CMD_NEW\n")` 保留；页面 Run 两次均成功且 `executionCount` 不递增、无确认框（符合 r8 规范）；CIW 菜单执行首执 `executionCount=1`，再次执行弹 `Confirm Re-run`，No 取消且计数仍 1、Yes 后执行且计数 2；Remove from Menu 后菜单项消失，Insert All 后出现，Refresh 清零计数并刷新 mtime；Move to Skill 将 `P013Cmd.il` 同步到 Page 2 列表；多文件 File Not Found 分别点击 Yes/No，剩余内容回填与 `Import Result` 一致；选择 `P013Tmp` Remove 后 OK，物理 `P013Tmp.il` 才被删除；Remove `P013Cancel` 后 Cancel，文件仍在且磁盘配置无该预设 |
| **S5** | 菜单打开测试插件；越界 `Count=99` 点 Run；合法 `beta/5/0.25` + Enabled 点 Run；读取 `GLT_registry.dat`、缓存；关闭重开 | **通过**。表单标签 `Name/Count/Ratio/Enabled/Library/Cell/View` 可见，boolean 缺省为 `nil`；越界 99 被 HI 范围输入当场告警并回退，回调未收到越界值；合法回调收到 `name="beta" count=5 ratio=0.25 enabled=t lib="example_lib_ref" cell="inv" view="schematic"`；首轮未勾选 Enabled 时回调收到 `enabled=nil`；`GLT_getCacheDir()` 为 `/tmp/p013/IC618/rescache/`；`GLT_registry.dat` 写入 `p013/lite`，主配置无该键；关闭重开字段保留 |
| **S6** | 菜单打开 Debug Panel；Debug Logging 开/关；Refresh；点击四个只读区；关闭 | **通过**。窗高已修正，`GLTv_bootstrap`、`GLTv_config`、`GLTv_registry`、`Plugin Globals` 四区初始视图完整可见；Debug Logging `t→nil`；Refresh 正常；`Version=V0.94Beta`、`Log Lines` 正常；无应用层 `*Error*` |
| **S7** | 菜单打开 Lib Swap；空参数 Run；选择有效库/胞与无效源/目标库 Run；关闭重开 | **通过**。`Source Lib (A)`、`Target Lib (B)` 标签完整可见；空参数 Run 与 `example_lib_ref/ota5t` 有效库胞 Run 均完成无未捕获异常，后者输出 `共替换 0 个器件`；关闭重开正常 |
| **S8** | 菜单打开 Extract；清空字段 Run、填不存在 lib/cell/view Run、填不存在 Output File 点 View，分别 Close；正向 `TEST_LIB/div_pins` 输入过滤/跳过/输出并 Run，点击 View；再对缺 master 的 `example_lib_ref/inv` Run | **通过**。负向 Error/File Not Found 弹窗均人工 Close 无卡死；正向 `TEST_LIB/div_pins/schematic` 提取成功，`Instances: 2 / Connections: 4`，输出 `M div_pins`、`P`、`I res`、`E` 网表，完成弹窗人工 Close，View 查看器打开并关闭；未绑定实例 `example_lib_ref/inv/schematic` 提取也完成（`Instances: 0 / Connections: 0`），`upperCase(nil)` 错误不再出现；全程无应用层 `*Error*` |

### 5.3 本轮关联缺陷与 P-014/P-015 结论

- **P-016**（boolean 缺省 `nil` 建表单报错）与 **P-017**（litePlugin prompt 标签隐藏/截断）：S5/S7 实机复验通过，标签可见、boolean nil/t 回调均正确。
- **P-018**（Debug Panel 初始高度裁切）：S6 实机确认四个只读区完整可见，开关/Refresh/关闭正常。
- **P-019**（提取遇到未绑定实例 pin 时报 `upperCase(nil)`）：S8 实机确认缺 master 的 cellView 提取完成且无该错误。
- **P-014**：最终 release 上 CIW 手工 `load` 插件后新菜单项立即出现；Skill 页添加插件脚本仅点页内 Apply（不点 OK）后 CIW 菜单立即出现新菜单项，两个场景均通过。
- **P-015**：最终 release 上确认真 Cancel（草稿回滚、外部 `GLT_debugOn()` 保留、待删 cmd 文件不删）、重复开窗不重载未提交编辑、非法路径弹窗拦截、普通相对路径自动补全、Reload All 失败状态 `failed`、`IL Save Path` 所见即所得、Remove→同名 Add→Submit 保留新文件；C005 的空/纯空白 id 拒绝与外部 executionCount 保留由全量 TB 覆盖（1728 PASS）。
- 业务缺陷卡 **P-016～P-019** 的修复与验证记录已全部归档。

### 5.4 回归、构建与卫生

- 全量 20 个 TB 模块：**1728 PASS / 0 FAIL**（25 个预期 CIW 错误：20 环境 + `b_script` 4 故意坏脚本 + `b_cmd` 1 故意语法错误）。
- `python tools/ftp/lint.py src`：23 文件、0 issues；`python tools/ftp/lint.py test/tb`：24 文件、0 issues。
- `python tools/check_spec.py`：PASS（`SPEC-2026-12-17-r8`）。
- `release/GL_Tools.il` 与源码装配结果一致；最终 SHA256 `a5dc4aaa56b165e47498f0d5fcb9eff0cfcd103f86ef8536b4310a23d3df3efb`。
- 最终 IC618 实机日志 0 应用层 `*Error*`；临时 `/tmp` 夹具、Xvfb 会话与截图在验收结束后清理；`git status` 干净（提交由主测试验收记录落盘后保持干净）。

### 5.5 验收差异说明（非业务代码缺陷）

- **S4 卡片“再次点 Run 验证确认”与规范不一致**：`SPEC-2026-12-17-r8` 规定页面 `Run` 为试运行、不计 `executionCount`；二次确认由页面外执行入口（CIW 菜单）触发。本次按规范在 CIW 菜单完成 No/Yes 真实点击验证。
- **S4 `Move to Skill`**：同步到 Page 2 脚本列表；规范只要求复制到 `skillScripts`，未要求自动切页。
- **S5 数值范围拦截**：HI 在输入阶段即告警并回退，`Run` 使用回退后的合法值；未将越界值传给回调。规范无 `'cyclic` 参数类型，按 LCV 联动字段覆盖。
- **S6 只读区形态**：实际为四个同时可见只读文本框（2×2），非标签页；逐区点击核对实现同等覆盖。
- **S8 环境说明**：`example_lib_ref` 依赖 tsmc18 等外部库；正向干净验收使用只依赖 `basic`/`analogLib` 的 `TEST_LIB/div_pins`；缺 master 的未绑定实例场景已按 P-019 复验通过。

### 5.6 结论

最终 r8 release 上，IC618 全套 S1～S8 已通过真实鼠标点击 + 键盘输入完成；P-014、P-015、P-016～P-019 均通过对应实机/回归验证；最终实机日志无应用层 `*Error*`、无弹窗死锁/回调重入。按用户指令 IC231 不纳入本轮。全部相关卡转 `销卡侧` 复核归档。

- **2026-12-17（主测试）**：最终 r8 release 一次性复验完成；P-013 与 P-014、P-015、P-016～P-019 全部转待销卡。

## 6. 销卡记录（销卡侧 · 2026-12-17）

**复核结论：通过，准予销卡归档。**

1. **验收范围**：按本卡 2026-12-17 用户指令，仅 IC618 全套 S1～S8 纳入本轮；IC231 不纳入本次结论。卡内逐场景记录以 `xdotool` 真实鼠标/键盘事件 + Xvfb 驱动，未以回调调用替代。
2. **产物与校验**：最终 `release/GL_Tools.il` SHA256 `a5dc4aaa…3efb` 与当前源码重编结果一致（19 文件、构建计数 5175 行）；`python tools/check_spec.py` 通过（`SPEC-2026-12-17-r8`）；`python tools/ftp/lint.py src`（23 文件）与 `test/tb`（24 文件）均 0 告警；当前 20 模块日志按 `[PASS]` 行合计 **1728 PASS / 0 FAIL**，25 条 CIW 错误均为预期（20 环境 + `b_script` 4 + `b_cmd` 1）。
3. **关联缺陷**：P-014、P-015、P-016～P-019 均在最终 r8 release 上完成对应实机复验并逐卡归档；无临时测试夹具入库。
4. **归档**：卡片移入 `test/bugs/已关闭/`，`test/bugs/README.md` 当前卡索引已同步。
