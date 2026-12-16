# P-006 调研报告：src/ 代码瘦身与重构可行性

> 关联卡片：[P-006](../test/bugs/未关闭/P-006-research-codebase-slim-down-architecture.md)
> 调研岗位：11 技术支持（只读调研）
> 调研日期：2026-12-16
> 代码基线：调研时工作区（HEAD `05b18ea`）；规范基线：`SPEC-2026-12-16-r2`
> 实机环境：Virtuoso `IC6.1.8-64b.500.34`（IC618）与 `IC23.1-64b.ISR13.25`（IC231），WSL 测试机 `wsl-gent`，Xvfb
> 边界：只读源码审计与临时环境探测；未修改 `src/`、`test/`、`spec/`、`release/` 或 `tools/`。临时探针位于 `/tmp/p006_probe/`。
>
> 说明：卡片“位置”中的 `src/main.il` 在当前仓库不存在；系统初始化的公开入口是 `src/frontend/f_bootstrap.il` 中的 `GLT_init`，`src/loader.il` 是带本机绝对路径的快捷加载脚本，不参与装配。IC617 在本机未安装，未做 IC617 实测。

---

## 一、结论摘要

### 1.1 四个领域的判断

1. **前端 UI 生成**：`GLTf_createConfigForm` 约 166 行、含 44 个字段声明；`f_widget_wrappers.il` 共 49 个包装过程（5 个文件/对话框包装 + 44 个字段包装）。实机证明通用 `get` 路径访问可以替代其中 36 个纯访问/使能包装，但会把长路径搬到约 130 个调用点，并冲击全部 49 个测试桩，**不建议在本轮大规模删除包装层**。可以安全抽取 hint 刷新、选中项映射等纯重复逻辑，预计净减约 40~50 行。
2. **菜单注册表与 CIW 菜单构建**：层次化节点模型和冲突/路径规则受 `4-公开API与插件扩展规范.md` 约束，当前逻辑没有发现明显的重复实现；`f_menu.il` 已经是递归通用渲染器，节点构造器也被 `f_ext_interface.il` 复用。**这里的低风险减行空间很小**，不建议为了行数改树模型或重写 HI 渲染。可选的 `f_ext_interface.il` 拆分只改善职责边界，文件数会增加，不减少行数。
3. **状态管理**：8 个 `GLTv_*` 已集中在 `f_globals.il`，与 v1.1 的概念状态域基本一致；`GLTv_config` 在源码中有 148 处引用、在测试中有 255 处引用，`GLTv_registry` 分别为 35/168 处。**把全局改成统一状态表/结构体的行数收益约等于零，测试改造成本很高，不建议作为瘦身项**。数据和状态方面唯一值得分阶段推进的是：把 `cmdPresets`、`skillScripts`、`skillSourceDirs` 这类“位置列表记录”在内存中改为具名结构，并保留磁盘旧格式的编解码。
4. **后端工具**：存在可直接消掉的重复，例如 `b_file_io.il` 与 `b_persistence.il` 各自的递归建目录（约 25 行重复）、三处父目录提取、一个无任何引用的内部函数、多处废弃回调注释块。`u_persistence_codec.il`、`u_validation.il`、`u_cmd_support.il` 都很小但各有单独测试，合并主要是减少文件数和文件头注释，**代码行净减有限，且会增加单测依赖**。

### 1.2 三档建议总览

| 档位 | 建议内容 | 预计净减行数（源码） | 主要收益 | 主要风险 |
| --- | --- | --- | --- | --- |
| **低风险即可做** | 删死函数、清废弃注释；合并递归建目录/父路径提取；抽取 3 处 hint 刷新和 3 处选中项映射 | **约 120~140 行**（约 2%~2.5%） | 去重、降低规则漂移、保持测试基线 | 基本无行为风险；需保证公开/内部函数名与错误文本不变 |
| **中风险需分步** | 合并单消费者的微型 `u_*`；`cmdPresets` 等记录改为具名 DPL + 旧盘格式 codec；UI 局部 helper 或声明式表驱动（可选）；UI 状态表收敛（可选） | 多数候选约 -50~+50 行；UI 表驱动/状态收敛可能不省行 | 消除魔法下标、提升可维护性、减少字段顺序错误、集中状态 | 影响约 11 个 TB 模块、约半套断言；UI 表驱动/状态收敛会触及大量测试引用，需分阶段回归 |
| **不建议动** | 删除全部控件包装层；恢复字段 `?callback` 做 blur 规范化；重写菜单树/CIW 渲染；改磁盘配置 Schema；删除 `loadedPaths`/`status` 等状态真相源 | 可能再减约 100~150 行，但不值得 | 长期重构理想，但收益/风险比低 | HI 生命周期回归、TB 桩重构、旧配置兼容、规范边界风险 |

**总体判断**：以“减行数”为唯一 KPI，当前代码库的收益有限；最稳妥的是先做低风险去重（约 120~140 行）。真正有价值的中期改造是消除 `cmdPresets`/`skillScripts` 等记录的 `nth()` 魔法下标，但它的目标是可维护性和字段安全，不是大幅减行。与 Virtuoso HI 强耦合的回调生命周期和控件包装层应保留现状。

### 1.3 需要 `spec设计` / `主设计` 关注的三条边界

1. **持久化 Schema 不可在重构中改变**：`skillScripts` 磁盘三元、内存四元（含 `status`）的分离，以及 `cmdPresets` 七项逻辑字段的语义，仍是 `3-后端接口与持久化格式.md` 的 Normative 口径。内部容器可以变，磁盘写出必须保持兼容。
2. **公开 API 与菜单/UI 行为契约不可变**：`GLT_*` 签名和返回元组、`GLT_addMenuItem`/`GLT_removeMenuItem` 不自动重建菜单（P-004 定案）、路径字段“Submit 时统一规范化、不依赖失焦事件”等必须保持。
3. **前端/后端/工具分层和符号前缀不可破**：`Frontend → Backend → Utils` 单向依赖、`GLT_`/`GLTf_`/`GLTi_`/`GLTv_` 前缀隔离都是 `1-整体架构与分层契约.md` 的规范性约定，模块合并后仍须遵守。

---

## 二、基线盘点与取证方法

### 2.1 文件、过程与代码行数

按当前工作区统计（24 个 `.il`）：

| 分层 | 文件数 | 总行数 | 过程数 | 说明 |
| --- | ---: | ---: | ---: | --- |
| 前端 `src/frontend/` | 9 | 3,359 | 153 | 配置窗口、脚本/CMD 管理、菜单与扩展入口 |
| 后端 `src/backend/` | 5 | 1,108 | 25 | 文件、脚本、日志、持久化、CMD |
| 工具 `src/utils/` | 6 | 494 | 25 | 字符串、路径、关联表、校验、CMD 支持、codec |
| 插件 `src/plugins/` | 3 | 775 | 19 | 不纳入核心瘦身范围 |
| `src/loader.il` | 1 | 9 | 0 | 本机快捷加载脚本，不参与装配 |
| **合计** | **24** | **5,745** | **222** | 核心（前端+后端+工具）4,961 行 / 203 个过程 |

按“去掉空行与整行注释”的简单口径，全部文件约 4,429 行代码、906 行注释、410 行空行。与卡片引用的 `5,760 / 4,443` 相比有约 15 行差异，来自近期提交；不影响量级判断。

主要热点文件：

| 文件 | 行数 | 过程数 | 备注 |
| --- | ---: | ---: | --- |
| `src/frontend/f_ext_interface.il` | 774 | 24 | 菜单树 389 行左右 + 轻量插件引擎约 300 行 + 公共/调试 API |
| `src/frontend/f_cmd_management.il` | 774 | 27 | CMD 页交互、报表、预设重建 |
| `src/frontend/f_window_lifecycle.il` | 493 | 10 | 配置窗口装配、合并、校验、提交 |
| `src/frontend/f_skill_management.il` | 464 | 23 | Skill 页扫描/加载/报表 |
| `src/backend/b_cmd.il` | 435 | 10 | CMD 规则与执行 |
| `src/frontend/f_menu.il` | 281 | 9 | 注册表渲染、CIW 菜单、CMD 菜单运行时 |
| `src/frontend/f_widget_wrappers.il` | 250 | 49 | 仅字段/对话框薄包装 |
| `src/backend/b_persistence.il` | 226 | 6 | 配置加载/保存、codec 接入 |
| `src/frontend/f_basic_config.il` | 185 | 9 | Basic Config 页 |
| `src/backend/b_file_io.il` | 177 | 6 | 文件基础 I/O |

完整逐文件行数/过程数见附录 B。

### 2.2 跨文件调用扇出/扇入（静态近似）

按“引用其他文件中定义的过程名 + 其他文件引用本文件过程名”的文本静态扫描（忽略整行注释，但未做词法级字符串剥离，数值为近似）：

- **扇出最高**：`f_window_lifecycle.il`（约 75 个外部定义引用）、`f_cmd_management.il`（约 41）、`f_skill_management.il`（约 25）、`f_basic_config.il`（约 15）、`b_cmd.il`（约 12）。`f_window_lifecycle` 是最高耦合的编排模块，不适合再塞入更多职责。
- **被依赖最多**：`u_string.il`（被 13 个文件引用）、`u_list_assoc.il`（12）、`b_log.il`（9）、`u_path.il`（9）、`b_file_io.il`（6）、`f_widget_wrappers.il`（5）。
- `u_persistence_codec.il`、`u_validation.il`、`u_cmd_support.il` 均只有**一个生产调用方**；这既是合并候选的依据，也是需要核对单测依赖的原因。

### 2.3 实机探针

在 `wsl-gent` 的 `/tmp/p006_probe/` 执行了不落仓库的临时 SKILL 探针，以 `-nographE` 运行；需要交互回调的探针用专用 `Xvfb :192` + `openbox` + `xdotool` 驱动 GUI：

| 探针 | 内容 | 结果摘要 |
| --- | --- | --- |
| P1／P1B／P1C | alist、DPL、defstruct、table 的 `%L`/`read` 往返；table 的 `writeTable`/`readTable` | alist、DPL 可往返；defstruct、table 不可往返 |
| P1D | defstruct 重复定义/变更槽位 | 同槽位重定义有 warning；变更槽位后旧实例访问报 `master/instance mismatch` |
| P1E | DPL 的 `->`、`get`、`putprop`、动态属性和读写往返 | 全部可用，往返 `equal=t` |
| P2 | 对真实配置表单做通用 `get` 路径访问/设置；改写 value/enabled/choices | IC618、IC231 均成功；包装函数读到相同的值 |
| GUI1 | 符号回调：`?modifyCallback 'f` + `?callback 'f`，blur 回调回写字段（模拟旧 BlurCB） | 一次输入产生 792 对 MOD/BLUR 事件（1,585 行日志），直到中止进程 |
| GUI2 | 符号/字符串/函数对象回调对照，以及只绑 modify | 符号与函数对象回调都在 modify 后立即触发 callback；只绑 modify 稳定 |
| GUI3／GUI4 | 字符串 modify/callback 独立及混合；符号 modify + 字符串 callback | 字符串 `?callback` 单独可正常在真实失焦时触发；字符串 `?modifyCallback` 在本环境产生内部错误；混合仍随 modify 立即触发 callback |
| GUI-IC231 | IC231 下符号 modify + callback | 同样在输入时立即触发 callback，失焦后不再补发 |

---

## 三、前端 UI 生成与控件封装

### 3.1 配置窗口三页 UI 生成样板

`f_window_lifecycle.il` 的 `GLTf_createConfigForm`（第 127–292 行，约 166 行）：

- 共构造 **44 个字段**（含 7 个 Frame、3 个 Report、多个 Button/FileSelector/Boolean/String/Label），另有 1 个 TabField 和 1 个 AppForm；调用 `hiCreate*` 共 46 次。
- 有 5 个字段绑定 `?modifyCallback`，21 处 `?callback`（按钮/报表/表单级）。
- 3 页字段都在一个 let 内以字面量 `list(hiCreate... x:y w:h promptWidth)` 方式逐一声明；字段类型不同，构造参数差异较大（如 `hiCreateReportField` 的 headers/selectMode/callback/doubleClickCB，`hiCreateFileSelectorField` 的 mode，`hiCreateAppForm` 的 buttonLayout/initialSize）。
- 该函数约 166 行，是当前前端最长的过程之一；`f_bootstrap.il` 的启动流程与状态填充另有编排。

**UI 声明式表驱动的可行性**：

- 技术上可以用“字段描述表 + 按类型分派的构造器 + 布局循环”替代逐条声明。但当前只有一个表单实例，字段选项和回调差异大，需为新构造器体系额外写约 50–100 行分派/默认值逻辑。即使 44 个字段声明压缩到约 44 行数据，**全量改造的净行数很可能持平或增加**，主要收益是未来字段增删的一致性和声明可读性。
- 更稳妥的是**局部 helper**：例如为 3 个 Report Field（headers/selectMode/两个回调）或重复的只读/可编辑字段选项提供小型构造 helper；预计只能净减约 10–20 行，且不会改变 HI 生命周期。
- 因此本报告把“完整 UI 声明式表驱动”列为**中风险、非减行导向的可选重构**，不建议作为第一阶段瘦身项。

### 3.2 控件包装层（`f_widget_wrappers.il`）

现状精确拆分：文件共 49 个过程：

| 类别 | 数量 | 说明 |
| --- | ---: | --- |
| 文件/对话框薄包装 | 5 | `GLTf_openFileView` + 4 个对话框；非字段访问，测试依赖其调用记录 |
| 纯 `.value` 读写 | 27 | 最典型的一行/两行字段访问 |
| ReportField `choices` 读取 | 3 | 读取 choices |
| `.enabled` 设置 | 6 | 按钮使能 |
| ReportField 填充（两步） | 3 | `choices = data; value = nil` |
| ReportField 选中项读取 | 3 | `hiReportGetSelectedItems` |
| 其他 | 2 | `maxLogLinesFieldFill` 条件格式化、`cmdToggleAllButtonSetEnabled` 同时改 label |
| **合计** | **49** | 44 个字段包装 + 5 个文件/对话框 |

- 源码中包装函数调用点（不含定义）共 **约 130 处**；测试中 **49 个包装函数全部有测试桩**：46 个在 `test/tb/tb_util.il`，3 个 `ReportFieldGetChoices` 在各自的页面 TB 中重定义。包装层实际上同时是 **UI 边界与测试接缝**。
- 实机用临时 `GLTf_widgetGet(form path)` 通过 `get` 逐级遍历 `configTab → tabPage_* → field` 成功读到字段对象；`->value` 与现有 `GLTf_*FieldRead` 一致，通用设置 `value`/`enabled`/`choices` 也与现有包装读取结果一致。IC618 与 IC231 均通过。缺失路径会返回 nil，通用原语必须自行报错/拒绝，否则会把错误推迟到运行期。
- 可行性结论：
  - 技术上 27 个 `.value` + 3 个 choices + 6 个 enabled = **36 个简单包装**可被通用原语覆盖；另有 8 个复合/语义包装和 5 个文件/对话框包装不能机械替换。
  - 但直接删除包装会同时改变 130 个调用点、49 个测试桩和测试隔离方式；而且调用点需要传完整路径，代码未必更短、可读性会变差。**不建议在本轮删除包装层**。可以把通用原语作为后续新增字段的可选底层能力，而不是替代既有命名包装的减行手段。
  - 若未来确实要做，建议把测试替身从 46 个单函数桩改为可注入的 UI 适配对象或统一的通用原语桩，并与源码改造同 PR 完成。

### 3.3 可安全抽取的 UI 重复逻辑

| 重复点 | 现状 | 建议 | 估算 |
| --- | --- | --- | --- |
| 路径 hint label 刷新 | `f_basic_config.il` 第 66–84、116–134 行与 `f_cmd_management.il` 第 43–61 行，三段各约 19 行，仅 invalid 文案和读取的值不同 | 抽一个 `GLTf_pathHintRefresh(value savedValue invalidText)`；保留三个原函数名作为薄包装，测试行为不变 | 净减约 25–35 行 |
| 选中行索引 → 记录条目 | `GLTf_getSelectedSourceDirs`（`f_skill_management.il` 60–72）、`GLTf_getSelectedScripts`（75–87）、`GLTf_cmdGetSelectedPresets`（`f_cmd_management.il` 470–484），结构相同 | 抽一个纯列表 helper：按 choices 行键到 source 条目键的映射，支持单/复合键；原函数保留为薄包装 | 净减约 10–15 行 |
| 废弃回调注释块 | `f_basic_config.il` 174–185（12 行）、`f_skill_management.il` 13–26 与 222–235（26 行） | 删除已废弃代码注释，保留 git 历史；注意不要误删仍有效的提示/规范化逻辑 | 约 38 行 |

### 3.4 `modifyCallback` → blur 生命周期（不建议动）

当前实现（`f_window_lifecycle.il` 第 124–126、138–162、206–215、398–412 行）：

- 路径类字段只绑定 `?modifyCallback` 做实时 hint；**字段级 `?callback` 已全部移除**，三个路径 `BlurCB` 在 `GLTf_submitCB` 中手动调用，先规范化再采集/校验/持久化，与 `2-前端UI与交互契约.md` §3“不依赖失焦事件，统一在 Submit 入口规范化”一致。
- 实机结果（以 IC618 为主，关键项在 IC231 复测）：
  - IC618 上，同一 StringField 同时绑定符号 `?modifyCallback` 与 `?callback` 时，输入一个字符即刻触发 `MOD` 后立即触发 `BLUR`；真正的失焦不会额外补发。函数对象回调组合也复现了该行为；`?modifyCallback` 单独绑定则稳定，无多余回调。IC231 上符号回调组合同样复现上述立即触发行为。
  - 当 blur 回调内部回写字段值（复现旧 BlurCB 的规范化/回退行为）时，回写触发 `modifyCallback`（`source=t`），再触发 blur，形成级联。实际探针中一次交互在终止前产生 **792 对 MOD/BLUR（1,585 行日志）**，字段值不断追加字符。
  - 字符串 `?callback` 单独使用时能在真实失焦时正常触发；但字符串 `?modifyCallback` 在 IC618 上会紧跟回调产生 `*Error* eval: not a function - '<fieldName>` 以及 `car` 错误，且与 callback 混合时 blur 行为不可靠。字符串回调不适合作为规避方案（该字符串组合未在 IC231 单独复测）。
- 官方文档也明确警告：回调中修改表单本身结果不可预测，以及字段回调自己再设置字段值会导致递归（[ref/skuiref/chap1.html](../ref/skuiref/chap1.html) 第 135–136 行）。
- 另一种常被提及的候选 `hiSetCallbackStatus`/`?unmapAfterCB` 是**表单级** Done/卸载回调机制，不是字段级失焦开关；本次验证也不能用 `g_sourceOfChange` 在 blur 回调里区分程序写值（blur 回调没有该参数，且用 xdotool 注入的输入在 IC618/IC231 都记录为 `source=t`）。
- **建议**：保持当前 Submit 入口手动规范化；不要为了“字段失焦即时规范化”恢复字段级 `?callback`。如果将来需要即时反馈，可把规范化做成显式按钮/Submit 逻辑，而不是挂回字段生命周期。

---

## 四、菜单注册表与 CIW 菜单构建

### 4.1 现状

- `f_ext_interface.il` 774 行中约 389 行是内部菜单树操作（sanitize/id 生成、按路径查找/建立路径、删除、冲突处理、统一 `GLTf_registerNode`），约 300 行是 `GLT_litePlugin` 的字段/表单生成与 Run 回调，其余是公共菜单/调试 API。内部树函数在源码中没有跨文件调用者；公共入口 `GLT_addMenuItem`、`GLT_removeMenuItem`、`GLT_debugOn/Off` 被内置插件使用，`GLT_litePlugin` 被 `GLT_lib_swap.il` 使用。
- `f_menu.il` 281 行负责三栏注册表渲染、CIW banner 菜单创建/销毁、`system`/`cmd` 栏刷新和 CMD 菜单运行时。节点由 `GLTf_menuBuildNode` 统一构造，`f_ext_interface.il` 也复用该构造器；节点已经是**具名 alist**（`id/label/type/callback/enabled/children`），不存在位置下标问题。
- 菜单渲染（`GLTf_menuBuildRenderableItems`）按类型统一递归处理 item/separator/submenu；空 children 的 submenu 跳过等细节已经考虑了 HI 的 `hiCreatePulldownMenu` 约束。
- 真正的 `nth` 魔法下标集中在 **CMD 预设**被菜单消费的地方：`GLTf_refreshCmdItems`、`GLTf_menuCmdCallback`、`GLTf_menuUpdateCmdEntry`、`GLTf_menuFindCmdEntry` 都按预设列表的第 0/1/3/4/5/6 项取值；这与菜单树的“具名节点”设计不一致，是后续具名记录改造应覆盖的调用方。

### 4.2 可行性结论

- **低风险去重空间小**：节点构造器、递归渲染、路径仲裁都已经是集中实现；没有发现死函数或明显重复的菜单渲染代码。零引用的源码函数扫描在菜单相关区域没有发现新的候选。
- **不建议为了行数重写注册表模型**：层级路径、冲突分类、reload 覆盖/拒绝等行为属于 `4-公开API与插件扩展规范.md` 的 Normative 契约（P-004 还明确了不自动重建菜单），扁平化/表格化树会引入重复父子索引维护，风险大于收益。
- **`f_ext_interface.il` 拆分**：从职责上可以分成“注册表树/公共菜单 API”和“轻量插件引擎”，但拆分不减少行数（三个文件头注释反而增加约 30–60 行）、增加装配顺序项，且 `f_ext_interface_tb.il`/`f_special_promoted_tb.il` 需加载新文件。它是可读性/测试隔离上的可选重构，**不应列为本轮减行任务**。若要做，建议同 PR 更新 TB 加载与装配清单。
- **可以做的**：等 `cmdPresets` 的具名记录方案（见第五节）落地后，让菜单消费代码使用字段访问而非 `nth`；那是真正的可维护性收益，但不应在记录格式改造之前单独重写菜单逻辑。

---

## 五、状态管理与数据模型

### 5.1 运行期状态盘点

`f_globals.il` 当前集中声明了以下状态（引用数为静态文本计数，含注释）：

| 全局 | 源码引用 | 测试引用 | 概念域 / 用途 |
| --- | ---: | ---: | --- |
| `GLTv_version` | 5 | 5 | 版本常量 |
| `GLTv_bootstrap` | 28 | 37 | 启动环境态：配置路径、自身加载路径、默认配置快照 |
| `GLTv_config` | 148 | 255 | 生效配置态：配置 alist |
| `GLTv_registry` | 35 | 168 | 运行期索引态：系统/CMD/插件菜单树、loadedPaths |
| `GLTv_windowForm` | 67 | 5 | 界面/会话临时态：配置窗口句柄 |
| `GLTv_doneInProgress` | 8 | 8 | 提交防重入锁 |
| `GLTv_menu` | 9 | 1 | CIW 菜单对象句柄 |
| `GLTv_logLineCount` | 16 | 61 | 日志行计数（规范特许的 Backend 状态例外） |
| `GLTv_litePluginForms` | 5 | 3 | 轻量插件表单复用缓存（table） |

**状态收敛评估**：

- 源码层面这些全局已经集中在单一入口（符合 `1-整体架构与分层契约.md` 的“集中声明”要求），并按概念域使用；没有发现可以简单删除的重复变量。
- 把 `windowForm` / `doneInProgress` / `menu` 等并入一个“UI 状态表/记录”会减少全局变量数量，但会让所有访问变成长路径或动态键，净行数不会下降；`GLTv_windowForm` 单独就有 67 处源码引用。**不建议为瘦身做全局改名或状态表合并**。
- 真正的语义重复有两处：`GLTv_registry.loadedPaths` 与脚本条目的运行期 `status` 互为投影；`cmdPresets` 与 `menuItems.cmd` 之间是派生关系。前者受 `3-后端接口与持久化格式.md` §3.2（内存补齐 `status`、写盘剥离）约束，删除任一真相源都需要规范变更；后者是菜单运行时索引，保留两者可避免每次渲染都重算。**在未获 spec 决策前不要把它们合并**。

### 5.2 `nth()` 魔法下标的分布与数据模型候选

排除整行注释后，源码中 `nth(` 共 **168 处**，集中在：

| 文件 | `nth(` 数 | 主要对象 |
| --- | ---: | --- |
| `f_cmd_management.il` | 71 | CMD 预设（7 元）与报表行 |
| `f_skill_management.il` | 26 | 脚本（4 元）、源目录（2 元）、报表行 |
| `f_menu.il` | 19 | CMD 预设消费 |
| `f_ext_interface.il` | 13 | 余量；含内部参数/结果元组 |
| `b_cmd.il` | 12 | CMD 预设 |
| `f_window_lifecycle.il` | 12 | 配置合并 mask、报表行 |
| `b_script.il` | 7 | 脚本/源目录条目 |
| `u_persistence_codec.il` | 6 | 脚本磁盘/内存记录 |
| `u_cmd_support.il` | 2 | CMD 预设 |

需要区分两类：**领域记录**（`cmdPresets`、`skillScripts`、`skillSourceDirs`）值得具名化；**UI 报表行/临时元组**（choices 行、configMerge 的 `(field row col)`、结果元组）是 HI/局部协议，继续用位置列表是合理的，不必全部改动。

记录形态（当前）：

- `cmdPresets` 每条 7 项：`(name path type menuEnabled reminderEnabled executionCount lastModifiedTime)`。
- `skillScripts` 磁盘 3 项 `(enabled name path)`；内存 4 项 `(enabled name status path)`，`status` 由 `u_persistence_codec.il` 编解码。
- `skillSourceDirs` 每条 2 项 `(path enabled)`。
- 配置文件顶层与 `logConfig` 已经是具名 alist，访问走 `GLTi_assocGet`，没有位置下标问题。

### 5.3 序列化实机对比（IC618 与 IC231）

| 结构 | `%L` 输出示例 | `read` 往返 | 结论 |
| --- | --- | --- | --- |
| 位置列表 | 以 `nth` 访问 | 可往返 | 兼容但无语义 |
| 具名 alist `((key value) ...)` | `((name "cmd1") ...)` | `equal=t`，用 `GLTi_assocGet` 访问 | 可序列化；现有配置即此风格 |
| 具名 DPL `(nil key value ...)` | `(nil name "cmd1" path "/tmp/a.il" count 3)` | `equal=t`；`get`/`->`/`putprop` 可用 | **可序列化且具名** |
| `defstruct` 实例 | `P006Rec@0x4e7bb020` | `read` 得到 `_ilAddrToObj(...)`，不是原实例、无字段值 | **不可直接序列化**，需 codec |
| `table` | `table:P006Tbl`（列表里同样打印为符号样式） | `read` 得到 `(table:P006Tbl)`，不是 table | **不可 `%L`/`read` 往返**；`writeTable` 输出是逐行 `key value`，不是当前配置 S-expression 格式 |

补充实机结果：

- alist/DPL 的 `%L` 输出经 `read` 后 `equal` 为真；DPL 的动态属性、`putprop`、缺失键返回 nil 均符合预期。
- `defstruct` 若两个版本槽位数量/布局不同，重定义会告警；旧实例在新结构下访问会报 `defstruct: master/instance mismatch`（IC618、IC231 都复现）。如果 GL_Tools 支持同一会话内重载新版装配体，这会带来旧实例失效风险。
- `table` 适合运行期索引/缓存（现有 `GLTv_litePluginForms`、图标查找等用法正确），不适合配置持久化。
- 序列化表中的 alist/DPL 往返、defstruct/table 不可往返在 IC231 也复现；DPL 的 `get` 已在 IC231 验证，`putprop`/动态属性仅在 IC618 验证。IC617 未测。

### 5.4 推荐方案（分阶段）

1. **保持 8 个 `GLTv_*` 全局名不变**，继续由 `f_globals.il` 集中声明；状态不属于本轮瘦身重点。
2. **内部记录具名化，磁盘保持旧 Schema**：
   - 首选 **DPL** 作为内存记录形态（`(nil name "..." path "..." ...)`）：可按名字访问、可直接 `%L`/`read` 调试和往返、无需全局 `defstruct` 生命周期管理。
   - 在持久化边界保留显式 codec：磁盘仍写现有位置列表；解码器兼容旧文件（包括缺失字段/旧版本条目），编码器去掉运行期字段（`status`）并保持 `cmdPresets` 的 7 项逻辑字段顺序。
   - `defstruct` 不用于持久化记录；若未来只用于不落盘、生命周期可控的运行时对象，需同时设计重载/版本迁移策略。
   - `table` 继续只用于运行期索引/缓存，不进配置 Schema。
3. **先做 `cmdPresets` 试点**：它是 `nth` 最多、且菜单/CMD 页/后端 `b_cmd` 都消费的对象；先在内存把 7 项记录换成 DPL，补齐 codec 和配置合并的执行次数/mtime 保留逻辑，再评估是否推广到 `skillScripts`、`skillSourceDirs`。
4. **兼容性验证清单**（主测试）：
   - 用当前版本的旧配置样例加载、提交、再保存，磁盘条目字段顺序/状态剥离不变；
   - 配置窗口复用/重载后 `executionCount`、`lastModifiedTime` 仍由合并逻辑保留；
   - 空/缺字段/旧条目容错；
   - `cmd` 菜单刷新、双击回填、菜单执行计数等调用方回归。

**估算**：`cmdPresets` 具名化可以消掉大量重复的 `list(nth(0 p) nth(1 p) ...)` 重建，但新增 codec/构造代码，**净行数预计在 -50 到 +50 之间，不能承诺大幅减行**；价值主要在于消除字段顺序错误、让菜单/UI/后端共用字段语义。

---

## 六、后端工具与模块内聚

### 6.1 可直接处理的重复

| 候选 | 位置 | 现状 | 建议 | 估算 |
| --- | --- | --- | --- | --- |
| 无引用内部函数 | `b_cmd.il` 第 142–153 行 | `GLTi_addSingleFileCmd_removeByName` 在 src、test 均无引用（仅旧辅助函数记录提及） | 删除 | 约 11–12 行 |
| 递归建目录重复 | `b_file_io.il` 第 131–156 行、`b_persistence.il` 第 158–182 行 | 两段几乎相同的“isDir → 父目录递归 → createDir”逻辑，各约 25 行 | 在 `b_file_io.il` 提供 `GLTi_ensureDirectory`/复用 `GLTi_writeCmdFile_createDirs`，持久化层调用它 | 约 25 行 |
| 父目录提取重复 | `u_path.il` 第 104 行、`b_file_io.il` 第 98/141 行、`b_persistence.il` 第 121/167 行 | 多处使用 `pcreReplace(pcreCompile("/[^/]+$") ...)` | 在 `u_path.il` 提供 `GLTi_pathDirName` 或等价工具 | 约 5–10 行 |
| 非负整数校验正则 | `u_validation.il` 38 行、`f_basic_config.il` 161 行 | 同一正则两处 | 视需要抽纯校验 helper | 0–5 行，主要是一致性 |

本节后端项合计约 41–52 行；连同第三节 UI 的 hint/选中项映射/注释清理约 73–88 行，低风险合计约 114–140 行（摘要保守取约 120–140 行）。

### 6.2 微型 `u_*` 的内聚与模块合并

| 文件 | 行数/过程 | 生产调用方 | 合并评估 |
| --- | ---: | --- | --- |
| `u_persistence_codec.il` | 33 / 2 | 仅 `b_persistence.il` | 与持久化 Schema 高度相关；可并入 `b_persistence.il`，文件数 -1；但 `u_persistence_codec_tb.il`、`b_persistence_tb.il`、`f_bootstrap_tb.il` 的加载路径需改 |
| `u_validation.il` | 48 / 1 | 仅 `f_window_lifecycle.il` | 只服务配置校验；可并入前端调用方并改名 `GLTf_*`，但会改变前缀/测试加载；或保留为纯工具 |
| `u_cmd_support.il` | 76 / 3 | 仅 `b_cmd.il` | 与 CMD 规则同域；可并入 `b_cmd.il`，文件数 -1；但 `u_cmd_support_tb.il` 及 `b_cmd_tb.il` 加载器需改 |

- **对“合并后能否减行”的判断**：这些文件的业务代码会整体迁移，主要只省文件头和空行（每文件约 8–15 行），`u_persistence_codec` 若并入持久化层更会被 codec 扩张抵消。**以减行为目的不值得**；若目标是减少文件数/装配项，可以合并且作为独立重构项评估。
- **测试隔离代价**：三个文件都有独立测试。合并后原先只需加载工具文件的测试要加载更大的模块（例如 `b_persistence` 需同时加载 `b_file_io`、`u_list_assoc`），单测依赖变重。这是保留微型 `u_*` 的合理理由。
- **`b_log.il` 保持原样**：`GLTi_writeLog` 约 115 行，是规范特许访问日志配置/计数器的单一边界函数，逻辑虽长但集中，拆成 helper 不减少行数且可能影响规范与测试；不属于瘦身目标。

### 6.3 装配与加载入口影响

- **`src/loader.il`**：当前只包含两行带本机绝对路径的 `loadi`/`GLT_init`（第 8–9 行），**不是模块清单，也不在装配 `ORDER` 中**。拆分/合并源码文件不需要为它调整装配顺序；只有在发布文件路径变更时才需改。
- **`tools/release.py`**：它不维护模块顺序，实际调用 `tools/ftp/assemble.py`（第 28、101–113 行）。文件增删/合并要更新的顺序在 **`tools/ftp/assemble.py` 第 16–41 行** 和 **`tools/wsl/build.py` 第 35–56 行** 两个 `ORDER` 列表中；`release.py` 本身无需因文件列表改。
- **已发现的装配漂移风险**（建议独立交运维/构建发布处理）：
  - 两个装配器各自维护一份 20 项 `ORDER`，任何新增文件漏改任意一处都会导致装配体缺函数；
  - `tools/wsl/build.py` 尾部预埋是 `simplifyFilename(get_filename(piport))`（第 65 行），`tools/ftp/assemble.py` 是 `get_filename(piport)`（第 65 行）；当前 `release/GL_Tools.il` 的尾部与前者一致。不同入口构建出的产物尾块不一致，应合并为一处 ORDER/初始化块来源。
- **`tools/ftp/sync.py`**：动态扫描 `src/**/*.il`，不维护顺序；但它会校验 `src`+`tb`+`release` 上传文件的 basename 唯一性（第 35–46、154/160 行）。新拆分文件需避免与 TB 或其他源码重名。
- **测试加载器**：`test/tb/f_ext_interface_tb.il` 第 18 行、`test/tb/f_special_promoted_tb.il` 第 71 行只按路径加载 `f_ext_interface.il`；若拆分或重命名内部文件，必须同步改加载器。`test/tb/tb_util.il` 的 46 个包装桩也会在删除/重命名包装函数时全部受影响。
- **测试依赖矩阵**：`test/docs/tb_dependency_matrix.md` 的条目与当前 `test/tb/` 实际文件清单已不完全一致（矩阵提到的若干 special/aggregator TB 当前不存在）；做文件重排前应由主测试先同步，否则容易漏改加载配置。

---

## 七、分档重构路线图、文件级预估与 1529 条 TB 影响

### 7.1 路线图

**第一阶段：低风险清理（建议立即排期）**

- 删除 `GLTi_addSingleFileCmd_removeByName`、过时注释代码；
- 抽 `GLTi_pathDirName`、合并递归建目录；
- 抽 `GLTf_pathHintRefresh` 并保留三个原包装函数名；
- 抽选中项映射 helper 并保留三个原函数名；
- （可选）统一非负整数校验 helper。
- 交付方式：建议 2–3 个小 PR，每个 PR 只做同类改动；保持公开/内部函数名和文件路径不变。
- 回归要求：20 个主测试模块全跑；预期 1529 PASS / 0 FAIL 基线不变（若有新增断言另计）。

**第二阶段：中风险分步（按需排期，建议先做 1 个试点）**

- 2A（推荐试点）：`cmdPresets` 内存记录 → DPL + 旧盘格式 codec；随后评估 `skillScripts`、`skillSourceDirs`。
- 2B（可选）：合并单消费的 `u_persistence_codec` / `u_cmd_support`；`u_validation` 留到有明确文件数目标时再定。
- 2C（可选、非减行）：为 3 个 ReportField 或重复字段选项抽 UI 构造 helper；**不建完整表格驱动框架**，除非后续需要动态生成多表单。
- 2D（中风险、当前不建议启动）：把 UI 状态合并成单个状态表/记录；如确有需要，另立设计并评估规范状态域。

**第三阶段：不建议动（保持现状）**

- 删除控件包装层、把测试桩改成另一套 UI 适配层；
- 字段级 `?callback` 恢复/重写 modify-blur 生命周期；
- 重写菜单树为扁平表/重做 CIW 渲染；
- 修改磁盘配置格式或状态真相源（`loadedPaths` vs `status`）；
- 为了减行引入 `defstruct` 持久化记录或把 table 写入配置。

### 7.2 文件/模块级量化预估（粗略）

| 文件/模块 | 候选动作 | 估算净变化 | 备注 |
| --- | --- | ---: | --- |
| `src/backend/b_cmd.il` | 删无引用 helper | -11~-12 | 零测试引用 |
| `src/frontend/f_basic_config.il` | 删废弃注释、hint 去重 | -25~-35 | 保留现有函数名 |
| `src/frontend/f_cmd_management.il` | hint 去重、选中项 helper、清理 | -10~-20 | 同上 |
| `src/frontend/f_skill_management.il` | 删废弃注释、选中项 helper | -30~-40 | 同上 |
| `src/backend/b_file_io.il` | 复用统一建目录/父路径 helper | -15~-25 | 行为需保持一致 |
| `src/backend/b_persistence.il` | 删本地 ensureDir、调用公共 helper | -20~-25 | 测试 b_persistence_tb |
| `src/utils/u_path.il` | 新增 dirname helper（可能小幅增加） | +5~+10 | 供其他文件复用 |
| `src/frontend/f_window_lifecycle.il` | 报表字段/按钮局部 helper（可选） | -10~+10 | 非全表驱动 |
| 其余文件 | 低风险注释/helper 清理 | -5~-15 | 视执行范围 |
| **低风险合计** | — | **约 -120~-140** | 约 2%~2.5% 总行数 |

中风险部分：

- `cmdPresets` / `skillScripts` 具名化：代码行数净变化不确定，预计 **-50 ~ +50**；主要收益是消除约 150+ 处与预设/脚本条目有关的魔法下标。
- 微型 `u_*` 合并：每个文件约 -8~-15 行（主要是文件头），但测试依赖变重、文件数 -1/项。
- 完整 UI 表驱动：预计 **0 ~ +30** 行（很可能不省行），不作为减行目标。
- 状态表收敛：预计 **0 ~ +30** 行或更多，且要改 148+ 处 `GLTv_config` 等引用，不建议。

### 7.3 对现有 1529 条 TB 回归用例的影响

P-004 记录的全量 20 模块回归基线为 **1529 PASS / 0 FAIL**（详见 [P-004 卡片](../test/bugs/未关闭/P-004-menu-api-rebuild-behavior-mismatch.md)）。按当前 `report/detail/` 日志的 PASS 分布（合计约 1540，量级接近；以实际回归为准），前端 9 个模块约占 925 条，后端 5 个约 347 条，工具 6 个约 268 条。

| 改动类别 | 预计受影响 TB | 影响方式 | 预计断言改动 |
| --- | --- | --- | --- |
| 第一阶段低风险去重/删死代码 | `b_cmd_tb`、`b_file_io_tb`、`b_persistence_tb`、`f_basic_config_tb`、`f_cmd_management_tb`、`f_skill_management_tb` 等对应模块 | 若保留函数名/文件路径，仅内部实现变化 | **0**（建议新增少量点测，不改现有断言） |
| 字段级 wrapper 删除/通用原语替换 | 全部前端 TB（9 个，含 `f_special_promoted_tb`）与 `tb_util.il` 的 46 个桩 | 测试桩和调用路径全面变化 | 高，约 925 条前端断言需重新核验，不建议 |
| UI 局部 helper / 声明式表驱动 / UI 状态表收敛 | 全部前端 TB（9 个）及 `tb_util.il`；状态表收敛还涉及直接引用 `GLTv_*` 的 TB | 仅抽 helper 并保留包装名时影响较小；完整表驱动/全局状态表会改变构造方式或全局引用 | 中到高；完整方案需 UI 专项回归，低风险阶段不做 |
| `cmdPresets`/`skillScripts`/源目录改为 DPL | `b_cmd_tb`、`b_persistence_tb`、`b_script_tb`、`f_cmd_management_tb`、`f_skill_management_tb`、`f_menu_tb`、`f_window_lifecycle_tb`、`f_bootstrap_tb`、`f_special_promoted_tb`、`u_cmd_support_tb`、`u_persistence_codec_tb` 等约 11 个模块 | 测试中大量 `nth` 断言、配置样例、codec 断言要改 | **约 775 条断言所在模块**（按当前日志约 50%），需专项回归 |
| `f_ext_interface.il` 拆分/重命名内部文件 | `f_ext_interface_tb`（约 422 PASS）、`f_special_promoted_tb`、相关加载器 | 仅加载路径变化时可保留断言 | 断言 0，加载器必改；需全量回归 |
| 微型 `u_*` 合并 | `u_validation_tb`、`u_persistence_codec_tb`、`u_cmd_support_tb`、`b_persistence_tb`、`f_bootstrap_tb`、`f_window_lifecycle_tb`、`f_special_promoted_tb` 及加载器 | 加载依赖和测试隔离变化 | 断言数不变，加载器/前置加载需改 |
| 字段 `?callback` 恢复 | **1529 条 headless 回归基本无法覆盖**（需 GUI 驱动） | 手工/自动化 UI 验证风险 | 超出无头 TB 覆盖范围；本次实机已证明存在级联风险 |

**结论**：低风险阶段可以在不改现有断言的前提下完成；中风险阶段应由主测试按模块分批改造断言/加载器并全量回归。任何触及字段回调生命周期的改动都不能用现有 1529 条 headless 用例兜底。

### 7.4 Normative Spec 边界点

| 边界 | 相关规范 | 重构时注意 |
| --- | --- | --- |
| `GLT_*` 签名、返回元组、错误/冲突语义 | [4-公开API与插件扩展规范.md](../spec/design-concepts/4-公开API与插件扩展规范.md) | 菜单/插件重构不得改名或改变返回形态；P-004 的“不自动重建菜单”定案需保持 |
| 配置磁盘 Schema、`skillScripts` 磁盘 3 元/内存 4 元、`cmdPresets` 字段语义与运行期字段剥离 | [3-后端接口与持久化格式.md](../spec/design-concepts/3-后端接口与持久化格式.md) | 可以换内存容器，不能改变写盘顺序/Schema；运行期 `status`、计数字段合并规则不变 |
| 路径字段校验与提示语义、Submit 原子顺序、CMD 三模式 | [2-前端UI与交互契约.md](../spec/design-concepts/2-前端UI与交互契约.md) | 去重要保留消息文本与错误行为；路径字段不能改为依赖失焦 |
| 三层单向依赖、Backend 无状态/UI 隔离、日志例外、全局符号集中与前缀 | [1-整体架构与分层契约.md](../spec/design-concepts/1-整体架构与分层契约.md) | 合并模块不得反向依赖；新增内部符号遵守 `GLTf_`/`GLTi_`/`GLTv_`；状态表如引入须保持域边界 |
| 测试与问题卡流程 | `test/bugs/README.md`、`test/README.md` | 改动后由主测试出结论，销卡侧最终关闭；本报告不关闭 P-006 |

`1-整体架构与分层契约.md` 明确“不约束内部文件名与函数名”、`3-后端接口与持久化格式.md` 明确“内存容器可随重构演进”，因此上表的低/中风险项若保持公共行为和磁盘 Schema，不需要为此改写规范；若选择改变磁盘格式、去除 `status`、或恢复失焦回调等，则必须先由 `spec设计` 评审修订。

---

## 八、决策建议、残留风险与交接

### 8.1 建议

1. **采纳第一阶段**（约 -120~-140 行）：由主设计完成内部去重；保持所有现有内部函数名、文件路径和消息文本；主测试跑 20 模块回归，预期 1529 基线不降。
2. **第二阶段先立项 `cmdPresets` 具名化试点**：只改内存记录与 codec，不改磁盘格式；保留旧配置兼容；先在一个 PR 中完成 UAT 和主测试断言迁移，再决定是否推广到 skillScripts/sourceDirs。
3. **第一阶段暂不做**：控件包装层整体删除、完整 UI 表驱动、UI 状态表收敛；其中完整 UI 表驱动/状态表收敛留待第二阶段按需评估（预计不减行）；微型 `u_*` 合并仅在有减少文件数目标时作为独立项。
4. **独立处理**：两个装配器的 ORDER/初始化块漂移，由运维/构建发布合并为单一来源；`src/loader.il` 与卡片中的 `src/main.il` 路径需在文档/卡片中同步澄清。
5. **多版本兼容**：本次已验证的关键项（序列化结果、通用 `get` 路径访问、符号回调生命周期）在 IC618 与 IC231 上结果一致；IC617 未安装，若支持 IC617 需在落地前补一次同样的最小探针（DPL 往返、通用 `get`、字段回调生命周期）。

### 8.2 主要残留风险

- **TB 测试桩是包装层的生命线**：任何包装删除都会改变 49 个测试桩和全部前端 TB 的隔离方式，故不纳入本轮。
- **行数收益有限**：低风险项约 2%~2.5%，中风险项可能行数持平甚至增加；请以去掉重复规则、降低字段顺序错误为验收目标，不要以“大幅减行”作为阶段门槛。
- **defstruct 重载陷阱**：若未来引入记录结构，槽位变化会使旧实例失效；本次推荐只用 DPL 作为内存记录 + 持久化 codec，避免该风险。
- **旧配置与运行期合并**：`cmdPresets` 的 `executionCount`/`lastModifiedTime` 合并依赖列位置；改具名记录时必须先改这段逻辑并加组合回归。
- **多版本环境**：IC617 未实测，IC231 只做了关键探针；正式发布前需要在目标版本执行最小验证集。

### 8.3 交接

- `spec设计`：复核 §7.4 的边界点与“无需改规范”的结论；若同意 `cmdPresets` 具名化试点，评估是否需要在规范中补充“内部容器可演进、磁盘继续兼容”的说明。
- `主设计`：按第一阶段清单排期；实施时保留内部函数名/文件路径，先小 PR；`cmdPresets` 试点单独 PR。
- `主测试`：为第一阶段准备 20 模块回归；若进入第二阶段，同步调整上文列出的 11 个模块的断言和加载器；补充旧配置往返回归；文件增删时同步 `test/docs/tb_dependency_matrix.md` 与实际加载器。
- `运维/构建发布`：处理 `tools/ftp/assemble.py` 与 `tools/wsl/build.py` 的 ORDER 双维护及尾部初始化块漂移。
- 本报告的验收对照：
  - [x] 覆盖前端 UI、菜单注册表、状态管理、后端工具四块瘦身评估；
  - [x] 给出分档路线图与对 1529 条 TB 的影响评估；
  - [x] 明确 Normative Spec 边界点；
  - [ ] 待 `spec设计` 复核后由 `销卡侧` 关闭。

---

## 附录 A：实机探针关键证据

### A.1 序列化（IC618；IC231 结果相同）

```text
P006-P1B types rec=P006Rec dpl=list alist=list tbl=other
P006-P1B rec->name="cmd1" get-rec=("cmd1") get-dpl=("cmd1") get-alist=(nil)
P006-P1B printfL-rec=("P006Rec@0x4e7bb020")
P006-P1B printfL-dpl=("(nil name \"cmd1\" path \"/tmp/a.il\" count 3)")
P006-P1B printfL-tbl=("table:P006Tbl")
P006-P1B READ alist ... equal=t
P006-P1B READ dpl ... equal=t
P006-P1B READ defstruct errset=(_ilAddrToObj('P006Rec ptrnum@0x4c9de0b0))
P006-P1B READ table errset=((table:P006Tbl))
```

`defstruct` 重载（IC618 与 IC231 相同）：

```text
*WARNING* defstruct: Redefining Structure P006R.
*Error* defstruct: master/instance mismatch - P006R
x still a=nil b=nil
```

### A.2 通用控件路径访问（IC618 与 IC231 相同）

```text
P006-P2 pathGet cacheField => cacheDirField type=other
P006-P2 cacheField value="/tmp/p006_probe/cache/" wrapper=("/tmp/p006_probe/cache/") equal=t
P006-P2 generic set value => (t)
P006-P2 after generic set: field="/tmp/p006_probe/pathset/" wrapper="/tmp/p006_probe/pathset/"
P006-P2 srcBtn=removeSourceButton enabled-before=(nil)
P006-P2 generic set enabled => (t)
P006-P2 srcBtn enabled-after=(t)
P006-P2 pathGet missing => (nil)
```

### A.3 modify/blur 回调（GUI，Xvfb + xdotool）

复现脚本的核心字段与回调：

```lisp
hiCreateStringField(?name 'P006_f1 ?prompt "F1:" ?value "abc"
  ?editable t ?enabled t
  ?modifyCallback 'P006_modSym ?callback 'P006_blurSym)
;; blur 回调中执行字段回写（模拟旧 BlurCB 的规范化）：
;; o_field->value = strcat(o_field->value "_")
```

事件日志首部（IC618；一次输入后已产生 792 对 MOD/BLUR，共 1585 行，随后人工终止）：

```text
FORM-DISPLAYED
MOD sym latest="X" source=t value="X"
BLUR sym value-before="X"
MOD sym latest="X_" source=t value="X_"
BLUR sym value-before="X_"
MOD sym latest="X__" source=t value="X__"
BLUR sym value-before="X__"
...
```

只绑 `?modifyCallback` 的字段：输入序列 `MOD-ONLY ...`，无 BLUR；只绑符号 `?callback` 的字段：真实失焦时才出现 `BLUR-SYM-ONLY`。字符串 `?callback` 可单独正常工作；字符串 `?modifyCallback` 在 IC618 上产生 `*Error* eval: not a function - '<fieldName>`。

### A.4 复现环境

```text
主机：wsl-gent
IC618：/opt/eda/cadence/IC618（Virtuoso 6.1.8-64b）
IC231：CDSHOME=/opt/eda/cadence/IC231，调用 /opt/eda/cadence/IC231/bin/virtuoso
X display：Xvfb 127.0.0.1:150（无头）；GUI 回调探针使用独立的 Xvfb :192 + openbox + xdotool
临时目录：/tmp/p006_probe（不属于仓库交付物）
```

IC617 在本机未安装，未验证。

---

## 附录 B：逐文件规模

| 文件 | 行数 | 过程数 |
| --- | ---: | ---: |
| `src/backend/b_cmd.il` | 435 | 10 |
| `src/backend/b_file_io.il` | 177 | 6 |
| `src/backend/b_log.il` | 134 | 1 |
| `src/backend/b_persistence.il` | 226 | 6 |
| `src/backend/b_script.il` | 136 | 2 |
| `src/frontend/f_basic_config.il` | 185 | 9 |
| `src/frontend/f_bootstrap.il` | 96 | 2 |
| `src/frontend/f_cmd_management.il` | 774 | 27 |
| `src/frontend/f_ext_interface.il` | 774 | 24 |
| `src/frontend/f_globals.il` | 42 | 0 |
| `src/frontend/f_menu.il` | 281 | 9 |
| `src/frontend/f_skill_management.il` | 464 | 23 |
| `src/frontend/f_widget_wrappers.il` | 250 | 49 |
| `src/frontend/f_window_lifecycle.il` | 493 | 10 |
| `src/loader.il` | 9 | 0 |
| `src/plugins/GLT_debug_tools.il` | 254 | 9 |
| `src/plugins/GLT_extract_connectivity.il` | 468 | 9 |
| `src/plugins/GLT_lib_swap.il` | 53 | 1 |
| `src/utils/u_cmd_support.il` | 76 | 3 |
| `src/utils/u_list_assoc.il` | 76 | 5 |
| `src/utils/u_path.il` | 109 | 7 |
| `src/utils/u_persistence_codec.il` | 33 | 2 |
| `src/utils/u_string.il` | 152 | 7 |
| `src/utils/u_validation.il` | 48 | 1 |

> 统计口径：`Get-Content` 行数、`^\s*procedure\(` 定义数；非注释行按“去掉空行和整行 `;` 注释”计算。与卡片引用的历史数字存在少量提交波动。
