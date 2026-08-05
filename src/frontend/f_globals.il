;; ===================================================================
;; f_globals.il — 前端全局变量声明
;;
;; 职责：声明并初始化全部 GLTv_* 全局变量（8 个）
;; 依赖：无
;; 说明：本文件仅做变量声明与初始值设定，具体赋值由各前端模块完成
;; ===================================================================

;; 8.0 Version — 软件版本号（全局常量，不落盘）
GLTv_version = "V0.93Beta"

;; 8.1 Bootstrap — 启动环境（启动时一次性写入，之后全文件只读）
GLTv_bootstrap = nil

;; 8.2 Config — 当前配置（所有持久化信息的内存载体）
GLTv_config = nil

;; 8.3 Window — 窗口运行时
GLTv_windowForm = nil
GLTv_doneInProgress = nil

;; 8.4 Registry — 注册表（内存索引，不落盘）
GLTv_registry = list(
  list('menuItems list(
    list('system   nil)
    list('cmd      nil)
    list('plugins  nil)
  ))
  list('loadedPaths nil)
)

;; 8.5 Log — 日志计数器（内存状态，不落盘）
GLTv_logLineCount = nil

;; 8.6 Menu — 菜单控件
GLTv_menu = nil

;; 8.7 LitePlugin — 轻量插件
GLT_litePlugin_version = "V1.0Alpha"
unless(boundp('GLTv_litePluginForms)
  GLTv_litePluginForms = makeTable("litePluginForms" nil)
)
