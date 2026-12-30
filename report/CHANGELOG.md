# GL_Tools 全版本 CHANGELOG

> V0.1 ~ V1.1.1，累计 100+ 次提交。
> 提交信息整理自 git log，按版本归类。

---

## V1.1.1 (2026-12-30)

- 修复核心三张报表列头排序导致的行索引与配置列表顺序错位：`sourceDirsReportField`、`skillReportField`、`cmdPresetsReportField` 全部列头 `sortable` 统一改为 `nil`，避免双击、移除、启停切换与待删队列操作到错误条目
- 主程序版本升至 `V1.1.1`；`src/builtin_plugins/GLT_setup_manager.il` 保持外部提供方源码不变

---

## V1.1.0 (2026-12-30)

- 对齐 `SPEC-2026-12-29-r11`：引入声明式内置插件机制；`src/builtin_plugins/*.il` 自动打包进单文件装配体，加载只登记元数据、默认全部关闭
- 新增 `GLT_registerBuiltinPlugin(key label enableFn @optional disableFn)` 与 `f_builtin_plugins` 差量调度：`errset` 隔离回调、按配置同步菜单、已启用且未变化不重复初始化
- Basic Config 新增动态 `Built-in Plugins` 勾选组，支持回填、`Defaults` 全关、`Cancel` 回滚与窗口级 `OK`/`Apply` 落盘同步；`builtinPlugins` 复用通用 KV 引擎
- 首批内置插件精简为 2 个：Debug Panel、Setup Manager，收口至 `src/builtin_plugins/`；Extract Connectivity、Lib Swap A->B 迁回 `src/plugins/` 作为不打包的独立外部示例插件；内置插件加载默认零菜单、零钩子、零加载刷屏
- 主程序与内置插件版本标识升至 `V1.1.0`；IC618 全量 21 个 TB 模块回归通过（不自行打 `v1.1.0` Tag）

---

## V1.0.1 (2026-12-18)

- 对齐 `SPEC-2026-12-18-r10`：清除 `src/loader.il` 私人快捷加载桩与 `f_lite_plugin` / `GLT_extract_connectivity` 中的 `/share/` 硬编码；`extract_connectivity` 默认输出优先使用 `GLT_getCacheDir()`，否则回退当前目录
- `cmdPresets` 的 `executionCount` / `lastModifiedTime` 运行期字段不落盘；加载/重开窗口时按 `(name, path)` 保留内存态，新条目以执行计数 0 与文件当前 mtime 初始化
- `GLT_removeMenuItem` 返回值收口为 2 元组 `(ok info)`；移除冗余版本常量 `GLT_litePlugin_version`；`GLT_init` 重复传入不同配置路径时输出 WARN 并沿用原配置
- 正式手册改为常青文件名：`GL_Tools_用户手册.md`、`第三方插件开发指南.md`、`轻量化插件开发指南.md`
- 全仓更新手册引用并校验 README 与正式手册相对 Markdown 链接，历史已关闭卡与旧 CHANGELOG 条目保留原历史记录
- 补全 `CHANGELOG.md` 的 `V1.0.0` 与 `V1.0.1` 变更记录
- 主程序与内置插件版本标识升至 `V1.0.1`，重新装配 `release/GL_Tools.il`
- IC618 全量单测回归通过（不自行打 `v1.0.1` Tag，推送待总设计复核）

---

## V1.0.0 (2026-12-18)

#### 架构与持久化
- 支持零参 `GLT_init()`；主配置与 `GLT_registry.dat` 共用通用 S-expression KV 持久化引擎（`b_persistence.il`），未知键原样保留、物理文件隔离
- `src/` 模块拆分瘦身，统一装配为单文件发布产物 `release/GL_Tools.il`
- 菜单扩展/轻量插件/插件存储拆分（`f_ext_interface.il`、`f_lite_plugin.il`、`f_plugin_storage.il`），移除遗留 `u_persistence_codec` / `u_cmd_support` / `u_validation`

#### 路径模型
- 彻底抛弃自定义 cfg 相对路径解析，所有路径交由 Virtuoso CIW / 操作系统原生解析；`GLT_getCacheDir()` 使用 `simplifyFilename` 返回规范绝对目录
- `GLT_init` 默认配置路径改为 `./GLT_config.dat`，`../`、`~/`、环境变量与绝对路径按宿主语义工作

#### UX 与交互
- 运行期菜单注册表变更自动延迟合并刷新（`SPEC-2026-12-17-r7`）
- `Cancel` 真回滚、`'cmd` 受管文件延迟删除、`IL Save Path` 所见即所得、路径非法 Submit 明确拦截、脚本 `unloaded/loaded/failed` 三态、插件 `parent`/`id` 自动归一化（`SPEC-2026-12-17-r8`）
- 配置窗口非法路径校验失败保持窗口；插件 API 路径与空 ID 校验补齐

#### 质量与内置插件
- 修复 `extract_connectivity` 悬空 pin 空指针、`litePlugin` boolean 缺省值与 prompt 标签显示、Debug Panel 初始高度裁切
- 完成 IC618 S1–S8 真实人手点击 E2E 验收与全量回归；清理全仓死代码/空回调/无意义薄壳，版本常量统一至正式版

---

## V0.9Beta (2026-07-10)

#### 正式入驻 GitHub
- 私有仓库 `GentLau/GL_Tools` 建立，完整源码 + 测试 + 文档推送
- 新增 `README.md`：项目概述、环境要求、快速开始、目录结构、文档索引
- 新增 `.gitignore`：排除 `__pycache__`、`temp/`、`.cxt`、日志

#### report 目录整理
- 保留：用户手册 `GL_Tools_用户手册_V0.9Beta.md`、`CHANGELOG.md`
- 新增：`V0.9Beta用户测试问题记录.md`（仅保留 2 个未解决问题）
- 归档至 spec/：`SKILL内置函数Signal行为实测报告.md`、`内部辅助函数记录.md`
- 移至 tb/：`tb_dependency_matrix.md`
- 移除：V0.8 测试汇报、历史测试记录、日志插入方案/审计文件、`detail/` 测试日志

---

## V0.81Beta (2026-07-03)

> 上周 V0.8 暴露的 8 个问题全部修复，版本号正式升级 V0.9。

**Bug 修复**
- #8 菜单运行错误提示：`f_menu` 透传真实错误信息替代硬编码 "File not found."；`errset.errset` 紧挨 `errset` 立即捕获防止 `writeLog` 污染
- #7 Log View 偶现"文件不存在"：`b_log` 轮转顺序改为先 rotate 再 append，消除窗口期空档
- #6 `debug(nil)` 括号格式不一致：`debug` 重命名为 `GLT_debug` 全局唯一标识符，避免 SKILL `%L` (print) 对内置函数名使用 I/O notation
- #5 `maxLogLines` 整数输入被碾成空字符串：`collectConfigData` 中 `atoi` 转换 + `valConfigField` 类型归一 (stringp/integerp)
- #3 Run 按钮空内容不校验：`cmdRunButtonCB` 入口加空校验
- #4 相对路径未转绝对路径：`u_path.il` 新增 `GLTi_pathToAbsolute`，所有消费路径入口统一绝对化

**重构**
- `debug` → `GLT_debug`：4 处 src + 12 处 tb 全文同步
- `debug` 默认关闭；Menu rebuilt 日志级别 INFO → DEBUG
- `hiEnqueueCmd` 延迟注册菜单，修复 `.cdsinit` 自动加载时菜单不出现

**TB 增强**：dialog 内容检查 + `caddr(r)` 验证 + syntaxError 场景 + nonString err 覆盖

---

## V0.8Beta (2026-07-02)

> 日志系统全面落地 + 3 个用户 Bug 修复。首次实现 123/123 日志插入点全部完成。

**日志插入 (123个点位)**：覆盖 22 个源文件，4 个等级 (ERROR/WARN/INFO/DEBUG)，含 2 个 nanotest 专项验证。仅 4 处 printf 因 UI 动态刷新刻意保留。

**Bug 修复**
- #4 相对路径未转绝对路径：12 处调用点全面绝对化
- #5 version 被磁盘配置覆盖：剥离为 `GLTv_version` 全局常量，不落盘
- #3 日志系统零调用：日志插入计划定稿后逐一实现

**重构**
- `errset` 全量合规 (53/0)：TB 中去除 errset 包装，让错误暴露而非静默吞掉
- `return-in-let` 全部消除：8 处 `let` → `prog` + `return(t)`
- `b_persistence` 括号修复 + 回归清零：`loadConfig` read 循环恢复手动 `while(t)` 模式
- `b_file_io` 修复：`if-then-nil` 补 else、`createDirs` 字符串比较修复
- `unless` → `if` 语法修复 (SKILL 的 `unless` 不支持 `else`)
- `f_window_lifecycle` mock 对齐 `Refresh` 填充

**TB**：首次 20/20 全绿，新增权限边界 5 项场景 + 详细 TB 测试汇报

---

## V0.7Beta (2026-07-01)

> 里程碑：20/20 TB 全绿 + errset 合归 + return-in-let 清零。

- `b_file_io`/`b_persistence` 修复：`createDirs` 递归创建失败、`read` 循环体中 `expr` 空格读取失败
- `b_script` V0.61 引入的 `unless` 语法错误修复
- `Issue#3`：Scan 后显示跳过详情
- `f_bootstrap` TB 加强：空配/坏配 3 场景 + 日志双重验证
- 首次 0 FAIL、2 Error (预期)，后续版本持续清零

---

## V0.6Beta (2026-06-28)

> 8 处 `return-in-let` 全部消除，首次 20/20 TB 全绿。

- `b_log`、`b_persistence`、`f_ext_interface` 等 8 处 `let` → `prog` + 末尾补 `return(t)`
- `f_ext_interface` 全部 `return-in-let` 已修复 (`GLT_addMenuItem`、`GLT_removeMenuItem`)
- `release.py` 装配脚本新增，`release/GL_Tools.il` 首次自动生成

---

## V0.56Beta

#### 604e44b @ V0.56Beta: 修复GLT_removeMenuItem return-in-let + 版本号升级
- f_ext_interface.il GLT_removeMenuItem: 包prog(()+末尾return(t)
- f_ext_interface全部return-in-let已修复(GLT_addMenuItem V0.55 + GLT_removeMenuItem V0.56)
- 版本号: V0.55Beta → V0.56Beta (src + tb同步)
- 装配体: release/GL_Tools.il 重新生成

---

## V0.55Beta

#### bc21252 docs: V0.55Beta TB测试汇报 — 20/20通过, GLT_addMenuItem return-in-let已修复
仅剩GLT_removeMenuItem对称遗留 + 6处预期ERROR

#### b994eb1 @ V0.55Beta: 修复f_ext_interface return-in-let + 版本号升级
- f_ext_interface.il GLT_addMenuItem: let→prog + 末尾补return(t)
- 8处return-in-let全部修复完毕(b_log×2, b_persistence×4, f_ext×1已修; f_cmd×1死代码已注释)
- 版本号: V0.541Beta → V0.55Beta (src + tb同步)
- 装配体: release/GL_Tools.il 重新生成

---

## V0.541Beta

#### 01470ba docs: V0.541Beta TB测试汇报 — 3/3通过, f_ext_interface已知return-in-let

#### 6cc84fa @ V0.541Beta: f_ext_interface_tb暴露return-in-let + 版本号升级
- tb/f_ext_interface_tb: 去掉errset + 加载f_globals.il，直接暴露return-in-let
- 版本号: V0.54Beta → V0.541Beta (src + tb同步)
- 装配体: release/GL_Tools.il 重新生成

---

## V0.54Beta

#### 55b33cf @ V0.54Beta: tb强化 + 日志分析报告 + 版本升级
【tb改动】
- f_ext_interface_tb: 去掉errset，直接调用暴露return-in-let错误
- rebuild_test_env: 同步时间戳

【新增报告(6份)】
- log_insertion_points.md: 114处日志插入点分析
- tb_dependency_matrix.md: TB依赖矩阵
- return-in-let未检出分析.md: 剩余bug未检出原因
- 日志轮转方案_append_rename.md: 详细设计
- 注册表收拢评估.md
- Issue4初始化路径简化方案.md

【版本号】
- V0.53Beta → V0.54Beta (src + tb同步)
- 装配体 release/GL_Tools.il 重新生成

---

## V0.53Beta

#### 1d6fee7 docs: V0.53Beta TB测试汇报 — 20/20全部通过
b_log rotate传参修复、f_bootstrap版本号同步、f_cmd死代码清理。首次全绿，0 FAIL，0非预期ERROR。

#### 88084a9 @ V0.53Beta: 清理return-in-let死代码 + tb传参修复 + 版本号升级
- f_cmd_management: GLTf_cmdAddMultiFileRound死代码注释（remaining永不为nil）
- b_log_tb: rotate测试 >= 中缀运算符传参修复
- 版本号: V0.52Beta → V0.53Beta（src + tb同步）
- 装配体: release/GL_Tools.il 重新生成
- 记忆区写入: release-workflow 发布流程

#### 03a9c7e @ V0.53: 清理return-in-let死代码 + tb传参修复
- f_cmd_management: GLTf_cmdAddMultiFileRound死代码注释（remaining永不为nil）
- b_log_tb: rotate测试 >= 中缀运算符传参修复

---

## V0.52 修复版

#### e450a57 docs: V0.52修复版TB测试汇报 — 回归清零
20个TB: 16通过, 4预存(tb rotate参数/版本号/预期错误注入)

#### fe8273c docs: V0.52 return-in-let修复事件报告
根因：prog无return时返回nil(let返回最后表达式值)。修复：3处成功路径加return()，回归清零。

#### 9dd69c1 fix: V0.52 return-in-let修复补完 — prog成功路径加return()
3处let→prog漏了成功路径的return()包裹，导致prog返回nil而非(t "")。
- b_log.il GLTi_writeLog: list(t"") → return(list(t""))
- b_persistence.il GLTi_loadConfig_precheckSyntax: if块外包return()
- b_persistence.il GLTi_saveConfig: list(t"") → return(list(t""))
修复后V0.52全部回归消除：b_log 1F+1E→0, b_persistence 15F→0, f_special_promoted 4F→0。

---

## V0.52

#### 54b581b docs: V0.52 TB测试汇报 — return-in-let修复成功, 但引入返回值回归
return-in-let ✅消除，但 b_persistence save/load 返回nil(15 FAIL), b_log writeLog返回nil(1F+1E), f_special_promoted级联(4F), f_bootstrap版本号(1F)。13/20通过，5项新增回归。

#### 6ed6a02 @ V0.52: 修复return-in-let源码问题
- b_log.il GLTi_writeLog: let→prog
- b_persistence.il GLTi_loadConfig_precheckSyntax: let→prog
- b_persistence.il GLTi_saveConfig: let→prog
- 版本号 V0.51Beta→V0.52Beta
- tb已全部补覆盖，源码修复到位

---

## V0.512

#### 3e3d8bd docs: V0.512验证 — f_basic_config 15FAIL全部修复
V0.512(65cb6a2): f_basic_config_tb 21 PASS / 0 FAIL。最终: 17/20全部通过，3/20已知/预期。

#### 65cb6a2 @ V0.512: f_basic_config_tb全部修复
- ChangedCB/BlurCB/ButtonCB: 补全函数调用参数
- maxLogLinesFieldBlurCB: 源码已废弃，测试注释
- maxLogLinesFieldChangedCB: mock无法模拟field update，改断言为验证返回值
- hint label "Normal" → "": 同步源码变更

---

## V0.511

#### 6ec84d1 docs: V0.511重测结果更新 — 5/9已修复
V0.511(a531c25)修复验证：f_bootstrap version断言 ✅, f_ext_interface assoc崩溃 ✅, f_menu/f_skill_mgmt GLTv_registry unbound ✅, f_basic_config_debug too few arguments ✅。剩余: f_basic_config(15FAIL), b_log/b_persistence(return-in-let已知)。

#### a531c25 @ V0.511: tb问题修复
- f_ext_interface_tb: 测试数据从flat list→assoc list，断言同步修正
- f_menu_tb + f_skill_management_tb: 加载f_globals.il修复GLTv_registry unbound
- f_bootstrap_tb: 版本断言V0.5Beta→V0.51Beta
- f_basic_config_debug_tb: ChangedCB调用补全4个参数
未修复: f_basic_config_tb 15 FAIL(预存tb桩值脱节), return-in-let 8处(已知源码问题tb已补覆盖)

---

## V0.51Beta

#### c9ec58f docs: V0.51Beta TB测试汇报
20个非UI测试单独运行，utils/backend通过，frontend 5项需关注。

#### 43d01d5 @ V0.51Beta: 日志重构 + 注册表收拢 + 初始化简化 + debug开关 + tb补强
【日志系统重构】O(n)裁剪 → O(1)追加 + rename轮转。新增 GLTv_logLineCount 计数器（惰性首次计数）。DEBUG快速路径：level=DEBUG且debug=nil → 立即返回(t "")。等级：ERROR/WARN/INFO（始终输出）+ DEBUG（受debug开关门控）

【注册表收拢】GLTv_menuItems + GLTv_loadedPaths → GLTv_registry（7全局→6）。所有src/和tb/引用同步更新，3个subagent交叉审查零遗漏

【初始化简化】GLT_init(configFilePath @optional loaderFilePath)。装配体尾部预埋 GLTv_bootstrap.loaderFilePath。loader.il 改为两行快速启动命令

【debug开关】logConfig 加 (debug nil/t)，f_bootstrap/f_window_lifecycle 全生命周期保留。tb验证默认值、collect、validate均保留debug字段

【tb补强】b_log_tb 6→13测试、b_persistence_tb +2、f_ext_interface_tb +2、f_bootstrap_tb 默认值同步、f_window_lifecycle_tb 注释废弃stringFieldModifyCB测试、tb_util 补TB_makeFullWindowForm桩函数。已知8处return-in-let问题未修源码，tb已补覆盖

【tools重组】tools/wsl/build.py + tools/ftp/{assemble,sync,parens,lint}.py

---

## V0.5Beta

#### 2b698b4 @ V0.5Beta: 修复Issue2 — .cdsinit加载后菜单不出现
根因：.cdsinit执行时GUI事件循环未启动，hiInsertBannerMenu(..., 0)静默失败
修复：GLT_init()中GLTf_rebuildMenu()改为hiEnqueueCmd("GLTf_rebuildMenu()")延迟插入
附带：release/GL_Tools.il尾部追加自动启动块(推导config.cfg路径+GLT_init)
附带：V0.4Beta问题记录更新(Issue2标记已修复, Issue4日志三缺陷登记)

---

## V0.41Beta

#### b1088f1 release: V0.41Beta
修复问题: Issue#9(V0.4#1): selectMode multiple→extended。Ctrl+click追加 / Shift+click范围选择 / 普通点击单选。三处hiCreateReportField统一修改

---

## V0.4Beta

#### b59d450 fix: Issue#9(V0.4#1) — selectMode multiple→extended, Ctrl/Shift多选
- f_window_lifecycle.il: 3个ReportField创建 ?selectMode multiple→extended
- h_01_UI_design.md: 同步selectMode描述
- spec/已知问题.md: 标记ReportField双击冲突为已修复

#### 4acad7d release: V0.4Beta
修复问题: Issue#6 排序后双击/Remove错位 — Page2+Page3全部Selection函数改用choices→name+path映射替代nth(idx data)。新增GLTf_getSelectedSourceDirs/getSelectedScripts/cmdGetSelectedPresets。新增GetChoices wrappers。TB: f_cmd_management_tb +3排序测试, f_skill_management_tb +4排序测试。报告: 新增V0.4Beta用户测试问题记录

---

## V0.33Beta

#### 53a494e release: V0.33Beta
修复问题: Issue#5 Move to Skill去重(逐条检查skillScripts重复跳过弹窗), Issue#7 Remove CMD后菜单Run报错(let→prog修复return错误), Issue#12 文件Add误报不存在(b_cmd.il filePath=GLTi_strTrim(content)), Issue#13 多行导入冲突弹窗详细化(分类列出not found/name occupied/exist)

---

## V0.32Beta

#### 19d93a3 release: V0.32Beta
修复问题: Issue#7 Remove CMD后菜单Run报错(let→prog修复return/prog错误，新增"Command Not Found"/"Cannot Load"弹窗), Issue#12 文件Add误报不存在(b_cmd.il L31 filePath=GLTi_strTrim(content)), Issue#13 多行导入冲突弹窗详细化(GLTf_cmdAddShowConflictInfo(info remaining))

---

## V0.31Beta

#### 0d99972 release: V0.31Beta
修复问题: Issue#3 Run错误不报具体原因(executeExpr/executeFile返回真实errset错误字符串), Issue#8 Run报错后修好再跑hint不消失(cmdRunButtonCB无条件刷新hint), Issue#10 装配体缺失自动初始化块(tools/build.py一键构建+部署)。executeFile返回值重构: success改为successCount>0 ? t : nil, info改为纯string, result改为完整列表。TB: b_script_tb +5边界测试, b_cmd_tb +4边界测试。工具: tools/build.py, tools/check_il.py

---

## V0.3Beta

#### e8ed055 fix: Issue3+8 — Run CIW输出+hint修复，前后端TB全量更新

#### 4af10e9 V0.3Beta: 修复rename/overwrite bug, backend重构
- 新增 GLTi_presetReplace 后端函数，overwrite/rename 改为原地替换
- 重构 GLTi_addSingleFileCmd: 冲突分流为4a/4b/4c + 弹窗
- 重构 GLTi_addCommandCmd: overwrite改为presetReplace
- 修复 GLTf_buildAddOpts 改为透传, yes弹窗重试 validate=nil
- 修复 submitCB 缺失 GLTf_collectConfigData
- 重写 b_cmd_tb.il 覆盖全部spec场景

#### ac0ee09 存档：spec更新完成，后端代码修改前

---

## V0.2Beta

#### 88a8172 V0.2Beta: 修复3个bug, 新增f_skill_management TB
- 修复 Apply/Reload All illegal assoc list (GLTi_assocGet -> cadr)
- 修复 submitCB 缺失 GLTf_collectConfigData() 导致存盘为空
- Apply/OK 后 hint label 刷新为空白(原Normal)
- BooleanButton 统一 left 对齐
- 重写 f_skill_management_tb.il 覆盖21个active函数

---

## V0.1Beta

#### 9b825d2 V0.1Beta: GL_Tools 初版基本可用
- 版本号由整数 4 改为字符串 V0.1Beta
- defaults 默认路径改为相对路径 (./cache/, ./cmd/, ./GLT.log)
- 修复 submitCB 缺失 GLTf_collectConfigData() 导致存盘为空
- 修复 Apply/OK 后 hint 不刷新为 Normal
- 补全 ReportField ?headers 格式(list-of-lists + type + sortable)
- 新增 4 个 special TB: createConfigForm, dialog, openConfigForm, full_lifecycle
- 新增 assemble_release.py 装配脚本
- 170 个 active 函数全部通过测试

#### 24234ae update GL_Tools: release version + callback test

---

## 开发期 (2026-05-24 ~ 2026-06-08)

#### 63095fe sync: 日常提交 2026-06-08 20:09

#### 86b58dd sync workspace auto @ 20:30

#### 7bb7764 重构GL_Tools项目结构：重命名spec文件、新增src/tb/ref目录

#### dac703e spec文档更新：UI设计、后端接口、模块矩阵、工作流、函数细则修订，新增审计报告

#### e38c14e feat: 添加聊天页面、DeepSeek CLI、服务器脚本及SKILL文档

#### 25927d4 docs: VS Code开发环境搭建指南 + spec文档更新 + skill仓库整理

#### 2102e81 @ fix: bracket syntax — replace elseif→else if, case→cond across all backend files @

#### 15c5855 @ feat: implement all 14 backend functions (B01-B05) in SKILL
B01 GLTi_file.il — fileExists, getFileModifiedTime, readFileContent, writeCmdFile, deleteCmdFile
B02 GLTi_script.il — scanSkillScripts, loadScripts
B03 GLTi_cmd.il — addFileCmd, addCodeCmd, executeFile, executeExpr
B04 GLTi_config.il — loadConfig, saveConfig (S-expression format)
B05 GLTi_log.il — writeLog (特许访问 GLTv_logConfig)
All functions follow spec: stateless, unified (success errorMsg data...) return format.

#### 05b653d @ fix: C2 — sync files 4 and 5: backend handles old entry removal, add editingCmdName param to addFileCmd/addCodeCmd @

#### ed4164e @ fix: C2 — unify file 1 cmdAddButton: backend handles old entry removal, frontend just passes editingCmdName @

#### 0a37dcf @ fix: C2 — clarify addCmdCB flow: success→write vs conflict→popup→retry are branching, not sequential @

#### baeb498 @ fix: C1 — clarify frontend fills GLTv_defaults when loadConfig returns nil (file not found) @

#### b656776 @ docs: R2 cross-audit of file 3 — 2C 9H 16M 38L (65 total)
3-agent parallel audit with identical prompts. Key findings: C1 loadConfig return value conflict, C2 CMD edit removal ownership conflict.

#### 3418aab @ fix: L4 L6 from file 3 audit — unify B05 in dependency lines, clarify GLTi_loadScripts call params in configOKCB

#### f2d2692 @ fix: M10 from file 3 audit — add file-type CMD handling in removeCmdCB (file type only removes reference, no physical file deletion) @

#### 229c755 @ fix: M1-M5 from file 3 audit — remove false ★ reuse marks, fix F04 StringField count, rename scriptPathCB→scriptPathBlurCB

#### 0b622d2 @ fix: H1-H5 from file 3 audit — button count, sourceDirFieldBlur callback, refreshCmdList wording, installMenu separator skip, edit mode backend handling

#### ef14452 @ fix: C1 add errorMsg to all backend return signatures, C2 fix GLTi_executeExpr output, C3 fix F05→B03 dependency matrix @

#### fd7bf72 @ docs: 3-agent cross audit of file 3 — 03_module_matrix.md
Findings: 3 CRITICAL, 7 HIGH, 10 MODERATE, 7 LOW (27 total, 10 multi-agent hits).

#### adce55f chore: sync workspace - 2026-05-28

#### 77ad08b fix: process round5 M-series — 6 fixes, 11 dismissed, 1 false alarm
Fixes: M-6 replace GLT_logWarn with printf, M-7 guard infile failure, M-8 clear report field value after add/remove, M-10 expand control char check, M-11 check hiInsertBannerMenu return value, M-12 wrap collectConfigAndSave in errset

#### 2a0a385 docs: update round5 audit report with current H-series progress
✅ Fixed: H-2 (getFileModifiedTime), H-3 (getDirName). → Dismissed: H-1(SC-22), H-4~H-6

#### eb5433d fix: process round5 audit — bracket fixes, getFileModifiedTime, getDirName, conflict records
- 06c_path: fix GLT_getDirName("/foo") returning "." instead of "/" (H-3)
- 06c_path: fix bracket errors in GLT_processPathValue
- 07_storage: fix GLT_getFileModifiedTime returning literal "nil" string (H-2)

#### f098cde docs: 26-agent cross audit final report — 4 CRITICAL, 8 HIGH, 6 MODERATE, 8 LOW

#### 3a91bdf fix: process 21 re-audit findings — regressions, HIGH, MODERATE, LOW
Regression: menu re-insertion guard removed, log double-newline fixed, skillScripts sync added before saveConfig
HIGH: logToFile fallback, configDefaultsCB hintLabel refresh, cmdSavePathModifyCB explicit t return
L8: hiDeleteBannerMenu uses integer index via hiGetBannerMenus lookup
L9: 7 foreach→foreach(mapcar) fixes

#### a799046 docs: 24-agent re-audit findings — 3 regressions, 5 HIGH, 4 MODERATE, 9 LOW

#### 9f820ae chore: sync remaining workspace changes

#### c73ab69 fix: process 41 audit issues — code fixes, regressions, risk tracking
CRITICAL(6): applyScriptSelection status writeback(C-1), file auto-name unblock(C-2), mtime-before-reminder reorder(C-4), appendLogToFile newline restore(C-5), parseCmdPresetLine moved(C-7), rebuildMenu menu delete+foreach fix(C-8)
HIGH(7): selectEnabledSkills index source(H-1), cmdSavePath validation(H-3), hintLabel refresh(H-4), sourceDir toggle preserve(H-5), column sort index mismatch(H-6), isValidPathFormat dot-prefix guard(H-10)
MODERATE(5): legacy globals replaced(M-1), cmdReminderCheck defaults(M-2), ensureDirPath checked(M-3), transfer return check(M-5), deleteCmdFile empty dir log(M-7)

#### 66adfeb docs: 23-agent comprehensive audit report — 7 CRITICAL, 16 HIGH, 14 MODERATE, 12 LOW
Cross-validated across 3 general + 15 workflow + 5 module agents.

#### 97c417d chore: move M-A3 to risk_tracking_7.md (RK-6)

#### cf632e4 fix: remove BOM and full-width parens from all source files, rebuild release
9 source files + 1 release: all parentheses balanced, 0 bad characters

#### d415949 build: merge 05-12 module files into release/00_GLT_loader.il
3582 lines, 146 procedures, parentheses balanced (opens=closes=2359)

#### c88eb5e fix: resolve remaining 6 bracket issues in 11_ui.il — all 9 files now balanced
Missing ) fixed in: GLT_removeScriptCB, GLT_removeCmdCB, GLT_transferCmdCB, GLT_sourceDirsDoubleClickCB, GLT_cmdPresetsDoubleClickCB, GLT_viewLogFileCB

#### 26c80a6 fix: bracket balance + undocumented ?fields removal
06c_path: add missing ) to close unless in GLT_processPathValue
11_ui: remove undocumented ?fields from 7 hiCreateFrameField calls (PDF p.558)
10_cmd: refactor GLT_addCmd into GLT_addFileCmd + GLT_addCodeCmd

#### 78a2c9b fix: align with PDF — ?buttonLayout 'OK->'Close, hiSetFieldEnabled 3-param->2-param
?buttonLayout 'OK not in PDF legal values → 'Close。hiSetFieldEnabled PDF documents 2-param → Changed 22 calls。

#### b8f88cc fix: resolve 5 P0/P1 issues from src_function_audit_report v2
P0-1: remove GLT_applyCmdSelection from 11_ui header。P0-2: add 2 external functions to 07_storage header。P0-3: add 12 missing callback/utility functions to 11_ui header

#### 9da2179 chore: remove stray blank line between header and procedure in 09_skill.il

#### db134dc docs: fix 9 inaccurate function header comments found during manual verification

#### 9abda73 docs: add 77 standard 3-line function headers across 5 files

#### 6521cdc docs: fix 17 header comment errors — wrong module attribution and double classification
3.2.1: removed 15 CB/normal functions from wrong module headers
3.2.2: removed 4 double-classified functions

#### 89ba6ed fix(L-A4): reject empty command content in cmd mode to prevent creating empty .il files

#### 861299d @ fix(#2): remove undocumented ?rows parameter from hiCreateMLTextField
?rows not in the 16 documented keyword params — form layout handles field sizing.

#### dd88594 @ fix: 3 PDF-confirmed API usage issues from section 2.5 audit
#1 hiCreateReportField ?selectionCallback ?doubleClickCallback => ?callback ?doubleClickCB (11_ui.il x3)
#3 hiCreateSeparatorMenuItem add required ?name parameter (12_menu.il)
#4 hiDeleteBannerMenu fix 2nd param from menu object to integer index via hiGetBannerMenus (12_menu.il)

#### 88ef869 @ fix: audit CRITICAL+HIGH+MODERATE issues — 8 fixes, 4 rejected, 3 pending
CA: listp validation(CA1), cadr filter(CA2), Warning dialogs(CA3), early return(CA7)
HA: button disable on empty(HA1), saveConfig check(HA3), hint text unified(HA4/HA7), keepFile param for transfer(HA5)
MA: resolvePath moved to 6c(MA2), log format unified(MA6), hint refresh(MA8)

#### a885d13 docs: remove dead function references from module headers

#### d687bea refactor: remove 6 dead functions from source
isValidCmdName, getNormalizedSourceDirList, isScriptLoaded, getSelectedSourceDirIndexes, getCmdListFromReportField, updateCmdMetadata

#### bbdd5e5 docs: add missing comment headers to 08_log(7), 07_storage(11)

#### 947fa55 fix: remove duplicate 6a functions from 06c_path

#### 74ed4d4 fix: move 11 UI functions from 10_cmd to 11_ui

#### c581c5c fix: move GLT_saveConfig from 10_cmd to 07_storage

#### 9430509 fix: move GLT_loadConfig from 10_cmd to 07_storage

#### c174b10 fix: remove GLT_readConfigFromDisk from 10_cmd (already in 07_storage)

#### 290788a chore: base state before module归属 fixes

#### d6b7f2b chore: update final review report and loader source (2026-05-25)

#### 4a25f4b chore: reorganize project structure and sync all changes (2026-05-24)
