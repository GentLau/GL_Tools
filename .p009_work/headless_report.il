;; P-009 headless: ReportField callback/form-of-callback/property probe
procedure(P009_symCB(@rest args)
  printf("P009-H3 SYM tag=%L argc=%d args=%L\n" P009_tag length(args) args)
  t
)
procedure(P009_bareCB(@rest args)
  printf("P009-H3 STRBARE tag=%L argc=%d args=%L\n" P009_tag length(args) args)
  t
)
procedure(P009_parenCB(@rest args)
  printf("P009-H3 STRPAREN tag=%L argc=%d args=%L\n" P009_tag length(args) args)
  t
)
P009_objCB = lambda((@rest args)
  printf("P009-H3 OBJ tag=%L argc=%d args=%L\n" P009_tag length(args) args)
  t
)
procedure(P009_h3()
  let((r1 r2 r3 r4 form r)
    P009_tag = nil
    r1 = hiCreateReportField(?name 'p009_r1 ?title "Sym" ?selectMode 'single
           ?headers list(list("Name" 120 'left)) ?choices list(list("row0") list("row1"))
           ?value '(0) ?callback 'P009_symCB)
    r2 = hiCreateReportField(?name 'p009_r2 ?title "Obj" ?selectMode 'single
           ?headers list(list("Name" 120 'left)) ?choices list(list("row0") list("row1"))
           ?value '(0) ?callback P009_objCB)
    r3 = hiCreateReportField(?name 'p009_r3 ?title "Bare" ?selectMode 'single
           ?headers list(list("Name" 120 'left)) ?choices list(list("row0") list("row1"))
           ?value '(0) ?callback "P009_bareCB")
    r4 = hiCreateReportField(?name 'p009_r4 ?title "Paren" ?selectMode 'single
           ?headers list(list("Name" 120 'left)) ?choices list(list("row0") list("row1"))
           ?value '(0) ?callback "P009_parenCB()")
    form = hiCreateAppForm(?name 'p009_form_rep2 ?formTitle "P009 H3"
             ?initialSize list(520 600)
             ?fields list(
               list(r1 0:0 480:120 120)
               list(r2 0:130 480:120 120)
               list(r3 0:260 480:120 120)
               list(r4 0:390 480:120 120))
             ?buttonLayout 'Empty ?dialogStyle 'modeless ?dontBlock t)
    p009_form_rep2 = form
    printf("P009-H3 form-isForm=%L\n" hiIsForm(form))
    printf("P009-H3 instantiate=%L\n" hiInstantiateForm(form))
    printf("P009-H3 init vals=%L %L %L %L\n"
      p009_form_rep2->p009_r1->value p009_form_rep2->p009_r2->value
      p009_form_rep2->p009_r3->value p009_form_rep2->p009_r4->value)
    P009_tag = 'repSym
    r = errset(p009_form_rep2->p009_r1->value = '(1))
    printf("P009-H3 SET repSym value=%L selected=%L result=%L\n" p009_form_rep2->p009_r1->value hiReportGetSelectedItems(p009_form_rep2->p009_r1) r)
    P009_tag = 'repObj
    r = errset(p009_form_rep2->p009_r2->value = '(1))
    printf("P009-H3 SET repObj value=%L selected=%L result=%L\n" p009_form_rep2->p009_r2->value hiReportGetSelectedItems(p009_form_rep2->p009_r2) r)
    P009_tag = 'repBare
    r = errset(p009_form_rep2->p009_r3->value = '(1))
    printf("P009-H3 SET repBare value=%L selected=%L result=%L\n" p009_form_rep2->p009_r3->value hiReportGetSelectedItems(p009_form_rep2->p009_r3) r)
    P009_tag = 'repParen
    r = errset(p009_form_rep2->p009_r4->value = '(1))
    printf("P009-H3 SET repParen value=%L selected=%L result=%L\n" p009_form_rep2->p009_r4->value hiReportGetSelectedItems(p009_form_rep2->p009_r4) r)
    printf("P009-H3 END\n")
  )
)
P009_h3()
