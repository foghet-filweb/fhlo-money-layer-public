::  app/fhlo-collect: collect the winning bid through the relay (A16)
::
::    %fhlo-auction hands over [n bid price deadline relay].  This agent
::    POSTs /collect, polls /receipt until 12 confirmations of a matching
::    Collected event, then records %lot-paid in escrow.  Only the bidder's
::    own failure punishes the bidder: a 400 refused or a reverted tx ends
::    in %default (lot back to Reserve, winner barred).  Our failures end
::    in %void (lot back to Reserve, no sale, NO bar).  Codes:
::      sent 200, pending 202   poll /receipt; never resubmit while pending
::      collected 409           with a tx: poll it; with no tx: hold, print
::      busy 423                retry in 10 s; past the deadline: void
::      refused 400             retry each minute; past the deadline: DEFAULT
::      error 503 / no answer   retry in 30 s; past the deadline: void
::      unauthorized 401        hold (our token); relay-token.sh re-arms it
::    A tx still unmined 5 minutes after the deadline can only revert
::    (the contract checks the deadline), so the job then voids.
::    POST /collect carries the relay's bearer token (each job holds it;
::    %relay-token replaces it in every job; %rearm, sent by
::    relay-token.sh once the relay has restarted, resumes jobs held for
::    a refused token).  No scry returns it, so no dbug wrapper.
::
/-  *fhlo-auction, esc=fhlo-escrow
/+  default-agent, *fhlo-auction
|%
+$  card  card:agent:gall
+$  state-0  [%0 jobs=(map @ud job-0)]
+$  state-1  [%1 jobs=(map @ud job)]
++  poll-every    ~s20
++  busy-retry    ~s10
++  error-retry   ~s30
++  refuse-retry  ~m1
++  recheck-polls  9                        ::  ~3 min pending: ask /collect again
++  ta            |=(n=@ud `@ta`(scot %ud n))
++  denied-note   'relay refused our token (run relay-token.sh)'
++  note  |=(t=tape `card`[%pass /note %arvo %d %flog %text "%fhlo-collect: {t}"])
::
::  a reply body's string field
::
++  field
  |=  [j=(unit json) k=@t]
  ^-  (unit json)
  ?.  ?=([~ %o *] j)  ~
  (~(get by p.u.j) k)
++  str
  |=  j=(unit json)
  ^-  (unit @t)
  ?.  ?=([~ %s *] j)  ~
  `p.u.j
::
++  cc
  |_  [=bowl:gall s=state-1]
  ++  timer  |=([=wire at=@da] `card`[%pass wire %arvo %b %wait at])
  ++  req
    |=  [=wire method=?(%'GET' %'POST') url=@t body=(unit @t) tok=(unit @t)]
    ^-  card
    =/  hed=(list [key=@t value=@t])
      :-  ['content-type' 'application/json']
      ?~(tok ~ ~[['authorization' (cat 3 'Bearer ' u.tok)]])
    =/  =request:http
      [method url hed (bind body as-octs:mimes:html)]
    [%pass wire %arvo %i %request request *outbound-config:iris]
  ++  esc-card
    |=  [=wire a=action:esc]
    ^-  card
    [%pass wire %agent [our.bowl %fhlo-escrow] %poke %fhlo-escrow-action !>(a)]
  ++  tell
    |=  [n=@ud what=?(%paid %default %held %void)]
    ^-  card
    =/  r=result  [n what]
    [%pass /result/(ta n) %agent [our.bowl %fhlo-auction] %poke %fhlo-auction-result !>(r)]
  ::
  ++  past-deadline  |=(j=job `?`(gth now.bowl (from-unix deadline.j)))
  ++  past-margin    |=(j=job `?`(gth now.bowl (add (from-unix deadline.j) margin)))
  ++  put  |=([n=@ud j=job] s(jobs (~(put by jobs.s) n j)))
  ::
  ++  send-collect
    |=  [n=@ud j=job]
    ^-  card
    %:  req  /collect/(ta n)  %'POST'
      (cat 3 relay.j '/collect')
      `(rap 3 ~['{"bid":' bid.j ',"price":"' (crip (a-co:co price.j)) '"}'])
      `token.j
    ==
  ::
  ++  send-receipt
    |=  [n=@ud j=job]
    ^-  card
    (req /receipt/(ta n) %'GET' (rap 3 ~[relay.j '/receipt/' (hex-64 (need tx.j))]) ~ ~)
  ::
  ++  start
    |=  ca=collect-action
    ^-  (quip card state-1)
    ?>  ?=(%collect -.ca)
    ?:  (~(has by jobs.s) n.ca)  `s
    =/  j=job  [bid.ca price.ca deadline.ca relay.ca ~ %collect '' 0 token.ca]
    :_  (put n.ca j)
    :~  (send-collect n.ca j)
        (note "auction {(a-co:co n.ca)}: collecting")
    ==
  ::
  ++  hold
    |=  [n=@ud j=job why=tape]
    ^-  (quip card state-1)
    :_  (put n j(phase %held, note (crip why)))
    :~  (tell n %held)
        (note "auction {(a-co:co n)}: HELD, no credit and no default: {why}")
    ==
  ::  A11: the bidder's own failure (400 refused, reverted tx): bar
  ::
  ++  default
    |=  [n=@ud j=job why=tape]
    ^-  (quip card state-1)
    :_  (put n j(phase %default, note (crip why)))
    :~  (esc-card /lot-default/(ta n) [%lot-default n])
        (note "auction {(a-co:co n)}: default ({why})")
    ==
  ::  our failure: lot back to Reserve (escrow %lot-default), no sale, no bar
  ::
  ++  void
    |=  [n=@ud j=job why=tape]
    ^-  (quip card state-1)
    :_  (put n j(phase %void, note (crip why)))
    :~  (esc-card /lot-void/(ta n) [%lot-default n])
        (note "auction {(a-co:co n)}: void, no bar ({why})")
    ==
  ::  wait: before the deadline, after `after`; past it, poll a tx, else
  ::  default only when the bidder's own refusal (400) kept it from
  ::  collecting, and void for everything else
  ::
  ++  again
    |=  [n=@ud j=job after=@dr why=tape bidder=?]
    ^-  (quip card state-1)
    ?.  (past-deadline j)
      [~[(timer /retry/(ta n) (add now.bowl after))] (put n j(phase %collect, note (crip why)))]
    ?^  tx.j  (poll n j)
    ?:  bidder  (default n j why)
    (void n j why)
  ::
  ++  poll
    |=  [n=@ud j=job]
    ^-  (quip card state-1)
    [~[(timer /poll/(ta n) (add now.bowl poll-every))] (put n j(phase %poll))]
  ::  a /collect reply
  ::
  ++  on-collect
    |=  [n=@ud code=@ud body=(unit json)]
    ^-  (quip card state-1)
    =/  j  (~(get by jobs.s) n)
    ?~  j  `s
    ?.  ?=(%collect phase.u.j)  `s
    =/  tx=(unit @ux)  (biff (str (field body 'tx')) hex-to)
    =/  why=tape
      =/  r  (str (field body 'reason'))
      "{(a-co:co code)}{?~(r "" " {(trip u.r)}")}"
    ?:  =(401 code)  (hold n u.j (trip denied-note))
    ?:  |(=(200 code) =(202 code))
      ?~  tx  (again n u.j error-retry "no tx in a {(a-co:co code)} reply" |)
      =.  u.j  u.j(tx tx, polls 0)
      :_  (put n u.j(phase %poll))
      :~  (timer /poll/(ta n) (add now.bowl poll-every))
          (note "auction {(a-co:co n)}: {?:(=(200 code) "sent" "pending")} {(trip (hex-64 u.tx))}")
      ==
    ?:  =(409 code)
      ?~  tx  (hold n u.j "the relay says collected but has no tx for it")
      (poll n u.j(tx tx, polls 0))
    ?:  =(423 code)  (again n u.j busy-retry "busy" |)
    ?:  =(400 code)  (again n u.j refuse-retry "refused: {why}" &)
    (again n u.j error-retry "relay error: {why}" |)
  ::  a /receipt reply
  ::
  ++  on-receipt
    |=  [n=@ud code=@ud body=(unit json)]
    ^-  (quip card state-1)
    =/  j  (~(get by jobs.s) n)
    ?~  j  `s
    ?.  ?=(%poll phase.u.j)  `s
    ::  GET /receipt is open, but a 401 would still be our token, not the bidder
    ?:  =(401 code)  (hold n u.j (trip denied-note))
    ?.  =(200 code)  (poll n u.j)
    =/  st  (str (field body 'status'))
    ?:  =(`'success' st)
      =/  ev  (field body 'collectedEvent')
      =/  aid  (biff (str (field ev 'auctionId')) dec-to)
      =/  pr   (biff (str (field ev 'price')) dec-to)
      ?.  &(=(`n aid) =(`price.u.j pr))
        (hold n u.j "the receipt's Collected event does not match auction {(a-co:co n)} at the cleared price")
      =/  cf  (field body 'confirmations')
      =/  c=@ud  ?.(?=([~ %n *] cf) 0 (fall (dec-to p.u.cf) 0))
      ?:  (lth c confirmations)  (poll n u.j(note (crip "{(a-co:co c)} confirmations")))
      :_  (put n u.j(phase %paid, note 'confirmed'))
      ::  the cleared price goes to escrow with the paid lot (§15, 13
      ::  December 2026): it is the last auction clearing price, and the
      ::  only price the ledger has to mark a re-deposit to market with.
      :~  (esc-card /lot-paid/(ta n) [%lot-paid n price.u.j])
          (note "auction {(a-co:co n)}: {(a-co:co c)} confirmations; %lot-paid")
      ==
    ?:  =(`'failed' st)
      ::  reverted: the bidder's failure.  The relay resends after a failed
      ::  tx (same auction, new nonce) until the deadline, then default
      ?:  (past-deadline u.j)  (default n u.j "the collection tx reverted")
      [~[(send-collect n u.j)] (put n u.j(phase %collect, tx ~, note 'tx failed; resending'))]
    ::  pending, or not known to the RPC
    =.  polls.u.j  +(polls.u.j)
    ::  not mined (not reverted) by the deadline: ours, not the bidder's
    ?:  (past-margin u.j)  (void n u.j "the tx did not mine by the deadline")
    ?:  &((lth now.bowl (from-unix deadline.u.j)) =(0 (mod polls.u.j recheck-polls)))
      ::  pending a long time: /collect again (the relay answers pending,
      ::  or resends a dropped tx on its nonce)
      [~[(send-collect n u.j)] (put n u.j(phase %collect))]
    (poll n u.j)
  ::
  ++  on-timer
    |=  [kind=@tas n=@ud]
    ^-  (quip card state-1)
    =/  j  (~(get by jobs.s) n)
    ?~  j  `s
    ?:  &(?=(%retry kind) ?=(%collect phase.u.j))  [~[(send-collect n u.j)] s]
    ?:  &(?=(%poll kind) ?=(%poll phase.u.j))   [~[(send-receipt n u.j)] s]
    `s
  ::  escrow answered %lot-paid, %lot-default (default) or %lot-default (void)
  ::
  ++  on-escrow
    |=  [kind=@tas n=@ud err=(unit tang)]
    ^-  (quip card state-1)
    =/  j  (~(get by jobs.s) n)
    ?~  j  `s
    ?^  err
      (hold n u.j "escrow refused %{(trip kind)}: {?~(u.err "no reason" ~(ram re i.u.err))}")
    =/  what=?(%paid %default %void)
      ?:  ?=(%lot-paid kind)  %paid
      ?:(?=(%lot-void kind) %void %default)
    [~[(tell n what)] s]
  ::  %rearm (relay-token.sh, after the relay restarted with the new
  ::  token): each job held for a refused token resumes: before the
  ::  deadline back to /collect (the relay's sent.json stops a double
  ::  send), or to /receipt if it has a tx; past the deadline, poll a tx
  ::  or void.  Prints how many it re-armed.
  ::
  ++  rearm
    ^-  (quip card state-1)
    =/  ns  ~(tap by jobs.s)
    =|  cards=(list card)
    =|  k=@ud
    |-
    ?~  ns  [[(note "held jobs re-armed: {(a-co:co k)}") cards] s]
    =/  n=@ud  p.i.ns
    =/  j=job  q.i.ns
    ?.  &(?=(%held phase.j) =(denied-note note.j))  $(ns t.ns)
    =^  c=(list card)  s
      ?^  tx.j  (poll n j(polls 0))
      ?:  (past-deadline j)  (void n j "the relay refused our token until the deadline")
      [~[(send-collect n j)] (put n j(phase %collect, note 'new token; resending'))]
    $(ns t.ns, cards (weld cards c), k +(k))
  --
--
::
=|  state-1
=*  state  -
^-  agent:gall
|_  =bowl:gall
+*  this  .
    def   ~(. (default-agent this %|) bowl)
    ac    ~(. cc bowl state)
::
++  on-init   `this
++  on-save   !>(state)
++  on-load
  |=  old=vase
  ^-  (quip card _this)
  =/  ver  !<($%(state-0 state-1) old)
  ?-    -.ver
      %1  `this(state ver)
  ::  state-0 -> state-1: jobs get an empty token until relay-token.sh runs
      %0
    =/  jobs=(map @ud job)
      (~(run by jobs.ver) |=(o=job-0 `job`[bid.o price.o deadline.o relay.o tx.o phase.o note.o polls.o '']))
    `this(state [%1 jobs])
  ==
::
++  on-poke
  |=  [=mark =vase]
  ^-  (quip card _this)
  ?.  ?=(%fhlo-collect-action mark)  (on-poke:def mark vase)
  ?>  =(src.bowl our.bowl)
  =/  ca  !<(collect-action vase)
  ?:  ?=(%relay-token -.ca)
    ?<  =('' t.ca)
    `this(jobs.state (~(run by jobs.state) |=(j=job j(token t.ca))))
  ?:  ?=(%rearm -.ca)
    =^  cards  state  rearm:ac
    [cards this]
  =^  cards  state  (start:ac ca)
  [cards this]
::
++  on-agent
  |=  [=wire =sign:agent:gall]
  ^-  (quip card _this)
  ?.  ?=(%poke-ack -.sign)  `this
  ?+    wire  `this
      [?(%lot-paid %lot-default %lot-void) @ ~]
    =^  cards  state  (on-escrow:ac i.wire (slav %ud i.t.wire) p.sign)
    [cards this]
  ::
      [%result @ ~]
    ?~  p.sign  `this
    %-  (slog leaf+"%fhlo-collect: %fhlo-auction refused the result for {(trip i.t.wire)}" u.p.sign)
    `this
  ==
::
++  on-arvo
  |=  [=wire sign=sign-arvo]
  ^-  (quip card _this)
  ?+    wire  (on-arvo:def wire sign)
      [%note ~]  `this
  ::
      [?(%retry %poll) @ ~]
    =^  cards  state  (on-timer:ac i.wire (slav %ud i.t.wire))
    [cards this]
  ::
      [?(%collect %receipt) @ ~]
    ?.  ?=([%iris %http-response *] sign)  `this
    =/  res  client-response.sign
    =/  code=@ud  ?.(?=(%finished -.res) 0 status-code.response-header.res)
    =/  body=(unit json)
      ?.  ?=(%finished -.res)  ~
      ?~  full-file.res  ~
      (de:json:html q.data.u.full-file.res)
    =/  n  (slav %ud i.t.wire)
    =^  cards  state
      ?:  ?=(%collect i.wire)  (on-collect:ac n code body)
      (on-receipt:ac n code body)
    [cards this]
  ==
::
::  /x/job/<n>: (unit [phase tx note]); no amount
::
++  on-peek
  |=  =path
  ^-  (unit (unit cage))
  ?+    path  (on-peek:def path)
      [%x %job @ ~]
    =/  j  (~(get by jobs.state) (slav %ud i.t.t.path))
    ``noun+!>(`(unit [job-phase (unit @ux) @t])`(bind j |=(k=job [phase.k tx.k note.k])))
  ::
      [%x %jobs ~]
    ``noun+!>((turn ~(tap by jobs.state) |=([n=@ud j=job] [n phase.j tx.j])))
  ==
::
++  on-watch  on-watch:def
++  on-leave  on-leave:def
++  on-fail   on-fail:def
--
