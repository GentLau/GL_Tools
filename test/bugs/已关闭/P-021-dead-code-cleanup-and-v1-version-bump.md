# P-021：全仓死代码/冗余薄壳清零与 V1.0.0 版本号收口

- **编号**：P-021
- **状态**：已关闭
- **当前责任人**：销卡侧
- **优先级**：P1（`v1.0.0` 打 Tag 前最后一次纯代码减法与版本号收口）
- **关联 Spec**：`SPEC-2026-12-18-r9`（本卡不改 Spec）
- **开发铁律**：减法优先、零历史兼容——死函数、死参数、无意义薄壳与旧 Beta/Alpha 版本号直接清理。

---

## 1. 背景

总指挥对 `515b3da3` 全量 `src/`（217 个过程）做静态调用图与冗余审查后，检出 5 个 0 调用死函数、多处无意义薄壳/死参数/重复计算，以及多处残留的 `V0.94Beta` / `V1.0Alpha` 版本常量。本卡一次性清理干净并统一切至 `V1.0.0`。

---

## 2. 必须完成的清理清单

### 2.1 删除 5 个 0 调用死函数
1. `src/frontend/f_basic_config.il`：删除 `GLTf_cacheDirFieldBlurCB`；
2. `src/frontend/f_basic_config.il`：删除 `GLTf_logFileFieldBlurCB`；
3. `src/frontend/f_cmd_management.il`：删除 `GLTf_cmdSavePathFieldBlurCB`；
4. `src/frontend/f_widget_wrappers.il`：删除 `GLTf_pathFieldNormalize`（原仅被上述 3 个已废 BlurCB 调用）；
5. `src/frontend/f_skill_management.il`：删除 `GLTf_skillUpdateListItem`。

### 2.2 剥离无意义空回调、死参数、重复计算与机械薄壳
1. **`src/frontend/f_cmd_management.il`**：
   - 删除纯空操作回调 `GLTf_cmdCommandFieldChangedCB()`（函数体仅为 `t`），并在 `f_window_lifecycle.il` 对应控件去掉其无效绑定；
   - 删除纯转发薄壳 `GLTf_cmdSavePathDefault()`（直接调用 `GLTi_cmdSavePathDefault()` 或常量 `"./cmd/"`）。
2. **`src/frontend/f_widget_wrappers.il`**：
   - `GLTf_pathHintRefresh` 删掉从未使用的死参数 `field`（改为 `(page hintField value savedValue invalidText)` 或增加目录/文件尾斜杠判定使 `invalidText` 真正生效），同步更新调用点。
3. **`src/frontend/f_basic_config.il`**：
   - `GLTf_cacheDirEffective()` 与 `GLTf_logFilePathEffective()` 消除重复两次调用 `GLTi_pathNormalizeDir` / `GLTi_pathNormalizeFile`，改为局部变量单次求值；
   - 合并高度重复的 `GLTf_configFileViewButtonCB` 与 `GLTf_logViewButtonCB` 为共用 helper（如 `GLTf_viewFileWithDialog(path label)`）。
4. **`src/utils/u_list_assoc.il`**：
   - 删除仅 1 处调用的纯内置别名 `GLTi_listAppend`（直接用 `append1`）与 `GLTi_listFilter`（直接用 `setof`），同步替换唯一调用点与对应 TB。

### 2.3 统一版本常量至 `V1.0.0`
- `src/frontend/f_globals.il`：`GLTv_version` 由 `"V0.94Beta"` 改为 `"V1.0.0"`；`GLT_litePlugin_version` 由 `"V1.0Alpha"` 改为 `"V1.0.0"`；
- `src/plugins/GLT_debug_tools.il`：`GLT_debugTools_version` 改为 `"V1.0.0"`；
- `src/plugins/GLT_extract_connectivity.il`：`GLT_extConn_version` 改为 `"V1.0.0"`；
- 同步更新相关 TB 中对旧版本字符串的断言及 `README.md` / 用户手册版本号（若有）。

---

## 3. 验收标准

1. `src/` 中上述 5 个死函数、空回调、死参数与 2 个单用别名彻底清零；`src/` 中零残留 `Beta` / `Alpha` 版本字符串。
2. 重新生成 `release/GL_Tools.il`（源码与单文件产物进一步减重）。
3. `python3 tools/check_spec.py` PASS；`python3 tools/ftp/lint.py src` 与 `test/tb` 均 **0 告警**；全部 20 个 TB 模块 **0 FAIL**。

---

## 4. 流转记录

- **2026-12-18（总指挥 / Spec 设计）**：随 `C007` 建卡指派 `主设计`；清理并重编 `release/GL_Tools.il` 后交 `主测试` 回归确认，再由 `销卡侧` 归档，归档后即可打 `v1.0.0` Tag。
- **2026-12-18（主设计）**：死代码清理与 V1.0.0 版本号收口完成并交 `主测试`：
  - 删除 5 个死函数：`GLTf_cacheDirFieldBlurCB`、`GLTf_logFileFieldBlurCB`、`GLTf_cmdSavePathFieldBlurCB`、`GLTf_pathFieldNormalize`、`GLTf_skillUpdateListItem`。
  - 删除空回调 `GLTf_cmdCommandFieldChangedCB` 及窗口控件无效绑定；删除 `GLTf_cmdSavePathDefault` 转发壳并改直接调用 `GLTi_cmdSavePathDefault`；`GLTf_pathHintRefresh` 移除未使用 `field` 参数并同步所有调用点；`f_basic_config` 的有效路径计算改为单次局部变量；config/log 查看按钮合并为 `GLTf_viewFileWithDialog(path label)`；删除 `GLTi_listAppend` / `GLTi_listFilter` 及其 TB。
  - 版本常量统一：`GLTv_version` / `GLT_litePlugin_version` / `GLT_debugTools_version` / `GLT_extConn_version` 全部改为 `"V1.0.0"`；同步 README、用户手册版本号与 TB 版本断言。
  - 验证：20 个 TB 模块 **1691 PASS / 0 FAIL**（25 个预期 CIW 错误）；`tools/ftp/lint.py src`（23 files）/ `test/tb`（24 files）均 0 issues；`tools/check_spec.py` 通过；最终 `release/GL_Tools.il` 重编为 19 文件 / 5026 行（较 r9 进一步减重），Release 冒烟确认版本 `V1.0.0`。

## 5. 主测试回归确认（2026-12-18）

- **最终产物**：`release/GL_Tools.il` 与源码重编一致，19 文件 / 5026 行，SHA256 `adc0e699612ca3abb6ad40795f6c2b86c92924cb111fb74f8617ea343115f6d0`；远端测试环境 release 哈希一致。
- **静态清零**：`src/` 中 `GLTf_cacheDirFieldBlurCB`、`GLTf_logFileFieldBlurCB`、`GLTf_cmdSavePathFieldBlurCB`、`GLTf_pathFieldNormalize`、`GLTf_skillUpdateListItem`、`GLTf_cmdCommandFieldChangedCB`、`GLTf_cmdSavePathDefault`、`GLTi_listAppend`、`GLTi_listFilter` 均已无残留；`GLTf_pathHintRefresh` 已无 `field` 死参数；`src/` 中无 `Beta` / `Alpha` 版本字符串。
- **版本收口**：`GLTv_version`、`GLT_litePlugin_version`、`GLT_debugTools_version`、`GLT_extConn_version` 均为 `"V1.0.0"`；README 与用户手册版本头为 `V1.0.0`。
- **lint/规范**：`python tools/ftp/lint.py src` 23 文件 0 issues；`python tools/ftp/lint.py test/tb` 24 文件 0 issues；`python tools/check_spec.py` PASS。
- **全量 TB**：20 模块 **1691 PASS / 0 FAIL**（25 个预期 CIW 错误：20 环境 + `b_script` 4 故意坏脚本 + `b_cmd` 1 故意语法错误）。
- **Release 冒烟**：IC618 `virtuoso -nographE` 加载最终 `release/GL_Tools.il` 与 3 个内置插件无错误；输出 `P021_RELEASE_VERSION="V1.0.0"`、`P021_PLUGIN_VERSIONS lite="V1.0.0" debug="V1.0.0" extract="V1.0.0"`；冒烟日志 0 应用层 `*Error*`。
- **卫生**：`/tmp/p021*` 临时夹具与 release 冒烟日志已清理；`git status` 干净。本卡转 `销卡侧` 复核归档。

## 6. 销卡记录（销卡侧 · 2026-12-18）

**复核结论：通过，准予销卡归档。**

1. **规范**：本卡不改 Spec；当前 `SPEC-2026-12-18-r9` 校验通过（51 条相对链接、26 处跨文档章节引用）。
2. **清理**：复核 `src/` 与 `test/tb/`：`GLTf_cacheDirFieldBlurCB`、`GLTf_logFileFieldBlurCB`、`GLTf_cmdSavePathFieldBlurCB`、`GLTf_pathFieldNormalize`、`GLTf_skillUpdateListItem`、`GLTf_cmdCommandFieldChangedCB`、`GLTf_cmdSavePathDefault`、`GLTi_listAppend`、`GLTi_listFilter` 均无残留；`GLTf_pathHintRefresh` 已改为 5 参数并同步调用点；`GLTf_viewFileWithDialog` 合并实现与有效路径单次求值已落地。
3. **版本**：`GLTv_version`、`GLT_litePlugin_version`、`GLT_debugTools_version`、`GLT_extConn_version` 均为 `"V1.0.0"`；`src/` 无 `Beta`/`Alpha` 版本字符串；README 与用户手册版本头为 `V1.0.0`，相关 TB 版本断言已同步。
4. **产物与测试**：`release/GL_Tools.il` SHA256 `adc0e699…f6d0` 与当前源码重编结果一致（19 文件、构建计数 5026 行）；当前 20 模块日志按 `[PASS]` 行合计 **1691 PASS / 0 FAIL**，25 条 CIW 错误均为预期；`lint.py src`（23 文件）/`test/tb`（24 文件）0 告警；`check_spec.py` PASS。IC618 release 冒烟按主测试复验记录通过（版本 `V1.0.0`、0 应用层 `*Error*`）。
5. **文档与归档**：README/用户手册版本号已同步；`report/` 旧版文件名及 README 链接标签仍含 `V0.9Beta`/`V1.0Alpha` 后缀，属文件命名遗留，不在本卡验收范围，建议后续文档整理时统一（非阻断）。卡片移入 `test/bugs/已关闭/`，`test/bugs/README.md` 当前卡索引已同步。
