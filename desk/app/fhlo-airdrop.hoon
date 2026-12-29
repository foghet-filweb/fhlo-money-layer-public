::  app/fhlo-airdrop: Lazy Airdrop, money layer step 1
::
::    A point pokes %claim for itself and is granted 6,162 FHLO once.
::    The poke carries no payload, so the claimer is src.bowl and there
::    is no way to claim on another point's behalf.
::
::    Eligible = a galaxy, star or planet that Ethereum mainnet says is
::    an L1 point.  The clan half is read from the @p; the L1 half is
::    one eth_call to Azimuth.getOwner, through Iris.  There is no test
::    list any more.
::
::    Lazily, which is the agent's name: nothing is read until a point
::    claims.  A point nobody has read is acked, read once, and granted
::    on the answer if it is an L1 point.  Its next claim is answered
::    from the cache -- "already claimed", or the refusal with the
::    reason the chain gave.  A nack cannot carry that first answer:
::    crashing a poke rolls the event back, and the eth_call card would
::    go with it.
::
::    This agent stands beside app/fhlo-escrow (escrow pieces 1 and 2)
::    and shares no state or path with it.  Every rule it keeps lives
::    in lib/fhlo-airdrop, where the tests reach it.
::
::    What it DOES hand the ledger is the claim itself.  On every grant
::    it pokes %fhlo-escrow with [%claim-airdrop who l1=&], which moves
::    claim-amt from the Airdrop Pool to Player/who in the ledger's own
::    books.  The two records are not the same thing and are not a
::    double count: this agent's `grants` is the roll of who was
::    granted and when, and the ledger's balance is the money.
::
::    l1 is always & because ++claim grants only on an answer whose
::    l1 is &.  A point the chain calls L2 is refused here and never
::    reaches the ledger, so %l2-reserved is not this agent's case.
::
::    The poke is local -- our own %fhlo-escrow, on this desk -- and the
::    ledger accepts it only from a ship holding role %airdrop, so the
::    host must have allowed itself that role.  A refusal is logged and
::    the grant stands; [%settle who] is the retry.
::
/-  *fhlo-airdrop, esc=fhlo-escrow
/+  *fhlo-airdrop, default-agent, dbug
::
|%
+$  card  card:agent:gall
::  an answer to the claimer: the poke nacks, and the nack carries this
::  tape back over Ames to the point that poked
::
++  answer
  |=  why=tape
  ~&  (crip "%fhlo-airdrop: {why}")
  (mean leaf+why ~)
::  the claim, handed to the ledger beside us: Airdrop Pool -> Player/who
::
::    Idempotent at the far end (the ledger keys %claim-airdrop on the
::    point and refuses a second one), so re-poking is always safe.
::
++  escrow-card
  |=  [our=ship who=ship]
  ^-  card
  :*  %pass  /escrow/(scot %p who)  %agent  [our %fhlo-escrow]
      %poke  %fhlo-escrow-action  !>(`action:esc`[%claim-airdrop who &])
  ==
::  one eth_call for one point, through Iris
::
++  read-card
  |=  [rpc=@t who=ship]
  ^-  card
  =/  req=request:http
    :*  %'POST'
        rpc
        ~[['content-type' 'application/json']]
        `(as-octs:mimes:html (rpc-body who))
    ==
  [%pass /l1/(scot %p who) %arvo %i %request req *outbound-config:iris]
--
::
%-  agent:dbug
=|  state-2
=*  state  -
^-  agent:gall
|_  =bowl:gall
+*  this  .
    def   ~(. (default-agent this %|) bowl)
++  on-init
  ^-  (quip card _this)
  `this(state (migrate [%0 ~]))
::
++  on-save  !>(`versioned-state`state)
::
++  on-load
  |=  old=vase
  ^-  (quip card _this)
  `this(state (migrate !<(versioned-state old)))
::
++  on-poke
  |=  [=mark =vase]
  ^-  (quip card _this)
  ::  admin first, from our only
  ::
  ?:  ?=(%fhlo-airdrop-admin mark)
    ?.  =(src.bowl our.bowl)
      (answer "admin is accepted only from {(scow %p our.bowl)}")
    =/  a=admin  !<(admin vase)
    ?-    -.a
        %read
      ::  read a point now, whether or not it ever claimed
      ::
      :-  ~[(read-card rpc who.a)]
      this(asking (~(put in asking) who.a))
    ::
        %forget
      :-  ~
      %=  this
        chain    (~(del by chain) who.a)
        asking   (~(del in asking) who.a)
        pending  (~(del in pending) who.a)
      ==
    ::
        %set-rpc
      `this(rpc url.a)
    ::
        %settle
      ::  only a point this agent has actually granted
      ::
      ?.  (~(has by grants) who.a)
        (answer "{(scow %p who.a)} has no grant to settle")
      :-  ~[(escrow-card our.bowl who.a)]
      this
    ==
  ::  a claim: %fhlo-airdrop-action arrives typed, %noun arrives as a
  ::  bare noun, which is how a point without the desk pokes
  ::
  ?.  ?=(?(%noun %fhlo-airdrop-action) mark)
    (answer "unknown mark %{(trip mark)}")
  =/  act=action
    ?:  ?=(%fhlo-airdrop-action mark)  !<(action vase)
    ;;(action q.vase)
  ?>  ?=([%claim ~] act)
  ::  src.bowl, and only src.bowl, is the claiming point
  ::
  =/  r  (claim state src.bowl now.bowl)
  ?-    -.r
      %answer
    ::  already claimed, or refused: nothing moves
    ::
    (answer why.r)
  ::
      %grant
    %-  (slog leaf+"%fhlo-airdrop: {(scow %p src.bowl)} claimed {<claim-amt>}" ~)
    :-  ~[(escrow-card our.bowl src.bowl)]
    this(state s.r)
  ::
      %ask
    ::  never read: take the claim, read the chain once, and grant on
    ::  the answer.  One read in flight per point, however many claims
    ::  arrive meanwhile.
    ::
    %-  (slog leaf+"%fhlo-airdrop: {(scow %p src.bowl)} {why.r}" ~)
    =/  cards=(list card)
      ?:  (~(has in asking) src.bowl)  ~
      ~[(read-card rpc src.bowl)]
    :-  cards
    %=  this
      asking   (~(put in asking) src.bowl)
      pending  (~(put in pending) src.bowl)
    ==
  ==
::  §2 the answer from the chain
::
++  on-arvo
  |=  [=wire =sign-arvo]
  ^-  (quip card _this)
  ?.  ?=([%l1 @ ~] wire)  (on-arvo:def wire sign-arvo)
  ?.  ?=([%iris %http-response *] sign-arvo)
    (on-arvo:def wire sign-arvo)
  =/  who=(unit ship)  (slaw %p i.t.wire)
  ?~  who  `this
  =/  resp  client-response.sign-arvo
  ?.  ?=(%finished -.resp)  `this
  =.  asking  (~(del in asking) u.who)
  =/  body=@t
    ?~  full-file.resp  ''
    q.data.u.full-file.resp
  =/  own=(unit @ux)  (read-owner body)
  ?~  own
    ::  no answer we can read: cache nothing, so the next claim asks
    ::  again.  A failed read must never pass for an owner.
    ::
    %-  (slog leaf+"%fhlo-airdrop: chain read failed for {(scow %p u.who)}" ~)
    `this(pending (~(del in pending) u.who))
  =/  ans=chain-answer  (judge u.own now.bowl)
  =.  chain  (~(put by chain) u.who ans)
  =/  said=tape
    ;:  weld
      "%fhlo-airdrop: Azimuth says {(scow %p u.who)} owner "
      (scow %ux owner.ans)
      ?:(l1.ans ", an L1 point" ", {(trip why.ans)}")
    ==
  %-  (slog leaf+said ~)
  ::  settle a claim that was waiting on this read
  ::
  ?.  (~(has in pending) u.who)  `this
  =.  pending  (~(del in pending) u.who)
  =/  r  (claim state u.who now.bowl)
  ?.  ?=(%grant -.r)
    %-  (slog leaf+"%fhlo-airdrop: the waiting claim of {(scow %p u.who)} is refused" ~)
    `this
  %-  (slog leaf+"%fhlo-airdrop: {(scow %p u.who)} claimed {<claim-amt>}" ~)
  :-  ~[(escrow-card our.bowl u.who)]
  this(state s.r)
::
++  on-peek
  |=  =path
  ^-  (unit (unit cage))
  ?+    path  (on-peek:def path)
      [%x %totals ~]
    ``noun+!>((totals-of state))
  ::
      [%x %grant @ ~]
    =/  who  (slaw %p i.t.t.path)
    ?~  who  [~ ~]
    ``noun+!>((grant-of state u.who))
  ::
      [%x %balance @ ~]
    =/  who  (slaw %p i.t.t.path)
    ?~  who  [~ ~]
    ``noun+!>(`@ud`balance:(grant-of state u.who))
  ::
      [%x %eligible @ ~]
    =/  who  (slaw %p i.t.t.path)
    ?~  who  [~ ~]
    ``noun+!>(`?`(eligible state u.who))
  ::
      [%x %chain @ ~]
    =/  who  (slaw %p i.t.t.path)
    ?~  who  [~ ~]
    ``noun+!>(`(unit chain-answer)`(~(get by chain) u.who))
  ::
      [%x %rpc ~]
    ``noun+!>(`[@t (list @p) (list @p)]`[rpc ~(tap in asking) ~(tap in pending)])
  ==
::
++  on-watch  on-watch:def
++  on-leave  on-leave:def
::  §4 what the ledger said about a claim we handed it
::
++  on-agent
  |=  [=wire =sign:agent:gall]
  ^-  (quip card _this)
  ?.  ?=([%escrow @ ~] wire)       (on-agent:def wire sign)
  ?.  ?=(%poke-ack -.sign)         (on-agent:def wire sign)
  =/  who=tape
    =/  u=(unit ship)  (slaw %p i.t.wire)
    ?~(u "a point we cannot read back" (scow %p u.u))
  ?~  p.sign
    %-  (slog leaf+"%fhlo-airdrop: the ledger credited {who}" ~)
    `this
  ::  the ledger refused.  The grant stands here -- rolling it back
  ::  would throw away a real eth_call -- and the money did not move,
  ::  so the two records differ until [%settle who] is poked.  Said
  ::  loudly rather than swallowed, because a silent difference here
  ::  is a point that believes it was paid and was not.
  ::
  %-  %-  slog
      :-  leaf+"%fhlo-airdrop: THE LEDGER REFUSED the claim of {who} -- poke [%settle who] to retry"
      u.p.sign
  `this
::
++  on-fail   on-fail:def
--
