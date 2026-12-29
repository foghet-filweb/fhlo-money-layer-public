::  ted/auction-proof: Stage 3 checks E1–E8 (PIECE5-DESIGN-REV2.md §6)
::
::    NOT RE-RUN SINCE THE KERNEL SPEC (12 December 2026).  E2 and E5
::    used ~binzod, a MOON, as the second bidder, and rule 18 now refuses
::    every moon's bid outright, so as written they log one bid, not two.
::    Before this proof is run again they need a second L1 bidder.  It was
::    closed by Mike on 10 December against real ships; it is not a rig.
::
::    Runs on the escrow ship in two phases per check, because the bids
::    must come from the bidders' own ships (bid.sh, Mike's lines):
::      [%open %eN]      opens the next auction (closing in an hour, E5 in
::                       5 minutes; the check closes it by admin poke), prints the exact
::                       bid lines and the check line
::      [%check %eN n]   closes auction n, waits for the outcome, prints
::                       PASS or FAIL for each part of EN
::      [%e6 ~]          after the others: published vs log, no amounts
::      [%bars ~s]       prints the bars and ~s's eligibility.  A bar is
::                       PERMANENT (Mike, 12 December 2026): no poke, in
::                       a sandbox or out of one, lifts one
::      [%most 50.000]   the live bid form's read: a price per token in
::                       tUSD base units, the ceiling it buys, and the
::                       words the form prints.  Reads only, needs no
::                       auction and no bidder, so it runs on any ship
::    E5 waits for the bid deadline (close + 10 min) plus 5 minutes.
::
/-  spider, esc=fhlo-escrow, *fhlo-auction
/+  *strandio, *fhlo-auction, naive
=,  strand=strand:spider
|%
+$  arg
  $%  [%open e=@tas]
      [%check e=@tas n=@ud]
      [%e6 ~]
      [%bars who=ship]
      [%most per=@ud]
  ==
+$  res   [ok=? why=tape]
+$  pub   (list [who=ship fp=@uv =status])
+$  flg   [(unit @dr) @t]
+$  jb    [job-phase (unit @ux) @t]
+$  lg    (list [n=@ud who=ship fp=@uv])
++  lot     ^~((mul 6.162 (pow 10 18)))
++  usd     |=(n=@ud (mul n 1.000.000))
++  bid-sh  "bash /path/to/home/earlier-sandbox/scripts/bid.sh"
++  amounts                                 ::  every amount the checks use
  ^-  (list @ud)
  :~  (usd 600)  (usd 450)  (usd 500)  (usd 200)
      (usd 2.000.000)  (usd 1.500.000)  reserve-price
  ==
++  pass  `res`[& ~]
++  fail  |=(why=tape `res`[| why])
++  line  |=([name=tape r=res] `tape`?:(ok.r "PASS  {name}" "FAIL  {name}: {why.r}"))
++  is    |=([ok=? why=tape] `res`?:(ok pass (fail why)))
::
++  pre
  |=  [=bowl:spider app=term]
  ^-  path
  /(scot %p our.bowl)/[app]/(scot %da now.bowl)
::  a %gx scry of app at pax (pax without the mark)
++  sc
  |*  [=mold app=term pax=path]
  =/  m  (strand ,mold)
  ^-  form:m
  ;<  =bowl:spider  bind:m  get-bowl
  (pure:m .^(mold %gx (weld (pre bowl app) (snoc `path`pax %noun))))
::
++  admin-poke
  |=  a=admin
  =/  m  (strand ,(unit tang))
  ^-  form:m
  ;<  our=@p  bind:m  get-our
  ;<  ~  bind:m
    (send-raw-card %pass /proof %agent [our %fhlo-auction] %poke %fhlo-auction-admin !>(a))
  ^-  form:m
  |=  tin=strand-input:strand
  ?+  in.tin  `[%skip ~]
      ~  `[%wait ~]
      [~ %agent * %poke-ack *]
    ?.  =(/proof wire.u.in.tin)  `[%skip ~]
    `[%done p.sign.u.in.tin]
  ==
::  wait for auction n to reach an end phase
::
++  settle
  |=  [n=@ud limit=@dr]
  =/  m  (strand ,phase)
  ^-  form:m
  ;<  start=@da  bind:m  get-time
  |-
  ;<  p=phase  bind:m  (sc phase %fhlo-auction /phase/(scot %ud n))
  ?:  ?=(?(%paid %default %held %no-sale) p)  (pure:m p)
  ;<  now=@da  bind:m  get-time
  ?:  (gth now (add start limit))  (pure:m p)
  ;<  ~  bind:m  (sleep ~s15)
  $
::  escrow journal entries of a kind for auction n
::
++  entries
  |=  [kind=@tas n=@ud]
  =/  m  (strand ,(list entry:esc))
  ^-  form:m
  ;<  es=(list entry:esc)  bind:m  (sc (list entry:esc) %fhlo-escrow /journal/(scot %ud 100.000))
  (pure:m (skim es |=(e=entry:esc &(=(kind kind.e) =((scot %ud n) key.e)))))
::
++  invariants
  =/  m  (strand ,res)
  ^-  form:m
  ;<  t=totals:esc  bind:m  (sc totals:esc %fhlo-escrow /totals)
  (pure:m (is &(i1.t i2.t i3.t) "I1 {<i1.t>} I2 {<i2.t>} I3 {<i3.t>}"))
::  the collected price from the relay's /receipt for auction n's tx
::
++  receipt-price
  |=  n=@ud
  =/  m  (strand ,(each @ud tape))
  ^-  form:m
  ;<  j=(unit jb)  bind:m  (sc (unit jb) %fhlo-collect /job/(scot %ud n))
  ?~  j  (pure:m |+"no collection job (escrow refused %lot-pending?)")
  =/  tx  +<.u.j
  ?~  tx  (pure:m |+"no tx recorded")
  ;<  f=flg  bind:m  (sc flg %fhlo-auction /flags)
  ;<  ~  bind:m  (send-request [%'GET' (rap 3 ~[+.f '/receipt/' (hex-64 u.tx)]) ~ ~])
  ;<  r=(unit client-response:iris)  bind:m  take-maybe-response
  ?.  ?=([~ %finished * ^] r)  (pure:m |+"the relay did not answer /receipt")
  =/  b  (de:json:html q.data.u.full-file.u.r)
  ?.  ?=([~ %o *] b)  (pure:m |+"bad /receipt body")
  ?.  =(`[%s 'success'] (~(get by p.u.b) 'status'))  (pure:m |+"receipt is not success")
  =/  ev  (~(get by p.u.b) 'collectedEvent')
  ?.  ?=([~ %o *] ev)  (pure:m |+"no Collected event")
  =/  pr  (~(get by p.u.ev) 'price')
  ?.  ?=([~ %s *] pr)  (pure:m |+"no price in the event")
  =/  v  (dec-to p.u.pr)
  ?~  v  (pure:m |+"bad price")
  (pure:m &+u.v)
::
++  published
  |=  n=@ud
  =/  m  (strand ,pub)
  ^-  form:m
  (sc pub %fhlo-auction /published/(scot %ud n))
::
++  log-for
  |=  n=@ud
  =/  m  (strand ,(list [who=ship fp=@uv]))
  ^-  form:m
  ;<  l=lg  bind:m  (sc lg %fhlo-auction /log)
  (pure:m (turn (skim l |=([k=@ud *] =(k n))) |=([k=@ud w=ship f=@uv] [w f])))
::
++  eligible
  |=  who=ship
  =/  m  (strand ,(unit @t))
  ^-  form:m
  (sc (unit @t) %fhlo-auction /eligible/(scot %p who))
::  E1: a point our %azimuth knows to be on L2 (stars, then planets)
::
++  find-l2
  =/  m  (strand ,(unit ship))
  ^-  form:m
  ;<  =bowl:spider  bind:m  get-bowl
  =/  l2
    |=  p=ship
    ^-  ?
    =/  u  .^((unit point:naive) %gx (weld (pre bowl %azimuth) /point/(scot %p p)/noun))
    ?~(u %.n ?=(%l2 dominion.u.u))
  =/  s  (skim (gulf 256 4.351) l2)
  ?^  s  (pure:m `i.s)
  =/  i  0
  |-
  ?:  (gte i 16.384)  (pure:m ~)
  =/  p=ship  (add (add 256 (mod i 64)) (mul 65.536 +((div i 64))))
  ?:  (l2 p)  (pure:m `p)
  $(i +(i))
::  common end-state checks for a sale that was collected
::
++  sold
  |=  [n=@ud ph=phase p=pub want=@ud]
  =/  m  (strand ,wall)
  ^-  form:m
  =/  w  (skim p |=([* * s=status] ?=(%paid s)))
  ;<  lp=(list entry:esc)  bind:m  (entries %lot-paid n)
  ;<  pr=(each @ud tape)  bind:m  (receipt-price n)
  ;<  inv=res  bind:m  invariants
  =/  who  ?~(w ~zod who.i.w)
  =/  legs-ok
    ?&  ?=([* ~] lp)
        =(legs.i.lp ~[[`[%reserve ~] [%player who] lot]])
    ==
  %-  pure:m
  :~  (line "phase paid" (is ?=(%paid ph) "phase {<ph>}"))
      (line "one winner, published %paid" (is ?=([* ~] w) "{<p>}"))
      %+  line  "price on chain {(a-co:co want)} base units (relay /receipt Collected event)"
      ?:  ?=(%| -.pr)  (fail p.pr)
      (is =(want p.pr) "got {(a-co:co p.pr)}")
      (line "escrow %lot-paid: Reserve -6,162 FHLO, winner +6,162" (is legs-ok "{<lp>}"))
      (line "I1-I3 hold" inv)
  ==
::
++  check
  |=  [e=@tas n=@ud]
  =/  m  (strand ,wall)
  ^-  form:m
  ;<  c=(unit tang)  bind:m  (admin-poke [%close n])
  ;<  ph=phase  bind:m  (settle n ?:(?=(%e5 e) ~m30 ~m20))
  ;<  p=pub  bind:m  (published n)
  ;<  lg=(list [who=ship fp=@uv])  bind:m  (log-for n)
  ;<  lpend=(list entry:esc)  bind:m  (entries %lot-pending n)
  ;<  inv=res  bind:m  invariants
  =/  sts  (turn p |=([* * s=status] s))
  ::  the bids each check expects in the log: a refused bid can't pass
  =/  want=@ud
    ?+  e  0
      ?(%e3 %e4 %e7)  1
      ?(%e2 %e5)      2
    ==
  =/  count=tape
    %+  line  "bids logged for auction {(a-co:co n)}: want {(a-co:co want)}"
    (is =(want (lent lg)) "got {(a-co:co (lent lg))}: {<lg>}")
  ;<  body=wall  bind:m
  ?+    e  (pure:m ~["FAIL  no check for {(trip e)}"])
      %e1
    ;<  l2=(unit ship)  bind:m  find-l2
    ;<  g=(unit @t)  bind:m  ?~(l2 (pure:(strand ,(unit @t)) ~) (eligible u.l2))
    %-  pure:m
    :~  (line "moon bid refused: moons never bid (rule 18), no bid logged" (is =(~ lg) "{<lg>}"))
        %+  line  "L2 point refused by the class gate"
        ?~  l2  (fail "our %azimuth knows no L2 point")
        (is &(?=(^ g) ?=(^ (find "on L2" (trip u.g)))) "{<u.l2>}: {<g>}")
        (line "no sale" (is ?=(%no-sale ph) "phase {<ph>}"))
    ==
  ::
      %e2
    ;<  w=wall  bind:m  (sold n ph p (usd 450))
    %-  pure:m
    :-  (line "two bids, one %lost" (is =(2 (lent p)) "{<p>}"))
    w
  ::
      %e3
    (sold n ph p reserve-price)
  ::
      %e4
    %-  pure:m
    :~  (line "no sale" (is ?=(%no-sale ph) "phase {<ph>}"))
        (line "the one bid published %no-sale" (is ?=([%no-sale ~] sts) "{<p>}"))
        (line "no %lot-pending: Reserve unchanged" (is =(~ lpend) "{<lpend>}"))
        (line "I1-I3 hold" inv)
    ==
  ::
      %e5
    =/  w  (skim p |=([* * s=status] ?=(%default s)))
    ;<  ld=(list entry:esc)  bind:m  (entries %lot-default n)
    ;<  lp=(list entry:esc)  bind:m  (entries %lot-paid n)
    ;<  bars=(map ship @ud)  bind:m  (sc (map ship @ud) %fhlo-auction /bars)
    =/  who  ?~(w ~zod who.i.w)
    ;<  g=(unit @t)  bind:m  (eligible who)
    %-  pure:m
    :~  (line "phase default (after the deadline)" (is ?=(%default ph) "phase {<ph>}"))
        (line "winner published %default" (is ?=([* ~] w) "{<p>}"))
        (line "escrow %lot-default; no %lot-paid; lot stays in Reserve" (is &(?=([* ~] ld) =(~ lp)) "{<ld>} {<lp>}"))
        (line "winner barred" (is =(`n (~(get by bars) who)) "{<bars>}"))
        (line "winner's next bid refused" (is ?=(^ g) "eligible"))
        (line "I1-I3 hold" inv)
    ==
  ::
      %e7
    %-  pure:m
    :~  (line "tampered bid published %invalid" (is &(?=([* ~] p) ?=(%invalid status.i.p)) "{<p>}"))
        (line "no sale" (is ?=(%no-sale ph) "phase {<ph>}"))
        (line "no %lot-pending" (is =(~ lpend) "{<lpend>}"))
    ==
  ::
      %e8
    %-  pure:m
    :~  (line "wrong-deadline bid refused at bid time (none logged)" (is =(~ lg) "{<lg>}"))
        (line "no sale" (is ?=(%no-sale ph) "phase {<ph>}"))
    ==
  ==
  (pure:m [count body])
::  E6: every closed auction publishes only bidders, fingerprints and
::  statuses; each fingerprint matches the log (bid.sh matched each one
::  against the bidder's own value at bid time); no amount in any scry
::
++  e6
  =/  m  (strand ,wall)
  ^-  form:m
  ;<  ids=(list @ud)  bind:m  (sc (list @ud) %fhlo-auction /ids)
  ;<  =bowl:spider  bind:m  get-bowl
  =/  ga  |=(pax=path .^(* %gx (weld (pre bowl %fhlo-auction) (snoc `path`pax %noun))))
  =/  gc  |=(pax=path .^(* %gx (weld (pre bowl %fhlo-collect) (snoc `path`pax %noun))))
  =/  closed
    %+  skim  ids
    |=  n=@ud
    !?=(?(%open %verifying) ;;(phase (ga /phase/(scot %ud n))))
  =/  fps-ok
    %+  levy  closed
    |=  n=@ud
    =/  p  ;;(pub (ga /published/(scot %ud n)))
    =/  l  ;;(lg (ga /log))
    =/  ln  (silt (turn (skim l |=([k=@ud *] =(k n))) |=([k=@ud w=ship f=@uv] [w f])))
    =(ln (silt (turn p |=([w=ship f=@uv *] [w f]))))
  =/  top=(list *)
    :~  (ga /open)  (ga /log)  (ga /bars)  (ga /flags)  (ga /ids)  (gc /jobs)
    ==
  =/  per=(list *)
    %-  zing
    %+  turn  ids
    |=  n=@ud
    ^-  (list *)
    =/  t  (scot %ud n)
    :~  (ga /phase/[t])  (ga /published/[t])  (ga /text/deadline/[t])
    ==
  =/  nouns=(list *)  (weld top per)
  =/  atoms
    |=  a=*
    ^-  (set @)
    =|  s=(set @)
    |-
    ?@  a  (~(put in s) a)
    $(a +.a, s $(a -.a))
  =/  all=(set @)  (roll (turn nouns atoms) |=([x=(set @) acc=(set @)] (~(uni in acc) x)))
  =/  leaked  (skim amounts |=(x=@ud (~(has in all) x)))
  %-  pure:m
  :~  "closed auctions: {<closed>}"
      (line "published fingerprints = log fingerprints" (is fps-ok "mismatch"))
      (line "no bid amount or price in any scry" (is =(~ leaked) "found {<leaked>}"))
  ==
::  the bars, and what a bar does to a ship's eligibility.  A bar is
::  permanent: there is no poke that lifts one, which is why this step
::  only reads.  Any other reason who may not bid (an unpaid win, not L1)
::  is printed as it stands, not judged.
::
++  bars-of
  |=  who=ship
  =/  m  (strand ,wall)
  ^-  form:m
  ;<  now=(map ship @ud)  bind:m  (sc (map ship @ud) %fhlo-auction /bars)
  ;<  g=(unit @t)  bind:m  (eligible who)
  =/  w  (scow %p who)
  ::  the refusal a listed ship gets is ++barred-text, word for word --
  ::  not a message with its auction number in it (Mike, 17 December 2026)
  =/  want  `(unit @t)`[~ (crip barred-text)]
  =/  barred  =(g want)
  =/  listed  (~(has by now) who)
  %-  pure:m
  :~  "bars: {<now>}"
      ::  the judgement goes both ways, so neither branch is a free pass:
      ::  a listed ship must get exactly those words, and a ship that is
      ::  not listed must not get them whatever else it is refused for
      ?:  listed
        (line "{w} is listed, and refused in Mike's words" (is barred "{?~(g "eligible" (trip u.g))}"))
      (line "{w} is not listed, and not refused as a defaulter" (is !barred "got the bar's words"))
      ?~(g "{w} eligible: yes" "{w} eligible: no ({(trip u.g)})")
      "the words a listed ship gets: {barred-text}"
  ==
::  /most/<per> (Mike, 17 December 2026): price per token x 6,162 = the
::  most you could pay.  Read live off the agent and checked against the
::  arithmetic itself, the reserve, and the words the form prints.
::
++  most-of
  |=  per=@ud
  =/  m  (strand ,wall)
  ^-  form:m
  ;<  v=most-view  bind:m  (sc most-view %fhlo-auction /most/(scot %ud per))
  ;<  t=@t         bind:m  (sc @t %fhlo-auction /text/most/(scot %ud per))
  %-  pure:m
  :~  "most/{(scow %ud per)}: {<v>}"
      (line "the read is the price typed" (is =(per per.v) "{<per.v>}"))
      (line "one lot is 6,162 tokens" (is =(6.162 tokens.v) "{<tokens.v>}"))
      (line "the ceiling is per x 6,162" (is =((mul per 6.162) most.v) "{<most.v>}"))
      (line "the reserve is the whole lot's" (is =(reserve-price reserve.v) "{<reserve.v>}"))
      (line "below the reserve is told to the form" (is =((lth most.v reserve-price) below.v) "{<below.v>}"))
      (line "the text read is the view's text" (is =(t text.v) "{(trip t)}"))
      (line "the text says the most you could pay" (is ?=(^ (find "the most you could pay" (trip t))) "{(trip t)}"))
      (line "and that the winner pays the second-highest bid" (is ?=(^ (find "second-highest bid" (trip t))) "{(trip t)}"))
      "the form would print: {(trip t)}"
  ==
--
::
^-  thread:spider
|=  arg=vase
=/  m  (strand ,vase)
^-  form:m
::  khan %fyrd and dojo pass the argument as [~ u=arg]
=/  a  ;;(^arg +.q.arg)
;<  =bowl:spider  bind:m  get-bowl
;<  out=wall  bind:m
  ?-    -.a
      %e6         e6
      %check      (check e.a n.a)
      %bars       (bars-of who.a)
      %most       (most-of per.a)
      %open
    =/  k  (strand ,wall)
    ?.  ?=(?(%e1 %e2 %e3 %e4 %e5 %e7 %e8) e.a)
      (pure:k ~["FAIL  no open phase for {(trip e.a)}"])
    ;<  n=@ud  bind:k  (sc @ud %fhlo-auction /next-id)
    ::  E5 closes in 5 minutes, so its deadline (and the default) come sooner
    ;<  o=(unit tang)  bind:k  (admin-poke [%open n (add now.bowl ?:(?=(%e5 e.a) ~m5 ~h1))])
    ?^  o  (pure:k ~["FAIL  open: {<u.o>}"])
    ;<  dl=@t  bind:k  (sc @t %fhlo-auction /text/deadline/(scot %ud n))
    =/  nt  (a-co:co n)
    =/  bids=wall
      ?-  e.a
        %e1  ~["{bid-sh} binzod {nt} 500"]
        %e2  ~["{bid-sh} livehost {nt} 600" "{bid-sh} binzod {nt} 450"]
        %e3  ~["{bid-sh} livehost {nt} 500"]
        %e4  ~["{bid-sh} livehost {nt} 200"]
        %e5  ~["{bid-sh} livehost {nt} 2000000" "{bid-sh} binzod {nt} 1500000"]
        %e7  ~["TAMPER=1 {bid-sh} livehost {nt} 500"]
        %e8  ~["DEADLINE={(a-co:co (add 3.600 (fall (dec-to dl) 0)))} {bid-sh} livehost {nt} 500"]
      ==
    %-  pure:k
    %+  weld
      :~  "{(trip e.a)}: auction {nt} open; bid deadline {(trip dl)}"
          ?:(?=(%e5 e.a) "run the bids within 5 minutes (it closes then), then the check line; the check waits ~20 min for the default:" "run these as root on the server, then the check line:")
      ==
    %+  snoc  bids
    "bash /path/to/home/earlier-sandbox/scripts/proof.sh check {(trip e.a)} {nt}"
  ==
=.  out
  ?:  ?=(%open -.a)  out
  (snoc out ?:((lien out |=(l=tape =("FAIL" (scag 4 l)))) "FAIL" "ALL PASS"))
%-  (slog (turn out |=(l=tape leaf+l)))
(pure:m !>(out))
