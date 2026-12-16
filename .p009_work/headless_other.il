;; P-009 headless: File/Int/Float/Boolean/Report programmatic callback probes
procedure(P009_symCB(@rest args)
  printf("P009-H2 SYM tag=%L argc=%d args=%L\n" P009_tag length(args) args)
  t
)
procedure(P009_bareCB(@rest args)
  printf("P009-H2 STRBARE tag=%L argc=%d args=%L\n" P009_tag length(args) args)
  t
)
procedure(P009_parenCB(@rest args)
  printf("P009-H2 STRPAREN tag=%L argc=%d args=%L\n" P009_tag length(args) args)
  t
)
P009_objCB = lambda((@rest args)
  printf("P009-H2 OBJ tag=%L argc=%d args=%L\n" P009_tag length(args) args)
  t
)
procedure(P009_h2()
  let((form r)
    P009_tag = nil

    ;; FileSelector fields
    form = hiCreateAppForm(?name 'p009_form_fs ?formTitle "H2 FS"
             ?fields list(
               hiCreateFileSelectorField(?name 'p009_fsCbSym ?prompt "fsCbSym" ?value "" ?editable t ?enabled t ?callback 'P009_symCB)
               hiCreateFileSelectorField(?name 'p009_fsCbObj ?prompt "fsCbObj" ?value "" ?editable t ?enabled t ?callback P009_objCB)
               hiCreateFileSelectorField(?name 'p009_fsCbBare ?prompt "fsCbBare" ?value "" ?editable t ?enabled t ?callback "P009_bareCB")
               hiCreateFileSelectorField(?name 'p009_fsCbParen ?prompt "fsCbParen" ?value "" ?editable t ?enabled t ?callback "P009_parenCB()")
               hiCreateFileSelectorField(?name 'p009_fsModSym ?prompt "fsModSym" ?value "" ?editable t ?enabled t ?modifyCallback 'P009_symCB)
               hiCreateFileSelectorField(?name 'p009_fsModObj ?prompt "fsModObj" ?value "" ?editable t ?enabled t ?modifyCallback P009_objCB)
               hiCreateFileSelectorField(?name 'p009_fsModBare ?prompt "fsModBare" ?value "" ?editable t ?enabled t ?modifyCallback "P009_bareCB")
               hiCreateFileSelectorField(?name 'p009_fsModParen ?prompt "fsModParen" ?value "" ?editable t ?enabled t ?modifyCallback "P009_parenCB()"))
             ?buttonLayout 'Empty ?dialogStyle 'modeless ?dontBlock t)
    p009_form_fs = form
    printf("P009-H2 FS instantiate=%L\n" hiInstantiateForm(form))
    P009_tag = 'fsCbSym
    r = errset(p009_form_fs->p009_fsCbSym->value = "/tmp/p009_fs1")
    printf("P009-H2 SET fsCbSym value=%L result=%L\n" p009_form_fs->p009_fsCbSym->value r)
    P009_tag = 'fsCbObj
    r = errset(p009_form_fs->p009_fsCbObj->value = "/tmp/p009_fs2")
    printf("P009-H2 SET fsCbObj value=%L result=%L\n" p009_form_fs->p009_fsCbObj->value r)
    P009_tag = 'fsCbBare
    r = errset(p009_form_fs->p009_fsCbBare->value = "/tmp/p009_fs3")
    printf("P009-H2 SET fsCbBare value=%L result=%L\n" p009_form_fs->p009_fsCbBare->value r)
    P009_tag = 'fsCbParen
    r = errset(p009_form_fs->p009_fsCbParen->value = "/tmp/p009_fs4")
    printf("P009-H2 SET fsCbParen value=%L result=%L\n" p009_form_fs->p009_fsCbParen->value r)
    P009_tag = 'fsModSym
    r = errset(p009_form_fs->p009_fsModSym->value = "/tmp/p009_fsm1")
    printf("P009-H2 SET fsModSym value=%L result=%L\n" p009_form_fs->p009_fsModSym->value r)
    P009_tag = 'fsModObj
    r = errset(p009_form_fs->p009_fsModObj->value = "/tmp/p009_fsm2")
    printf("P009-H2 SET fsModObj value=%L result=%L\n" p009_form_fs->p009_fsModObj->value r)
    P009_tag = 'fsModBare
    r = errset(p009_form_fs->p009_fsModBare->value = "/tmp/p009_fsm3")
    printf("P009-H2 SET fsModBare value=%L result=%L\n" p009_form_fs->p009_fsModBare->value r)
    P009_tag = 'fsModParen
    r = errset(p009_form_fs->p009_fsModParen->value = "/tmp/p009_fsm4")
    printf("P009-H2 SET fsModParen value=%L result=%L\n" p009_form_fs->p009_fsModParen->value r)

    ;; Int fields
    form = hiCreateAppForm(?name 'p009_form_int ?formTitle "H2 INT"
             ?fields list(
               hiCreateIntField(?name 'p009_intCbSym ?prompt "intCbSym" ?value 0 ?editable t ?enabled t ?callback 'P009_symCB)
               hiCreateIntField(?name 'p009_intCbObj ?prompt "intCbObj" ?value 0 ?editable t ?enabled t ?callback P009_objCB)
               hiCreateIntField(?name 'p009_intCbBare ?prompt "intCbBare" ?value 0 ?editable t ?enabled t ?callback "P009_bareCB")
               hiCreateIntField(?name 'p009_intCbParen ?prompt "intCbParen" ?value 0 ?editable t ?enabled t ?callback "P009_parenCB()")
               hiCreateIntField(?name 'p009_intModSym ?prompt "intModSym" ?value 0 ?editable t ?enabled t ?modifyCallback 'P009_symCB)
               hiCreateIntField(?name 'p009_intModObj ?prompt "intModObj" ?value 0 ?editable t ?enabled t ?modifyCallback P009_objCB))
             ?buttonLayout 'Empty ?dialogStyle 'modeless ?dontBlock t)
    p009_form_int = form
    printf("P009-H2 INT instantiate=%L\n" hiInstantiateForm(form))
    P009_tag = 'intCbSym
    r = errset(p009_form_int->p009_intCbSym->value = 5)
    printf("P009-H2 SET intCbSym value=%L result=%L\n" p009_form_int->p009_intCbSym->value r)
    P009_tag = 'intCbObj
    r = errset(p009_form_int->p009_intCbObj->value = 6)
    printf("P009-H2 SET intCbObj value=%L result=%L\n" p009_form_int->p009_intCbObj->value r)
    P009_tag = 'intCbBare
    r = errset(p009_form_int->p009_intCbBare->value = 7)
    printf("P009-H2 SET intCbBare value=%L result=%L\n" p009_form_int->p009_intCbBare->value r)
    P009_tag = 'intCbParen
    r = errset(p009_form_int->p009_intCbParen->value = 8)
    printf("P009-H2 SET intCbParen value=%L result=%L\n" p009_form_int->p009_intCbParen->value r)
    P009_tag = 'intModSym
    r = errset(p009_form_int->p009_intModSym->value = 9)
    printf("P009-H2 SET intModSym value=%L result=%L\n" p009_form_int->p009_intModSym->value r)
    P009_tag = 'intModObj
    r = errset(p009_form_int->p009_intModObj->value = 10)
    printf("P009-H2 SET intModObj value=%L result=%L\n" p009_form_int->p009_intModObj->value r)

    ;; Float fields
    form = hiCreateAppForm(?name 'p009_form_flt ?formTitle "H2 FLT"
             ?fields list(
               hiCreateFloatField(?name 'p009_fltCbSym ?prompt "fltCbSym" ?value 0.0 ?editable t ?enabled t ?callback 'P009_symCB)
               hiCreateFloatField(?name 'p009_fltCbObj ?prompt "fltCbObj" ?value 0.0 ?editable t ?enabled t ?callback P009_objCB)
               hiCreateFloatField(?name 'p009_fltCbBare ?prompt "fltCbBare" ?value 0.0 ?editable t ?enabled t ?callback "P009_bareCB")
               hiCreateFloatField(?name 'p009_fltCbParen ?prompt "fltCbParen" ?value 0.0 ?editable t ?enabled t ?callback "P009_parenCB()")
               hiCreateFloatField(?name 'p009_fltModSym ?prompt "fltModSym" ?value 0.0 ?editable t ?enabled t ?modifyCallback 'P009_symCB))
             ?buttonLayout 'Empty ?dialogStyle 'modeless ?dontBlock t)
    p009_form_flt = form
    printf("P009-H2 FLT instantiate=%L\n" hiInstantiateForm(form))
    P009_tag = 'fltCbSym
    r = errset(p009_form_flt->p009_fltCbSym->value = 1.5)
    printf("P009-H2 SET fltCbSym value=%L result=%L\n" p009_form_flt->p009_fltCbSym->value r)
    P009_tag = 'fltCbObj
    r = errset(p009_form_flt->p009_fltCbObj->value = 2.5)
    printf("P009-H2 SET fltCbObj value=%L result=%L\n" p009_form_flt->p009_fltCbObj->value r)
    P009_tag = 'fltCbBare
    r = errset(p009_form_flt->p009_fltCbBare->value = 3.5)
    printf("P009-H2 SET fltCbBare value=%L result=%L\n" p009_form_flt->p009_fltCbBare->value r)
    P009_tag = 'fltCbParen
    r = errset(p009_form_flt->p009_fltCbParen->value = 4.5)
    printf("P009-H2 SET fltCbParen value=%L result=%L\n" p009_form_flt->p009_fltCbParen->value r)
    P009_tag = 'fltModSym
    r = errset(p009_form_flt->p009_fltModSym->value = 5.5)
    printf("P009-H2 SET fltModSym value=%L result=%L\n" p009_form_flt->p009_fltModSym->value r)

    ;; Boolean fields
    form = hiCreateAppForm(?name 'p009_form_bool ?formTitle "H2 BOOL"
             ?fields list(
               hiCreateBooleanButton(?name 'p009_boolCbSym ?buttonText "boolCbSym" ?value nil ?buttonLocation 'left ?callback 'P009_symCB)
               hiCreateBooleanButton(?name 'p009_boolCbObj ?buttonText "boolCbObj" ?value nil ?buttonLocation 'left ?callback P009_objCB)
               hiCreateBooleanButton(?name 'p009_boolCbBare ?buttonText "boolCbBare" ?value nil ?buttonLocation 'left ?callback "P009_bareCB")
               hiCreateBooleanButton(?name 'p009_boolCbParen ?buttonText "boolCbParen" ?value nil ?buttonLocation 'left ?callback "P009_parenCB()"))
             ?buttonLayout 'Empty ?dialogStyle 'modeless ?dontBlock t)
    p009_form_bool = form
    printf("P009-H2 BOOL instantiate=%L\n" hiInstantiateForm(form))
    P009_tag = 'boolCbSym
    r = errset(p009_form_bool->p009_boolCbSym->value = t)
    printf("P009-H2 SET boolCbSym value=%L result=%L\n" p009_form_bool->p009_boolCbSym->value r)
    P009_tag = 'boolCbObj
    r = errset(p009_form_bool->p009_boolCbObj->value = t)
    printf("P009-H2 SET boolCbObj value=%L result=%L\n" p009_form_bool->p009_boolCbObj->value r)
    P009_tag = 'boolCbBare
    r = errset(p009_form_bool->p009_boolCbBare->value = t)
    printf("P009-H2 SET boolCbBare value=%L result=%L\n" p009_form_bool->p009_boolCbBare->value r)
    P009_tag = 'boolCbParen
    r = errset(p009_form_bool->p009_boolCbParen->value = t)
    printf("P009-H2 SET boolCbParen value=%L result=%L\n" p009_form_bool->p009_boolCbParen->value r)

    ;; Report fields
    form = hiCreateAppForm(?name 'p009_form_rep ?formTitle "H2 REP"
             ?fields list(
               hiCreateReportField(?name 'p009_repCbSym ?title "repCbSym" ?selectMode 'single
                 ?headers list(list("Name" 120 'left)) ?choices list(list("row0") list("row1"))
                 ?value '(0) ?callback 'P009_symCB)
               hiCreateReportField(?name 'p009_repCbObj ?title "repCbObj" ?selectMode 'single
                 ?headers list(list("Name" 120 'left)) ?choices list(list("row0") list("row1"))
                 ?value '(0) ?callback P009_objCB)
               hiCreateReportField(?name 'p009_repCbBare ?title "repCbBare" ?selectMode 'single
                 ?headers list(list("Name" 120 'left)) ?choices list(list("row0") list("row1"))
                 ?value '(0) ?callback "P009_bareCB")
               hiCreateReportField(?name 'p009_repCbParen ?title "repCbParen" ?selectMode 'single
                 ?headers list(list("Name" 120 'left)) ?choices list(list("row0") list("row1"))
                 ?value '(0) ?callback "P009_parenCB()"))
             ?buttonLayout 'Empty ?dialogStyle 'modeless ?dontBlock t)
    p009_form_rep = form
    printf("P009-H2 REP instantiate=%L\n" hiInstantiateForm(form))
    P009_tag = 'repCbSym
    r = errset(p009_form_rep->p009_repCbSym->value = '(1))
    printf("P009-H2 SET repCbSym value=%L selected=%L result=%L\n" p009_form_rep->p009_repCbSym->value hiReportGetSelectedItems(p009_form_rep->p009_repCbSym) r)
    P009_tag = 'repCbObj
    r = errset(p009_form_rep->p009_repCbObj->value = '(1))
    printf("P009-H2 SET repCbObj value=%L selected=%L result=%L\n" p009_form_rep->p009_repCbObj->value hiReportGetSelectedItems(p009_form_rep->p009_repCbObj) r)
    P009_tag = 'repCbBare
    r = errset(p009_form_rep->p009_repCbBare->value = '(1))
    printf("P009-H2 SET repCbBare value=%L selected=%L result=%L\n" p009_form_rep->p009_repCbBare->value hiReportGetSelectedItems(p009_form_rep->p009_repCbBare) r)
    P009_tag = 'repCbParen
    r = errset(p009_form_rep->p009_repCbParen->value = '(1))
    printf("P009-H2 SET repCbParen value=%L selected=%L result=%L\n" p009_form_rep->p009_repCbParen->value hiReportGetSelectedItems(p009_form_rep->p009_repCbParen) r)
    printf("P009-H2 END\n")
  )
)
P009_h2()
