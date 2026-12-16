;; P-009 GUI: programmatic form field value writes on a displayed form
P009_psPort = outfile("/tmp/p009_probe/gui_programmatic_set_events.log" "w")
procedure(P009_pslog(msg)
  fprintf(P009_psPort "%s\n" msg)
  drain(P009_psPort)
)
procedure(P009_psCb(@rest args)
  P009_pslog(sprintf(nil "TARGET-CB argc=%d args=%L" length(args) args))
  t
)
procedure(P009_psMod(@rest args)
  P009_pslog(sprintf(nil "TARGET-MOD argc=%d args=%L" length(args) args))
  t
)
procedure(P009_psSetCB(@rest args)
  let((field scope form)
    field = car(args)
    scope = cadr(args)
    form = if(hiIsForm(scope) then scope else hiGetCurrentForm())
    P009_pslog(sprintf(nil "SET-ENTER argc=%d form=%L" length(args) form))
    form->p009_psTarget->value = "programmatic"
    P009_pslog(sprintf(nil "SET-AFTER value=%L" form->p009_psTarget->value))
    form->p009_psModTarget->value = "programmatic-mod"
    P009_pslog(sprintf(nil "SET-AFTER-MOD value=%L" form->p009_psModTarget->value))
  )
  t
)
procedure(P009_guiProgrammaticSet()
  let((target modtarget setBtn form)
    target = hiCreateStringField(?name 'p009_psTarget ?prompt "CB:" ?value "orig" ?editable t ?enabled t
               ?callback 'P009_psCb)
    modtarget = hiCreateStringField(?name 'p009_psModTarget ?prompt "MOD:" ?value "orig" ?editable t ?enabled t
               ?modifyCallback 'P009_psMod)
    setBtn = hiCreateButton(?name 'p009_psButton ?buttonText "Set values" ?callback 'P009_psSetCB)
    form = hiCreateAppForm(?name 'p009_psForm ?formTitle "P009 ProgSet"
             ?dontBlock t ?dialogStyle 'modeless ?buttonLayout 'Empty
             ?initialSize list(480 190)
             ?fields list(
               list(target 20:20 400:30 80)
               list(modtarget 20:70 400:30 80)
               list(setBtn 20:120 160:30)))
    P009_psForm = form
    hiInstantiateForm(form)
    hiSetFormPosition(list(80 80))
    hiDisplayForm(form)
    P009_pslog("FORM-DISPLAYED")
  )
)
P009_guiProgrammaticSet()
