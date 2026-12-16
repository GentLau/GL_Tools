;; P-009 GUI: BooleanButton and Button callback signature/timing
P009_buttonsPort = outfile("/tmp/p009_probe/gui_buttons_events.log" "w")
procedure(P009_blog(msg)
  fprintf(P009_buttonsPort "%s\n" msg)
  drain(P009_buttonsPort)
)
procedure(P009_boolSym(@rest args)
  P009_blog(sprintf(nil "BOOL-SYM argc=%d args=%L" length(args) args))
  t
)
P009_boolObj = lambda((@rest args)
  P009_blog(sprintf(nil "BOOL-OBJ argc=%d args=%L" length(args) args))
  t
)
procedure(P009_boolBare(@rest args)
  P009_blog(sprintf(nil "BOOL-BARE argc=%d args=%L" length(args) args))
  t
)
procedure(P009_boolParen(@rest args)
  P009_blog(sprintf(nil "BOOL-PAREN argc=%d args=%L" length(args) args))
  t
)
procedure(P009_buttonSym(@rest args)
  P009_blog(sprintf(nil "BTN-SYM argc=%d args=%L" length(args) args))
  t
)
P009_buttonObj = lambda((@rest args)
  P009_blog(sprintf(nil "BTN-OBJ argc=%d args=%L" length(args) args))
  t
)
procedure(P009_buttonBare(@rest args)
  P009_blog(sprintf(nil "BTN-BARE argc=%d args=%L" length(args) args))
  t
)
procedure(P009_buttonParen(@rest args)
  P009_blog(sprintf(nil "BTN-PAREN argc=%d args=%L" length(args) args))
  t
)
procedure(P009_guiButtons()
  let((bSym bObj bBare bParen btnSym btnObj btnBare btnParen form)
    bSym = hiCreateBooleanButton(?name 'p009_bSym ?buttonText "BoolSym" ?buttonLocation 'left
             ?value nil ?callback 'P009_boolSym)
    bObj = hiCreateBooleanButton(?name 'p009_bObj ?buttonText "BoolObj" ?buttonLocation 'left
             ?value nil ?callback P009_boolObj)
    bBare = hiCreateBooleanButton(?name 'p009_bBare ?buttonText "BoolBare" ?buttonLocation 'left
             ?value nil ?callback "P009_boolBare")
    bParen = hiCreateBooleanButton(?name 'p009_bParen ?buttonText "BoolParen" ?buttonLocation 'left
             ?value nil ?callback "P009_boolParen()")
    btnSym = hiCreateButton(?name 'p009_btnSym ?buttonText "BtnSym" ?callback 'P009_buttonSym)
    btnObj = hiCreateButton(?name 'p009_btnObj ?buttonText "BtnObj" ?callback P009_buttonObj)
    btnBare = hiCreateButton(?name 'p009_btnBare ?buttonText "BtnBare" ?callback "P009_buttonBare")
    btnParen = hiCreateButton(?name 'p009_btnParen ?buttonText "BtnParen" ?callback "P009_buttonParen()")
    form = hiCreateAppForm(?name 'p009_buttonsForm ?formTitle "P009 Buttons"
             ?dontBlock t ?dialogStyle 'modeless ?buttonLayout 'Empty
             ?initialSize list(900 180)
             ?fields list(
               list(bSym 20:20 180:30)
               list(bObj 210:20 180:30)
               list(bBare 400:20 180:30)
               list(bParen 590:20 180:30)
               list(btnSym 20:80 180:30)
               list(btnObj 210:80 180:30)
               list(btnBare 400:80 180:30)
               list(btnParen 590:80 180:30)))
    P009_buttonsForm = form
    hiInstantiateForm(form)
    hiSetFormPosition(list(70 50))
    hiDisplayForm(form)
    P009_blog("FORM-DISPLAYED")
  )
)
P009_guiButtons()
