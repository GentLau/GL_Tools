# P-022：V1.0.1 发布文档、CHANGELOG 与全仓链接收口

- **编号**：P-022
- **状态**：已关闭
- **当前责任人**：销卡侧
- **目标版本**：`V1.0.1`
- **优先级**：P1
- **关联 Spec**：`SPEC-2026-12-18-r9`（本卡不改 Spec）
- **平台口径**：仅需验证 **IC618**（不需要 IC231）。
- **开发铁律**：减法优先、零历史兼容——正式版面向用户的文档不得继续挂着 `V0.9Beta` / `V1.0Alpha` 文件名，也不得缺失 `V1.0.0` 变更记录。

---

## 1. 背景

`v1.0.0` 已基于 `27850cf8` 正式发版，但仓库文档层仍有两处历史残留：
1. `report/CHANGELOG.md` 仍停留在 `V0.9Beta (2026-07-10)`，缺少 `V1.0.0` 正式版的完整变更说明；
2. 三份面向最终用户和插件开发者的核心手册虽然正文已对齐 `V1.0.0` / `SPEC-2026-12-18-r9`，但文件名仍带有 `_V0.9Beta` / `_V1.0Alpha` 旧后缀。

---

## 2. 必须完成的任务清单

### 2.1 三份正式手册改为常青文件名（`git mv`）
1. `report/GL_Tools_用户手册_V0.9Beta.md` → `report/GL_Tools_用户手册.md`
2. `report/第三方插件开发指南_V1.0Alpha.md` → `report/第三方插件开发指南.md`
3. `report/轻量化插件开发指南_V1.0Alpha.md` → `report/轻量化插件开发指南.md`

> 同期检查上述三份手册正文的元信息头（版本号、日期、配套参考链接），统一对齐 `V1.0.1` 与 `SPEC-2026-12-18-r9`。

### 2.2 全仓引用链接清零断链
全局检索 `GL_Tools_用户手册_V0.9Beta`、`第三方插件开发指南_V1.0Alpha`、`轻量化插件开发指南_V1.0Alpha`（覆盖 `README.md`、`report/`、`spec/`、`tools/` 等，历史已关闭卡与历史 CHANGELOG 旧条目除外），全部更新为新文件名，并通过脚本校验 `README.md` 与 `report/` 正式手册中的所有相对 Markdown 链接均指向真实存在的文件。

### 2.3 补全 `report/CHANGELOG.md`（`V1.0.0` 与 `V1.0.1`）
更新 `report/CHANGELOG.md` 顶部摘要行，并新增：
- **`## V1.0.1 (2026-12-18)`**：正式文档常青命名收口、全仓文档交叉链接校验与 `CHANGELOG.md` 补全、版本标识升至 `V1.0.1`。
- **`## V1.0.0 (2026-12-18)`**：清晰概括 `SPEC-2026-12-18-r9` 与 `P-001`～`P-021` 的核心变更：
  - 架构与持久化：零参 `GLT_init()`、通用 S-expression KV 持久化引擎（`b_persistence.il`，未知键原样保留，与 `GLT_registry.dat` 物理隔离）、单文件 `release/GL_Tools.il` 装配与 `src/` 模块拆分瘦身；
  - 路径模型：彻底抛弃自定义 cfg 相对路径解析，所有路径交由 Virtuoso CIW 原生解析（`SPEC-2026-12-18-r9`）；
  - UX 与交互：菜单变更自动防抖重建（`r7`）、`Cancel` 真回滚与 `'cmd` 受管文件延迟删除、`IL Save Path` 所见即所得、路径非法 Submit 明确拦截、脚本三态状态、插件 `parent`/`id` 自动归一化（`r8`）；
  - 质量与内置插件：`extract_connectivity` 悬空 pin 修复、`litePlugin` 布尔参数修复、IC618 8 场景（S1–S8）真实人手点击 E2E 验收与死代码清零。

### 2.4 统一升级版本标识至 `V1.0.1` 并重装发布物
- 将以下版本常量更新为 `"V1.0.1"`：
  - `src/frontend/f_globals.il`：`GLTv_version`、`GLT_litePlugin_version`
  - `src/plugins/GLT_debug_tools.il`：`GLT_debugTools_version`
  - `src/plugins/GLT_extract_connectivity.il`：`GLT_extConn_version`
- 同步更新 `README.md` 版本号为 `V1.0.1`；
- 重新装配 `release/GL_Tools.il`。

---

## 3. 验收标准

1. `report/` 下三份核心手册已重命名为无 Beta/Alpha 后缀的常青文件名，旧文件名不存在；
2. `README.md` 及三份正式手册内零失效相对链接；
3. `report/CHANGELOG.md` 包含完整、准确的 `V1.0.0` 与 `V1.0.1` 章节；
4. 代码版本常量、`README.md` 与重新装配的 `release/GL_Tools.il` 均已对齐 `V1.0.1`；
5. `python3 tools/ftp/check_spec.py`、`python3 tools/ftp/lint.py` 及 **IC618** 全量单测回归 100% PASS（不自行打 `v1.0.1` tag，推送 `main` 待总设计复核）。

---

## 4. 流转记录

- **2026-12-18（总指挥 / Spec 设计）**：随 `C008` 建卡指派 `主设计`；完成文档收口、版本升级与重新装配后交 `主测试` 回归确认，再由 `销卡侧` 归档。
- **2026-12-18（主设计）**：文档收口与 V1.0.1 发布物完成并交 `主测试`（按要求未自行打 tag）：
  - 三份正式手册已通过 `git mv` 改为常青文件名：`GL_Tools_用户手册.md`、`第三方插件开发指南.md`、`轻量化插件开发指南.md`；旧文件名仅保留在历史 CHANGELOG 旧条目中。
  - README、三份手册及 `report/P-001-*`、`report/P-005_*` 中的旧文件名引用已更新，README 与三份正式手册相对 Markdown 链接校验 34 条、0 失效。
  - `report/CHANGELOG.md` 顶部摘要更新至 V1.0.1，并补全 `V1.0.0 (2026-12-18)` 与 `V1.0.1 (2026-12-18)` 章节；三份手册元信息头/日期/版本与 `SPEC-2026-12-18-r9` 对齐。
  - 代码版本常量与 TB 断言升级至 `V1.0.1`；`release/GL_Tools.il` 重新装配（19 文件 / 5026 行）并同步，Release 冒烟确认 `V1.0.1`。
  - 验证（仅 IC618）：20 个 TB 模块 **1691 PASS / 0 FAIL**（25 个预期 CIW 错误）；`tools/check_spec.py` 通过；`tools/ftp/lint.py src` / `test/tb` 均 0 issues。

## 5. 主测试回归确认（2026-12-18）

- **最终产物**：`release/GL_Tools.il` 19 文件 / 5026 行，SHA256 `e14b76478a4d493057b30beebd80e15a459c1adee597e63c75e8cac5dd158a2b`；与源码重编结果一致，远端测试环境哈希一致。
- **文档常青化**：`report/GL_Tools_用户手册.md`、`report/第三方插件开发指南.md`、`report/轻量化插件开发指南.md` 均存在，旧 `_V0.9Beta` / `_V1.0Alpha` 文件已不存在；旧文件名仅保留在历史 `CHANGELOG.md` 的旧版本条目中。
- **链接校验**：独立解析 README 与三份正式手册中的相对 Markdown 链接，共 **34 条，0 失效**。
- **CHANGELOG**：包含完整 `## V1.0.1 (2026-12-18)` 与 `## V1.0.0 (2026-12-18)` 章节，覆盖架构/持久化、CIW 原生路径、r7/r8 UX 与质量/内置插件修复；顶部摘要更新至 V1.0.1。
- **版本对齐**：`release/GL_Tools.il`、`src/` 的 `GLTv_version` / `GLT_litePlugin_version` / `GLT_debugTools_version` / `GLT_extConn_version`、README 与三份手册元信息头均为 `V1.0.1`；`src/` 无旧 Beta/Alpha 版本字符串。
- **回归**：`python tools/ftp/lint.py src` 23 文件 0 issues；`python tools/ftp/lint.py test/tb` 24 文件 0 issues；`python tools/check_spec.py` PASS；IC618 全量 20 TB 模块 **1691 PASS / 0 FAIL**（25 个预期 CIW 错误）。
- **版本冒烟**：IC618 `virtuoso -nographE` 加载最终 release 与 3 个内置插件无错误，输出 `P022_RELEASE_VERSION="V1.0.1"`、`P022_PLUGIN_VERSIONS lite="V1.0.1" debug="V1.0.1" extract="V1.0.1"`，0 应用层 `*Error*`。
- **Tag 约束**：未创建 `v1.0.1` tag；当前 tag 仅有 `v1.0.0`。临时 `/tmp/p022*` 已清理；`git status` 干净。本卡转 `销卡侧` 复核归档。

## 6. 销卡记录（销卡侧 · 2026-12-18）

**复核结论：通过，准予销卡归档。**

1. **文档常青化与链接**：`report/GL_Tools_用户手册.md`、`report/第三方插件开发指南.md`、`report/轻量化插件开发指南.md` 已存在，旧 `_V0.9Beta` / `_V1.0Alpha` 文件不存在；独立复核 README 与三份手册的相对 Markdown 链接共 34 条、0 失效；全仓旧文件名仅保留在 `report/CHANGELOG.md` 历史旧版本条目中，符合本卡约定。
2. **CHANGELOG**：顶部摘要已更新至 V1.0.1；包含 `## V1.0.1 (2026-12-18)` 与 `## V1.0.0 (2026-12-18)` 章节，覆盖架构/持久化、CIW 原生路径、r7/r8 UX、质量与内置插件及死代码清理等要求内容。
3. **版本与产物**：`GLTv_version`、`GLT_litePlugin_version`、`GLT_debugTools_version`、`GLT_extConn_version` 均为 `"V1.0.1"`；README 与三份手册元信息头为 V1.0.1（日期 2026-12-18，对齐 r9）；`release/GL_Tools.il` SHA256 `e14b7647…58a2b` 与当前源码重编结果一致（19 文件、构建计数 5026 行）；当前 tag 仅有 `v1.0.0`，未创建 `v1.0.1`，符合卡内约束。
4. **校验与回归**：当前 20 模块日志按 `[PASS]` 行合计 **1691 PASS / 0 FAIL**，25 条 CIW 错误均为预期；`lint.py src`（23 文件）/`test/tb`（24 文件）0 告警；`python tools/check_spec.py` PASS（实际入口，卡内验收路径为 `tools/ftp/` 笔误）。
5. **归档**：按主测试复验记录 IC618 发布态版本冒烟通过（V1.0.1、0 应用层 `*Error*`），临时夹具已清理；卡片移入 `test/bugs/已关闭/`，`test/bugs/README.md` 当前卡索引已同步。
