;; P-009 GUI: live enabled/invisible dynamic toggles
P009_flagPort = outfile("/tmp/p009_probe/gui_field_flags_events.log" "w")
procedure(P009_flaglog(msg)
  fprintf(P009_flagPort "%s\n" msg)
  drain(P009_flagPort)
)
procedure(P009_flagCB(@rest args)
  let((form r)
    form = if(hiIsForm(cadr(args)) then cadr(args) else hiGetCurrentForm())
    P009_flaglog(sprintf(nil "TOGGLE-ENTER A.enabled=%L B.invisible=%L"
      form->p009_flagA->enabled form->p009_flagB->invisible))
    form->p009_flagA->enabled = if(form->p009_flagA->enabled then nil else t)
    form->p009_flagB->invisible = if(form->p009_flagB->invisible then nil else t)
    P009_flaglog(sprintf(nil "TOGGLE-AFTER A.enabled=%L B.invisible=%L"
      form->p009_flagA->enabled form->p009_flagB->invisible))
  )
  t
)
procedure(P009_guiFlags()
  let((a b btn form)
    a = hiCreateStringField(?name 'p009_flagA ?prompt "Enable A:" ?value "A" ?editable t ?enabled t)
    b = hiCreateStringField(?name 'p009_flagB ?prompt "Hide B:" ?value "B" ?editable t ?enabled t)
    btn = hiCreateButton(?name 'p009_flagBtn ?buttonText "Toggle" ?callback 'P009_flagCB)
    form = hiCreateAppForm(?name 'p009_flagForm ?formTitle "P009 Flags"
             ?dontBlock t ?dialogStyle 'modeless ?buttonLayout 'Empty
             ?initialSize list(520 190)
             ?fields list(
               list(a 20:20 420:30 100)
               list(b 20:70 420:30 100)
               list(btn 20:120 120:30)))
    P009_flagForm = form
    hiInstantiateForm(form)
    hiSetFormPosition(list(80 80))
    hiDisplayForm(form)
    P009_flaglog("FORM-DISPLAYED")
  )
)
P009_guiFlags()
