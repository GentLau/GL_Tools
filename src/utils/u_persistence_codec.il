;; ===================================================================
;; u_persistence_codec.il — 持久化编解码小接口
;;
;; 职责：skillScripts 磁盘三元与内存四元之间的格式转换
;; 依赖：无
;; 对外函数：
;;   GLTi_decodeSkillScriptDiskEntry(diskEntry) — 三元 → 四元
;;   GLTi_encodeSkillScriptDiskEntry(memoryEntry) — 四元 → 三元
;; ===================================================================

;; 输入：diskEntry — 磁盘三元列表 (enabled name path)
;; 输出：内存四元列表 (enabled name status path)，status 固定为 "unloaded"
;; 功能：从磁盘加载脚本条目时，补齐 status 字段
procedure(GLTi_decodeSkillScriptDiskEntry(diskEntry)
  let((enabled name path)
    enabled = nth(0 diskEntry)
    name = nth(1 diskEntry)
    path = nth(2 diskEntry)
    list(enabled name "unloaded" path)
  )
)

;; 输入：memoryEntry — 内存四元列表 (enabled name status path)
;; 输出：磁盘三元列表 (enabled name path)，status 字段被剥离
;; 功能：写盘时从脚本条目中移除 status 字段
procedure(GLTi_encodeSkillScriptDiskEntry(memoryEntry)
  let((enabled name path)
    enabled = nth(0 memoryEntry)
    name = nth(1 memoryEntry)
    path = nth(3 memoryEntry)
    list(enabled name path)
  )
)
