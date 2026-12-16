;; P-009 headless: TabField current-page switching side effects
P009_tdPort = outfile("/tmp/p009_probe/headless_tab_dynamic_events.log" "w")
procedure(P009_tdlog(msg)
  fprintf(P009_tdPort "%s\n" msg)
  drain(P009_tdPort)
)
procedure(P009_tdCB(@rest args)
  P009_tdlog(sprintf(nil "TAB-CB argc=%d args=%L value=%L"
    length(args) args p009_tdForm->p009_tdTab->value))
  t
)
procedure(P009_widgetGet(obj path)
  let((cur)
    cur = obj
    foreach(p path when(cur cur = get(cur p)))
    cur
  )
)
procedure(P009_tdProbe()
  let((f1 f2 f3 tab form)
    f1 = hiCreateStringField(?name 'p009_tdF1 ?prompt "P1:" ?value "1" ?editable t ?enabled t)
    f2 = hiCreateStringField(?name 'p009_tdF2 ?prompt "P2:" ?value "2" ?editable t ?enabled t)
    f3 = hiCreateStringField(?name 'p009_tdF3 ?prompt "P3:" ?value "3" ?editable t ?enabled t)
    tab = hiCreateTabField(?name 'p009_tdTab ?tabs list("Page A" "Page B" "Page C") ?pageBase 'p009td
            ?fields list(
              list(list(f1 0:0 200:30 80))
              list(list(f2 0:0 200:30 80))
              list(list(f3 0:0 200:30 80)))
            ?callback 'P009_tdCB)
    form = hiCreateAppForm(?name 'p009_tdForm ?formTitle "P009 TabDynamic"
             ?fields list(list(tab 10:10 360:140 80))
             ?buttonLayout 'Empty ?dialogStyle 'modeless ?dontBlock t)
    p009_tdForm = form
    hiInstantiateForm(form)
    P009_tdlog(sprintf(nil "INIT value=%L" tab->value))
    P009_tdlog(sprintf(nil "READ-PAGE2-FIELD value=%L tabValue=%L"
      P009_widgetGet(form list('p009_tdTab 'p009td2 'p009_tdF2)) tab->value))
    P009_tdlog(sprintf(nil "READ-PAGE2-LABEL-FIELD value=%L tabValue=%L"
      P009_widgetGet(form list('p009_tdTab 'p009td_Page_B 'p009_tdF2)) tab->value))
    P009_tdlog(sprintf(nil "READ-PAGE1-FIELD value=%L tabValue=%L"
      P009_widgetGet(form list('p009_tdTab 'p009td1 'p009_tdF1)) tab->value))
    tab->value = 2
    P009_tdlog(sprintf(nil "AFTER-SET-2 value=%L" tab->value))
    P009_widgetGet(form list('p009_tdTab 'p009td_Page_B))->enabled = nil
    P009_tdlog(sprintf(nil "AFTER-DISABLE-CURRENT-PAGE2 value=%L page2enabled=%L page3enabled=%L"
      tab->value P009_widgetGet(form list('p009_tdTab 'p009td2))->enabled
      P009_widgetGet(form list('p009_tdTab 'p009td3))->enabled))
    P009_tdlog(sprintf(nil "END"))
  )
)
P009_tdProbe()
