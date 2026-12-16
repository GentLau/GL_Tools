;; P-009 GUI: modeless hiDisplayAppDBox from a button callback, and form interaction while open
P009_mdPort = outfile("/tmp/p009_probe/gui_dialog_modeless_events.log" "w")
procedure(P009_mdlog(msg)
  fprintf(P009_mdPort "%s\n" msg)
  drain(P009_mdPort)
)
procedure(P009_mdOpenCB(@rest args)
  let((r)
    P009_mdlog(sprintf(nil "MD-OPEN-ENTER argc=%d" length(args)))
    r = hiDisplayAppDBox(?name 'p009_mdDlg ?dboxBanner "P009 ModelessDlg"
          ?dboxText "Modeless dialog from button callback"
          ?dialogType hicInformationDialog ?dialogStyle 'modeless ?buttonLayout 'OKCancel
          ?callback "P009_mdDialogCB()")
    P009_mdlog(sprintf(nil "MD-OPEN-RETURN r=%L" r))
  )
  t
)
procedure(P009_mdDialogCB(@rest args)
  P009_mdlog(sprintf(nil "MD-DIALOG-CALLBACK argc=%d args=%L" length(args) args))
  t
)
procedure(P009_mdPingCB(@rest args)
  P009_mdlog(sprintf(nil "PING argc=%d" length(args)))
  t
)
procedure(P009_guiModelessDialog()
  let((openBtn pingBtn form)
    openBtn = hiCreateButton(?name 'p009_mdOpenBtn ?buttonText "OpenModeless" ?callback 'P009_mdOpenCB)
    pingBtn = hiCreateButton(?name 'p009_mdPingBtn ?buttonText "Ping" ?callback 'P009_mdPingCB)
    form = hiCreateAppForm(?name 'p009_mdForm ?formTitle "P009 Modeless"
             ?dontBlock t ?dialogStyle 'modeless ?buttonLayout 'OKCancel
             ?initialSize list(620 180)
             ?fields list(
               list(openBtn 20:20 180:30)
               list(pingBtn 220:20 100:30)))
    P009_mdForm = form
    hiInstantiateForm(form)
    hiSetFormPosition(list(80 80))
    hiDisplayForm(form)
    P009_mdlog("FORM-DISPLAYED")
  )
)
P009_guiModelessDialog()
