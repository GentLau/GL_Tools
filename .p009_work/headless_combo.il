;; P-009 headless: DDPI combo callback probe
procedure(P009_symCB(@rest args)
  printf("P009-H5 SYM tag=%L argc=%d args=%L\n" P009_tag length(args) args)
  t
)
procedure(P009_bareCB(@rest args)
  printf("P009-H5 STRBARE tag=%L argc=%d args=%L\n" P009_tag length(args) args)
  t
)
P009_objCB = lambda((@rest args)
  printf("P009-H5 OBJ tag=%L argc=%d args=%L\n" P009_tag length(args) args)
  t
)
procedure(P009_h5()
  let((form r)
    P009_tag = nil
    form = hiCreateAppForm(?name 'p009_form_combo ?formTitle "P009 H5"
             ?initialSize list(620 560)
             ?fields list(
               list(ddHiCreateLibraryComboField(?name 'p009_libSym ?prompt "libSym" ?value "lib0" ?defValue "lib0" ?callback 'P009_symCB) 0:0 560:30 120)
               list(ddHiCreateLibraryComboField(?name 'p009_libObj ?prompt "libObj" ?value "lib0" ?defValue "lib0" ?callback P009_objCB) 0:60 560:30 120)
               list(ddHiCreateLibraryComboField(?name 'p009_libBare ?prompt "libBare" ?value "lib0" ?defValue "lib0" ?callback "P009_bareCB") 0:120 560:30 120)
               list(ddHiCreateCellComboField(?name 'p009_cellSym ?prompt "cellSym" ?value "cell0" ?defValue "cell0" ?callback 'P009_symCB) 0:180 560:30 120)
               list(ddHiCreateCellComboField(?name 'p009_cellObj ?prompt "cellObj" ?value "cell0" ?defValue "cell0" ?callback P009_objCB) 0:240 560:30 120)
               list(ddHiCreateViewComboField(?name 'p009_viewSym ?prompt "viewSym" ?value "schematic" ?defValue "schematic" ?viewTypes '("schematic") ?callback 'P009_symCB) 0:300 560:30 120)
               list(ddHiCreateViewComboField(?name 'p009_viewObj ?prompt "viewObj" ?value "schematic" ?defValue "schematic" ?viewTypes '("schematic") ?callback P009_objCB) 0:360 560:30 120))
             ?buttonLayout 'Empty ?dialogStyle 'modeless ?dontBlock t)
    p009_form_combo = form
    printf("P009-H5 instantiate=%L\n" hiInstantiateForm(form))
    printf("P009-H5 init vals=%L %L %L %L %L %L %L\n"
      p009_form_combo->p009_libSym->value p009_form_combo->p009_libObj->value p009_form_combo->p009_libBare->value
      p009_form_combo->p009_cellSym->value p009_form_combo->p009_cellObj->value
      p009_form_combo->p009_viewSym->value p009_form_combo->p009_viewObj->value)
    P009_tag = 'libSym
    r = errset(p009_form_combo->p009_libSym->value = "libNew")
    printf("P009-H5 SET libSym value=%L result=%L\n" p009_form_combo->p009_libSym->value r)
    P009_tag = 'libObj
    r = errset(p009_form_combo->p009_libObj->value = "libNew")
    printf("P009-H5 SET libObj value=%L result=%L\n" p009_form_combo->p009_libObj->value r)
    P009_tag = 'libBare
    r = errset(p009_form_combo->p009_libBare->value = "libNew")
    printf("P009-H5 SET libBare value=%L result=%L\n" p009_form_combo->p009_libBare->value r)
    P009_tag = 'cellSym
    r = errset(p009_form_combo->p009_cellSym->value = "cellNew")
    printf("P009-H5 SET cellSym value=%L result=%L\n" p009_form_combo->p009_cellSym->value r)
    P009_tag = 'cellObj
    r = errset(p009_form_combo->p009_cellObj->value = "cellNew")
    printf("P009-H5 SET cellObj value=%L result=%L\n" p009_form_combo->p009_cellObj->value r)
    P009_tag = 'viewSym
    r = errset(p009_form_combo->p009_viewSym->value = "layout")
    printf("P009-H5 SET viewSym value=%L result=%L\n" p009_form_combo->p009_viewSym->value r)
    P009_tag = 'viewObj
    r = errset(p009_form_combo->p009_viewObj->value = "layout")
    printf("P009-H5 SET viewObj value=%L result=%L\n" p009_form_combo->p009_viewObj->value r)
    printf("P009-H5 END\n")
  )
)
P009_h5()
