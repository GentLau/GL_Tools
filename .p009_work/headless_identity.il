;; P-009 headless: creation handle vs instantiated form field handle
procedure(P009_idLog(msg)
  printf("P009-H7 %s\n" msg)
)
procedure(P009_idCB(@rest args)
  P009_idLog(sprintf(nil "ID-CB argc=%d args=%L" length(args) args))
  t
)
procedure(P009_idProbe()
  let((fld tab form tfa)
    fld = hiCreateStringField(?name 'p009_idField ?prompt "ID:" ?value "orig" ?editable t ?enabled t
            ?modifyCallback 'P009_idCB)
    tfa = hiCreateStringField(?name 'p009_idPageField ?prompt "P:" ?value "p" ?editable t ?enabled t)
    tab = hiCreateTabField(?name 'p009_idTab ?tabs list("A" "B") ?pageBase 'p009id
            ?fields list(list(list(tfa 0:0 200:30 80)) list(list(hiCreateStringField(?name 'p009_idPageB ?prompt "PB:" ?value "pb" ?editable t ?enabled t) 0:0 200:30 80)))
            ?callback 'P009_idCB)
    form = hiCreateAppForm(?name 'p009_idForm ?formTitle "P009 Identity"
             ?fields list(list(fld 20:20 320:30 80) list(tab 20:70 320:100 80))
             ?buttonLayout 'Empty ?dialogStyle 'modeless ?dontBlock t)
    p009_idForm = form
    hiInstantiateForm(form)
    P009_idLog(sprintf(nil "LOCAL-FIELD=%L FORM-FIELD=%L LOCAL-TAB=%L FORM-TAB=%L"
      fld form->p009_idField tab form->p009_idTab))
    fld->value = "local-set"
    P009_idLog(sprintf(nil "AFTER-LOCAL-SET local=%L form=%L" fld->value form->p009_idField->value))
    form->p009_idField->value = "form-set"
    P009_idLog(sprintf(nil "AFTER-FORM-SET local=%L form=%L" fld->value form->p009_idField->value))
    tab->value = 2
    P009_idLog(sprintf(nil "AFTER-LOCAL-TAB-SET local=%L form=%L" tab->value form->p009_idTab->value))
    form->p009_idTab->value = 1
    P009_idLog(sprintf(nil "AFTER-FORM-TAB-SET local=%L form=%L" tab->value form->p009_idTab->value))
  )
)
P009_idProbe()
