::  ted/deposit-credit-proof: §14's one money-moving path, end to end
::
::    A confirmed re-deposit is the only entry that moves FHLO back out
::    of %withdrawn, and the chain is what decides it.  ted/escrow-proof
::    proves every refusal and proves that no answer credits nothing; it
::    cannot prove the credit, because that needs a node that answers,
::    and a proof must not depend on a server outside the ship.  So this
::    thread is separate, and it is run by hand against a LOCAL fake
::    node that answers every POST with the same 32-byte word.
::
::    On the server, in another shell:
::
::      python3 -c 'import http.server as h
::      class N(h.BaseHTTPRequestHandler):
::        def do_POST(s):
::          b=b"{\"jsonrpc\":\"2.0\",\"id\":1,\"result\":\"0x" + b"0"*62 + b"0c\"}"
::          s.send_response(200); s.send_header("content-type","application/json")
::          s.send_header("content-length",str(len(b))); s.end_headers(); s.wfile.write(b)
::        def log_message(s,*a): pass
::      h.HTTPServer(("127.0.0.1",8731),N).serve_forever()'
::
::    then, in the dojo:  -fhlo!deposit-credit-proof
::
::    It proves two halves.  The first is the plain credit.  The second is
::    Mike's FLAG (13 December 2026), which replaced the hold the day
::    after it was built: a confirmed re-deposit credits IN FULL, any
::    amount, and when one ship's re-deposits -- marked to market at the
::    last auction clearing price -- reach $9,998 inside a rolling 24
::    hours, the ledger RECORDS a flag.  It refuses nothing and holds
::    nothing back.
::
::    The node answers both providers here, which is what makes it a
::    sandbox: in the field the two must be independent, and the kernel
::    refuses to ask one node twice (ted/escrow-proof, check 23).  This
::    thread sets a second URL that resolves to the same fake node by a
::    different host spelling, because what is being proved here is the
::    credit, not the quorum.
::
::    0x…0c is twelve, so the deposit is exactly min-confirms deep.  The
::    word is the whole of the node's part: nothing else about Ethereum
::    is faked, and the ledger reads it with the same ++read-confirms the
::    unit tests pin.
::
::    That node must also say what W1 holds, because a re-deposit and a
::    top-up are credited only after W1 is read (DESIGN.md section 30):
::
::      python3 -I tools/top-up-node.py 8735 12 20000 3600
::
/-  spider, *fhlo-escrow
/+  *strandio, *fhlo-escrow
=,  strand=strand:spider
|%
+$  res  [ok=? why=tape]
++  rm    (strand ,res)
++  node   'http://127.0.0.1:8735/'
++  node2  'http://127.0.0.1:8735/?second'
++  usd    |=(n=@ud `@ud`(mul n (pow 10 6)))
++  one   ^~((pow 10 18))
++  f     |=(n=@ud (mul n one))
++  p1    ~sampel-palnet
++  p2    ~sampel-marper
++  moon  `@p`(add `@`~sampel-palnet (bex 32))
++  wal   ^~(`@ux`0xabc.0001)
++  wal2  ^~(`@ux`0xabc.0002)
++  skey  ^~(`@ux`0x0)
++  sadr  ^~((key-address skey))
++  roles
  ^-  (set role)
  %-  silt
  ^-  (list role)
  ~[%airdrop %top-up %withdrawal %deposit %grant %auction %auction-pay]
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
++  ok   |=(a=action (expect & %fhlo-escrow-action !>(a)))
++  no   |=(a=action (expect | %fhlo-escrow-action !>(a)))
++  aok  |=(a=admin (expect & %fhlo-escrow-admin !>(a)))
++  ano  |=(a=admin (expect | %fhlo-escrow-admin !>(a)))
::
++  bal
  |=  [p=path want=@ud]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  got=amount  bind:m
    (scry amount (weld /gx/fhlo-escrow/balance (snoc p %noun)))
  ?:  =(want base.got)  (pure:m pass)
  (pure:m (fail "{<p>}: want {(a-co:co want)}, got {(a-co:co base.got)}"))
::
++  took
  |=  want=@ud
  =/  m  (strand ,res)
  ^-  form:m
  ;<  got=amount  bind:m
    (scry amount /gx/fhlo-escrow/out/[(scot %p p1)]/noun)
  ?:  =(want base.got)  (pure:m pass)
  (pure:m (fail "out: want {(a-co:co want)}, got {(a-co:co base.got)}"))
::  and what it has EVER taken out, which only ever rises: the gate
::
++  ever
  |=  want=@ud
  =/  m  (strand ,res)
  ^-  form:m
  ;<  got=amount  bind:m
    (scry amount /gx/fhlo-escrow/withdrew/[(scot %p p1)]/noun)
  ?:  =(want base.got)  (pure:m pass)
  (pure:m (fail "withdrew: want {(a-co:co want)}, got {(a-co:co base.got)}"))
::
++  vq
  |=  [p=path want=@ud]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  l=(list receipt)  bind:m
    (scry (list receipt) (weld /gx/fhlo-escrow/vault p))
  ?.  =(want (lent l))
    (pure:m (fail "{<p>}: {<(lent l)>} receipts, wanted {<want>}"))
  ?.  (levy l |=(r=receipt (receipt-ok r `sadr)))
    (pure:m (fail "{<p>}: a receipt does not prove itself"))
  (pure:m pass)
::
++  pend
  |=  want=@ud
  =/  m  (strand ,res)
  ^-  form:m
  ;<  v=deposit-view  bind:m
    (scry deposit-view /gx/fhlo-escrow/deposit/settings/noun)
  ?:  =(want pending.v)  (pure:m pass)
  (pure:m (fail "{<pending.v>} deposits pending, wanted {<want>}"))
::  finding 18: how many top-ups are pending, and one's permit
::
++  tpend
  |=  want=@ud
  =/  m  (strand ,res)
  ^-  form:m
  ;<  l=(list deposit-status)  bind:m
    (scry (list deposit-status) /gx/fhlo-escrow/top-up/pending/noun)
  ?:  =(want (lent l))  (pure:m pass)
  (pure:m (fail "{<(lent l)>} top-ups pending, wanted {<want>}"))
::
::  the permit is read back out of the ledger's own pending view: the
::  wallet and amount it was asked for, and nothing credited yet
++  tper
  |=  [id=@t w=@ux a=@ud]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  l=(list deposit-status)  bind:m
    (scry (list deposit-status) /gx/fhlo-escrow/top-up/pending/noun)
  =/  hit  (skim l |=(d=deposit-status =(id.d id)))
  ?~  hit  (pure:m (fail "no pending top-up {(trip id)}"))
  ?.  &(=(w wallet.i.hit) =(a amt.i.hit))
    (pure:m (fail "top-up {(trip id)} is for the wrong wallet or amount"))
  ;<  pm=(unit deposit-permit)  bind:m
    (scry (unit deposit-permit) /gx/fhlo-escrow/top-up/permit/[id]/noun)
  ?~  pm  (pure:m (fail "no permit was signed for top-up {(trip id)}"))
  ?.  =(`sadr (deposit-signer u.pm))
    (pure:m (fail "the top-up permit does not recover to the signer"))
  ::  and it is signed under the TOP-UP domain, for the top-up contract
  ?.  =(digest.u.pm (top-up-digest 11.155.111 0xbeef.0003 w a (permit-id id) deadline.u.pm))
    (pure:m (fail "the top-up permit is not a TopUp for the top-up contract"))
  (pure:m pass)
::
::  the flags the ledger has recorded, newest first (§15)
::
++  flagged
  |=  [n=@ud amt=@ud usd6=@ud]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  l=(list flag)  bind:m
    (scry (list flag) /gx/fhlo-escrow/deposit/flags/noun)
  ?.  =(n (lent l))
    (pure:m (fail "{<(lent l)>} flags recorded, wanted {<n>}"))
  ?:  =(0 n)  (pure:m pass)
  =/  i  (snag 0 l)
  ?.  =(amt amt.i)
    (pure:m (fail "the flag is for {(a-co:co amt.i)}, wanted {(a-co:co amt)}"))
  ?.  =(usd6 usd6.i)
    (pure:m (fail "the flag says {(a-co:co usd6.i)} tUSD, wanted {(a-co:co usd6)}"))
  ?.  =(~d1 span.i)
    (pure:m (fail "the flag's window is {<span.i>}, wanted ~d1"))
  (pure:m pass)
::
::  a second half runs only if the first one passed, so that a failure
::  reads as one line and not as a cascade
::
++  then
  |=  [prior=res steps=(list form:rm)]
  =/  m  (strand ,res)
  ^-  form:m
  ?.  ok.prior  (pure:m prior)
  (all steps)
::  a wait that can sit in a chain of checks
::
++  nap
  =/  m  (strand ,res)
  ^-  form:m
  ;<  ~  bind:m  (sleep ~s5)
  (pure:m pass)
::
::  the second wallet raised by `more`, the first left alone
::
++  wal-up
  |=  more=@ud
  =/  m  (strand ,res)
  ^-  form:m
  ;<  t=totals  bind:m  (scry totals /gx/fhlo-escrow/totals/noun)
  (aok [%set-wallets base.w1.wallets.t (add base.w2.wallets.t more)])
::
::  the wallets, set so that they hold exactly what is owed when W1 is
::  put at `w1`: one token more owed and I2 fails
::
++  wal-exact
  |=  w1=@ud
  =/  m  (strand ,res)
  ^-  form:m
  ;<  t=totals  bind:m  (scry totals /gx/fhlo-escrow/totals/noun)
  (aok [%set-wallets w1 (sub base.custody.t w1)])
::  what the ledger thinks W1 holds
::
++  w1-is
  |=  want=@ud
  =/  m  (strand ,res)
  ^-  form:m
  ;<  t=totals  bind:m  (scry totals /gx/fhlo-escrow/totals/noun)
  ?:  =(want base.w1.wallets.t)  (pure:m pass)
  (pure:m (fail "W1: want {(a-co:co want)}, got {(a-co:co base.w1.wallets.t)}"))
::
++  marked
  |=  want=(unit clearing)
  =/  m  (strand ,res)
  ^-  form:m
  ;<  v=deposit-view  bind:m
    (scry deposit-view /gx/fhlo-escrow/deposit/settings/noun)
  ?:  =(want mark.v)  (pure:m pass)
  (pure:m (fail "the mark is {<mark.v>}, wanted {<want>}"))
::
++  all
  |=  steps=(list form:rm)
  =/  m  (strand ,res)
  ^-  form:m
  ?~  steps  (pure:m pass)
  ;<  r=res  bind:m  i.steps
  ?.  ok.r  (pure:m r)
  (all t.steps)
::
++  inv
  =/  m  (strand ,res)
  ^-  form:m
  ;<  t=totals  bind:m  (scry totals /gx/fhlo-escrow/totals/noun)
  ?:  &(i1.t i2.t i3.t)  (pure:m pass)
  (pure:m (fail "invariants i1={<i1.t>} i2={<i2.t>} i3={<i3.t>}"))
--
::
^-  thread:spider
|=  arg=vase
=/  m  (strand ,vase)
^-  form:m
;<  our=@p  bind:m  get-our
::  a ship that has withdrawn, a linked wallet, a signer and a node
;<  r=res  bind:m
  %-  all
  :~  (aok [%reset ~])
      (aok [%allow our roles])
      (aok [%set-permit-domain 11.155.111 0xbeef.0001])
      ::  red-team finding 12: the re-deposit contract, not the vault
      (aok [%set-deposit-contract 0xbeef.0002])
      (aok [%set-withdrawal-signer `skey])
      ::  §16: links are signed from %6 on; this thread links wallets
      ::  nobody holds a key to, and ted/escrow-proof check 24 is where
      ::  the signed form is proved, so it is turned off here
      (aok [%set-link-sig |])
      (ok [%claim-airdrop p1 &])
      (ok [%link wal p1 ~])
      (ok [%withdraw-request 'wd' p1 (f 100) ~ 0])
      (ok [%withdraw-confirm 'wd'])
      (bal /withdrawn (f 100))
      (took (f 100))
      ::  the switch, the depth and the node
      (aok [%set-deposit &])
      (aok [%set-confirms 12])
      (aok [%set-rpc node])
      (aok [%set-rpc-2 node2])
      ::  §15 the price to mark a re-deposit at: one lot of 6,162 FHLO
      ::  cleared at 6,162 tUSD, which is a dollar a coin
      (aok [%set-mark (usd 6.162) (f 6.162)])
      ::  the permit: no balance moves for it
      (ok [%deposit-request 'dd' p1 (f 40) wal])
      (bal /player/[(scot %p p1)] (f 6.062))
      (bal /withdrawn (f 100))
      (pend 1)
      ::  §30 W1 is read before the credit, so it must have been read once
      (no [%deposit-check 'dd'])
      (aok [%set-token 0xbeef.0004])
      (wal-exact (f 20.000))
      (aok [%reconcile %w1 0xbeef.0001])
      nap
      ::  the ledger's figure is now the one from before the tokens came:
      ::  40 less than the node says, and not one token to spare.  A credit
      ::  judged against it freezes the ledger (I2), as it did until 26
      ::  December 2026
      (wal-exact (f 19.960))
      ::  and the ask goes to the node
      (ok [%deposit-check 'dd'])
  ==
?.  ok.r
  =/  line  "FAIL  setup: {why.r}"
  %-  (slog leaf+line ~)
  (pure:m !>(`wall`~[line]))
;<  ~  bind:m  (sleep ~s10)
::  the node said twelve and W1 holds it, so the credit is 1:1 and the rest
::  still stands
;<  r2=res  bind:m
  %-  all
  :~  (w1-is (f 20.000))
      (bal /player/[(scot %p p1)] (f 6.102))
      (bal /withdrawn (f 60))
      (took (f 60))
      (pend 0)
      inv
      ::  the credit is a movement, so it has its own signed receipt --
      ::  and the ASK was not a movement, so it has none: one, not two
      (vq /id/dd/noun 1)
      (vq /kind/deposit-confirm/noun 1)
      ::  nothing is pending under that id any more
      (no [%deposit-check 'dd'])
      ::  what it took out has fallen; what it EVER took out has not
      (ever (f 100))
      ::  $40 is not $9,998: nothing is flagged, and nothing ever waits
      (flagged 0 0 0)
      ::  NO CAP and NO HOLD (Mike, 13 and 13 December 2026): 9,958 is
      ::  a hundred times what this ship has out, and the ask is taken
      (ok [%deposit-request 'de' p1 (f 9.958) wal])
      (pend 1)
      (flagged 0 0 0)
  ==
::  THE FLAG.  p1 has put 40 back and has asked to put 9,958 more.  The
::  ledger may not mint (rule 28), so the whole 9,958 has to come out of
::  %withdrawn: a second ship tops up and withdraws, which is what makes
::  that pool big enough.  Then the chain confirms, the deposit credits
::  IN FULL, and 40 + 9,958 FHLO at a dollar a coin is exactly the
::  $9,998 Mike set -- so a flag is RECORDED, and nothing else happens.
;<  r3=res  bind:m
  %+  then  r2
  :~  (ok [%claim-airdrop p2 &])
      (ok [%link wal2 p2 ~])
      ::  the pool: a top-up, which needs the wallets to cover it (I2)
      (wal-up (f 20.000))
      (aok [%set-top-up &])
      (ok [%top-up 0xdd01 wal2 (f 10.000)])
      (ok [%withdraw-request 'wd2' p2 (f 10.000) ~ 0])
      (ok [%withdraw-confirm 'wd2'])
      (bal /withdrawn (f 10.060))
      ::  nothing to spare again, before 9,958 is credited
      (wal-exact (f 10.042))
      (ok [%deposit-check 'de'])
      nap
      nap
      (w1-is (f 20.000))
      ::  IN FULL: all 9,958, not the 60 this ship had out
      (bal /player/[(scot %p p1)] (f 16.060))
      (bal /withdrawn (f 102))
      (took 0)
      (ever (f 100))
      (pend 0)
      inv
      ::  THE FLAG: 9,998 FHLO inside the day, worth $9,998.000000 at the
      ::  last clearing price, which is exactly the threshold
      (flagged 1 (f 9.998) (usd 9.998))
      ::  two receipts under that id: the credit, and the flag itself --
      ::  a flag moves no FHLO and gets a signed receipt all the same
      (vq /id/de/noun 2)
      (vq /kind/deposit-confirm/noun 2)
      (vq /kind/deposit-flag/noun 1)
      ::  and the mark is the AUCTION's price, once a lot clears: this
      ::  one at half the sandbox price, which moves it
      (marked `[(usd 6.162) (f 6.162)])
      (ok [%lot-pending 1 p2])
      (ok [%lot-paid 1 (usd 3.081)])
      (marked `[(usd 3.081) (f 6.162)])
      inv
  ==
::  RED-TEAM FINDING 18: A TOP-UP ON THE CHAIN'S WORD, NOT THE ROLE
::  HOLDER'S.  The same road the re-deposit above just proved: a TopUp
::  permit for a wallet linked to that ship, then both nodes asked
::  confirms(id) -- of the TOP-UP contract -- and the credit only on an
::  answer of at least min-confirms.  The fake node says twelve.
=/  t-amt  (f 777)
;<  r4=res  bind:m
  %+  then  r3
  :~  ::  no top-up contract yet: the road is shut, the old word open
      (no [%top-up-request 'tu1' p2 t-amt wal2])
      (ano [%set-top-up-contract 0xbeef.0001])
      (ano [%set-top-up-contract 0xbeef.0002])
      (aok [%set-top-up-contract 0xbeef.0003])
      ::  with one set, THE ROLE HOLDER'S WORD IS NO LONGER A CREDIT
      (no [%top-up 0xdd02 wal2 t-amt])
      ::  a wallet linked to another ship, or to none, gets no permit
      (no [%top-up-request 'tu0' p1 t-amt wal2])
      (no [%top-up-request 'tu0' p2 t-amt 0xabc.0009])
      (ok [%top-up-request 'tu1' p2 t-amt wal2])
      (tpend 1)
      (tper 'tu1' wal2 t-amt)
      ::  a permit is not a credit, and the id is spent
      (bal /player/[(scot %p p2)] (f 12.324))
      (no [%top-up-request 'tu1' p2 t-amt wal2])
      (no [%top-up-check 'nope'])
      ::  §30 and once more: 777 less than the node says, nothing to spare
      (wal-exact (f 19.223))
      (ok [%top-up-check 'tu1'])
      nap
      nap
      (w1-is (f 20.000))
      ::  twelve deep on both nodes: credited 1:1, in from outside
      (bal /player/[(scot %p p2)] (f 13.101))
      (tpend 0)
      inv
      (vq /id/tu1/noun 1)
      ::  two %top-up receipts: r3's sandbox word (0xdd01) and this one
      (vq /kind/top-up/noun 2)
      (no [%top-up-check 'tu1'])
      (no [%top-up-request 'tu1' p2 t-amt wal2])
  ==
;<  d=res  bind:m  (aok [%set-withdrawal-signer ~])
;<  e=res  bind:m  (aok [%deny our])
=/  out=wall
  :~  ?:(ok.r2 "PASS  a confirmed re-deposit credits 1:1" "FAIL  {why.r2}")
      ?:  ok.r3
        "PASS  a big one credits in full and is FLAGGED, not held"
      "FAIL  {why.r3}"
      ?:  ok.r4
        "PASS  a top-up credits only on the chain's answer (finding 18)"
      "FAIL  {why.r4}"
      ?:(ok.d "cleanup: the sandbox signer is unset" "FAIL  {why.d}")
      ?:(ok.e "cleanup: %deny our" "FAIL  {why.e}")
      ?:(&(ok.r2 ok.r3 ok.r4 ok.d ok.e) "ALL PASS" "FAIL")
  ==
%-  (slog (turn out |=(l=tape leaf+l)))
(pure:m !>(out))
