;; GLT_extract_connectivity.il — GL_Tools 插件：原理图连接关系提取
;;
;; 类型: 独立外部示例插件（位于 src/plugins/，不打包进单文件）
;; 用法: load "GLT_extract_connectivity.il"（加载后自行注册 Extract > connectivity）
;; 功能: 弹出配置窗口 → 选择 Schematic → 提取连接关系 → 输出紧凑文本文件
;; 依赖: GL_Tools 已加载 (提供公开菜单与缓存 API)
;;
;; 输出格式 (OCR友好):
;;   M <moduleName>
;;   P <port1>:<dir1>,<port2>:<dir2>,...
;;   I <cellRef>,<instName>,<pin1>=<net1>,<pin2>=<net2>,...
;;   E

;; ---- 全局变量: 窗口句柄 ----
GLT_extConn_form = nil
;; ---- 版本号（全局常量，参照主程序 GLTv_version） ----
GLT_extConn_version = "V1.1.0"

;; 原生字符串裁剪（插件零依赖 GLTi_* 内部工具）
procedure(GLT_extConn_trim(text)
  let((a b)
    text = if(stringp(text) then text else "")
    a = 1
    b = strlen(text)
    while(a <= b && member(substring(text a 1) list(" " "\t" "\r" "\n"))
      a = a + 1
    )
    while(b >= a && member(substring(text b 1) list(" " "\t" "\r" "\n"))
      b = b - 1
    )
    if(a <= b then substring(text a b - a + 1) else "")
  )
)

;; 默认输出路径：优先使用插件共享缓存目录，否则回退当前工作目录
procedure(GLT_extConn_defaultOutPath(cellName)
  let((cacheDir fileName)
    cellName = GLT_extConn_trim(cellName)
    fileName = if(strlen(cellName) > 0 then
      strcat(cellName "_netlist.txt")
    else
      "netlist.txt"
    )
    cacheDir = nil
    when(isCallable('GLT_getCacheDir)
      cacheDir = GLT_getCacheDir()
    )
    if(stringp(cacheDir) && strlen(cacheDir) > 0 then
      strcat(cacheDir fileName)
    else
      strcat("./" fileName)
    )
  )
)

;; 窗口创建
procedure(GLT_extConn_createForm(@optional (cv nil))
  let((fields
        libField cellField viewField
        filterField libFilterField outPathField
        runButton viewButton
        defaultFilter defaultLibFilter defaultOutPath
        defaultLib defaultCell defaultView)

    ;; 默认值（cv 由调用方传入，nil 时使用空默认值）
    defaultLib  = if(cv then cv~>libName  else "")
    defaultCell = if(cv then cv~>cellName else "")
    defaultView = if(cv then cv~>viewName else "schematic")
    defaultFilter    = "VDD VSS VNW VPW"
    defaultLibFilter = "basic"
    defaultOutPath   = GLT_extConn_defaultOutPath(if(cv then cv~>cellName else nil))

    ;; ---- 互动式 Library / Cell / View 三级联动 ----
    libField = ddHiCreateLibraryComboField(
      ?name    'libField
      ?prompt  "Library"
      ?value   defaultLib
      ?defValue defaultLib
    )

    cellField = ddHiCreateCellComboField(
      ?name    'cellField
      ?prompt  "Cell"
      ?value   defaultCell
      ?defValue defaultCell
      ?callback "GLT_extConn_cellChangedCB( GLT_extConn_form )"
    )

    viewField = ddHiCreateViewComboField(
      ?name       'viewField
      ?prompt     "View"
      ?value      defaultView
      ?defValue   defaultView
      ?viewTypes  '("schematic")
    )

    ;; 字段: 过滤引脚名 (空格分隔, 大小写不敏感)
    filterField = hiCreateStringField(
      ?name 'filterField
      ?prompt "Filter Pins (space-separated):"
      ?value defaultFilter
      ?editable t
      ?enabled t
    )

    ;; 字段: 跳过库名 (空格分隔, 精确匹配)
    libFilterField = hiCreateStringField(
      ?name 'libFilterField
      ?prompt "Skip Libraries (space-separated):"
      ?value defaultLibFilter
      ?editable t
      ?enabled t
    )

    ;; 字段: 输出文件路径 (互动式文件选择, 可新建)
    outPathField = hiCreateFileSelectorField(
      ?name    'outPathField
      ?mode    'anyFile
      ?prompt  "Output File:"
      ?value   defaultOutPath
      ?defValue defaultOutPath
      ?editable t
      ?enabled  t
    )

    ;; 按钮: Run — 执行提取
    runButton = hiCreateButton(
      ?name 'runButton
      ?buttonText "Run"
      ?callback 'GLT_extConn_runCB
    )

    ;; 按钮: View — 查看输出文件
    viewButton = hiCreateButton(
      ?name 'viewButton
      ?buttonText "View"
      ?callback 'GLT_extConn_viewCB
    )

    fields = list(
      list(libField         20:20   700:30  210)
      list(cellField        20:60   700:30  210)
      list(viewField        20:100  700:30  210)
      list(filterField      20:140  700:30  210)
      list(libFilterField   20:180  700:30  210)
      list(outPathField     20:220  700:30  210)
      list(runButton        20:275   90:30)
      list(viewButton      120:275   90:30)
    )

    GLT_extConn_form = hiCreateAppForm(
      ?name 'GLT_extConnForm
      ?formTitle "Extract Connectivity"
      ?initialSize list(760 340)
      ?dialogStyle 'modeless
      ?dontBlock t
      ?buttonLayout 'Empty
      ?fields fields
    )

    ;; 设置 file selector 对话框属性
    GLT_extConn_form->outPathField->hiFileDialogCaption = "Save Output As"
    GLT_extConn_form->outPathField->hiFileDialogFilter = "Text (*.txt);;All Files (*)"
    GLT_extConn_form->outPathField->hiSimplifyFilename = t
  )
)

;; 菜单回调: 打开配置窗口
procedure(GLT_extConn_openForm()
  let((cv)
    ;; 安全获取当前 cellView（无 schematic 窗口时 errset 静默返回 nil）
    cv = errset(geGetEditCellView())
    cv = if(cv then car(cv) else nil)

    if(GLT_extConn_form then
      ;; 窗口已存在 → 复用，只刷新默认值
      GLT_extConn_fillForm(cv)
      hiDisplayForm(GLT_extConn_form)
    else
      ;; 首次创建 → 创建 → instantiate → link → display
      GLT_extConn_createForm(cv)
      hiInstantiateForm(GLT_extConn_form)
      ddHiLinkFields(
        GLT_extConn_form->libField
        GLT_extConn_form->cellField
        GLT_extConn_form->viewField
      )
      hiDisplayForm(GLT_extConn_form)
    )
  )
)

;; 表单回填：将当前 cellView 的默认值写入已有窗口字段
procedure(GLT_extConn_fillForm(cv)
  let((defaultLib defaultCell defaultView defaultOutPath)
    defaultLib  = if(cv then cv~>libName  else "")
    defaultCell = if(cv then cv~>cellName else "")
    defaultView = if(cv then cv~>viewName else "schematic")
    defaultOutPath = GLT_extConn_defaultOutPath(if(cv then cv~>cellName else nil))
    GLT_extConn_form->libField->value     = defaultLib
    GLT_extConn_form->cellField->value    = defaultCell
    GLT_extConn_form->viewField->value    = defaultView
    GLT_extConn_form->outPathField->value = defaultOutPath
  )
)

;; Cell 变更回调：Cell 切换时自动更新 Output File 路径
;; 由 ddHiCreateCellComboField ?callback 以 string 形式注册：
;;   "GLT_extConn_cellChangedCB( GLT_extConn_form )"
procedure(GLT_extConn_cellChangedCB(form)
  let((cellName)
    cellName = form->cellField->value
    when(cellName && neq(cellName "")
      form->outPathField->value = GLT_extConn_defaultOutPath(cellName)
    )
  )
)

;; View 回调: 用 view() 打开当前输出路径中的文件
;; 签名遵循 hiCreateButton callback 规范: (o_field g_scope)
procedure(GLT_extConn_viewCB(o_field g_scope)
  let((outPath)
    outPath = GLT_extConn_form->outPathField->value
    if(outPath && isFile(outPath) then
      view(outPath)
    else
      hiDisplayAppDBox(
        ?name 'GLT_extConnViewErr
        ?dialogType hicWarningDialog
        ?buttonLayout 'Close
        ?dboxBanner "File Not Found"
        ?dboxText sprintf(nil "Output file does not exist yet:\n%s\n\nClick Run first." outPath)
      )
    )
  )
)

;; Run 回调: 读取窗口参数 → 打开 cellView → 执行提取
;; 签名遵循 hiCreateButton callback 规范: (o_field g_scope)
procedure(GLT_extConn_runCB(o_field g_scope)
  prog((cv libName cellName viewName filterStr libFilterStr outPath
       filterList libFilterList
       outPort instTable pinTable
       nets instName cellRef instLibName pinName netName
       connCount excludedCount skippedCount
       it inst allInsts pins pinEnt)

    ;; 读取表单值 (从全局窗口句柄)
    libName  = GLT_extConn_form->libField->value
    cellName = GLT_extConn_form->cellField->value
    viewName = GLT_extConn_form->viewField->value

    unless(libName && cellName && viewName
      printf("ERROR: Library/Cell/View must be specified!\n")
      hiDisplayAppDBox(
        ?name 'GLT_extConnLibErr
        ?dialogType hicErrorDialog
        ?buttonLayout 'Close
        ?dboxBanner "Error"
        ?dboxText "Please specify Library, Cell, and View."
      )
      return(nil)
    )

    ;; 打开目标 cellView
    cv = dbOpenCellViewByType(libName cellName viewName "" "r")
    unless(cv
      printf("ERROR: Cannot open %s/%s/%s\n" libName cellName viewName)
      hiDisplayAppDBox(
        ?name 'GLT_extConnOpenErr
        ?dialogType hicErrorDialog
        ?buttonLayout 'Close
        ?dboxBanner "Error"
        ?dboxText sprintf(nil "Cannot open cellview:\n%s/%s/%s" libName cellName viewName)
      )
      return(nil)
    )

    filterStr    = GLT_extConn_form->filterField->value
    libFilterStr = GLT_extConn_form->libFilterField->value
    outPath      = GLT_extConn_form->outPathField->value

    ;; 解析过滤列表 (空格分隔 → list)
    filterList    = GLT_extConn_parseFilterList(filterStr)
    libFilterList = GLT_extConn_parseFilterList(libFilterStr)

    printf("Extracting netlist: %s/%s/%s ...\n" libName cellName viewName)
    printf("  Output:      %s\n" outPath)
    printf("  Pin filter:  %L\n" filterList)
    printf("  Lib filter:  %L\n" libFilterList)

    outPort = outfile(outPath "w")
    connCount    = 0
    excludedCount = 0
    skippedCount  = 0
    instTable    = makeTable("instTable" nil)
    pinTable     = makeTable("pinTable" nil)

    ;; ---- 遍历 net 收集连接 ----
    nets = cv~>nets
    when(nets
      foreach(n nets
        netName = n~>name
        unless(netName
          netName = sprintf(nil "n%d" connCount)
        )

        when(n~>instTerms
          foreach(it n~>instTerms
            pinName = if(it~>term then it~>term~>name else nil)
            ;; 未绑定实例（如依赖库缺失）可能没有 term；跳过无效 pin，避免提取中断
            when(pinName
              inst    = it~>inst
              instLibName = inst~>libName

              ;; 检查 lib 过滤 (先于 pin 过滤, 性能更优)
              if(GLT_extConn_strInList(instLibName libFilterList) then
                skippedCount = skippedCount + 1
              else
                ;; 检查 pin 过滤 (大小写不敏感)
                if(GLT_extConn_strInListNoCase(pinName filterList) then
                  excludedCount = excludedCount + 1
                else
                  instName = inst~>name
                  cellRef  = inst~>cellName

                  unless(instTable[instName]
                    instTable[instName] = cellRef
                  )
                  unless(pinTable[instName]
                    pinTable[instName] = nil
                  )
                  pinTable[instName] = cons(list(pinName netName) pinTable[instName])
                  connCount = connCount + 1
                )
              )
            )
          )
        )
      )
    )

    ;; ---- M: module名 ----
    fprintf(outPort "M %s\n" cv~>cellName)

    ;; ---- P: 端口 (每行最多6个) ----
    let((ports cnt pp)
      ports = cv~>terminals
      when(ports
        cnt = 0
        foreach(pp ports
          cnt = cnt + 1
          if(equal(cnt 1) then
            fprintf(outPort "P %s:%s" pp~>name pp~>direction)
          else
            fprintf(outPort ",%s:%s" pp~>name pp~>direction)
          )
          if(equal(cnt 6) then
            fprintf(outPort "\n")
            cnt = 0
          )
        )
        unless(equal(cnt 0)
          fprintf(outPort "\n")
        )
      )
    )

    ;; ---- I: 器件 (逗号分隔, 按 instName 排序) ----
    allInsts = nil
    foreach(k instTable
      allInsts = cons(k allInsts)
    )
    allInsts = sort(allInsts 'alphalessp)

    foreach(instName allInsts
      cellRef = instTable[instName]
      pins = pinTable[instName]
      pins = reverse(pins)

      fprintf(outPort "I %s,%s" cellRef instName)
      foreach(pinEnt pins
        fprintf(outPort ",%s=%s" car(pinEnt) cadr(pinEnt))
      )
      fprintf(outPort "\n")
    )

    ;; ---- E: end ----
    fprintf(outPort "E\n")
    close(outPort)

    ;; 关闭打开的 cellView
    dbClose(cv)

    printf("\nDONE: %s\n" outPath)
    printf("  Instances:   %d\n" length(allInsts))
    printf("  Connections: %d\n" connCount)
    printf("  Filtered:    %d\n" excludedCount)
    printf("  Skipped:     %d\n" skippedCount)
    printf("============================================================\n\n")

    ;; 成功弹窗
    hiDisplayAppDBox(
      ?name 'GLT_extConnDone
      ?dialogType hicInformationDialog
      ?buttonLayout 'Close
      ?dboxBanner "Extraction Complete"
      ?dboxText sprintf(nil
        "Output: %s\nInstances: %d\nConnections: %d\nFiltered pins: %d\nSkipped libs: %d"
        outPath length(allInsts) connCount excludedCount skippedCount
      )
    )
    return(t)
  )
)

;; 辅助函数

;; 解析空格/制表符分隔的过滤列表 → list
procedure(GLT_extConn_parseFilterList(str)
  prog((result current ch i len)
    result = nil
    current = ""
    unless(stringp(str)
      return(nil)
    )
    len = strlen(str)
    for(i 1 len
      ch = substring(str i 1)
      if(ch == " " || ch == "\t" then
        unless(equal(current "")
          result = append1(result current)
          current = ""
        )
      else
        current = strcat(current ch)
      )
    )
    unless(equal(current "")
      result = append1(result current)
    )
    return(result)
  )
)

;; 检查字符串是否在列表中 (精确匹配, 大小写敏感)
procedure(GLT_extConn_strInList(str lst)
  let((found)
    found = nil
    foreach(item lst
      when(equal(str item)
        found = t
      )
    )
    found
  )
)

;; 检查字符串是否在列表中 (大小写不敏感)
procedure(GLT_extConn_strInListNoCase(str lst)
  let((found upperStr)
    found = nil
    when(stringp(str) || symbolp(str)
      upperStr = upperCase(str)
      foreach(item lst
        when(stringp(item) || symbolp(item)
          when(equal(upperStr upperCase(item))
            found = t
          )
        )
      )
    )
    found
  )
)

;; 独立加载时自注册菜单 (Extract > connectivity)
let((ret)
  ret = GLT_addMenuItem("connectivity" ?callback 'GLT_extConn_openForm ?parent "/Extract/")
  if(car(ret) then
    printf("Loaded: GLT_extract_connectivity.il  (%s)\n" GLT_extConn_version)
    printf("  Menu: Extract > connectivity  (id: %s)\n" caddr(ret))
  else
    printf("WARN: GLT_extract_connectivity menu registration failed: %s\n" cadr(ret))
  )
)
