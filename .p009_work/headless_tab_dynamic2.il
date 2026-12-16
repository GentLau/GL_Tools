;; P-009 headless: TabField current-page side effects via instantiated form handle
P009_td2Port = outfile("/tmp/p009_probe/headless_tab_dynamic2_events.log" "w")
procedure(P009_td2log(msg)
  fprintf(P009_td2Port "%s\n" msg)
  drain(P009_td2Port)
)
procedure(P009_td2CB(@rest args)
  P009_td2log(sprintf(nil "TAB-CB argc=%d args=%L formValue=%L"
    length(args) args p009_td2Form->p009_td2Tab->value))
  t
)
procedure(P009_widgetGet(obj path)
  let((cur)
    cur = obj
    foreach(p path when(cur cur = get(cur p)))
    cur
  )
)
procedure(P009_td2Probe()
  let((f1 f2 f3 tab form)
    f1 = hiCreateStringField(?name 'p009_td2F1 ?prompt "P1:" ?value "1" ?editable t ?enabled t)
    f2 = hiCreateStringField(?name 'p009_td2F2 ?prompt "P2:" ?value "2" ?editable t ?enabled t)
    f3 = hiCreateStringField(?name 'p009_td2F3 ?prompt "P3:" ?value "3" ?editable t ?enabled t)
    tab = hiCreateTabField(?name 'p009_td2Tab ?tabs list("Page A" "Page B" "Page C") ?pageBase 'p009td2
            ?fields list(
              list(list(f1 0:0 200:30 80))
              list(list(f2 0:0 200:30 80))
              list(list(f3 0:0 200:30 80)))
            ?callback 'P009_td2CB)
    form = hiCreateAppForm(?name 'p009_td2Form ?formTitle "P009 TabDynamic2"
             ?fields list(list(tab 10:10 360:140 80))
             ?buttonLayout 'Empty ?dialogStyle 'modeless ?dontBlock t)
    p009_td2Form = form
    hiInstantiateForm(form)
    P009_td2log(sprintf(nil "INIT formValue=%L" form->p009_td2Tab->value))
    form->p009_td2Tab->value = 2
    P009_td2log(sprintf(nil "AFTER-SET-2 formValue=%L" form->p009_td2Tab->value))
    P009_widgetGet(form list('p009_td2Tab 'p009td2_Page_A))->enabled = nil
    P009_td2log(sprintf(nil "AFTER-DISABLE-PAGE-A formValue=%L pageAenabled=%L pageBenabled=%L"
      form->p009_td2Tab->value
      P009_widgetGet(form list('p009_td2Tab 'p009td2_Page_A))->enabled
      P009_widgetGet(form list('p009_td2Tab 'p009td2_Page_B))->enabled))
    P009_widgetGet(form list('p009_td2Tab 'p009td2_Page_B))->enabled = nil
    P009_td2log(sprintf(nil "AFTER-DISABLE-PAGE-B formValue=%L pageAenabled=%L pageBenabled=%L"
      form->p009_td2Tab->value
      P009_widgetGet(form list('p009_td2Tab 'p009td2_Page_A))->enabled
      P009_widgetGet(form list('p009_td2Tab 'p009td2_Page_B))->enabled))
    P009_td2log(sprintf(nil "END"))
  )
)
P009_td2Probe()
