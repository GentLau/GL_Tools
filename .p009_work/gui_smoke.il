;; P-009 GUI smoke
procedure(P009_smokeLog(msg)
  printf("P009-GUI-SMOKE %s\n" msg)
)
P009_smokeForm = nil
P009_smokeField = hiCreateStringField(?name 'p009_smokeField ?prompt "Smoke:" ?value "hello" ?editable t ?enabled t)
P009_smokeForm = hiCreateAppForm(?name 'p009_smokeForm ?formTitle "P009 Smoke"
  ?dontBlock t ?dialogStyle 'modeless ?buttonLayout 'Empty
  ?initialSize list(420 120)
  ?fields list(list(P009_smokeField 0:0 360:30 80)))
hiInstantiateForm(P009_smokeForm)
hiSetFormPosition(list(60 60))
hiDisplayForm(P009_smokeForm)
P009_smokeLog("FORM-DISPLAYED")
