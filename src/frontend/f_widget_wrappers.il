;; ===================================================================
;; f_widget_wrappers.il — 通用表单/对话框/报告字段帮助函数
;;
;; 职责：表单字段通用读写与使能、报告字段摘要、路径 Hint 刷新、选中项映射、
;;       文件查看与对话框薄封装（不再为每个控件写单行包装）
;; 依赖：f_globals.il、u_string.il、u_path.il
;; ===================================================================

;; ---------- 对话框/文件薄封装 ----------

procedure(GLTf_openFileView(path)
  errset(view(GLTi_pathToAbsolute(path)) nil)
  nil
)

procedure(GLTf_showWarningDialog(title message)
  hiDisplayAppDBox(?name 'GLT_WarningDialog
    ?dialogType hicWarningDialog
    ?buttonLayout 'Close
    ?dboxBanner title
    ?dboxText message)
)

procedure(GLTf_showInfoDialog(title message)
  hiDisplayAppDBox(?name 'GLT_InfoDialog
    ?dialogType hicInformationDialog
    ?buttonLayout 'Close
    ?dboxBanner title
    ?dboxText message)
)

procedure(GLTf_askYesNoDialog(title message)
  hiDisplayAppDBox(?name 'GLT_YesNoDialog
    ?dialogType hicQuestionDialog
    ?buttonLayout 'YesNo
    ?dboxBanner title
    ?dboxText message)
)

procedure(GLTf_askOkCancelDialog(title message okText)
  eq(hiDisplayUserDBox(
    ?name 'GLT_OkCancelDialog
    ?dialogType hicQuestionDialog
    ?dialogStyle 'modal
    ?dboxBanner title
    ?dboxText message
    ?buttons list(okText "Cancel")
    ?defaultButton 1) 1)
)

;; ---------- 配置窗口字段通用访问 ----------
;; page 为 configTab 下的 tabPage_* 符号，field 为控件字段名符号。

procedure(GLTf_fieldGet(page field)
  let((form tabPage)
    form = GLTv_windowForm
    if(form then
      tabPage = get(get(form 'configTab) page)
      if(tabPage then get(tabPage field) else nil)
    else
      nil
    )
  )
)

procedure(GLTf_fieldRead(page field)
  let((f)
    f = GLTf_fieldGet(page field)
    if(f then f->value else nil)
  )
)

procedure(GLTf_fieldSet(page field value)
  let((f)
    f = GLTf_fieldGet(page field)
    when(f f->value = value)
  )
)

procedure(GLTf_fieldSetEnabled(page field flag)
  let((f)
    f = GLTf_fieldGet(page field)
    when(f f->enabled = flag)
  )
)

procedure(GLTf_fieldSetText(page field text)
  let((f)
    f = GLTf_fieldGet(page field)
    when(f f->buttonText = text)
  )
)

procedure(GLTf_reportFill(page field data)
  let((f)
    f = GLTf_fieldGet(page field)
    when(f
      f->choices = data
      f->value = nil
    )
  )
)

procedure(GLTf_reportSelected(page field)
  let((f)
    f = GLTf_fieldGet(page field)
    if(f hiReportGetSelectedItems(f) else nil)
  )
)

procedure(GLTf_reportChoices(page field)
  let((f)
    f = GLTf_fieldGet(page field)
    if(f f->choices else nil)
  )
)

;; 路径字段 Hint 刷新：text 为空 / 与已保存一致 / 可保存 / 非法
procedure(GLTf_pathHintRefresh(page field hintField value savedValue invalidText)
  let((text)
    cond(
      (GLTi_strEqual(value "") text = "Empty")
      (GLTi_strEqual(value savedValue)
        text = if(GLTi_pathIsValid(value) then "" else invalidText))
      (GLTi_pathIsValid(value) text = "Save required")
      (t text = invalidText)
    )
    GLTf_fieldSet(page hintField text)
  )
)

;; 路径字段输入校验：合法则规范化（可选补尾 /），否则回退已保存值
procedure(GLTf_pathFieldNormalize(page field ensureTrailing savedValue warnText)
  let((value finalValue)
    value = GLTf_fieldRead(page field)
    if(GLTi_pathIsValid(value) then
      finalValue = if(ensureTrailing then GLTi_pathEnsureTrailingSlash(value) else value)
    else
      GLTi_writeLog('WARN sprintf(nil "%s: %s" warnText savedValue))
      finalValue = savedValue
    )
    GLTf_fieldSet(page field finalValue)
    finalValue
  )
)

;; 选中索引（choices 行位置）映射回记录列表：按 keys/cols 对应字段逐项匹配
procedure(GLTf_selectedRecords(selected choices records keys cols)
  let((result row matched)
    foreach(idx selected
      row = nth(idx choices)
      foreach(rec records
        matched = t
        let((i))
          for(i 0 length(keys) - 1
            unless(GLTi_strEqual(GLTi_assocGet(nth(i keys) rec) nth(nth(i cols) row))
              matched = nil)
          )
        )
        when(matched result = append1(result rec))
      )
    )
    result
  )
)
