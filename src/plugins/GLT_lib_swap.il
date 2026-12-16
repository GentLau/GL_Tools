;; ==============================================================================
;; GLT_lib_swap.il — GL_Tools 插件：原理图器件库替换 (Lib A -> Lib B)
;;
;; 菜单路径: Tools > Lib Swap A->B
;; 功能: 将所选 cellView 中所有引用库 A 的 instance 直接替换 master
;;       为库 B 中同名同视图的 cell，并保存。
;; 依赖: GL_Tools 已加载 (提供 GLT_litePlugin)
;; 用法: load "GLT_lib_swap.il"
;; ==============================================================================

GLT_libSwap_version = "V1.0"

;; ==============================================================================
;; 核心功能：指定 cellView 中 instance 的库引用 A 替换为 B
;; ==============================================================================
procedure(GLT_libSwap_run(lib cell view srcLib dstLib)
  let((cv (count 0) targetMaster)
    cv = dbOpenCellViewByType(lib cell view nil "a")
    when(cv
      foreach(inst cv~>instances
        when(inst~>libName == srcLib
          targetMaster = dbOpenCellViewByType(dstLib inst~>cellName inst~>viewName nil "r")
          when(targetMaster
            inst~>master = targetMaster
            count++
          )
        )
      )
      schCheck(cv)
      when(count > 0 dbSave(cv))
      printf("GLT_libSwap: 替换完成，%s/%s/%s 共替换 %d 个器件 (%s -> %s)。\n"
             lib cell view count srcLib dstLib)
    )
  )
)

;; ==============================================================================
;; 注册菜单 (Tools > Lib Swap A->B)
;; ==============================================================================
let((ret)
  ret = GLT_litePlugin("Lib Swap A->B" 'GLT_libSwap_run list(
    list("Library"    'libName)
    list("Cell"       'cellName)     ;; 联动上面的 lib
    list("View"       'viewName "schematic")  ;; 联动 lib + cell
    list("Source Lib (A)" 'libName)
    list("Target Lib (B)" 'libName)
  ) "/Tools/")
  if(car(ret) then
    printf("Loaded: GLT_lib_swap.il (%s)  id: %s\n" GLT_libSwap_version caddr(ret))
  else
    printf("WARN: GLT_lib_swap registration failed: %s\n" cadr(ret))
  )
)

;; ==============================================================================
;; 注册菜单 (Tools > Lib Swap A->B)
;; ==============================================================================
let((ret)
  ret = GLT_litePlugin("Lib Swap A->B" 'GLT_libSwap_run list(
    list("Library"    'libName)
    list("Cell"       'cellName)     ;; 联动上面的 lib
    list("View"       'viewName "schematic")  ;; 联动 lib + cell
    list("Source Lib (A)" 'libName)
    list("Target Lib (B)" 'libName)
  ) "/Tools/")
  if(car(ret) then
    printf("Loaded: GLT_lib_swap.il (%s)  id: %s\n" GLT_libSwap_version caddr(ret))
  else
    printf("WARN: GLT_lib_swap registration failed: %s\n" cadr(ret))
  )
)
