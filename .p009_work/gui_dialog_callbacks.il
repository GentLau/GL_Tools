;; P-009 GUI: modal dialogs invoked from modifyCallback / button callback / done callback
P009_dcbPort = outfile("/tmp/p009_probe/gui_dialog_callbacks_events.log" "w")
procedure(P009_dcblog(msg)
  fprintf(P009_dcbPort "%s\n" msg)
  drain(P009_dcbPort)
)
P009_modDialogShown = nil
procedure(P009_modDlgCB(@rest args)
  let((field scope form)
    field = car(args)
    scope = cadr(args)
    form = if(hiIsForm(scope) then scope else hiGetCurrentForm())
    P009_dcblog(sprintf(nil "MOD-ENTER argc=%d field=%L scope=%L currentField=%L"
      length(args) field scope hiGetCurrentField(form)))
    if(P009_modDialogShown then
      P009_dcblog("MOD-AGAIN")
      t
    else
      P009_modDialogShown = t
      let((r)
        r = hiDisplayAppDBox(?name 'p009_modDbox ?dboxBanner "P009 ModDlg"
              ?dboxText "Modal from modifyCallback" ?dialogType hicWarningDialog ?buttonLayout 'YesNo)
        P009_dcblog(sprintf(nil "MOD-DIALOG-RETURN r=%L currentField=%L displayed=%L"
          r hiGetCurrentField(form) hiIsFormDisplayed(form)))
      )
      nil
    )
  )
)
procedure(P009_buttonDlgCB(@rest args)
  let((field scope form r)
    field = car(args)
    scope = cadr(args)
    form = if(hiIsForm(scope) then scope else hiGetCurrentForm())
    P009_dcblog(sprintf(nil "BUTTON-ENTER argc=%d field=%L scope=%L currentField=%L"
      length(args) field scope hiGetCurrentField(form)))
    r = hiDisplayAppDBox(?name 'p009_btnDbox ?dboxBanner "P009 BtnDlg"
          ?dboxText "Modal from button callback" ?dialogType hicQuestionDialog ?buttonLayout 'YesNo)
    P009_dcblog(sprintf(nil "BUTTON-DIALOG-RETURN r=%L currentField=%L displayed=%L"
      r hiGetCurrentField(form) hiIsFormDisplayed(form)))
  )
  t
)
procedure(P009_doneDlgCB(@rest args)
  let((form r)
    form = car(args)
    P009_dcblog(sprintf(nil "DONE-ENTER argc=%d form=%L isDisplayed=%L currentField=%L"
      length(args) form hiIsFormDisplayed(form) hiGetCurrentField(form)))
    r = hiDisplayAppDBox(?name 'p009_doneDbox ?dboxBanner "P009 DoneDlg"
          ?dboxText "Modal from done callback" ?dialogType hicInformationDialog ?buttonLayout 'Close)
    P009_dcblog(sprintf(nil "DONE-DIALOG-RETURN r=%L isDisplayed=%L" r hiIsFormDisplayed(form)))
  )
  t
)
procedure(P009_cancelDlgCB(@rest args)
  P009_dcblog("CANCEL-CALLBACK")
  t
)
procedure(P009_guiDialogCallbacks()
  let((val btn form)
    val = hiCreateStringField(?name 'p009_dlgField ?prompt "Typed:" ?value "" ?editable t ?enabled t
            ?modifyCallback 'P009_modDlgCB)
    btn = hiCreateButton(?name 'p009_dlgBtn ?buttonText "ButtonDlg" ?callback 'P009_buttonDlgCB)
    form = hiCreateAppForm(?name 'p009_dialogForm ?formTitle "P009 CbDlg"
             ?dontBlock t ?dialogStyle 'modeless
             ?buttonLayout 'OKCancel
             ?callback list('P009_doneDlgCB 'P009_cancelDlgCB)
             ?initialSize list(620 200)
             ?fields list(
               list(val 20:20 520:30 100)
               list(btn 20:70 160:30)))
    P009_dialogForm = form
    hiInstantiateForm(form)
    hiSetFormPosition(list(80 80))
    hiDisplayForm(form)
    P009_dcblog("FORM-DISPLAYED")
  )
)
P009_guiDialogCallbacks()
