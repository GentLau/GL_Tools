;; P-009 GUI: text field callback timing, symbol/object/string variants
P009_textPort = outfile("/tmp/p009_probe/gui_text_events.log" "w")
procedure(P009_tlog(msg)
  fprintf(P009_textPort "%s\n" msg)
  drain(P009_textPort)
)
procedure(P009_modBoth(@rest args)
  P009_tlog(sprintf(nil "S1-MOD argc=%d args=%L" length(args) args))
  t
)
procedure(P009_cbBoth(@rest args)
  P009_tlog(sprintf(nil "S1-CB argc=%d args=%L" length(args) args))
  t
)
procedure(P009_modSym(@rest args)
  P009_tlog(sprintf(nil "S2-MOD argc=%d args=%L" length(args) args))
  t
)
procedure(P009_cbSym(@rest args)
  P009_tlog(sprintf(nil "S3-CB argc=%d args=%L" length(args) args))
  t
)
P009_objModCB = lambda((@rest args)
  P009_tlog(sprintf(nil "S4-OBJ-MOD argc=%d args=%L" length(args) args))
  t
)
procedure(P009_strModBare(@rest args)
  P009_tlog(sprintf(nil "S5-STR-MOD argc=%d args=%L" length(args) args))
  t
)
P009_objCbCB = lambda((@rest args)
  P009_tlog(sprintf(nil "S6-OBJ-CB argc=%d args=%L" length(args) args))
  t
)
procedure(P009_focusCB(@rest args)
  P009_tlog(sprintf(nil "FOCUS-IN argc=%d args=%L" length(args) args))
  t
)
procedure(P009_intCb(@rest args)
  P009_tlog(sprintf(nil "I1-CB argc=%d args=%L" length(args) args))
  t
)
procedure(P009_intMod(@rest args)
  P009_tlog(sprintf(nil "I2-MOD argc=%d args=%L" length(args) args))
  t
)
procedure(P009_fltCb(@rest args)
  P009_tlog(sprintf(nil "F1-CB argc=%d args=%L" length(args) args))
  t
)
procedure(P009_fltMod(@rest args)
  P009_tlog(sprintf(nil "F2-MOD argc=%d args=%L" length(args) args))
  t
)
procedure(P009_fsCb(@rest args)
  P009_tlog(sprintf(nil "FS1-CB argc=%d args=%L" length(args) args))
  t
)
procedure(P009_fsMod(@rest args)
  P009_tlog(sprintf(nil "FS2-MOD argc=%d args=%L" length(args) args))
  t
)
procedure(P009_guiText()
  let((s1 s2 s3 plain s4 s5 s6 focus i1 i2 f1 f2 fs1 fs2 form)
    s1 = hiCreateStringField(?name 'p009_s1 ?prompt "S1 both:" ?value "" ?editable t ?enabled t
           ?modifyCallback 'P009_modBoth ?callback 'P009_cbBoth)
    s2 = hiCreateStringField(?name 'p009_s2 ?prompt "S2 mod:" ?value "" ?editable t ?enabled t
           ?modifyCallback 'P009_modSym)
    s3 = hiCreateStringField(?name 'p009_s3 ?prompt "S3 cb:" ?value "" ?editable t ?enabled t
           ?callback 'P009_cbSym)
    plain = hiCreateStringField(?name 'p009_plain ?prompt "Plain:" ?value "" ?editable t ?enabled t)
    s4 = hiCreateStringField(?name 'p009_s4 ?prompt "S4 obj mod:" ?value "" ?editable t ?enabled t
           ?modifyCallback P009_objModCB)
    s5 = hiCreateStringField(?name 'p009_s5 ?prompt "S5 str mod:" ?value "" ?editable t ?enabled t
           ?modifyCallback "P009_strModBare")
    s6 = hiCreateStringField(?name 'p009_s6 ?prompt "S6 obj cb:" ?value "" ?editable t ?enabled t
           ?callback P009_objCbCB)
    focus = hiCreateStringField(?name 'p009_focus ?prompt "Focus:" ?value "" ?editable t ?enabled t
           ?focusInCallback 'P009_focusCB)
    i1 = hiCreateIntField(?name 'p009_i1 ?prompt "I1 int cb:" ?value 0 ?editable t ?enabled t
           ?callback 'P009_intCb)
    i2 = hiCreateIntField(?name 'p009_i2 ?prompt "I2 int mod:" ?value 0 ?editable t ?enabled t
           ?modifyCallback 'P009_intMod)
    f1 = hiCreateFloatField(?name 'p009_f1 ?prompt "F1 flt cb:" ?value 0.0 ?editable t ?enabled t
           ?callback 'P009_fltCb)
    f2 = hiCreateFloatField(?name 'p009_f2 ?prompt "F2 flt mod:" ?value 0.0 ?editable t ?enabled t
           ?modifyCallback 'P009_fltMod)
    fs1 = hiCreateFileSelectorField(?name 'p009_fs1 ?prompt "FS1 file cb:" ?value "" ?editable t ?enabled t
           ?callback 'P009_fsCb)
    fs2 = hiCreateFileSelectorField(?name 'p009_fs2 ?prompt "FS2 file mod:" ?value "" ?editable t ?enabled t
           ?modifyCallback 'P009_fsMod)
    form = hiCreateAppForm(?name 'p009_textForm ?formTitle "P009 Text CB"
             ?dontBlock t ?dialogStyle 'modeless ?buttonLayout 'Empty
             ?initialSize list(860 700)
             ?fields list(
               list(s1 20:20 600:30 150)
               list(s2 20:60 600:30 150)
               list(s3 20:100 600:30 150)
               list(plain 20:140 600:30 150)
               list(s4 20:180 600:30 150)
               list(s5 20:220 600:30 150)
               list(s6 20:260 600:30 150)
               list(focus 20:300 600:30 150)
               list(i1 20:340 600:30 150)
               list(i2 20:380 600:30 150)
               list(f1 20:420 600:30 150)
               list(f2 20:460 600:30 150)
               list(fs1 20:500 600:30 150)
               list(fs2 20:540 600:30 150)))
    P009_textForm = form
    hiInstantiateForm(form)
    hiSetFormPosition(list(70 50))
    hiDisplayForm(form)
    P009_tlog("FORM-DISPLAYED")
  )
)
P009_guiText()
