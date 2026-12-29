::  ted/go-live-proof: §17 (Mike, 14 December 2026) -- what the GO-LIVE
::  build has that a test build does not, and what it has lost.
::
::    The threat review of 14 December found that dbug's scry side
::    answers /x/dbug/state with the whole of ++on-save -- the withdrawal
::    signer's secret key included -- which undid the one careful thing
::    /x/backup does.  app/fhlo-escrow wraps itself in dbug only when
::    ++go-live is |, so the go-live build has no such view at all.
::
::    This thread reads ++go-live itself and asserts the two things that
::    word decides which a running ledger can be asked about: the sandbox,
::    and the reconcile brake and clock.  It says ALL PASS on a test build
::    and on a go-live build, and fails on either if the one word stops
::    deciding them.
::
::      -fhlo!go-live-proof
::
::    THE DBUG VIEW IS CHECKED BY HAND, in one line, because a scry into a
::    path an agent does not serve kills the thread that asks rather than
::    returning anything it could report:
::
::      .^(* %gx /(scot %p our)/fhlo-escrow/(scot %da now)/dbug/state/noun)
::
::    On a TEST build that hands back the whole state.  On a GO-LIVE build
::    the agent answers
::
::      "unexpected scry into %fhlo-escrow on path /x/dbug/state"
::
::    which is the view being gone, and with it the signer key's way out
::    of the pier.  Proved that way on 14 December 2026; the line is in
::    proof/five-gaps-20261214.txt.
::
/-  spider, *fhlo-escrow
/+  *strandio, *fhlo-escrow
=,  strand=strand:spider
|%
+$  res  [ok=? why=tape]
++  rm    (strand ,res)
++  pass  `res`[& ~]
++  fail  |=(why=tape `res`[| why])
++  one   ^~((pow 10 18))
::  §26 a cap no proof written before the buy-in cap can reach
++  nocap  ^~((pow 10 40))
++  claim  ^~((mul 6.162 one))
++  p1    ~sampel-palnet
++  roles
  ^-  (set role)
  (silt `(list role)`~[%airdrop [%app-agent %demo]])
::
++  try
  |=  =cage
  =/  m  (strand ,(unit tang))
  ^-  form:m
  ;<  our=@p  bind:m  get-our
  ;<  ~  bind:m
    (send-raw-card %pass /glp %agent [our %fhlo-escrow] %poke cage)
  ^-  form:m
  |=  tin=strand-input:strand
  ?+  in.tin  `[%skip ~]
      ~  `[%wait ~]
      [~ %agent * %poke-ack *]
    ?.  =(/glp wire.u.in.tin)  `[%skip ~]
    `[%done p.sign.u.in.tin]
  ==
::
++  expect
  |=  [want-ack=? =cage]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  r=(unit tang)  bind:m  (try cage)
  ?:  want-ack
    ?~  r  (pure:m pass)
    (pure:m (fail "unexpected refusal of %{(trip p.cage)}"))
  ?~  r  (pure:m (fail "%{(trip p.cage)} was accepted, expected refusal"))
  (pure:m pass)
::
::  §20 refused, AND the refusal says what it should
::
++  nof
  |=  [a=action frag=tape]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  r=(unit tang)  bind:m  (try %fhlo-escrow-action !>(a))
  ?~  r  (pure:m (fail "{<-.a>} was accepted, expected refusal"))
  =/  t  ?~(u.r "no reason" ~(ram re i.u.r))
  ?~  (find frag t)
    (pure:m (fail "{<-.a>}: {t} -- does not say {frag}"))
  (pure:m pass)
::
++  ok   |=(a=action (expect & %fhlo-escrow-action !>(a)))
++  no   |=(a=action (expect | %fhlo-escrow-action !>(a)))
++  aok  |=(a=admin (expect & %fhlo-escrow-admin !>(a)))
::  §19 what /x/admit says about a ship
::
++  why-of
  |=  [what=@tas who=ship]
  =/  m  (strand ,(unit tape))
  ^-  form:m
  ;<  =bowl:spider  bind:m  get-bowl
  %-  pure:m
  .^  (unit tape)
      %gx
      %+  weld
        /(scot %p our.bowl)/fhlo-escrow/(scot %da now.bowl)/admit
      /[what]/(scot %p who)/noun
  ==
::
++  all
  |=  steps=(list form:rm)
  =/  m  (strand ,res)
  ^-  form:m
  ?~  steps  (pure:m pass)
  ;<  r=res  bind:m  i.steps
  ?.  ok.r  (pure:m r)
  (all t.steps)
--
::
^-  thread:spider
|=  arg=vase
=/  m  (strand ,vase)
^-  form:m
;<  =bowl:spider  bind:m  get-bowl
=/  pre  /(scot %p our.bowl)/fhlo-escrow/(scot %da now.bowl)
=/  st  .^(status %gx (weld pre /status/noun))
=/  ck  .^(clock-view %gx (weld pre /clock/noun))
=/  hv  .^(hold-view %gx (weld pre /hold/noun))
::  the sandbox is the opposite of go-live, and nothing in the agent
::  turns it back on
=/  s=res
  ?:  =(go-live sandbox.st)
    (fail "go-live is {<go-live>} and the sandbox is {<sandbox.st>}")
  pass
::  and the go-live build starts with the reconcile brake and clock set,
::  where a test build starts with neither
=/  c=res
  =/  want  ?:(go-live ?!(=(`@dr`0 max.ck)) =(`@dr`0 max.ck))
  ?.  want
    (fail "go-live is {<go-live>} and the brake is {<max.ck>}")
  =/  want2  ?:(go-live ?!(=(`@dr`0 every.ck)) =(`@dr`0 every.ck))
  ?.  want2
    (fail "go-live is {<go-live>} and the clock is {<every.ck>}")
  pass
::  §18 (Mike, 14 December 2026) and the three withdrawal protections:
::  the go-live build is BORN with the hold and the second key, where a
::  test build is born with neither.  This is the same rule as the caps
::  and the brake -- a protection must not wait on somebody remembering
::  it on the day.
=/  h=res
  =/  want-hold  ?:(go-live =(~d1 span.hv) =(`@dr`0 span.hv))
  ?.  want-hold
    (fail "go-live is {<go-live>} and the hold is {<span.hv>}")
  ?.  =(go-live sig.hv)
    (fail "go-live is {<go-live>} and the second key is {<sig.hv>}")
  pass
::  §20 (Mike, 14 December 2026) AND THE WALLET RULE NO LONGER FOLLOWS
::  ++go-live AT ALL.  It used to: the test build let a no-wallet ship
::  play and the go-live build turned it away.  Mike's amendment drops
::  that requirement from BOTH builds -- a move into an app is the
::  player's own poke -- so this check asserts that the two builds behave
::  THE SAME, and a difference between them is the failure.  The wallet
::  is asked for at a withdrawal, and the hold and the second key above
::  are what measure that.
;<  w=res  bind:m
  %-  all
  :~  ::  a sandboxed ledger is reset to a known state; a go-live ledger
      ::  cannot be reset and does not need to be -- a fresh install is
      ::  the only way it exists at all
      ?:  go-live  (pure:rm pass)
      (aok [%reset ~])
      (aok [%allow our.bowl roles])
      (ok [%claim-airdrop p1 &])
  ==
::  §32 (Mike, 27 December 2026) the go-live build is born with TWO caps,
::  one lot a permit and ten lots a day, and no lifetime cap at all: the
::  view has no such figure to show.  A test build is born with neither.
::  Read after the reset above, which is what makes a test ledger fresh.
;<  gb=bowl:spider  bind:m  get-bowl
=/  gv
  .^(guard-view %gx /(scot %p our.gb)/fhlo-escrow/(scot %da now.gb)/guard/noun)
=/  k=res
  =/  lot  (mul 6.162 (pow 10 18))
  =/  want  ?:(go-live [lot (mul 10 lot)] [0 0])
  ?.  =(want [cap-permit.gv cap-day.gv])
    (fail "go-live is {<go-live>} and the caps are {<cap-permit.gv>} and {<cap-day.gv>}")
  pass
;<  a=(unit tape)  bind:m  (why-of %app p1)
;<  mv=res  bind:m
  (nof [%move-in %demo p1 nocap] "only on the poke of the ship")
=/  wallet=res
  ?.  ok.w  (fail "setting up the wallet check: {why.w}")
  ?.  ok.mv  (fail why.mv)
  ::  a ship that has linked nothing is admitted to PLAY, in either
  ::  build, and the scry says so with no reason at all
  ?^  a
    %-  fail
    "{?:(go-live "the GO-LIVE" "a test")} build turned a no-wallet ship away: {u.a}"
  pass
;<  cl=res  bind:m  (aok [%deny our.bowl])
=/  out=wall
  :~  "build       {?:(go-live "GO-LIVE" "test")}"
      "sandbox     {<sandbox.st>}"
      "brake       {<max.ck>}"
      "clock       {<every.ck>}"
      ?:(ok.s "PASS  the sandbox is the opposite of ++go-live" "FAIL  {why.s}")
      "wallet      not required to play, either build"
      "no-wallet   {?~(a "admitted" u.a)}"
      ?:(ok.c "PASS  the brake and the clock follow ++go-live" "FAIL  {why.c}")
      "hold        {<span.hv>}"
      "second key  {<sig.hv>}"
      ?:(ok.h "PASS  the hold and the second key follow ++go-live" "FAIL  {why.h}")
      ?:(ok.k "PASS  the two caps follow ++go-live, and there is no third" "FAIL  {why.k}")
      ?:  ok.wallet
        "PASS  a ship with no linked wallet plays, and no app moves its balance"
      "FAIL  {why.wallet}"
      ?:(ok.cl "cleanup: %deny our" "FAIL  cleanup: {why.cl}")
      ?:(&(ok.s ok.c ok.h ok.wallet ok.cl) "ALL PASS" "FAIL")
  ==
%-  (slog (turn out |=(l=tape leaf+l)))
(pure:m !>(out))
