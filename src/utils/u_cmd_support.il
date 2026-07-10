;; ===================================================================
;; u_cmd_support.il — CMD 业务支持小接口
;;
;; 职责：CMD Add 流程中可复用的无状态支撑函数
;; 依赖：u_string.il, u_path.il, u_list_assoc.il
;; 对外函数：
;;   GLTi_buildAutoName(path)                              — 从路径自动生成名称
;;   GLTi_detectCmdConflict(existingPresets, name, path)   — 冲突检测
;;   GLTi_buildCmdPreset(name, path, type, reminderEnabled, lastModifiedTime)
;;                                                         — 构造 CMD preset
;; ===================================================================

;; 输入：path — 文件路径
;; 输出：自动生成的合法 CMD 名称
;; 功能：提取文件名 → 去 .il/.ils 后缀 → 非法字符替换为 _ → 全非法回退 "untitled"
procedure(GLTi_buildAutoName(path)
  let((basename stem result ch i len hasValidChar)
    basename = GLTi_pathBasename(path)
    stem = GLTi_pathStripExt(basename)
    len = strlen(stem)
    result = ""
    hasValidChar = nil
    for(i 1 len
      ch = substring(stem i 1)
      if(GLTi_strIsValidName(ch) then
        result = strcat(result ch)
        hasValidChar = t
      else
        result = strcat(result "_")
      )
    )
    if(GLTi_strEqual(result "") || !hasValidChar then
      "untitled"
    else
      result
    )
  )
)

;; 输入：existingPresets — 现有 CMD preset 列表，name — 候选名称，path — 候选路径
;; 输出：冲突类型符号 'nameConflict / 'pathConflict / 'bothConflict，无冲突返回 nil
;; 功能：检测新 CMD 的 name 和 path 是否与已有 preset 冲突
procedure(GLTi_detectCmdConflict(existingPresets name path)
  let((hasNameConflict hasPathConflict)
    hasNameConflict = nil
    hasPathConflict = nil
    foreach(preset existingPresets
      ; preset 格式: (name path type menuEnabled reminderEnabled executionCount lastModifiedTime)
      let((existingName existingPath)
        existingName = nth(0 preset)
        existingPath = nth(1 preset)
        when(GLTi_strEqual(name existingName)
          hasNameConflict = t
        )
        when(GLTi_strEqual(path existingPath)
          hasPathConflict = t
        )
      )
    )
    cond(
      (hasNameConflict && hasPathConflict 'bothConflict)
      (hasNameConflict 'nameConflict)
      (hasPathConflict 'pathConflict)
      (t nil)
    )
  )
)

;; 输入：name — CMD 名称，path — CMD 路径，type — 'cmd 或 'file，
;;       reminderEnabled — 提醒开关 t/nil，lastModifiedTime — 文件修改时间字符串
;; 输出：七元 CMD preset 列表
;;       格式：(name path type menuEnabled reminderEnabled executionCount lastModifiedTime)
;; 功能：构造统一结构的 CMD preset 条目
procedure(GLTi_buildCmdPreset(name path type reminderEnabled lastModifiedTime)
  list(name path type t reminderEnabled 0 lastModifiedTime)
)
