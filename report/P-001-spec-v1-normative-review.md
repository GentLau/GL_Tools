# P-001 独立评审报告：不通过

| 项 | 内容 |
| --- | --- |
| 评审岗位 | spec评审（范围 3 独立评审，对 `spec/` 只读） |
| 评审日期 | 2026-12-16 |
| 评审基线 | Git HEAD `a9344ba`（评审输入快照，评审开始时工作树干净）；Spec Release ID `SPEC-2026-12-16-r1`；Normative 内容哈希 `7c02ab2bdcb61d3164199e189cdb37fd437929b9db754648d65529dbf4cc3185` |
| 评审对象 | `spec/README.md` 与 `spec/design-concepts/` 下 4 份 Normative Spec |
| 对照代码 | 当前 `src/`（相对 `ac75e170` 的功能性差异仅 P-003 去重与 P-004 注释/测试，不影响本报告结论）及 `tools/`、`release/GL_Tools.il` |
| 交叉验证 | 3 个独立评审子代理同题并行复核；本报告为合并后经主评审逐项复核的结果 |
| **结论** | **不通过，退回 `spec设计` 修订后复审；旧 11 份草稿在复审通过前不得删除或归档** |

> 评审期间发生过并发提交（`aa87b98` P-003/P-004、`2d00bfa` P-002 截图、`725a9e5` P-005 调研、`a9344ba` Spec 基线治理）。本报告以最终干净快照为准；早先快照中的 `assets/` 未跟踪问题已随 `2d00bfa` 解决，不列为缺陷。

---

## 1. 结论摘要

- 未发现 C 级（功能无法实现的根本缺陷）。
- 发现 **H 级 10 项（阻断）**、**M 级 17 项（其中多项为退场前置）**、**L 级 8 项**，另有 5 项实现侧发现需主设计另行跟踪。
- `python tools/check_spec.py` 通过：Normative 哈希、4 份文档头、**29 条相对链接**、3 处跨文档章节引用、编号标题唯一性均通过。
- 11 份旧稿的 `Supersedes` 覆盖完整（各被且仅被 1 份新稿覆盖），但存在旧契约净丢失与外部断链风险，不能直接清理。
- 阻断项至少包括：**H-01 ~ H-10**，以及 **M-01（P-004 已定案但规范仍写“待核定”）**。退场前还必须关闭 M-02 ~ M-08、M-10、M-11，防止删除旧稿后丢失契约或留下断链。

---

## 2. 阻断级问题（H）

### H-01 装配体与 `loader.il` 的描述与仓库工具链不符

- **出处**：`spec/design-concepts/1-整体架构与分层契约.md` §1 术语“装配体”（L19）、§5.2（L94-95）、§4（L71 对 `GLTv_bootstrap` 的写入/只读声明）。
- **问题**：规范称装配体由 `src/loader.il` 与 `tools/release.py` 按依赖顺序合并生成，开发态由 `src/loader.il` 按 `utils → backend → frontend` 顺序加载。实际 `src/loader.il` 只是带本机硬编码路径的运行期快捷脚本；真正定义装配顺序的是 `tools/ftp/assemble.py` 和 `tools/wsl/build.py`，`release.py` 只是调用 `assemble.py`。装配体末尾还会预埋 `GLTv_bootstrap.loaderFilePath`，因此并非“首次 `GLT_init` 写入后只读”。
- **对照证据**：
  - `src/loader.il:8-9`：仅 `loadi("/share/jtliu/GLT_env/release/GL_Tools.il")` 与带硬编码配置路径的 `GLT_init(...)`，不加载源码模块，也没有被合并进装配体。
  - `tools/ftp/assemble.py:16-41`：ORDER 自 `frontend/f_globals.il` 起，随后 utils → backend → frontend；`:62-65` 预埋 `get_filename(piport)`；文件头注明完整构建用 `tools/wsl/build.py`。
  - `tools/release.py:28,101-113`：调用 `tools/ftp/assemble.py`，并承担版本更新、git commit/push、FTP 上传。
  - `tools/wsl/build.py:35-67`：存在另一份重复 ORDER，预埋 `simplifyFilename(get_filename(piport))`；当前 `release/GL_Tools.il` 尾部与 `build.py` 的 `simplifyFilename(...)` 一致，与 `assemble.py` 不一致。
- **修订方向**：以唯一定义的装配入口为准改正术语与 §5.2；将 `src/loader.il` 改为“运行期快捷加载示例”，写明 `loaderFilePath` 的装配期预埋、`release.py` 的版本/提交/上传职责，并说明两条装配路径的差异与收敛计划。`GLTv_bootstrap` 写入方表需补充“装配期预埋”。

### H-02 “只有 `b_log` 可访问全局状态”的不变量与 `u_path` 矛盾

- **出处**：`1-整体架构与分层契约.md` §2 不变量 3（L51）及 Utils“纯函数”定位（L40-41）；`3-后端接口与持久化格式.md` §1（L11）。
- **问题**：规范称 `b_log.il` 是唯一允许 Backend 访问全局状态的特例，其余后端与工具模块一律参数传数据；实际 Utils 的 `GLTi_pathToAbsolute` 直接读取 `GLTv_bootstrap.configFilePath`，并被 Backend 普遍间接调用。Utils 因此不是无全局依赖的纯函数层。
- **对照证据**：`src/utils/u_path.il:98-109`（`:100` 注释自标“特许读取：GLTv_bootstrap.configFilePath”，`:101-108` 实际读取）；`b_file_io.il`、`b_persistence.il`、`b_cmd.il`、`b_script.il`、`b_log.il` 均经它间接依赖。
- **修订方向**：二选一并同步 doc1/doc3：① 将 `u_path` 明确增列为第二个特许读取点并写清只读边界；或 ② 改 API 由调用方传入基准目录，消除全局依赖。不能保留“唯一特例”的错误表述。

### H-03 插件隔离不变量被内置示例插件直接违反

- **出处**：`1-整体架构与分层契约.md` §2 不变量 5（L53）及 L44 插件说明；`4-公开API与插件扩展规范.md` §4（L85-87 将 `GLT_debug_tools.il` 列为现有内置示例）。
- **问题**：规范要求 `src/plugins/` 内置插件与第三方插件同级，仅通过公开 API 接入、不依赖内部 `GLTf_/GLTi_`、不直接读写 `GLTv_*`；实际内置诊断示例大量直接读取全局并调用内部工具。
- **对照证据**：`src/plugins/GLT_debug_tools.il:176-186` 直接读取 `GLTv_version`、`GLTv_logLineCount`、`GLTv_doneInProgress`、`GLTv_bootstrap`、`GLTv_config`、`GLTv_registry`；`:212-215` 调用 `GLTi_assocGet`。
- **修订方向**：要么将 `GLT_debug_tools` 重构为仅用公开 API（或新增公开诊断快照接口），要么在 doc1/doc4 中将其明确为“受控只读诊断例外”，限定可读取的全局变量白名单。不能同时宣称绝对隔离又把它作为示例。

### H-04 脚本加载/执行契约写成 `loadi`，实现使用 `load`

- **出处**：`3-后端接口与持久化格式.md` §2 第 24 行（`errset(loadi(...))` 捕获真实错误）、第 25 行（`executeFile` 按文件 `loadi` 执行）。
- **问题**：`loadi` 不因加载失败产生信号，无法实现同句承诺的“捕获真实错误”；实际实现刻意使用 `load + errset`。此外第 25 行称 `executeFile` 返回 `(path ok errMsg)`，成功项的第三元素实际是 `t`，失败项才是错误文本。
- **对照证据**：`src/backend/b_script.il:103,114-118`（注释“使用 load + errset 替代 loadi 以正确检测加载失败”）；`src/backend/b_cmd.il:349-360,363-370`。
- **修订方向**：两处改为 `load` + `errset` 的准确口径，并写清 `errset.errset` 的捕获时机与 `GLTi_executeFile` 成功/失败第三元素语义；表达式执行处明确为 `evalstring`。

### H-05 “所有路径后端入口统一绝对化”的不变量不成立，相对路径基准未定义

- **出处**：`1-整体架构与分层契约.md` §2 不变量 4（L52）；`3-后端接口与持久化格式.md` §1（L12）；`2-前端UI与交互契约.md` §3（L72）。
- **问题**：规范称所有消费磁盘路径的后端接口在入口统一转绝对路径，调用方可传入相对路径。实际持久化 `GLTi_loadConfig`/`GLTi_saveConfig` 入口未归一化，CMD 单行/多行新增会把未归一化的路径存入 preset 并用原始字符串做冲突判定；`GLTi_pathToAbsolute` 只处理 `./` 前缀，且以**配置文件所在目录**为基准，不是当前工作目录——规范未写该基准。
- **对照证据**：`src/utils/u_path.il:101-108`；`src/backend/b_persistence.il:19-43,118-139`；`src/backend/b_cmd.il:32-53,208-252`；`src/utils/u_cmd_support.il:43-66`。
- **修订方向**：明确 `./` 的解析基准与非法路径形态；要么收窄规范为“在文件 I/O 函数内部归一”，要么补齐各后端入口的归一化与测试。

### H-06 校验语义三处互斥，“校验失败即中止”在实现中不可达

- **出处**：`2-前端UI与交互契约.md` §2.1（L52“非法输入阻止提交”）、§3（L74“Submit 入口集中执行规范化与非法值回退”）、§5.2（L95“整窗采集与校验（失败即中止）”）。
- **问题**：路径类字段的设计是非法时回退已保存值、不阻塞流程；`GLTf_validateConfigData` 永远返回 `(t ...)`，`GLTf_submitCB` 的“校验失败即中止”分支为死代码；`maxLogLines` 的非法值由字段 `modifyCallback` 拦截，并非 Submit 时中止。规范同时给出三种互斥语义。
- **对照证据**：`src/utils/u_validation.il:10-46`（注释“非法时回退到已保存值，不阻塞流程”）；`src/frontend/f_window_lifecycle.il:350-396,414-418`；`src/frontend/f_basic_config.il:158-171`。
- **修订方向**：在 doc2 单点定稿每个字段的非法处理方式（字段级拒绝 / 回退已保存值 / 真正阻断提交），并据此修订另两处及实现/测试。

### H-07 `Remove` 删除命令模式物理文件的破坏性副作用缺失，`cmdPresets.type` 取值也未定义

- **出处**：`2-前端UI与交互契约.md` §2.3（L67 仅写“`Remove` 删除选中预设”）；`3-后端接口与持久化格式.md` §3.3（L65 将 `type` 仅写作“预设类型标识 / symbol/string”）。
- **问题**：命令模式 preset 被 Remove 时会调用后端删除 `<cmdSavePath>/<name>.il` 物理文件（失败不阻塞），文件模式仅删除引用。规范既没有披露该副作用，也没有定义 `type` 枚举；旧稿 `h_01_UI_design.md:305` 曾明确记载。删除发生前无确认，存在数据丢失风险。
- **对照证据**：`src/frontend/f_cmd_management.il:436-464`（`:450-451` 为删除判断）；`src/utils/u_cmd_support.il:69-75` 及 `src/backend/b_cmd.il:101,252,322` 写入 `'file`/`'cmd`。
- **修订方向**：在 doc2/doc3 写明 `type ∈ {'file, 'cmd}`、两类 Remove 的不同后果、删除失败处理以及是否需要确认；若无意删除文件，应先改实现。

### H-08 `parent` 路径示例 `"/Tools/Layout"` 会被实际拒绝

- **出处**：`4-公开API与插件扩展规范.md` §2.2（L40）。
- **问题**：实现要求 `parent` 既以 `/` 开头又以 `/` 结尾，`"/Tools/Layout"` 因缺尾斜杠返回 `'error` 并被拒绝；规范将其列为合法示例。另实现也接受空字符串 `""` 作为根层级，未在规范中说明。
- **对照证据**：`src/frontend/f_ext_interface.il:117-144`（`:131-134` 检查尾 `/`，`:124-125` 空串视为根）；`:687-703` 对非法 parent 返回 `Invalid parent path`。
- **修订方向**：改示例为 `"/Tools/Layout/"`，写清前导/尾随斜杠、`"/"`/`nil`/`""` 的根等价规则及非法路径返回值；若希望兼容无尾斜杠则先改实现并补测试。

### H-09 Add 成功后“清空输入区”与实现不符

- **出处**：`2-前端UI与交互契约.md` §4（L86）。
- **问题**：规范承诺成功影响链包含“清空输入区（多行模式仅保留未通过项）”。实际单行文件、命令模式成功后都不清空 Name/Command 输入，多行全部成功时也不清空；仅多行有剩余项时会回填 Command，且 Name 非空时只清空 Name。旧稿 `h_补充_add_button_execution_paths.md:481-489` 的成功影响链也无此条。
- **对照证据**：`src/frontend/f_cmd_management.il:196-261,264-334,337-392`（成功分支未见清空）。
- **修订方向**：删除该承诺，或按三种模式明确定义要清空的字段并同步实现与测试。

### H-10 写盘失败/取消后的恢复语义缺失，内存与磁盘可能不一致

- **出处**：`2-前端UI与交互契约.md` §5.2（L95“写盘失败询问重试一次”）、§5.4（L97“取消…不写盘”）。
- **问题**：提交时 `GLTv_config` 更新与脚本加载发生在写盘之前；写盘失败且用户拒绝重试后实现直接 `return(nil)`，不回滚配置、不从磁盘重载、不刷新菜单，内存已领先磁盘。页内 Add/Remove/Toggle 也实时写 `GLTv_config`，Cancel 只清句柄与重入锁，不回滚。旧稿 `h_01_UI_design.md:48-50` 曾明确“放弃→从磁盘重载配置→重建菜单→关闭窗口”，新稿未承接也未声明改为现行为。
- **对照证据**：`src/frontend/f_window_lifecycle.il:420-441,461-466`；`src/frontend/f_skill_management.il:40-42`；`src/frontend/f_cmd_management.il:203,344`。
- **修订方向**：明确写盘失败重试拒绝/二次失败后的内存、磁盘、菜单、窗口状态；明确 Cancel 是否丢弃页内内存编辑。若保留现行为，需说明并评估数据一致性风险；否则补实现与测试。

---

## 3. M 级问题（完整性/口径，含退场前置）

> **处置标记**：**阻断** = 复审通过前必须收口；**退场** = 删除旧稿前必须收口；**建议** = 建议同批修订。

| ID | 级别与处置 | 位置 | 问题与对照证据 | 建议 |
| --- | --- | --- | --- | --- |
| M-01 | M / **阻断** | doc4 §2.3 L55；P-004 | Normative 仍写“运行期动态增删是否自动重建待核定”，但主设计已定案方案 B（只更新 registry、不自动重建），代码/注释/TB 已按此提交；P-004 卡仍待 spec设计 同步。 | 改为确定条款：“菜单/插件注册与注销只更新 registry，不自动触发重建；重建时机见 doc2 §6.2”，并关掉 P-004 的规范同步待办。 |
| M-02 | M / **退场** | doc2 §4 L78-86 | 真值表用“文件路径格式”“合法标识”两个未定义词：实际文件行须以 `/` 或 `./` 开头且以 `.il`/`.ils` 结尾；名称正则 `^[A-Za-z0-9_-]+$`；自动命名会去扩展名、非法字符换 `_`、全非法回退 `untitled`；多行 Name 非空会确认并清空 Name 控件。旧稿有这些口径，新稿丢失。对照：`u_path.il:21-58`、`u_string.il:110-118`、`u_cmd_support.il:16-37`、`f_cmd_management.il:154-166,734-759`。 | 补齐模式判定、路径行判定、名称字符集、自动命名与多行 Name 交互，或链接到唯一 Owner。 |
| M-03 | M / **退场** | doc3 §1 L14-16、§2 L24-25 | 只定义 2/3 元组，未定义前端实际依赖的 `info` 载荷：CMD Add 的 `(mode opts hint popupMessage popupType)`、`remaining=(fileNotFound nameConflict pathConflict)`、`popupType ∈ {yes, overwrite, rename, info, nil}`、`GLTi_loadScripts` 的 `("" failures)`；§2 的“指令见前端 §4”指向的真值表并未定义该结构。旧稿 `h_02_backend_design.md:61,72` 曾定义。对照：`b_cmd.il:133-140,396-434`、`b_script.il:131-134`、`f_cmd_management.il:201-286`、`f_skill_management.il:303-323`。 | 在 doc3 补入这些载荷结构，或明确声明其归属（可由 `src/`/测试承接）并修正失效引用，避免退场后净丢失。 |
| M-04 | M / **退场** | doc2 §2.3 L67-68 | 遗漏用户可见交互：预设列表双击将 Name/Reminder/Command 回填（cmd 类型读物理文件内容）；`Run` 不计数、结果/失败反馈方式；“Refresh”在 mtime 变化时清零 `executionCount`；命令模式写盘失败 Retry 弹窗。对照：`f_cmd_management.il:497-534,93-127,576-597,367-384`；旧稿 `h_01_UI_design.md:302,350,357,360`。 | 在 §2.3/§4 以最小必要语义补齐；若有意识改变旧行为，需明确声明并同步测试。 |
| M-05 | M / **退场** | doc4 §1 L16、§2.1 L32 | `enabled` 参数/字段无语义说明，渲染器实际完全忽略（`f_menu.il:55-90` 未读取），nil 仍可点击；旧稿 `h_01_UI_design.md:437/469` 曾规定 nil 灰显。 | 定义并实现禁用语义，或在规范中明确“保留字段、当前不影响渲染”，并从旧稿迁移相应声明。 |
| M-06 | M / **退场** | doc2 §2.2 L60、§5.1 L92；doc3 §3.2 | “同步 `loadedPaths` 并刷新状态”语义不清；实现只追加不删除，`GLTf_rebuildSkillScriptStatusFromLoadedPaths` 按成员关系覆盖 status，导致 Reload 失败后可能仍显示 `loaded`，删除脚本后再加回也可能显示已加载。对照：`f_skill_management.il:436-463,328-349`、`b_script.il:113-129`。 | 明确 loadedPaths 是“曾成功加载集合”还是“当前已加载集合”，定义失败后状态并修实现/补测试。 |
| M-07 | M / **退场** | doc4 §2.3 L44-55 | 冲突表缺“目标位置已有同 label 节点（即使传入全新 id）”会被静默覆盖旧节点及其子树的规则；实现 `f_ext_interface.il:236-245,363-381` 如此，旧稿 `插件接口开发.md` 已有记载。 | 补充该行，说明覆盖后的旧 id 失效与子树清理行为。 |
| M-08 | M / **退场** | doc4 §1 L13-22、§2.2 L41-42 | 公开 API 表有多处精度问题：`GLT_init` 实际始终返回 `t`；`GLTv_registry` 加载时即非 nil，注册 API 的前置检查实际是加载检查而非 `GLT_init`；“全部核心 GLTv_*”的 `GLT_debug_state` 实际只打印 6 项；未列公开常量 `GLT_litePlugin_version`；显式 `id` 注册不校验前缀而删除强制 `GLT_Menu_ext_`；重复 `GLT_init` 会忽略新传入的 config/loader 参数。对照：`f_bootstrap.il:24-31,45-56,76`、`f_globals.il:23-30,39`、`f_ext_interface.il:342-344,725-739,766-774`。 | 修正表格/前置条件/常量清单；补“显式 id 需满足删除前缀”或改注册校验；写明重复初始化参数语义。 |
| M-09 | M / 建议 | doc3 §3.1 L33-44、§3.2 L50-51 | 默认值仅用于文件不存在/为空/加载失败；已有文件缺键时不逐键补默认（缺 `logConfig` 时日志会失败）；未知顶层键读取后写盘时会被丢弃。规范未说明。对照：`b_persistence.il:40-63,135-139`、`f_bootstrap.il:44-56`、`b_log.il:24-27`。 | 明确“仅整体回退默认”还是实现逐键合并；标明未知键保留/丢弃策略。 |
| M-10 | M / **退场** | spec/README L20、L42；doc1 L51-52；doc3 L11-16 | README 规定“非 owner 不得复制完整定义，仅摘要+链接”，但后端无状态/日志特许/路径绝对化在 doc1 与 doc3 重复，提交顺序在 doc1、doc2 重复。 | 为每个主题指定唯一 owner，其余改为摘要+链接；修订后按 README 基线治理更新哈希。 |
| M-11 | M / **退场** | report/第三方插件开发指南_V1.0Alpha.md:6,498；report/V0.9Beta用户测试问题记录.md:239 | 现役第三方插件开发指南两处 Markdown 链接到拟删除的 `spec/design-concepts/插件接口开发.md`；删除旧稿会造成活文档断链。历史问题记录也有旧稿引用。`tools/check_spec.py` 不检查 report 引用。 | 删除前将活指南链接改到 `4-公开API与插件扩展规范.md` 或对应新章节；历史引用加“已归档/已取代”说明；退场前全仓扫描旧文件名。 |
| M-12 | M / 建议 | doc1 L5；spec/README L21 | `Supersedes` 额外列出 `代码设计规范.md`，但实际在 `report/`，且只声称取代“架构与命名条款”；其余章节是否仍有效不清，`report/内部辅助函数记录.md:5` 仍引用它。P-001 的清理范围仅 11 份，存在误读/误删风险。 | 写明真实路径与范围，明确旧文件不进 11 份清理清单；确认剩余条款仍在何处生效。 |
| M-13 | M / 建议 | doc2 §2.3 L66、§3 L74、§4 L84 | 命令模式 Add 使用已保存的 `GLTv_config.cmdSavePath`，而编辑字段只在 Submit 时才写入 config；用户修改路径（Hint 显示 Save required）后直接 Add 仍写入旧保存目录。规范未说明当前输入值与已保存值的适用边界。 | 明确 Add 使用已保存值还是先应用当前路径；或修实现并补 UI 测试。 |
| M-14 | M / 建议 | doc3 §3.3 L68 | `executionCount` 描述为“本次运行累计成功执行次数”，但会随 Submit 写入 `cmdPresets` 配置并在后续会话读回；清零时机（mtime 变化/Refresh）只在运行期行为中说明。 | 明确计数范围、持久化与清零规则，使描述与 `GLTf_menuUpdateCmdEntry`/save/load 行为一致。 |
| M-15 | M / 建议 | doc4 §4 L85 | “插件脚本放于 `src/plugins/` 或 `skillSourceDirs` 中，随 `GLT_init` 或 Skill Management 加载时自注册”易误导：发布装配体不含 `src/plugins/`；`GLT_init` 只加载配置中的 `skillScripts`，源目录需先 Scan 再 Apply/Submit。 | 明确示例源码、发布产物、扫描、加入清单、加载、注册的完整路径与边界。 |
| M-16 | M / 建议 | doc3 §1 L14-16、§4.4 L78 | 统一失败返回约定与日志“失败仅告警、不中断”存在张力：`GLTi_writeLog` 文件写盘/轮转失败时仍返回 `(t "")`。 | 明确日志 API 是否为“尽力而为、失败也返回成功”的例外，或改实现返回失败。 |
| M-17 | M / 建议 | doc2 §5.1 L91 | “加载失败时回退至默认配置或缓存配置”概括过粗，未区分文件不存在、解析失败、窗口新建/复用四种情形；实际新建失败仅打 WARN，复用失败保留缓存，文件不存在且加载成功但为空时才用 defaults。 | 给出回退矩阵并与 doc3 的 load 返回语义对齐。 |

---

## 4. L 级与治理建议

| ID | 位置 | 问题 | 建议 |
| --- | --- | --- | --- |
| L-01 | doc2 L42、L58、L66、L68、L82-84 | 规范动作名与实机标签不一致：`Scan` vs `Scan & Add`、`CMD Save Path` vs `IL Save Path`、`Toggle All` vs `Insert All to Menu`/`Remove All from Menu`；截图底部含 `Help`，规范只列 4 个标准按钮；截图中的页签/字段名需逐一对应。 | 统一使用可见标签或声明“角色名与按钮文本映射”；补 Help 按钮说明。 |
| L-02 | doc2 L7、L74、L90-95、L114 | 范围声明“不规定像素坐标与逐控件内部函数名”，正文仍写 `GLTf_openConfigForm`、`GLTf_submitCB`、unwindProtect、`hiEnqueueCmd` 等；范围与内容不一致。 | 区分行为约束与实现附注；或将内部函数名改为行为描述，保留可追溯链接。 |
| L-03 | doc1 §4 L68-79 | 全局状态写入方表不完整：`GLTv_config` 还有 `f_window_lifecycle`、`f_menu`（CMD 计数）、`f_ext_interface`（debugOn/Off）写入；`GLTv_litePluginForms` 也由 `f_globals` 创建；`GLTv_bootstrap` 有装配预埋。 | 按实际模块补全，或明确“仅列主要业务写入方”的口径。 |
| L-04 | doc4 §3.2 L80 | “紧邻”定义与实现不一致：实现用 `prev` 仅在 LCV 类型间更新，中间夹普通参数不会打断联动；自动插入 cell 时的隐式 lib 绑定也需说明。对照：`f_ext_interface.il:526-572`。 | 写明“紧邻指相邻的 LCV 类型参数（忽略非 LCV 参数）”及自动插入规则。 |
| L-05 | doc4 §1 L11-20、§4 L86 | “全部 `GLT_*` 公开 API”与插件自定义 `GLT_*` 函数命名空间混用；`GLT_debugTools_*`、`GLT_libSwap_run` 等也以 `GLT_` 开头。 | 区分“核心公开 API”与“插件函数命名空间”，避免第三方误判稳定接口。 |
| L-06 | doc1 L96 | “凡文件 I/O、求值或外部调用均须 errset 包裹”过宽：HI 控件创建/显示、printf 等未包 errset；实际可执行红线应限定为文件 I/O 与脚本加载/求值。 | 限定 errset 红线的适用范围与例外。 |
| L-07 | doc4 L19 | `GLT_debugOn/Off` 只改内存、不写盘；打开配置窗口会从磁盘重载并覆盖 `GLT_debug`（仅掩码保留 cmdPresets 运行期字段）。规范未说明其为运行期临时开关。 | 标注内存临时语义、何时持久化、窗口重载后的取值来源。 |
| L-08 | spec/README L16、L42 | “Normative 唯一规范源”与“详细实现以 `src/` 代码为准”并存，未界定“详细实现”不包括已规定行为契约。 | 明确层级：行为契约以 4 份 Normative 为唯一源；规范未覆盖的实现细节以 src 为准；冲突须由 spec设计 裁决并修订。 |

---

## 5. 实现侧核对发现（建议主设计/主测试另行建卡，不直接作为规范修订项）

1. **统一返回形态违约**：`GLTi_executeExpr` 失败时返回 2 元组 `(nil reason)`（`b_cmd.il:384-393`）；`GLTi_addCommandCmd` 在 `pathConflict` + `action='overwrite` 时无 cond 分支命中，可能返回 `nil`（`b_cmd.il:296-340`），可经前端 overwrite 重试触发；`GLT_removeMenuItem` 失败时第三元素为 `nil` 而非表列的 `""`（`f_ext_interface.il:725-739`）。这些与 doc3 §1、doc4 §1 的返回契约不一致。
2. **litePlugin 缺省默认值**：doc4 §3.1 写 `'boolean` 缺省 `nil`，但表单默认值计算落到 `(t "")`（`f_ext_interface.il:531-538`），再传给 `hiCreateBooleanButton ?value`（`:450-452`）；实际选中状态需 Virtuoso 实机确认。数值参数缺省同样传 `""`。
3. **litePlugin 表单缓存**：节点 reload 覆盖 registry 元数据但不清 `GLTv_litePluginForms[id]`（`f_ext_interface.il:614-620,639-645,363-381`），旧表单可能继续复用；建议明确 reload 时缓存失效规则并补测试。
4. **构建链一致性**：`tools/ftp/assemble.py` 与 `tools/wsl/build.py` 维护两份 ORDER 且预埋表达式不同；当前 `release/GL_Tools.il` 匹配 `build.py`，不是 `assemble.py` 产物。另有 P-004 注释更新后未重新装配。建议收敛为单一构建源或明确两者差异再由运维统一发布。
5. **`GLTf_openConfigForm` OK/Apply/X 生命周期**：`GLTf_submitCB` 不关闭/销毁表单，`GLTf_cancelCB` 只置 `GLTv_windowForm` 为 nil 而无 `hiDestroyForm`。Standard HI 按钮是否自动关闭/销毁需实机确认；应与 doc2 §5 的“复用/取消”语义核对。

---

## 6. 链接、基线治理与旧稿退场核验

### 6.1 相对链接与 Spec CI

- 在 HEAD `a9344ba` 运行 `python tools/check_spec.py`：**通过**。
  - Normative 内容哈希与 README 一致（前 16 位 `7c02ab2bdcb61d31…`）；
  - 4 份文档头 `版本`/`日期` 有效；
  - 29 条相对 Markdown 链接可解析（含 doc2 的 4 个图位链接与 4 个图片嵌入）；
  - 4 份文档均无 JSON 块，编号标题唯一，3 处跨文档章节引用有效。
- 4 张截图已在 `2d00bfa` 提交，`spec/design-concepts/assets/` 不再是未跟踪目录；P-002 的截图/嵌入项已具备。`check_spec.py` 只覆盖 README + 4 份 Normative，不检查 `report/` 对旧稿的引用（见 M-11）。

### 6.2 Supersedes 覆盖

| 旧稿 | 新 Spec |
| --- | --- |
| `l_03_module_matrix.md` | doc1 |
| `h_01_UI_design.md` | doc2 |
| `h_补充_add_button_execution_paths.md` | doc2 |
| `l_06_workflows.md` | doc2 |
| `m_04_function_spec.md` | doc2 |
| `h_02_backend_design.md` | doc3 |
| `m_05_function_spec.md` | doc3 |
| `m_06_interface_spec.md` | doc4 |
| `插件接口开发.md` | doc4 |
| `轻量化注册方式设计方案.md` | doc4 |
| `统一注册节点函数设计方案.md` | doc4 |

- 11 份旧稿各被且仅被 1 份新稿覆盖，**没有遗漏或重复归属**；旧稿之间的互引仅在旧稿集合内。
- 额外列出的 `代码设计规范.md` 在 `report/`，不属于这 11 份，需按 M-12 界定范围。

### 6.3 退场状态与前置条件

- 截至评审快照，11 份旧稿仍在 `spec/design-concepts/`；README L21 已声明“待 P-001 评审通过后统一清理，不纳入基线、不作现行规范”，索引口径已同步，但清理动作尚未执行。
- 当前不满足退场条件：P-001 未通过；旧稿中的 Remove 物理删除、结构化载荷、模式/名称定义、Page3 交互、`enabled` 语义、写盘失败恢复、loadedPaths/status 等条款尚未完整迁入新稿（见对应 H/M 项）。
- 外部引用需先修复：`report/第三方插件开发指南_V1.0Alpha.md:6,498` 链接旧稿 `插件接口开发.md`；`report/V0.9Beta用户测试问题记录.md:239` 仍引用旧稿 `轻量化注册方式设计方案.md`。
- 退场完成后还需更新 `spec/README.md`（移除“待 P-001 评审通过后清理”状态）、按基线治理刷新哈希/Release ID，并重跑 `tools/check_spec.py` 与全仓旧文件名扫描。

---

## 7. P-001 验收清单对照

| 验收项 | 本次评审状态 |
| --- | --- |
| `spec评审` 输出评审结论（无阻断级冲突） | **已输出结论；结论为不通过，存在 H 级阻断及 M-01 未收口**（未满足） |
| 4 份新版 Spec 内部相对链接全部有效 | **已核验通过**：`tools/check_spec.py` 29/29 相对链接有效 |
| 旧 11 份草稿完成清理或归档，且 `spec/README.md` 索引同步 | 未执行；需先完成本次修订、旧稿内容迁移与外部引用修复 |
| 销卡侧复核关闭 | 待修订完成并复审通过后流转 |

---

## 8. 复审条件与建议动作

1. **spec设计**：按本报告关闭 H-01 ~ H-10，并同步 P-004 定案（M-01）；优先补齐退场前置 M-02 ~ M-08、M-10，处理 M-11 的外部引用；按 README 基线治理递增版本、刷新 Release ID/hash（`python tools/check_spec.py --update` 或 `--bump`），再提交 spec评审 复审。
2. **主设计/主测试**：对报告 §5 的实现侧发现（尤其错误路径返回、litePlugin 默认值/缓存、loadedPaths/status）评估是否建卡、修复或确认规范口径；若规范选择改实现而非改文档，复审前需给出实现/测试证据。
3. **运维/spec设计（复审通过后）**：先修外部引用，再删除或归档 11 份旧稿，更新 README L21，重跑 `python tools/check_spec.py` 与全仓旧文件名引用检查后推送；不得在复审通过前提前清理。
4. **需实机确认项**（本报告不将其作为确定缺陷）：`view(path)` 是否只读；litePlugin `'boolean` 缺省值实际显示；OK/Apply/X 的表单销毁与复用；`maxLogLines` 空值在 HI modifyCallback 下的实际行为。

---

> 本报告仅记录评审意见，未修改 `spec/`、`src/` 或 `test/tb/`。评审基线为 `a9344ba`；并发变更请重新核对出处行号。
