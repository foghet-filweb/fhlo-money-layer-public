::  ted/reconcile-proof: §16 permit point 5, on FAKE SHIPS only --
::  "reconcile ledger vs chain, mismatch freezes and notifies Mike"
::  (Mike, 13 December 2026).
::
::    The ledger asks the FHLO token what a custody wallet really holds,
::    through two independent nodes that must agree, and then does one of
::    two things.  If the chain's figure is the ledger's, it journals the
::    agreement with a receipt, so a reader can see when the books were
::    last checked against the chain.  If it is not, the chain wins -- a
::    wallet holds what it holds -- the correction is recorded, a notice
::    is filed, Mike is told in the log, and if the corrected figure
::    leaves custody uncovered THE LEDGER FREEZES.
::
::    Like ted/deposit-credit-proof it needs nodes that answer, so it is
::    run by hand against two LOCAL fakes.  In another shell:
::
::      the DISAGREEING node, which says every balance is twelve:
::      python3 -c 'import http.server as h
::      class N(h.BaseHTTPRequestHandler):
::        def do_POST(s):
::          b=b"{\"jsonrpc\":\"2.0\",\"id\":1,\"result\":\"0x" + b"0"*62 + b"0c\"}"
::          s.send_response(200); s.send_header("content-type","application/json")
::          s.send_header("content-length",str(len(b))); s.end_headers(); s.wfile.write(b)
::        def log_message(s,*a): pass
::      h.HTTPServer(("127.0.0.1",8731),N).serve_forever()'
::
::      and the AGREEING node, which says the genesis figure, on 8732
::      (the same script with
::       WORD="0x000000000000000000000000000000000000014e113d50392933735ff1a80000"
::       and port 8732).
::
::    then, in the dojo:  -fhlo!reconcile-proof
::
::    Both fakes answer every POST with one 32-byte word, which is the
::    whole of a node's part in a balance read; nothing else about
::    Ethereum is faked, and the ledger reads the word with the same
::    ++read-balance the unit tests pin against ethers.js.
::
/-  spider, *fhlo-escrow
/+  *strandio, *fhlo-escrow
=,  strand=strand:spider
|%
+$  res  [ok=? why=tape]
++  rm     (strand ,res)
::  the node that disagrees (everything is twelve), and the one that agrees
++  low    'http://127.0.0.1:8731/'
++  low2   'http://127.0.0.1:8731/?second'
++  high   'http://127.0.0.1:8732/'
++  high2  'http://127.0.0.1:8732/?second'
++  one    ^~((pow 10 18))
++  genesis-figure
  ^~((add (mul (mul 6.162 (bex 32)) one) (mul 1.953.170.298 one)))
++  token  ^~(`@ux`0xfee1.0001)
++  vault  ^~(`@ux`0xabc.0001)
++  roles
  ^-  (set role)
  %-  silt
  ^-  (list role)
  ~[%airdrop %top-up %withdrawal %deposit %grant %auction %auction-pay]
::  §17 the clock, as a reader sees it
::
++  clock-of
  =/  m  (strand ,clock-view)
  ^-  form:m
  ;<  our=@p  bind:m  get-our
  ;<  =bowl:spider  bind:m  get-bowl
  %-  pure:m
  .^  clock-view
      %gx
      /(scot %p our.bowl)/fhlo-escrow/(scot %da now.bowl)/clock/noun
  ==
::
++  clock-has
  |=  [slot=@tas want=?]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  c=clock-view  bind:m  clock-of
  =/  st  (~(has by reconciled.c) slot)
  =/  ad  (~(has by custody-adr.c) slot)
  ?.  =(want st)
    (pure:m (fail "{(trip slot)}: agreement stamped {<st>}, wanted {<want>}"))
  ?.  =(want ad)
    (pure:m (fail "{(trip slot)}: address remembered {<ad>}, wanted {<want>}"))
  (pure:m pass)
::
++  clock-set
  |=  [max=@dr every=@dr]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  c=clock-view  bind:m  clock-of
  ?.  =(max max.c)  (pure:m (fail "the brake is {<max.c>}, wanted {<max>}"))
  ?.  =(every every.c)
    (pure:m (fail "the clock is {<every.c>}, wanted {<every>}"))
  ?~  next.c  (pure:m (fail "the clock is set but no timer is in flight"))
  (pure:m pass)
::
++  stamp-of
  |=  slot=@tas
  =/  m  (strand ,(unit @da))
  ^-  form:m
  ;<  c=clock-view  bind:m  clock-of
  (pure:m (~(get by reconciled.c) slot))
::
++  stamp-after
  |=  [slot=@tas was=(unit @da)]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  now=(unit @da)  bind:m  (stamp-of slot)
  ?~  now  (pure:m (fail "{(trip slot)} has no agreement at all"))
  ?~  was  (pure:m pass)
  ?.  (gth u.now u.was)
    (pure:m (fail "{(trip slot)}'s agreement is no newer: the clock did not fire"))
  (pure:m pass)
::
++  pass  `res`[& ~]
++  fail  |=(why=tape `res`[| why])
::
++  try
  |=  =cage
  =/  m  (strand ,(unit tang))
  ^-  form:m
  ;<  our=@p  bind:m  get-our
  ;<  ~  bind:m
    (send-raw-card %pass /proof %agent [our %fhlo-escrow] %poke cage)
  ^-  form:m
  |=  tin=strand-input:strand
  ?+  in.tin  `[%skip ~]
      ~  `[%wait ~]
      [~ %agent * %poke-ack *]
    ?.  =(/proof wire.u.in.tin)  `[%skip ~]
    `[%done p.sign.u.in.tin]
  ==
::
++  say  |=(t=tang ?~(t "no reason" ~(ram re i.t)))
::
++  expect
  |=  [want-ack=? =cage]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  r=(unit tang)  bind:m  (try cage)
  ?:  want-ack
    ?~  r  (pure:m pass)
    (pure:m (fail "unexpected refusal of %{(trip p.cage)}: {(say u.r)}"))
  ?~  r  (pure:m (fail "%{(trip p.cage)} was accepted, expected refusal"))
  (pure:m pass)
::
++  aok  |=(a=admin (expect & %fhlo-escrow-admin !>(a)))
++  ano  |=(a=admin (expect | %fhlo-escrow-admin !>(a)))
::  what the ledger says one custody wallet holds
++  w1-is
  |=  want=@ud
  =/  m  (strand ,res)
  ^-  form:m
  ;<  t=totals  bind:m  (scry totals /gx/fhlo-escrow/totals/noun)
  ?:  =(want base.w1.wallets.t)  (pure:m pass)
  (pure:m (fail "w1 is {(a-co:co base.w1.wallets.t)}, wanted {(a-co:co want)}"))
::  is the ledger frozen?
++  frozen
  |=  want=?
  =/  m  (strand ,res)
  ^-  form:m
  ;<  st=status  bind:m  (scry status /gx/fhlo-escrow/status/noun)
  ?:  =(want ?=(^ halted.st))  (pure:m pass)
  ?:  want  (pure:m (fail "the ledger did NOT freeze"))
  (pure:m (fail "the ledger is frozen: {?~(halted.st "" (trip why.u.halted.st))}"))
::  how many notices a person has to read
++  noted
  |=  want=@ud
  =/  m  (strand ,res)
  ^-  form:m
  ;<  ns=(list notice)  bind:m  (scry (list notice) /gx/fhlo-escrow/notices/noun)
  ?:  =(want (lent ns))  (pure:m pass)
  (pure:m (fail "{(a-co:co (lent ns))} notices, wanted {(a-co:co want)}"))
::  receipts filed under a kind, by their count
++  vq
  |=  [p=path want=@ud]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  got=(list receipt)  bind:m
    (scry (list receipt) (weld /gx/fhlo-escrow/vault p))
  ?:  =(want (lent got))  (pure:m pass)
  (pure:m (fail "{<p>}: {(a-co:co (lent got))} receipts, wanted {(a-co:co want)}"))
::  nothing in flight
++  quiet
  =/  m  (strand ,res)
  ^-  form:m
  ;<  rv=reconcile-view  bind:m  (scry reconcile-view /gx/fhlo-escrow/reconcile/noun)
  ?:  =(0 ~(wyt by in-flight.rv))  (pure:m pass)
  (pure:m (fail "a reconciliation is still in flight"))
::
++  all
  |=  fs=(list form:rm)
  =/  m  (strand ,res)
  ^-  form:m
  ?~  fs  (pure:m pass)
  ;<  r=res  bind:m  i.fs
  ?.  ok.r  (pure:m r)
  (all t.fs)
--
::
^-  thread:spider
|=  arg=vase
=/  m  (strand ,vase)
^-  form:m
;<  our=@p  bind:m  get-our
::  1-4: a reconciliation needs a token, a wallet and TWO nodes
;<  r=res  bind:m
  %-  all
  :~  (aok [%reset ~])
      (aok [%allow our roles])
      ::  no token yet: there is nothing to ask
      (ano [%reconcile %w1 vault])
      (aok [%set-token token])
      ::  the zero address holds nothing
      (ano [%reconcile %w1 0x0])
      ::  one node is not a quorum, and the same node twice is one node
      (aok [%set-rpc low])
      (ano [%reconcile %w1 vault])
      (aok [%set-rpc-2 low])
      (ano [%reconcile %w1 vault])
      (aok [%set-rpc-2 low2])
      quiet
  ==
?.  ok.r
  =/  line  "FAIL  setup: {why.r}"
  %-  (slog leaf+line ~)
  (pure:m !>(`wall`~[line]))
::  5: the nodes say twelve.  The ledger said the genesis figure, so the
::  chain DISAGREES: the figure is corrected, a notice is filed, and
::  custody is no longer covered -- the ledger freezes.
;<  r2=res  bind:m
  %-  all
  :~  (w1-is genesis-figure)
      (frozen |)
      (noted 0)
      (aok [%reconcile %w1 vault])
  ==
?.  ok.r2
  =/  line  "FAIL  before the mismatch: {why.r2}"
  %-  (slog leaf+line ~)
  (pure:m !>(`wall`~[line]))
;<  ~  bind:m  (sleep ~s5)
;<  r3=res  bind:m
  %-  all
  :~  (w1-is 12)
      (frozen &)
      (noted 1)
      quiet
      ::  a frozen ledger moves nothing: even an admin switch is refused
      (ano [%set-deposit &])
  ==
::  6: unfrozen by hand, with the figure put back, and reconciled again
::  against nodes that AGREE: journalled, with a receipt in the vault
;<  r4=res  bind:m
  %-  all
      ::  the figure goes back FIRST: a ledger that cannot cover what it
      ::  owes may not resume, and %resume says so until it can
  :~  (ano [%resume ~])
      (aok [%set-wallets genesis-figure 0])
      (w1-is genesis-figure)
      (aok [%resume ~])
      (frozen |)
      (aok [%set-rpc high])
      (aok [%set-rpc-2 high2])
      (vq /kind/reconcile/noun 0)
      (aok [%reconcile %w1 vault])
  ==
?.  ok.r4
  =/  line  "FAIL  before the agreement: {why.r4}"
  %-  (slog leaf+line ~)
  (pure:m !>(`wall`~[line]))
;<  ~  bind:m  (sleep ~s5)
;<  r5=res  bind:m
  %-  all
  :~  (w1-is genesis-figure)
      (frozen |)
      ::  no new notice: there was nothing to tell anyone
      (noted 1)
      ::  the agreement IS in the journal, with its receipt
      (vq /kind/reconcile/noun 1)
      (vq /id/w1-agrees-26467541648250000000000000000000/noun 1)
      quiet
  ==
::  §17 (Mike, 14 December 2026) THE CLOCK AND ITS BRAKE.  The agreement
::  above is what keeps the books fresh; this is the ledger asking for one
::  by itself.  Setting the clock arms it at once, it remembers the
::  address it was asked about, and when it fires it asks again -- so an
::  agreement cannot go stale merely because nobody remembered to poke.
;<  r6=res  bind:m
  %-  all
  :~  ::  the agreement above stamped w1, and the address is remembered
      (clock-has %w1 &)
      ::  w2 has never been reconciled, so custody as a whole is not
      ::  fresh: the brake measures the OLDER of the two
      (clock-has %w2 |)
      ::  set the brake at six hours and the clock at one minute
      (aok [%set-reconcile ~h6 ~m1])
      (clock-set ~h6 ~m1)
  ==
?.  ok.r6
  =/  line  "FAIL  the clock: {why.r6}"
  %-  (slog leaf+line ~)
  (pure:m !>(`wall`~[line]))
::  and now wait for it to fire by itself.  The ledger was asked about w1
::  only, so w1 is the slot it asks about again; nothing moves, and the
::  stamp is newer than the one the poke above left.
;<  was=(unit @da)  bind:m  (stamp-of %w1)
;<  ~  bind:m  (sleep ~m1)
;<  ~  bind:m  (sleep ~s20)
;<  r7=res  bind:m
  %-  all
  :~  (clock-has %w1 &)
      (stamp-after %w1 was)
      (frozen |)
      ::  it asked, it agreed, and it journalled the agreement again
      (vq /kind/reconcile/noun 2)
      quiet
  ==
;<  d=res  bind:m  (aok [%set-reconcile `@dr`0 `@dr`0])
;<  d2=res  bind:m  (aok [%set-token 0x0])
;<  e=res  bind:m  (aok [%deny our])
=/  out=wall
  :~  ?:  ok.r
        "PASS  a reconciliation needs a token, a wallet and two nodes"
      "FAIL  {why.r}"
      ?:  ok.r3
        "PASS  the chain disagreed: corrected, noticed, and the ledger FROZE"
      "FAIL  {why.r3}"
      ?:  ok.r5
        "PASS  the chain agreed: journalled with a receipt, nothing moved"
      "FAIL  {why.r5}"
      ?:  ok.r6
        "PASS  the clock is set, armed at once, and remembers its address"
      "FAIL  {why.r6}"
      ?:  ok.r7
        "PASS  the clock fired by itself and asked the chain again"
      "FAIL  {why.r7}"
      ?:(ok.d "cleanup: the clock is off" "FAIL  {why.d}")
      ?:(ok.d2 "cleanup: the token is unset" "FAIL  {why.d2}")
      ?:(ok.e "cleanup: %deny our" "FAIL  {why.e}")
      ?:(&(ok.r ok.r3 ok.r5 ok.r6 ok.r7 ok.d ok.d2 ok.e) "ALL PASS" "FAIL")
  ==
%-  (slog (turn out |=(l=tape leaf+l)))
(pure:m !>(out))
