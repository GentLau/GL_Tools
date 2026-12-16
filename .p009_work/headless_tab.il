;; P-009 headless: TabField pages and callback probe
procedure(P009_symCB(@rest args)
  printf("P009-H4 SYM tag=%L argc=%d args=%L\n" P009_tag length(args) args)
  t
)
procedure(P009_bareCB(@rest args)
  printf("P009-H4 STRBARE tag=%L argc=%d args=%L\n" P009_tag length(args) args)
  t
)
procedure(P009_parenCB(@rest args)
  printf("P009-H4 STRPAREN tag=%L argc=%d args=%L\n" P009_tag length(args) args)
  t
)
P009_objCB = lambda((@rest args)
  printf("P009-H4 OBJ tag=%L argc=%d args=%L\n" P009_tag length(args) args)
  t
)
procedure(P009_makeTab(name base cb fA fB)
  let((fa fb)
    fa = hiCreateStringField(?name fA ?prompt "pageA" ?value "a" ?editable t ?enabled t)
    fb = hiCreateStringField(?name fB ?prompt "pageB" ?value "b" ?editable t ?enabled t)
    hiCreateTabField(?name name ?tabs list("A" "B") ?pageBase base
      ?fields list(list(list(fa 0:0 200:30 80)) list(list(fb 0:0 200:30 80)))
      ?callback cb)
  )
)
procedure(P009_h4()
  let((tabSym tabObj tabBare tabParen form r)
    P009_tag = nil
    tabSym = P009_makeTab('p009_tabSym 'p009sym 'P009_symCB 'p009_tSymA 'p009_tSymB)
    tabObj = P009_makeTab('p009_tabObj 'p009obj P009_objCB 'p009_tObjA 'p009_tObjB)
    tabBare = P009_makeTab('p009_tabBare 'p009bare "P009_bareCB" 'p009_tBareA 'p009_tBareB)
    tabParen = P009_makeTab('p009_tabParen 'p009paren "P009_parenCB()" 'p009_tParenA 'p009_tParenB)
    form = hiCreateAppForm(?name 'p009_form_tab4 ?formTitle "P009 H4 Tab"
             ?initialSize list(640 720)
             ?fields list(
               list(tabSym 0:0 600:150 100)
               list(tabObj 0:170 600:150 100)
               list(tabBare 0:340 600:150 100)
               list(tabParen 0:510 600:150 100))
             ?buttonLayout 'Empty ?dialogStyle 'modeless ?dontBlock t)
    p009_form_tab4 = form
    printf("P009-H4 instantiate=%L form=%L\n" hiInstantiateForm(form) form)
    printf("P009-H4 pages-by-index sym1=%L obj1=%L bare1=%L paren1=%L\n"
      p009_form_tab4->p009_tabSym->p009sym1 p009_form_tab4->p009_tabObj->p009obj1
      p009_form_tab4->p009_tabBare->p009bare1 p009_form_tab4->p009_tabParen->p009paren1)
    printf("P009-H4 pages-by-label symA=%L objA=%L bareA=%L parenA=%L\n"
      p009_form_tab4->p009_tabSym->p009sym_A p009_form_tab4->p009_tabObj->p009obj_A
      p009_form_tab4->p009_tabBare->p009bare_A p009_form_tab4->p009_tabParen->p009paren_A)
    printf("P009-H4 page-field tests=%L %L %L %L\n"
      get(p009_form_tab4->p009_tabSym->p009sym_A 'p009_tSymA)
      get(p009_form_tab4->p009_tabObj->p009obj_A 'p009_tObjA)
      get(p009_form_tab4->p009_tabBare->p009bare_A 'p009_tBareA)
      get(p009_form_tab4->p009_tabParen->p009paren_A 'p009_tParenA))
    printf("P009-H4 init tabs=%L %L %L %L\n"
      p009_form_tab4->p009_tabSym->value p009_form_tab4->p009_tabObj->value
      p009_form_tab4->p009_tabBare->value p009_form_tab4->p009_tabParen->value)
    P009_tag = 'tabSym
    r = errset(p009_form_tab4->p009_tabSym->value = 2)
    printf("P009-H4 SET tabSym value=%L result=%L\n" p009_form_tab4->p009_tabSym->value r)
    P009_tag = 'tabObj
    r = errset(p009_form_tab4->p009_tabObj->value = 2)
    printf("P009-H4 SET tabObj value=%L result=%L\n" p009_form_tab4->p009_tabObj->value r)
    P009_tag = 'tabBare
    r = errset(p009_form_tab4->p009_tabBare->value = 2)
    printf("P009-H4 SET tabBare value=%L result=%L\n" p009_form_tab4->p009_tabBare->value r)
    P009_tag = 'tabParen
    r = errset(p009_form_tab4->p009_tabParen->value = 2)
    printf("P009-H4 SET tabParen value=%L result=%L\n" p009_form_tab4->p009_tabParen->value r)
    printf("P009-H4 END\n")
  )
)
P009_h4()
