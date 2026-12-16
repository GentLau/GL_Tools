;; P-009 headless: StringField modify/callback form-of-callback comparison
procedure(P009_symCB(@rest args)
  printf("P009-H1 SYM tag=%L argc=%d args=%L\n" P009_tag length(args) args)
  t
)
procedure(P009_bareCB(@rest args)
  printf("P009-H1 STRBARE tag=%L argc=%d args=%L\n" P009_tag length(args) args)
  t
)
procedure(P009_parenCB(@rest args)
  printf("P009-H1 STRPAREN tag=%L argc=%d args=%L\n" P009_tag length(args) args)
  t
)
P009_objCB = lambda((@rest args)
  printf("P009-H1 OBJ tag=%L argc=%d args=%L\n" P009_tag length(args) args)
  t
)
procedure(P009_h1()
  let((f1 f2 f3 f4 b1 b2 b3 b4 form r)
    P009_tag = nil
    f1 = hiCreateStringField(?name 'p009_f1 ?prompt "modSym" ?value "m0" ?editable t ?enabled t
             ?modifyCallback 'P009_symCB)
    f2 = hiCreateStringField(?name 'p009_f2 ?prompt "modObj" ?value "o0" ?editable t ?enabled t
             ?modifyCallback P009_objCB)
    f3 = hiCreateStringField(?name 'p009_f3 ?prompt "modBare" ?value "b0" ?editable t ?enabled t
             ?modifyCallback "P009_bareCB")
    f4 = hiCreateStringField(?name 'p009_f4 ?prompt "modParen" ?value "p0" ?editable t ?enabled t
             ?modifyCallback "P009_parenCB()")
    b1 = hiCreateStringField(?name 'p009_b1 ?prompt "cbSym" ?value "c0" ?editable t ?enabled t
             ?callback 'P009_symCB)
    b2 = hiCreateStringField(?name 'p009_b2 ?prompt "cbObj" ?value "c0" ?editable t ?enabled t
             ?callback P009_objCB)
    b3 = hiCreateStringField(?name 'p009_b3 ?prompt "cbBare" ?value "c0" ?editable t ?enabled t
             ?callback "P009_bareCB")
    b4 = hiCreateStringField(?name 'p009_b4 ?prompt "cbParen" ?value "c0" ?editable t ?enabled t
             ?callback "P009_parenCB()")
    form = hiCreateAppForm(?name 'p009_form1 ?formTitle "P009 H1" ?fields list(f1 f2 f3 f4 b1 b2 b3 b4)
             ?buttonLayout 'Empty ?dialogStyle 'modeless ?dontBlock t)
    p009_form1 = form
    printf("P009-H1 form-isForm=%L isDisplayed=%L\n" hiIsForm(form) hiIsFormDisplayed(form))
    printf("P009-H1 instantiate=%L\n" hiInstantiateForm(form))
    printf("P009-H1 form-isForm=%L isDisplayed=%L\n" hiIsForm(form) hiIsFormDisplayed(form))

    P009_tag = 'modSym
    r = errset(p009_form1->p009_f1->value = "m1")
    printf("P009-H1 SET modSym value=%L result=%L\n" p009_form1->p009_f1->value r)

    P009_tag = 'modObj
    r = errset(p009_form1->p009_f2->value = "o1")
    printf("P009-H1 SET modObj value=%L result=%L\n" p009_form1->p009_f2->value r)

    P009_tag = 'modBare
    r = errset(p009_form1->p009_f3->value = "b1")
    printf("P009-H1 SET modBare value=%L result=%L\n" p009_form1->p009_f3->value r)

    P009_tag = 'modParen
    r = errset(p009_form1->p009_f4->value = "p1")
    printf("P009-H1 SET modParen value=%L result=%L\n" p009_form1->p009_f4->value r)

    P009_tag = 'cbSym
    r = errset(p009_form1->p009_b1->value = "c1")
    printf("P009-H1 SET cbSym value=%L result=%L\n" p009_form1->p009_b1->value r)

    P009_tag = 'cbObj
    r = errset(p009_form1->p009_b2->value = "c2")
    printf("P009-H1 SET cbObj value=%L result=%L\n" p009_form1->p009_b2->value r)

    P009_tag = 'cbBare
    r = errset(p009_form1->p009_b3->value = "c3")
    printf("P009-H1 SET cbBare value=%L result=%L\n" p009_form1->p009_b3->value r)

    P009_tag = 'cbParen
    r = errset(p009_form1->p009_b4->value = "c4")
    printf("P009-H1 SET cbParen value=%L result=%L\n" p009_form1->p009_b4->value r)

    printf("P009-H1 END\n")
  )
)
P009_h1()
