::  ted/auction-setup: Stage 2 setup on the escrow ship (run after Part C setup)
::
::    1. (optional arg: a relay URL) points %fhlo-auction at that relay;
::       on binzod run it with no argument (http://127.0.0.1:8547)
::    2. allows our %auction and %auction-pay ONLY (never an app agent or
::       %top-up), for %fhlo-auction and %fhlo-collect (Stage 2 ruling 1)
::    3. (moons-bid is gone: kernel spec rule 18, no moon bids, ever)
::    4. checks the relay's /health (match: true)
::    5. the auth probe: %fhlo-auction POSTs /verify without its token
::       (want 401) and with it (want 200); only the codes come back
::    Prints the allow-list, the flags and SETUP OK or SETUP FAIL.
::
/-  spider, *fhlo-escrow, auc=fhlo-auction
/+  *strandio
=,  strand=strand:spider
|%
++  try
  |=  [=dude:gall =cage]
  =/  m  (strand ,(unit tang))
  ^-  form:m
  ;<  our=@p  bind:m  get-our
  ;<  ~  bind:m  (send-raw-card %pass /setup %agent [our dude] %poke cage)
  ^-  form:m
  |=  tin=strand-input:strand
  ?+  in.tin  `[%skip ~]
      ~  `[%wait ~]
      [~ %agent * %poke-ack *]
    ?.  =(/setup wire.u.in.tin)  `[%skip ~]
    `[%done p.sign.u.in.tin]
  ==
::  GET a relay path; ~ when the relay does not answer
++  get
  |=  url=@t
  =/  m  (strand ,(unit json))
  ^-  form:m
  ;<  ~  bind:m  (send-request [%'GET' url ~ ~])
  ;<  r=(unit client-response:iris)  bind:m  take-maybe-response
  ?~  r  (pure:m ~)
  ?.  ?=(%finished -.u.r)  (pure:m ~)
  ?~  full-file.u.r  (pure:m ~)
  (pure:m (de:json:html q.data.u.full-file.u.r))
::  wait (up to 30 s) for both probe answers
++  probe-codes
  =/  m  (strand ,[none=@ud with=@ud])
  ^-  form:m
  =/  i  0
  |-
  ;<  =bowl:spider  bind:m  get-bowl
  =/  p  .^([none=@ud with=@ud] %gx /(scot %p our.bowl)/fhlo-auction/(scot %da now.bowl)/probe/noun)
  ?:  |(&(!=(0 none.p) !=(0 with.p)) (gte i 30))  (pure:m p)
  ;<  ~  bind:m  (sleep ~s1)
  $(i +(i))
--
^-  thread:spider
|=  arg=vase
=/  m  (strand ,vase)
^-  form:m
::  khan %fyrd and dojo pass the argument as [~ u=arg]
=/  url=(unit @t)  ;;((unit @t) +.q.arg)
;<  =bowl:spider  bind:m  get-bowl
=/  our  our.bowl
;<  r=(unit tang)  bind:m
  ?~  url  (pure:(strand ,(unit tang)) ~)
  (try %fhlo-auction %fhlo-auction-admin !>(`admin:auc`[%relay u.url]))
;<  a=(unit tang)  bind:m
  (try %fhlo-escrow %fhlo-escrow-admin !>(`admin`[%allow our (silt `(list role)`~[%auction %auction-pay])]))
;<  =bowl:spider  bind:m  get-bowl
=/  pre  /(scot %p our)/fhlo-auction/(scot %da now.bowl)
=/  flags  .^([(unit @dr) @t] %gx (weld pre /flags/noun))
=/  relay  +.flags
;<  h=(unit json)  bind:m  (get (cat 3 relay '/health'))
=/  match=?
  ?.  ?=([~ %o *] h)  %.n
  =(`[%b %.y] (~(get by p.u.h) 'match'))
;<  q=(unit tang)  bind:m  (try %fhlo-auction %fhlo-auction-admin !>(`admin:auc`[%probe-auth ~]))
;<  pc=[none=@ud with=@ud]  bind:m  probe-codes
=/  auth=?  &(?=(~ q) =(401 none.pc) =(200 with.pc))
::  gall answers scries only at the current time: a fresh bowl after the request
;<  =bowl:spider  bind:m  get-bowl
=/  allow
  .^  (map ship (set role))
      %gx
      /(scot %p our)/fhlo-escrow/(scot %da now.bowl)/allow/noun
  ==
=/  mine  (~(gut by allow) our ~)
=/  ok=?
  ?&  ?=(~ r)  ?=(~ a)  match  auth
      =(mine (silt `(list role)`~[%auction %auction-pay]))
  ==
=/  out=wall
  :~  ?~(r "relay: {(trip relay)}" "FAIL  setting the relay URL")
      ?~(a "%allow {<our>} %auction %auction-pay: done" "FAIL  %allow {<our>}")
      ?:(match "relay /health: match true" "FAIL  relay /health: {?~(h "no answer" "match is not true")}")
      =/  t  "/verify no token -> {(a-co:co none.pc)} (want 401); with token -> {(a-co:co with.pc)} (want 200)"
      ?:(auth "relay auth: {t}" "FAIL  relay auth: {t}")
      "allow-list: {<~(tap by allow)>}"
      "auction flags [spacing relay]: {<flags>}"
      ?:(ok "SETUP OK" "SETUP FAIL")
  ==
%-  (slog (turn out |=(l=tape leaf+l)))
(pure:m !>(out))
