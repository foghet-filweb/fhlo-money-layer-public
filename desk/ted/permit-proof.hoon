::  ted/permit-proof: the EIP-712 withdrawal permit, on FAKE SHIPS only
::  (kernel spec rule 23: "escrow signs a permit, and the withdrawer submits
::  it and pays the gas"; permit-SPEC.md, Mike, 2026-12-08).  Extracted from
::  the branch that first carried it, with every game-side path taken out.
::
::    The escrow signs a Withdraw permit for every withdrawal it sends
::    pending, over the wallet the player linked.  Resets to genesis first,
::    so every amount below is exact.  One line per check, stopping at the
::    first FAIL, and ALL PASS only if every check and the invariants I1-I3
::    held after each one.
::
::    It needs the withdrawal signer's secret key as its argument, because
::    nothing in this repo may hold one:
::
::      -fhlo-escrow!permit-proof 0x<the throwaway test key>
::
::    The key is made on the server outside every repo, is never printed
::    here, and belongs on no real ship.  WRITE IT DOT-GROUPED IN FOURS --
::    0xb57d.2175.dbf0... and so on.  A hex literal of more than four digits
::    with no dots is not Hoon, and the dojo's answer to a line it cannot
::    parse is to leave it sitting at the prompt, unsubmitted and unremarked:
::    the thread never starts, and from outside it looks exactly like a
::    thread that ran and printed nothing.  That cost two runs on
::    13-14 December.  The chain id is 31.337 (a local
::    devnet) and the vault address is made up, so no permit this thread
::    signs could be paid on any real network even if it leaked.
::
::    Every permit it makes is printed as PERMIT lines for
::    tools/permit_check.py, which rebuilds all of it in pure Python and says
::    OK or BAD without a ship.
::
::    GAP 2, which checks 4 and 5 are now written to (Mike, 14 December
::    2026).  This thread was extracted from a branch where a
::    %withdraw-confirm DELETED the permit, and it used to assert that.  It
::    does not any more: a permit that has been spent on chain is KEPT, with
::    its fields untouched, and only the pending balance goes.
::    app/fhlo-escrow.hoon says why -- "deleting it destroyed the proof at the
::    moment it became final" -- so the evidence of what was paid outlives the
::    payment.  ++permit-kept is the mirror of ++no-permit and guards it, and
::    `issued` counts what the ledger HOLDS, not what is still unpaid.
::
/-  spider, *fhlo-escrow
/+  *strandio, *fhlo-escrow
=,  strand=strand:spider
|%
+$  res  [ok=? why=tape]
++  rm   (strand ,res)
++  one  ^~((pow 10 18))
++  f    |=(n=@ud (mul n one))
++  p1   ~sampel-palnet
++  p2   ~sampel-marsev
++  pwal  0xbeef.0000.0000.0000.0000.0000.0000.0000.0000.0002
::  the permit domain: a local devnet, and a vault that exists nowhere
::
++  chain  31.337
++  vault  0xfade.0000.0000.0000.0000.0000.0000.0000.0000.0001
::  the two hashes, as computed outside this ship.  The typehash is in
::  FhloWithdrawal.sol as a constant and in permit_check.py as a vector; the
::  domain separator is what permit_check.py computes for (chain, vault).
::  If zuse's keccak and these ever disagree, this is where it shows.
::
++  want-typehash
  ^-  @ux
  0xfcb8.c467.d33c.d0ab.1adb.038f.c9ec.16c1.
  5b0d.0fcd.1f71.30e1.4c8d.9d0a.a03e.6af8
::
++  want-domsep
  ^-  @ux
  0x6337.1cc1.a01f.b871.2036.4981.429a.55d0.
  ed33.7477.dea2.a308.ecb5.f14a.91ce.241c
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
    (send-raw-card %pass /permit %agent [our %fhlo-escrow] %poke cage)
  ^-  form:m
  |=  tin=strand-input:strand
  ?+  in.tin  `[%skip ~]
      ~  `[%wait ~]
      [~ %agent * %poke-ack *]
    ?.  =(/permit wire.u.in.tin)  `[%skip ~]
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
++  ok   |=(a=action (expect & %fhlo-escrow-action !>(a)))
++  no   |=(a=action (expect | %fhlo-escrow-action !>(a)))
++  aok  |=(a=admin (expect & %fhlo-escrow-admin !>(a)))
++  ano  |=(a=admin (expect | %fhlo-escrow-admin !>(a)))
::
++  tot  (scry totals /gx/fhlo-escrow/totals/noun)
++  pst  (scry permit-view /gx/fhlo-escrow/permit/settings/noun)
++  pall  (scry (list permit-line) /gx/fhlo-escrow/permit/all/noun)
::
++  pget
  |=  id=@t
  =/  m  (strand ,(unit permit))
  ^-  form:m
  (scry (unit permit) /gx/fhlo-escrow/permit/[id]/noun)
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
++  issued
  |=  want=@ud
  =/  m  (strand ,res)
  ^-  form:m
  ;<  v=permit-view  bind:m  pst
  ?:  =(want issued.v)  (pure:m pass)
  %-  pure:m
  (fail "{(a-co:co issued.v)} permits issued, want {(a-co:co want)}")
::  no permit for this id at all
::
++  no-permit
  |=  id=@t
  =/  m  (strand ,res)
  ^-  form:m
  ;<  pm=(unit permit)  bind:m  (pget id)
  ?~  pm  (pure:m pass)
  (pure:m (fail "{(trip id)} has a permit, expected none"))
::  ++permit-kept: gap 2.  A permit that has been spent on chain STAYS, with
::  its fields untouched, because deleting it destroyed the proof at the
::  moment it became final.  So this is the mirror of ++no-permit, and it
::  checks the two fields a reader would want years later -- who was paid and
::  how much -- rather than only that a permit is there.  It prints no PERMIT
::  lines: the signature was already printed and checked by ++permit-is when
::  the permit was signed, and permit_check.py merges by id, so one id gets
::  one set of lines.
::
++  permit-kept
  |=  [id=@t to=@ux amt=@ud]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  pm=(unit permit)  bind:m  (pget id)
  ?~  pm
    (pure:m (fail "{(trip id)}'s permit is gone; a confirmed permit is kept (gap 2)"))
  ?.  =(to to.u.pm)
    (pure:m (fail "{(trip id)}'s kept permit pays {(scow %ux to.u.pm)}, want {(scow %ux to)}"))
  ?.  =(amt amt.u.pm)
    %-  pure:m
    (fail "{(trip id)}'s kept permit is for {(a-co:co amt.u.pm)}, want {(a-co:co amt)}")
  (pure:m pass)
::  one permit, printed for tools/permit_check.py and checked here.
::
::    The console wraps a long line, so each permit goes out over several
::    short PERMIT lines, all carrying the same id; permit_check.py merges
::    them.  What is checked on this side: the fields are the withdrawal's
::    own, the id is keccak-256 of the ledger id, the digest is the EIP-712
::    digest of those fields, v is 27 or 28, s is in the low half, and the
::    signature recovers the signer's address.  What permit_check.py checks
::    is all of that again, in Python, from the printed line alone.
::
++  permit-is
  |=  [id=@t to=@ux amt=@ud]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  now=@da  bind:m  get-time
  ;<  v=permit-view  bind:m  pst
  ;<  pm=(unit permit)  bind:m  (pget id)
  ?~  pm  (pure:m (fail "no permit for {(trip id)}"))
  ?~  signer.v  (pure:m (fail "the ledger has no signer address"))
  =*  p  u.pm
  =/  lines=wall
    :~  "PERMIT id={(trip id)} to={(scow %ux to.p)} amount={(a-co:co amt.p)}"
        "PERMIT id={(trip id)} deadline={(a-co:co deadline.p)} chain={(a-co:co chain.v)} v={(a-co:co v.p)}"
        "PERMIT id={(trip id)} contract={(scow %ux contract.v)} signer={(scow %ux u.signer.v)}"
        "PERMIT id={(trip id)} id-hash={(scow %ux id.p)}"
        "PERMIT id={(trip id)} digest={(scow %ux digest.p)}"
        "PERMIT id={(trip id)} r={(scow %ux r.p)}"
        "PERMIT id={(trip id)} s={(scow %ux s.p)}"
    ==
  %-  (slog (turn lines |=(l=tape leaf+l)))
  ?.  =(to to.p)
    (pure:m (fail "{(trip id)} pays {(scow %ux to.p)}, want {(scow %ux to)}"))
  ?.  =(amt amt.p)
    (pure:m (fail "{(trip id)} is for {(a-co:co amt.p)}, want {(a-co:co amt)}"))
  ?.  =((permit-id id) id.p)
    (pure:m (fail "{(trip id)}'s bytes32 id is not keccak-256 of the ledger id"))
  ?.  =(want-typehash typehash.v)
    (pure:m (fail "the Withdraw typehash is {(scow %ux typehash.v)}"))
  ?.  =(want-domsep domain-separator.v)
    (pure:m (fail "the domain separator is {(scow %ux domain-separator.v)}"))
  ::  the deadline is in the future, and no further off than the window
  ?.  (gth deadline.p (secs now))
    (pure:m (fail "{(trip id)}'s deadline has already passed"))
  ?.  (lte deadline.p (deadline-of now window.v))
    (pure:m (fail "{(trip id)}'s deadline is beyond the permit window"))
  =/  dig
    (permit-digest chain.v contract.v to.p amt.p id.p deadline.p)
  ?.  =(dig digest.p)
    (pure:m (fail "{(trip id)}'s digest is not the EIP-712 digest of its fields"))
  ?.  ?|(=(27 v.p) =(28 v.p))
    (pure:m (fail "{(trip id)}'s v is {(a-co:co v.p)}, not 27 or 28"))
  ?:  (gte (mul 2 s.p) curve-order)
    (pure:m (fail "{(trip id)}'s s is in the upper half of the curve order"))
  =/  got  (permit-signer p)
  ?~  got
    (pure:m (fail "{(trip id)}'s signature recovers nothing"))
  ?.  =(u.signer.v u.got)
    (pure:m (fail "{(trip id)} recovers {(scow %ux u.got)}, not the signer"))
  (pure:m pass)
::  the settings, and the secret key on no path
::
++  settings-are
  |=  [c=@ud v=@ux w=@dr signed=?]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  s=permit-view  bind:m  pst
  ?.  =(c chain.s)
    (pure:m (fail "chain is {(a-co:co chain.s)}, want {(a-co:co c)}"))
  ?.  =(v contract.s)
    (pure:m (fail "the vault is {(scow %ux contract.s)}, want {(scow %ux v)}"))
  ?.  =(w window.s)
    (pure:m (fail "the window is {<window.s>}, want {<w>}"))
  ?.  =(signed ?=(^ signer.s))
    (pure:m (fail "signer is {<signer.s>}, expected signed={<signed>}"))
  (pure:m pass)
::  the journal, newest entry first
::
++  jrn
  |=  n=@ud
  =/  m  (strand ,(list entry))
  ^-  form:m
  (scry (list entry) /gx/fhlo-escrow/journal/(scot %ud n)/noun)
::  the two hashes every implementation of this permit must agree on
::
++  hashes-match
  =/  m  (strand ,res)
  ^-  form:m
  ;<  v=permit-view  bind:m  pst
  ?.  =(want-typehash typehash.v)
    (pure:m (fail "the Withdraw typehash is {(scow %ux typehash.v)}"))
  ?.  =(want-domsep domain-separator.v)
    (pure:m (fail "the domain separator is {(scow %ux domain-separator.v)}"))
  (pure:m pass)
::  the signer change is journalled by the ADDRESS it derives
::
++  signer-logged
  |=  key=@ux
  =/  m  (strand ,res)
  ^-  form:m
  ;<  v=permit-view  bind:m  pst
  ;<  js=(list entry)  bind:m  (jrn 60)
  ?~  signer.v  (pure:m (fail "no signer address"))
  =/  want=@t  (scot %ux u.signer.v)
  ?.  %+  lien  js
      |=(e=entry &(=(%set-withdrawal-signer kind.e) =(want key.e)))
    (pure:m (fail "no %set-withdrawal-signer entry keyed {(trip want)}"))
  (pure:m pass)
::  and the key itself is in nothing a reader can see: not the settings, not
::  a permit, not the journal.  (Its own type keeps it off the scry paths;
::  this is the belt as well as the braces.)
::
++  key-unprinted
  |=  key=@ux
  =/  m  (strand ,res)
  ^-  form:m
  ;<  v=permit-view  bind:m  pst
  ;<  l=(list permit-line)  bind:m  pall
  ;<  js=(list entry)  bind:m  (jrn 60)
  =/  hex=tape  (scow %ux key)
  =/  shown=tape  "{<v>} {<l>} {<js>}"
  ?^  (fand hex shown)
    (pure:m (fail "the secret key is in what a reader can scry"))
  ::  a negative control: the same search must find the key in a tape that
  ::  does hold it, or the check above is looking for nothing
  ?~  (fand hex "the key {hex} is here")
    (pure:m (fail "the search for the key finds nothing even when it is there"))
  (pure:m pass)
::  let time pass, so a deadline can go by inside a proof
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
  ;<  t=totals  bind:m  tot
  ?:  &(i1.t i2.t i3.t)  (pure:m pass)
  %-  pure:m
  %-  fail
  "invariants i1={<i1.t>} i2={<i2.t>} i3={<i3.t>}"
::  1. no signer yet: a withdrawal carries no permit, exactly as before
::
++  k1
  %-  all
  :~  (settings-are 0 0x0 ~d7 |)
      (ok [%claim-airdrop p1 &])
      (ok [%claim-airdrop p2 &])
      (ok [%withdraw-request 'w-0' p1 (f 5) ~ 0])
      (bal [%withdrawal-pending p1] (f 5))
      (no-permit 'w-0')
      (issued 0)
      (ok [%withdraw-confirm 'w-0'])
      (bal [%withdrawn ~] (f 5))
  ==
::  2. the signer and the domain
::
++  k2
  |=  key=@ux
  %-  all
  :~  ::  a permit needs a chain and a vault, not just a key
      (aok [%set-withdrawal-signer `key])
      (settings-are 0 0x0 ~d7 &)
      ::  %link grew a third field, (unit link-sig), when Mike required a
      ::  signature on a wallet link; ~ is "no signature", which is what the
      ::  ledger still accepts while %set-link-sig is off.  Without it this
      ::  thread would not compile, and a thread that does not compile says
      ::  nothing at all when the dojo runs it.
      (ok [%link pwal p1 ~])
      (no [%withdraw-request 'w-1' p1 (f 2) ~ 0])
      (aok [%set-permit-domain chain vault])
      (settings-are chain vault ~d7 &)
      ::  the two hashes every implementation must agree on
      hashes-match
      ::  the key is journalled by the address it derives, never itself
      (signer-logged key)
      (key-unprinted key)
  ==
::  3. a player's withdrawal, and its permit
::
++  k3
  %-  all
  :~  ::  p2 has a balance but no linked wallet: no permit can be signed, so
      ::  the withdrawal is refused rather than left unpayable
      (no [%withdraw-request 'w-2' p2 (f 1) ~ 0])
      (no-permit 'w-2')
      (ok [%withdraw-request 'w-1' p1 (f 2) ~ 0])
      (permit-is 'w-1' pwal (f 2))
      (bal [%withdrawal-pending p1] (f 2))
      (issued 1)
      ::  the same id twice is refused, and the permit is not re-signed
      (no [%withdraw-request 'w-1' p1 (f 2) ~ 0])
      (issued 1)
  ==
::  4. a confirm spends the permit once, and KEEPS it (gap 2)
::
::    The id is spent for ever -- a second %withdraw-confirm is refused -- but
::    the permit itself stays in the ledger with its fields untouched.  Only
::    the pending balance goes.  app/fhlo-escrow.hoon: "THE PERMIT IS KEPT:
::    deleting it destroyed the proof at the moment it became final, which was
::    gap 2 of withdrawal-metamask-shape.md."
::
++  k4
  %-  all
  :~  (ok [%withdraw-confirm 'w-1'])
      ::  the proof of what was paid survives the payment
      (permit-kept 'w-1' pwal (f 2))
      (bal [%withdrawal-pending p1] 0)
      (bal [%withdrawn ~] (f 7))
      ::  and it is still counted: `issued` is what the ledger holds, not
      ::  what is still unpaid
      (issued 1)
      ::  spent once and only once, whatever is kept
      (no [%withdraw-confirm 'w-1'])
      (permit-kept 'w-1' pwal (f 2))
      (issued 1)
  ==
::  5. the domain can move, and what is already signed still stands; the
::     signer can be taken away, and then nothing is signed
::
++  k5
  %-  all
  :~  (ok [%withdraw-request 'w-3' p1 (f 5) ~ 0])
      (permit-is 'w-3' pwal (f 5))
      (aok [%set-permit-domain chain 0xdead.0000.0000.0000.0000.0000.0000.0000.0000.0009])
      ::  still there, signed in the old domain (permit-is reads the current
      ::  domain, so it is checked before the move, above).  Two now: w-1,
      ::  kept from check 4, and w-3.
      (issued 2)
      (permit-kept 'w-1' pwal (f 2))
      (aok [%set-withdrawal-signer ~])
      (settings-are chain 0xdead.0000.0000.0000.0000.0000.0000.0000.0000.0009 ~d7 |)
      (ok [%withdraw-request 'w-4' p1 (f 1) ~ 0])
      (no-permit 'w-4')
      (ok [%withdraw-confirm 'w-3'])
      (ok [%withdraw-confirm 'w-4'])
      ::  gap 2 again, at the end of everything: w-1 and w-3 are both still
      ::  here, each with the fields it was signed with, and w-4 never had a
      ::  permit to keep because there was no signer when it was requested
      (issued 2)
      (permit-kept 'w-1' pwal (f 2))
      (permit-kept 'w-3' pwal (f 5))
      (no-permit 'w-4')
      (bal [%withdrawn ~] (f 13))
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
::  the dojo hands a thread [~ its argument]: the signer's secret key, which
::  lives outside every repo and is never printed
=+  !<([~ key=@ux] arg)
;<  our=@p  bind:m  get-our
;<  r=res  bind:m
  %-  all
  :~  (aok [%reset ~])
      (aok [%allow our (silt `(list role)`~[%airdrop %top-up %withdrawal])])
      ::  a fresh ledger REQUIRES a wallet's own signature on a link
      ::  (++fresh sets link-sig &), and this thread is about the
      ::  WITHDRAWAL permit, not about links: the wallet below is a plain
      ::  address with no key behind it, and it is only scaffolding to get
      ::  a withdrawal pending.  The link signature has its own coverage,
      ::  in escrow-proof checks 21-24, so it is switched off here.
      (aok [%set-link-sig |])
  ==
?.  ok.r
  =/  line  "FAIL  setup: {why.r}"
  %-  (slog leaf+line ~)
  (pure:m !>(`wall`~[line]))
;<  out=wall  bind:m
  %+  run
    ^-  (list [name=tape f=form:rm])
    :~  ["1 no signer: no permit, as before" k1]
        ["2 the signer and the domain" (k2 key)]
        ["3 a player's withdrawal, and its permit" k3]
        ["4 a confirm spends the permit" k4]
        ["5 the domain moves; what is signed still stands" k5]
    ==
  ~
=/  checks-ok=?
  ?&  =(5 (lent out))
      (levy out |=(l=tape =("PASS" (scag 4 l))))
  ==
;<  t=totals  bind:m  tot
;<  ps=permit-view  bind:m  pst
;<  d=res  bind:m  (aok [%deny our])
=/  fin=wall
  :~  "custody {(a-co:co base.custody.t)}, withdrawn {(a-co:co base.withdrawn.t)}"
      "permits outstanding {(a-co:co issued.ps)}, signer {<signer.ps>}"
      ?:(ok.d "cleanup: %deny {<our>}" "FAIL  cleanup: {why.d}")
      ?:(&(checks-ok ok.d) "ALL PASS" "FAIL")
  ==
%-  (slog (turn fin |=(l=tape leaf+l)))
(pure:m !>((weld out fin)))
