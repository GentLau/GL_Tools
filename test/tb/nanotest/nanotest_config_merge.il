;; ===================================================================
;; GLTf_configMerge — 以 newConfig 为底，mask 中的字段从 oldConfig 保留
;;
;; new / old 格式相同。遍历 mask，将其指定的顶层 key 的值从 old 覆盖到 new。
;; ===================================================================

procedure(GLTf_configMerge(newConfig oldConfig mask)
  let((merged)
    unless(oldConfig
      return(newConfig)
    )
    merged = newConfig
    foreach(key mask
      merged = GLTi_assocSet(key GLTi_assocGet(key oldConfig) merged)
    )
    merged
  )
)
