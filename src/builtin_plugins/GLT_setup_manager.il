;; ==============================================================================
;; GLT_setup_manager.il - v37 Setup Manager for Virtuoso Bridge 2.0
;;
;; One CIW has one active daemon and one explicitly configured vbgl.il.
;; This tool never scans directories, never stores tokens, and never touches
;; daemon processes belonging to other CIWs.
;;
;; v21 (P-367): the candidate names lived in this tool's own setup_manager.cfg
;; `daemon_ids` entry; nothing is parsed from or written to vbgl.il.  Clicking
;; a card calls VBStart(?daemonId <id>) in strict mode; VBStatus().state
;; reports conflict directly and the tool never renames or retries
;; automatically.  Clicking the online card stops it.  Auto-load intercepts
;; load, hands the single-process VBGLDaemonId queue (VBGL_DAEMON_ID read via
;; getShellEnvVar first, then the configured candidates) to VBStart() once.
;; VBGLStatusHook = 'GLT_setupMgr_refresh drives all UI refreshes.
;;
;; v22 (P-443): vbgl.il validation reads only the bundled VBGLRegistry block
;; (user, apply.host/port, daemon.ver) as data; old loose VBGLUser/... headers
;; are rejected.  The file body is never loaded by validation.
;;
;; v23: settings/candidates live in GL_Tools public plugin storage
;; (GLT_regGet/GLT_regSet key "setup_manager/config"); no own cfg file.
;;
;; v24: GL_Tools 1.0.0 public API only; local trim helper and GLT_addMenuItem
;; without touching GLTv_* / GLTi_* internals.
;;
;; v25: Manage changes auto-save; the former Save button is now Reload.
;;
;; v26: optional auto-update checkbox calls VBReload() for outdated online daemons.
;;
;; v27: auto-update defaults to on; stored false still disables it.
;;
;; v28: status icons are generated at runtime as XPM in the GL_Tools cache;
;; the plugin remains a single distributable .il file.
;;
;; v29: Connection facts split into USER/APPLY and ENDPOINT/VER/PID rows;
;; warning/update note stays separate.
;;
;; v30: runtime status icons use SVG with the original white-ring/dark-color look.
;;
;; v31: USER/APPLY/ENDPOINT lines split; Update daemon moved to Manage.
;;
;; v32: remove the low-value "order = fallback; at least one id" hint.
;;
;; v33: remove hiCreateButton ?toolTip (IC617 rejects it); keep IC617/IC618
;; compatible button creation.
;;
;; v34: auto-update tracks the outdated flag combination, so reload transitions
;; cannot re-arm the same request; only an online non-outdated state re-arms it.
;;
;; v35: Manage candidate rows start below the new-id row (no overlap).
;;
;; v36: Connect fact rows use the 16 px HI label height (18 px row pitch, so
;; IC617 and IC618 both render without overlap); empty values display "-".
;;
;; v37: Connect first page holds 16 cards; all daemon IDs live in a GLT-style
;; report list with a per-ID "1st" flag (first_page_ids); USER/APPLY/ENDPOINT/
;; VER/PID each have their own row; no total-ID cap.
;;
;; UI building blocks: hiCreateButton / hiCreateLabel / hiCreateStringField,
;; hiCreateReportField / hiReportGetSelectedItems (GL_Tools Skill/CMD list
;; pattern), string button callbacks, symbol report callbacks, hiAddFields /
;; hiDeleteFields on a tab page, hiSetFieldEnabled, hiSetFormBlock /
;; hiUpdateFormBlock.
;; ==============================================================================

GLT_setupMgr_form = nil
GLT_setupMgr_version = "V1.1.0"
GLT_setupMgr_identityLabel = nil
GLT_setupMgr_stateLabel = nil
GLT_setupMgr_factsLabel = nil
GLT_setupMgr_secondaryLabel = nil
GLT_setupMgr_detailLabel = nil
GLT_setupMgr_verLabel = nil
GLT_setupMgr_pidLabel = nil
GLT_setupMgr_noteLabel = nil
GLT_setupMgr_emptyLabel = nil
GLT_setupMgr_countLabel = nil
GLT_setupMgr_countLabel2 = nil
GLT_setupMgr_iconCache = nil
GLT_setupMgr_statusLabel = nil
GLT_setupMgr_manageStatusLabel = nil

GLT_setupMgr_busy = nil
GLT_setupMgr_bootstrapped = nil
GLT_setupMgr_configError = nil
GLT_setupMgr_vbglPath = ""
GLT_setupMgr_autoLoad = nil
GLT_setupMgr_autoUpdate = t
GLT_setupMgr_autoUpdateSeenKey = nil
GLT_setupMgr_currentLoadedPath = nil
GLT_setupMgr_stopping = nil
GLT_setupMgr_lastPhase = ""
GLT_setupMgr_lastResult = ""

;; Candidate cards (first page only) and all configured IDs.
GLT_setupMgr_FIRST_PAGE_MAX = 16
GLT_setupMgr_candidates = nil
GLT_setupMgr_firstPage = nil
GLT_setupMgr_cardFields = nil     ; list(list(id buttonSymbol) ...)
GLT_setupMgr_cardSymbols = nil    ; symbols to delete before the next render
GLT_setupMgr_seq = 0

;; ============================================================================
;; small helpers
;; ============================================================================

procedure(GLT_setupMgr_startsWith(text prefix)
  let((n)
    n = strlen(prefix)
    stringp(text) && strlen(text) >= n && equal(substring(text 1 n) prefix)
  )
)

procedure(GLT_setupMgr_trim(text)
  let((a b)
    text = if(stringp(text) text "")
    a = 1
    b = strlen(text)
    while(a <= b && member(substring(text a 1) list(" " "\t" "\r" "\n"))
      a = a + 1
    )
    while(b >= a && member(substring(text b 1) list(" " "\t" "\r" "\n"))
      b = b - 1
    )
    if(a <= b substring(text a b - a + 1) "")
  )
)

procedure(GLT_setupMgr_unquote(text)
  let((n)
    text = GLT_setupMgr_trim(text)
    n = strlen(text)
    if(n >= 2
       && equal(substring(text 1 1) "\"")
       && equal(substring(text n 1) "\"")
      substring(text 2 n - 2)
      text
    )
  )
)

procedure(GLT_setupMgr_lineValue(line key)
  let((parts value tail)
    parts = parseString(line "=")
    if(length(parts) >= 2 && equal(GLT_setupMgr_trim(car(parts)) key) then
      value = GLT_setupMgr_trim(cadr(parts))
      foreach(tail cddr(parts)
        value = strcat(value "=" tail)
      )
      GLT_setupMgr_unquote(value)
    else
      nil
    )
  )
)

procedure(GLT_setupMgr_expandPath(path)
  let((text)
    text = if(stringp(path) GLT_setupMgr_trim(path) "")
    when(GLT_setupMgr_startsWith(text "~/")
      text = strcat(getShellEnvVar("HOME") substring(text 2))
    )
    text
  )
)

procedure(GLT_setupMgr_validIdP(id)
  stringp(id) && pcreMatchp("^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$" id)
)

;; ---------------------------------------------------------------------------
;; GL_Tools plugin storage (public GLT_regGet / GLT_regSet), no own file
;; ---------------------------------------------------------------------------

;; Keep the first-page subset in candidate order, unique, and capped at 16.
procedure(GLT_setupMgr_normalizeFirstPage()
  let((out)
    out = nil
    foreach(id GLT_setupMgr_candidates
      when(member(id GLT_setupMgr_firstPage) && !member(id out)
        when(length(out) < GLT_setupMgr_FIRST_PAGE_MAX
          out = append1(out id)
        )
      )
    )
    GLT_setupMgr_firstPage = out
  )
)

procedure(GLT_setupMgr_loadConfig()
  prog(nil
    let((settings entry firstPageGiven key value bad seen item)
      GLT_setupMgr_vbglPath = ""
      GLT_setupMgr_autoLoad = nil
      GLT_setupMgr_autoUpdate = t
      GLT_setupMgr_autoUpdateSeenKey = nil
      GLT_setupMgr_candidates = nil
      GLT_setupMgr_firstPage = nil
      GLT_setupMgr_configError = nil
      unless(GLT_setupMgr_fnP('GLT_regGet)
        GLT_setupMgr_configError = "GL_Tools plugin storage unavailable"
        return(nil)
      )
      settings = GLT_regGet("setup_manager/config" nil)
      when(settings
        unless(listp(settings)
          GLT_setupMgr_configError = "invalid setup_manager storage config"
          return(nil)
        )
        bad = nil
        seen = nil
        foreach(item settings
          when(!bad
            if(!listp(item) || length(item) != 2 || !stringp(car(item)) then
              bad = t
            else
              key = car(item)
              value = cadr(item)
              when(member(key seen) bad = t)
              seen = append1(seen key)
              cond(
                ((equal key "vbgl_path")
                  unless(stringp(value) bad = t))
                ((equal key "auto_load_on_start")
                  unless(equal(value t) || equal(value nil) bad = t))
                ((equal key "auto_update")
                  unless(equal(value t) || equal(value nil) bad = t))
                ((equal key "daemon_ids")
                  unless(stringp(value) bad = t))
                ((equal key "first_page_ids")
                  unless(stringp(value) bad = t))
                (t bad = t)
              )
            )
          )
        )
        when(bad
          GLT_setupMgr_configError = "invalid setup_manager storage config"
          return(nil)
        )
        entry = assoc("vbgl_path" settings)
        when(entry GLT_setupMgr_vbglPath =
          GLT_setupMgr_expandPath(cadr(entry)))
        entry = assoc("auto_load_on_start" settings)
        when(entry GLT_setupMgr_autoLoad = if(equal(cadr(entry) t) t nil))
        entry = assoc("auto_update" settings)
        when(entry GLT_setupMgr_autoUpdate = if(equal(cadr(entry) t) t nil))
        entry = assoc("daemon_ids" settings)
        when(entry GLT_setupMgr_candidates =
          GLT_setupMgr_parseIds(cadr(entry)))
        entry = assoc("first_page_ids" settings)
        when(entry
          GLT_setupMgr_firstPage = GLT_setupMgr_parseIds(cadr(entry))
          firstPageGiven = t)
      )
      when(!firstPageGiven
        GLT_setupMgr_firstPage = GLT_setupMgr_candidates
      )
      GLT_setupMgr_normalizeFirstPage()
      return(t)
    )
  )
)

procedure(GLT_setupMgr_saveConfig()
  prog(nil
    let((result)
      unless(GLT_setupMgr_fnP('GLT_regSet)
        GLT_setupMgr_lastResult = "GL_Tools plugin storage unavailable"
        return(nil)
      )
      result = errset(GLT_regSet("setup_manager/config"
        list(
          list("vbgl_path" GLT_setupMgr_vbglPath)
          list("auto_load_on_start" if(GLT_setupMgr_autoLoad t nil))
          list("auto_update" if(GLT_setupMgr_autoUpdate t nil))
          list("daemon_ids"
            GLT_setupMgr_joinIds(GLT_setupMgr_candidates))
          list("first_page_ids"
            GLT_setupMgr_joinIds(GLT_setupMgr_firstPage))
        )))
      when(result result = car(result))
      unless(result && car(result)
        GLT_setupMgr_lastResult =
          sprintf(nil "failed to save setup_manager settings: %L"
            if(result cadr(result) "unknown"))
        return(nil)
      )
      return(t)
    )
  )
)

;; ---------------------------------------------------------------------------
;; read-only vbgl.il validation
;; ---------------------------------------------------------------------------

;; Result: (ready reason path user apply_host apply_port ver)
;; The first payload block is read as data only; readstring never evaluates it.
procedure(GLT_setupMgr_parenBalance(text)
  let((i n ch depth inString escaped)
    i = 1
    n = strlen(text)
    depth = 0
    inString = nil
    escaped = nil
    while(i <= n
      ch = substring(text i 1)
      cond(
        (inString
          cond(
            (escaped escaped = nil)
            ((ch == "\\") escaped = t)
            ((ch == "\"") inString = nil)
          ))
        ((ch == "\"") inString = t)
        ((ch == "(") depth = depth + 1)
        ((ch == ")") depth = depth - 1)
      )
      i = i + 1
    )
    depth
  )
)

;; Convert readstring's unevaluated list(...) nodes into plain data lists.
procedure(GLT_setupMgr_unwrapList(value)
  if(listp(value) && equal(car(value) 'list) then
    let((out)
      out = nil
      foreach(item cdr(value)
        out = append1(out GLT_setupMgr_unwrapList(item))
      )
      out
    )
  else
    value
  )
)

procedure(GLT_setupMgr_registryGet(registry section key)
  let((entry pair)
    entry = assoc(section registry)
    when(entry
      if(key
        progn(
          pair = assoc(key cadr(entry))
          when(pair cadr(pair))
        )
        cadr(entry)
      )
    )
  )
)

procedure(GLT_setupMgr_validateVbgl(path)
  prog(nil
    let((handle line firstLine marker registryText registry registryDone
        balance user applyHost applyPort ver parsed userOk
        portNumber portOk verOk)
    unless(path && stringp(path) && GLT_setupMgr_startsWith(path "/")
      return(list(nil "path must be absolute" path nil nil nil nil nil))
    )
    unless(path && stringp(path) && isFile(path)
      return(list(nil "missing" path nil nil nil nil nil))
    )
    unless(equal(pcreReplace(pcreCompile(".*/") path "" 0) "vbgl.il")
      return(list(nil "file name must be vbgl.il" path nil nil nil nil nil))
    )
    handle = errset(infile(path))
    unless(handle && car(handle)
      return(list(nil "unreadable" path nil nil nil nil nil))
    )
    handle = car(handle)
    firstLine = t
    marker = nil
    while(gets(line handle)
      line = GLT_setupMgr_trim(line)
      when(strlen(line) > 0
        when(firstLine
          firstLine = nil
          marker = equal(line "; @vbgl v2")
        )
        when(marker && !registryDone
          if(!registryText && GLT_setupMgr_startsWith(line "VBGLRegistry =") then
            registryText = GLT_setupMgr_lineValue(line "VBGLRegistry")
            balance = GLT_setupMgr_parenBalance(registryText)
          else if(registryText then
            registryText = strcat(registryText " " line)
            balance = GLT_setupMgr_parenBalance(registryText)
          )
          )
          when(registryText && balance == 0 registryDone = t)
        )
      )
    )
    close(handle)
    when(registryText && GLT_setupMgr_startsWith(registryText "list(")
      parsed = errset(readstring(registryText))
      when(parsed parsed = car(parsed))
      when(listp(parsed) && equal(car(parsed) 'list)
        parsed = GLT_setupMgr_unwrapList(parsed))
      when(listp(parsed)
        registry = parsed
        user = GLT_setupMgr_registryGet(registry "user" nil)
        applyHost = GLT_setupMgr_registryGet(registry "apply" "host")
        applyPort = GLT_setupMgr_registryGet(registry "apply" "port")
        ver = GLT_setupMgr_registryGet(registry "daemon" "ver")
      )
    )
    userOk = stringp(user) && pcreMatchp("^[A-Za-z0-9][A-Za-z0-9._-]{0,14}$" user)
    portNumber = if(fixp(applyPort) applyPort 0)
    portOk = portNumber >= 1 && portNumber <= 65535
    verOk = stringp(ver) && (equal(ver "v5d") || equal(ver "v6d"))
    return(list(
      marker && registry && userOk && stringp(applyHost) && strlen(applyHost) > 0
        && portOk && verOk
      if(!marker then "first line is not ; @vbgl v2"
      else if(!registry then "missing VBGLRegistry"
      else if(!userOk then "invalid VBGLRegistry user"
      else if(!stringp(applyHost) || strlen(applyHost) == 0 then
        "missing VBGLRegistry apply.host"
      else if(!portOk then "invalid VBGLRegistry apply.port"
      else if(!verOk then "invalid VBGLRegistry daemon.ver"
      else ""))))))
      path user applyHost if(portOk portNumber nil) ver
      ))
    )
  )
)

;; Space separated candidate names -> unique, validated list.
procedure(GLT_setupMgr_parseIds(text)
  let((ids)
    ids = nil
    foreach(id parseString(if(stringp(text) text "") " ")
      when(GLT_setupMgr_validIdP(id) && !member(id ids)
        ids = append1(ids id)
      )
    )
    ids
  )
)

;; Validated ids -> the single space separated string used in plugin storage
;; and in the auto-load VBGLDaemonId queue.
procedure(GLT_setupMgr_joinIds(ids)
  let((text)
    text = ""
    foreach(id ids
      when(GLT_setupMgr_validIdP(id)
        text = if(strlen(text) > 0 strcat(text " " id) id)))
    text
  )
)

procedure(GLT_setupMgr_appendUnique(ids id)
  if(member(id ids) ids append1(ids id))
)

;; ---------------------------------------------------------------------------
;; auto-load queue (tool layer only)
;; ---------------------------------------------------------------------------

;; The core only accepts the single SKILL variable VBGLDaemonId.  Auto-load
;; merges, in order and without duplicates: VBGL_DAEMON_ID from the start
;; environment (read here with getShellEnvVar), a pre-existing VBGLDaemonId,
;; then the plugin-storage candidates.  Manual card clicks never build a
;; queue; they pass one strict VBStart(?daemonId <id>).
procedure(GLT_setupMgr_autoQueue()
  let((ids)
    ids = nil
    foreach(id GLT_setupMgr_parseIds(getShellEnvVar("VBGL_DAEMON_ID"))
      ids = GLT_setupMgr_appendUnique(ids id)
    )
    when(boundp('VBGLDaemonId) && stringp(VBGLDaemonId)
      foreach(id GLT_setupMgr_parseIds(VBGLDaemonId)
        ids = GLT_setupMgr_appendUnique(ids id)
      )
    )
    foreach(id GLT_setupMgr_candidates
      ids = GLT_setupMgr_appendUnique(ids id)
    )
    ids
  )
)

;; ---------------------------------------------------------------------------
;; VBStatus helpers
;; ---------------------------------------------------------------------------

procedure(GLT_setupMgr_fnP(name)
  getd(name)
)

procedure(GLT_setupMgr_status()
  if(GLT_setupMgr_fnP('VBStatus)
    let((value)
      value = errset(VBStatus())
      when(value value = car(value))
      value
    )
    nil
  )
)

procedure(GLT_setupMgr_statusValue(status key default)
  let((tail)
    tail = status
    while(tail && !equal(car(tail) key)
      tail = cddr(tail))
    if(tail cadr(tail) default)
  )
)

procedure(GLT_setupMgr_alive()
  GLT_setupMgr_statusValue(GLT_setupMgr_status() 'running nil)
)

procedure(GLT_setupMgr_display(value)
  if(null(value) then "-"
  else if(stringp(value) then if(strlen(value) > 0 value "-")
  else sprintf(nil "%L" value))
  )
)

procedure(GLT_setupMgr_outdatedKey(codeOutdated configOutdated)
  if(codeOutdated || configOutdated
    sprintf(nil "code=%s,config=%s"
      if(codeOutdated "1" "0")
      if(configOutdated "1" "0"))
    nil)
)

;; Icons: generated at runtime as tiny SVG text files in GL_Tools cache;
;; no icon files need to ship with this single-file plugin.
procedure(GLT_setupMgr_iconDir()
  let((result dir)
    when(GLT_setupMgr_fnP('GLT_getCacheDir)
      result = errset(GLT_getCacheDir())
      when(result result = car(result))
      when(stringp(result) && strlen(result) > 0
        dir = result
        when(substring(dir strlen(dir) 1) != "/"
          dir = strcat(dir "/"))
      )
    )
    dir
  )
)

procedure(GLT_setupMgr_writeIcon(path kind)
  let((port svg)
    svg = if(equal(kind "idle")
      "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"16\" height=\"16\"><circle cx=\"8\" cy=\"8\" r=\"6.5\" fill=\"none\" stroke=\"#9b978f\" stroke-width=\"2\"/></svg>"
      sprintf(nil "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"16\" height=\"16\"><circle cx=\"8\" cy=\"8\" r=\"7\" fill=\"#ffffff\"/><circle cx=\"8\" cy=\"8\" r=\"5\" fill=\"%s\"/></svg>"
        cond(
          ((equal kind "online") "#2f6b3a")
          ((equal kind "busy") "#365d78")
          ((equal kind "taken") "#8a6a12")
          (t "#9b978f")
        ))
    )
    port = outfile(path "w")
    when(port
      fprintf(port "%s\n" svg)
      close(port)
    )
  )
)

procedure(GLT_setupMgr_icon(kind)
  let((hit path icon dir)
    hit = assoc(kind GLT_setupMgr_iconCache)
    if(hit then
      cdr(hit)
    else
      dir = GLT_setupMgr_iconDir()
      path = if(dir strcat(dir "GLT_setupMgr-" kind ".svg") nil)
      when(path && GLT_setupMgr_fnP('hiLoadIconFile)
        when(!isFile(path)
          errset(GLT_setupMgr_writeIcon(path kind))
        )
        icon = car(errset(hiLoadIconFile(path 16 16)))
        when(icon
          GLT_setupMgr_iconCache = cons(cons(kind icon) GLT_setupMgr_iconCache)
        )
      )
      icon
    )
  )
)

procedure(GLT_setupMgr_iconFor(kind)
  GLT_setupMgr_icon(
    cond(
      ((equal kind "online") "online")
      (t "idle")))
)

;; Static selection rings: only the card holding the current daemon_id is ringed.
procedure(GLT_setupMgr_ringHidden(slot daemonId)
  let((entry)
    entry = nth(slot GLT_setupMgr_cardFields)
    if(entry
      if(equal(car(entry) daemonId) nil t)
      t)
  )
)

;; ============================================================================
;; UI rendering (cards are added/deleted on a tab page; Manage uses a report)
;; ============================================================================

procedure(GLT_setupMgr_connectPage()
  when(GLT_setupMgr_form
    GLT_setupMgr_form->gltSetupMgrTab->gltSetupMgrPage1)
)

procedure(GLT_setupMgr_managePage()
  when(GLT_setupMgr_form
    GLT_setupMgr_form->gltSetupMgrTab->gltSetupMgrPage2)
)

procedure(GLT_setupMgr_cardKind(id daemonId state)
  cond(
    ((equal id daemonId)
      cond(
        ((equal state "online") "online")
        (t "idle")))
    (t "idle")
  )
)

procedure(GLT_setupMgr_renderCards()
  prog(nil
    let((page items id i x y row col symB btn ids st daemonId state kind icon)
    unless(GLT_setupMgr_form return(nil))
    page = GLT_setupMgr_connectPage()
    unless(page return(nil))
    hiSetFormBlock(GLT_setupMgr_form t)
    when(GLT_setupMgr_cardSymbols
      errset(hiDeleteFields(page GLT_setupMgr_cardSymbols))
    )
    GLT_setupMgr_cardSymbols = nil
    GLT_setupMgr_cardFields = nil
    items = nil
    ids = GLT_setupMgr_candidates
    st = GLT_setupMgr_status()
    daemonId = GLT_setupMgr_statusValue(st 'daemon_id nil)
    state = GLT_setupMgr_statusValue(st 'state "")
    i = 0
    foreach(id ids
      when(member(id GLT_setupMgr_firstPage)
          && i < GLT_setupMgr_FIRST_PAGE_MAX
        GLT_setupMgr_seq = GLT_setupMgr_seq + 1
        col = remainder(i 4)
        row = quotient(i 4)
        x = 16 + col * 112
        y = 204 + row * 48
        kind = GLT_setupMgr_cardKind(id daemonId state)
        icon = GLT_setupMgr_iconFor(kind)
        symB = stringToSymbol(sprintf(nil "smCardB%d" GLT_setupMgr_seq))
        btn = if(icon then
          hiCreateButton(
            ?name symB
            ?buttonText id
            ?callback sprintf(nil "GLT_setupMgr_activateCard(\"%s\")" id)
            ?buttonIcon icon
            ?showTextWithIcon t)
        else
          hiCreateButton(
            ?name symB
            ?buttonText id
            ?callback sprintf(nil "GLT_setupMgr_activateCard(\"%s\")" id))
        )
        items = append1(items list(btn x:y 104:44))
        GLT_setupMgr_cardFields =
          append1(GLT_setupMgr_cardFields list(id symB))
        GLT_setupMgr_cardSymbols = append1(GLT_setupMgr_cardSymbols symB)
        i = i + 1
      )
    )
    when(items errset(hiAddFields(page items)))
    hiUpdateFormBlock(GLT_setupMgr_form)
    return(t)
  )
)
)

;; Manage: all IDs live in one report list; "1st" is the first-page flag.
procedure(GLT_setupMgr_renderReport()
  prog(nil
    let((page report data)
    unless(GLT_setupMgr_form return(nil))
    page = GLT_setupMgr_managePage()
    unless(page return(nil))
    report = page->smIdReport
    unless(report return(nil))
    data = nil
    foreach(id GLT_setupMgr_candidates
      data = append1(data list(
        if(member(id GLT_setupMgr_firstPage) "v" "x")
        id
      ))
    )
    report->choices = data
    report->value = nil
    GLT_setupMgr_updateManageButtons()
    return(t)
  )
)
)

procedure(GLT_setupMgr_selectedReportRows()
  let((page report)
    page = GLT_setupMgr_managePage()
    when(page
      report = page->smIdReport
      when(report hiReportGetSelectedItems(report))
    )
  )
)

procedure(GLT_setupMgr_updateManageButtons()
  let((page selected count n index id visible firstBtn)
    page = GLT_setupMgr_managePage()
    when(page && page->smIdReport
      selected = GLT_setupMgr_selectedReportRows()
      n = length(selected)
      count = length(GLT_setupMgr_firstPage)
      index = if(n == 1 car(selected) nil)
      id = if(index != nil nth(index GLT_setupMgr_candidates) nil)
      visible = if(id member(id GLT_setupMgr_firstPage) nil)
      when(page->smRemove page->smRemove->enabled = (n > 0))
      when(page->smUp
        page->smUp->enabled = (n == 1 && index != nil && index > 0))
      when(page->smDown
        page->smDown->enabled =
          (n == 1 && index != nil
            && index < length(GLT_setupMgr_candidates) - 1))
      firstBtn = page->smFirst
      when(firstBtn
        cond(
          (!id
            firstBtn->buttonText = "Toggle 1st"
            firstBtn->enabled = nil)
          (!visible && count >= GLT_setupMgr_FIRST_PAGE_MAX
            firstBtn->buttonText = "1st page full"
            firstBtn->enabled = nil)
          (!visible
            firstBtn->buttonText = "Show on 1st"
            firstBtn->enabled = t)
          (t
            firstBtn->buttonText = "Hide from 1st"
            firstBtn->enabled = t)
        )
      )
    )
  )
)

procedure(GLT_setupMgr_reportSelectCB(fieldName selectedItems)
  GLT_setupMgr_updateManageButtons()
)

procedure(GLT_setupMgr_reportDoubleClickCB(fieldName itemIndex)
  when(fixp(itemIndex) GLT_setupMgr_toggleFirstAt(itemIndex))
)

;; Card / row actions -------------------------------------------------------

procedure(GLT_setupMgr_activateCard(id)
  prog(nil
    let((st daemonId state)
    when(GLT_setupMgr_busy
      GLT_setupMgr_lastResult = "busy: wait for the current transition"
      GLT_setupMgr_refresh()
      return(nil)
    )
    if(!GLT_setupMgr_vbglPath || strlen(GLT_setupMgr_vbglPath) == 0 then
      GLT_setupMgr_lastResult = "no vbgl.il configured; set it in Manage"
      GLT_setupMgr_refresh()
      return(nil)
    )
    st = GLT_setupMgr_status()
    daemonId = GLT_setupMgr_statusValue(st 'daemon_id nil)
    state = GLT_setupMgr_statusValue(st 'state "")
    if(equal(id daemonId)
        && (equal(state "online") || equal(state "connecting")) then
      GLT_setupMgr_stopCurrent()
    else
      GLT_setupMgr_startPathWithId(GLT_setupMgr_vbglPath id)
    )
    )
  )
)

procedure(GLT_setupMgr_commitChange(message)
  prog(nil
    if(GLT_setupMgr_autoSave() then
      when(stringp(message) && strlen(message) > 0
        GLT_setupMgr_lastResult = message
        GLT_setupMgr_lastPhase = "save"
        GLT_setupMgr_refresh()
      )
      t
    else
      nil
    )
  )
)

procedure(GLT_setupMgr_moveSelected(delta)
  prog(nil
    let((selected index target ids item)
      selected = GLT_setupMgr_selectedReportRows()
      when(length(selected) == 1 && delta != 0
        index = car(selected)
        target = index + delta
        when(target >= 0 && target < length(GLT_setupMgr_candidates)
          ids = GLT_setupMgr_candidates
          item = nth(index ids)
          ids = GLT_setupMgr_removeAt(ids index + 1)
          ids = GLT_setupMgr_insertAt(ids target + 1 item)
          GLT_setupMgr_candidates = ids
          GLT_setupMgr_normalizeFirstPage()
          GLT_setupMgr_renderCards()
          GLT_setupMgr_renderReport()
          GLT_setupMgr_commitChange(sprintf(nil "moved %s" item))
        )
      )
      return(t)
    )
  )
)

procedure(GLT_setupMgr_removeSelected()
  prog(nil
    let((selected st daemonId state onlineSelected ids i id)
      selected = GLT_setupMgr_selectedReportRows()
      when(length(selected) > 0
        st = GLT_setupMgr_status()
        daemonId = GLT_setupMgr_statusValue(st 'daemon_id nil)
        state = GLT_setupMgr_statusValue(st 'state "")
        onlineSelected = nil
        foreach(index selected
          id = nth(index GLT_setupMgr_candidates)
          when(equal(id daemonId)
              && (equal(state "online") || equal(state "connecting")
                  || equal(state "stopping"))
            onlineSelected = t
          )
        )
        when(onlineSelected
          GLT_setupMgr_lastResult =
            "stop the online daemon before removing it"
          GLT_setupMgr_refresh()
          return(nil)
        )
        ids = nil
        i = 0
        foreach(id GLT_setupMgr_candidates
          unless(member(i selected)
            ids = append1(ids id)
          )
          i = i + 1
        )
        GLT_setupMgr_candidates = ids
        GLT_setupMgr_normalizeFirstPage()
        GLT_setupMgr_renderCards()
        GLT_setupMgr_renderReport()
        GLT_setupMgr_commitChange(
          sprintf(nil "removed %d daemon ID(s)" length(selected)))
      )
      return(t)
    )
  )
)

procedure(GLT_setupMgr_toggleFirstAt(index)
  prog(nil
    let((id st daemonId state visible count)
      unless(fixp(index) && index >= 0
          && index < length(GLT_setupMgr_candidates)
        return(nil)
      )
      id = nth(index GLT_setupMgr_candidates)
      visible = member(id GLT_setupMgr_firstPage)
      st = GLT_setupMgr_status()
      daemonId = GLT_setupMgr_statusValue(st 'daemon_id nil)
      state = GLT_setupMgr_statusValue(st 'state "")
      when(visible && equal(id daemonId)
          && (equal(state "online") || equal(state "connecting")
              || equal(state "stopping"))
        GLT_setupMgr_lastResult =
          "the online daemon stays on the first page"
        GLT_setupMgr_refresh()
        return(nil)
      )
      count = length(GLT_setupMgr_firstPage)
      if(visible then
        let((out)
          out = nil
          foreach(item GLT_setupMgr_firstPage
            unless(equal(item id)
              out = append1(out item)
            )
          )
          GLT_setupMgr_firstPage = out
        )
      else
        when(count >= GLT_setupMgr_FIRST_PAGE_MAX
          GLT_setupMgr_lastResult =
            sprintf(nil "first page is full (%d/%d); hide one first"
              GLT_setupMgr_FIRST_PAGE_MAX GLT_setupMgr_FIRST_PAGE_MAX)
          GLT_setupMgr_refresh()
          return(nil)
        )
        GLT_setupMgr_firstPage =
          append1(GLT_setupMgr_firstPage id)
      )
      GLT_setupMgr_normalizeFirstPage()
      GLT_setupMgr_renderCards()
      GLT_setupMgr_renderReport()
      GLT_setupMgr_commitChange(
        if(visible
          sprintf(nil "hidden from 1st page: %s" id)
          sprintf(nil "shown on 1st page: %s" id)))
      return(t)
    )
  )
)

procedure(GLT_setupMgr_toggleFirstSelected()
  let((selected)
    selected = GLT_setupMgr_selectedReportRows()
    when(length(selected) == 1
      GLT_setupMgr_toggleFirstAt(car(selected))
    )
  )
)

procedure(GLT_setupMgr_draftAdd()
  prog(nil
    let((value ids shown page)
    page = GLT_setupMgr_managePage()
    value = if(page
              GLT_setupMgr_trim(page->smNewId->value)
              "")
    unless(strlen(value) > 0 return(nil))
    unless(GLT_setupMgr_validIdP(value)
      GLT_setupMgr_lastResult = "invalid daemon_id (letters/digits/._-, 1..64 chars)"
      GLT_setupMgr_refresh()
      return(nil)
    )
    ids = GLT_setupMgr_candidates
    when(member(value ids)
      GLT_setupMgr_lastResult = sprintf(nil "duplicate daemon_id: %s" value)
      GLT_setupMgr_refresh()
      return(nil)
    )
    ids = append1(ids value)
    GLT_setupMgr_candidates = ids
    shown = length(GLT_setupMgr_firstPage) < GLT_setupMgr_FIRST_PAGE_MAX
    when(shown
      GLT_setupMgr_firstPage = append1(GLT_setupMgr_firstPage value)
    )
    when(page page->smNewId->value = "")
    GLT_setupMgr_renderCards()
    GLT_setupMgr_renderReport()
    GLT_setupMgr_commitChange(
      if(shown
        sprintf(nil "added %s" value)
        sprintf(nil "added %s (1st page full; hidden)" value)))
    return(t)
  )
)
)

procedure(GLT_setupMgr_removeAt(items index)
  let((out i)
    out = nil
    i = 1
    foreach(item items
      unless(i == index out = append1(out item))
      i = i + 1
    )
    out
  )
)

procedure(GLT_setupMgr_insertAt(items index value)
  let((out i done)
    out = nil
    i = 1
    done = nil
    foreach(item items
      when(!done && i == index
        out = append1(out value)
        done = t
      )
      out = append1(out item)
      i = i + 1
    )
    unless(done out = append1(out value))
    out
  )
)

;; Row callbacks embed their index; after a structural change the fields are
;; rebuilt, so the new indexes are always correct.

;; ============================================================================
;; go online / offline
;; ============================================================================

procedure(GLT_setupMgr_stopCurrent()
  prog(nil
    unless(GLT_setupMgr_alive()
      GLT_setupMgr_lastResult = "no active daemon"
      GLT_setupMgr_refresh()
      return(nil)
    )
    GLT_setupMgr_busy = t
    GLT_setupMgr_lastPhase = "stop_current"
    GLT_setupMgr_stopping = t
    GLT_setupMgr_refresh()
    when(GLT_setupMgr_fnP('VBStop) errset(VBStop()))
    GLT_setupMgr_stopping = nil
    when(GLT_setupMgr_alive()
      GLT_setupMgr_lastResult = "current daemon is still running after VBStop"
      GLT_setupMgr_busy = nil
      GLT_setupMgr_refresh()
      return(nil)
    )
    GLT_setupMgr_lastResult = "offline"
    GLT_setupMgr_busy = nil
    GLT_setupMgr_refresh()
    return(t)
  )
)

;; Clicking a card starts that exact daemon_id (strict).  No id = one
;; auto/queue start, used by auto-load after VBGLNoAutoStart interception.
procedure(GLT_setupMgr_startPathWithId(path daemonId)
  prog(nil
    let((meta loadResult startResult loaded)
    when(GLT_setupMgr_busy return(nil))
    when(daemonId && !GLT_setupMgr_validIdP(daemonId)
      GLT_setupMgr_lastPhase = "validate"
      GLT_setupMgr_lastResult = sprintf(nil "invalid daemon_id: %s" daemonId)
      GLT_setupMgr_refresh()
      return(nil)
    )
    path = GLT_setupMgr_expandPath(path)
    meta = GLT_setupMgr_validateVbgl(path)
    unless(car(meta)
      GLT_setupMgr_lastPhase = "validate"
      GLT_setupMgr_lastResult = sprintf(nil "cannot load vbgl.il: %s" cadr(meta))
      GLT_setupMgr_refresh()
      return(nil)
    )
    GLT_setupMgr_busy = t
    GLT_setupMgr_lastPhase = "stop_current"
    when(GLT_setupMgr_alive()
      GLT_setupMgr_stopping = t
      GLT_setupMgr_refresh()
      when(GLT_setupMgr_fnP('VBStop) errset(VBStop()))
      GLT_setupMgr_stopping = nil
      when(GLT_setupMgr_alive()
        GLT_setupMgr_lastResult = "VBStop failed; target not loaded"
        GLT_setupMgr_busy = nil
        GLT_setupMgr_refresh()
        return(nil)
      )
    )
    loaded = GLT_setupMgr_currentLoadedPath
    if(loaded && equal(loaded path) && GLT_setupMgr_fnP('VBStart) then
      GLT_setupMgr_lastPhase = "start"
    else
      GLT_setupMgr_lastPhase = "intercept_load"
      VBGLNoAutoStart = t
      unwindProtect(
        progn(loadResult = errset(load(path))),
        VBGLNoAutoStart = nil
      )
      unless(loadResult && car(loadResult)
        GLT_setupMgr_lastResult = "load failed"
        GLT_setupMgr_busy = nil
        GLT_setupMgr_refresh()
        return(nil)
      )
      GLT_setupMgr_currentLoadedPath = path
    )
    GLT_setupMgr_vbglPath = path
    GLT_setupMgr_lastPhase = "start"
    if(!GLT_setupMgr_fnP('VBStart) then
      startResult = nil
    else
      if(daemonId then
        startResult = errset(VBStart(?daemonId daemonId))
      else
        startResult = errset(VBStart())
      )
    )
    unless(startResult && car(startResult)
      GLT_setupMgr_lastResult =
        sprintf(nil "VBStart failed: %L" errset.errset)
      GLT_setupMgr_busy = nil
      GLT_setupMgr_refresh()
      return(nil)
    )
    GLT_setupMgr_lastResult = ""
    GLT_setupMgr_busy = nil
    GLT_setupMgr_refresh()
    return(t)
    )
  )
)

;; ============================================================================
;; refresh
;; ============================================================================

procedure(GLT_setupMgr_refresh()
    let((status running state user daemonId requested lastError
        applyHost applyPort endpoint pid ver selfPath facts secondary detail
        verLine pidLine
        outdated note identity outdatedKey
        codeOutdated configOutdated eligible entry btn id kind)
    status = GLT_setupMgr_status()
    running = GLT_setupMgr_statusValue(status 'running nil)
    state = GLT_setupMgr_statusValue(status 'state "")
    user = GLT_setupMgr_statusValue(status 'user nil)
    daemonId = GLT_setupMgr_statusValue(status 'daemon_id nil)
    requested = GLT_setupMgr_statusValue(status 'requested_id "")
    lastError = GLT_setupMgr_statusValue(status 'last_error "")
    applyHost = GLT_setupMgr_statusValue(status 'apply_host nil)
    applyPort = GLT_setupMgr_statusValue(status 'apply_port nil)
    endpoint = GLT_setupMgr_statusValue(status 'endpoint nil)
    pid = GLT_setupMgr_statusValue(status 'pid nil)
    ver = GLT_setupMgr_statusValue(status 'ver nil)
    selfPath = GLT_setupMgr_statusValue(status 'self_path nil)
    codeOutdated = GLT_setupMgr_statusValue(status 'code_outdated nil)
    configOutdated = GLT_setupMgr_statusValue(status 'config_outdated nil)
    when(!GLT_setupMgr_currentLoadedPath && selfPath
      GLT_setupMgr_currentLoadedPath = selfPath)
    when(GLT_setupMgr_stopping state = "stopping...")

    identity = "-"
    when((equal state "online") || (equal state "connecting")
      identity = GLT_setupMgr_display(daemonId))
    when(equal(state "conflict")
      identity = GLT_setupMgr_display(requested))

    facts = "USER -"
    secondary = "APPLY -"
    detail = "ENDPOINT -"
    verLine = "VER -"
    pidLine = "PID -"
    outdated = nil
    outdatedKey = nil
    when((equal state "online") || (equal state "connecting")
      facts = sprintf(nil "USER %s" GLT_setupMgr_display(user))
      secondary = sprintf(nil "APPLY %s:%s"
        GLT_setupMgr_display(applyHost)
        GLT_setupMgr_display(applyPort))
      detail = sprintf(nil "ENDPOINT %s" GLT_setupMgr_display(endpoint))
      verLine = sprintf(nil "VER %s" GLT_setupMgr_display(ver))
      pidLine = sprintf(nil "PID %s" GLT_setupMgr_display(pid)))
    when(equal(state "online")
      outdatedKey = GLT_setupMgr_outdatedKey(codeOutdated configOutdated)
      when(outdatedKey outdated = t))

    note = ""
    when(equal(state "conflict")
      note = sprintf(nil "! %s is already in use"
        GLT_setupMgr_display(requested)))
    when(equal(state "error")
      when(strlen(lastError) > 0
        note = sprintf(nil "! %s" lastError)))
    when(GLT_setupMgr_connectPage()
      GLT_setupMgr_connectPage()->smIdentity->value = identity
      GLT_setupMgr_connectPage()->smState->value = state
      GLT_setupMgr_connectPage()->smFacts->value = facts
      GLT_setupMgr_connectPage()->smSecondary->value = secondary
      GLT_setupMgr_connectPage()->smDetail->value = detail
      GLT_setupMgr_connectPage()->smVer->value = verLine
      GLT_setupMgr_connectPage()->smPid->value = pidLine
      GLT_setupMgr_connectPage()->smNote->value = note
      GLT_setupMgr_connectPage()->smStatus->value =
        if(GLT_setupMgr_configError GLT_setupMgr_configError
          if(strlen(GLT_setupMgr_lastResult) > 0 GLT_setupMgr_lastResult
            sprintf(nil "phase: %s"
              if(strlen(GLT_setupMgr_lastPhase) > 0 GLT_setupMgr_lastPhase "idle"))))
      GLT_setupMgr_managePage()->smManageStatus->value =
        if(GLT_setupMgr_configError GLT_setupMgr_configError
          if(strlen(GLT_setupMgr_lastResult) > 0 GLT_setupMgr_lastResult
            if(outdated "update available" "")))
    )

    foreach(entry GLT_setupMgr_cardFields
      id = car(entry)
      btn = get(GLT_setupMgr_connectPage() cadr(entry))
      when(btn
        kind = GLT_setupMgr_cardKind(id daemonId state)
        errset(btn->showTextWithIcon = t)
        errset(hiSetButtonIcon(btn GLT_setupMgr_iconFor(kind)))
        errset(hiSetButtonLabel(btn id))
        errset(hiSetFieldEnabled(btn if(GLT_setupMgr_busy nil t)))
      )
    )
    when(GLT_setupMgr_connectPage()
      GLT_setupMgr_connectPage()->smRing1->invisible =
        GLT_setupMgr_ringHidden(0 daemonId)
      GLT_setupMgr_connectPage()->smRing2->invisible =
        GLT_setupMgr_ringHidden(1 daemonId)
      GLT_setupMgr_connectPage()->smRing3->invisible =
        GLT_setupMgr_ringHidden(2 daemonId)
      GLT_setupMgr_connectPage()->smRing4->invisible =
        GLT_setupMgr_ringHidden(3 daemonId)
      GLT_setupMgr_connectPage()->smRing5->invisible =
        GLT_setupMgr_ringHidden(4 daemonId)
      GLT_setupMgr_connectPage()->smRing6->invisible =
        GLT_setupMgr_ringHidden(5 daemonId)
      GLT_setupMgr_connectPage()->smRing7->invisible =
        GLT_setupMgr_ringHidden(6 daemonId)
      GLT_setupMgr_connectPage()->smRing8->invisible =
        GLT_setupMgr_ringHidden(7 daemonId)
      GLT_setupMgr_connectPage()->smRing9->invisible =
        GLT_setupMgr_ringHidden(8 daemonId)
      GLT_setupMgr_connectPage()->smRing10->invisible =
        GLT_setupMgr_ringHidden(9 daemonId)
      GLT_setupMgr_connectPage()->smRing11->invisible =
        GLT_setupMgr_ringHidden(10 daemonId)
      GLT_setupMgr_connectPage()->smRing12->invisible =
        GLT_setupMgr_ringHidden(11 daemonId)
      GLT_setupMgr_connectPage()->smRing13->invisible =
        GLT_setupMgr_ringHidden(12 daemonId)
      GLT_setupMgr_connectPage()->smRing14->invisible =
        GLT_setupMgr_ringHidden(13 daemonId)
      GLT_setupMgr_connectPage()->smRing15->invisible =
        GLT_setupMgr_ringHidden(14 daemonId)
      GLT_setupMgr_connectPage()->smRing16->invisible =
        GLT_setupMgr_ringHidden(15 daemonId)
    )
    when(GLT_setupMgr_connectPage()
      GLT_setupMgr_connectPage()->smEmpty->value =
        if(GLT_setupMgr_cardFields ""
          if(length(GLT_setupMgr_candidates) > 0
            "No daemon IDs on the first page. Open Manage to enable some."
            "No daemon IDs yet. Open Manage to add them."))
      GLT_setupMgr_connectPage()->smCount->value =
        sprintf(nil "%d configured, %d/%d on 1st"
          length(GLT_setupMgr_candidates)
          length(GLT_setupMgr_firstPage)
          GLT_setupMgr_FIRST_PAGE_MAX)
      GLT_setupMgr_managePage()->smCount2->value =
        sprintf(nil "%d configured, %d/%d on 1st"
          length(GLT_setupMgr_candidates)
          length(GLT_setupMgr_firstPage)
          GLT_setupMgr_FIRST_PAGE_MAX)
    )
    when(GLT_setupMgr_managePage()
      GLT_setupMgr_managePage()->smAutoLoad->value = GLT_setupMgr_autoLoad
      GLT_setupMgr_managePage()->smAutoUpdate->value = GLT_setupMgr_autoUpdate
      errset(hiSetFieldEnabled(GLT_setupMgr_managePage()->smUpdateDaemon
        if(equal(state "online") && (codeOutdated || configOutdated)
            && !GLT_setupMgr_busy && GLT_setupMgr_fnP('VBReload)
          t nil))))

    when(equal(state "online") && !outdated
      GLT_setupMgr_autoUpdateSeenKey = nil)
    eligible = GLT_setupMgr_autoUpdate && outdated
    when(eligible && !equal(outdatedKey GLT_setupMgr_autoUpdateSeenKey)
      && !GLT_setupMgr_busy && GLT_setupMgr_fnP('VBReload)
      GLT_setupMgr_autoUpdateSeenKey = outdatedKey
      GLT_setupMgr_lastPhase = "auto_update"
      GLT_setupMgr_lastResult = "auto-update requested"
      errset(VBReload())
    )
  )
)

;; ============================================================================
;; save configuration + candidate list
;; ============================================================================

procedure(GLT_setupMgr_saveAll()
  prog(nil
    let((path meta ids seen)
    path = GLT_setupMgr_expandPath(
      if(GLT_setupMgr_managePage()
        GLT_setupMgr_managePage()->smTarget->value
        ""))
    meta = GLT_setupMgr_validateVbgl(path)
    unless(car(meta)
      GLT_setupMgr_lastResult =
        sprintf(nil "invalid target: %s" cadr(meta))
      GLT_setupMgr_refresh()
      return(nil)
    )
    ids = nil
    seen = nil
    foreach(id GLT_setupMgr_candidates
      id = GLT_setupMgr_trim(id)
      when(strlen(id) > 0
        unless(GLT_setupMgr_validIdP(id)
          GLT_setupMgr_lastResult =
            sprintf(nil "invalid daemon_id: %s" id)
          GLT_setupMgr_refresh()
          return(nil)
        )
        when(member(id seen)
          GLT_setupMgr_lastResult =
            sprintf(nil "duplicate daemon_id: %s" id)
          GLT_setupMgr_refresh()
          return(nil)
        )
        seen = append1(seen id)
        ids = append1(ids id)
      )
    )
    GLT_setupMgr_vbglPath = path
    GLT_setupMgr_autoLoad = if(GLT_setupMgr_managePage()
                             GLT_setupMgr_managePage()->smAutoLoad->value
                             nil)
    GLT_setupMgr_candidates = ids
    GLT_setupMgr_normalizeFirstPage()
    unless(GLT_setupMgr_saveConfig()
      GLT_setupMgr_refresh()
      return(nil)
    )
    GLT_setupMgr_lastPhase = "save"
    GLT_setupMgr_lastResult = sprintf(nil "saved · %d daemon ID(s)" length(ids))
    GLT_setupMgr_renderCards()
    GLT_setupMgr_renderReport()
    GLT_setupMgr_refresh()
    return(t)
    )
  )
)

procedure(GLT_setupMgr_autoSaveCB(@optional o_field g_scope)
  GLT_setupMgr_autoSave()
)

procedure(GLT_setupMgr_autoSave()
  GLT_setupMgr_saveAll()
)

procedure(GLT_setupMgr_reloadCB()
  prog(nil
    GLT_setupMgr_loadConfig()
    when(GLT_setupMgr_managePage()
      GLT_setupMgr_managePage()->smTarget->value = GLT_setupMgr_vbglPath
      GLT_setupMgr_managePage()->smAutoLoad->value = GLT_setupMgr_autoLoad
      GLT_setupMgr_managePage()->smNewId->value = "")
    GLT_setupMgr_renderReport()
    GLT_setupMgr_renderCards()
    when(!GLT_setupMgr_configError
      GLT_setupMgr_lastPhase = "reload"
      GLT_setupMgr_lastResult = "reloaded")
    GLT_setupMgr_refresh()
    return(t)
  )
)

;; ============================================================================
;; form
;; ============================================================================

procedure(GLT_setupMgr_createForm()
  let((page1 page2 r_tab r_form f1 f2 sep1 reload ad au add newId tgt update
       report removeBtn upBtn downBtn firstBtn)
    f1 = hiCreateFrameField(?name 'smFrame1 ?labelText "CONNECTION")
    GLT_setupMgr_identityLabel = hiCreateLabel(
      ?name 'smIdentity ?labelText "-"
      ?justification CDS_JUSTIFY_LEFT)
    GLT_setupMgr_stateLabel = hiCreateLabel(
      ?name 'smState ?labelText "offline"
      ?justification CDS_JUSTIFY_RIGHT)
    GLT_setupMgr_factsLabel = hiCreateLabel(
      ?name 'smFacts ?labelText "USER -"
      ?justification CDS_JUSTIFY_LEFT)
    GLT_setupMgr_secondaryLabel = hiCreateLabel(
      ?name 'smSecondary ?labelText "APPLY -"
      ?justification CDS_JUSTIFY_LEFT)
    GLT_setupMgr_detailLabel = hiCreateLabel(
      ?name 'smDetail ?labelText "ENDPOINT -"
      ?justification CDS_JUSTIFY_LEFT)
    GLT_setupMgr_verLabel = hiCreateLabel(
      ?name 'smVer ?labelText "VER -"
      ?justification CDS_JUSTIFY_LEFT)
    GLT_setupMgr_pidLabel = hiCreateLabel(
      ?name 'smPid ?labelText "PID -"
      ?justification CDS_JUSTIFY_LEFT)
    GLT_setupMgr_noteLabel = hiCreateLabel(
      ?name 'smNote ?labelText " "
      ?justification CDS_JUSTIFY_LEFT)
    GLT_setupMgr_countLabel = hiCreateLabel(
      ?name 'smCount ?labelText "0 configured, 0/16 on 1st"
      ?justification CDS_JUSTIFY_RIGHT)
    GLT_setupMgr_emptyLabel = hiCreateLabel(
      ?name 'smEmpty ?labelText " "
      ?justification CDS_JUSTIFY_CENTER)
    sep1 = hiCreateSeparatorField(?name 'smSep1)
    GLT_setupMgr_statusLabel = hiCreateLabel(
      ?name 'smStatus ?labelText " "
      ?justification CDS_JUSTIFY_LEFT)

    f2 = hiCreateFrameField(?name 'smFrame2 ?labelText "TARGET")
    tgt = hiCreateFileSelectorField(
      ?name 'smTarget
      ?mode 'existingFile
      ?prompt "vbgl.il"
      ?value GLT_setupMgr_vbglPath
      ?editable t)
    tgt->callback = 'GLT_setupMgr_autoSaveCB
    reload = hiCreateButton(?name 'smReload ?buttonText "Reload"
      ?callback "GLT_setupMgr_reloadCB()")
    ad = hiCreateBooleanButton(
      ?name 'smAutoLoad
      ?buttonText "Auto-load on startup"
      ?value GLT_setupMgr_autoLoad
      ?buttonLocation 'left
      ?callback "GLT_setupMgr_autoLoadCB()")
    au = hiCreateBooleanButton(
      ?name 'smAutoUpdate
      ?buttonText "Auto-update"
      ?value GLT_setupMgr_autoUpdate
      ?buttonLocation 'left
      ?callback "GLT_setupMgr_autoUpdateCB()")
    update = hiCreateButton(
      ?name 'smUpdateDaemon
      ?buttonText "Update daemon"
      ?callback "GLT_setupMgr_updateDaemonCB()")
    GLT_setupMgr_countLabel2 = hiCreateLabel(
      ?name 'smCount2 ?labelText "0 configured, 0/16 on 1st"
      ?justification CDS_JUSTIFY_RIGHT)
    newId = hiCreateStringField(
      ?name 'smNewId
      ?prompt "new id"
      ?value ""
      ?editable t)
    add = hiCreateButton(?name 'smAddId ?buttonText "Add"
      ?callback "GLT_setupMgr_addCB()")
    report = hiCreateReportField(
      ?name 'smIdReport
      ?headers '(("1st" 40 left string t) ("Daemon ID" 380 left string t))
      ?selectMode 'extended
      ?callback 'GLT_setupMgr_reportSelectCB
      ?doubleClickCB 'GLT_setupMgr_reportDoubleClickCB)
    removeBtn = hiCreateButton(
      ?name 'smRemove ?buttonText "Remove"
      ?callback "GLT_setupMgr_removeSelected()")
    upBtn = hiCreateButton(
      ?name 'smUp ?buttonText "^"
      ?callback "GLT_setupMgr_moveSelected(-1)")
    downBtn = hiCreateButton(
      ?name 'smDown ?buttonText "v"
      ?callback "GLT_setupMgr_moveSelected(1)")
    firstBtn = hiCreateButton(
      ?name 'smFirst ?buttonText "Toggle 1st"
      ?callback "GLT_setupMgr_toggleFirstSelected()")
    GLT_setupMgr_manageStatusLabel = hiCreateLabel(
      ?name 'smManageStatus ?labelText " "
      ?justification CDS_JUSTIFY_LEFT)

    page1 = list(
      list(f1 8:8 464:160 14)
      list(GLT_setupMgr_identityLabel 16:28 216:22)
      list(GLT_setupMgr_stateLabel 240:28 224:20)
      list(GLT_setupMgr_factsLabel 16:54 448:16)
      list(GLT_setupMgr_secondaryLabel 16:72 448:16)
      list(GLT_setupMgr_detailLabel 16:90 448:16)
      list(GLT_setupMgr_verLabel 16:108 448:16)
      list(GLT_setupMgr_pidLabel 16:126 448:16)
      list(GLT_setupMgr_noteLabel 16:144 448:16)
      list(hiCreateLabel(?name 'smSecIds ?labelText "DAEMON IDS") 16:180 140:16)
      list(GLT_setupMgr_countLabel 280:180 184:16)
      list(GLT_setupMgr_emptyLabel 16:198 448:24)
      list(hiCreateFrameField(?name 'smRing1 ?invisible t) 14:202 108:50)
      list(hiCreateFrameField(?name 'smRing2 ?invisible t) 126:202 108:50)
      list(hiCreateFrameField(?name 'smRing3 ?invisible t) 238:202 108:50)
      list(hiCreateFrameField(?name 'smRing4 ?invisible t) 350:202 108:50)
      list(hiCreateFrameField(?name 'smRing5 ?invisible t) 14:250 108:50)
      list(hiCreateFrameField(?name 'smRing6 ?invisible t) 126:250 108:50)
      list(hiCreateFrameField(?name 'smRing7 ?invisible t) 238:250 108:50)
      list(hiCreateFrameField(?name 'smRing8 ?invisible t) 350:250 108:50)
      list(hiCreateFrameField(?name 'smRing9 ?invisible t) 14:298 108:50)
      list(hiCreateFrameField(?name 'smRing10 ?invisible t) 126:298 108:50)
      list(hiCreateFrameField(?name 'smRing11 ?invisible t) 238:298 108:50)
      list(hiCreateFrameField(?name 'smRing12 ?invisible t) 350:298 108:50)
      list(hiCreateFrameField(?name 'smRing13 ?invisible t) 14:346 108:50)
      list(hiCreateFrameField(?name 'smRing14 ?invisible t) 126:346 108:50)
      list(hiCreateFrameField(?name 'smRing15 ?invisible t) 238:346 108:50)
      list(hiCreateFrameField(?name 'smRing16 ?invisible t) 350:346 108:50)
      list(sep1 16:404 448:0)
      list(GLT_setupMgr_statusLabel 16:410 448:14)
    )

    page2 = list(
      list(f2 8:8 464:124 14)
      list(tgt 16:26 326:26 76)
      list(reload 348:26 108:26)
      list(ad 16:74 260:22)
      list(au 280:74 180:22)
      list(update 16:100 140:20)
      list(hiCreateFrameField(?name 'smFrame3 ?labelText "DAEMON IDS") 8:140 464:310 14)
      list(GLT_setupMgr_countLabel2 280:158 184:16)
      list(newId 16:194 240:24 56)
      list(add 262:194 64:24)
      list(report 16:226 448:164)
      list(removeBtn 16:396 80:24)
      list(upBtn 102:396 34:24)
      list(downBtn 142:396 34:24)
      list(firstBtn 182:396 120:24)
      list(GLT_setupMgr_manageStatusLabel 16:456 448:12)
    )

    r_tab = hiCreateTabField(
      ?name 'gltSetupMgrTab
      ?tabs list("Connect" "Manage")
      ?pageBase 'gltSetupMgrPage
      ?tabPlacement 'top
      ?fields list(page1 page2))
    r_form = hiCreateAppForm(
      ?name 'GLT_setupMgrForm
      ?formTitle "GLT Setup Manager"
      ?initialSize list(500 520)
      ?dialogStyle 'modeless
      ?dontBlock t
      ?buttonLayout 'Empty
      ?fields list(list(r_tab 10:10 480:490)))
    r_form
  )
)

procedure(GLT_setupMgr_addCB()
  GLT_setupMgr_draftAdd()
)

procedure(GLT_setupMgr_autoLoadCB()
  when(GLT_setupMgr_managePage()
    GLT_setupMgr_autoLoad = GLT_setupMgr_managePage()->smAutoLoad->value)
  GLT_setupMgr_autoSave()
)

procedure(GLT_setupMgr_autoUpdateCB()
  when(GLT_setupMgr_managePage()
    GLT_setupMgr_autoUpdate = GLT_setupMgr_managePage()->smAutoUpdate->value)
  when(GLT_setupMgr_autoUpdate
    GLT_setupMgr_autoUpdateSeenKey = nil)
  GLT_setupMgr_saveConfig()
  GLT_setupMgr_refresh()
)

procedure(GLT_setupMgr_updateDaemonCB()
  prog(nil
    let((status state codeOutdated configOutdated)
      unless(GLT_setupMgr_fnP('VBReload)
        GLT_setupMgr_lastResult = "VBReload unavailable"
        GLT_setupMgr_refresh()
        return(nil)
      )
      status = GLT_setupMgr_status()
      state = GLT_setupMgr_statusValue(status 'state "")
      codeOutdated = GLT_setupMgr_statusValue(status 'code_outdated nil)
      configOutdated = GLT_setupMgr_statusValue(status 'config_outdated nil)
      unless(equal(state "online") && (codeOutdated || configOutdated)
        GLT_setupMgr_lastResult = "no online outdated daemon"
        GLT_setupMgr_refresh()
        return(nil)
      )
      when(GLT_setupMgr_busy
        GLT_setupMgr_lastResult = "busy: wait for the current transition"
        GLT_setupMgr_refresh()
        return(nil)
      )
      GLT_setupMgr_autoUpdateSeenKey =
        GLT_setupMgr_outdatedKey(codeOutdated configOutdated)
      GLT_setupMgr_lastPhase = "reload_daemon"
      GLT_setupMgr_lastResult = "reload requested"
      errset(VBReload())
      GLT_setupMgr_refresh()
      return(t)
    )
  )
)

procedure(GLT_setupMgr_openForm()
  prog(nil
    unless(GLT_setupMgr_bootstrapped
      GLT_setupMgr_bootstrapped = t
      GLT_setupMgr_loadConfig()
      GLT_setupMgr_bootstrap())
    unless(GLT_setupMgr_form
      GLT_setupMgr_loadConfig()
      GLT_setupMgr_form = GLT_setupMgr_createForm()
      when(GLT_setupMgr_form hiInstantiateForm(GLT_setupMgr_form)))
    GLT_setupMgr_renderCards()
    GLT_setupMgr_renderReport()
    GLT_setupMgr_refresh()
    when(GLT_setupMgr_form hiDisplayForm(GLT_setupMgr_form))
    return(t)
  )
)

;; ============================================================================
;; startup
;; ============================================================================

procedure(GLT_setupMgr_bootstrap()
  prog(nil
    let((meta startResult loadResult queue)
    when(GLT_setupMgr_alive() return(t))
    unless(GLT_setupMgr_autoLoad return(t))
    when(GLT_setupMgr_configError return(nil))
    unless(strlen(GLT_setupMgr_vbglPath) > 0 return(t))
    meta = GLT_setupMgr_validateVbgl(GLT_setupMgr_vbglPath)
    unless(car(meta)
      printf("[GLT Setup Manager] configured vbgl.il is not ready: %s\n"
        cadr(meta))
      return(nil))
    VBGLNoAutoStart = t
    unwindProtect(
      progn(loadResult = errset(load(GLT_setupMgr_vbglPath))),
      VBGLNoAutoStart = nil
    )
    unless(loadResult && car(loadResult)
      printf("[GLT Setup Manager] auto-load failed: %s\n"
        GLT_setupMgr_vbglPath)
      return(nil))
    GLT_setupMgr_currentLoadedPath = GLT_setupMgr_vbglPath
    queue = GLT_setupMgr_autoQueue()
    when(queue
      VBGLDaemonId = GLT_setupMgr_joinIds(queue)
      printf("[GLT Setup Manager] VBGLDaemonId = \"%s\"\n" VBGLDaemonId))
    startResult = if(GLT_setupMgr_fnP('VBStart) errset(VBStart()) nil)
    when(startResult && car(startResult)
      printf("[GLT Setup Manager] auto-loaded %s\n" GLT_setupMgr_vbglPath)
      return(t))
      nil
    )
  )
)

;; Built-in plugin lifecycle hooks (never auto-started on file load).
procedure(GLT_setupMgr_enable()
  let((ret)
    VBGLStatusHook = 'GLT_setupMgr_refresh
    ret = GLT_addMenuItem(
      "Setup Manager"
      ?callback 'GLT_setupMgr_openForm
      ?parent "/Tools/")
    GLT_setupMgr_loadConfig()
    GLT_setupMgr_bootstrapped = t
    GLT_setupMgr_bootstrap()
    GLT_setupMgr_refresh()
    if(car(ret) then list(caddr(ret)) else nil)
  )
)

procedure(GLT_setupMgr_disable()
  when(boundp('VBGLStatusHook) && equal(VBGLStatusHook 'GLT_setupMgr_refresh)
    VBGLStatusHook = nil
  )
  GLT_setupMgr_bootstrapped = nil
  t
)

GLT_registerBuiltinPlugin(
  'setupManager
  "Setup Manager"
  'GLT_setupMgr_enable
  'GLT_setupMgr_disable
)
