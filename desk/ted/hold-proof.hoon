::  ted/hold-proof: §18 (Mike, 14 December 2026) -- THE THREE WITHDRAWAL
::  PROTECTIONS, on a fake ship.
::
::    1  A 24-HOUR HOLD.  Every withdrawal waits a day between the request
::       and a permit that can pay it out.  The hold is kept by NOT
::       SIGNING: a held request gets no permit at all, so there is
::       nothing for anybody to submit to the vault before the day is up.
::       The 6-hour stale-reconcile brake is a different brake and both
::       still apply.
::
::    2  TWO KEYS.  The ship's request AND a signature from the wallet
::       that ship linked, over the amount, the destination and an
::       expiry.  Single use: the id is inside the signed text and an id
::       is refused the second time, so one signature starts one
::       withdrawal and no other.
::
::    3  A CANCEL NOTICE.  When a withdrawal starts the ship is sent a
::       notice -- the amount, when the hold runs out, and the exact
::       action that calls it off -- and the same notice is readable at
::       /x/notice/[ship].  A cancel inside the hold returns the balance
::       and leaves a journal entry and a receipt; after the hold it is
::       refused, because by then the permit is signed and is the
::       withdrawer's to spend.
::
::    4  (§27, 24 December 2026) THE PERMIT IS SIGNED BY ITSELF when the
::       hold runs out, unless a person has halted it.  A holder asks for
::       its own withdrawal, and a moon may withdraw.
::
::      -fhlo!hold-proof
::
::    THE LAST CHECK WAITS OUT A REAL HOLD.  It sets the hold to twenty
::    seconds and sleeps past it, so "after the hold" is proved by the
::    clock and not by a number this thread chose.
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
++  claim  ^~((mul 6.162 one))
++  f      |=(n=@ud (mul n one))
++  p1     ~sampel-palnet
++  p2     ~sampel-marsev
++  m1     ~doznec-sampel-palnet
++  m2     ~doznec-sampel-marsev
::  two throwaway secp256k1 scalars: wkey stands for the PLAYER'S own
::  wallet and skey for the ledger's signer.  Neither is a real key and
::  neither leaves this desk.
::
++  wkey  ^~(`@ux`0x0)
++  bkey  ^~(`@ux`0x0)
++  skey  ^~(`@ux`0x0)
++  wadr  ^~((key-address wkey))
++  badr  ^~((key-address bkey))
++  sadr  ^~((key-address skey))
++  roles
  ^-  (set role)
  (silt `(list role)`~[%airdrop %top-up %withdrawal %grant [%app-agent %demo]])
::
++  try
  |=  =cage
  =/  m  (strand ,(unit tang))
  ^-  form:m
  ;<  our=@p  bind:m  get-our
  ;<  ~  bind:m
    (send-raw-card %pass /hld %agent [our %fhlo-escrow] %poke cage)
  ^-  form:m
  |=  tin=strand-input:strand
  ?+  in.tin  `[%skip ~]
      ~  `[%wait ~]
      [~ %agent * %poke-ack *]
    ?.  =(/hld wire.u.in.tin)  `[%skip ~]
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
::  a refusal, and what it said: the words matter here, because a ship
::  that is told "wait" must be able to tell it from "never"
::
++  says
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
  %-  fail
  "{<a>}: want {(a-co:co want)}, got {(a-co:co base.got)}"
::  is a permit signed for this id, or not?
::
++  per
  |=  [id=@t want=?]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  v=(unit vault-permit)  bind:m
    (scry (unit vault-permit) /gx/fhlo-escrow/vault/permit/[id]/noun)
  ?:  =(want ?=(^ v))  (pure:m pass)
  %-  pure:m
  %-  fail
  ?:  want  "no permit is signed for {(trip id)}, and one should be"
  "a permit is signed for {(trip id)}, and none should be"
::  §18 red-team finding 1: WHICH WALLET the signed permit pays.  ++per
::  asks whether one exists; this asks where it goes, which is the whole
::  of the finding -- a permit that exists and pays the wrong address is
::  worse than no permit at all.
::
++  pays
  |=  [id=@t want=@ux]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  v=(unit vault-permit)  bind:m
    (scry (unit vault-permit) /gx/fhlo-escrow/vault/permit/[id]/noun)
  ?~  v  (pure:m (fail "no permit is signed for {(trip id)}"))
  ?:  =(want to.permit.u.v)  (pure:m pass)
  %-  pure:m
  %-  fail
  ;:  weld
    (trip id)  " pays "  (scow %ux to.permit.u.v)
    ", wanted "  (scow %ux want)
  ==
::  how many receipts the vault holds under an id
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
::  the journal's newest entries
::
++  jnl
  |=  n=@ud
  =/  m  (strand ,(list entry))
  ^-  form:m
  (scry (list entry) /gx/fhlo-escrow/journal/[(scot %ud n)]/noun)
::  §18 the notices a ship can still act on
::
++  notes
  |=  who=ship
  =/  m  (strand ,(list ship-notice))
  ^-  form:m
  (scry (list ship-notice) /gx/fhlo-escrow/notice/[(scot %p who)]/noun)
::
++  note-says
  |=  [who=ship id=@t frag=tape]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  l=(list ship-notice)  bind:m  (notes who)
  =/  hit  (skim l |=(n=ship-notice =(id id.n)))
  ?~  hit
    %-  pure:m
    (fail "no notice for {(trip id)}; {<(lent l)>} notices in all")
  ?^  (find frag (trip text.i.hit))
    (pure:m pass)
  %-  pure:m
  (fail "the notice for {(trip id)} does not say {frag}: {(trip text.i.hit)}")
::
++  no-note
  |=  [who=ship id=@t]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  l=(list ship-notice)  bind:m  (notes who)
  ?~  (skim l |=(n=ship-notice =(id id.n)))  (pure:m pass)
  %-  pure:m
  (fail "{(trip id)} is still offered as cancellable, and should not be")
::
++  hold-of
  =/  m  (strand ,hold-view)
  ^-  form:m
  (scry hold-view /gx/fhlo-escrow/hold/noun)
::
++  all
  |=  steps=(list form:rm)
  =/  m  (strand ,res)
  ^-  form:m
  ?~  steps  (pure:m pass)
  ;<  r=res  bind:m  i.steps
  ?.  ok.r  (pure:m r)
  (all t.steps)
::  a withdrawal both keys agree on, signed for the wallet p1 has linked
::
++  signed
  |=  [id=@t amt=@ud dl=@ud]
  ^-  action
  [%withdraw-request id p1 amt `(sign-withdraw wkey id p1 amt wadr dl) dl]
--
::
^-  thread:spider
|=  arg=vase
=/  m  (strand ,vase)
^-  form:m
;<  =bowl:spider  bind:m  get-bowl
=/  dl  `@ud`(secs (add now.bowl ~d1))
::  a ledger with a signer, a wallet linked, and a day's hold
;<  setup=res  bind:m
  %-  all
  :~  (aok [%reset ~])
      (aok [%allow our.bowl roles])
      (aok [%set-permit-domain 11.155.111 0xbeef.0001])
      (aok [%set-withdrawal-signer `skey])
      ::  the wallet is linked without a signature (that is proved
      ::  elsewhere); here the wallet matters only as a destination
      (aok [%set-link-sig |])
      (aok [%set-withdraw-sig |])
      (ok [%claim-airdrop p1 &])
      (ok [%link wadr p1 ~])
      (aok [%set-hold ~d1])
  ==
::  1  A HELD REQUEST SIGNS NO PERMIT, AND NOTHING CAN BE PAID OUT
;<  c1=res  bind:m
  ?.  ok.setup  (pure:rm (fail "setup: {why.setup}"))
  %-  all
  :~  (ok [%withdraw-request 'h1' p1 (f 100) ~ 0])
      ::  the balance is reserved, as it always was
      (bal [%player p1] (sub claim (f 100)))
      (bal [%withdrawal-pending p1] (f 100))
      ::  but no permit exists, so there is nothing to submit
      (per 'h1' |)
      ::  and neither road out is open inside the hold
      (says [%withdraw-issue 'h1'] "waits out the hold")
      (says [%withdraw-confirm 'h1'] "waits out the hold")
      (per 'h1' |)
      (bal [%withdrawn ~] 0)
  ==
::  2  THE NOTICE NAMES THE AMOUNT, THE MOMENT AND THE ACTION
;<  c2=res  bind:m
  ?.  ok.c1  (pure:rm c1)
  %-  all
  :~  (note-says p1 'h1' "%withdraw-cancel 'h1'")
      (note-says p1 'h1' "100 FHLO")
      (note-says p1 'h1' "cancel it now")
      (note-says p1 'h1' (scow %da (add now.bowl ~d1)))
  ==
::  3  TWO KEYS: THE SHIP'S REQUEST IS NOT ENOUGH
;<  c3=res  bind:m
  ?.  ok.c2  (pure:rm c2)
  %-  all
  :~  (aok [%set-withdraw-sig &])
      ::  no signature at all
      (says [%withdraw-request 'h-a' p1 (f 1) ~ dl] "two keys")
      ::  a signature from a wallet this ship has not linked
      %+  says
        :*  %withdraw-request  'h-b'  p1  (f 1)
            `(sign-withdraw bkey 'h-b' p1 (f 1) badr dl)  dl
        ==
      "no signature from that wallet"
      ::  the right wallet, but signed for another amount
      %+  says
        :*  %withdraw-request  'h-c'  p1  (f 1)
            `(sign-withdraw wkey 'h-c' p1 (f 2) wadr dl)  dl
        ==
      "no signature from that wallet"
      ::  an authorization that has run out
      %+  says
        :*  %withdraw-request  'h-d'  p1  (f 1)
            `(sign-withdraw wkey 'h-d' p1 (f 1) wadr 1)  1
        ==
      "expired"
      ::  and both keys together
      (ok (signed 'h-e' (f 1) dl))
      (bal [%withdrawal-pending p1] (add (f 100) (f 1)))
      ::  the same signature cannot start a second withdrawal: the id is
      ::  inside the signed text, and an id is taken only once
      (no (signed 'h-e' (f 1) dl))
      (aok [%set-withdraw-sig |])
  ==
::  4  A CANCEL INSIDE THE HOLD GIVES THE BALANCE BACK
;<  before=(list entry)  bind:m  (jnl 1)
;<  c4=res  bind:m
  ?.  ok.c3  (pure:rm c3)
  %-  all
  :~  (ok [%withdraw-cancel 'h1'])
      (bal [%withdrawal-pending p1] (f 1))
      (bal [%player p1] (sub claim (f 1)))
      ::  the record: a receipt in the vault, and a journal entry naming
      ::  the kind -- a cancel is never a quiet thing
      ::  TWO receipts under this id now: the request that reserved the
      ::  balance, and the cancel that gave it back.  Both movements are
      ::  in the vault, which is the point of a cancel leaving a record
      ::  rather than quietly undoing one
      (rcpt 'h1' 2)
      (no-note p1 'h1')
      ::  and the withdrawal is gone: nothing left to issue or confirm
      (no [%withdraw-issue 'h1'])
      (no [%withdraw-confirm 'h1'])
  ==
;<  after=(list entry)  bind:m  (jnl 1)
=/  c4b=res
  ?.  ok.c4  c4
  ?~  after  (fail "the journal is empty after a cancel")
  ?.  =(%withdraw-cancel kind.i.after)
    (fail "the newest journal entry is {<kind.i.after>}, not a cancel")
  ?.  =(1 (lent legs.i.after))
    (fail "the cancel entry has {<(lent legs.i.after)>} legs, wanted 1")
  pass
::  5  AFTER THE HOLD THE CANCEL IS REFUSED AND THE PERMIT IS SIGNED
::  -- and this one waits out a real hold rather than taking a number's
::  word for it
;<  c5=res  bind:m
  ?.  ok.c4b  (pure:rm c4b)
  %-  all
  :~  (aok [%set-hold ~s20])
      (ok [%withdraw-request 'h2' p1 (f 5) ~ 0])
      (per 'h2' |)
      (note-says p1 'h2' "%withdraw-cancel 'h2'")
      ::  paused BEFORE the hold runs out, so the timer finds the pause on
      (aok [%set-paused &])
  ==
;<  ~  bind:m  (sleep ~s25)
;<  c5b=res  bind:m
  ?.  ok.c5  (pure:rm c5)
  %-  all
  :~  (says [%withdraw-cancel 'h2'] "no longer the ledger's to call off")
      (no-note p1 'h2')
      ::  RED-TEAM FINDING 4 (17 December 2026): THE PAUSE HOLDS IT.  The
      ::  request was taken before the pause, and %withdraw-issue used to
      ::  sign its permit anyway the moment the hold ran out.
      (says [%withdraw-issue 'h2'] "paused")
      (per 'h2' |)
      (aok [%set-paused |])
  ==
::  §27 lifting the pause is enough: the ledger signs it with no poke
;<  ~  bind:m  (sleep ~s2)
;<  c5b=res  bind:m
  ?.  ok.c5b  (pure:rm c5b)
  %-  all
  :~  (per 'h2' &)
      ::  signing a permit is a movement of power, so it leaves a receipt
      ::  again two: the request, and the permit that was signed a day
      ::  later.  Signing a permit moves no balance, so it is in
      ::  ++always-receipt by name -- the moment money becomes spendable
      ::  is not a moment the vault may be silent about
      (rcpt 'h2' 2)
      ::  and a second permit is not signed over the first
      (no [%withdraw-issue 'h2'])
      ::  the withdrawal can now go final, which it could not before
      (ok [%withdraw-confirm 'h2'])
      (bal [%withdrawn ~] (f 5))
  ==
::  6  RED-TEAM FINDING 1 (17 December 2026): THE WITHDRAWAL WALLET
::  SIGNATURE BYPASS.  Protections 2 and 3 above are what made it worth
::  having: the ship signs for a destination, and then waits a day.  The
::  bypass was that nothing wrote the destination down.  ++issue read
::  the ship's ACTIVE wallet afresh when the permit was finally signed,
::  so a %withdrawal role holder could %link a wallet of its own and
::  %activate it inside the hold, and the vault was told to pay that one
::  -- against a signature the ship had made for another address.
::
::  Two things close it and both are checked here: the destination is
::  pinned into the withdrawal when the request is taken, and no wallet
::  of a ship with an open withdrawal may be activated at all.
::
;<  c6=res  bind:m
  ?.  ok.c5b  (pure:rm c5b)
  %-  all
  :~  ::  'h-e' from check 3 is still open and its hold ran out long ago,
      ::  so it goes final: this check must be about 'h3' and nothing
      ::  else, or a refusal below proves only that SOMETHING was open
      (ok [%withdraw-confirm 'h-e'])
      (aok [%set-hold ~s20])
      (aok [%set-withdraw-sig &])
      ::  p1 links badr as well.  A SECOND link moves no target -- only
      ::  %activate does -- so it is taken, open withdrawal or not
      (ok [%link badr p1 ~])
      ::  with nothing open, the switch itself is allowed: this is the
      ::  control for the refusal two lines down
      (ok [%activate badr p1])
      (ok [%activate wadr p1])
      ::  and the ship signs for the wallet that is active: wadr
      (ok (signed 'h3' (f 2) dl))
      (per 'h3' |)
      ::  THE BYPASS, attempted.  Inside the hold the role holder moves
      ::  the target to the wallet it just linked.
      (says [%activate badr p1] "has a withdrawal still open")
      ::  and it is told what to do instead, rather than merely refused
      (says [%activate badr p1] "%withdraw-cancel")
  ==
;<  ~  bind:m  (sleep ~s25)
;<  c6b=res  bind:m
  ?.  ok.c6  (pure:rm c6)
  %-  all
  :~  ::  the hold has run out, so the permit is signed -- and it pays
      ::  THE WALLET THE SHIP SIGNED FOR, which is the finding closed
      ::  (§27: signed by the timer; no poke asked for it)
      (pays 'h3' wadr)
      ::  the guard is a hold, not a ban: once the withdrawal is finished
      ::  the ship's own wallets move again
      (ok [%withdraw-confirm 'h3'])
      (ok [%activate badr p1])
      ::  and a request made AFTER the switch is signed for, and paid to,
      ::  the new active wallet
      (aok [%set-hold `@dr`0])
      %-  ok
      :*  %withdraw-request  'h3b'  p1  (f 1)
          `(sign-withdraw bkey 'h3b' p1 (f 1) badr dl)  dl
      ==
      (pays 'h3b' badr)
      (ok [%withdraw-confirm 'h3b'])
      (aok [%set-withdraw-sig |])
  ==
::  7  RED-TEAM FINDING 13, which is finding 1's other end: THE
::  WITHDRAWING SHIP MAY CALL OFF ITS OWN WITHDRAWAL.  The hold exists so
::  that a ship whose wallet key has been taken can stop a withdrawal it
::  did not ask for, and the notice escrow sends names %withdraw-cancel
::  by name -- at an agent whose allow-list would have refused it.  The
::  protection told the victim to do something the kernel would not take.
::
::  This runs on one ship, the way ++confirm's spoof check does: the host
::  gives up every role first, so the only standing it has left is that
::  it IS the ship the withdrawal names.
::
;<  c7=res  bind:m
  ?.  ok.c6b  (pure:rm c6b)
  %-  all
  :~  (aok [%set-hold ~d1])
      (ok [%claim-airdrop our.bowl &])
      (ok [%withdraw-request 'h4' our.bowl (f 3) ~ 0])
      (note-says our.bowl 'h4' "%withdraw-cancel 'h4'")
      ::  and one of p1's, opened while the role is still held, to be
      ::  refused below: it must be a withdrawal that EXISTS, or the
      ::  refusal would only say the id was unknown
      (ok [%withdraw-request 'h6' p1 (f 1) ~ 0])
      ::  every role goes
      (aok [%deny our.bowl])
      ::  §27 with none, a ship may still ask for ITS OWN withdrawal, and
      ::  for no other ship's
      (says [%withdraw-request 'h5' p1 (f 1) ~ 0] "lacks role")
      (ok [%withdraw-request 'h5' our.bowl (f 1) ~ 0])
      (ok [%withdraw-cancel 'h5'])
      ::  halting is the role's, even for a ship's own
      (says [%withdraw-halt `(silt `(list @t)`~['h4']) 'x'] "lacks role")
      ::  nor can ANOTHER ship's withdrawal be called off: being the ship
      ::  the withdrawal names is the whole of the new standing
      (says [%withdraw-cancel 'h6'] "may not call off")
      ::  but the poke the notice named goes through
      (ok [%withdraw-cancel 'h4'])
      (bal [%withdrawal-pending our.bowl] 0)
      (bal [%player our.bowl] claim)
      (no-note our.bowl 'h4')
      (aok [%allow our.bowl roles])
  ==
::  8  §27 THE PERMIT SIGNS ITSELF, A PERSON CAN HALT IT, A MOON WITHDRAWS
;<  c8=res  bind:m
  ?.  ok.c7  (pure:rm c7)
  %-  all
  :~  (aok [%set-hold ~s20])
      ::  §28 a planet grants to its own moon; one on layer 2 may not
      (ok [%grant 'g1' p1 m1 (f 10)])
      (ok [%claim-airdrop p2 |])
      (says [%grant 'g2' p2 m2 1] "only an L1 planet may grant")
      (ok [%link sadr m1 ~])
      (ok [%withdraw-request 'h7' m1 (f 4) ~ 0])
      (bal [%player m1] (f 6))
      (ok [%withdraw-request 'h8' our.bowl (f 2) ~ 0])
      ::  a named batch is all or none
      (says [%withdraw-halt `(silt `(list @t)`~['h8' 'zz']) 'x'] "no pending withdrawal zz")
      (ok [%withdraw-halt `(silt `(list @t)`~['h8']) 'proof'])
      (says [%withdraw-halt `(silt `(list @t)`~['h8']) 'proof'] "already halted")
      (rcpt 'h8' 1)
  ==
;<  ~  bind:m  (sleep ~s25)
;<  c8b=res  bind:m
  ?.  ok.c8  (pure:rm c8)
  %-  all
  :~  (pays 'h7' sadr)
      (says [%withdraw-halt `(silt `(list @t)`~['h7']) 'late'] "already has a permit")
      (ok [%withdraw-confirm 'h7'])
      (bal [%withdrawal-pending m1] 0)
      ::  the halted one is still waiting, whoever asks
      (per 'h8' |)
      (says [%withdraw-issue 'h8'] "is halted")
      (says [%withdraw-confirm 'h8'] "is halted")
      ::  and its ship can still have the balance back
      (ok [%withdraw-cancel 'h8'])
      (bal [%player our.bowl] claim)
      (says [%withdraw-release ~] "no withdrawal is halted")
  ==
;<  hv=hold-view  bind:m  hold-of
;<  cl=res  bind:m
  %-  all
  :~  (aok [%set-hold `@dr`0])
      (aok [%set-withdrawal-signer ~])
      (aok [%deny our.bowl])
  ==
=/  out=wall
  :~  "hold        {<span.hv>}"
      "second key  {<sig.hv>}"
      ?:(ok.c1 "PASS  1 a held request signs no permit, and pays nothing out" "FAIL  1 {why.c1}")
      ?:(ok.c2 "PASS  2 the notice names the amount, the moment and the action" "FAIL  2 {why.c2}")
      ?:(ok.c3 "PASS  3 two keys: the ship's request alone moves nothing" "FAIL  3 {why.c3}")
      ?:(ok.c4b "PASS  4 a cancel inside the hold gives the balance back, on the record" "FAIL  4 {why.c4b}")
      ?:(ok.c5b "PASS  5 after the hold: no cancel, no permit while paused, then the permit" "FAIL  5 {why.c5b}")
      ?:(ok.c6 "PASS  6 no wallet is activated under an open withdrawal" "FAIL  6 {why.c6}")
      ?:(ok.c6b "PASS  6 the permit pays the wallet the ship signed for" "FAIL  6 {why.c6b}")
      ?:(ok.c7 "PASS  7 the withdrawing ship calls off its own withdrawal" "FAIL  7 {why.c7}")
      ?:(ok.c8b "PASS  8 the permit signs itself, a halt stops it, and a moon withdraws" "FAIL  8 {why.c8b}")
      ?:(ok.cl "cleanup: hold off, signer out, %deny our" "FAIL  cleanup: {why.cl}")
      ?:  &(ok.c1 ok.c2 ok.c3 ok.c4b ok.c5b ok.c6 ok.c6b ok.c7 ok.c8b ok.cl)  "ALL PASS"
      "FAIL"
  ==
%-  (slog (turn out |=(l=tape leaf+l)))
(pure:m !>(out))
