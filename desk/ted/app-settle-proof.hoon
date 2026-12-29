::  ted/app-settle-proof: §24 (Mike, 14 December 2026) -- AN APP SETTLES
::  INSIDE ITSELF, on a FAKE SHIP.
::
::    Rule 12 as Mike amended it on 12 December lets a holder move its
::    whole balance into an app "to play under that app's rules, the app
::    giving back what is left".  %app-settle is the arm those rules
::    settle through, and this proof is what the kernel promises about it:
::
::      1  value moves between the holders inside one app, and ESCROW TAKES
::         NO COVER CHARGE (§28, 24 December 2026): a settlement that
::         names one is refused, and the reserve is untouched.  With
::         %set-ship-moves off, as every ledger is born, none is taken
::      2  the same settlement id is taken once, for ever, so the same
::         hand, round or trade can never be settled twice
::      3  only the app's LISTED AGENT may settle, and the moment the role
::         is taken away the arm goes with it
::      4  NOTHING LEAVES THE APP: a settlement cannot pay a holder of
::         another app, cannot reach a %player account, and cannot pay out
::         more than a holder has
::      5  A MOON MAY WIN.  ++payee-why forbids a moon from being paid,
::         because a moon may never SELL; a moon may play, and winning is
::         not selling.  The same ship a purchase turns away is welcome
::         here, and that difference is proved side by side
::      6  the app's agent can see what its holders have, by subscription
::         or by scry, because it runs on another ship and cannot read
::         this ledger's state
::      7  and what is left still comes back WHOLE, by %move-out
::      8  §26 and no settlement takes more out of a holder, net, than
::         the cap that holder named when it moved in
::
::    I1, I2 and I3 are asserted after every check.
::
::      -fhlo!app-settle-proof
::
::    THE KERNEL KNOWS NOTHING OF POKER.  There are no tables, hands or
::    seats here and there must never be: Fhloston's game logic lives in
::    Fhloston's own repo (rule 30).  What is proved here is the generic
::    arm that a game, a tournament or a market settles through.
::
/-  spider, *fhlo-escrow
/+  *strandio, *fhlo-escrow
=,  strand=strand:spider
|%
+$  res  [ok=? why=tape]
++  rm     (strand ,res)
++  pass   `res`[& ~]
++  fail   |=(why=tape `res`[| why])
++  one    ^~((pow 10 18))
::  §26 a cap no proof written before the buy-in cap can reach
++  nocap  ^~((pow 10 40))
++  claim  ^~((mul 6.162 one))
++  f      |=(n=@ud (mul n one))
++  p1     ~sampel-palnet
++  p2     ~sampel-marsev
++  m1     ~doznec-sampel-palnet
++  roles
  ^-  (set role)
  %-  silt
  `(list role)`~[%airdrop %grant [%app-agent %demo] [%app-agent %other]]
::
++  try
  |=  =cage
  =/  m  (strand ,(unit tang))
  ^-  form:m
  ;<  our=@p  bind:m  get-our
  ;<  ~  bind:m
    (send-raw-card %pass /set %agent [our %fhlo-escrow] %poke cage)
  ^-  form:m
  |=  tin=strand-input:strand
  ?+  in.tin  `[%skip ~]
      ~  `[%wait ~]
      [~ %agent * %poke-ack *]
    ?.  =(/set wire.u.in.tin)  `[%skip ~]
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
++  ok   |=(a=action (expect & %fhlo-escrow-action !>(a)))
++  no   |=(a=action (expect | %fhlo-escrow-action !>(a)))
++  aok  |=(a=admin (expect & %fhlo-escrow-admin !>(a)))
::  a refusal AND what it said
::
++  nof
  |=  [a=action frag=tape]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  r=(unit tang)  bind:m  (try %fhlo-escrow-action !>(a))
  ?~  r  (pure:m (fail "{<-.a>} was accepted, expected refusal"))
  =/  txt=tape  (zing (turn (flop u.r) |=(t=tank ~(ram re t))))
  ?^  (find frag txt)  (pure:m pass)
  (pure:m (fail "{<-.a>} was refused, but not for {frag}: {txt}"))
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
  (fail "{<a>}: want {(a-co:co want)}, got {(a-co:co base.got)}")
::
::  a balance as a number, for the checks that compare before with after
::
++  bal-of
  |=  a=account
  =/  m  (strand ,@ud)
  ^-  form:m
  ;<  got=amount  bind:m
    (scry amount (weld /gx/fhlo-escrow/balance (snoc (bal-path a) %noun)))
  (pure:m base.got)
::
++  tot
  =/  m  (strand ,totals)
  ^-  form:m
  (scry totals /gx/fhlo-escrow/totals/noun)
::  I1, I2, I3 by scry
::
++  inv
  =/  m  (strand ,res)
  ^-  form:m
  ;<  t=totals  bind:m  tot
  ?:  &(i1.t i2.t i3.t)  (pure:m pass)
  (pure:m (fail "invariants i1={<i1.t>} i2={<i2.t>} i3={<i3.t>}"))
::  §24 what the app's agent sees, by the same read its subscription
::  sends: who is in the app and what each has
::
++  view-of
  |=  app=@tas
  =/  m  (strand ,app-view)
  ^-  form:m
  (scry app-view /gx/fhlo-escrow/app/[app]/noun)
::
++  view-has
  |=  [app=@tas who=ship want=@ud]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  v=app-view  bind:m  (view-of app)
  =/  got  (~(gut by bals.v) who 0)
  ?:  =(want got)  (pure:m pass)
  %-  pure:m
  (fail "/x/app/{(trip app)} says {(scow %p who)} has {(a-co:co got)}, wanted {(a-co:co want)}")
::  how many ships the app's view names
::
++  view-size
  |=  [app=@tas want=@ud]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  v=app-view  bind:m  (view-of app)
  ?:  =(want ~(wyt by bals.v))  (pure:m pass)
  %-  pure:m
  (fail "/x/app/{(trip app)} names {<~(wyt by bals.v)>} ships, wanted {<want>}")
::  receipts in the vault under one id
::
++  rcpt
  |=  [id=@t want=@ud]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  l=(list receipt)  bind:m
    (scry (list receipt) /gx/fhlo-escrow/vault/id/[id]/noun)
  ?:  =(want (lent l))  (pure:m pass)
  %-  pure:m
  (fail "{(trip id)}: {<(lent l)>} receipts in the vault, wanted {<want>}")
::  the newest journal entries, and what kind the newest is
::
++  kind-of
  |=  [n=@ud want=@tas]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  l=(list entry)  bind:m
    (scry (list entry) /gx/fhlo-escrow/journal/[(scot %ud n)]/noun)
  ?~  l  (pure:m (fail "the journal is empty"))
  ?:  =(want kind.i.l)  (pure:m pass)
  %-  pure:m
  (fail "the newest entry is {<kind.i.l>}, wanted {<want>}")
::
++  all
  |=  steps=(list form:rm)
  =/  m  (strand ,res)
  ^-  form:m
  ?~  steps  (pure:m pass)
  ;<  r=res  bind:m  i.steps
  ?.  ok.r  (pure:m r)
  (all t.steps)
::  1  VALUE MOVES INSIDE THE APP, AND NO COVER CHARGE IS TAKEN.
::  The reserve is read FIRST, because what is proved is the change in it
::  and not a figure this thread chose.
::
++  k1
  =/  m  (strand ,res)
  ^-  form:m
  ;<  our=@p  bind:m  get-our
  ;<  rv=@ud  bind:m  (bal-of [%reserve ~])
  %-  all
  :~  ::  a ledger as it is born refuses every settlement between ships
      (aok [%set-ship-moves |])
      (nof [%app-settle %demo 's1' ~[[p1 p2 (f 100)]] ~] "only ship-to-ship transfer")
      (aok [%set-ship-moves &])
      ::  and one that names a cover charge is refused whole
      %:  nof
        [%app-settle %demo 's1' ~[[p1 p2 (f 100)]] ~[[p2 (f 3)]]]
        "escrow takes no cover charge"
      ==
      (ok [%app-settle %demo 's1' ~[[p1 p2 (f 100)]] ~])
      ::  p1 paid 100 and p2 took all of it
      (bal [%app %demo p1] (sub claim (f 140)))
      (bal [%app %demo p2] (add claim (f 100)))
      ::  nothing went to the house or the reserve (I3 pins the reserve)
      (bal [%app %demo our] 0)
      (bal [%reserve ~] rv)
      ::  it is on the record as its own kind, with a receipt of its own
      (kind-of 1 %app-settle)
      ::  the vault files a receipt under the id WITHOUT the app prefix
      ::  (++key-id strips it), so the settlement's key is 'demo/s1' and
      ::  its receipt's id is 's1'
      (rcpt 's1' 1)
      inv
  ==
::  7  WHAT IS LEFT COMES BACK WHOLE.  What "left" is comes from the
::  app's own view, so the check cannot be satisfied by a number that
::  happens to match.
::
++  k7
  =/  m  (strand ,res)
  ^-  form:m
  ;<  v=app-view  bind:m  (view-of %demo)
  =/  left  (~(gut by bals.v) m1 0)
  %-  all
  :~  (ok [%move-out %demo m1])
      (bal [%app %demo m1] 0)
      (bal [%player m1] left)
      ::  the app's view forgets a holder with nothing in it
      (view-size %demo 2)
      inv
  ==
::  §26 check 8: RED-TEAM FINDING 7, THE BUY-IN CAP.  p1 moves out and
::  back in naming a cap of 10 FHLO; no settlement, fee or run of them
::  takes more than that from it net, a refused settlement does not use
::  up its id, winnings may be lost again, and moving out ends it.
::
++  left-is
  |=  [who=ship want=@ud]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  v=buy-in-view  bind:m
    (scry buy-in-view /gx/fhlo-escrow/buy-in/demo/(scot %p who)/noun)
  ?:  =(want left.v)  (pure:m pass)
  (pure:m (fail "buy-in of {<who>}: want {(a-co:co want)} left, got {(a-co:co left.v)}"))
::
++  k8
  =/  m  (strand ,res)
  ^-  form:m
  %-  all
  :~  (ok [%move-out %demo p1])
      (left-is p1 0)
      (aok [%test-move-in %demo p1 (f 10)])
      (left-is p1 (f 10))
      ::  one hand past the cap: refused, and the words say why
      (nof [%app-settle %demo 'c8a' ~[[p1 p2 (f 11)]] ~] "capped what %demo may settle")
      ::  a hand inside it
      (ok [%app-settle %demo 'c8b' ~[[p1 p2 (f 6)]] ~])
      (left-is p1 (f 4))
      ::  the refused id was never taken: the same hand, within the cap
      (no [%app-settle %demo 'c8c' ~[[p1 p2 (f 3)] [p1 p2 (f 2)]] ~])
      (ok [%app-settle %demo 'c8a' ~[[p1 p2 (f 3)] [p1 p2 (f 1)]] ~])
      (left-is p1 0)
      (nof [%app-settle %demo 'c8d' ~[[p1 p2 1]] ~] "capped what %demo may settle")
      ::  winnings may be lost again, and no more than them
      (ok [%app-settle %demo 'c8e' ~[[p2 p1 (f 5)]] ~])
      (left-is p1 (f 5))
      (no [%app-settle %demo 'c8f' ~[[p1 p2 (add (f 5) 1)]] ~])
      (ok [%app-settle %demo 'c8g' ~[[p1 p2 (f 5)]] ~])
      (left-is p1 0)
      ::  the other player's settlements are untouched by p1's cap
      (ok [%app-settle %demo 'c8h' ~[[p2 m1 1]] ~])
      ::  and moving out ends the session
      (ok [%move-out %demo p1])
      (left-is p1 0)
      inv
  ==
--
::
^-  thread:spider
|=  arg=vase
=/  m  (strand ,vase)
^-  form:m
;<  =bowl:spider  bind:m  get-bowl
::  SETUP.  Two planets claim and move their own balances into %demo.
::  The moves are %test-move-in, the sandbox-only arm, because a thread
::  can only poke as the ship it runs on and these are other ships'
::  balances; that %move-in itself takes nothing but the player's own
::  poke is proved by escrow-proof check 25, not here.
;<  setup=res  bind:m
  %-  all
  :~  (aok [%reset ~])
      ::  §28 off by default: on here, in a sandbox, to prove the kept code
      (aok [%set-ship-moves &])
      (aok [%allow our.bowl roles])
      (ok [%claim-airdrop p1 &])
      (ok [%claim-airdrop p2 &])
      ::  THE GRANT COMES FIRST, and it has to: a move into an app takes
      ::  the holder's WHOLE balance (rule 27), so a planet that has
      ::  already sat down at the table has nothing left to grant its
      ::  moon.  The moon's own move in is check 5's business.
      (ok [%grant 'g1' p1 m1 (f 40)])
      (bal [%player m1] (f 40))
      (aok [%test-move-in %demo p1 nocap])
      (aok [%test-move-in %demo p2 nocap])
      (bal [%app %demo p1] (sub claim (f 40)))
      (bal [%app %demo p2] claim)
      inv
  ==
::  1  VALUE MOVES INSIDE THE APP, AND THE CHARGE GOES TO THE RESERVE
;<  c1=res  bind:m
  ?.  ok.setup  (pure:rm (fail "setup: {why.setup}"))
  k1
::  2  THE SAME ID IS TAKEN ONCE, FOR EVER
;<  c2=res  bind:m
  ?.  ok.c1  (pure:rm (fail "1: {why.c1}"))
  %-  all
  :~  %:  nof
        [%app-settle %demo 's1' ~[[p1 p2 (f 1)]] ~]
        "already applied"
      ==
      ::  and a new id is a new settlement, as a new hand would be
      (ok [%app-settle %demo 's2' ~[[p2 p1 (f 7)]] ~])
      (bal [%app %demo p1] (sub claim (f 133)))
      inv
  ==
::  3  ONLY THE APP'S LISTED AGENT MAY SETTLE
;<  c3=res  bind:m
  ?.  ok.c2  (pure:rm (fail "2: {why.c2}"))
  %-  all
  :~  ::  §26 p1 takes its balance into %other, an app this ship IS the
      ::  agent of, naming a cap of 10 FHLO there.  The balance is
      ::  judged before the cap (Mike, 17 December, "B"), so p1 must
      ::  HOLD the 11 it is asked for: then the cap is the only refusal
      (ok [%move-out %demo p1])
      (aok [%test-move-in %other p1 (f 10)])
      (bal [%app %other p1] (sub claim (f 133)))
      %:  nof
        [%app-settle %other 'x1' ~[[p1 p2 (f 11)]] ~]
        "capped what %other may settle"
      ==
      ::  and p1 goes back to %demo whole, with nothing moved
      (ok [%move-out %other p1])
      (aok [%test-move-in %demo p1 nocap])
      (bal [%app %demo p1] (sub claim (f 133)))
      ::  take the role away and the arm goes with it
      (aok [%deny our.bowl])
      %:  nof
        [%app-settle %demo 's3' ~[[p1 p2 (f 1)]] ~]
        "lacks role"
      ==
      (aok [%allow our.bowl roles])
      inv
  ==
::  4  NOTHING LEAVES THE APP
;<  c4=res  bind:m
  ?.  ok.c3  (pure:rm (fail "3: {why.c3}"))
  %-  all
  :~  ::  more than a holder has, inside the app
      %:  nof
        [%app-settle %demo 's4' ~[[p1 p2 (mul 2 claim)]] ~]
        "balance short"
      ==
      ::  a cover charge alone
      %:  nof
        [%app-settle %demo 's5' ~ ~[[p1 (f 1)]]]
        "escrow takes no cover charge"
      ==
      ::  a settlement that moves nothing at all
      (nof [%app-settle %demo 's6' ~ ~] "moves nothing")
      ::  a ship settling with itself
      %:  nof
        [%app-settle %demo 's7' ~[[p1 p1 (f 1)]] ~]
        "cannot settle with itself"
      ==
      ::  and a ship that is in no app at all is simply short: there is
      ::  no account for a settlement to reach into
      %:  nof
        [%app-settle %demo 's8' ~[[~marzod p1 (f 1)]] ~]
        "balance short"
      ==
      inv
  ==
::  5  A MOON MAY WIN, THOUGH A MOON MAY NEVER SELL
;<  c5=res  bind:m
  ?.  ok.c4  (pure:rm (fail "4: {why.c4}"))
  %-  all
  :~  ::  the moon's FHLO came from its own planet (rule 13, granted in
      ::  the setup), and the moon moves it into the app ITSELF -- which
      ::  is rule 12 as amended, and §20's poke, for a moon
      (aok [%test-move-in %demo m1 nocap])
      (bal [%app %demo m1] (f 40))
      ::  it wins a settlement: the payee rule that stops a moon SELLING
      ::  does not reach a payout
      (ok [%app-settle %demo 's9' ~[[p2 m1 (f 10)]] ~])
      (bal [%app %demo m1] (f 50))
      ::  and it loses one, which was never in doubt
      (ok [%app-settle %demo 's10' ~[[m1 p2 (f 4)]] ~])
      (bal [%app %demo m1] (f 46))
      inv
  ==
::  6  THE APP'S AGENT CAN SEE WHAT ITS HOLDERS HAVE
;<  c6=res  bind:m
  ?.  ok.c5  (pure:rm (fail "5: {why.c5}"))
  %-  all
  :~  ::  p1, p2 and the moon; the house holds nothing
      (view-size %demo 3)
      (view-has %demo m1 (f 46))
      (view-has %demo p1 (sub claim (f 133)))
      ::  a ship that is in no app is named by nobody's view
      (view-has %demo ~marzod 0)
      ::  and %other, which this ship also runs, holds nothing
      (view-size %other 0)
      inv
  ==
::  7  WHAT IS LEFT COMES BACK WHOLE
;<  c7=res  bind:m
  ?.  ok.c6  (pure:rm (fail "6: {why.c6}"))
  k7
;<  c8=res  bind:m
  ?.  ok.c7  (pure:rm (fail "7: {why.c7}"))
  k8
;<  cl=res  bind:m  (all ~[(aok [%deny our.bowl])])
=/  out=wall
  :~  ?:(ok.setup "setup: two planets in %demo (6,162 each, less 40 granted to a moon)" "FAIL setup: {why.setup}")
      ?:(ok.c1 "PASS  1 value moves inside the app; no cover charge is taken, the reserve untouched" "FAIL  1 {why.c1}")
      ?:(ok.c2 "PASS  2 one id, one settlement, for ever" "FAIL  2 {why.c2}")
      ?:(ok.c3 "PASS  3 only the app's listed agent settles, and the role carries it" "FAIL  3 {why.c3}")
      ?:(ok.c4 "PASS  4 nothing leaves the app, and nothing moves that is not there" "FAIL  4 {why.c4}")
      ?:(ok.c5 "PASS  5 a moon may WIN, though a moon may never sell" "FAIL  5 {why.c5}")
      ?:(ok.c6 "PASS  6 the app's agent sees its own holders, and only those" "FAIL  6 {why.c6}")
      ?:(ok.c7 "PASS  7 what is left comes back whole" "FAIL  7 {why.c7}")
      ?:(ok.c8 "PASS  8 the buy-in cap: no settlement takes more, net, than the player named" "FAIL  8 {why.c8}")
      ?:(ok.cl "cleanup: %deny our" "FAIL  cleanup: {why.cl}")
      ?:  &(ok.setup ok.c1 ok.c2 ok.c3 ok.c4 ok.c5 ok.c6 ok.c7 ok.c8 ok.cl)  "ALL PASS"
      "FAIL"
  ==
%-  (slog (turn out |=(l=tape leaf+l)))
(pure:m !>(out))
