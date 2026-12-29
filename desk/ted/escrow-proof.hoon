::  ted/escrow-proof: scripted proof, Part A (DESIGN.md §13)
::
::    To the kernel spec: no game account, no game poke.  Balances move
::    into an app and out WHOLE (rule 27), change inside it only by the
::    app agent's receipts (11-12), reach a moon only from its own planet
::    (13-14), leave a moon only as a purchase, a whole-balance move into
::    an app or its own withdrawal (12 as amended, 15, 16), and top-off
::    is refused until it is switched on (25).
::
::    Resets to genesis, gives our every role, runs checks 1–16 and
::    verifies I1, I2 and I3 by scry after each.  Prints one line per
::    check (stopping at the first FAIL), ends with %deny our, prints the
::    allow-list, then ALL PASS only if every check and the cleanup passed.
::
/-  spider, *fhlo-escrow
/+  *strandio, *fhlo-escrow
=,  strand=strand:spider
|%
+$  res  [ok=? why=tape]
++  rm   (strand ,res)
++  one  ^~((pow 10 18))
::  §26 a cap no proof written before the buy-in cap can reach
++  nocap  ^~((pow 10 40))
++  f    |=(n=@ud (mul n one))
++  pool-gen  (f (mul 6.162 (bex 32)))
++  res-gen   (f 1.953.170.298)
++  claim     (f 6.162)
++  p1    ~sampel-palnet                       ::  planet, L1
++  p2    ~sampel-marsev                       ::  planet, L2
++  moon  ~doznec-sampel-binzod
++  comet  `@p`(bex 100)
++  gala  `@p`1                                ::  ~nec, a galaxy
++  star  `@p`256                              ::  ~marzod, L1
::  p1's own first moon: the moon index sits above the planet's 32 bits
++  m1    `@p`(add `@`p1 (bex 32))
::  p2's own first moon, for the second planet's grant-id space
++  m2    `@p`(add `@`p2 (bex 32))
++  all-roles
  ^-  (set role)
  %-  silt
  ^-  (list role)
  :~  %airdrop  %top-up  %auction  %auction-pay  %withdrawal  %grant
      %vendor-badge  %deposit
      [%app-agent %demo]  [%app-agent %unreg]
  ==
::  §12-§14 two throwaway secp256k1 scalars (also in tests/lib): vkey is
::  the VENDOR p1's own wallet key, with which it signs the purchases a
::  moon makes from it, and skey is the ledger's withdrawal signer, set
::  in check 22 only and unset again at its end.  Neither is a real key.
::
++  vkey  ^~(`@ux`0x0)
++  skey  ^~(`@ux`0x0)
++  bkey  ^~(`@ux`0x0)
++  wkey  ^~(`@ux`0x0)
++  vadr  ^~((key-address vkey))
++  sadr  ^~((key-address skey))
++  wadr  ^~((key-address wkey))
++  lkey  ^~(`@ux`0x0)
++  ladr  ^~((key-address lkey))
::  §15 tUSD base units (6 dp), the only money the kernel counts in
++  usd   |=(n=@ud `@ud`(mul n (pow 10 6)))
::  the vendor's signature over one purchase, as the vendor's own wallet
::  would make it off the ship (rule 15)
::
++  vsig
  |=  [key=@ux app=@tas id=@t buyer=ship vendor=ship amt=@ud what=sale]
  ^-  (unit receipt-sig)
  `(sign-digest key (purchase-digest app id buyer vendor amt what))
::  a registration that wants for nothing (rule 31)
::
++  reg-of
  |=  [app=@tas who=ship hash=@ux]
  ^-  registration
  :*  app
      who
      %llc
      %ca
      '201912345678'
      'https://bizfileonline.sos.ca.gov/search/business'
      hash
      'application/pdf'
      `'88-1234567'
  ==
::  §18 the same registration with a lookup link of our choosing, for
::  the look-alike cases
::
++  rog
  |=  [app=@tas who=ship url=@t]
  ^-  registration
  =/  r=registration  (reg-of app who 0xcccc.0002)
  r(lookup url)
::
::  §19 what /x/admit says about a ship, and the two ways of asking
::
++  why-of
  |=  [what=@tas who=ship]
  =/  m  (strand ,(unit tape))
  ^-  form:m
  ;<  our=@p  bind:m  get-our
  ;<  =bowl:spider  bind:m  get-bowl
  %-  pure:m
  .^  (unit tape)
      %gx
      %+  weld
        /(scot %p our.bowl)/fhlo-escrow/(scot %da now.bowl)/admit
      /[what]/(scot %p who)/noun
  ==
::
++  says
  |=  [what=@tas who=ship frag=tape]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  t=(unit tape)  bind:m  (why-of what who)
  ?~  t
    %-  pure:m
    (fail "{(trip what)}/{(scow %p who)} is admitted; wanted a reason")
  ?~  (find frag u.t)
    %-  pure:m
    (fail "{(trip what)}/{(scow %p who)}: {u.t} -- does not say {frag}")
  (pure:m pass)
::
++  admitted
  |=  [what=@tas who=ship]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  t=(unit tape)  bind:m  (why-of what who)
  ?~  t  (pure:m pass)
  %-  pure:m
  (fail "{(trip what)}/{(scow %p who)} is not admitted: {u.t}")
::  distinct planet points, for the many-claims-at-once check
::
++  pt  |=(n=@ud `@p`(add 65.536 n))
::
++  pass  `res`[& ~]
++  fail  |=(why=tape `res`[| why])
::  poke %fhlo-escrow; ~ on ack, the nack's tang on refusal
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
++  say
  |=  t=tang
  ^-  tape
  ?~  t  "no reason"
  ~(ram re i.t)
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
::  §20 refused, AND the refusal says what it should.  /x/admit no
::  longer carries the wallet's sentence, so where a notice matters it is
::  read out of the nack itself.
::
++  nof
  |=  [a=action frag=tape]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  r=(unit tang)  bind:m  (try %fhlo-escrow-action !>(a))
  ?~  r  (pure:m (fail "{<-.a>} was accepted, expected refusal"))
  =/  t  (say u.r)
  ?~  (find frag t)
    (pure:m (fail "{<-.a>}: {t} -- does not say {frag}"))
  (pure:m pass)
::
++  ok   |=(a=action (expect & %fhlo-escrow-action !>(a)))
++  no   |=(a=action (expect | %fhlo-escrow-action !>(a)))
++  aok  |=(a=admin (expect & %fhlo-escrow-admin !>(a)))
++  ano  |=(a=admin (expect | %fhlo-escrow-admin !>(a)))
::
++  tot  (scry totals /gx/fhlo-escrow/totals/noun)
++  sta  (scry status /gx/fhlo-escrow/status/noun)
++  accts
  =/  m  (strand ,(list [account amount]))
  ^-  form:m
  ;<  =bowl:spider  bind:m  get-bowl
  %-  pure:m
  .^  (list [account amount])
      %gx
      /(scot %p our.bowl)/fhlo-escrow/(scot %da now.bowl)/accounts/noun
  ==
::
++  bal-path
  |=  a=account
  ^-  path
  ?-  -.a
    ?(%airdrop-pool %reserve %llc %withdrawn)  /[-.a]
    ?(%l2-reserved %player %withdrawal-pending)  /[-.a]/(scot %p who.a)
    %app        /app/[app.a]/(scot %p who.a)
    %unmatched  /unmatched/(scot %ux wallet.a)
  ==
::
++  bal
  |=  [a=account want=@ud]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  got=amount  bind:m
    (scry amount (weld /gx/fhlo-escrow/balance (snoc (bal-path a) %noun)))
  ?:  =(want base.got)  (pure:m pass)
  %-  pure:m
  %-  fail
  "{<a>}: want {(a-co:co want)}, got {(a-co:co base.got)}"
::
++  wal
  |=  [who=ship want=(unit @ux)]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  got=(unit @ux)  bind:m
    (scry (unit @ux) /gx/fhlo-escrow/active/[(scot %p who)]/noun)
  ?:  =(want got)  (pure:m pass)
  (pure:m (fail "{(scow %p who)}'s active wallet is {<got>}, wanted {<want>}"))
::
::  §12 the vault: how many receipts it holds, and whether each one
::  filed under an id proves itself (the digest its own fields give, and
::  a signature that recovers the address the ledger signs with)
::
++  vct
  |=  want=@ud
  =/  m  (strand ,res)
  ^-  form:m
  ;<  got=@ud  bind:m  (scry @ud /gx/fhlo-escrow/vault/count/noun)
  ?:  =(want got)  (pure:m pass)
  (pure:m (fail "the vault holds {<got>} receipts, wanted {<want>}"))
::
++  rcpt
  |=  [id=@t want=@ud signer=(unit @ux)]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  l=(list receipt)  bind:m
    (scry (list receipt) /gx/fhlo-escrow/vault/id/[id]/noun)
  ?.  =(want (lent l))
    (pure:m (fail "{(trip id)}: {<(lent l)>} receipts in the vault, wanted {<want>}"))
  ?.  (levy l |=(r=receipt (receipt-ok r signer)))
    (pure:m (fail "{(trip id)}: a receipt in the vault does not prove itself"))
  (pure:m pass)
::  how many receipts a vault query answers with
::
++  vq
  |=  [=path want=@ud]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  l=(list receipt)  bind:m
    (scry (list receipt) (weld /gx/fhlo-escrow/vault path))
  ?:  =(want (lent l))  (pure:m pass)
  (pure:m (fail "{<path>}: {<(lent l)>} receipts, wanted {<want>}"))
::  a withdrawal permit kept in the vault, and the signer it recovers
::
++  vper
  |=  [id=@t want=? signer=(unit @ux)]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  v=(unit vault-permit)  bind:m
    (scry (unit vault-permit) /gx/fhlo-escrow/vault/permit/[id]/noun)
  ?.  =(want ?=(^ v))
    %-  pure:m
    %-  fail
    ?:  want  "no permit kept for {(trip id)}"
    "a permit is kept for {(trip id)} and should not be"
  ?~  v  (pure:m pass)
  ?.  =(signer (permit-signer permit.u.v))
    (pure:m (fail "the kept permit for {(trip id)} recovers the wrong signer"))
  (pure:m pass)
::  §14 the re-deposit's switch and depth, and its signed permit
::
::  what one purchase was for, as the ledger recorded it (the arm is
::  ++sold, not ++sale: `sale` is the TYPE, and a helper by that name
::  would shadow it everywhere below)
::
++  sold
  |=  [key=@t want=(unit sale)]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  got=(unit sale)  bind:m
    (scry (unit sale) /gx/fhlo-escrow/sale/[key]/noun)
  ?:  =(want got)  (pure:m pass)
  (pure:m (fail "sale {(trip key)}: want {<want>}, got {<got>}"))
::
++  flags
  |=  want=@ud
  =/  m  (strand ,res)
  ^-  form:m
  ;<  l=(list flag)  bind:m
    (scry (list flag) /gx/fhlo-escrow/deposit/flags/noun)
  ?:  =(want (lent l))  (pure:m pass)
  (pure:m (fail "{<(lent l)>} flags recorded, wanted {<want>}"))
::
++  grd
  |=  want=guard-view
  =/  m  (strand ,res)
  ^-  form:m
  ;<  got=guard-view  bind:m
    (scry guard-view /gx/fhlo-escrow/guard/noun)
  ?:  =(want got)  (pure:m pass)
  (pure:m (fail "guard: want {<want>}, got {<got>}"))
::
++  dep
  |=  [on=? blocks=@ud pending=@ud recorded=@ud]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  v=deposit-view  bind:m
    (scry deposit-view /gx/fhlo-escrow/deposit/settings/noun)
  ?.  =(on on.v)
    (pure:m (fail "re-deposit is {<on.v>}, wanted {<on>}"))
  ?.  =(blocks min-confirms.v)
    (pure:m (fail "{<min-confirms.v>} blocks, wanted {<blocks>}"))
  ?.  =(pending pending.v)
    (pure:m (fail "{<pending.v>} deposits pending, wanted {<pending>}"))
  ?.  =(recorded flags.v)
    (pure:m (fail "{<flags.v>} flags recorded, wanted {<recorded>}"))
  (pure:m pass)
::
++  dper
  |=  [id=@t want=? signer=(unit @ux)]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  v=(unit deposit-permit)  bind:m
    (scry (unit deposit-permit) /gx/fhlo-escrow/vault/deposit/[id]/noun)
  ?.  =(want ?=(^ v))
    %-  pure:m
    %-  fail
    ?:(want "no deposit permit for {(trip id)}" "a deposit permit exists for {(trip id)}")
  ?~  v  (pure:m pass)
  ?.  =(signer (deposit-signer u.v))
    (pure:m (fail "the deposit permit for {(trip id)} recovers the wrong signer"))
  (pure:m pass)
::  §13 rule 31: the badge a reader sees, and how many are on file
::
++  bdg-none
  |=  app=@tas
  =/  m  (strand ,res)
  ^-  form:m
  ;<  v=(unit badge-view)  bind:m
    (scry (unit badge-view) /gx/fhlo-escrow/badge/[app]/noun)
  ?~  v  (pure:m pass)
  (pure:m (fail "%{(trip app)} has a badge and should not"))
::
++  bdg
  |=  [app=@tas who=ship hash=@ux ein=?]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  v=(unit badge-view)  bind:m
    (scry (unit badge-view) /gx/fhlo-escrow/badge/[app]/noun)
  ?~  v  (pure:m (fail "%{(trip app)} has no badge"))
  ?.  =(who who.u.v)
    (pure:m (fail "%{(trip app)} is {<who.u.v>}'s, wanted {<who>}"))
  ?.  =(hash proof-hash.u.v)
    (pure:m (fail "%{(trip app)}'s proof hash is {<proof-hash.u.v>}"))
  ?.  =(ein has-ein.u.v)
    (pure:m (fail "%{(trip app)}'s EIN on file: {<has-ein.u.v>}"))
  (pure:m pass)
::
++  hist
  |=  [app=@tas want=@ud]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  l=(list badge-view)  bind:m
    (scry (list badge-view) /gx/fhlo-escrow/badge/[app]/history/noun)
  ?:  =(want (lent l))  (pure:m pass)
  (pure:m (fail "%{(trip app)} has {<(lent l)>} badges on file, wanted {<want>}"))
::
++  chk
  |=  want=@ud
  =/  m  (strand ,res)
  ^-  form:m
  ;<  got=(map @t @da)  bind:m
    (scry (map @t @da) /gx/fhlo-escrow/checking/noun)
  ?:  =(want ~(wyt by got))  (pure:m pass)
  (pure:m (fail "{<~(wyt by got)>} checks in flight, wanted {<want>}"))
::
++  halted
  |=  want=?
  =/  m  (strand ,res)
  ^-  form:m
  ;<  s=status  bind:m  sta
  ?:  =(want ?=(^ halted.s))  (pure:m pass)
  (pure:m (fail ?:(want "expected halted" "expected not halted")))
::  run steps in order, stop at the first failure
::
++  all
  |=  steps=(list form:rm)
  =/  m  (strand ,res)
  ^-  form:m
  ?~  steps  (pure:m pass)
  ;<  r=res  bind:m  i.steps
  ?.  ok.r  (pure:m r)
  (all t.steps)
::  I1, I2, I3 by scry
::
++  inv
  =/  m  (strand ,res)
  ^-  form:m
  ;<  t=totals  bind:m  tot
  ?:  &(i1.t i2.t i3.t)  (pure:m pass)
  (pure:m (fail "invariants i1={<i1.t>} i2={<i2.t>} i3={<i3.t>}"))
::
++  c1
  =/  m  (strand ,res)
  ^-  form:m
  ;<  t=totals  bind:m  tot
  ?.  =(base.genesis.t (add pool-gen res-gen))
    (pure:m (fail "genesis total {(a-co:co base.genesis.t)}"))
  %-  all
  :~  (bal [%airdrop-pool ~] pool-gen)
      (bal [%reserve ~] res-gen)
      (halted |)
  ==
::
++  c2
  %-  all
  :~  (ok [%claim-airdrop p1 &])
      (bal [%player p1] claim)
      (bal [%airdrop-pool ~] (sub pool-gen claim))
      (no [%claim-airdrop p1 &])
      (bal [%player p1] claim)
  ==
::
++  c3
  %-  all
  :~  (no [%claim-airdrop moon &])
      (no [%claim-airdrop comet &])
      (bal [%airdrop-pool ~] (sub pool-gen claim))
  ==
::
++  c4
  %-  all
  :~  (ok [%claim-airdrop p2 |])
      (bal [%l2-reserved p2] claim)
      (bal [%player p2] 0)
      (ok [%promote-l2 p2])
      (bal [%l2-reserved p2] 0)
      (bal [%player p2] claim)
  ==
::
::  rule 27: whole balances into an app; there is no amount to get wrong
::
::  §20 (Mike, 14 December 2026) WHY THESE SAY %test-move-in.  A move
::  into an app is the player's OWN poke now, and a thread running on the
::  host cannot send one for ~sampel-palnet: it can only poke as the ship
::  it runs on.  %test-move-in is the sandbox's stand-in -- the same
::  legs, the same ++move-in-legs, the same ++commit, under its own
::  journal kind -- so these checks still measure rule 27's arithmetic
::  exactly as they did.  The AUTHORIZATION is check 25's business, and
::  check 25 does it with the one player whose own poke this thread can
::  actually make: our own ship.
::
++  c5
  %-  all
  :~  (aok [%test-move-in %demo p1 nocap])
      (bal [%app %demo p1] claim)
      (bal [%player p1] 0)
      (ano [%test-move-in %demo p1 nocap])
      (aok [%test-move-in %demo p2 nocap])
      (bal [%app %demo p2] claim)
  ==
::  rules 11-12 and §15: a receipt from the app's agent names the app,
::  names which of the four things was sold, and carries THE VENDOR'S OWN
::  SIGNATURE -- every purchase does now, whoever is paying (Mike, 13
::  December 2026).  Applied once; unsigned, short, a moon or a comet AS
::  THE VENDOR, and another app's receipt are all refused.
::
++  c6
  %-  all
  :~  ::  §15: a vendor must be able to SIGN, so both of these wallets
      ::  are real keys' addresses from here on, and the first wallet a
      ::  ship links is the one its receipts are signed with
      (ok [%link vadr p1 ~])
      (ok [%link wadr p2 ~])
      ::  no signature, no purchase: escrow will not move ship to ship
      (no [%receipt 'r1' %demo ~[[p1 p2 (f 2)]] ~ %good])
      (bal [%app %demo p1] (f 6.162))
      (ok [%receipt 'r1' %demo ~[[p1 p2 (f 2)]] (vsig wkey %demo 'r1' p1 p2 (f 2) %good) %good])
      (bal [%app %demo p1] (f 6.160))
      (bal [%app %demo p2] (f 6.164))
      (sold 'demo/r1' `%good)
      ::  the same id twice, whatever it says it sold
      (no [%receipt 'r1' %demo ~[[p1 p2 (f 2)]] (vsig wkey %demo 'r1' p1 p2 (f 2) %good) %good])
      (no [%receipt 'r1' %demo ~[[p1 p2 (f 2)]] (vsig wkey %demo 'r1' p1 p2 (f 2) %service) %service])
      ::  short
      (no [%receipt 'r2' %demo ~[[p1 p2 (f 7.000)]] (vsig wkey %demo 'r2' p1 p2 (f 7.000) %good) %good])
      ::  a moon and a comet may not be the vendor, signature or not
      (no [%receipt 'r3' %demo ~[[p1 moon (f 1)]] ~ %service])
      (no [%receipt 'r4' %demo ~[[p1 comet (f 1)]] ~ %service])
      ::  another app, where p1 holds nothing
      (no [%receipt 'r5' %other ~[[p1 p2 (f 1)]] (vsig wkey %other 'r5' p1 p2 (f 1) %good) %good])
      (bal [%app %demo p1] (f 6.160))
  ==
::  between apps needs the agent of BOTH; out is whole too
::
++  c7
  =/  m  (strand ,res)
  ^-  form:m
  ;<  our=@p  bind:m  get-our
  %-  all
  :~  (no [%move-between %demo %other p1])
      (aok [%allow our (~(put in all-roles) [%app-agent %other])])
      (ok [%move-between %demo %other p1])
      (bal [%app %demo p1] 0)
      (bal [%app %other p1] (f 6.160))
      (ok [%move-out %other p1])
      (bal [%player p1] (f 6.160))
      (ok [%move-out %demo p2])
      (bal [%player p2] (f 6.164))
      (no [%move-out %demo p2])
  ==
::  observed wallets rise as top-ups land on chain (§8)
::
++  c8
  %-  all
  :~  (aok [%set-wallets (add pool-gen res-gen) (f 10.000)])
      ::  rule 25: built, and OFF until counsel signs off
      (no [%top-up 0xaa vadr (f 500)])
      (bal [%player p1] (f 6.160))
      (aok [%set-top-up &])
      (ok [%top-up 0xaa vadr (f 500)])
      (bal [%player p1] (f 6.660))
      (no [%top-up 0xaa vadr (f 500)])
      (bal [%player p1] (f 6.660))
  ==
::
++  c9
  %-  all
  :~  (ok [%top-up 0xbb 0x2b (f 300)])
      (bal [%unmatched 0x2b] (f 300))
      ::  a SECOND wallet for p2: the link sweeps what landed on it, and
      ::  the active one does not move (that is only %activate)
      (ok [%link 0x2b p2 ~])
      (bal [%unmatched 0x2b] 0)
      (bal [%player p2] (f 6.464))
  ==
::
++  c10
  %-  all
  :~  (ok [%lot-pending 1 p1])
      (ok [%lot-paid 1 (usd 6.162)])
      (bal [%reserve ~] (sub res-gen claim))
      (bal [%player p1] (f 12.822))
      (no [%lot-paid 1 (usd 6.162)])
      (bal [%reserve ~] (sub res-gen claim))
  ==
::
++  c11
  =/  m  (strand ,res)
  ^-  form:m
  ;<  t0=totals  bind:m  tot
  ;<  r=res  bind:m
    %-  all
    :~  (ok [%withdraw-request 'w1' p1 (f 100) ~ 0])
        (ok [%withdraw-confirm 'w1'])
        (bal [%withdrawn ~] (f 100))
    ==
  ?.  ok.r  (pure:m r)
  ;<  t1=totals  bind:m  tot
  ?.  =(base.custody.t1 (sub base.custody.t0 (f 100)))
    (pure:m (fail "custody did not fall by 100"))
  ?.  =(base.withdrawn.t1 (add base.withdrawn.t0 (f 100)))
    (pure:m (fail "withdrawn did not rise by 100"))
  (pure:m pass)
::
++  c12
  =/  m  (strand ,res)
  ^-  form:m
  ;<  a0=(list [account amount])  bind:m
    accts
  ;<  r=res  bind:m
    %-  all
    :~  (aok [%test-skew [%player p1] (f 50)])
        (halted &)
    ==
  ?.  ok.r  (pure:m r)
  ;<  a1=(list [account amount])  bind:m
    accts
  ?.  =((malt a0) (malt a1))
    (pure:m (fail "balances changed by %test-skew"))
  %-  all
  :~  (ano [%test-move-in %demo p1 nocap])
      (aok [%resume ~])
      (halted |)
  ==
::
++  c13
  %-  all
  :~  (aok [%set-wallets 1 0])
      (halted &)
      (aok [%set-wallets (add pool-gen res-gen) (f 10.000)])
      (aok [%resume ~])
      (halted |)
  ==
::
::  §20 the role gate is what %deny takes away, so what this check
::  measures is an arm that is still behind it.  A move into an app never
::  was the right one to measure: it is not behind the gate any more, and
::  it is refused here for its own reason -- our is not p1 -- which is
::  worth seeing in the same breath.
::
++  c14
  =/  m  (strand ,res)
  ^-  form:m
  ;<  our=@p  bind:m  get-our
  %-  all
  :~  (aok [%deny our])
      ::  the app agent's own arms, gone with the role
      (no [%move-out %demo p1])
      (no [%receipt 'r-deny' %demo ~[[p1 p2 (f 1)]] ~ %service])
      ::  and a move in, refused by §20 whatever the roles say
      (nof [%move-in %demo p1 nocap] "only on the poke of the ship")
  ==
::
::  rules 13-16: a planet grants to ITS OWN moon; the moon cannot be paid
::  and can withdraw.  Then a transfer inside an app (rule 12), once.
::  Our was denied in check 14, so it is allowed again first.
::
++  c15
  =/  m  (strand ,res)
  ^-  form:m
  ;<  our=@p  bind:m  get-our
  %-  all
  :~  (aok [%allow our all-roles])
      (ok [%grant 'g1' p1 m1 (f 100)])
      (bal [%player p1] (f 12.622))
      (bal [%player m1] (f 100))
      (no [%grant 'g1' p1 m1 (f 100)])
      ::  each planet its own grant-id space (19 December 2026): p1 has
      ::  used 'g1', and p2's own 'g1' to p2's own moon is still taken
      (ok [%grant 'g1' p2 m2 (f 2)])
      (bal [%player m2] (f 2))
      (no [%grant 'g1' p2 m2 (f 2)])
      (no [%grant 'g2' p1 moon (f 1)])
      (no [%grant 'g3' p2 m1 (f 1)])
      (no [%grant 'g4' m1 p1 (f 1)])
      ::  rule 12 as amended (Mike, 12 December 2026): a moon may BUY,
      ::  so the refusal that stands here is being PAID.  Check 18 takes
      ::  the buying side, the whole-balance move and the app's return.
      (no [%transfer 't0' %demo p1 m1 (f 1) ~ %service])
      (aok [%test-move-in %demo p1 nocap])
      (ok [%transfer 't1' %demo p1 p2 (f 100) (vsig wkey %demo 't1' p1 p2 (f 100) %experience) %experience])
      (bal [%app %demo p1] (f 12.522))
      (bal [%app %demo p2] (f 100))
      (no [%transfer 't1' %demo p1 p2 (f 100) (vsig wkey %demo 't1' p1 p2 (f 100) %experience) %experience])
      (no [%transfer 't2' %demo p1 comet (f 1) ~ %good])
      (ok [%withdraw-request 'wm' m1 (f 100) ~ 0])
      (ok [%withdraw-confirm 'wm'])
      (bal [%player m1] 0)
  ==
::
::  §6 %lot-pending: Reserve must cover every pending lot plus one.
::  At genesis reserve the refusal needs ~317,000 pending lots, so this
::  checks that two pending lots stand at once and both are paid.
::
++  c16
  =/  m  (strand ,res)
  ^-  form:m
  ;<  our=@p  bind:m  get-our
  %-  all
  :~  (aok [%allow our (silt `(list role)`~[%auction %auction-pay])])
      (ok [%lot-pending 2 p1])
      (ok [%lot-pending 3 p2])
      (no [%lot-pending 4 p1])
      (ok [%lot-paid 2 (usd 6.162)])
      (ok [%lot-paid 3 (usd 6.162)])
      (bal [%reserve ~] (sub res-gen (mul 3 claim)))
      (bal [%player p1] (f 6.162))
      ::  12,626 less the 2 p2 granted its own moon in check 15
      (bal [%player p2] (f 12.624))
  ==
::
::  rule 18: only L1 planets, stars and galaxies take a lot.  A moon's
::  and a comet's are refused by the ledger itself, whatever the auction
::  allowed; a star's is taken, and paid out of reserve like any other.
::
++  c17
  %-  all
  :~  (no [%lot-pending 5 m1])
      (no [%lot-pending 6 comet])
      (ok [%lot-pending 7 star])
      (ok [%lot-paid 7 (usd 6.162)])
      (bal [%player star] (f 6.162))
      (bal [%reserve ~] (sub res-gen (mul 4 claim)))
  ==
::
::  rule 12 as amended (Mike, 12 December 2026): a moon may BUY a service
::  and take the signed receipt, and may move its whole balance into a
::  game app that gives back what is left (27).  It may never SELL one,
::  never grant, and never bid (15, 18).  Each subscription charge is a
::  separate purchase with its own receipt id.
::
++  c18
  =/  m  (strand ,res)
  ^-  form:m
  ;<  our=@p  bind:m  get-our
  %-  all
  :~  (aok [%allow our all-roles])
      ::  its planet grants it something to spend (13)
      (ok [%grant 'g5' p1 m1 (f 40)])
      (bal [%player m1] (f 40))
      ::  rule 27: the WHOLE balance into the app, nothing partial
      (aok [%test-move-in %demo m1 nocap])
      (bal [%player m1] 0)
      (bal [%app %demo m1] (f 40))
      ::  it buys: the receipt debits the moon and credits the vendor,
      ::  and the VENDOR signed it (rule 15 as Mike put it) -- check 21
      ::  is where the unsigned and wrongly signed forms are refused
      (ok [%receipt 'r6' %demo ~[[m1 p1 (f 10)]] (vsig vkey %demo 'r6' m1 p1 (f 10) %service) %service])
      (bal [%app %demo m1] (f 30))
      (bal [%app %demo p1] (f 12.532))
      ::  the subscription's next charge is its own purchase, its own id
      (ok [%receipt 'r7' %demo ~[[m1 p1 (f 10)]] (vsig vkey %demo 'r7' m1 p1 (f 10) %subscription) %subscription])
      (bal [%app %demo m1] (f 20))
      (bal [%app %demo p1] (f 12.542))
      ::  and one receipt is applied once, however often it arrives
      (no [%receipt 'r7' %demo ~[[m1 p1 (f 10)]] (vsig vkey %demo 'r7' m1 p1 (f 10) %subscription) %subscription])
      (bal [%app %demo m1] (f 20))
      ::  but a moon may never SELL: no line credits a moon
      (no [%receipt 'r8' %demo ~[[p1 m1 (f 1)]] ~ %good])
      (no [%transfer 't3' %demo p1 m1 (f 1) ~ %good])
      ::  nor may a comet buy
      (no [%receipt 'r9' %demo ~[[comet p1 (f 1)]] ~ %good])
      ::  the app gives back what is left, whole (27)
      (ok [%move-out %demo m1])
      (bal [%player m1] (f 20))
      (bal [%app %demo m1] 0)
      ::  it still may not bid (18) and still may not grant (14, 15)
      (no [%lot-pending 8 m1])
      (no [%grant 'g6' m1 p1 (f 1)])
      ::  and what it kept is its own: a moon withdraws (16)
      (ok [%withdraw-request 'wm2' m1 (f 20) ~ 0])
      (ok [%withdraw-confirm 'wm2'])
      (bal [%player m1] 0)
  ==
::
::  Mike, 13 December 2026, two changes.  (a) A ship may link any number
::  of wallets and exactly one is active; a second link no longer blocks
::  a withdrawal, which is the bug this fixes.  (b) A pending withdrawal
::  expires, and expiry ASKS ETHEREUM whether the vault ever paid the id:
::  with no node, or no readable answer, NOTHING goes back.
::
++  c19
  =/  m  (strand ,res)
  ^-  form:m
  ;<  our=@p  bind:m  get-our
  ;<  r=res  bind:m
    %-  all
    :~  (aok [%allow our all-roles])
        ::  p1 linked vadr back in check 8, so that is its active wallet
        (wal p1 `vadr)
        ::  a second wallet is taken, and changes nothing by itself
        (ok [%link 0x11 p1 ~])
        (wal p1 `vadr)
        ::  and a third
        (ok [%link 0x12 p1 ~])
        (wal p1 `vadr)
        ::  the ship chooses which one its permits pay
        (ok [%activate 0x11 p1])
        (wal p1 `0x11)
        ::  the same one twice is refused, and so is another ship's
        (no [%activate 0x11 p1])
        (no [%activate wadr p1])
        (no [%activate 0x99 p1])
        (wal p1 `0x11)
        ::  a wallet still belongs to ONE ship
        (no [%link vadr p2 ~])
        ::  a ship with no wallet at all has no active one
        (wal star ~)
        ::  and back to the wallet p1 signs its receipts with, WHILE IT
        ::  STILL MAY: red-team finding 1 freezes a ship's target while it
        ::  has a withdrawal open, and the next line opens one that never
        ::  closes.  This used to sit at the end of the check, after 'w3'
        ::  was hanging -- which is the move the finding turns into a
        ::  redirect, so it belongs here or nowhere.
        (ok [%activate vadr p1])
        (wal p1 `vadr)
        ::  expiry: an id nobody is waiting on
        (no [%withdraw-expire 'nope'])
        ::  a fresh withdrawal, and with no node the check cannot be made
        (ok [%withdraw-request 'w3' p1 (f 100) ~ 0])
        (bal [%withdrawal-pending p1] (f 100))
        (no [%withdraw-expire 'w3'])
        (bal [%withdrawal-pending p1] (f 100))
        (chk 0)
    ==
  ?.  ok.r  (pure:m r)
  ::  now a node that cannot answer, and a one-second window
  ;<  r2=res  bind:m
    %-  all
    :~  (aok [%set-rpc 'http://127.0.0.1:1/'])
        (aok [%set-rpc-2 'http://127.0.0.1:2/'])
        (aok [%set-permit-window ~s1])
    ==
  ?.  ok.r2  (pure:m r2)
  ;<  ~  bind:m  (sleep ~s3)
  ;<  r3=res  bind:m
    %-  all
    :~  ::  the window has run out, so the check starts
        (ok [%withdraw-expire 'w3'])
        ::  and while it is in flight the id cannot be asked again
        (no [%withdraw-expire 'w3'])
    ==
  ?.  ok.r3  (pure:m r3)
  ;<  ~  bind:m  (sleep ~s8)
  ::  the node never answered, so NOTHING went back: still pending
  %-  all
  :~  (bal [%withdrawal-pending p1] (f 100))
      (bal [%player p1] (f 6.022))
      ::  and the window goes back to something a person could use
      (aok [%set-permit-window ~d7])
      ::  RED-TEAM FINDING 1 (17 December 2026) IS VISIBLE HERE, and this
      ::  is the one place in this desk where its cost shows.  'w3' is
      ::  still pending -- deliberately: the node never answered, and no
      ::  readable answer returns nothing -- so p1 has a withdrawal OPEN,
      ::  and no wallet of a ship with an open withdrawal may be
      ::  activated.  Until today this step switched p1 back to vadr with
      ::  'w3' hanging, which is exactly the move the finding turns into
      ::  a redirect.
      ::
      ::  THE COST, stated rather than hidden: a withdrawal the chain
      ::  cannot be read about freezes that ship's wallet switching for
      ::  as long as it hangs.  It is no worse than what already happens
      ::  to the BALANCE -- the same withdrawal holds (f 100) in
      ::  %withdrawal-pending over the same window -- and inside the hold
      ::  the ship can call it off itself and switch freely afterwards.
      ::  RED-TEAM FINDING 1 (17 December 2026), and the one place in this
      ::  desk where its cost shows.  'w3' is still pending -- deliberately:
      ::  the node never answered, and no readable answer returns nothing --
      ::  so p1 has a withdrawal OPEN, and no wallet of a ship with an open
      ::  withdrawal may be activated.  The target is frozen where it was.
      ::
      ::  THE COST, stated rather than hidden: a withdrawal the chain cannot
      ::  be read about freezes that ship's wallet switching for as long as
      ::  it hangs.  It is no worse than what already happens to the BALANCE
      ::  -- the same withdrawal holds (f 100) in %withdrawal-pending over
      ::  the same window -- and inside a hold the ship can call it off
      ::  itself (%withdraw-cancel) and switch freely afterwards.
      (no [%activate 0x11 p1])
      (wal p1 `vadr)
  ==
::
::  §13 RULE 31 IS OPTIONAL (Mike, 13 December 2026): "any planet or star
::  may sell, registered or not; registration just adds the public badge."
::  So money moves into %unreg with no badge at all, and what this check
::  proves is the badge itself: entity type, state and state business id,
::  all three public with a registry lookup, and an image or PDF of the
::  proof, of which escrow keeps the HASH -- so a later edit of that file
::  shows, and the old hash stays on record.  The EIN is on file and on
::  no path.  A registration that wants for anything is still refused: an
::  optional badge that says something must say the truth.
::
++  c20
  =/  m  (strand ,res)
  ^-  form:m
  ;<  our=@p  bind:m  get-our
  %-  all
  :~  (aok [%allow our all-roles])
      ::  NO BADGE, AND THE MONEY MOVES ANYWAY (13 December 2026): the
      ::  registration gates nothing, so %unreg takes a whole balance
      ::  with nothing on file, and gives it back
      (aok [%test-move-in %unreg p1 nocap])
      (bal [%app %unreg p1] (f 6.022))
      (ok [%move-out %unreg p1])
      ::  what is still refused there is the UNSIGNED purchase (§15),
      ::  which has nothing to do with the badge
      (no [%receipt 'r20' %unreg ~[[p1 p2 (f 1)]] ~ %good])
      ::  a registration that wants for anything is not a registration
      (no [%register-vendor (reg-of %unreg p1 0x0)])
      (no [%register-vendor (reg-of %unreg m1 0xbbbb.0001)])
      (no [%register-vendor [%unreg p1 %llc %ca '201912345678' 'https://x/' 0xbbbb.0001 'application/zip' ~]])
      (no [%register-vendor [%unreg p1 %$ %ca '201912345678' 'https://x/' 0xbbbb.0001 'application/pdf' ~]])
      (no [%register-vendor [%unreg p1 %llc %$ '201912345678' 'https://x/' 0xbbbb.0001 'application/pdf' ~]])
      (no [%register-vendor [%unreg p1 %llc %ca '' 'https://x/' 0xbbbb.0001 'application/pdf' ~]])
      (no [%register-vendor [%unreg p1 %llc %ca '201912345678' '' 0xbbbb.0001 'application/pdf' ~]])
      ::  and nothing was registered by any of that
      (bdg-none %unreg)
      ::  registered: the public badge appears, and the money still moves
      (ok [%register-vendor (reg-of %unreg p1 0xbbbb.0001)])
      (bdg %unreg p1 0xbbbb.0001 &)
      (hist %unreg 1)
      (aok [%test-move-in %unreg p1 nocap])
      (bal [%app %unreg p1] (f 6.022))
      ::  the same registration again says nothing new
      (no [%register-vendor (reg-of %unreg p1 0xbbbb.0001)])
      ::  AN EDITED PROOF FILE SHOWS: a new hash, and both on record
      (ok [%register-vendor (reg-of %unreg p1 0xbbbb.0002)])
      (bdg %unreg p1 0xbbbb.0002 &)
      (hist %unreg 2)
      ::  an app belongs to the planet that registered it
      (no [%register-vendor (reg-of %unreg p2 0xbbbb.0003)])
      ::  Mike, 13 December 2026: "Star are allowed."  A star's app
      ::  registers like a planet's; a galaxy's does not, and a moon's
      ::  and a comet's never.
      (ok [%register-vendor (reg-of %starapp star 0xcccc.0001)])
      (bdg %starapp star 0xcccc.0001 &)
      (no [%register-vendor (reg-of %galapp gala 0xcccc.0002)])
      (no [%register-vendor (reg-of %moonapp m1 0xcccc.0003)])
      (no [%register-vendor (reg-of %cometapp comet 0xcccc.0004)])
      ::  and money LEAVES an app whatever its badge says: a lapsed
      ::  registration must never strand anybody's balance
      (ok [%move-out %unreg p1])
      (bal [%player p1] (f 6.022))
  ==
::
::  §12 RULE 15 as Mike put it: a moon's payment to a vendor inside an
::  app counts as a purchase ONLY if the vendor issued the signed
::  receipt.  The vendor signs the purchase itself -- app, id, buyer,
::  vendor, amount -- with the wallet it has active, and escrow checks
::  the recovery and nothing else: it holds no power here.
::
++  c21
  =/  m  (strand ,res)
  ^-  form:m
  ;<  our=@p  bind:m  get-our
  %-  all
  :~  (aok [%allow our all-roles])
      ::  its planet grants it something to spend again (13)
      (ok [%grant 'g7' p1 m1 (f 30)])
      (aok [%test-move-in %demo m1 nocap])
      (bal [%app %demo m1] (f 30))
      ::  unsigned, in either form: not a purchase
      (no [%receipt 'r10' %demo ~[[m1 p1 (f 5)]] ~ %service])
      (no [%transfer 't5' %demo m1 p1 (f 5) ~ %service])
      ::  signed by some other key: not a purchase either
      (no [%receipt 'r10' %demo ~[[m1 p1 (f 5)]] (vsig bkey %demo 'r10' m1 p1 (f 5) %service) %service])
      ::  signed by the vendor's own active wallet: a purchase
      (ok [%receipt 'r10' %demo ~[[m1 p1 (f 5)]] (vsig vkey %demo 'r10' m1 p1 (f 5) %service) %service])
      (bal [%app %demo m1] (f 25))
      ::  the signature covers THAT purchase and no other
      (no [%receipt 'r11' %demo ~[[m1 p1 (f 6)]] (vsig vkey %demo 'r11' m1 p1 (f 5) %service) %service])
      ::  a purchase is a receipt of ONE line: rule 12 makes every charge
      ::  its own purchase, so no line hides behind another
      (no [%receipt 'r12' %demo ~[[m1 p1 (f 1)] [p1 p2 (f 1)]] (vsig vkey %demo 'r12' m1 p1 (f 1) %service) %service])
      ::  the one-line form carries it too; a purchase inside an app that
      ::  names it is not the ship-to-ship transfer rule 15 forbids
      (ok [%transfer 't5' %demo m1 p1 (f 5) (vsig vkey %demo 't5' m1 p1 (f 5) %service) %service])
      (bal [%app %demo m1] (f 20))
      ::  a planet pays a planet, and it is a purchase on the same
      ::  terms: the vendor signs, or escrow will not move it (§15)
      (ok [%transfer 't6' %demo p1 p2 (f 1) (vsig wkey %demo 't6' p1 p2 (f 1) %good) %good])
      (sold 'demo/t6' `%good)
      (sold 'demo/nope' ~)
      ::  and the wrong key is no signature, whoever is paying
      (no [%transfer 't7' %demo p1 p2 (f 1) (vsig bkey %demo 't7' p1 p2 (f 1) %good) %good])
      ::  and no signature makes a moon a vendor (12, 15)
      (no [%receipt 'r13' %demo ~[[p1 m1 (f 1)]] (vsig vkey %demo 'r13' p1 m1 (f 1) %good) %good])
      ::  what is left comes back out whole (27)
      (ok [%move-out %demo m1])
      (bal [%player m1] (f 20))
      ::  THE VAULT: every movement above is in it, with its receipt, and
      ::  it can be searched by id, by ship, by app and by kind
      (rcpt 'r10' 1 ~)
      (rcpt 't5' 1 ~)
      (rcpt (crip "{(scow %p p1)}.g7") 1 ~)
      ::  a refused receipt files nothing: r11 and r12 are not in it
      (vq /id/r11/noun 0)
      (vq /id/r12/noun 0)
      ::  check 20 moved a balance into %unreg and out again TWICE --
      ::  once with no badge at all, which rule 31 no longer gates, and
      ::  once registered: four
      (vq /app/unreg/noun 4)
      ::  m1's purchases, in both forms: r6 and r7 of check 18, r10 and
      ::  t5 of this one.  Every one of them signed by the vendor.
      (vq /find/receipt/demo/[(scot %p m1)]/noun 4)
      ::  and its two whole-balance moves in (rule 15's other case).  They
      ::  are filed under %test-move-in, not %move-in, because §20 made a
      ::  move in the player's own poke and no thread on the host can send
      ::  a moon's: the sandbox arm that stood in for it says so in the
      ::  journal and in the vault, which is the point of giving it its
      ::  own kind rather than borrowing %move-in's.
      (vq /find/test-move-in/demo/[(scot %p m1)]/noun 2)
      ::  a comet has never moved anything anywhere
      (vq /ship/[(scot %p comet)]/noun 0)
      (vq /find/any/any/[(scot %p comet)]/noun 0)
  ==
::
::  §12 A SIGNER: the ledger signs its receipts and its permits, and
::  KEEPS them.  %withdraw-confirm used to delete the permit, destroying
::  the proof at the moment it became final; it does not any more, which
::  was gap 2 of withdrawal-metamask-shape.md.  The signer key is
::  sandbox-only and is unset again at the end of check 23.
::
++  c22
  =/  m  (strand ,res)
  ^-  form:m
  ;<  our=@p  bind:m  get-our
  %-  all
  :~  (aok [%allow our all-roles])
      (aok [%set-permit-domain 11.155.111 0xbeef.0001])
      (aok [%set-withdrawal-signer `skey])
      ::  a withdrawal: the permit is signed for the active wallet
      (ok [%withdraw-request 'w4' p1 (f 50) ~ 0])
      (vper 'w4' & `sadr)
      (rcpt 'w4' 1 `sadr)
      ::  it goes final -- and the permit is STILL THERE
      (ok [%withdraw-confirm 'w4'])
      (vper 'w4' & `sadr)
      ::  two receipts under that id now: the debit and the exit, both
      ::  signed, both proving themselves
      (rcpt 'w4' 2 `sadr)
      (bal [%withdrawal-pending p1] (f 100))
      ::  and the same id can never be confirmed twice
      (no [%withdraw-confirm 'w4'])
  ==
::
::  §14 THE PERMIT-GATED RE-DEPOSIT, with its switch OFF to begin with.
::  FHLO only; no buy-back; a moon never; a wallet linked to the very
::  ship; no more than that ship took out; and the credit comes only
::  from the chain, twelve blocks deep.  With no node there is no answer,
::  and no answer credits nothing.
::
++  c23
  =/  m  (strand ,res)
  ^-  form:m
  ;<  our=@p  bind:m  get-our
  ;<  r=res  bind:m
    %-  all
    :~  (aok [%allow our all-roles])
        (aok [%set-rpc ''])
        (aok [%set-rpc-2 ''])
        ::  red-team finding 12: the re-deposit contract is its own, and
        ::  never the vault (set to 0xbeef.0001 in c22)
        (ano [%set-deposit-contract 0xbeef.0001])
        (aok [%set-deposit-contract 0xbeef.0002])
        (ano [%set-permit-domain 11.155.111 0xbeef.0002])
        ::  OFF at genesis, and off means no permit is signed at all
        (dep | 12 0 0)
        (no [%deposit-request 'd1' p1 (f 10) vadr])
        (dper 'd1' | ~)
        ::  on, and the gates bite one at a time
        (aok [%set-deposit &])
        (dep & 12 0 0)
        ::  a moon never re-deposits, nor a comet
        (no [%deposit-request 'd2' m1 (f 1) vadr])
        (no [%deposit-request 'd3' comet (f 1) vadr])
        ::  the wallet must be linked to that very ship
        (no [%deposit-request 'd4' p1 (f 10) wadr])
        (no [%deposit-request 'd5' p1 (f 10) 0x0])
        ::  NO CAP and NO HOLD (Mike, 13 and 13 December 2026): p1 has
        ::  withdrawn 150, an ask of 200 is not refused, and when the
        ::  chain confirms it will credit IN FULL.  What a big one gets
        ::  is a recorded flag, which ted/deposit-credit-proof proves.
        (ok [%deposit-request 'd6' p1 (f 200) vadr])
        (dper 'd6' & `sadr)
        (dep & 12 1 0)
        (no [%deposit-request 'd7' p1 0 vadr])
        ::  a ship that never withdrew has nothing to put back
        (no [%deposit-request 'd8' star (f 1) vadr])
        ::  and now one that is allowed.  A PERMIT IS NOT A CREDIT: no
        ::  balance moves, here or on chain, until the chain says so
        (ok [%deposit-request 'd9' p1 (f 10) vadr])
        (dper 'd9' & `sadr)
        (dep & 12 2 0)
        (bal [%player p1] (f 5.942))
        (bal [%withdrawn ~] (f 270))
        ::  nothing is flagged by asking: a flag follows a CREDIT
        (flags 0)
        ::  one id, one deposit
        (no [%deposit-request 'd9' p1 (f 10) vadr])
        ::  with no node the chain cannot be asked, so nothing is credited
        (no [%deposit-check 'd9'])
        ::  nor is an id nobody is waiting on
        (no [%deposit-check 'nope'])
    ==
  ?.  ok.r  (pure:m r)
  ::  a node that cannot answer: the check starts and nothing comes back
  ;<  r2=res  bind:m
    %-  all
    :~  ::  §16 item 5: ONE node is not a quorum, so one node is no
        ::  check at all -- not even a failed one
        (aok [%set-rpc 'http://127.0.0.1:1/'])
        (no [%deposit-check 'd9'])
        ::  and the same provider twice is one provider, not two
        (aok [%set-rpc-2 'http://127.0.0.1:1/'])
        (no [%deposit-check 'd9'])
        (aok [%set-rpc-2 'http://127.0.0.1:2/'])
        ::  DESIGN.md section 30: the credit waits for a reading of W1, so
        ::  with no token contract and no W1 to ask about there is no check
        (no [%deposit-check 'd9'])
        (aok [%set-token 0xbeef.0004])
        (no [%deposit-check 'd9'])
        (aok [%reconcile %w1 0xbeef.0001])
    ==
  ?.  ok.r2  (pure:m r2)
  ;<  r3=res  bind:m
    %-  all
    :~  (ok [%deposit-check 'd9'])
        ::  and while it is in flight the id cannot be asked again
        (no [%deposit-check 'd9'])
    ==
  ?.  ok.r3  (pure:m r3)
  ;<  ~  bind:m  (sleep ~s8)
  %-  all
  :~  ::  no answer: NOTHING was credited, and the deposit stays pending
      (bal [%player p1] (f 5.942))
      (bal [%withdrawn ~] (f 270))
      (flags 0)
      (dep & 12 2 0)
      ::  and no re-deposit has ever been credited in this whole run
      (vq /kind/deposit-confirm/noun 0)
      ::  the depth is a setting, and zero blocks is not confirmation
      (aok [%set-confirms 6])
      (dep & 6 2 0)
      (ano [%set-confirms 0])
      ::  off again, and no further permit is signed
      (aok [%set-deposit |])
      (no [%deposit-request 'd10' p1 (f 10) vadr])
      (dper 'd10' | ~)
      ::  the sandbox signer goes away again; the permits it signed stay
      (aok [%set-withdrawal-signer ~])
      (vper 'w4' & `sadr)
      (dper 'd9' & `sadr)
  ==
::
::  §16 THE PERMIT'S GUARD RAILS (Mike's twelve points, 13 December
::  2026).  Everything here is provable with no chain and no node: the
::  two caps, the pause, the link signature and its expiry, the
::  no-link list, the chain-only confirmation, and THE SWITCH KEY --
::  after which no switch flips except on that key's signature, and
::  every flip leaves a receipt in the vault.
::
++  c24
  =/  m  (strand ,res)
  ^-  form:m
  ;<  our=@p  bind:m  get-our
  ;<  =bowl:spider  bind:m  get-bowl
  =/  dl  `@ud`(secs (add now.bowl ~d1))
  =/  gone  `@ud`(secs (sub now.bowl ~d1))
  ;<  r=res  bind:m
    %-  all
    :~  (aok [%allow our all-roles])
        (aok [%set-permit-window ~d7])
        ::  point 3 and 11: A WALLET IS LINKED ONLY AFTER IT SIGNS.  The
        ::  requirement is on at genesis; the checks above turned it off
        ::  in the sandbox, and here it goes back on.
        (aok [%set-link-sig &])
        ::  no signature: no link
        (no [%link 0x2a p2 ~])
        ::  the wallet's own signature over a message naming THAT ship
        (ok [%link ladr p2 `(sign-link lkey p2 dl)])
        ::  another ship's message, another key's signature, an expired
        ::  one: none of them link anything
        (no [%link 0x2c p2 `(sign-link lkey p1 dl)])
        (no [%link 0x2d p2 `(sign-link bkey p2 dl)])
        (no [%link (key-address bkey) p2 `(sign-link bkey p2 gone)])
        ::  point 3: no wallet is ever linked to a contract address
        (aok [%set-no-link (silt ~[0xf100.0001 0xf100.0002])])
        (no [%link 0xf100.0001 p2 `(sign-link lkey p2 dl)])
        (no [%link 0x0 p2 `(sign-link lkey p2 dl)])
        ::  links go back to unsigned for the rest of the sandbox
        (aok [%set-link-sig |])
        ::  point 8: THE TWO CAPS.  p1 holds 6,022 and has withdrawn
        ::  150 in this run.
        (aok [%set-caps (f 50) 0])
        ::  §32 and the change left a receipt in the vault
        (rcpt (crip "{(a-co:co (f 50))}-0") 1 ~)
        (no [%withdraw-request 'k1' p1 (f 51) ~ 0])
        (ok [%withdraw-request 'k1' p1 (f 50) ~ 0])
        (ok [%withdraw-confirm 'k1'])
        ::  per day, counting what the ship already asked for inside the
        ::  window: the star has asked for nothing in this run, so its
        ::  own day starts empty and 50 + 11 is over a cap of 60
        (aok [%set-caps 0 (f 60)])
        (ok [%withdraw-request 'k2' star (f 50) ~ 0])
        (no [%withdraw-request 'k2b' star (f 11) ~ 0])
        (ok [%withdraw-request 'k2b' star (f 10) ~ 0])
        (ok [%withdraw-confirm 'k2'])
        (ok [%withdraw-confirm 'k2b'])
        ::  §32 and no lifetime cap: p1 has withdrawn 200 in this run and
        ::  is refused nothing for it
        (aok [%set-caps 0 0])
        (ok [%withdraw-request 'k3' p1 (f 1) ~ 0])
        (ok [%withdraw-confirm 'k3'])
        ::  point 8: THE PAUSE.  Nothing is signed while it is on.
        (aok [%set-paused &])
        (no [%withdraw-request 'k4' p1 (f 1) ~ 0])
        (aok [%set-paused |])
        (ok [%withdraw-request 'k4' p1 (f 1) ~ 0])
        ::  point 4: with the chain-only switch on, an agent's word does
        ::  not make a withdrawal final -- only the chain's answer does
        (aok [%set-confirm-chain &])
        (no [%withdraw-confirm 'k4'])
        (aok [%set-confirm-chain |])
        (ok [%withdraw-confirm 'k4'])
    ==
  ?.  ok.r  (pure:m r)
  ::  THE SWITCH KEY.  Setting it is the last unsigned switch decision.
  ;<  r2=res  bind:m
    %-  all
    :~  (aok [%set-switch-key `(key-address bkey)])
        ::  and now the host's own poke flips nothing
        (ano [%set-deposit &])
        (ano [%set-top-up &])
        (ano [%set-link-sig &])
        (ano [%set-confirm-chain &])
        (ano [%set-switch-key `(key-address vkey)])
        ::  an unsigned flip, a flip signed by the wrong key, an expired
        ::  flip, and a switch that does not exist
        (ano [%switch %deposit & dl ~])
        (ano [%switch %deposit & dl `(sign-switch vkey %deposit & dl)])
        (ano [%switch %deposit & gone `(sign-switch bkey %deposit & gone)])
        (ano [%switch %everything & dl `(sign-switch bkey %everything & dl)])
        ::  the real thing: signed by the switch key, and it leaves a
        ::  receipt in the vault, which the flip itself proves
        (aok [%switch %deposit & dl `(sign-switch bkey %deposit & dl)])
        (dep & 6 2 0)
        (rcpt (crip "deposit-on-{(a-co:co dl)}") 1 ~)
        ::  the same flip twice is not twice
        (ano [%switch %deposit & dl `(sign-switch bkey %deposit & dl)])
        ::  and off again, by the same key
        (aok [%switch %deposit | dl `(sign-switch bkey %deposit | dl)])
        (dep | 6 2 0)
        (rcpt (crip "deposit-off-{(a-co:co dl)}") 1 ~)
    ==
  ?.  ok.r2  (pure:m r2)
  ::  RED-TEAM FINDINGS 2 AND 6 (17 December 2026).  With the key set,
  ::  the host's own poke used to change every setting that was not an
  ::  on/off switch -- the nodes, the hold, the caps, who holds a role --
  ::  and %switch could neither flip the withdrawal signature nor carry
  ::  a new key.  Each line below that is `ano` was `aok` before the fix,
  ::  and each `aok` after the first block was `ano`.
  =/  dl2  +(dl)
  ;<  r3=res  bind:m
    %-  all
    :~  ::  the host's word moves none of them any more
        (ano [%set-rpc 'http://127.0.0.1:9/'])
        (ano [%set-rpc-2 'http://127.0.0.1:9/'])
        (ano [%set-hold ~s1])
        (ano [%set-caps 7 8])
        (ano [%set-confirms 1])
        (ano [%allow p2 all-roles])
        ::  unsigned, signed by the wrong key, or signed for another value
        (ano [%signed [%set-caps 7 8] dl ~])
        (ano [%signed [%set-caps 7 8] dl `(sign-setting vkey %set-caps "7/8" dl)])
        (ano [%signed [%set-caps 1 8] dl `(sign-setting bkey %set-caps "7/8" dl)])
        ::  the real thing, once
        (aok [%signed [%set-caps 7 8] dl `(sign-setting bkey %set-caps "7/8" dl)])
        (ano [%signed [%set-caps 7 8] dl `(sign-setting bkey %set-caps "7/8" dl)])
        ::  %deny is not a setting, and stays the host's
        (ano [%signed [%deny p2] dl `(sign-setting bkey %deny "" dl)])
        (aok [%deny p2])
        ::  FINDING 6: the withdrawal signature is a switch the key flips
        (aok [%switch %withdraw-sig & dl `(sign-switch bkey %withdraw-sig & dl)])
        (aok [%switch %withdraw-sig | dl `(sign-switch bkey %withdraw-sig | dl)])
        ::  and the key signs its successor -- never a stranger's word,
        ::  and never a removal
        (ano [%signed [%set-switch-key `vadr] dl `(sign-setting vkey %set-switch-key (scow %ux vadr) dl)])
        (ano [%signed [%set-switch-key ~] dl `(sign-setting bkey %set-switch-key "none" dl)])
        (aok [%signed [%set-switch-key `vadr] dl `(sign-setting bkey %set-switch-key (scow %ux vadr) dl)])
        ::  after which the old key flips nothing and the new one does
        (ano [%switch %deposit & dl2 `(sign-switch bkey %deposit & dl2)])
        (aok [%switch %deposit & dl2 `(sign-switch vkey %deposit & dl2)])
        (dep & 6 2 0)
    ==
  ?.  ok.r3  (pure:m r3)
  ::  what a reader may see of all of it, and not one byte of a key: the
  ::  caps the signed setting set, and the rotated key's address
  (grd [%.y 7 8 %.n `vadr %.n %.n 0 2])
::
::  §20 (Mike, 14 December 2026) A MOVE INTO AN APP IS THE PLAYER'S OWN
::  POKE.  The threat review's first finding was that a listed app agent
::  moved any player's WHOLE balance on its own word, so the blast radius
::  of one dishonest app was every balance in escrow.  The first answer
::  was a wallet signature over the move.  THIS IS THE SECOND, AND IT
::  REPLACES IT: the poke itself is the authorization, because Urbit
::  authenticates the sender and the sender cannot choose who it is.
::
::  The signature cost a thing the kernel should not charge -- a ship
::  with no wallet could not play -- and bought nothing the poke does not
::  already give.  So the wallet is asked for at a withdrawal and nowhere
::  else, and check 25 proves all three halves of that: a no-wallet ship
::  plays, an app is refused the balance, and a withdrawal without a
::  wallet is refused and told why.
::
++  c25
  =/  m  (strand ,res)
  ^-  form:m
  ;<  our=@p  bind:m  get-our
  ;<  r=res  bind:m
    %-  all
    :~  ::  a fresh ledger, so the amounts below are known exactly
        (aok [%reset ~])
        ::  §28 off by default: on here, in a sandbox, to prove the kept code
        (aok [%set-ship-moves &])
        ::  1. A SHIP WITH NO WALLET CLAIMS AND PLAYS.  Our own ship is
        ::  the one player whose own poke this thread can make, and it
        ::  has linked nothing: %reset keeps the allow-list and keeps no
        ::  links at all.
        (wal our ~)
        (ok [%claim-airdrop our &])
        (bal [%player our] claim)
        (admitted %app our)
        (ok [%move-in %demo our nocap])
        (bal [%app %demo our] claim)
        (bal [%player our] 0)
        ::  and it is in the vault under the player's own name
        (vq /find/move-in/demo/[(scot %p our)]/noun 1)
    ==
  ?.  ok.r  (pure:m r)
  ;<  r2=res  bind:m
    %-  all
    :~  ::  2. AN APP CANNOT MOVE A PLAYER'S BALANCE.  Our is the listed
        ::  agent of %demo -- the very authority the threat review found
        ::  too wide -- and p1's balance does not move for it.
        (ok [%claim-airdrop p1 &])
        (bal [%player p1] claim)
        (nof [%move-in %demo p1 nocap] "only on the poke of the ship")
        (nof [%move-in %demo p1 nocap] "~sampel-palnet")
        (bal [%player p1] claim)
        (bal [%app %demo p1] 0)
        ::  nor into any other app it runs
        (no [%move-in %unreg p1 nocap])
        (bal [%player p1] claim)
        ::  AND A WALLET CHANGES NOTHING, in either direction: p1 links
        ::  one and is still not moved by anyone else, and our still has
        ::  none and has already played
        (aok [%set-link-sig |])
        (ok [%link wadr p1 ~])
        (wal p1 `wadr)
        (no [%move-in %demo p1 nocap])
        (bal [%player p1] claim)
        (wal our ~)
        (bal [%app %demo our] claim)
        ::  an app no agent is listed for takes nothing from anybody,
        ::  because a balance inside it could never be moved on or given
        ::  back
        (nof [%move-in %nobody our nocap] "No agent is listed")
        (ano [%test-move-in %nobody p1 nocap])
    ==
  ?.  ok.r2  (pure:m r2)
  ::  3. A WITHDRAWAL IS WHERE THE WALLET IS ASKED FOR.  p2 claimed
  ::  nothing and has no wallet; the second key is the protection built
  ::  on 14 December and is on in the go-live build from genesis.
  %-  all
  :~  (aok [%set-withdraw-sig &])
      (ok [%claim-airdrop p2 &])
      (wal p2 ~)
      (nof [%withdraw-request 'w-nowal' p2 (f 1) ~ 0] "No wallet is linked")
      (nof [%withdraw-request 'w-nowal' p2 (f 1) ~ 0] "A withdrawal pays")
      ::  and the same notice says what a wallet is NOT needed for, so a
      ::  ship cannot read it and give up on a share that is already its
      (nof [%withdraw-request 'w-nowal' p2 (f 1) ~ 0] "claim a share or to play")
      (bal [%player p2] claim)
      (aok [%set-withdraw-sig |])
  ==
::  §17 THE ALLOW-LIST LEAVES A RECEIPT.  %allow and %deny set the one
::  thing that decides who may move money, and they used to set it with
::  no journal entry and no receipt at all: the permanent record was
::  silent about who was given power and when.
::
++  c26
  =/  m  (strand ,res)
  ^-  form:m
  ;<  r=res  bind:m
    %-  all
    :~  (aok [%reset ~])
        ::  the reset keeps the allow-list, so our roles are still ours
        ::  and the vault is empty: every receipt counted below is one
        ::  these pokes filed
        (vq /find/allow/any/any/noun 0)
        (vq /find/deny/any/any/noun 0)
        ::  a grant, and the receipt that records it
        (aok [%allow p1 (silt `(list role)`~[%airdrop])])
        (vq /find/allow/any/any/noun 1)
        ::  the receipt says WHAT was granted, not merely that something
        ::  was: the ship, the roles in full, and the sequence number
        (rcpt (crip "{(scow %p p1)}|airdrop|1") 1 ~)
        ::  a second grant to the same ship, with more roles, is its own
        ::  receipt -- the record is a history, not a current value
        (aok [%allow p1 (silt `(list role)`~[%airdrop %top-up])])
        (vq /find/allow/any/any/noun 2)
        (rcpt (crip "{(scow %p p1)}|airdrop,top-up|2") 1 ~)
        ::  and taking it away leaves one too, naming what was taken
        (aok [%deny p1])
        (vq /find/deny/any/any/noun 1)
        (rcpt (crip "{(scow %p p1)}|airdrop,top-up|3") 1 ~)
        ::  a ship that was never on the list: the record says so in the
        ::  only way it can, with no roles
        (aok [%deny p2])
        (rcpt (crip "{(scow %p p2)}|none|4") 1 ~)
    ==
  ?.  ok.r  (pure:m r)
  ::  AND A HALTED LEDGER CAN STILL TAKE POWER AWAY.  This is the one
  ::  thing the fix above could have broken: ++commit refuses everything
  ::  on a halted ledger, and %deny used to set the map directly and ask
  ::  nobody.  A ledger that has halted because something went wrong must
  ::  still be able to take the power away from whatever did it.
  %-  all
  :~  (aok [%allow p1 (silt `(list role)`~[%airdrop])])
      ::  halt it the way check 13 does: wallets below custody
      (ok [%claim-airdrop p1 &])
      (aok [%set-wallets 1 0])
      (halted &)
      ::  a grant is refused while halted -- nothing is urgent about
      ::  handing out more power to a ledger that has stopped
      (ano [%allow p2 (silt `(list role)`~[%airdrop])])
      ::  but taking it away works, and leaves its receipt
      (aok [%deny p1])
      (vq /find/deny/any/any/noun 3)
      ::  and the ledger is still halted: a revocation is not a resume
      (halted &)
      (aok [%set-wallets (add pool-gen res-gen) (f 10.000)])
      (aok [%resume ~])
      (halted |)
  ==
::  §18 (Mike, 14 December 2026) THE REGISTRY LOOKUP IS THE VENDOR'S OWN
::  LINK, so it is held to the official registry of the state it claims.
::  Showing a business id stays OPTIONAL -- any planet or star still
::  sells, registered or not -- and the badge means SHOWN, not verified.
::  What this check proves is that a link cannot be aimed at a site that
::  merely looks like a registry.
::
++  c27
  =/  m  (strand ,res)
  ^-  form:m
  =/  good  'https://bizfileonline.sos.ca.gov/search/business'
  ;<  r=res  bind:m
    %-  all
    :~  (aok [%reset ~])
        ::  §28 off by default: on here, in a sandbox, to prove the kept code
        (aok [%set-ship-moves &])
        ::  the official California registry, which is what reg-of uses
        (ok [%register-vendor (reg-of %demo p1 0xcccc.0001)])
        (bdg %demo p1 0xcccc.0001 &)
        ::  a look-alike that merely BEGINS with the official host
        (no [%register-vendor (rog %other p2 'https://bizfileonline.sos.ca.gov.evil.example/x')])
        ::  the oldest trick of all: the host as a username
        (no [%register-vendor (rog %other p2 'https://bizfileonline.sos.ca.gov@evil.example/x')])
        ::  a port on someone else's machine
        (no [%register-vendor (rog %other p2 'https://bizfileonline.sos.ca.gov:8443/x')])
        ::  plain http, which anybody on the wire can rewrite
        (no [%register-vendor (rog %other p2 'http://bizfileonline.sos.ca.gov/x')])
        ::  another state's real registry, for a business that says %ca
        (no [%register-vendor (rog %other p2 'https://icis.corp.delaware.gov/x')])
        ::  and nothing was registered by any of that
        (bdg-none %other)
    ==
  ?.  ok.r  (pure:m r)
  %-  all
  :~  ::  a state whose registry is not on file is refused by name,
      ::  rather than guessed at
      (no [%register-vendor [%third p2 %llc %zz '1' good 0xcccc.0002 'application/pdf' ~]])
      (bdg-none %third)
      ::  AND SHOWING ONE IS STILL OPTIONAL: an app with no badge at all
      ::  takes money exactly as check 20 proved it does
      (ok [%claim-airdrop p1 &])
      (aok [%test-move-in %unreg p1 nocap])
      (bal [%app %unreg p1] claim)
      (bdg-none %unreg)
  ==
::  §19 (Mike, 14 December 2026) ONE CLAIM FOR EACH POINT, ON DEMAND.
::  There is no daily total and no lifetime total between a ship and its
::  share: twelve points claim in the same instant here and not one is
::  turned away, and the only refusal the claim arm has is the second
::  claim from the same point.  ++pool-gen is 6,162 FHLO times 2^32 -- a
::  share for every point that can exist -- so thousands in a day is a
::  number this ledger does not notice.
::
++  c28
  %-  all
  :~  (aok [%reset ~])
      ::  §28 off by default: on here, in a sandbox, to prove the kept code
      (aok [%set-ship-moves &])
        (ok [%claim-airdrop (pt 1) &])
        (ok [%claim-airdrop (pt 2) &])
        (ok [%claim-airdrop (pt 3) &])
        (ok [%claim-airdrop (pt 4) &])
        (ok [%claim-airdrop (pt 5) &])
        (ok [%claim-airdrop (pt 6) &])
        (ok [%claim-airdrop (pt 7) &])
        (ok [%claim-airdrop (pt 8) &])
        (ok [%claim-airdrop (pt 9) &])
        (ok [%claim-airdrop (pt 10) &])
        (ok [%claim-airdrop (pt 11) &])
        (ok [%claim-airdrop (pt 12) &])
        (bal [%player (pt 1)] claim)
        (bal [%player (pt 2)] claim)
        (bal [%player (pt 3)] claim)
        (bal [%player (pt 4)] claim)
        (bal [%player (pt 5)] claim)
        (bal [%player (pt 6)] claim)
        (bal [%player (pt 7)] claim)
        (bal [%player (pt 8)] claim)
        (bal [%player (pt 9)] claim)
        (bal [%player (pt 10)] claim)
        (bal [%player (pt 11)] claim)
        (bal [%player (pt 12)] claim)
        ::  the pool paid twelve shares and nothing else moved
        (bal [%airdrop-pool ~] (sub pool-gen (mul 12 claim)))
        ::  and a SECOND claim from the first of them is refused
        (no [%claim-airdrop (pt 1) &])
        (bal [%player (pt 1)] claim)
        ::  a thirteenth point, claiming after all that, is still paid
        (ok [%claim-airdrop (pt 13) &])
        (bal [%player (pt 13)] claim)
  ==
::  §19 AND A SHIP THAT IS TURNED AWAY IS TOLD WHY, in words it can read
::  at /x/admit -- the same sentence the refusal carries.
::
++  c29
  =/  m  (strand ,res)
  ^-  form:m
  ;<  =bowl:spider  bind:m  get-bowl
  =/  dl  `@ud`(secs (add now.bowl ~d1))
  ;<  r=res  bind:m
    %-  all
    :~  (aok [%reset ~])
        ::  §28 off by default: on here, in a sandbox, to prove the kept code
        (aok [%set-ship-moves &])
        ::  1. A COMET is not an Azimuth point
        (no [%claim-airdrop comet &])
        (says %claim comet "is a comet")
        (says %claim comet "not a registered Azimuth point")
        ::  2. A MOON gets no airdrop, and is told what it may do instead
        (no [%claim-airdrop m1 &])
        (says %claim m1 "no airdrop")
        (says %claim m1 "grant")
        ::  3. AN L2 POINT: its share is set aside, not gone
        (ok [%claim-airdrop p2 |])
        (bal [%player p2] 0)
        (bal [%l2-reserved p2] claim)
        (says %claim p2 "layer 2")
        (says %claim p2 "6162 FHLO are reserved")
        (says %claim p2 "layer 1")
        ::  4. A POINT THAT HAS CLAIMED
        (ok [%claim-airdrop p1 &])
        (no [%claim-airdrop p1 &])
        (says %claim p1 "already claimed")
        (says %claim p1 "one claim for each point")
    ==
  ?.  ok.r  (pure:m r)
  %-  all
  :~  ::  5. AND THE FIFTH REASON IS GONE (§20, Mike 14 December 2026).
      ::  "No linked wallet" used to be the last way of being turned away
      ::  from playing.  A move into an app is the player's own poke now,
      ::  so a ship that has linked nothing is admitted -- planet, moon
      ::  and layer-2 point alike -- and the four reasons above are the
      ::  whole list.
      (admitted %app p1)
      (admitted %app m1)
      (admitted %app p2)
      ::  what a ship hears instead, when it asks for a balance that is
      ::  not its own: the sentence names the sender, the owner and the
      ::  rule, and it comes from ++move-src-text and nowhere else
      (nof [%move-in %demo p1 nocap] "only on the poke of the ship")
      (nof [%move-in %demo p1 nocap] "has to come from ~sampel-palnet itself")
      ::  and the words about a wallet now belong to a withdrawal, which
      ::  is the one place a wallet is needed at all
      (aok [%set-withdraw-sig &])
      (nof [%withdraw-request 'w-c29' p1 (f 1) ~ 0] "No wallet is linked")
      (aok [%set-withdraw-sig |])
  ==
::
++  run
  |=  [checks=(list [name=tape f=form:rm]) out=wall]
  =/  m  (strand ,wall)
  ^-  form:m
  ?~  checks  (pure:m out)
  ;<  r=res  bind:m  f.i.checks
  ;<  i=res  bind:m  inv
  =/  good  &(ok.r ok.i)
  =/  line=tape
    ?:  good  "PASS  {name.i.checks}"
    "FAIL  {name.i.checks}: {?:(ok.r why.i why.r)}"
  %-  (slog leaf+line ~)
  ?.  good  (pure:m (snoc out line))
  (run t.checks (snoc out line))
--
::
^-  thread:spider
|=  arg=vase
=/  m  (strand ,vase)
^-  form:m
;<  our=@p  bind:m  get-our
;<  r=res  bind:m
  %-  all
  :~  (aok [%reset ~])
      ::  §28 off by default: on here, in a sandbox, to prove the kept code
      (aok [%set-ship-moves &])
      (aok [%allow our all-roles])
      ::  §16 permit point 11: A WALLET IS LINKED ONLY AFTER IT SIGNS,
      ::  and that is ON at genesis.  Checks 1-23 predate it and link
      ::  wallets nobody holds a key to, so it is turned off here and
      ::  turned back on -- and proved both ways -- in check 24.
      (aok [%set-link-sig |])
      ::  rule 31: an app receives money only once its business is on
      ::  file, so the apps these checks use are registered first.  %unreg
      ::  is deliberately left unregistered for check 20.
      (ok [%register-vendor (reg-of %demo p1 0xaaaa.0001)])
      (ok [%register-vendor (reg-of %other p2 0xaaaa.0002)])
  ==
?.  ok.r
  =/  line  "FAIL  setup: {why.r}"
  %-  (slog leaf+line ~)
  ;<  dr=res  bind:m  (aok [%deny our])
  (pure:m !>(`wall`~[line]))
;<  out=wall  bind:m
  %+  run
    ^-  (list [name=tape f=form:rm])
    :~  ["1 genesis totals" c1]
        ["2 planet claim; claim again" c2]
        ["3 moon claim; comet claim" c3]
        ["4 L2 claim, then promote" c4]
        ["5 whole balances into an app; nothing left to move" c5]
        ["6 a receipt names the app; once; short, moon, comet, other app refused" c6]
        ["7 between apps needs both agents; out is whole" c7]
        ["8 top-up refused while off; on, then same tx again" c8]
        ["9 top-up unlinked wallet, then link" c9]
        ["10 lot pending -> paid; paid again" c10]
        ["11 withdraw request -> confirm" c11]
        ["12 %test-skew halts; %resume clears" c12]
        ["13 %set-wallets below custody halts" c13]
        ["14 %deny our: the app's arms go with the role, and a move in is refused on its own" c14]
        ["15 grant to own moon only; a moon is never paid, and withdraws; app transfer once" c15]
        ["16 two lots pending at once; both paid" c16]
        ["17 a moon's lot and a comet's refused; a star's taken" c17]
        ["18 a moon buys, plays and withdraws; it may not sell, bid or grant" c18]
        ["19 many wallets, one active; an expiry with no readable answer returns nothing" c19]
        ["20 rule 31 is OPTIONAL: no badge, money moves; an edited proof file shows; the EIN never" c20]
        ["21 rule 15: EVERY purchase needs the vendor's signature; the vault searched" c21]
        ["22 a signer: receipts and permits signed, and the permit KEPT at confirm" c22]
        ["23 re-deposit: off signs nothing; on, gated, uncapped; no answer credits nothing" c23]
        ["24 the permit's guard rails: caps, pause, signed links, the switch key" c24]
        ["25 a move in is the PLAYER'S OWN POKE: no wallet to play, no app moves it, no wallet no withdrawal" c25]
        ["26 %allow and %deny leave receipts; a halted ledger can still take power away" c26]
        ["27 the registry lookup cannot be a look-alike; showing one stays optional" c27]
        ["28 one claim per point, on demand: twelve at once, and no second claim" c28]
        ["29 the four reasons a ship is turned away, in words it can read; no wallet is not one" c29]
    ==
  ~
::  end Part A with binzod holding no role, then the verdict
;<  d=res  bind:m  (aok [%deny our])
;<  =bowl:spider  bind:m  get-bowl
=/  allow
  .^  (map ship (set role))
      %gx
      /(scot %p our.bowl)/fhlo-escrow/(scot %da now.bowl)/allow/noun
  ==
=/  checks-ok=?
  ?&  =(29 (lent out))
      (levy out |=(l=tape =("PASS" (scag 4 l))))
  ==
=/  fin=wall
  :~  ?:(ok.d "cleanup: %deny {<our>}" "FAIL  cleanup: {why.d}")
      "allow-list: {<~(tap by allow)>}"
      ?:(&(checks-ok ok.d) "ALL PASS" "FAIL")
  ==
%-  (slog (turn fin |=(l=tape leaf+l)))
(pure:m !>((weld out fin)))
