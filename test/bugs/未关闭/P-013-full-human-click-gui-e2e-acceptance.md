# P-013：全功能场景“模拟人类点击”实机 GUI 端到端验收（禁止调回调充数）

- **编号**：P-013
- **状态**：待处理
- **当前责任人**：主测试（若发现缺陷，当场流转 `主设计` 修复并重编 `release/GL_Tools.il` 后复测）
- **优先级**：P0（V1.0.0 正式发版前最终门禁）
- **关联 Spec**：`SPEC-2026-12-16-r6`、`spec/research/Virtuoso_HI_GUI行为与回调指南.md`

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
