::  app/fhlo-auction: the reserve-lot auction (PIECE5-DESIGN-REV2.md)
::
::    Wallet links (A3), sealed bids (A4, A5, A9, A12, A13), close by
::    timer or admin (A6), /verify of every bid through the relay (A15),
::    clearing (§4.3), %lot-pending to escrow, hand-off to %fhlo-collect
::    (A16), the result back from it, and the default bar (A11).
::
::    Bids live only in state.  No scry shows an amount or the relay
::    token (so no dbug wrapper: its /x/dbug/state would).  A refusal
::    crashes the poke, so the bidder's ship gets a nack with the reason.
::
/-  *fhlo-auction, esc=fhlo-escrow
/+  default-agent, *fhlo-auction
|%
+$  card  card:agent:gall
++  max-bid-size  4.096
++  verify-retry  ~s30
++  denied-retry  ~m1                       ::  /verify answered 401
++  sweep-every   ~m1                       ::  S178: overdue-close sweep
++  ta            |=(n=@ud `@ta`(scot %ud n))
::
++  refuse
  |=  why=tape
  ~&  (crip "%fhlo-auction: refused: {why}")
  (mean leaf+"%fhlo-auction: refused: {why}" ~)
++  note  |=(t=tape `card`[%pass /note %arvo %d %flog %text "%fhlo-auction: {t}"])
::  S178: a note also printed to the runtime's output (a -t ship's log or
::  journal), for the close and sweep notes: %flog text shows only on an
::  attached terminal
++  loud
  |=  t=tape
  ^-  card
  ~>  %slog.[0 leaf+"%fhlo-auction: {t}"]
  (note t)
::
::  every auction id escrow's journal has a lot entry for
::
++  lot-ids
  |=  =bowl:gall
  ^-  (list @ud)
  =/  es
    .^  (list entry:esc)  %gx
        /(scot %p our.bowl)/fhlo-escrow/(scot %da now.bowl)/journal/(scot %ud 1.000.000)/noun
    ==
  %+  murn  es
  |=  e=entry:esc
  ?.  ?=(?(%lot-pending %lot-paid %lot-default) kind.e)  ~
  (slaw %ud key.e)
::
++  au
  |_  [=bowl:gall s=state-3]
  ++  esc-card
    |=  [=wire a=action:esc]
    ^-  card
    [%pass wire %agent [our.bowl %fhlo-escrow] %poke %fhlo-escrow-action !>(a)]
  ::
  ++  timer  |=([=wire at=@da] `card`[%pass wire %arvo %b %wait at])
  ::  S178: cancel any timer on this wire at this time, then set one, so
  ::  a re-arm never leaves two (behn keys timers by time and duct)
  ::
  ++  rearm
    |=  [=wire at=@da]
    ^-  (list card)
    :~  [%pass wire %arvo %b %rest at]
        (timer wire at)
    ==
  ::  the sweep runs on whole minutes, so every re-arm of it names the
  ::  same time and the %rest above removes any duplicate
  ::
  ++  sweep-at  (add (sub now.bowl (mod now.bowl sweep-every)) sweep-every)
  ::  S178: every minute, close each %open auction whose close-at has
  ::  passed (its /close wake was lost), through the same /close wire
  ::
  ++  sweep
    ^-  (list card)
    ::  (plain loops with weld: building these card lists with zing or
    ::  murn did not compile on vere 4.6, fuse-loop; S178 fakezod)
    =/  l  ~(tap by auctions.s)
    =/  out=(list card)  (rearm /sweep sweep-at)
    |-  ^-  (list card)
    ?~  l  out
    =/  n=@ud  p.i.l
    =/  a=auction  q.i.l
    ?.  &(=(%open phase.a) (lte close-at.a now.bowl))  $(l t.l)
    %=  $
      l    t.l
      out  %+  weld  out
           :~  (loud "sweep: auction {(a-co:co n)} is past its close time {(scow %da close-at.a)}; closing")
               (timer /close/(ta n) now.bowl)
           ==
    ==
  ::  S178, on-load: the sweep, each %open auction's /close, and a
  ::  /verify-retry for each bid still waiting for its /verify answer
  ::  (a duplicate retry is harmless: retry-verify and verified ignore
  ::  a bid already answered)
  ::
  ++  rearm-all
    ^-  (list card)
    =/  l  ~(tap by auctions.s)
    =/  out=(list card)  (rearm /sweep sweep-at)
    |-  ^-  (list card)
    ?~  l  out
    =/  n=@ud  p.i.l
    =/  a=auction  q.i.l
    ?:  =(%open phase.a)  $(l t.l, out (weld out (rearm /close/(ta n) close-at.a)))
    ?.  =(%verifying phase.a)  $(l t.l)
    =/  bs  ~(tap by bids.a)
    |-  ^-  (list card)
    ?~  bs  ^$(l t.l)
    ?.  =(~ valid.q.i.bs)  $(bs t.bs)
    =/  w=wire  /verify-retry/(ta n)/(scot %p p.i.bs)
    $(bs t.bs, out (weld out ~[(timer w (add now.bowl verify-retry))]))
  ::
  ++  verify-card
    |=  [n=@ud who=ship json=@t]
    ^-  card
    (verify-req /verify/(ta n)/(scot %p who) `token.s (rap 3 ~['{"bid":' json '}']))
  ::  POST /verify, with the bearer token when tok is given
  ::
  ++  verify-req
    |=  [=wire tok=(unit @t) body=@t]
    ^-  card
    =/  hed=(list [key=@t value=@t])
      :-  ['content-type' 'application/json']
      ?~(tok ~ ~[['authorization' (cat 3 'Bearer ' u.tok)]])
    =/  =request:http
      [%'POST' (cat 3 relay.s '/verify') hed `(as-octs:mimes:html body)]
    [%pass wire %arvo %i %request request *outbound-config:iris]
  ::  the setup probe: /verify without, then with, the token (empty bid)
  ::
  ++  probe
    ^-  (quip card state-3)
    :_  s(probe [0 0])
    :~  (verify-req /probe/none ~ '{"bid":{}}')
        (verify-req /probe/with `token.s '{"bid":{}}')
    ==
  ::
  ++  class
    |=  who=ship
    ^-  ?(%pay %reserve %never)
    =/  r  (mule |.((mint-class our.bowl now.bowl who)))
    ?:(?=(%| -.r) %never p.r)
  ::  a win not yet paid or defaulted
  ::
  ++  unpaid
    |=  who=ship
    ^-  ?
    %+  lien  ~(val by auctions.s)
    |=  a=auction
    &(=(`who winner.a) ?=(?(%pending %collecting %held) phase.a))
  ::  A13: a bid in an auction not yet cleared (links are one-to-one,
  ::  so one open bid per ship is one per wallet)
  ::
  ++  open-bid
    |=  who=ship
    ^-  ?
    %+  lien  ~(val by auctions.s)
    |=  a=auction
    &(?=(?(%open %verifying) phase.a) (~(has by bids.a) who))
  ::  A5, A11: may this ship bid at all?  ~ if so, else why not
  ::
  ++  eligible
    |=  who=ship
    ^-  (unit tape)
    ::  THE BANNED-BIDDER LIST IS READ FIRST (Mike, 12 December 2026; the
    ::  words, 17 December).  A non-paying winner loses its bidding rights
    ::  PERMANENTLY, so a listed ship is refused whatever else it is, and
    ::  the lookup is a map read on our own state: no chain, no scry, no
    ::  network.  Nothing in this agent takes a ship off the list.
    ::    The refusal is ++barred-text itself, which names no auction and
    ::  no other ship: the bidder is told it may not bid and why, and the
    ::  list is never shown to it.
    =/  b  (bar-why (~(get by bars.s) who))
    ?^  b  b
    =/  rank  (clan:title who)
    ?:  ?=(%pawn rank)  `"comets may not bid"
    ::  kernel spec rule 18: only L1 planets, stars and galaxies bid
    ?:  ?=(%earl rank)  `"moons may not bid"
    =/  c  (class who)
    ?:  ?=(%reserve c)  `"{(scow %p who)} is on L2; only L1 ships may bid"
    ?:  ?=(%never c)  `"{(scow %p who)} is not a verified L1 ship"
    ?:  (unpaid who)  `"{(scow %p who)} has an unpaid win"
    ~
  ::  /most/<per> (Mike, 17 December 2026): what the live bid form shows
  ::  as the bidder types.  Arithmetic over a typed price and nothing
  ::  else -- it reads no bid, names no ship and changes nothing.
  ::
  ++  view-most
    |=  per=@ud
    ^-  most-view
    =/  m  (most-to-pay per)
    [per lot-tokens m reserve-price (lth m reserve-price) (most-text per)]
  ::  A3
  ::
  ++  link
    |=  [wallet=@ux sig=@ux]
    ^-  (quip card state-3)
    =/  who  src.bowl
    =/  n  (~(gut by nonces.s) who 0)
    =/  msg  (link-message who n)
    =/  got  (recover (personal-hash msg) sig)
    ?~  got  (refuse "the link signature does not recover")
    ?.  =(u.got wallet)
      (refuse "the signature is not {(trip (addr wallet))}'s for '{(trip msg)}'")
    =/  other  (~(get by links.s) wallet)
    ::  red-team 15: a listed ship's wallet is barred with it
    =/  wb
      %+  link-bar-why  (~(get by bars.s) who)
      ?~(other ~ `(~(get by bars.s) u.other))
    ?^  wb  (refuse u.wb)
    ?:  &(?=(^ other) !=(u.other who))
      (refuse "that wallet is linked to {(scow %p u.other)}")
    ?:  |((open-bid who) (unpaid who))
      (refuse "{(scow %p who)} has an open bid or an unpaid win")
    =/  old  (~(get by wallets.s) who)
    =?  links.s  ?=(^ old)  (~(del by links.s) u.old)
    :-  ~[(note "linked {(scow %p who)} to {(trip (addr wallet))}")]
    %_  s
      links    (~(put by links.s) wallet who)
      wallets  (~(put by wallets.s) who wallet)
      nonces   (~(put by nonces.s) who +(n))
    ==
  ::  §4.2 a bid
  ::
  ++  bid
    |=  [n=@ud amount=@ud json=@t]
    ^-  (quip card state-3)
    =/  who  src.bowl
    =/  a  (~(get by auctions.s) n)
    ?~  a  (refuse "there is no auction {(a-co:co n)}")
    ?.  ?=(%open phase.u.a)  (refuse "auction {(a-co:co n)} is not open")
    ?.  (lth now.bowl close-at.u.a)  (refuse "auction {(a-co:co n)} has closed")
    =/  why  (eligible who)
    ?^  why  (refuse u.why)
    ?:  (open-bid who)  (refuse "{(scow %p who)} already has an open bid")
    =/  w  (~(get by wallets.s) who)
    ?~  w  (refuse "{(scow %p who)} has no linked wallet")
    ::  Mike, 12 December 2026: the money comes first.  No sealed bid is
    ::  accepted without a confirmed lock of at least the bid amount, and
    ::  once accepted the bid is binding -- no arm takes either back.
    =/  lw  (bid-lock-why (~(get by locks.s) [n who]) u.w amount)
    ?^  lw  (refuse "auction {(a-co:co n)}: {u.lw}")
    ?:  (gth (met 3 json) max-bid-size)  (refuse "the bid is too large")
    =/  p  (parse-bid json)
    ?~  p  (refuse "the bid is not sign-bid output")
    ?.  =(n auction-id.u.p)
      (refuse "the bid is for auction {(a-co:co auction-id.u.p)}")
    ?.  =(u.w payer.u.p)
      (refuse "the bid's payer is not {(scow %p who)}'s linked wallet")
    ?:  =(0 amount)  (refuse "zero amount")
    ?.  =(amount max-price.u.p)  (refuse "amount does not equal the bid's maxPrice")
    ?.  =(deadline.u.a deadline.u.p)
      (refuse "the deadline must be {(a-co:co deadline.u.a)}, as announced")
    ?.  &(=(max-price.u.p permit-value.u.p) =(deadline.u.p permit-deadline.u.p))
      (refuse "the permit must match the bid's maxPrice and deadline")
    =/  fp  (fingerprint n amount json)
    =.  bids.u.a  (~(put by bids.u.a) who [fp amount u.w json ~])
    :-  ~[(note "auction {(a-co:co n)}: bid from {(scow %p who)}, fingerprint {(scow %uv fp)}")]
    s(auctions (~(put by auctions.s) n u.a), log [[n who fp] log.s])
  ::  a lock the watcher saw confirmed on chain (Mike, 12 December 2026).
  ::  The kernel cannot cause a lock and does not pretend to: it checks
  ::  this input, records it, and refuses to count one transaction twice.
  ::
  ++  lock-in
    |=  [n=@ud who=ship tx=@ux wallet=@ux amount=@ud]
    ^-  (quip card state-3)
    =/  a  (~(get by auctions.s) n)
    ?~  a  (refuse "there is no auction {(a-co:co n)}")
    ?.  ?=(%open phase.u.a)
      (refuse "auction {(a-co:co n)} is not open: the lock comes before the bid")
    =/  why
      %:  lock-why
        (~(get by locks.s) [n who])
        (~(get by wallets.s) who)
        wallet
        amount
        (~(has in lock-txs.s) tx)
        (eligible who)
      ==
    ?^  why  (refuse "{(scow %p who)}: {u.why}")
    :-  ~[(note "auction {(a-co:co n)}: {(scow %p who)} locked {(a-co:co amount)}")]
    %_  s
      locks     (~(put by locks.s) [n who] [tx wallet amount now.bowl ~ %held])
      lock-txs  (~(put in lock-txs.s) tx)
    ==
  ::  every live lock of auction n, released IN FULL: what a no-sale does,
  ::  and what our own failure does.  A settled, released or defaulted
  ::  lock is left exactly as it stands.
  ::
  ++  unlock-all
    |=  n=@ud
    ^-  (map [n=@ud who=ship] lock)
    %-  ~(gas by locks.s)
    %+  murn  ~(tap by locks.s)
    |=  [k=[n=@ud who=ship] lk=lock]
    ^-  (unit [[@ud ship] lock])
    ?.  &(=(n.k n) ?=(?(%held %settling) state.lk))  ~
    `[k (at-close lk | 0)]
  ::  §4.1 open (A6, A12)
  ::
  ++  open
    |=  [n=@ud close-at=@da]
    ^-  (quip card state-3)
    ?:  (~(has by auctions.s) n)  (refuse "auction {(a-co:co n)} exists")
    ::  escrow keys lots by auction id; an id it has seen (Part A uses
    ::  1-3) would be refused at %lot-pending after the bidding
    ?:  (lien (lot-ids bowl) |=(k=@ud =(k n)))
      (refuse "escrow already has a lot for auction {(a-co:co n)}; use a higher id")
    ?.  (gth close-at now.bowl)  (refuse "close-at is not in the future")
    =/  dl  (unix (add close-at window))
    ?:  (gth dl (add (unix now.bowl) (mul 7 86.400)))
      (refuse "the bid deadline would be more than 7 days ahead")
    :_  s(auctions (~(put by auctions.s) n [close-at dl %open ~ ~ ~ 0]))
    :~  (timer /close/(ta n) close-at)
        (note "auction {(a-co:co n)} open; closes {(scow %da close-at)}; bid deadline {(a-co:co dl)}")
    ==
  ::  §4.3 close: /verify every bid (A15)
  ::
  ++  close
    |=  n=@ud
    ^-  (quip card state-3)
    =/  a  (~(get by auctions.s) n)
    ?~  a  `s
    ?.  ?=(%open phase.u.a)  `s
    =.  auctions.s  (~(put by auctions.s) n u.a(phase %verifying))
    =/  cn  (loud "auction {(a-co:co n)}: closed; {(a-co:co ~(wyt by bids.u.a))} bid(s) to verify")
    ?:  =(~ bids.u.a)
      =^  cards  s  (finish n)
      [[cn cards] s]
    :_  s
    :-  cn
    %+  turn  ~(tap by bids.u.a)
    |=([who=ship b=^bid] (verify-card n who json.b))
  ::  a /verify answer; ok=~ means the relay did not answer
  ::
  ++  verified
    |=  [n=@ud who=ship ok=(unit ?)]
    ^-  (quip card state-3)
    =/  a  (~(get by auctions.s) n)
    ?~  a  `s
    ?.  ?=(%verifying phase.u.a)  `s
    =/  b  (~(get by bids.u.a) who)
    ?~  b  `s
    ::  unanswered (our failure): retry until the deadline, then no sale;
    ::  no bid is marked invalid.  A real ok:false answer still is.
    ?:  &(?=(~ ok) (gth (unix now.bowl) deadline.u.a))
      (no-sale-end n "the relay did not answer /verify until the bid deadline")
    ?~  ok
      [~[(timer /verify-retry/(ta n)/(scot %p who) (add now.bowl verify-retry))] s]
    =.  bids.u.a  (~(put by bids.u.a) who u.b(valid ok))
    =.  auctions.s  (~(put by auctions.s) n u.a)
    ?:  (lien ~(val by bids.u.a) |=(c=^bid =(~ valid.c)))  `s
    (finish n)
  ::
  ::  /verify answered 401: our token is wrong, never the bidder's fault.
  ::  No bid is marked invalid.  Before the deadline: stay %verifying,
  ::  publish nothing, retry each minute (retry-verify never converts to
  ::  invalid; the first retry after relay-token.sh succeeds).  Past the
  ::  deadline the relay's /verify rejects every bid as late, so close as
  ::  no sale: bids published %no-sale, nothing to escrow, nobody barred.
  ::
  ++  denied
    |=  [n=@ud who=ship]
    ^-  (quip card state-3)
    =/  a  (~(get by auctions.s) n)
    ?~  a  `s
    ?.  ?=(%verifying phase.u.a)  `s
    ?.  (gth (unix now.bowl) deadline.u.a)
      :_  s
      :~  (timer /verify-retry/(ta n)/(scot %p who) (add now.bowl denied-retry))
          (note "auction {(a-co:co n)}: relay refused our token (run relay-token.sh); still verifying")
      ==
    (no-sale-end n "the relay refused our token until the bid deadline")
  ::  our failure at /verify past the deadline: every bid published
  ::  %no-sale (none %invalid), nothing to escrow, nobody barred
  ::
  ++  no-sale-end
    |=  [n=@ud why=tape]
    ^-  (quip card state-3)
    =/  a  (~(got by auctions.s) n)
    =/  pub=(list [who=ship fp=@uv =status])
      (turn ~(tap by bids.a) |=([w=ship b=^bid] [w fp.b %no-sale]))
    :-  ~[(note "auction {(a-co:co n)}: no sale; {why}; every lock released")]
    %_  s
      auctions  (~(put by auctions.s) n a(phase %no-sale, bids ~, published pub))
      locks     (unlock-all n)
    ==
  ::
  ++  retry-verify
    |=  [n=@ud who=ship]
    ^-  (quip card state-3)
    =/  a  (~(get by auctions.s) n)
    ?~  a  `s
    ?.  ?=(%verifying phase.u.a)  `s
    =/  b  (~(get by bids.u.a) who)
    ?~  b  `s
    ?^  valid.u.b  `s
    [~[(verify-card n who json.u.b)] s]
  ::  clear, publish, drop the losing bids (A14), %lot-pending
  ::
  ++  finish
    |=  n=@ud
    ^-  (quip card state-3)
    =/  a  (~(got by auctions.s) n)
    =/  all  ~(tap by bids.a)
    =/  valid=(list [who=ship amount=@ud])
      %+  murn  all
      |=  [who=ship b=^bid]
      ?.  =(`%.y valid.b)  ~
      `[who amount.b]
    =/  win  (clear valid reserve-price)
    =/  pub=(list [who=ship fp=@uv =status])
      %+  turn  all
      |=  [who=ship b=^bid]
      :+  who  fp.b
      ?.  =(`%.y valid.b)  %invalid
      ?~  win  %no-sale
      ?:(=(who who.u.win) %won %lost)
    ?~  win
      :-  ~[(note "auction {(a-co:co n)}: no sale; every lock released")]
      %_  s
        auctions  (~(put by auctions.s) n a(phase %no-sale, bids ~, published pub))
        locks     (unlock-all n)
      ==
    =/  wb  (~(got by bids.a) who.u.win)
    ::  Mike, 12 December 2026: the moment it clears, the winner's lock
    ::  goes to settling at the clearing price -- Vickrey, so at most what
    ::  it bid, and the difference comes back with the rest -- and every
    ::  other lock is released IN FULL.  A loser waits on nobody.
    =.  locks.s
      %-  ~(gas by locks.s)
      %+  murn  all
      |=  [w=ship b=^bid]
      ^-  (unit [[@ud ship] lock])
      =/  lk  (~(get by locks.s) [n w])
      ?~  lk  ~
      `[[n w] (at-close u.lk =(w who.u.win) price.u.win)]
    =.  auctions.s
      %+  ~(put by auctions.s)  n
      %_  a
        phase      %pending
        bids       (my ~[[who.u.win wb]])
        published  pub
        winner     `who.u.win
        price      price.u.win
      ==
    :_  s
    :~  (esc-card /lot-pending/(ta n) [%lot-pending n who.u.win])
        (note "auction {(a-co:co n)}: won by {(scow %p who.u.win)}; %lot-pending sent")
    ==
  ::  escrow answered %lot-pending: hand the winner's bid to %fhlo-collect
  ::
  ++  pending-ack
    |=  [n=@ud err=(unit tang)]
    ^-  (quip card state-3)
    =/  a  (~(get by auctions.s) n)
    ?~  a  `s
    ?.  ?=(%pending phase.u.a)  `s
    ?^  err
      =/  pub  (turn published.u.a |=(p=[who=ship fp=@uv =status] ?.(?=(%won status.p) p p(status %no-sale))))
      :-  ~[(note "auction {(a-co:co n)}: escrow refused %lot-pending; no sale; lock released")]
      %_  s
        auctions  (~(put by auctions.s) n u.a(phase %no-sale, bids ~, published pub, winner ~))
        locks     (unlock-all n)
      ==
    =/  w  (need winner.u.a)
    =/  ca=collect-action  [%collect n json:(~(got by bids.u.a) w) price.u.a deadline.u.a relay.s token.s]
    :_  s(auctions (~(put by auctions.s) n u.a(phase %collecting)))
    ~[[%pass /collect/(ta n) %agent [our.bowl %fhlo-collect] %poke %fhlo-collect-action !>(ca)]]
  ::  %fhlo-collect's result (A11, A16)
  ::
  ++  result
    |=  r=^result
    ^-  (quip card state-3)
    =/  a  (~(get by auctions.s) n.r)
    ?~  a  `s
    ?.  ?=(?(%collecting %held) phase.u.a)  `s
    =/  w  (need winner.u.a)
    ::  %void (our failure): no sale, no bar; only %default bars
    =/  st=status  ?:(?=(%void what.r) %no-sale what.r)
    =/  pub  (turn published.u.a |=(p=[who=ship fp=@uv =status] ?.(=(who.p w) p p(status st))))
    =/  ph=phase  ?:(?=(%void what.r) %no-sale what.r)
    =/  b=auction  u.a(phase ph, published pub)
    =?  bids.b  ?=(?(%paid %default %void) what.r)  ~
    =?  bars.s  ?=(%default what.r)  (~(put by bars.s) w n.r)
    ::  %paid settles the lock; %default forfeits it, and bars w for ever
    ::  (above) while rule 21 sends the lot back to Reserve; %void
    ::  releases it in full, the failure being ours; %held changes nothing.
    =.  locks.s
      =/  lk  (~(get by locks.s) [n.r w])
      ?~  lk  locks.s
      (~(put by locks.s) [n.r w] (at-result u.lk what.r))
    :-  ~[(note "auction {(a-co:co n.r)}: {(trip what.r)}")]
    s(auctions (~(put by auctions.s) n.r b))
  ::  /open (S177): every open auction, lowest number first
  ::
  ++  view-open
    ^-  open-view
    %+  murn  (sort ~(tap by auctions.s) |=([a=[n=@ud *] b=[n=@ud *]] (lth n.a n.b)))
    |=  [n=@ud a=auction]
    ?.  ?=(%open phase.a)  ~
    `[n close-at.a deadline.a]
  ::  /me/<who> (S177): who's own link message, wallet, eligibility, open
  ::  bid and logged fingerprints; no amount
  ::
  ++  view-me
    |=  who=ship
    ^-  me-view
    =/  ob
      %+  skim  ~(tap by auctions.s)
      |=([n=@ud a=auction] &(?=(?(%open %verifying) phase.a) (~(has by bids.a) who)))
    :*  (link-message who (~(gut by nonces.s) who 0))
        (~(get by wallets.s) who)
        (bind (eligible who) crip)
        ?~(ob ~ `p.i.ob)
        (turn (skim log.s |=([n=@ud w=ship *] =(w who))) |=([n=@ud w=ship f=@uv] [n f]))
    ==
  ::  A6: the recurring timer opens the next auction (off by default)
  ::
  ++  next-n
    ^-  @ud
    +((roll ~(tap in ~(key by auctions.s)) max))
  --
::  after every event: a fact on /open, and on each watched /me/<ship>,
::  whose view changed
::
++  publish
  |=  [=bowl:gall old=state-3 new=state-3]
  ^-  (list card)
  =/  a  ~(. au bowl old)
  =/  b  ~(. au bowl new)
  =/  ov  view-open:b
  =/  mes=(list ship)
    %~  tap  in
    %-  silt
    %+  murn  ~(val by sup.bowl)
    |=([* p=path] ?.(?=([%me @ ~] p) ~ (slaw %p i.t.p)))
  %+  weld
    ^-  (list card)
    ?:(=(view-open:a ov) ~ ~[[%give %fact ~[/open] %noun !>(ov)]])
  ^-  (list card)
  %+  murn  mes
  |=  w=ship
  ^-  (unit card)
  =/  v  (view-me:b w)
  ?:  =(v (view-me:a w))  ~
  `[%give %fact ~[/me/(scot %p w)] %noun !>(v)]
--
::
=|  state-3
=*  state  -
^-  agent:gall
|_  =bowl:gall
+*  this  .
    def   ~(. (default-agent this %|) bowl)
    ac    ~(. au bowl state)
::
++  on-init
  ^-  (quip card _this)
  :-  (rearm:ac /sweep sweep-at:ac)
  this(relay.state 'http://127.0.0.1:8547')
::
++  on-save  !>(state)
::  S178: re-arm every timer after the state is in place
::
++  on-load
  |=  old=vase
  ^-  (quip card _this)
  =/  ver  !<($%(state-0 state-1 state-2 state-3) old)
  =.  state
    ?-    -.ver
        %3  ver
    ::  state-2 -> state-3: no locks yet (Mike, 12 December 2026)
        %2
      :*  %3  links.ver  wallets.ver  nonces.ver  auctions.ver  log.ver
          bars.ver  spacing.ver  relay.ver  token.ver  probe.ver  ~  ~
      ==
    ::  state-1 -> state-3: moons-bid is dropped (rule 18)
        %1
      :*  %3  links.ver  wallets.ver  nonces.ver  auctions.ver  log.ver
          bars.ver  spacing.ver  relay.ver  token.ver  probe.ver  ~  ~
      ==
    ::  state-0 -> state-3: no token yet (relay-token.sh sets it), no probe
        %0
      :*  %3  links.ver  wallets.ver  nonces.ver  auctions.ver  log.ver
          bars.ver  spacing.ver  relay.ver  ''  [0 0]  ~  ~
      ==
    ==
  [~(rearm-all au bowl state) this]
::
++  on-poke
  |=  [=mark =vase]
  ^-  (quip card _this)
  =/  old  state
  =-  [(weld -.- (publish bowl old !<(state-3 on-save:+.-))) +.-]
  ^-  (quip card _this)
  ?+    mark  (on-poke:def mark vase)
      %fhlo-auction-action
    =/  a  !<(action vase)
    =^  cards  state
      ?-  -.a
        %link  (link:ac +.a)
        %bid   (bid:ac +.a)
      ==
    [cards this]
  ::
      %fhlo-auction-admin
    ?>  =(src.bowl our.bowl)
    =/  a  !<(admin vase)
    ?-    -.a
        %open
      =^  cards  state  (open:ac +.a)
      [cards this]
    ::
        %close
      =^  cards  state  (close:ac n.a)
      [cards this]
    ::
      %spacing    `this(spacing.state s.a)
      %relay      `this(relay.state url.a)
    ::
        %relay-token
      ?<  =('' t.a)
      `this(token.state t.a)
    ::
        %probe-auth
      =^  cards  state  probe:ac
      [cards this]
    ::  a confirmed USDC lock.  There is no %clear-bar any more: a bar is
    ::  permanent, so nothing in the agent lifts one.
    ::
        %lock
      =^  cards  state  (lock-in:ac +.a)
      [cards this]
    ==
  ::
      %fhlo-auction-result
    ?>  =(src.bowl our.bowl)
    =^  cards  state  (result:ac !<(result vase))
    [cards this]
  ==
::
++  on-agent
  |=  [=wire =sign:agent:gall]
  ^-  (quip card _this)
  =/  old  state
  =-  [(weld -.- (publish bowl old !<(state-3 on-save:+.-))) +.-]
  ^-  (quip card _this)
  ?+    wire  (on-agent:def wire sign)
      [%lot-pending @ ~]
    ?.  ?=(%poke-ack -.sign)  `this
    =^  cards  state  (pending-ack:ac (slav %ud i.t.wire) p.sign)
    [cards this]
  ::
      [%collect @ ~]
    ?.  ?=(%poke-ack -.sign)  `this
    ?~  p.sign  `this
    %-  (slog leaf+"%fhlo-auction: %fhlo-collect refused auction {(trip i.t.wire)}" u.p.sign)
    `this
  ==
::
++  on-arvo
  |=  [=wire sign=sign-arvo]
  ^-  (quip card _this)
  =/  old  state
  =-  [(weld -.- (publish bowl old !<(state-3 on-save:+.-))) +.-]
  ^-  (quip card _this)
  ?+    wire  (on-arvo:def wire sign)
      [%note ~]  `this
  ::
      [%sweep ~]  [sweep:ac this]
  ::
      [%close @ ~]
    =/  n  (slav %ud i.t.wire)
    =/  sp  spacing.state
    =/  was  (~(get by auctions.state) n)
    =^  cards  state  (close:ac n)
    ::  S178: a /close wake for an auction already closed (by admin, the
    ::  sweep or a duplicate timer) does nothing, nor opens the next one
    ?.  &(?=(^ was) ?=(%open phase.u.was))  [cards this]
    ?~  sp  [cards this]
    ::  recurring: open the next one, closing one spacing from now
    =/  r  (mule |.((open:ac next-n:ac (add now.bowl u.sp))))
    ?:  ?=(%| -.r)  [cards this]
    =.  state  +.p.r
    [(weld cards -.p.r) this]
  ::
      [%probe ?(%none %with) ~]
    ?.  ?=([%iris %http-response *] sign)  `this
    =/  res  client-response.sign
    =/  code=@ud  ?.(?=(%finished -.res) 1 status-code.response-header.res)
    ?:  ?=(%none i.t.wire)  `this(none.probe.state code)
    `this(with.probe.state code)
  ::
      [%verify-retry @ @ ~]
    =^  cards  state  (retry-verify:ac (slav %ud i.t.wire) (slav %p i.t.t.wire))
    [cards this]
  ::
      [%verify @ @ ~]
    =/  n    (slav %ud i.t.wire)
    =/  who  (slav %p i.t.t.wire)
    ?.  ?=([%iris %http-response *] sign)  `this
    =/  res  client-response.sign
    ?:  &(?=(%finished -.res) =(401 status-code.response-header.res))
      =^  cards  state  (denied:ac n who)
      [cards this]
    =/  ok=(unit ?)
      ?.  ?=(%finished -.res)  ~
      ?.  =(200 status-code.response-header.res)  ~
      ?~  full-file.res  ~
      =/  j  (de:json:html q.data.u.full-file.res)
      ?.  ?=([~ %o *] j)  ~
      =/  v  (~(get by p.u.j) 'ok')
      ?.  ?=([~ %b *] v)  ~
      `p.u.v
    =^  cards  state  (verified:ac n who ok)
    [cards this]
  ==
::
++  on-peek
  |=  =path
  ^-  (unit (unit cage))
  ?+    path  (on-peek:def path)
  ::  open auctions: [n close-at deadline]
      [%x %open ~]
    =/  l=(list [n=@ud close-at=@da deadline=@ud])
      %+  murn  ~(tap by auctions.state)
      |=  [n=@ud a=auction]
      ?.  ?=(%open phase.a)  ~
      `[n close-at.a deadline.a]
    ``noun+!>(l)
  ::
      [%x %phase @ ~]
    =/  a  (~(get by auctions.state) (slav %ud i.t.t.path))
    ?~  a  [~ ~]
    ``noun+!>(phase.u.a)
  ::  §4.3 after close: bidders, fingerprints and statuses only
      [%x %published @ ~]
    =/  a  (~(get by auctions.state) (slav %ud i.t.t.path))
    ?~  a  [~ ~]
    ``noun+!>(`(list [ship @uv status])`published.u.a)
  ::
      [%x %next-id ~]
    ``noun+!>(+((roll (weld ~(tap in ~(key by auctions.state)) (lot-ids bowl)) max)))
      [%x %ids ~]       ``noun+!>(`(list @ud)`(sort ~(tap in ~(key by auctions.state)) lth))
      [%x %log ~]       ``noun+!>(log.state)
  ::  the banned-bidder list: OUR OWN read.  Gall answers +on-peek for
  ::  our ship alone, so no bidder reaches this path; what a refused
  ::  bidder gets is ++barred-text, which names no auction.
      [%x %bars ~]      ``noun+!>(bars.state)
  ::  what a bid of `per` a token would cost at most -- the live bid
  ::  form's read, as the bidder types.  `per` is tUSD base units, 6 dp:
  ::  0.05 a token is 50.000.
      [%x %most @ ~]
    ``noun+!>((view-most:ac (slav %ud i.t.t.path)))
  ::  the locks are chain facts, so they are public, unlike a sealed amount
      [%x %locks ~]     ``noun+!>(`(list [[@ud ship] lock])`~(tap by locks.state))
      [%x %lock @ @ ~]
    =/  n    (slav %ud i.t.t.path)
    =/  who  (slav %p i.t.t.t.path)
    ``noun+!>(`(unit lock)`(~(get by locks.state) [n who]))
      [%x %flags ~]     ``noun+!>([spacing.state relay.state])
  ::  the auth probe's HTTP codes [no-token with-token]; never the token
      [%x %probe ~]     ``noun+!>(probe.state)
      [%x %wallet @ ~]  ``noun+!>((~(get by wallets.state) (slav %p i.t.t.path)))
      [%x %eligible @ ~]
    =/  w  (eligible:ac (slav %p i.t.t.path))
    ``noun+!>(`(unit @t)`(bind w crip))
  ::  as text, for bid.sh and link.sh (click reads a tape)
      [%x %text %deadline @ ~]
    =/  a  (~(get by auctions.state) (slav %ud i.t.t.t.path))
    ?~  a  [~ ~]
    ``noun+!>((crip (a-co:co deadline.u.a)))
  ::
      [%x %text %phase @ ~]
    =/  a  (~(get by auctions.state) (slav %ud i.t.t.t.path))
    ``noun+!>(`@t`?~(a 'none' phase.u.a))
  ::
      [%x %text %most @ ~]
    ``noun+!>((most-text (slav %ud i.t.t.t.path)))
  ::
      [%x %text %link-message @ ~]
    =/  who  (slav %p i.t.t.t.path)
    ``noun+!>((link-message who (~(gut by nonces.state) who 0)))
  ::
      [%x %text %fp @ @ ~]
    =/  n    (slav %ud i.t.t.t.path)
    =/  who  (slav %p i.t.t.t.t.path)
    =/  hit  (skim log.state |=([m=@ud w=ship *] &(=(m n) =(w who))))
    ``noun+!>(?~(hit '' (scot %uv fp.i.hit)))
  ==
::
::  S177: /open for anyone; /me/<ship> only for that ship (src)
::
++  on-watch
  |=  =path
  ^-  (quip card _this)
  ?+    path  (on-watch:def path)
      [%open ~]  :_(this ~[[%give %fact ~ %noun !>(view-open:ac)]])
      [%me @ ~]
    =/  who  (slav %p i.t.path)
    ?.  =(who src.bowl)
      (refuse "{(scow %p src.bowl)} may not watch /me/{(scow %p who)}")
    :_(this ~[[%give %fact ~ %noun !>((view-me:ac who))]])
  ==
++  on-leave  on-leave:def
++  on-fail   on-fail:def
--
