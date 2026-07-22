;; ==============================================================================
;; GLT_extract_connectivity.il — GL_Tools 插件：原理图连接关系提取
;;
;; 菜单路径: Extract > connectivity
;; 功能: 弹出配置窗口 → 选择 Schematic → 提取连接关系 → 输出紧凑文本文件
;; 依赖: GL_Tools 已加载 (提供 GLT_addMenuItem)
;; 用法: load "GLT_extract_connectivity.il"
;;
;; 输出格式 (OCR友好):
;;   M <moduleName>
;;   P <port1>:<dir1>,<port2>:<dir2>,...
;;   I <cellRef>,<instName>,<pin1>=<net1>,<pin2>=<net2>,...
;;   E
;; ==============================================================================

;; ---- 全局变量: 窗口句柄 ----
GLT_extConn_form = nil

;; ==============================================================================
;; 窗口创建
;; ==============================================================================
procedure(GLT_extConn_createForm(@optional (cv nil))
  let((fields
        libField cellField viewField
        filterField libFilterField outPathField
        runButton viewButton
        defaultFilter defaultLibFilter defaultOutPath
        defaultLib defaultCell defaultView)

    ;; 尝试获取当前 cellView 用于默认值
    unless(cv
      cv = geGetEditCellView()
    )

    ;; 默认值
    defaultLib  = if(cv then cv~>libName  else "")
    defaultCell = if(cv then cv~>cellName else "")
    defaultView = if(cv then cv~>viewName else "schematic")
    defaultFilter    = "VDD VSS VNW VPW"
    defaultLibFilter = "basic"
    defaultOutPath   = if(cv then
      sprintf(nil "/share/jtliu/%s_netlist.txt" cv~>cellName)
    else
      "/share/jtliu/netlist.txt"
    )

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
      ?callback "GLT_extConn_runCB()"
    )

    ;; 按钮: View — 查看输出文件
    viewButton = hiCreateButton(
      ?name 'viewButton
      ?buttonText "View"
      ?callback "GLT_extConn_viewCB()"
    )

    fields = list(
      list(libField        10:10  200:30  60)
      list(cellField      10:50  200:30  60)
      list(viewField      10:90  200:30  60)
      list(filterField   220:10  300:30  140)
      list(libFilterField 220:50  300:30  140)
      list(outPathField  220:90  300:30  140)
      list(runButton      10:140  80:30)
      list(viewButton    100:140  80:30)
    )

    GLT_extConn_form = hiCreateAppForm(
      ?name 'GLT_extConnForm
      ?formTitle "Extract Connectivity"
      ?initialSize list(560 210)
      ?dialogStyle 'modeless
      ?dontBlock t
      ?fields fields
    )

    ;; 设置 file selector 对话框属性
    GLT_extConn_form->outPathField->hiFileDialogCaption = "Save Output As"
    GLT_extConn_form->outPathField->hiFileDialogFilter = "Text (*.txt);;All Files (*)"
    GLT_extConn_form->outPathField->hiSimplifyFilename = t
  )
)

;; ==============================================================================
;; 菜单回调: 打开配置窗口
;; ==============================================================================
procedure(GLT_extConn_openForm()
  let((cv)
    cv = geGetEditCellView()
    ;; 每次打开都重建窗口以刷新默认值 (跟随当前编辑 cell)
    GLT_extConn_createForm(cv)

    ;; 窗口实例化后才能调用 ddHiLinkFields
    GLT_extConn_form = hiDisplayForm(GLT_extConn_form)

    ;; Library → Cell → View 三级联动
    ddHiLinkFields(
      GLT_extConn_form->libField
      GLT_extConn_form->cellField
      GLT_extConn_form->viewField
    )
  )
)

;; ==============================================================================
;; View 回调: 用 view() 打开当前输出路径中的文件
;; ==============================================================================
procedure(GLT_extConn_viewCB()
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

;; ==============================================================================
;; Run 回调: 读取窗口参数 → 打开 cellView → 执行提取
;; ==============================================================================
procedure(GLT_extConn_runCB()
  let((cv libName cellName viewName filterStr libFilterStr outPath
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
            pinName = it~>term~>name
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
  )
)

;; ==============================================================================
;; 辅助函数
;; ==============================================================================

;; 解析空格/制表符分隔的过滤列表 → list
procedure(GLT_extConn_parseFilterList(str)
  let((result current ch i len)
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
    result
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
    upperStr = upperCase(str)
    foreach(item lst
      when(equal(upperStr upperCase(item))
        found = t
      )
    )
    found
  )
)

;; ==============================================================================
;; 向 GL_Tools 注册菜单 (Extract > connectivity)
;; ==============================================================================
let((ret)
  ret = GLT_addMenuItem("connectivity" 'GLT_extConn_openForm 'item t "/Extract/")
  if(car(ret) then
    printf("Loaded: GLT_extract_connectivity.il\n")
    printf("  Menu: Extract > connectivity  (id: %s)\n" caddr(ret))
  else
    printf("WARN: GLT_extract_connectivity menu registration failed: %s\n" cadr(ret))
  )
)
