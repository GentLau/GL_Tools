;; P-009 headless: generic path access, dynamic properties, tab pages
procedure(P009_widgetGet(obj path)
  let((cur)
    cur = obj
    foreach(p path
      when(cur
        cur = get(cur p)
      )
    )
    cur
  )
)
procedure(P009_genericProbe()
  let((fld ta1 ta2 tab form o r)
    fld = hiCreateStringField(?name 'p009_gField ?prompt "G:" ?value "g0" ?editable t ?enabled t)
    ta1 = hiCreateStringField(?name 'p009_gPageAField ?prompt "A:" ?value "a0" ?editable t ?enabled t)
    ta2 = hiCreateStringField(?name 'p009_gPageBField ?prompt "B:" ?value "b0" ?editable t ?enabled t)
    tab = hiCreateTabField(?name 'p009_gTab ?tabs list("Page A" "Page B") ?pageBase 'p009g
            ?fields list(
              list(list(ta1 0:0 200:30 80))
              list(list(ta2 0:0 200:30 80))))
    form = hiCreateAppForm(?name 'p009_genericForm ?formTitle "P009 Generic"
             ?fields list(
               list(fld 20:20 320:30 80)
               list(tab 20:70 320:120 80))
             ?buttonLayout 'Empty ?dialogStyle 'modeless ?dontBlock t)
    p009_genericForm = form
    hiInstantiateForm(form)
    o = P009_widgetGet(form list('p009_gField))
    printf("P009-H6 GET field=%L hiFieldSym=%L value=%L\n" o o->hiFieldSym o->value)
    o->value = "g1"
    printf("P009-H6 SETVALUE value=%L\n" o->value)
    o->enabled = nil
    o->invisible = t
    printf("P009-H6 SETFLAGS enabled=%L invisible=%L\n" o->enabled o->invisible)
    o = P009_widgetGet(form list('p009_gTab))
    printf("P009-H6 TAB value=%L tabEnabled=%L\n" o->value o->enabled)
    printf("P009-H6 PAGES numeric=%L label=%L direct=%L\n"
      P009_widgetGet(form list('p009_gTab 'p009g1))
      P009_widgetGet(form list('p009_gTab 'p009g_Page_A))
      P009_widgetGet(form list('p009_gTab 'p009g2 'p009_gPageBField)))
    o = P009_widgetGet(form list('p009_gTab 'p009g_Page_A))
    printf("P009-H6 PAGE-A enabled=%L child=%L\n" o->enabled o->p009_gPageAField)
    o = P009_widgetGet(form list('p009_gTab 'p009g_Page_A 'p009_gPageAField))
    printf("P009-H6 CHILD before enabled=%L invisible=%L value=%L\n" o->enabled o->invisible o->value)
    o->enabled = nil
    o->invisible = t
    printf("P009-H6 CHILD after enabled=%L invisible=%L value=%L\n" o->enabled o->invisible o->value)
    P009_widgetGet(form list('p009_gTab 'p009g_Page_A))->enabled = nil
    P009_widgetGet(form list('p009_gTab 'p009g_Page_A 'p009_gPageAField))->enabled = t
    printf("P009-H6 CHILD-in-disabled-page enabled=%L pageEnabled=%L\n"
      P009_widgetGet(form list('p009_gTab 'p009g_Page_A 'p009_gPageAField))->enabled
      P009_widgetGet(form list('p009_gTab 'p009g_Page_A))->enabled)
    printf("P009-H6 MISSING page=%L field=%L\n"
      P009_widgetGet(form list('p009_gTab 'noSuchPage))
      P009_widgetGet(form list('p009_gTab 'p009g2 'noSuchField)))
    printf("P009-H6 SETTAB value-before=%L\n" P009_widgetGet(form list('p009_gTab))->value)
    P009_widgetGet(form list('p009_gTab))->value = 2
    printf("P009-H6 SETTAB value-after=%L\n" P009_widgetGet(form list('p009_gTab))->value)
    printf("P009-H6 END\n")
  )
)
P009_genericProbe()
