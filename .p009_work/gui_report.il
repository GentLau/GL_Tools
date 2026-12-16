;; P-009 GUI: ReportField selection/double-click callback probes
P009_repPort = outfile("/tmp/p009_probe/gui_report_events.log" "w")
procedure(P009_rlog(msg)
  fprintf(P009_repPort "%s\n" msg)
  drain(P009_repPort)
)
procedure(P009_repSymSel(@rest args)
  P009_rlog(sprintf(nil "SYM-SEL argc=%d args=%L" length(args) args))
  t
)
procedure(P009_repSymDbl(@rest args)
  P009_rlog(sprintf(nil "SYM-DBL argc=%d args=%L" length(args) args))
  t
)
procedure(P009_repObjSel(@rest args)
  P009_rlog(sprintf(nil "OBJ-SEL argc=%d args=%L" length(args) args))
  t
)
P009_repObjDbl = lambda((@rest args)
  P009_rlog(sprintf(nil "OBJ-DBL argc=%d args=%L" length(args) args))
  t
)
procedure(P009_repMultiSel(@rest args)
  P009_rlog(sprintf(nil "MULTI-SEL argc=%d args=%L" length(args) args))
  t
)
procedure(P009_repStrSel(@rest args)
  P009_rlog(sprintf(nil "STR-SEL argc=%d args=%L" length(args) args))
  t
)
procedure(P009_repStrDbl(@rest args)
  P009_rlog(sprintf(nil "STR-DBL argc=%d args=%L" length(args) args))
  t
)
procedure(P009_guiReport()
  let((rSym rObj rMulti rStr form headers choices)
    headers = list(list("Name" 180 'left) list("Value" 120 'left))
    choices = list(list("alpha" "A") list("beta" "B") list("gamma" "C"))
    rSym = hiCreateReportField(?name 'p009_rSym ?title "SymSingle" ?selectMode 'single
             ?headers headers ?choices choices ?callback 'P009_repSymSel ?doubleClickCB 'P009_repSymDbl)
    rObj = hiCreateReportField(?name 'p009_rObj ?title "ObjSingle" ?selectMode 'single
             ?headers headers ?choices choices ?callback 'P009_repObjSel ?doubleClickCB P009_repObjDbl)
    rMulti = hiCreateReportField(?name 'p009_rMulti ?title "Multi" ?selectMode 'multiple
             ?headers headers ?choices choices ?callback 'P009_repMultiSel ?enableDeselectCB t)
    rStr = hiCreateReportField(?name 'p009_rStr ?title "StrSingle" ?selectMode 'single
             ?headers headers ?choices choices
             ?callback "P009_repStrSel()" ?doubleClickCB "P009_repStrDbl()")
    form = hiCreateAppForm(?name 'p009_reportForm ?formTitle "P009 Report"
             ?dontBlock t ?dialogStyle 'modeless ?buttonLayout 'Empty
             ?initialSize list(760 700)
             ?fields list(
               list(rSym 20:20 680:160 100)
               list(rObj 20:190 680:160 100)
               list(rMulti 20:360 680:160 100)
               list(rStr 20:530 680:160 100)))
    P009_reportForm = form
    hiInstantiateForm(form)
    hiSetFormPosition(list(70 50))
    hiDisplayForm(form)
    P009_rlog("FORM-DISPLAYED")
  )
)
P009_guiReport()
