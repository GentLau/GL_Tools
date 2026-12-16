;; P-009 GUI: AppForm button callbacks and lifecycle state probe
P009_lifePort = outfile("/tmp/p009_probe/gui_lifecycle_events.log" "w")
procedure(P009_llog(msg)
  fprintf(P009_lifePort "%s\n" msg)
  drain(P009_lifePort)
)
procedure(P009_doneCB(@rest args)
  let((form)
    form = car(args)
    P009_llog(sprintf(nil "DONE-CALLBACK argc=%d form=%L isForm=%L isDisplayed=%L inFormApply=%L value=%L"
      length(args) form hiIsForm(form) hiIsFormDisplayed(form) hiInFormApply(form)
      get(form 'p009_lifeVal)->value))
  )
  t
)
procedure(P009_cancelCB(@rest args)
  let((form)
    form = car(args)
    P009_llog(sprintf(nil "CANCEL-CALLBACK argc=%d form=%L isForm=%L isDisplayed=%L inFormApply=%L value=%L"
      length(args) form hiIsForm(form) hiIsFormDisplayed(form) hiInFormApply(form)
      get(form 'p009_lifeVal)->value))
  )
  t
)
procedure(P009_defaultsCB(@rest args)
  let((form)
    form = car(args)
    P009_llog(sprintf(nil "DEFAULTS-CALLBACK argc=%d form=%L isDisplayed=%L value=%L inFormApply=%L"
      length(args) form hiIsFormDisplayed(form) get(form 'p009_lifeVal)->value hiInFormApply(form)))
    get(form 'p009_lifeVal)->value = "custom-default"
    P009_llog(sprintf(nil "DEFAULTS-CALLBACK-SET value=%L" get(form 'p009_lifeVal)->value))
  )
  t
)
procedure(P009_guiLife()
  let((val form r)
    val = hiCreateStringField(?name 'p009_lifeVal ?prompt "Value:" ?value "initial-D" ?editable t ?enabled t)
    form = hiCreateAppForm(?name 'p009_lifeForm ?formTitle "P009 Life"
             ?dontBlock t ?dialogStyle 'modeless
             ?buttonLayout '(OKCancelApply (Defaults P009_defaultsCB))
             ?callback list('P009_doneCB 'P009_cancelCB)
             ?initialSize list(520 160)
             ?fields list(list(val 20:20 420:30 100)))
    P009_lifeForm = form
    hiInstantiateForm(form)
    hiSetFormPosition(list(80 80))
    r = hiDisplayForm(form)
    P009_llog(sprintf(nil "DISPLAY-RETURN r=%L isForm=%L isDisplayed=%L" r hiIsForm(form) hiIsFormDisplayed(form)))
    r = hiDisplayForm(form)
    P009_llog(sprintf(nil "DISPLAY-RETURN-2ND r=%L isForm=%L isDisplayed=%L" r hiIsForm(form) hiIsFormDisplayed(form)))
    P009_llog(sprintf(nil "AFTER-2ND-DISPLAY value=%L" get(form 'p009_lifeVal)->value))
  )
)
P009_guiLife()
