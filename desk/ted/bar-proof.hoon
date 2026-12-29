::  ted/bar-proof: the WRITE half of the banned-bidder list, end to end,
::  on one fake ship with a stub relay (proof/banned-bidders-20261217.txt
::  section 5 says what it takes; this is that rig's thread).
::
::    A winner who does not pay is listed, and its next bid is refused in
::    Mike's words.  Only ++result writes a bar, so the whole road is run:
::    link a wallet (a THROWAWAY key, made by tools/bar-rig.sh in /tmp for
::    this run only and never written into a repo), a lock, a sealed bid,
::    close, /verify (stub: ok), clear, %lot-pending, /collect (stub: 400,
::    every time) until the bid deadline passes, %default, the bar.
::
::    -fhlo!bar-proof [%start relay=@t key=@ux]   link, open, lock, bid
::    -fhlo!bar-proof [%after n=@ud]              (after the deadline) judge
::
::  Our ship bids in its own auction: a galaxy is a %pay class, so no
::  Azimuth read is needed.  Each mode prints PASS/FAIL lines and one
::  verdict, ALL PASS or SOME FAILED.
::
/-  spider, esc=fhlo-escrow, *fhlo-auction
/+  *strandio, *fhlo-auction, fe=fhlo-escrow
=,  strand=strand:spider
|%
+$  arg
  $%  [%start relay=@t key=@ux]
      [%after n=@ud]
  ==
++  amount  ^~((mul 2 reserve-price))         ::  above the reserve, so it clears
++  sc
  |*  [=mold app=term pax=path]
  =/  m  (strand ,mold)
  ^-  form:m
  ;<  =bowl:spider  bind:m  get-bowl
  %-  pure:m
  .^(mold %gx (weld /(scot %p our.bowl)/[app]/(scot %da now.bowl) (snoc `path`pax %noun)))
++  try
  |=  [=dude:gall =cage]
  =/  m  (strand ,(unit tang))
  ^-  form:m
  ;<  our=@p  bind:m  get-our
  ;<  ~  bind:m  (send-raw-card %pass /bar %agent [our dude] %poke cage)
  ^-  form:m
  |=  tin=strand-input:strand
  ?+  in.tin  `[%skip ~]
      ~  `[%wait ~]
      [~ %agent * %poke-ack *]
    ?.  =(/bar wire.u.in.tin)  `[%skip ~]
    `[%done p.sign.u.in.tin]
  ==
++  adm   |=(a=admin (try %fhlo-auction %fhlo-auction-admin !>(a)))
++  act   |=(a=action (try %fhlo-auction %fhlo-auction-action !>(a)))
++  line  |=([name=tape ok=? why=tape] `tape`?:(ok "PASS  {name}" "FAIL  {name}: {why}"))
++  said
  |=  r=(unit tang)
  ^-  tape
  ?~  r  "accepted"
  (zing (turn u.r |=(t=tank ~(ram re t))))
::  0x and exactly 40 hex digits: the bid's payer, as sign-bid writes it
++  hex40
  |=  a=@ux
  ^-  tape
  =/  t  ((x-co:co 40) a)
  "0x{t}"
::  sign-bid's shape; the stub relay checks nothing in it, the agent
::  checks the payer, the auction, maxPrice, deadline and the permit
++  bid-json
  |=  [n=@ud wallet=@ux dl=@t]
  ^-  @t
  =/  a  (a-co:co amount)
  =/  d  (trip dl)
  %-  crip
  ;:  weld
    "\{\"auctionId\":\"{(a-co:co n)}\",\"payer\":\"{(hex40 wallet)}\","
    "\"maxPrice\":\"{a}\",\"deadline\":\"{d}\",\"bidSignature\":\"0x11\","
    "\"permit\":\{\"value\":\"{a}\",\"deadline\":\"{d}\",\"v\":27,"
    "\"r\":\"0x22\",\"s\":\"0x33\"}}"
  ==
::  open auction n (closing in a minute), lock for our wallet, and bid
++  open-lock-bid
  |=  [n=@ud wallet=@ux]
  =/  m  (strand ,[o=(unit tang) l=(unit tang) b=(unit tang)])
  ^-  form:m
  ;<  now=@da  bind:m  get-time
  ;<  our=@p  bind:m  get-our
  ;<  o=(unit tang)  bind:m  (adm [%open n (add now ~m1)])
  ;<  dl=@t  bind:m  (sc @t %fhlo-auction /text/deadline/(scot %ud n))
  ;<  l=(unit tang)  bind:m  (adm [%lock n our (add 0xb0b n) wallet amount])
  ;<  b=(unit tang)  bind:m  (act [%bid n amount (bid-json n wallet dl)])
  (pure:m [o l b])
--
^-  thread:spider
|=  arg=vase
=/  m  (strand ,vase)
^-  form:m
=/  a  ;;(^arg +.q.arg)
;<  our=@p  bind:m  get-our
=/  report
  |=  out=wall
  =/  n  (strand ,vase)
  ^-  form:n
  =/  good  (levy out |=(l=tape !=("FAIL" (scag 4 l))))
  %-  (slog (turn (snoc out ?:(good "ALL PASS" "SOME FAILED")) |=(l=tape leaf+l)))
  (pure:n !>(good))
?-    -.a
    %start
  =/  wallet=@ux  (key-address:fe key.a)
  ::  the ledger takes the auction's lots: our holds %auction, %auction-pay
  ;<  r0=(unit tang)  bind:m
    %^  try  %fhlo-escrow  %fhlo-escrow-admin
    !>(`admin:esc`[%allow our (silt `(list role:esc)`~[%auction %auction-pay])])
  ;<  r1=(unit tang)  bind:m  (adm [%relay relay.a])
  ;<  r2=(unit tang)  bind:m  (adm [%relay-token 'stub-token'])
  ::  the link: the wallet's personal_sign over the agent's own message
  ;<  msg=@t  bind:m  (sc @t %fhlo-auction /text/link-message/(scot %p our))
  =/  rs=receipt-sig:esc  (sign-digest:fe key.a (personal-hash msg))
  =/  sig=@ux  (can 3 ~[[1 v.rs] [32 s.rs] [32 r.rs]])
  ;<  r3=(unit tang)  bind:m  (act [%link wallet sig])
  ;<  w=(unit @ux)  bind:m  (sc (unit @ux) %fhlo-auction /wallet/(scot %p our))
  ;<  n=@ud  bind:m  (sc @ud %fhlo-auction /next-id)
  ;<  olb=[o=(unit tang) l=(unit tang) b=(unit tang)]  bind:m  (open-lock-bid n wallet)
  ;<  ph=@t  bind:m  (sc @t %fhlo-auction /text/phase/(scot %ud n))
  ;<  dl=@t  bind:m  (sc @t %fhlo-auction /text/deadline/(scot %ud n))
  %-  report
  :~  (line "the ledger gives our %auction and %auction-pay" ?=(~ r0) (said r0))
      (line "the relay and its token are set" &(?=(~ r1) ?=(~ r2)) "{(said r1)} {(said r2)}")
      (line "our links the throwaway wallet by its own signature" ?=(~ r3) (said r3))
      (line "the agent holds that wallet for our" =(w `wallet) "{<w>}")
      (line "auction {(a-co:co n)} opens, closing in a minute" ?=(~ o.olb) (said o.olb))
      (line "the lock is recorded" ?=(~ l.olb) (said l.olb))
      (line "our's sealed bid is taken" ?=(~ b.olb) (said b.olb))
      "AUCTION {(a-co:co n)} DEADLINE {(trip dl)} PHASE {(trip ph)}"
  ==
::
    %after
  ;<  ph=@t  bind:m  (sc @t %fhlo-auction /text/phase/(scot %ud n.a))
  ;<  bars=(map ship @ud)  bind:m  (sc (map ship @ud) %fhlo-auction /bars)
  ;<  el=(unit @t)  bind:m  (sc (unit @t) %fhlo-auction /eligible/(scot %p our))
  ;<  w=(unit @ux)  bind:m  (sc (unit @ux) %fhlo-auction /wallet/(scot %p our))
  =/  wallet=@ux  (fall w 0x0)
  ::  the next auction: open and lock go through (the watcher's word is
  ::  not the bidder's); the bid itself is refused in Mike's words
  ;<  n2=@ud  bind:m  (sc @ud %fhlo-auction /next-id)
  ;<  olb=[o=(unit tang) l=(unit tang) b=(unit tang)]  bind:m  (open-lock-bid n2 wallet)
  =/  why  (said b.olb)
  %-  report
  :~  "auction {(a-co:co n.a)} phase: {(trip ph)}; bars: {<bars>}"
      (line "auction {(a-co:co n.a)} ended in default" =('default' ph) (trip ph))
      (line "++result listed our, for auction {(a-co:co n.a)}" =(`n.a (~(get by bars) our)) "{<bars>}")
      (line "/x/eligible gives our the bar's words" =(el `(crip barred-text)) "{<el>}")
      (line "our's next bid, in auction {(a-co:co n2)}, is refused" ?=(^ b.olb) why)
      (line "and the refusal is Mike's sentence" ?=(^ (find barred-text why)) why)
      (line "the refusal names no auction and no list" =(~ (find "auction {(a-co:co n.a)}" why)) why)
  ==
==
