;; u_list_assoc.il — 列表与关联表小接口
;;
;; 职责：提供无状态的列表与关联表基础操作
;; 依赖：无
;; 对外函数：
;;   GLTi_listAppend(list, item)          — 列表追加
;;   GLTi_listFilter(list, predicate)     — 列表过滤
;;   GLTi_listUniqueBy(list, keyFn)       — 按 key 去重
;;   GLTi_deepCopy(value)                 — 纯列表结构深拷贝
;;   GLTi_assocGet(key, alist)            — 读取 assoc 值
;;   GLTi_assocSet(key, value, alist)     — 更新 assoc 值

;; 输入：list — 原列表，item — 待追加元素
;; 输出：追加后的新列表
;; 功能：将 item 追加到 list 末尾，返回新列表
procedure(GLTi_listAppend(list item)
  append1(list item)
)

;; 输入：list — 原列表，predicate — 判定函数（接受一个元素，返回 t/nil）
;; 输出：过滤后的新列表
;; 功能：保留 predicate 返回 t 的元素
procedure(GLTi_listFilter(list predicate)
  setof(item list funcall(predicate item))
)

;; 输入：list — 原列表，keyFn — 键提取函数（接受一个元素，返回键值）
;; 输出：按 key 去重后的新列表（保留首次出现的元素）
;; 功能：去除列表中 key 重复的元素，保持原始顺序
procedure(GLTi_listUniqueBy(list keyFn)
  let((seen result k)
    seen = nil
    result = nil
    foreach(item list
      k = funcall(keyFn item)
      unless(member(k seen)
        seen = cons(k seen)
        result = append1(result item)
      )
    )
    result
  )
)

;; 输入：value — 任意纯列表结构（字符串/数字/符号等原子共享）
;; 输出：递归复制所有列表节点后的新结构
;; 功能：为窗口快照等场景提供深拷贝，避免后续对配置列表的修改污染快照
procedure(GLTi_deepCopy(value)
  if(listp(value) then
    let((result)
      foreach(item value
        result = append1(result GLTi_deepCopy(item))
      )
      result
    )
  else
    value
  )
)

;; 输入：key — 查找键，alist — assoc 列表 list((key value), ...)
;; 输出：找到返回 value，未找到返回 nil
;; 功能：在 assoc 列表中按 key 查找对应 value
procedure(GLTi_assocGet(key alist)
  let((entry)
    entry = assoc(key alist)
    if(entry then cadr(entry) else nil)
  )
)

;; 输入：key — 键，value — 新值，alist — assoc 列表
;; 输出：更新后的新 assoc 列表（不修改原列表）
;; 功能：若 key 已存在则替换 value，否则追加 (key value) 条目
procedure(GLTi_assocSet(key value alist)
  let((entry result)
    entry = assoc(key alist)
    if(entry then
      result = nil
      foreach(e alist
        if(equal(car(e) key) then
          result = append1(result list(key value))
        else
          result = append1(result e)
        )
      )
      result
    else
      append1(alist list(key value))
    )
  )
)
