;; P-009 smoke: lambda @rest support
procedure(P009_log(msg)
  printf("P009-SMOKE %s\n" msg)
)
procedure(P009_procRest(@rest args)
  P009_log(sprintf(nil "procRest argc=%d args=%L" length(args) args))
  t
)
P009_lambdaRest = lambda((@rest args)
  P009_log(sprintf(nil "lambdaRest argc=%d args=%L" length(args) args))
  t
)
P009_log("START")
P009_procRest(1 2 3)
P009_lambdaRest(4 5)
P009_log(sprintf(nil "getd type=%L" getFunType(getd('P009_procRest))))
P009_log("END")
