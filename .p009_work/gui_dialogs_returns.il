;; P-009 GUI: hiDisplayAppDBox return values for standard / UserDefined layouts
P009_dialogPort = outfile("/tmp/p009_probe/gui_dialogs_returns_events.log" "w")
procedure(P009_dlog(msg)
  fprintf(P009_dialogPort "%s\n" msg)
  drain(P009_dialogPort)
)
procedure(P009_guiDialogs()
  let((r)
    P009_dlog("DIALOG-START")

    r = hiDisplayAppDBox(?name 'p009_d1 ?dboxBanner "P009 D1 Info"
          ?dboxText "Information dialog with Close button"
          ?dialogType hicInformationDialog ?buttonLayout 'Close)
    P009_dlog(sprintf(nil "D1-Close result=%L" r))

    r = hiDisplayAppDBox(?name 'p009_d2 ?dboxBanner "P009 D2 Confirm"
          ?dboxText "Question dialog with YesNo buttons"
          ?dialogType hicQuestionDialog ?buttonLayout 'YesNo)
    P009_dlog(sprintf(nil "D2-YesNo-No result=%L" r))

    r = hiDisplayAppDBox(?name 'p009_d3 ?dboxBanner "P009 D3 Warn"
          ?dboxText "Warning dialog with YesNoCancel buttons"
          ?dialogType hicWarningDialog ?buttonLayout 'YesNoCancel)
    P009_dlog(sprintf(nil "D3-YesNoCancel result=%L" r))

    r = hiDisplayAppDBox(?name 'p009_d4 ?dboxBanner "P009 D4 Retry"
          ?dboxText "UserDefined Retry/Cancel"
          ?dialogType hicQuestionDialog ?buttonLayout 'UserDefined
          ?buttons list("Retry" "Cancel"))
    P009_dlog(sprintf(nil "D4-UserDefined-Retry result=%L" r))

    P009_dlog("DIALOG-END")
  )
)
P009_guiDialogs()
