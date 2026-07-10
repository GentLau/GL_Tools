# tb 目录说明

> 原则：testbench 尽量简单，优先最少依赖、最少辅助逻辑、最少环境假设。
> 用法：直接 `loadi` 对应 tb 文件；tb 会自动从 `/share/jtliu/GLT_env` 加载所需被测文件与依赖。
> 当前状态：已完成 utils 全部、backend 全部；frontend 与 `loader.il` 尚未补完。

---

## 已有 testbench

### utils

- `u_string_tb.il`
  - 先加载：`src/utils/u_string.il`
  - 测试：`GLTi_strEqual` / `GLTi_strTrim` / `GLTi_strSplitLines` / `GLTi_strStartsWith` / `GLTi_strEndsWith` / `GLTi_strIsValidName`

- `u_path_tb.il`
  - 先加载：`src/utils/u_string.il` → `src/utils/u_path.il`
  - 测试：`GLTi_pathIsValid` / `GLTi_pathEnsureTrailingSlash` / `GLTi_pathIsFileLine` / `GLTi_pathJoin` / `GLTi_pathBasename` / `GLTi_pathStripExt`

- `u_list_assoc_tb.il`
  - 先加载：`src/utils/u_list_assoc.il`
  - 测试：`GLTi_listAppend` / `GLTi_listFilter` / `GLTi_listUniqueBy` / `GLTi_assocGet` / `GLTi_assocSet`

- `u_validation_tb.il`
  - 先加载：`src/utils/u_string.il` → `src/utils/u_validation.il`
  - 测试：`GLTi_valConfigField`

- `u_cmd_support_tb.il`
  - 先加载：`src/utils/u_string.il` → `src/utils/u_path.il` → `src/utils/u_cmd_support.il`
  - 测试：`GLTi_buildAutoName` / `GLTi_detectCmdConflict` / `GLTi_buildCmdPreset`

- `u_persistence_codec_tb.il`
  - 先加载：`src/utils/u_string.il` → `src/utils/u_persistence_codec.il`
  - 测试：`GLTi_decodeSkillScriptDiskEntry` / `GLTi_encodeSkillScriptDiskEntry`

### backend

- `b_file_io_tb.il`
  - 先加载：`src/utils/u_string.il` → `src/backend/b_file_io.il`
  - 需要：`/share/jtliu/GL_Tools/temp`
  - 测试：`GLTi_fileExists` / `GLTi_getFileModifiedTime` / `GLTi_readFileContent` / `GLTi_writeCmdFile` / `GLTi_deleteCmdFile`

- `b_log_tb.il`
  - 先加载：`src/utils/u_string.il` → `src/utils/u_list_assoc.il` → `src/backend/b_log.il`
  - 需要：手工构造 `GLTv_config.logConfig`
  - 测试：`GLTi_writeLog`

- `b_script_tb.il`
  - 先加载：`src/utils/u_string.il` → `src/utils/u_path.il` → `src/backend/b_script.il`
  - 需要：`/share/jtliu/GL_Tools/temp`
  - 测试：`GLTi_scanSkillScripts` / `GLTi_loadScripts`

- `b_persistence_tb.il`
  - 先加载：`src/utils/u_string.il` → `src/utils/u_list_assoc.il` → `src/utils/u_persistence_codec.il` → `src/backend/b_persistence.il`
  - 需要：`/share/jtliu/GL_Tools/temp`
  - 测试：`GLTi_saveConfig` / `GLTi_loadConfig`

- `b_cmd_tb.il`
  - 先加载：`src/utils/u_string.il` → `src/utils/u_path.il` → `src/utils/u_list_assoc.il` → `src/utils/u_cmd_support.il` → `src/backend/b_file_io.il` → `src/backend/b_cmd.il`
  - 需要：`/share/jtliu/GL_Tools/temp`
  - 测试：`GLTi_addCommandCmd` / `GLTi_executeExpr` / `GLTi_addSingleFileCmd` 冲突场景

---

## 还未完成

- `frontend/` 下所有文件的 testbench
- `loader.il` 的 testbench

前端 testbench 会尽量拆小，优先做“纯数据函数”和“最小状态变更”测试，避免把 Virtuoso UI 交互本身塞进 tb 导致 tb 复杂化。
