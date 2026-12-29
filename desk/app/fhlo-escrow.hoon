::  app/fhlo-escrow: FHLO escrow ledger, piece 1 (DESIGN.md)
::
::    The ledger records who owns which FHLO; it holds no tokens.
::    ++commit is the only code that changes a balance.  It checks
::    I1–I3 on the candidate state; any failure keeps the old state
::    and halts.  A refusal crashes the poke, so the sender gets a nack.
::
::    To the kernel spec (/path/to/fhloston-specs/fhlo-kernel-spec.md):
::    NO GAME LIVES HERE, in the accounts, the roles or the state --
::    not one of them names an app the kernel does not need to name.
::    A holder's balance moves into an app WHOLE and back out WHOLE
::    (rule 27); inside an app, balances change only by receipts signed
::    by that app's listed agent, each naming the app (rules 10-12).  A
::    planet grants to its own moon (13-14).  A moon may BUY a service
::    and move its whole balance into an app that gives back what is
::    left, but it may never sell one, never grant, and never bid (12 as
::    amended 12 December 2026, 15, 18).  Only an L1 planet, star or
::    galaxy takes a lot (18).  Top-off is built and OFF (25).  Nothing
::    mints, burns, or leaves custody but a confirmed withdrawal (28),
::    which ++commit checks on the legs of every entry.
::
/-  *fhlo-escrow
/+  default-agent, dbug, *fhlo-escrow
::
|%
+$  card  card:agent:gall
::  §3 fixed amounts (base units); a caller never supplies them
::
++  one        ^~((pow 10 18))
++  claim-amt  ^~((mul 6.162 one))
++  lot-amt    ^~((mul 6.162 one))
++  pool-gen   ^~((mul (mul 6.162 (bex 32)) one))
++  res-gen    ^~((mul 1.953.170.298 one))
++  jon        ((on @ud entry) lth)
++  von        ((on @ud receipt) lth)
::  the same two, over the shapes a %5 ledger wrote (§19)
++  jon-5      ((on @ud entry-5) lth)
++  von-5      ((on @ud receipt-5) lth)
::  a check that never came back may be asked again after this long
++  check-retry  ~m5
::  §33 how long a fall in the reserve may wait for a reading of W1
::
++  w2-patience  ~m90
::  two kinds of entry move no FHLO and are themselves the record, so
::  they get a signed receipt all the same: the flag (§15) and a switch
::  flip (§16, "switch flips leave a receipt").
::
++  always-receipt
  ^~  ^-  (set @tas)
  ::  §17 (Mike, 14 December 2026): %allow and %deny are here because
  ::  handing out the power to move money is the one state change that
  ::  must never be invisible in the permanent record.
  %-  silt
  ^-  (list @tas)
  :~  %deposit-flag  %switch  %reconcile  %allow  %deny
      ::  §18 (Mike, 14 December 2026): a cancel that returns a balance
      ::  gets a receipt from the legs alone, but the record of WHO called
      ::  a withdrawal off, and when, must exist even where the amount
      ::  came back by another road -- and %withdraw-issue moves nothing
      ::  at all, yet signing a permit is the moment money can leave.
      %withdraw-cancel  %withdraw-issue
      ::  §27 who stopped a withdrawal, and who let it go on
      %withdraw-halt  %withdraw-release
      ::  §32 (Mike, 27 December 2026) every change to a limit on
      ::  withdrawals: the caps, the hold, the reconcile brake and how
      ::  long a permit lives.  The pause and the wallet signature are
      ::  switches, so %switch above already covers those two.
      %set-caps  %set-hold  %set-reconcile  %set-permit-window
  ==
::  §17 (Mike, 14 December 2026) the kinds ++commit lets past a halt.
::  Only %deny, which takes a role away: it moves nothing, it cannot make
::  a failing invariant worse, and a ledger that has halted because
::  something went wrong must still be able to take the power away from
::  whoever or whatever did it.
::
++  halt-safe
  ^~  ^-  (set @tas)
  (silt `(list @tas)`~[%deny])
::  §17 (Mike, 14 December 2026) NO DBUG IN THE GO-LIVE BUILD.  dbug's
::  poke side is properly fenced to the host ship, but its SCRY side
::  answers /x/dbug/state with ++on-save -- the whole state, the
::  withdrawal signer's secret key included.  That undid the one careful
::  thing /x/backup does, which is to blank that key before a file
::  travels.  A test build keeps dbug, because a test ledger's key is a
::  throwaway and ~debug is how a proof is read; the go-live build has no
::  such view at all, and ++go-live is the one word that decides which.
::
++  maybe-dbug
  |=  a=agent:gall
  ^-  agent:gall
  ?:  go-live  a
  (agent:dbug a)
::
::  §15 $9,998.000000 in tUSD base units (6 dp): the threshold a ship's
::  re-deposits are measured against in any rolling 24 hours (Mike, 13
::  December 2026).  It is a RECORDING threshold and never a refusal.
::
++  flag-dollars  ^~((mul 9.998 (pow 10 6)))
++  flag-window   ~d1
::  one eth_call for one withdrawal id, through Iris.  The id on chain is
::  the contract's bytes32: keccak-256 of the ledger's own id cord, which
::  is what a signed permit already carries.
::
++  check-card
  |=  [rpc=@t contract=@ux id=@t pid=@ux which=@tas]
  ^-  card
  =/  req=request:http
    :*  %'POST'
        rpc
        ~[['content-type' 'application/json']]
        `(as-octs:mimes:html (used-body contract pid))
    ==
  :^  %pass  /expire/(scot %t id)/[which]  %arvo
  [%i %request req *outbound-config:iris]
::
::  §29 the same question, asked to explain a low W1.  It has a wire of
::  its own because its answer refunds nothing and books nothing.
::
++  spent-card
  |=  [rpc=@t contract=@ux id=@t pid=@ux which=@tas]
  ^-  card
  =/  req=request:http
    :*  %'POST'
        rpc
        ~[['content-type' 'application/json']]
        `(as-octs:mimes:html (used-body contract pid))
    ==
  :^  %pass  /spent/(scot %t id)/[which]  %arvo
  [%i %request req *outbound-config:iris]
::
::  one eth_call for one re-deposit: how many blocks the deposit of that
::  id is buried under (0 if the contract never saw it)
::
++  deposit-card
  |=  [rpc=@t contract=@ux id=@t pid=@ux which=@tas]
  ^-  card
  =/  req=request:http
    :*  %'POST'
        rpc
        ~[['content-type' 'application/json']]
        `(as-octs:mimes:html (confirms-body contract pid))
    ==
  :^  %pass  /deposit/(scot %t id)/[which]  %arvo
  [%i %request req *outbound-config:iris]
::
::  red-team finding 18: the same one eth_call for one top-up, asked of
::  the TOP-UP contract, on its own wire so its answer credits a top-up
::
++  top-up-card
  |=  [rpc=@t contract=@ux id=@t pid=@ux which=@tas]
  ^-  card
  =/  req=request:http
    :*  %'POST'
        rpc
        ~[['content-type' 'application/json']]
        `(as-octs:mimes:html (confirms-body contract pid))
    ==
  :^  %pass  /top-up/(scot %t id)/[which]  %arvo
  [%i %request req *outbound-config:iris]
::
::  red-team finding 10: one eth_call for one auction's payment, asking
::  the auction contract whether collected(auction) is true
::
++  collect-card
  |=  [rpc=@t contract=@ux n=@ud which=@tas]
  ^-  card
  =/  req=request:http
    :*  %'POST'
        rpc
        ~[['content-type' 'application/json']]
        `(as-octs:mimes:html (collected-body contract n))
    ==
  :^  %pass  /lot/(scot %t (scot %ud n))/[which]  %arvo
  [%i %request req *outbound-config:iris]
::
::  one eth_call for one custody wallet: what the FHLO token says that
::  address holds (§16 point 5).  Two of these go out, one per node.
::
++  balance-card
  |=  [rpc=@t token=@ux slot=@tas adr=@ux which=@tas]
  ^-  card
  =/  req=request:http
    :*  %'POST'
        rpc
        ~[['content-type' 'application/json']]
        `(as-octs:mimes:html (balance-body token adr))
    ==
  :^  %pass  /reconcile/(scot %t slot)/[which]  %arvo
  [%i %request req *outbound-config:iris]
::
::  §18 (Mike, 14 December 2026) THE NOTICE A WITHDRAWAL SENDS.  A
::  withdrawal that is in the new state and was not in the old one has
::  just started, so the ship it belongs to is told -- the same
::  diff-the-state idiom the chain checks go out by, which is why a
::  notice can no more go out twice than a check can.
::
::  It goes out on /notice/[ship], which ++on-watch lets that ship and
::  nobody else subscribe to, and the same notice is readable at
::  /x/notice/[ship] for a ship that was not listening.  Both are built
::  by ++notice-of, so what is pushed and what is read are one text.
::
++  notice-cards
  |=  [old=state-17 new=state-17]
  ^-  (list card)
  %+  murn  ~(tap by withdrawals.new)
  |=  [id=@t w=withdrawal]
  ^-  (unit card)
  ?:  (~(has by withdrawals.old) id)  ~
  =/  n  (notice-of id who.w amt.w when.w hold.new)
  :-  ~
  :*  %give  %fact
      ~[/notice/(scot %p who.w)]
      noun+!>(`ship-notice`n)
  ==
::  §25 (rule 45) THE PANEL GOES TO THE SHIP THAT PAYS, AND NOWHERE
::  ELSE.  A diff of the old state against the new, like the withdrawal
::  notices above: every ship whose open panels changed is sent its own
::  list -- one more panel, or one fewer because it was paid or it
::  expired -- on /confirm/[ship].  A ship can also read the same list at
::  /x/confirm/[ship] without subscribing to anything, which is what a
::  ship that has just installed can do.
::
::  It is the SHIP's list and no app's: the panels name what is being
::  asked of that ship, and an app learns nothing from here.
::
++  confirm-cards
  |=  [old=state-17 new=state-17]
  ^-  (list card)
  =/  ships=(set ship)
    %-  silt
    %+  turn  ~(tap by (~(uni by confirms.old) confirms.new))
    |=([k=@t c=confirm] who.req.c)
  %+  murn  ~(tap in ships)
  |=  who=ship
  ^-  (unit card)
  =/  was  (panels-of old who)
  =/  nw   (panels-of new who)
  ?:  =(was nw)  ~
  :-  ~
  :*  %give  %fact
      ~[/confirm/(scot %p who)]
      noun+!>(`(list panel)`nw)
  ==
::  every panel open against one ship, oldest first, with escrow's own
::  words already written: a reader never has to build the sentence, and
::  so cannot build a different one
::
++  panels-of
  |=  [s=state-17 who=ship]
  ^-  (list panel)
  %+  sort
    ^-  (list panel)
    %+  murn  ~(tap by confirms.s)
    |=  [k=@t c=confirm]
    ^-  (unit panel)
    ?.  =(who who.req.c)  ~
    `[k req.c asked.c by.c (confirm-text req.c asked.c by.c)]
  |=([a=panel b=panel] (lth asked.a asked.b))
::
::  §24 (Mike, 14 December 2026) WHAT THE APP'S AGENT IS TOLD.  An app
::  that settles inside itself runs on another ship and cannot scry this
::  ledger, so every change to an app's accounts is pushed to whoever is
::  subscribed to /app/[app].  It is a diff of the old state against the
::  new, like the withdrawal notices above, so one poke sends at most one
::  view per app and a poke that changed nothing sends none.
::
++  app-cards
  |=  [old=state-17 new=state-17]
  ^-  (list card)
  =/  apps=(set @tas)
    %-  silt
    %+  murn  ~(tap by (~(uni by balances.old) balances.new))
    |=  [a=account n=@ud]
    ^-  (unit @tas)
    ?.  ?=([%app *] a)  ~
    ?:  =((bal balances.old a) (bal balances.new a))  ~
    `app.a
  %+  turn  ~(tap in apps)
  |=  app=@tas
  ^-  card
  :*  %give  %fact
      ~[/app/(scot %tas app)]
      noun+!>(`app-view`(app-view-of new app))
  ==
::  the app's holders and what each has, as of this state
::
++  app-view-of
  |=  [s=state-17 app=@tas]
  ^-  app-view
  :+  app  next-seq.s
  %-  ~(gas by *(map ship @ud))
  %+  murn  ~(tap by balances.s)
  |=  [a=account n=@ud]
  ^-  (unit [ship @ud])
  ?.  ?=([%app *] a)  ~
  ?.  =(app app.a)  ~
  `[who.a n]
::  §16 point 5 / §17: the two cards for every reconciliation that has
::  just been started -- one per independent node.  A slot is "just
::  started" when its entry in `reconciling` is not the one it had, which
::  is true whether a person poked %reconcile or the ledger's own clock
::  did, so both go out the same way and neither can go out twice.
::
++  reconcile-cards
  |=  [old=state-17 new=state-17]
  ^-  (list card)
  %-  zing
  %+  turn  ~(tap by reconciling.new)
  |=  [slot=@tas adr=@ux at=@da]
  ^-  (list card)
  ?:  =(`[adr at] (~(get by reconciling.old) slot))  ~
  :~  (balance-card rpc.new token.new slot adr %one)
      (balance-card rpc2.new token.new slot adr %two)
  ==
::  §17 THE RECONCILE CLOCK (Mike, 14 December 2026).  The brake refuses
::  to sign a permit on a stale agreement; this is what keeps the
::  agreement from going stale on its own.  It arms ONE timer: a ledger
::  that already has one in the future is left alone, so an upgrade or a
::  reload cannot leave two clocks ticking against each other.  With
::  reconcile-every at 0 -- every test ledger -- no timer is set at all.
::
++  tick-cards
  |=  [now=@da st=state-17]
  ^-  [(list card) state-17]
  ?:  =(`@dr`0 reconcile-every.st)  [~ st]
  ?:  ?&(?=(^ next-tick.st) (gth u.next-tick.st now))
    [~ st]
  =/  at  (add now reconcile-every.st)
  [~[[%pass /tick %arvo %b %wait at]] st(next-tick `at)]
::
::  §27 THE ONE TIMER THAT SIGNS.  It is set for the moment the next hold
::  runs out.  Something already due is asked for now, or, after a try that
::  the pause or a stale reconcile refused, in ten minutes.  Only a timer
::  that `next-sign` names does anything when it fires, so pokes that set an
::  earlier one leave no second clock running.
::
++  sign-cards
  |=  [now=@da again=? st=state-17]
  ^-  [(list card) state-17]
  ?.  (can-sign st)  [~ st]
  =/  nx  (sign-next (waiting withdrawals.st permits.st halts.st hold.st))
  ?~  nx  [~ st]
  =/  at=@da
    ?:  (gth u.nx now)  u.nx
    ?:(again (add now sign-retry) now)
  ?:  ?&(?=(^ next-sign.st) (gth u.next-sign.st now) (lte u.next-sign.st at))
    [~ st]
  [~[[%pass /sign %arvo %b %wait at]] st(next-sign `at)]
::  a ledger with no hold signs as it is asked, so there is nothing to wait
::  for; one with no signer, paused or frozen signs nothing
::
++  can-sign
  |=  st=state-17
  ^-  ?
  ?&  ?=(^ signer-key.st)
      ?=(~ halted.st)
      ?!(paused.st)
      ?!(=(`@dr`0 hold.st))
  ==
++  sign-retry  ~m10
::  §27 ONE MESSAGE TO EACH SHIP THAT HAS JUST BEEN HALTED, however many of
::  its withdrawals were: on /notice/[ship] like the notice that started
::  it, as a line in that ship's own dojo, which needs nothing installed
::  there, and (§31) as a Tlon DM from this ship.  The notice and the DM
::  say the same; the dojo line is the short of it, because it must be.
::
++  halt-cards
  |=  [=bowl:gall old=state-17 new=state-17]
  ^-  (list card)
  =/  by-who=(jar ship [id=@t amt=@ud why=@t])
    %+  roll  ~(tap by halts.new)
    |=  [[id=@t h=halt] j=(jar ship [id=@t amt=@ud why=@t])]
    ?:  (~(has by halts.old) id)  j
    =/  w  (~(get by withdrawals.new) id)
    ?~  w  j
    (~(add ja j) who.u.w [id amt.u.w why.h])
  ?:  =(~ by-who)  ~
  =/  tlon=?  (tlon-up bowl)
  %-  zing
  %+  turn  ~(tap by by-who)
  |=  [who=ship l=(list [id=@t amt=@ud why=@t])]
  ^-  (list card)
  =/  t=@t  (halt-text who l)
  :*  [%give %fact ~[/notice/(scot %p who)] noun+!>(`@t`t)]
      [%pass /halt/(scot %p who) %agent [who %hood] %poke %helm-hi !>((halt-line (lent l)))]
      ?:  tlon  [(dm-card bowl who t) ~]
      ((slog leaf+"fhlo-escrow: no Tlon on this ship, so no DM to {(scow %p who)}" ~) ~)
  ==
::  §31 (Mike, 27 December 2026): "A halted ship should a DM from the host."
::  The DM is sent by this ship's own Tlon, which takes a DM only from its
::  own ship, so it comes from the host and nobody else.  Gall makes the
::  message with Tlon's own mark, on Tlon's desk, so no Tlon file is kept
::  here.  If Tlon refuses it the refusal is printed in this ship's dojo;
::  the halt stands either way.
::
++  dm-card
  |=  [=bowl:gall who=ship t=@t]
  ^-  card
  =/  essay  [[~[[%inline ~[t]]] our.bowl now.bowl] [%chat ~] ~ ~]
  =/  act    [who [our.bowl now.bowl] %add essay ~]
  :*  %pass  /halt-dm/(scot %p who)  %agent  [our.bowl %chat]
      %poke-as  %chat-dm-action-1  noun+!>(act)
  ==
::  a poke to an agent that is not there would wait in gall and go out
::  whenever it is installed, so it is asked for first
::
++  tlon-up
  |=  =bowl:gall
  ^-  ?
  .^(? %gu /(scot %p our.bowl)/chat/(scot %da now.bowl)/$)
::
++  deposit-chain-id
  |=  [s=state-17 id=@t]
  ^-  @ux
  =/  pm  (~(get by deposit-permits.s) id)
  ?~  pm  (permit-id id)
  id.u.pm
::
++  top-up-chain-id
  |=  [s=state-17 id=@t]
  ^-  @ux
  =/  pm  (~(get by top-up-permits.s) id)
  ?~  pm  (permit-id id)
  id.u.pm
::
++  chain-id
  |=  [s=state-17 id=@t]
  ^-  @ux
  =/  pm  (~(get by permits.s) id)
  ?~  pm  (permit-id id)
  id.u.pm
::
++  refuse
  |=  why=tape
  ~&  (crip "%fhlo-escrow: refused: {why}")
  (mean leaf+"%fhlo-escrow: refused: {why}" ~)
::  §17 THE GO-LIVE BRAKES (Mike, 14 December 2026), in one place so
::  they can be read and argued with.  Every one of them is a SETTING a
::  live ledger starts with, not a law: %set-caps and %set-reconcile
::  change any of them, and a test ledger starts with all of them off.
::
::  The caps are in base units and are deliberately expressed in lots of
::  6,162 FHLO -- the airdrop share and the auction lot, the only unit
::  this kernel has of "one person's worth" -- so the numbers mean
::  something rather than being round:
::
::    cap-permit  6,162 FHLO: one lot, the most any single permit pays
::    cap-day     61,620 FHLO: ten lots, one ship in twenty-four hours
::
::  and NO LIFETIME CAP: §32 (Mike, 27 December 2026)
::
::  and the clock:
::
::    max    ~h6: the ledger signs no permit if the chain has not agreed
::           about custody in the last six hours
::    every  ~h1: and it asks the chain every hour, so six hours stale
::           means five checks in a row failed to agree or to answer
::
++  go-live-caps
  ^~
  ^-  [cap-permit=@ud cap-day=@ud max=@dr every=@dr hold=@dr]
  :*  lot-amt
      (mul 10 lot-amt)
      ~h6
      ~h1
      ::  §18 (Mike, 14 December 2026) the hold: a whole day between the
      ::  request and a permit.  It is NOT the same brake as max above,
      ::  and neither replaces the other -- max is about how fresh the
      ::  chain figures are, this is about giving the ship time to say no.
      ~d1
  ==
::  §4 genesis state
::
++  fresh
  |=  [al=(map ship (set role)) sb=?]
  ^-  state-17
  =|  s=state-17
  %_  s
    balances
      %-  ~(gas by *(map account @ud))
      :~  [[%airdrop-pool ~] pool-gen]
          [[%reserve ~] res-gen]
      ==
    genesis          (add pool-gen res-gen)
    genesis-reserve  res-gen
    wallets          [(add pool-gen res-gen) 0]
    allow            al
    next-seq         1
    top-up           |                ::  rules 25, 28: starts off (a bunt ? is &)
    ::  no node, so no expiry returns anything until an admin sets one
    rpc              ''
    ::  a fresh permit is live for seven days; no signer and no domain, so
    ::  until an admin sets all three the ledger signs nothing
    permit-window    ~d7
    ::  §14 rule 22: re-deposit starts OFF (a bunt ? is &), and a deposit
    ::  is credited only once it is twelve blocks deep
    deposit          |
    min-confirms     12
    ::  §15 the flag: $9,998 in any rolling day, and no price to mark
    ::  anything at until an auction clears or an admin sets one
    flag-usd6        flag-dollars
    flag-span        flag-window
    ::  §16 the twelve permit points.  No second node, so no chain check
    ::  goes out at all; no caps (a cap is a number Mike sets, not one
    ::  the kernel invents); not paused; no switch key, so the host's own
    ::  poke is the authority until one is set; and A WALLET IS LINKED
    ::  ONLY AFTER IT SIGNS, which is on from genesis.
    rpc2             ''
    paused           |
    link-sig         &
    confirm-chain    |
    ::  §16 point 5: no token to read a custody balance from until an
    ::  admin sets one, and so nothing to reconcile
    token            0x0
    sandbox          sb
    ::  §17 (Mike, 14 December 2026).  A TEST ledger starts as it always
    ::  did: no caps, no clock and no brake, so every proof written
    ::  before today still reads the same ledger.  A GO-LIVE ledger starts
    ::  with all three on, because the brakes must not depend on a person
    ::  remembering them on the day.  The numbers are PLACEHOLDER SETTINGS -- %set-caps and
    ::  %set-reconcile change any of them -- and they are written down in
    ::  ++go-live-caps where a reader will find them.
    cap-permit       ?:(sb 0 cap-permit:go-live-caps)
    cap-day          ?:(sb 0 cap-day:go-live-caps)
    reconcile-max    ?:(sb `@dr`0 max:go-live-caps)
    reconcile-every  ?:(sb `@dr`0 every:go-live-caps)
    ::  §18 the hold and the second key, by the same rule: a test ledger
    ::  starts with neither, so every proof written before today reads
    ::  the ledger it expects; a go-live ledger is born with both.
    hold             ?:(sb `@dr`0 hold:go-live-caps)
    withdraw-sig     ?!(sb)
    ship-moves       |                ::  §28
  ==
::
::  §8 the balance arithmetic -- ++bal, ++put-bal, ++apply-legs and
::  ++total -- now lives in lib/fhlo-escrow, with every other pure arm of
::  this kernel, so that ALL OR NONE can be judged with no ship at all
::  (rule 45 asks for exactly that, and tools/confirm-eval.py does it).
::  The agent imports the lib with *, so every call site here is
::  unchanged and there is one definition of each, not two.
::
::  custody = every account except %withdrawn
::
++  custody
  |=  b=(map account @ud)
  ^-  @ud
  (sub (total b) (bal b [%withdrawn ~]))
::  §8 invariants
::
++  check
  |=  s=state-17
  ^-  [i1=? i2=? i3=?]
  =/  rv  (bal balances.s [%reserve ~])
  :+  =((total balances.s) (add genesis.s total-in.s))
    (lte (custody balances.s) (add w1.wallets.s w2.wallets.s))
  ?&  (lte rv genesis-reserve.s)
      =((sub genesis-reserve.s rv) (mul lots-sold.s lot-amt))
  ==
::
++  why-not
  |=  c=[i1=? i2=? i3=?]
  ^-  (unit @t)
  =/  bad=(list tape)
    %-  zing
    ^-  (list (list tape))
    :~  ?:(i1.c ~ ~["I1 conservation"])
        ?:(i2.c ~ ~["I2 solvency"])
        ?:(i3.c ~ ~["I3 reserve"])
    ==
  ?~  bad  ~
  `(crip "invariant failed: {(zing (join ", " bad))}")
::
++  view
  |=  n=@ud
  ^-  amount
  [n (div n one)]
::
::  the permit settings a reader may see: the address the key derives, never
::  the key, plus the two hashes a reader can check by hand
::
++  permits-of
  |=  s=state-17
  ^-  permit-view
  :*  signer-address.s
      permit-chain.s
      permit-contract.s
      permit-window.s
      withdraw-typehash
      (domain-separator permit-chain.s permit-contract.s)
      ~(wyt by permits.s)
  ==
::
++  totals-of
  |=  s=state-17
  ^-  totals
  =/  c   (check s)
  =/  cu  (custody balances.s)
  =/  w   (add w1.wallets.s w2.wallets.s)
  :*  (view genesis.s)
      (view total-in.s)
      (view cu)
      (view (bal balances.s [%withdrawn ~]))
      [(view w1.wallets.s) (view w2.wallets.s)]
      ?:((lth w cu) [& (view (sub cu w))] [| (view (sub w cu))])
      i1.c
      i2.c
      i3.c
  ==
::  §12 the vault read out.  ++vault-all is every receipt in sequence
::  order; ++vault-pull turns a list of sequence numbers from one of the
::  indices back into the receipts themselves.
::
++  vault-all
  |=  v=((mop @ud receipt) lth)
  ^-  (list receipt)
  (turn (tap:von v) tail)
::
++  vault-pull
  |=  [v=((mop @ud receipt) lth) seqs=(list @ud)]
  ^-  (list receipt)
  %+  murn  seqs
  |=(n=@ud (get:von v n))
::  §14 what a reader may see of the re-deposit
::
++  deposits-of
  |=  s=state-17
  ^-  deposit-view
  :*  deposit.s
      min-confirms.s
      deposit-typehash
      ~(wyt by deposits.s)
      ~(wyt by deposit-permits.s)
      (lent flags.s)
      flag-usd6.s
      flag-span.s
      marked.s
  ==
::  §16 what a reader may see of the limits and the switches: no key, and
::  only the switch key's ADDRESS, so a flip's signature can be checked
::  by anyone against the message the lib writes.
::
++  guard-of
  |=  s=state-17
  ^-  guard-view
  :*  ?&(?!(=('' rpc.s)) ?!(=('' rpc2.s)) ?!(=(rpc.s rpc2.s)))
      cap-permit.s
      cap-day.s
      paused.s
      switch-address.s
      link-sig.s
      confirm-chain.s
      (lent notices.s)
      ~(wyt in no-link.s)
  ==
::  /x/balance/<account> path segments
::
++  parse-account
  |=  p=path
  ^-  (unit account)
  ?+  p  ~
    [%airdrop-pool ~]  `[%airdrop-pool ~]
    [%reserve ~]       `[%reserve ~]
    [%llc ~]           `[%llc ~]
    [%withdrawn ~]     `[%withdrawn ~]
  ::
      [%l2-reserved @ ~]
    (bind (slaw %p i.t.p) |=(w=ship [%l2-reserved w]))
  ::
      [%player @ ~]
    (bind (slaw %p i.t.p) |=(w=ship [%player w]))
  ::
      [%withdrawal-pending @ ~]
    (bind (slaw %p i.t.p) |=(w=ship [%withdrawal-pending w]))
  ::
      [%unmatched @ ~]
    (bind (slaw %ux i.t.p) |=(x=@ux [%unmatched x]))
  ::
      [%app @ @ ~]
    ?.  ((sane %tas) i.t.p)  ~
    (bind (slaw %p i.t.t.p) |=(w=ship [%app `@tas`i.t.p w]))
  ==
::  ++from-1: %1 to %2 adds the withdrawal permits (rule 23), empty: no
::  signer, no domain, a seven-day window.  Until an admin sets all three the
::  ledger signs nothing and withdraws exactly as it did.
::
++  from-1
  |=  o=state-1
  ^-  state-2
  :*  %2
      balances.o  genesis.o  genesis-reserve.o  total-in.o  wallets.o
      allow.o  used.o  links.o  pending-lots.o  lots-sold.o  withdrawals.o
      journal.o  next-seq.o  halted.o  sandbox.o  top-up.o
      ~  ~  0  0x0  ~d7  ~
  ==
::  ++from-2: %2 to %3 (Mike, 13 December 2026).  Many wallets, one
::  active: a ship that had exactly one link keeps it as its active
::  wallet, and a ship that somehow had several gets none and must
::  choose -- which is the bug this version fixes, so it is not guessed
::  at here either.  No node yet, no check in flight, and every pending
::  withdrawal's clock starts now rather than in a past nobody recorded.
::
++  from-2
  |=  [o=state-2 now=@da]
  ^-  state-3
  =/  once=(map ship @ux)
    =/  by-ship=(jar ship @ux)
      %+  roll  ~(tap by links.o)
      |=  [[w=@ux p=ship] j=(jar ship @ux)]
      (~(add ja j) p w)
    %-  ~(gas by *(map ship @ux))
    %+  murn  ~(tap by by-ship)
    |=  [p=ship ws=(list @ux)]
    ^-  (unit [ship @ux])
    ?.  ?=([@ ~] ws)  ~
    `[p i.ws]
  :*  %3
      balances.o  genesis.o  genesis-reserve.o  total-in.o  wallets.o
      allow.o  used.o  links.o  once  pending-lots.o  lots-sold.o
      %-  ~(run by withdrawals.o)
      |=([w=ship a=@ud] [w a now])
      journal.o  next-seq.o  halted.o  sandbox.o  top-up.o
      signer-key.o  signer-address.o  permit-chain.o  permit-contract.o
      permit-window.o  permits.o  ''  ~
  ==
::  ++from-3: %3 to %4 (13 December 2026).  An empty vault, no badge and
::  the re-deposit switch OFF -- the three of them start where a fresh
::  ledger starts them.  A ledger upgrading in place has receipts it
::  never filed, and they are not invented here: the journal still holds
::  every entry it ever wrote, and the vault holds the signed receipt for
::  every entry written from this version on.  Nothing a ship has
::  withdrawn is credited back either, because `out` starts empty: a
::  re-deposit is allowed only for what this version watched leave.
::
++  from-3
  |=  o=state-3
  ^-  state-4
  :*  %4
      balances.o  genesis.o  genesis-reserve.o  total-in.o  wallets.o
      allow.o  used.o  links.o  active.o  pending-lots.o  lots-sold.o
      withdrawals.o  journal.o  next-seq.o  halted.o  sandbox.o  top-up.o
      signer-key.o  signer-address.o  permit-chain.o  permit-contract.o
      permit-window.o  permits.o  ~  rpc.o  checking.o
      ~  ~  ~  ~                              ::  the vault and its indices
      ~                                       ::  no badge is registered
      |  12  ~  ~  ~  ~                       ::  re-deposit, off
  ==
::  ++from-4: %4 to %5 (Mike's answers, 13 December 2026).  One empty map
::  of held re-deposits, and nothing else: a %4 ledger can hold no hold
::  to carry over, because %4 refused the deposits that %5 holds instead.
::  `out` carries over as it stood and goes on meaning what it meant --
::  what the ship has taken out and not yet put back -- but it is no
::  longer a refusal, only how much of a re-deposit credits at once.
::
++  from-4
  |=  o=state-4
  ^-  state-5
  :*  %5
      balances.o  genesis.o  genesis-reserve.o  total-in.o  wallets.o
      allow.o  used.o  links.o  active.o  pending-lots.o  lots-sold.o
      withdrawals.o  journal.o  next-seq.o  halted.o  sandbox.o  top-up.o
      signer-key.o  signer-address.o  permit-chain.o  permit-contract.o
      permit-window.o  permits.o  permit-who.o  rpc.o  checking.o
      vault.o  by-key.o  by-ship.o  by-app.o  badges.o
      deposit.o  min-confirms.o
      ::  a %4 ledger kept one number where %5 keeps two.  Its `out` is
      ::  what it watched leave and not come back, and in a %4 ledger
      ::  nothing ever came back -- the credit path could only reduce it
      ::  below a ship's history, and %4 refused every deposit that
      ::  would have.  So `out` is the honest seed for both, and the
      ::  history is understated for nobody.
      out.o  out.o
      deposits.o  deposit-permits.o  depositing.o
      ~                                       ::  nothing is held yet
  ==
::  ++from-5: %5 to %6 (Mike, 13 December 2026).  THE HOLD IS REMOVED.
::  A %5 ledger that still had FHLO sitting in [%held who] would have to
::  have it credited here -- but no such ledger exists: %5 ran in a
::  sandbox for three hours and the account is gone from the type, so a state
::  carrying one cannot be read by this version at all.  That is
::  deliberate, and it is written down in the proof file rather than
::  worked around with an account nothing writes.
::
::  Everything %6 adds starts where a fresh ledger starts it: no sale
::  recorded (the purchases already in the journal keep their entries,
::  and their vendor signatures still verify against the purchase text
::  they were signed over), no price marked until an auction clears or an
::  admin sets one, the threshold at $9,998 in a rolling day, no second
::  node -- so NO CHAIN CHECK GOES OUT until one is set -- no caps, not
::  paused, no switch key, and the link signature REQUIRED.
::
::  §19: the %held account is gone, so a %5 ledger's balances are read
::  with the union they were written with and then narrowed.  A ZERO
::  %held key is simply dropped -- it is a key with no money behind it --
::  and a %held balance that still holds FHLO stops the load in words:
::  the hold existed for three hours, in a sandbox, so there is no such
::  ledger anywhere, and guessing whose money it was is not ours to do.
::
::  one leg of a %5 entry, as this kernel's leg.  A leg that touches the
::  retired %held account stops the load: that money was somebody's, and
::  the ledger will not guess whose.  No such ledger exists outside the
::  sandbox the hold lived in for three hours.
::
++  leg-from-5
  |=  l=leg-5
  ^-  leg
  ?:  ?=([%held *] to.l)
    ~|  %fhlo-escrow-held-entry-cannot-be-migrated
    !!
  ?~  from.l  [~ to.l amt.l]
  ?:  ?=([%held *] u.from.l)
    ~|  %fhlo-escrow-held-entry-cannot-be-migrated
    !!
  [`u.from.l to.l amt.l]
::
++  entry-from-5
  |=  e=entry-5
  ^-  entry
  [seq.e when.e src.e kind.e key.e (turn legs.e leg-from-5)]
::
++  receipt-from-5
  |=  r=receipt-5
  ^-  receipt
  :*  seq.r  when.r  src.r  kind.r  key.r  id.r  app.r
      (turn legs.r leg-from-5)  digest.r  sig.r
  ==
::
++  journal-from-5
  |=  j=((mop @ud entry-5) lth)
  ^-  ((mop @ud entry) lth)
  %+  gas:jon  *((mop @ud entry) lth)
  %+  turn  (tap:jon-5 j)
  |=([k=@ud e=entry-5] [k (entry-from-5 e)])
::
++  vault-from-5
  |=  v=((mop @ud receipt-5) lth)
  ^-  ((mop @ud receipt) lth)
  %+  gas:von  *((mop @ud receipt) lth)
  %+  turn  (tap:von-5 v)
  |=([k=@ud r=receipt-5] [k (receipt-from-5 r)])
::
++  balances-from-5
  |=  o=(map account-5 @ud)
  ^-  (map account @ud)
  %-  ~(gas by *(map account @ud))
  %-  zing
  %+  turn  ~(tap by o)
  |=  [k=account-5 n=@ud]
  ^-  (list [account @ud])
  ?.  ?=([%held *] k)  ~[[`account`k n]]
  ?:  =(0 n)  ~
  ~|  %fhlo-escrow-held-balance-cannot-be-migrated
  !!
::
++  from-5
  |=  o=state-5
  ^-  state-6
  :*  %6
      (balances-from-5 balances.o)  genesis.o  genesis-reserve.o  total-in.o  wallets.o
      allow.o  used.o  links.o  active.o  pending-lots.o  lots-sold.o
      withdrawals.o  (journal-from-5 journal.o)  next-seq.o  halted.o  sandbox.o  top-up.o
      signer-key.o  signer-address.o  permit-chain.o  permit-contract.o
      permit-window.o  permits.o  permit-who.o  rpc.o  checking.o
      (vault-from-5 vault.o)  by-key.o  by-ship.o  by-app.o  badges.o
      deposit.o  min-confirms.o  withdrew.o  out.o
      deposits.o  deposit-permits.o  depositing.o
      ~                                       ::  no sale recorded yet
      ~  flag-dollars  ~d1  ~  ~              ::  §15 the flag
      ''  ~                                   ::  §16 no second node yet
      0  0  0  ~  |                           ::  no caps, not paused
      ~  &  |                                 ::  no switch key; links signed
      ~  ~                                    ::  no notice, no no-link list
      0x0  ~                                  ::  no token, nothing in flight
  ==
::  ++from-6: %6 to %7 (14 December 2026).  The threat review's three
::  findings, and nothing else: the player's signature on a move in, the
::  reconcile brake, and the reconcile clock.  An EXISTING ledger keeps
::  the behaviour it had -- no clock, no brake, and move-sig OFF -- so a
::  running ship does not wake up refusing every move it took yesterday.
::  Mike turns each on when he means to, and a FRESH go-live ledger starts
::  with all three on (++fresh).
::
++  from-6
  |=  o=state-6
  ^-  state-7
  :*  %7
      balances.o  genesis.o  genesis-reserve.o  total-in.o  wallets.o
      allow.o  used.o  links.o  active.o  pending-lots.o  lots-sold.o
      withdrawals.o  journal.o  next-seq.o  halted.o  sandbox.o  top-up.o
      signer-key.o  signer-address.o  permit-chain.o  permit-contract.o
      permit-window.o  permits.o  permit-who.o  rpc.o  checking.o
      vault.o  by-key.o  by-ship.o  by-app.o  badges.o
      deposit.o  min-confirms.o  withdrew.o  out.o
      deposits.o  deposit-permits.o  depositing.o  sales.o
      marked.o  flag-usd6.o  flag-span.o  deposit-log.o  flags.o
      rpc2.o  answers.o
      cap-permit.o  cap-day.o  cap-life.o  asked.o  paused.o
      switch-address.o  link-sig.o  confirm-chain.o
      notices.o  no-link.o
      token.o  reconciling.o
      ~  ~  `@dr`0  `@dr`0  |  ~              ::  §17 as it was: no brake
  ==
::  §18 (Mike, 14 December 2026) %7 -> %8: the hold and the second key.
::  A ledger carried over starts with NEITHER -- hold 0 and withdraw-sig
::  off -- so a running ledger goes on behaving exactly as it did, and
::  the protections are turned on by the switch key (or born on, in the
::  go-live build).  A migration that silently held every withdrawal for
::  a day would be a surprise, and a surprise is the one thing a ledger
::  may not do.
::
++  from-7
  |=  o=state-7
  ^-  state-8
  :*  %8
      balances.o  genesis.o  genesis-reserve.o  total-in.o  wallets.o
      allow.o  used.o  links.o  active.o  pending-lots.o  lots-sold.o
      withdrawals.o  journal.o  next-seq.o  halted.o  sandbox.o  top-up.o
      signer-key.o  signer-address.o  permit-chain.o  permit-contract.o
      permit-window.o  permits.o  permit-who.o  rpc.o  checking.o
      vault.o  by-key.o  by-ship.o  by-app.o  badges.o
      deposit.o  min-confirms.o  withdrew.o  out.o
      deposits.o  deposit-permits.o  depositing.o  sales.o
      marked.o  flag-usd6.o  flag-span.o  deposit-log.o  flags.o
      rpc2.o  answers.o
      cap-permit.o  cap-day.o  cap-life.o  asked.o  paused.o
      switch-address.o  link-sig.o  confirm-chain.o
      notices.o  no-link.o
      token.o  reconciling.o
      custody-adr.o  reconciled.o  reconcile-max.o  reconcile-every.o
      move-sig.o  next-tick.o
      `@dr`0  |                            ::  §18 as it was: no hold
  ==
::  §20 (Mike, 14 December 2026) %8 -> %9: move-sig is DROPPED, and
::  nothing takes its place.  A move into an app is the player's own poke
::  now, so there is no requirement left for a switch to hold, and a
::  ledger carried over keeps every balance, every permit and every
::  setting it had.  What DOES change for a running ledger, in every
::  build and with no switch to turn it off, is that an app agent can no
::  longer move a player's balance in: that is the point of the
::  amendment, and it is the one thing a reader of this arm should take
::  away from it.
::
++  from-8
  |=  o=state-8
  ^-  state-9
  :*  %9
      balances.o  genesis.o  genesis-reserve.o  total-in.o  wallets.o
      allow.o  used.o  links.o  active.o  pending-lots.o  lots-sold.o
      withdrawals.o  journal.o  next-seq.o  halted.o  sandbox.o  top-up.o
      signer-key.o  signer-address.o  permit-chain.o  permit-contract.o
      permit-window.o  permits.o  permit-who.o  rpc.o  checking.o
      vault.o  by-key.o  by-ship.o  by-app.o  badges.o
      deposit.o  min-confirms.o  withdrew.o  out.o
      deposits.o  deposit-permits.o  depositing.o  sales.o
      marked.o  flag-usd6.o  flag-span.o  deposit-log.o  flags.o
      rpc2.o  answers.o
      cap-permit.o  cap-day.o  cap-life.o  asked.o  paused.o
      switch-address.o  link-sig.o  confirm-chain.o
      notices.o  no-link.o
      token.o  reconciling.o
      custody-adr.o  reconciled.o  reconcile-max.o  reconcile-every.o
      next-tick.o
      hold.o  withdraw-sig.o
  ==
::
++  from-9
  |=  o=state-9
  ^-  state-10
  ::  §25 rule 45: two new fields and nothing else moves.  A ledger that
  ::  comes forward has no panel open and no nonce spent, which is the
  ::  truth about it: no app had asked for one.
  :*  %10
      balances.o  genesis.o  genesis-reserve.o  total-in.o  wallets.o
      allow.o  used.o  links.o  active.o  pending-lots.o  lots-sold.o
      withdrawals.o  journal.o  next-seq.o  halted.o  sandbox.o  top-up.o
      signer-key.o  signer-address.o  permit-chain.o  permit-contract.o
      permit-window.o  permits.o  permit-who.o  rpc.o  checking.o
      vault.o  by-key.o  by-ship.o  by-app.o  badges.o
      deposit.o  min-confirms.o  withdrew.o  out.o
      deposits.o  deposit-permits.o  depositing.o  sales.o
      marked.o  flag-usd6.o  flag-span.o  deposit-log.o  flags.o
      rpc2.o  answers.o
      cap-permit.o  cap-day.o  cap-life.o  asked.o  paused.o
      switch-address.o  link-sig.o  confirm-chain.o
      notices.o  no-link.o
      token.o  reconciling.o
      custody-adr.o  reconciled.o  reconcile-max.o  reconcile-every.o
      next-tick.o
      hold.o  withdraw-sig.o
      ~  ~
  ==
::
::  §18 red-team finding 1 (17 December 2026): a withdrawal carries the
::  destination its own signature named.  A %10 ledger did not write one
::  down, so there is nothing to recover but the ship's ACTIVE wallet --
::  which is what the old ++issue would have paid anyway, so a ledger
::  that comes forward pays exactly what it would have paid before, and
::  is pinned from here on.  A ship with no active wallet pins the zero
::  address, and 0x0 is refused at signing time (++issue already), so a
::  withdrawal the old ledger could not have paid stays unpayable.
::
++  from-10
  |=  o=state-10
  ^-  state-11
  :*  %11
      balances.o  genesis.o  genesis-reserve.o  total-in.o  wallets.o
      allow.o  used.o  links.o  active.o  pending-lots.o  lots-sold.o
      ::  the one field that changes shape
      %-  ~(run by withdrawals.o)
      |=  w=[who=ship amt=@ud when=@da]
      ^-  withdrawal
      [who.w amt.w when.w (~(gut by active.o) who.w 0x0)]
    ::
      journal.o  next-seq.o  halted.o  sandbox.o  top-up.o
      signer-key.o  signer-address.o  permit-chain.o  permit-contract.o
      permit-window.o  permits.o  permit-who.o  rpc.o  checking.o
      vault.o  by-key.o  by-ship.o  by-app.o  badges.o
      deposit.o  min-confirms.o  withdrew.o  out.o
      deposits.o  deposit-permits.o  depositing.o  sales.o
      marked.o  flag-usd6.o  flag-span.o  deposit-log.o  flags.o
      rpc2.o  answers.o
      cap-permit.o  cap-day.o  cap-life.o  asked.o  paused.o
      switch-address.o  link-sig.o  confirm-chain.o
      notices.o  no-link.o
      token.o  reconciling.o
      custody-adr.o  reconciled.o  reconcile-max.o  reconcile-every.o
      next-tick.o
      hold.o  withdraw-sig.o
      confirms.o  nonces.o
  ==
::
::
::  §26 red-team finding 7 (Mike, 17 December 2026): the buy-in cap.  A
::  %11 ledger never asked a player for one, and the most an app could
::  settle out of a holder was the whole balance inside it -- so each
::  holder already inside an app comes forward with THAT as its cap,
::  which is exactly what it was exposed to before.  Nothing inside any
::  app behaves differently until the balance moves out and back in.
::
++  from-11
  |=  o=state-11
  ^-  state-12
  :*  %12
      balances.o  genesis.o  genesis-reserve.o  total-in.o  wallets.o
      allow.o  used.o  links.o  active.o  pending-lots.o  lots-sold.o
      withdrawals.o  journal.o  next-seq.o  halted.o  sandbox.o
      top-up.o  signer-key.o  signer-address.o  permit-chain.o
      permit-contract.o  permit-window.o  permits.o  permit-who.o
      rpc.o  checking.o  vault.o  by-key.o  by-ship.o  by-app.o
      badges.o  deposit.o  min-confirms.o  withdrew.o  out.o
      deposits.o  deposit-permits.o  depositing.o  sales.o  marked.o
      flag-usd6.o  flag-span.o  deposit-log.o  flags.o  rpc2.o
      answers.o  cap-permit.o  cap-day.o  cap-life.o  asked.o
      paused.o  switch-address.o  link-sig.o  confirm-chain.o
      notices.o  no-link.o  token.o  reconciling.o  custody-adr.o
      reconciled.o  reconcile-max.o  reconcile-every.o  next-tick.o
      hold.o  withdraw-sig.o  confirms.o  nonces.o
      %-  ~(gas by *(map [@tas ship] buy-in))
      %+  murn  ~(tap by balances.o)
      |=  [a=account n=@ud]
      ^-  (unit [[@tas ship] buy-in])
      ?.  ?=(%app -.a)  ~
      ?:  =(0 n)  ~
      `[[app.a who.a] [n 0 0]]
  ==
::  ++from-12: %12 to %13 (red-team finding 10).  No auction contract,
::  so a sandbox ledger pays lots exactly as it did, and nothing asked.
::
++  from-12
  |=  o=state-12
  ^-  state-13
  :*  %13
      balances.o  genesis.o  genesis-reserve.o  total-in.o  wallets.o
      allow.o  used.o  links.o  active.o  pending-lots.o  lots-sold.o
      withdrawals.o  journal.o  next-seq.o  halted.o  sandbox.o
      top-up.o  signer-key.o  signer-address.o  permit-chain.o
      permit-contract.o  permit-window.o  permits.o  permit-who.o
      rpc.o  checking.o  vault.o  by-key.o  by-ship.o  by-app.o
      badges.o  deposit.o  min-confirms.o  withdrew.o  out.o
      deposits.o  deposit-permits.o  depositing.o  sales.o  marked.o
      flag-usd6.o  flag-span.o  deposit-log.o  flags.o  rpc2.o
      answers.o  cap-permit.o  cap-day.o  cap-life.o  asked.o
      paused.o  switch-address.o  link-sig.o  confirm-chain.o
      notices.o  no-link.o  token.o  reconciling.o  custody-adr.o
      reconciled.o  reconcile-max.o  reconcile-every.o  next-tick.o
      hold.o  withdraw-sig.o  confirms.o  nonces.o  buy-ins.o
      0x0  ~
  ==
::
::  ++from-13: %13 to %14 (red-team finding 16, Mike 18 December 2026).
::  Confirm codes expire.  A %13 nonce with an open panel keeps that
::  panel's expiry.  One with no open panel is dropped: its panel went
::  either because it was PAID (app/id is in `used` for ever, so the
::  request is refused as charged) or because it EXPIRED (so the request
::  is refused as expired).  Either way the nonce no longer guards it.
::
++  from-13
  |=  o=state-13
  ^-  state-14
  =/  n=(map @t @ud)
    %-  ~(rep in nonces.o)
    |=  [k=@t acc=(map @t @ud)]
    =/  c  (~(get by confirms.o) k)
    ?~  c  acc
    (~(put by acc) k expires.req.u.c)
  :*  %14
      balances.o  genesis.o  genesis-reserve.o  total-in.o  wallets.o
      allow.o  used.o  links.o  active.o  pending-lots.o  lots-sold.o
      withdrawals.o  journal.o  next-seq.o  halted.o  sandbox.o
      top-up.o  signer-key.o  signer-address.o  permit-chain.o
      permit-contract.o  permit-window.o  permits.o  permit-who.o
      rpc.o  checking.o  vault.o  by-key.o  by-ship.o  by-app.o
      badges.o  deposit.o  min-confirms.o  withdrew.o  out.o
      deposits.o  deposit-permits.o  depositing.o  sales.o  marked.o
      flag-usd6.o  flag-span.o  deposit-log.o  flags.o  rpc2.o
      answers.o  cap-permit.o  cap-day.o  cap-life.o  asked.o
      paused.o  switch-address.o  link-sig.o  confirm-chain.o
      notices.o  no-link.o  token.o  reconciling.o  custody-adr.o
      reconciled.o  reconcile-max.o  reconcile-every.o  next-tick.o
      hold.o  withdraw-sig.o  confirms.o  n  buy-ins.o
      auction-contract.o  collecting.o
  ==
::  ++from-14: %14 to %15 (red-team findings 12 and 18).  No re-deposit
::  contract and no top-up contract: FhloDeposit.sol was never deployed
::  and the re-deposit switch is off, so nothing was ever read at the
::  vault's address that a reader would miss; an admin sets each before
::  either road signs anything.  No top-up asked, signed or in flight.
::
++  from-14
  |=  o=state-14
  ^-  state-15
  :*  %15
      balances.o  genesis.o  genesis-reserve.o  total-in.o  wallets.o
      allow.o  used.o  links.o  active.o  pending-lots.o  lots-sold.o
      withdrawals.o  journal.o  next-seq.o  halted.o  sandbox.o
      top-up.o  signer-key.o  signer-address.o  permit-chain.o
      permit-contract.o  permit-window.o  permits.o  permit-who.o
      rpc.o  checking.o  vault.o  by-key.o  by-ship.o  by-app.o
      badges.o  deposit.o  min-confirms.o  withdrew.o  out.o
      deposits.o  deposit-permits.o  depositing.o  sales.o  marked.o
      flag-usd6.o  flag-span.o  deposit-log.o  flags.o  rpc2.o
      answers.o  cap-permit.o  cap-day.o  cap-life.o  asked.o
      paused.o  switch-address.o  link-sig.o  confirm-chain.o
      notices.o  no-link.o  token.o  reconciling.o  custody-adr.o
      reconciled.o  reconcile-max.o  reconcile-every.o  next-tick.o
      hold.o  withdraw-sig.o  confirms.o  nonces.o  buy-ins.o
      auction-contract.o  collecting.o
      0x0  0x0  ~  ~  ~
  ==
::
::  ++from-15: %15 to %16 (24 December 2026).  Nothing is halted, no timer
::  is set (++on-load arms it), and no ship-to-ship move is allowed.
::
++  from-15
  |=  o=state-15
  ^-  state-16
  [%16 +.o(topping [topping.o ~ ~ |])]
::
::  ++from-16: %16 to %17 (27 December 2026).  §32 the lifetime cap is
::  dropped, whatever it was set to.  Every other figure and setting comes
::  forward as it was, the other two caps included.
::
++  from-16
  |=  o=state-16
  ^-  state-17
  :*  %17
      balances.o  genesis.o  genesis-reserve.o  total-in.o  wallets.o
      allow.o  used.o  links.o  active.o  pending-lots.o  lots-sold.o
      withdrawals.o  journal.o  next-seq.o  halted.o  sandbox.o  top-up.o
      signer-key.o  signer-address.o  permit-chain.o  permit-contract.o
      permit-window.o  permits.o  permit-who.o  rpc.o  checking.o  vault.o
      by-key.o  by-ship.o  by-app.o  badges.o  deposit.o  min-confirms.o
      withdrew.o  out.o  deposits.o  deposit-permits.o  depositing.o
      sales.o  marked.o  flag-usd6.o  flag-span.o  deposit-log.o  flags.o
      rpc2.o  answers.o  cap-permit.o  cap-day.o  asked.o  paused.o
      switch-address.o  link-sig.o  confirm-chain.o  notices.o  no-link.o
      token.o  reconciling.o  custody-adr.o  reconciled.o  reconcile-max.o
      reconcile-every.o  next-tick.o  hold.o  withdraw-sig.o  confirms.o
      nonces.o  buy-ins.o  auction-contract.o  collecting.o
      deposit-contract.o  top-up-contract.o  top-ups.o  top-up-permits.o
      topping.o  halts.o  next-sign.o  ship-moves.o
  ==
::
++  ledger
  |_  [=bowl:gall s=state-17]
  ::  §8 the one gate: every balance change goes through here
  ::
  ++  commit
    |=  [kind=@tas key=@t legs=(list leg) next=state-17]
    ^-  state-17
    ::  1. if halted, refuse -- EXCEPT a halt-safe entry, which moves
    ::  nothing and may be the very thing that stops the bleeding.  Taking
    ::  a role away was always possible on a halted ledger (%deny set the
    ::  map directly and asked nobody); now that it leaves a receipt it
    ::  must still be possible, or the fix of 14 December would have taken
    ::  away the one thing a halted ledger most needs to be able to do.
    ?:  ?&  ?=(^ halted.s)
            ?!(?&(=(~ legs) (~(has in halt-safe) kind)))
        ==
      (refuse "ledger is halted")
    ?:  (lien legs |=(l=leg =(0 amt.l)))  (refuse "zero amount")
    ::  2. rule 28: no entry mints, and none moves FHLO out of custody
    ::  or back into it, except the one kind that may (lib/fhlo-escrow)
    =/  rule-28  (legs-why kind sandbox.s legs)
    ?^  rule-28  (refuse u.rule-28)
    ::  3. build the candidate
    =/  nb  (apply-legs balances.next legs)
    ?~  nb  (refuse "balance short")
    =/  e=entry  [next-seq.next now.bowl src.bowl kind key legs]
    ::  §12 rule 15: every movement gets a signed receipt, and it is
    ::  filed HERE, in the one gate every movement goes through, so a
    ::  movement can no more slip past the vault than past rule 28.  An
    ::  entry with no legs moves nothing and gets none.
    =/  rc=(unit receipt)
      ?:  &(=(~ legs) ?!((~(has in always-receipt) kind)))  ~
      :-  ~
      %:  make-receipt
        next-seq.next  now.bowl  src.bowl  kind  key  legs  signer-key.next
      ==
    =/  vt  ?~(rc vault.next (put:von vault.next next-seq.next u.rc))
    =/  ky  ?~(rc by-key.next (~(add ja by-key.next) id.u.rc next-seq.next))
    =/  ap
      ?~  rc  by-app.next
      ?:  =(%$ app.u.rc)  by-app.next
      (~(add ja by-app.next) app.u.rc next-seq.next)
    =/  sh
      ?~  rc  by-ship.next
      =/  ws  (legs-ships legs)
      =/  j   by-ship.next
      |-  ^-  (jar ship @ud)
      ?~  ws  j
      $(ws t.ws, j (~(add ja j) i.ws next-seq.next))
    =/  cand=state-17
      %_  next
        balances  u.nb
        used      ?:(=('' key) used.next (~(put in used.next) [kind key]))
        journal   (put:jon journal.next next-seq.next e)
        next-seq  +(next-seq.next)
        vault     vt
        by-key    ky
        by-app    ap
        by-ship   sh
      ==
    ::  4. check the invariants on the candidate
    =/  bad  (why-not (check cand))
    ::  5. all pass: save it; any fails: keep the old state and halt
    ?~  bad  cand
    ::  a halt-safe entry on an ALREADY halted ledger applies: the
    ::  invariants were failing before it and it moved nothing, so
    ::  re-halting here would throw away the record of the revocation
    ?^  halted.s  cand
    =/  why  (crip "{(trip u.bad)}; {(trip kind)} not applied")
    %-  (slog leaf+"%fhlo-escrow: HALTED: {(trip why)}" ~)
    s(halted `[now.bowl why])
  ::
  ::  §17 when the chain last agreed about custody.  BOTH slots must be
  ::  fresh, so this is the OLDER of the two: a ledger that has checked
  ::  one wallet this minute and the other last week has not checked
  ::  custody.  ~ if either slot has never agreed at all.
  ::
  ++  reconcile-last
    |=  r=(map @tas @da)
    ^-  (unit @da)
    =/  a  (~(get by r) %w1)
    =/  b  (~(get by r) %w2)
    ?~  a  ~
    ?~  b  ~
    `?:((lth u.a u.b) u.a u.b)
  ::
  ::  §17 THE RECONCILE CLOCK'S OWN WORK.  Every slot the ledger has ever
  ::  been asked about is asked again, at the address it was asked about
  ::  last.  A slot already in flight is left alone, and with no token or
  ::  no pair of nodes nothing goes out at all -- the same conditions
  ::  ++reconcile-why puts on a person's poke, because a clock is not a
  ::  reason to lower them.  No balance moves here and no state is
  ::  decided: the answers arrive in ++on-arvo like any other.
  ::
  ++  tick-start
    ^-  state-17
    =/  slots=(list [slot=@tas adr=@ux])
      %+  turn  ~(tap by custody-adr.s)
      |=([k=@tas v=@ux] [k v])
    =/  st=state-17  s(next-tick ~)
    |-  ^-  state-17
    ?~  slots  st
    =/  slot  slot.i.slots
    ?:  ?|  =(0x0 token.st)
            ?=(^ (nodes-why rpc.st rpc2.st))
            (~(has by reconciling.st) slot)
        ==
      $(slots t.slots)
    %=  $
      slots  t.slots
      st
        %=    st
            reconciling
          (~(put by reconciling.st) slot [adr.i.slots now.bowl])
        ::
            answers
          (~(del by answers.st) [%balance (scot %tas slot)])
        ==
    ==
  ::
  ++  used-key
    |=  [kind=@tas key=@t]
    ^-  ?
    (~(has in used.s) [kind key])
  ::  §18 red-team finding 1: has this ship a withdrawal still open?  A
  ::  withdrawal leaves the map when it is cancelled, confirmed or
  ::  expired, so "open" is exactly "its destination still matters".
  ::
  ++  has-open
    |=  who=ship
    ^-  ?
    %+  lien  ~(tap by withdrawals.s)
    |=  [id=@t w=withdrawal]
    =(who who.w)
  ::  the wallet the permit pays: the ship's ACTIVE one (Mike, 13 December
  ::  2026).  A ship may link as many wallets as it likes; the permit pays
  ::  the active one and no other, so a second link no longer blocks a
  ::  withdrawal -- it used to, and that was the bug.  A withdrawal the
  ::  vault cannot pay is worse than a refused one, so no active wallet
  ::  still means no permit.
  ::
  ::  §18 red-team finding 1 (17 December 2026): NO WITHDRAWAL ARM CALLS
  ::  THIS ANY MORE, and that is the fix.  Resolving a destination at
  ::  signing time is what let a role holder redirect a held withdrawal
  ::  by activating a wallet of its own inside the hold.  The destination
  ::  is pinned into the withdrawal when the request is taken and read
  ::  from there.  The arm stays for the re-deposit side, which resolves
  ::  a wallet the depositor NAMES in its own poke and checks the link.
  ++  player-wallet
    |=  who=ship
    ^-  @ux
    =/  why  (wallet-why (~(get by active.s) who) who)
    ?^  why  (refuse u.why)
    (~(got by active.s) who)
  ::  sign the permit for a withdrawal going pending, if this ledger has a
  ::  signer at all.  With none -- every pier today, since the signer is
  ::  sandbox-only until Mike says where the real key lives -- nothing is
  ::  signed.  With one, the domain must be set too: a permit bound to chain 0
  ::  or to the zero address is a signature over nothing.
  ::
  ++  issue
    |=  [id=@t to=@ux amt=@ud]
    ^-  (unit permit)
    ?~  signer-key.s  ~
    ?:  =(0 permit-chain.s)
      (refuse "the permit domain has no chain id")
    ?:  =(0x0 permit-contract.s)
      (refuse "the permit domain has no verifying contract")
    ?:  =(0x0 to)
      (refuse "a permit cannot pay the zero address")
    :-  ~
    %:  sign-permit
      u.signer-key.s
      permit-chain.s
      permit-contract.s
      to
      amt
      id
      (deadline-of now.bowl permit-window.s)
    ==
  ::  §14 the re-deposit permit.  The switch, the depositor, the wallet's
  ::  link and the domain are all checked by lib/fhlo-escrow first; with
  ::  no signer key nothing is signed, and a re-deposit with no permit is
  ::  a re-deposit the contract will refuse, so nothing moves on chain.
  ::
  ++  issue-deposit
    |=  [id=@t who=ship amt=@ud wallet=@ux]
    ^-  (unit deposit-permit)
    =/  why
      %:  deposit-why
        deposit.s
        who
        amt
        wallet
        (~(gut by withdrew.s) who 0)
        (~(get by links.s) wallet)
        permit-chain.s
        ::  red-team finding 12: the re-deposit contract, not the vault
        deposit-contract.s
      ==
    ?^  why  (refuse u.why)
    ?~  signer-key.s  ~
    :-  ~
    %:  sign-deposit
      u.signer-key.s
      permit-chain.s
      deposit-contract.s
      wallet
      amt
      id
      (deadline-of now.bowl permit-window.s)
    ==
  ::  red-team finding 18: the top-up permit, the same way.  With no
  ::  signer key nothing is signed, and the contract refuses a top-up
  ::  with no permit, so no tokens move.
  ::
  ++  issue-top-up
    |=  [id=@t who=ship amt=@ud wallet=@ux]
    ^-  (unit deposit-permit)
    =/  why
      %:  top-up-why
        top-up.s
        who
        amt
        wallet
        (~(get by links.s) wallet)
        permit-chain.s
        top-up-contract.s
      ==
    ?^  why  (refuse u.why)
    ?~  signer-key.s  ~
    :-  ~
    %:  sign-top-up
      u.signer-key.s
      permit-chain.s
      top-up-contract.s
      wallet
      amt
      id
      (deadline-of now.bowl permit-window.s)
    ==
  ::  §13 rule 31: the app's badges, newest first
  ::
  ++  badges-of  |=(app=@tas `(list badge)`(~(get ja badges.s) app))
  ::  §20 THE ONE MOVEMENT A MOVE IN MAKES: the player's whole balance
  ::  into that player's account under the app (rule 27).  %move-in and
  ::  the sandbox's %test-move-in both come through here, under their own
  ::  journal kinds, so the arithmetic every proof checks is the same
  ::  arithmetic in both and only the authorization differs.
  ::
  ++  move-in-legs
    |=  [kind=@tas app=@tas who=ship cap=@ud]
    ^-  state-17
    =/  n  (bal balances.s [%player who])
    ?:  =(0 n)
      ::  §19 the commonest thing a ship hears, and it should say what
      ::  to do about it
      =/  aw
        %:  admit-why
          %app
          who
          (used-key %claim-airdrop (scot %p who))
          (bal balances.s [%l2-reserved who])
        ==
      %-  refuse
      ?^  aw  u.aw
      %+  weld  "{(scow %p who)} has no balance in escrow to move "
      "into %{(trip app)}."
    ::  §26 the cap the player named rides in on the same entry
    %:  commit  kind  ''  ~[[`[%player who] [%app app who] n]]
      s(buy-ins (buy-in-add buy-ins.s app who cap))
    ==
  ::  §27 sign the permit of one held withdrawal, or refuse and say why.
  ::  %withdraw-issue and the timer both come through here.
  ::
  ++  issue-held
    |=  id=@t
    ^-  state-17
    ::  §18 (Mike, 14 December 2026) THE PERMIT A HELD REQUEST DID NOT
    ::  GET.  %withdraw-request signs nothing while a hold is set, so
    ::  this is where the permit is signed -- and only once the hold has
    ::  run out.  It moves no balance: the balance was already reserved
    ::  as %withdrawal-pending when the request was taken.
    =/  w  (~(get by withdrawals.s) id)
    ?~  w  (refuse "no pending withdrawal {(trip id)}")
    ?:  (~(has by permits.s) id)
      (refuse "withdrawal {(trip id)} already has a permit")
    ::  §27 a person's halt outlasts the hold
    ?:  (~(has by halts.s) id)
      (refuse "withdrawal {(trip id)} is halted: no permit is signed until it is released")
    =/  hw  (hold-why "a permit" when.u.w hold.s now.bowl)
    ?^  hw  (refuse u.hw)
    ::  red-team finding 4 (17 December 2026): THE PAUSE STOPS THIS TOO.
    ::  %withdraw-request refused while paused, but a request taken
    ::  BEFORE the pause sat in its hold with no permit, and this arm
    ::  signed one the moment the hold ran out, paused or not -- so the
    ::  brake stopped new requests and waved through every one already
    ::  queued, which is the queue an attacker would have filled first.
    ::  A permit already signed and handed over cannot be recalled by
    ::  any poke; one not yet signed is not signed while paused.
    ?:  paused.s
      (refuse "withdrawals are paused: no permit is signed while they are")
    ::  the same brake %withdraw-request asks about, asked again HERE,
    ::  because this is the moment the permit is actually signed and a
    ::  stale reconcile must stop that moment, not the earlier one
    =/  rw
      %:  stale-why
        sandbox.s
        reconcile-max.s
        (reconcile-last reconciled.s)
        now.bowl
      ==
    ?^  rw  (refuse u.rw)
    ::  §33 and nothing while a fall in the reserve is unexplained
    =/  sw  w2-why
    ?^  sw  (refuse u.sw)
    ?~  signer-key.s
      (refuse "no withdrawal signer is set, so no permit can be signed")
    ::  §18 red-team finding 1: THE SIGNED DESTINATION, read from the
    ::  withdrawal and from nowhere else.  This arm used to call
    ::  ++player-wallet, which reads the ACTIVE map as it stands now --
    ::  so a wallet linked and activated during the hold was the wallet
    ::  the vault got told to pay, whatever the ship had signed for.
    =/  pm  (issue id to.u.w amt.u.w)
    ?~  pm  (refuse "no permit could be signed for {(trip id)}")
    %:  commit
      %withdraw-issue
      id
      ~
      %=  s
        permits     (~(put by permits.s) id u.pm)
        permit-who  (~(put by permit-who.s) id who.u.w)
      ==
    ==
  ::  §27 THE TIMER'S OWN WORK: every hold that has run out gets its permit.
  ::  One that cannot be signed (a stale reconcile, no domain set) is left
  ::  where it is and said in the log, and stops no other.
  ::
  ++  sign-sweep
    ^-  state-17
    =.  next-sign.s  ~
    ?.  (can-sign s)  s
    =/  due  (sign-due (waiting withdrawals.s permits.s halts.s hold.s) now.bowl)
    |-  ^-  state-17
    ?~  due  s
    =/  r  (mule |.((~(issue-held ledger bowl s) i.due)))
    ?:  ?=(%& -.r)  $(due t.due, s p.r)
    %-  (slog leaf+"%fhlo-escrow: {(trip i.due)}: its hold is over and no permit could be signed yet" ~)
    $(due t.due)
  ::  §6 requests
  ::
  ++  act
    |=  a=action
    ^-  state-17
    ?^  halted.s  (refuse "ledger is halted")
    ::  the one role this request needs.  An app's moves and receipts
    ::  need the agent listed for THAT app; %move-between, which takes a
    ::  balance out of one app and into another, needs both (below).
    =/  r=role
      ?-  -.a
        ?(%claim-airdrop %promote-l2)         %airdrop
        ?(%link %activate %top-up)            %top-up
        ?(%top-up-request %top-up-check)      %top-up
        %lot-pending                          %auction
        ?(%lot-paid %lot-default)             %auction-pay
        ::  §18 %withdraw-issue signs the permit a held request did not
        ::  get, and %withdraw-cancel gives the balance back: the same
        ::  authority that may start a withdrawal may finish or undo one.
        $?  %withdraw-request  %withdraw-confirm  %withdraw-expire
            %withdraw-issue    %withdraw-cancel
            %withdraw-halt     %withdraw-release
        ==
                                              %withdrawal
        %grant                                %grant
        %register-vendor                      %vendor-badge
        ?(%deposit-request %deposit-check)    %deposit
        ::  §20 the role a %move-in WOULD have needed, and the gate below
        ::  skips it: the only authority a move into an app takes is the
        ::  player's own poke, so this line is computed and never read.
        ::  It stays because ?- is exhaustive, and because the role it
        ::  names is the one the threat review found too generous.
        ::  %move-out and %move-between stay the app agent's, since
        ::  neither can take money away from the player: out returns the
        ::  whole balance to the player it came from, and between leaves
        ::  it in that same player's hands under another app.
        %move-in                              [%app-agent app.a]
        %move-out                             [%app-agent app.a]
        %receipt                              [%app-agent app.a]
        %transfer                             [%app-agent app.a]
        %move-between                         [%app-agent from.a]
        ::  §24 a settlement inside one app is that app's agent's
        %app-settle                           [%app-agent app.a]
        ::  §25 rule 45: a panel is the app agent's to ASK for, and the
        ::  spend is the paying ship's to confirm.  %confirm's role is
        ::  computed and never read, exactly like %move-in's: a payer is
        ::  not an app agent and never will be.
        %confirm-ask                          [%app-agent app.req.a]
        %confirm                              [%app-agent app.a]
      ==
    =/  has=(set role)  (~(gut by allow.s) src.bowl ~)
    ::  §20 (Mike, 14 December 2026) ONE REQUEST GOES ROUND THE ROLE
    ::  GATE: a player's own move into an app.  A player is not on the
    ::  allow-list and never will be -- the allow-list is for the agents
    ::  that run apps -- so a role check here would mean a player could
    ::  only ever play through an app that moved the balance for them,
    ::  which is the thing the threat review found.  The arm itself
    ::  refuses unless src.bowl is the player it names.
    ::  §25 rule 45 adds the second one, for the same reason: the ship
    ::  that pays is the only ship that may confirm a spend, and it is no
    ::  more on the allow-list than a player is.  ++act refuses it below
    ::  unless src.bowl is the payer the open panel names.
    ::  §18 red-team finding 13 (17 December 2026) adds the third, and for
    ::  the third time for the same reason: THE SHIP WHOSE MONEY IT IS.  A
    ::  %withdraw-cancel is the one action a withdrawing ship has to be
    ::  able to send for itself -- the notice it is sent names that poke
    ::  by name -- and a player is not on the allow-list.  The arm
    ::  refuses it unless src.bowl is the ship the withdrawal names or
    ::  src.bowl holds the %withdrawal role, so the gate here is not
    ::  loosened, it is moved to where it can see which.
    ::  red-team 17 adds the fourth: a planet's own %grant to its own
    ::  moon.  ++own-act lets a grant past only when src.bowl IS the
    ::  planet it names; a relayed grant still needs the %grant role.
    ?.  |((own-act src.bowl a) (~(has in has) r))
      (refuse "{(scow %p src.bowl)} lacks role {<r>}")
    ::  §28 the one ship-to-ship transfer is a planet's to its own moon
    =/  sm  (ship-move-why ship-moves.s a)
    ?^  sm  (refuse u.sm)
    ?-    -.a
        %claim-airdrop
      ::  §19 (Mike, 14 December 2026) THE REASON IS THE SHIP'S TO READ.
      ::  Every way of being turned away here is named in plain words by
      ::  ++admit-why, and /x/admit/claim/[ship] answers with the same
      ::  sentence -- so a page can tell a ship why before it tries, and
      ::  what the nack says and what the page says cannot drift apart.
      ::
      ::  THERE IS NO CAP ON CLAIMING, and none has ever been in this
      ::  arm: one claim for each point, refused the second time by `used`
      ::  and by nothing else.  No daily total, no lifetime total, no
      ::  ledger-wide number of any kind stands between a ship and its
      ::  6,162 -- if every point on Azimuth claimed within the hour each
      ::  one would be paid, because ++pool-gen is 6,162 FHLO times 2^32,
      ::  a share for every point that can exist.
      =/  key  (scot %p who.a)
      =/  aw
        %:  admit-why
          %claim
          who.a
          (used-key -.a key)
          (bal balances.s [%l2-reserved who.a])
        ==
      ?^  aw  (refuse u.aw)
      =/  to=account  ?:(l1.a [%player who.a] [%l2-reserved who.a])
      (commit -.a key ~[[`[%airdrop-pool ~] to claim-amt]] s)
    ::
        %promote-l2
      =/  key  (scot %p who.a)
      ?:  (used-key -.a key)
        (refuse "{(scow %p who.a)} already promoted")
      =/  n  (bal balances.s [%l2-reserved who.a])
      ?:  =(0 n)
        ::  §19 in words the ship can read
        %-  refuse
        %+  weld  "Nothing is reserved for {(scow %p who.a)}: a share is "
        "set aside only by a claim made while the point was on layer 2."
      (commit -.a key ~[[`[%l2-reserved who.a] [%player who.a] n]] s)
    ::
        %move-in
      ::  rule 27: the WHOLE balance, never a part of it
      ::  rule 12 as amended (Mike, 12 December 2026): a moon may move its
      ::  WHOLE balance into a game app to play under that app's rules,
      ::  and %move-out gives what is left back to that same moon.  No
      ::  amount field exists on either, so nothing partial can be
      ::  written down, and no arm hands a moon's balance to anyone else.
      ::  RULE 31 IS OPTIONAL (Mike, 13 December 2026): a registration
      ::  adds the public badge and gates nothing, so a whole balance
      ::  moves into an app registered or not.
      ::
      ::  §20 (Mike, 14 December 2026) THE PLAYER'S OWN POKE.  This arm
      ::  reached the role gate above until today, which meant the app's
      ::  LISTED AGENT moved a player's whole balance on its own word.  It
      ::  does not reach that gate any more: ++act lets a %move-in past
      ::  the allow-list without a role and refuses it here unless the
      ::  ship that sent the poke is the ship whose balance it names.
      ::  Urbit authenticates src.bowl, so that one comparison IS the
      ::  authorization -- there is no signature to hold, so A SHIP WITH
      ::  NO WALLET CAN PLAY, and no app can move money that is not
      ::  already inside it.
      =/  mw
        %:  move-in-why
          src.bowl
          app.a
          who.a
          (app-listed allow.s app.a)
        ==
      ?^  mw  (refuse u.mw)
      (move-in-legs -.a app.a who.a cap.a)
    ::
        %move-out
      =/  n  (bal balances.s [%app app.a who.a])
      ?:  =(0 n)  (refuse "{(scow %p who.a)} has nothing in %{(trip app.a)}")
      ::  §26 and the session's cap ends with it
      %:  commit  -.a  ''  ~[[`[%app app.a who.a] [%player who.a] n]]
        s(buy-ins (buy-in-end buy-ins.s app.a who.a))
      ==
    ::
        %move-between
      ?:  =(from.a to.a)  (refuse "from and to are the same app")
      ?.  (~(has in has) [%app-agent to.a])
        (refuse "{(scow %p src.bowl)} is not the agent of %{(trip to.a)} too")
      =/  n  (bal balances.s [%app from.a who.a])
      ?:  =(0 n)  (refuse "{(scow %p who.a)} has nothing in %{(trip from.a)}")
      ::  §26 what was still allowed goes with it, and no more
      %:  commit  -.a  ''  ~[[`[%app from.a who.a] [%app to.a who.a] n]]
        s(buy-ins (buy-in-carry buy-ins.s from.a to.a who.a))
      ==
    ::
        %app-settle
      ::  §24 AN APP SETTLES INSIDE ITSELF (Mike, 14 December 2026).
      ::  Rule 12 as amended lets a holder move its whole balance into an
      ::  app "to play under that app's rules, the app giving back what is
      ::  left".  This is the arm those rules settle through.  It is
      ::  generic on purpose: the kernel knows nothing of tables, hands,
      ::  seats or rounds, and Fhloston's own game logic stays in
      ::  Fhloston's repo (rule 30).  What the kernel does know is that a
      ::  settlement CANNOT REACH OUT OF THE APP -- every line stays
      ::  between two of that app's accounts and every fee goes to the
      ::  reserve, so ++legs-why, I1 and I2 all hold without knowing what
      ::  was settled.
      =/  sw  (settle-why lines.a fee.a)
      ?^  sw  (refuse u.sw)
      ::  the app's own id, taken once for ever: the same hand, round or
      ::  trade can never be settled twice, which is the same guard a
      ::  receipt's id gets and for the same reason.
      =/  key=@t  (rap 3 ~[app.a '/' id.a])
      ?:  (used-key %app-settle key)
        (refuse "settlement {(trip id.a)} of %{(trip app.a)} already applied")
      =/  legs=(list leg)
        %+  weld
          %+  turn  lines.a
          |=  [from=ship to=ship amt=@ud]
          ^-  leg
          [`[%app app.a from] [%app app.a to] amt]
        ::  THE APP'S CHARGE STAYS INSIDE THE APP, in the account of the
        ::  agent that runs it.  The slot design of 7 December sent a
        ::  cover charge to the RESERVE instead, and the invariants
        ::  refused it on 14 December, which is the whole reason they are
        ::  checked on every entry: I3 pins the reserve to the genesis
        ::  reserve less 6,162 for each lot sold (rule 17), so ANY credit
        ::  to it is a failed invariant and a halted ledger.  A charge
        ::  therefore moves to the house as a holder like any other, and
        ::  the house takes it out with %move-out.  Sending it to the
        ::  reserve would mean changing I3 to carry a fees term, which
        ::  would weaken the one invariant that pins the founder's
        ::  reserve; that is Mike's call to make and not this arm's.
        ::  Either way it NEVER goes to the LLC, whose revenue is
        ::  stablecoins and never FHLO (rules 19, 20, 28).
        %+  turn  fee.a
        |=  [who=ship amt=@ud]
        ^-  leg
        [`[%app app.a who] [%app app.a src.bowl] amt]
      ::  §26 RED-TEAM FINDING 7: no holder loses more, net, than the
      ::  cap it named when it moved in.  Judged over the whole
      ::  settlement, after the id is known to be new, so a refused
      ::  settlement takes no id and can be sent again within the cap.
      ::  The balance is judged FIRST (Mike, 17 December 2026, "B"): a
      ::  holder short of funds is refused as short, never as capped.
      ?~  (apply-legs balances.s legs)  (refuse "balance short")
      =/  bs  (buy-in-settle buy-ins.s app.a src.bowl lines.a fee.a)
      ?:  ?=(%| -.bs)  (refuse p.bs)
      (commit -.a key legs s(buy-ins p.bs))
    ::
        ?(%receipt %transfer)
      ::  rules 11-12: one signed receipt, naming the app, idempotent on
      ::  its id -- which is why each subscription charge is a separate
      ::  purchase: the same id is refused, a new one is a new receipt.  Each line is a debit of one holder's balance IN THE APP
      ::  and a credit to another's, so the receipt conserves by
      ::  construction and ++commit checks I1-I3 on the result.
      =/  lines=(list [from=ship to=ship amt=@ud])
        ?-(-.a %receipt lines.a, %transfer ~[[from.a to.a amt.a]])
      =/  sig=(unit receipt-sig)  ?-(-.a %receipt sig.a, %transfer sig.a)
      =/  what=sale  ?-(-.a %receipt what.a, %transfer what.a)
      =/  key=@t  (rap 3 ~[app.a '/' id.a])
      ?:  (used-key %receipt key)
        (refuse "receipt {(trip id.a)} of %{(trip app.a)} already applied")
      ::  §25 rule 45: app/id is taken ONCE ACROSS BOTH ROADS into a
      ::  purchase.  Without this line the same charge could be paid once
      ::  by a confirmed panel and once by a plain receipt -- the double
      ::  charge Mike named, arriving by the other door.
      ?:  (used-key %confirm key)
        (refuse "purchase {(trip id.a)} of %{(trip app.a)} was already paid by a confirm")
      ?:  =(~ lines)  (refuse "a receipt with no lines")
      =/  bad=(unit tape)
        |-  ^-  (unit tape)
        ?~  lines  ~
        ?:  =(0 amt.i.lines)  `"zero amount"
        ?:  =(from.i.lines to.i.lines)  `"from and to are the same ship"
        ::  the buyer may be a moon; the vendor may not (rule 12, amended)
        =/  w  (payer-why from.i.lines)
        ?^  w  w
        =/  v  (payee-why to.i.lines)
        ?^  v  v
        $(lines t.lines)
      ?^  bad  (refuse u.bad)
      ::  §15, Mike, 13 December 2026: escrow will not aid or allow a
      ::  ship-to-ship transfer within Urbit UNLESS it is a purchase from
      ::  a vendor of a good, a service, a subscription or an
      ::  experience -- and every such purchase gets a signed receipt.
      ::  So the vendor's signature is required here whoever is paying,
      ::  the receipt is one line, and what was sold is one of four
      ::  things and is named in what the vendor signed.
      =/  pw  (purchase-why app.a id.a lines sig what active.s)
      ?^  pw  (refuse u.pw)
      =/  legs=(list leg)
        %+  turn  lines
        |=  [from=ship to=ship amt=@ud]
        [`[%app app.a from] [%app app.a to] amt]
      (commit %receipt key legs s(sales (~(put by sales.s) key what)))
    ::
        %confirm-ask
      ::  §25 (rule 45, Mike 16 December 2026) THE APP ASKS; IT DOES NOT
      ::  SPEND.  This arm opens a panel and moves nothing whatever: no
      ::  leg, no journal entry, no receipt, because nothing happened to
      ::  anybody's balance.  What it writes is a request the PAYING SHIP
      ::  can read out of escrow itself (/x/confirm/[ship]), in escrow's
      ::  own words, so a ship is never asked to trust a button an app
      ::  drew for it.
      =/  rq  req.a
      =/  k  (confirm-key app.rq nonce.rq)
      =/  pay-key=@t  (rap 3 ~[app.rq '/' id.rq])
      ::  red-team 16: used codes are kept only until they expire
      =/  live  (live-nonces nonces.s (secs now.bowl))
      =/  aw
        %:  ask-why
          rq
          (~(has by live) k)
          |((used-key %confirm pay-key) (used-key %receipt pay-key))
          (app-listed allow.s app.rq)
          (secs now.bowl)
        ==
      ?^  aw  (refuse u.aw)
      ::  rule 15: a confirm is a PURCHASE, so the vendor's signature is
      ::  required of it like any other, and it is checked here as well
      ::  as at the confirm -- a ship should not be shown a panel for a
      ::  purchase that could never be paid.
      =/  pw
        %:  purchase-why
          app.rq  id.rq  ~[[who.rq to.rq amt.rq]]  sig.rq  what.rq  active.s
        ==
      ?^  pw  (refuse u.pw)
      %_  s
        ::  red-team 16: each new panel sweeps out the expired ones
        confirms
          (~(put by (live-confirms confirms.s (secs now.bowl))) k [rq now.bowl src.bowl])
        ::  the nonce is spent by being ASKED, not by being paid, and it
        ::  is kept until its request expires (red-team 16, Mike 18
        ::  December 2026); after that the expiry itself refuses it
        nonces    (~(put by live) k expires.rq)
      ==
    ::
        %confirm
      ::  §25 (rule 45) THE PAYING SHIP'S OWN POKE, AND NOTHING ELSE.
      ::  This arm went round the allow-list above; the authorization is
      ::  the comparison in ++confirm-why -- src.bowl IS the ship the
      ::  panel says is paying.  The app wrote the nonce and still cannot
      ::  spend with it; no signature is asked of the payer, so a ship
      ::  with no wallet can confirm (rule 36).
      ::
      ::  ALL OR NOTHING: the spend is ONE entry through ++commit, which
      ::  applies every leg or none (++apply-legs answers ~ on a short
      ::  debit and the poke is refused), checks I1-I3 on the result, and
      ::  files the SIGNED RECEIPT in the vault under the same sequence
      ::  number as the journal entry.  There is no state in which the
      ::  money has moved and the receipt has not, or the other way.
      =/  k  (confirm-key app.a nonce.a)
      =/  have  (~(get by confirms.s) k)
      =/  pay-key=@t
        ?~  have  ''
        (rap 3 ~[app.req.u.have '/' id.req.u.have])
      =/  paid=?
        ?:  =('' pay-key)  |
        |((used-key %confirm pay-key) (used-key %receipt pay-key))
      =/  cw  (confirm-why src.bowl have paid (secs now.bowl))
      ?^  cw  (refuse u.cw)
      =/  rq  req:(need have)
      ::  rule 15 at the moment it matters: the signature is checked
      ::  against the ledger as it stands NOW, not as it stood when the
      ::  panel was opened, so a vendor that has relinked since cannot be
      ::  paid on a signature only its old wallet would recover.
      =/  pw
        %:  purchase-why
          app.rq  id.rq  ~[[who.rq to.rq amt.rq]]  sig.rq  what.rq  active.s
        ==
      ?^  pw  (refuse u.pw)
      =/  legs=(list leg)
        ~[[`[%app app.rq who.rq] [%app app.rq to.rq] amt.rq]]
      =/  next=state-17
        %_  s
          confirms  (~(del by (live-confirms confirms.s (secs now.bowl))) k)
          nonces    (live-nonces nonces.s (secs now.bowl))
          sales     (~(put by sales.s) pay-key what.rq)
        ==
      (commit %confirm pay-key legs next)
    ::
        %grant
      ::  rule 13: a planet, to its OWN moon, out of the planet's escrow
      ::  balance.  Rule 14: no action takes it back.
      ?.  ?=(%duke (clan:title planet.a))
        (refuse "{(scow %p planet.a)} is not a planet")
      ?.  (is-moon moon.a)  (refuse "{(scow %p moon.a)} is not a moon")
      ::  §28 an L1 planet: one whose share is set aside is still on L2
      ?.  =(0 (bal balances.s [%l2-reserved planet.a]))
        (refuse "{(scow %p planet.a)} is on layer 2: only an L1 planet may grant")
      ?.  =(planet.a (sein:title our.bowl now.bowl moon.a))
        (refuse "{(scow %p moon.a)} is not a moon of {(scow %p planet.a)}")
      ?:  =(0 amt.a)  (refuse "zero amount")
      ::  each planet its own id space (++grant-key, 19 December 2026)
      ?:  (grant-used used.s planet.a id.a)
        (refuse "grant {(trip id.a)} already done")
      %:  commit
        -.a
        (grant-key planet.a id.a)
        ~[[`[%player planet.a] [%player moon.a] amt.a]]
        s
      ==
    ::
        %register-vendor
      ::  rule 31.  Everything public is checked here; the EIN is kept
      ::  and never shown.  A registration is JOURNALLED under the app
      ::  and its proof hash, and pushed on top of that app's record, so
      ::  an edited proof file shows as a new hash with the old one still
      ::  on file -- nothing about a badge is ever deleted.
      =/  have  (badges-of app.reg.a)
      =/  why  (registration-why reg.a have)
      ?^  why  (refuse u.why)
      =/  key=@t
        (crip "{(trip app.reg.a)}/{(scow %ux proof-hash.reg.a)}")
      %:  commit
        -.a
        key
        ~
        %=  s
          badges  (~(add ja badges.s) app.reg.a [reg.a now.bowl src.bowl])
        ==
      ==
    ::
        %link
      ::  a wallet belongs to ONE ship; a ship may link any number of
      ::  them.  The first one a ship links becomes active, because a
      ::  ship with one wallet should not have to choose it; after that
      ::  only %activate moves the target, so no new link can silently
      ::  redirect a withdrawal.
      =/  key  (scot %ux wallet.a)
      ::  §16 permit points 3 and 11: not the zero address, not a
      ::  contract address, and only with the WALLET'S OWN signature
      ::  over a message naming this ship, its purpose and an expiry
      =/  lw
        %:  link-why
          wallet.a
          who.a
          sig.a
          link-sig.s
          no-link.s
          now.bowl
        ==
      ?^  lw  (refuse u.lw)
      ?:  |((~(has by links.s) wallet.a) (used-key -.a key))
        (refuse "wallet {(trip key)} already linked")
      ::  §18 red-team finding 1: a FIRST link becomes the active wallet
      ::  by itself, so under an open withdrawal it is an %activate by
      ::  another name and is refused with it.  A second link changes no
      ::  target and is allowed whatever is open.
      =/  oh
        ?:  (~(has by active.s) who.a)  ~
        (wallet-hold-why "a first link" who.a (has-open who.a))
      ?^  oh  (refuse u.oh)
      =/  n  (bal balances.s [%unmatched wallet.a])
      =/  legs=(list leg)
        ?:  =(0 n)  ~
        ~[[`[%unmatched wallet.a] [%player who.a] n]]
      %:  commit
        -.a
        key
        legs
        %_  s
          links   (~(put by links.s) wallet.a who.a)
          active  ?:((~(has by active.s) who.a) active.s (~(put by active.s) who.a wallet.a))
        ==
      ==
    ::
        %activate
      ::  choose which linked wallet a permit pays.  A permit already
      ::  signed is untouched: it names the wallet it was signed for, and
      ::  that is what the vault will pay and what the receipt says.
      =/  l  (~(get by links.s) wallet.a)
      ?~  l  (refuse "wallet {(scow %ux wallet.a)} is linked to nobody")
      ?.  =(u.l who.a)
        (refuse "wallet {(scow %ux wallet.a)} is {(scow %p u.l)}'s, not {(scow %p who.a)}'s")
      ?:  =(`wallet.a (~(get by active.s) who.a))
        (refuse "that wallet is already {(scow %p who.a)}'s active one")
      ::  §18 red-team finding 1 (17 December 2026): NOT WHILE A
      ::  WITHDRAWAL IS OPEN.  This is the arm the finding turned: a
      ::  %withdrawal role holder could %link a wallet of its own and
      ::  activate it inside the 24-hour hold, and the permit %withdraw-
      ::  issue signed afterwards paid that one.  The destination is
      ::  pinned now, so the redirect no longer works -- and the target
      ::  does not move under an open request either.
      =/  oh  (wallet-hold-why "activating a wallet" who.a (has-open who.a))
      ?^  oh  (refuse u.oh)
      (commit -.a '' ~ s(active (~(put by active.s) who.a wallet.a)))
    ::
        %top-up
      ?.  top-up.s  (refuse "top-off is off until counsel signs off")
      ::  red-team finding 18: the role holder's word is no longer a
      ::  credit, except in a sandbox with no top-up contract
      =/  ww  (word-top-up-why sandbox.s top-up-contract.s)
      ?^  ww  (refuse u.ww)
      =/  key  (scot %ux tx.a)
      ?:  =(0 amt.a)  (refuse "zero amount")
      ?:  (used-key -.a key)
        (refuse "tx {(trip key)} already credited")
      =/  lk  (~(get by links.s) wallet.a)
      =/  to=account  ?~(lk [%unmatched wallet.a] [%player u.lk])
      %:  commit
        -.a
        key
        ~[[~ to amt.a]]
        s(total-in (add total-in.s amt.a))
      ==
    ::
        %lot-pending
      =/  key  (scot %ud auction.a)
      ?:  (used-key -.a key)
        (refuse "auction {(trip key)} already recorded")
      ::  rule 18: a lot is recorded for an L1 planet, star or galaxy
      =/  wb  (bidder-why who.a)
      ?^  wb  (refuse u.wb)
      ::  room for every lot already pending, plus this one; one unpaid
      ::  lot per ship (lib/fhlo-escrow, tested by ted/escrow-lib-test)
      =/  why  (lot-pending-why (bal balances.s [%reserve ~]) pending-lots.s who.a lot-amt)
      ?^  why  (refuse u.why)
      %:  commit
        -.a
        key
        ~
        s(pending-lots (~(put by pending-lots.s) auction.a who.a))
      ==
    ::
        %lot-paid
      =/  key  (scot %ud auction.a)
      =/  w  (~(get by pending-lots.s) auction.a)
      ?:  |((used-key -.a key) ?=(~ w))
        (refuse "no pending lot for auction {(trip key)}")
      ::  red-team finding 10 (18 December 2026): THE RELAY IS NOT THE
      ::  PROOF.  %lot-paid came from one agent, fhlo-collect, and its word
      ::  alone moved a whole lot out of the Reserve.  With the auction's
      ::  payment contract set, this arm only ASKS: both nodes read
      ::  collected(auction) on that contract, and ++collected credits
      ::  when both say true.  A sandbox with no contract set pays as it
      ::  always did; a live ledger with none set refuses.
      =/  how
        %:  lot-paid-why
          sandbox.s
          auction-contract.s
          (bind (~(get by collecting.s) auction.a) |=([@ud w=@da] w))
          rpc.s
          rpc2.s
          check-retry
          now.bowl
        ==
      ?:  ?=(%| -.how)  (refuse p.how)
      ?:  ?=(%now p.how)  (lot-credit auction.a price.a)
      %=  s
        collecting  (~(put by collecting.s) auction.a [price.a now.bowl])
        answers     (~(put by answers.s) [%lot key] [~ ~])
      ==
    ::
        %lot-default
      =/  key  (scot %ud auction.a)
      ?:  |((used-key -.a key) !(~(has by pending-lots.s) auction.a))
        (refuse "no pending lot for auction {(trip key)}")
      %:  commit
        -.a
        key
        ~
        s(pending-lots (~(del by pending-lots.s) auction.a))
      ==
    ::
        %withdraw-request
      ?:  =(0 amt.a)  (refuse "zero amount")
      ::  §16 permit point 8: the pause, then the caps.  The pause is a
      ::  switch, so once a switch key is set only that key flips it.
      ?:  paused.s
        (refuse "withdrawals are paused")
      ?:  (used-key -.a id.a)
        (refuse "withdrawal {(trip id.a)} already requested")
      ?:  (lth (bal balances.s [%player who.a]) amt.a)
        (refuse "balance short")
      ::  §18 (Mike, 14 December 2026) TWO KEYS.  A withdrawal used to need
      ::  the ship's request and nothing else, so whoever held the ship
      ::  held the money.  Now the wallet the ship linked must sign the
      ::  amount, the destination and an expiry as well, and neither key
      ::  alone moves anything.
      ::
      ::  THE SIGNATURE IS SINGLE USE WITHOUT A SECOND RECORD: the id is
      ::  inside the signed text, and the id is already refused the second
      ::  time (used-key, above).  So one signature can only ever start the
      ::  one withdrawal it names, and that withdrawal can only start once.
      ::
      ::  §18 THE DESTINATION IS PINNED HERE (red-team finding 1, 17
      ::  December 2026).  The wallet is resolved ONCE, now, and written
      ::  into the withdrawal; %withdraw-issue signs a permit to that
      ::  address and reads the active map no more.  A ship with no
      ::  active wallet is refused HERE rather than at signing time: a
      ::  withdrawal whose destination is unknown is one whose balance
      ::  would sit in %withdrawal-pending until somebody chose where it
      ::  went, and choosing afterwards is the finding.
      ::  resolved SOFTLY: a ship with no active wallet pins 0x0, which
      ::  ++withdraw-why refuses by name while the signature requirement
      ::  is on and ++issue refuses outright when a permit is actually
      ::  signed -- so a ledger that asks for neither behaves exactly as
      ::  it did, and the destination is still pinned either way.
      =/  dest  `@ux`(~(gut by active.s) who.a 0x0)
      =/  ww
        %:  withdraw-why
          id.a
          who.a
          amt.a
          dest
          deadline.a
          sig.a
          withdraw-sig.s
          now.bowl
        ==
      ?^  ww  (refuse u.ww)
      =/  day
        %-  window-sum
        (window-trim (~(gut by asked.s) who.a ~) now.bowl ~d1)
      =/  cw
        %:  caps-why
          amt.a
          day
          cap-permit.s
          cap-day.s
        ==
      ?^  cw  (refuse u.cw)
      ::  §17 (Mike, 14 December 2026) A STALE RECONCILE SIGNS NOTHING.
      ::  I2 tests custody against what the two custody wallets hold, and
      ::  those two figures are only as fresh as the last reconcile -- so
      ::  a ledger that has not agreed with the chain lately stops here,
      ::  rather than paying out against a figure nobody has checked.  A
      ::  test ledger reconciles against nothing and is not asked to.
      =/  rw
        %:  stale-why
          sandbox.s
          reconcile-max.s
          (reconcile-last reconciled.s)
          now.bowl
        ==
      ?^  rw  (refuse u.rw)
      ::  §33 a ledger with no hold would sign this one now
      =/  sw  ?.(=(`@dr`0 hold.s) ~ w2-why)
      ?^  sw  (refuse u.sw)
      ::  the permit pays the wallet the player linked, and only that one
      ::  §18 THE HOLD IS KEPT BY NOT SIGNING.  A held withdrawal gets no
      ::  permit here: there is nothing to submit to the vault until
      ::  %withdraw-issue signs one, and that arm refuses until the hold
      ::  has run out.  A ledger with no hold signs as it always did.
      =/  pm=(unit permit)
        ?.  =(`@dr`0 hold.s)  ~
        ?~  signer-key.s  ~
        (issue id.a dest amt.a)
      %:  commit
        -.a
        id.a
        ~[[`[%player who.a] [%withdrawal-pending who.a] amt.a]]
        %=  s
          withdrawals  (~(put by withdrawals.s) id.a [who.a amt.a now.bowl dest])
          permits      ?~(pm permits.s (~(put by permits.s) id.a u.pm))
          ::  §16 what this ship has asked for inside the day, pruned to
          ::  the window as it is written, so the daily cap is rolling
          asked
            %+  ~(put by asked.s)  who.a
            :-  [now.bowl amt.a]
            (window-trim (~(gut by asked.s) who.a ~) now.bowl ~d1)
          ::  §12: which ship the permit was signed for, kept with it for
          ::  ever, so the vault can still answer for a withdrawal that
          ::  has gone final and left no pending record behind
          permit-who   ?~(pm permit-who.s (~(put by permit-who.s) id.a who.a))
        ==
      ==
    ::
        %withdraw-expire
      ::  Mike, 13 December 2026.  This arm returns NO tokens.  It checks
      ::  that the window has run out and that a node exists, then asks
      ::  Ethereum whether the vault ever paid this id; ++on-arvo acts on
      ::  the answer, and no readable answer acts at all.
      =/  why
        %:  expire-why
          (~(get by withdrawals.s) id.a)
          (~(get by permits.s) id.a)
          (~(get by checking.s) id.a)
          rpc.s
          rpc2.s
          permit-window.s
          check-retry
          now.bowl
        ==
      ?^  why  (refuse u.why)
      ::  §16 both nodes are asked, and the pair of answers waits here
      ::  until both are in: ++agreed is what decides anything
      %=  s
        checking  (~(put by checking.s) id.a now.bowl)
        answers   (~(put by answers.s) [%expire id.a] [~ ~])
      ==
    ::
        %withdraw-issue
      ::  the same arm the timer signs through, so a person can sign no
      ::  sooner and nothing else than the ledger does by itself
      (issue-held id.a)
    ::
        %withdraw-halt
      ::  §27 (Mike, 24 December 2026).  Named ones: all or none, so a
      ::  person is never left thinking one was stopped that was not.
      ::  With ~: every one still waiting for its permit.
      =/  ids=(list @t)
        ?^  ids.a  ~(tap in u.ids.a)
        (turn (waiting withdrawals.s permits.s halts.s hold.s) |=([@da id=@t] id))
      ?:  =(~ ids)  (refuse "there is no withdrawal waiting to halt")
      =/  bad=(list tape)
        %+  murn  ids
        |=  id=@t
        %:  halt-why
          id
          (~(has by withdrawals.s) id)
          (~(has by permits.s) id)
          (~(has by halts.s) id)
        ==
      ?^  bad  (refuse i.bad)
      =/  nu=state-17  s
      |-  ^-  state-17
      ?~  ids  nu
      ::  the key carries the sequence number: one withdrawal may be
      ::  halted, released and halted again, and each is on the record
      =/  key  (rap 3 ~[i.ids '/' (scot %ud next-seq.nu)])
      =.  halts.nu  (~(put by halts.nu) i.ids [now.bowl src.bowl why.a])
      $(ids t.ids, nu (~(commit ledger bowl nu) -.a key ~ nu))
    ::
        %withdraw-release
      =/  ids=(list @t)
        ?^(ids.a ~(tap in u.ids.a) ~(tap in ~(key by halts.s)))
      ?:  =(~ ids)  (refuse "no withdrawal is halted")
      =/  odd=(list @t)  (skip ids |=(id=@t (~(has by halts.s) id)))
      ?^  odd  (refuse "withdrawal {(trip i.odd)} is not halted")
      =/  nu=state-17  s
      |-  ^-  state-17
      ?~  ids  nu
      =/  key  (rap 3 ~[i.ids '/' (scot %ud next-seq.nu)])
      =.  halts.nu  (~(del by halts.nu) i.ids)
      $(ids t.ids, nu (~(commit ledger bowl nu) -.a key ~ nu))
    ::
        %withdraw-cancel
      ::  §18 THE SHIP CHANGES ITS MIND.  Inside the hold the balance goes
      ::  straight back where it came from, and the journal and the vault
      ::  both keep the record (%withdraw-cancel is in ++always-receipt,
      ::  so even a cancel that returns nothing leaves a receipt).
      ::
      ::  Once the hold has run out this is REFUSED, and that refusal is
      ::  honest rather than cautious: by then a permit has been signed
      ::  and handed over, and no poke to this agent can unsign it.  A
      ::  ledger that pretended otherwise would return the balance here
      ::  while the vault paid it out there, and custody would be short.
      =/  w  (~(get by withdrawals.s) id.a)
      ?~  w  (refuse "no pending withdrawal {(trip id.a)}")
      ::  WHO MAY CANCEL (red-team finding 13, 17 December 2026): THE
      ::  WITHDRAWING SHIP ITSELF, or whoever holds the %withdrawal role.
      ::
      ::  It used to be the role alone, on the reasoning that a ship with
      ::  nothing of ours installed could poke no agent of ours anyway.
      ::  That reasoning was wrong in the one case that matters: the hold
      ::  exists so that a ship whose wallet key has been taken can stop a
      ::  withdrawal it did not ask for, and the notice escrow sends that
      ::  ship tells it to poke %withdraw-cancel -- at an agent whose
      ::  allow-list would have refused it.  The protection told the
      ::  victim to do something the kernel would not accept.
      ::
      ::  A cancel can only ever RETURN a balance to the player it came
      ::  from and can take nothing away, so widening it costs nothing:
      ::  the worst either party can do is undo its own request.
      =/  may
        ?|  =(src.bowl who.u.w)
            (~(has in `(set role)`(~(gut by allow.s) src.bowl ~)) `role`%withdrawal)
        ==
      ?.  may
        %-  refuse
        %+  weld  "{(scow %p src.bowl)} may not call off {(scow %p who.u.w)}'s "
        "withdrawal: only that ship or the %withdrawal role may"
      ::  §27 a halted one has no permit and can get none, so the balance
      ::  may go back whether or not the hold has run out
      =/  cw
        ?:  (~(has by halts.s) id.a)  ~
        (cancel-why when.u.w hold.s now.bowl)
      ?^  cw  (refuse u.cw)
      %:  commit
        -.a
        id.a
        ~[[`[%withdrawal-pending who.u.w] [%player who.u.w] amt.u.w]]
        %=  s
          withdrawals  (~(del by withdrawals.s) id.a)
          ::  a hold-free ledger signed a permit at request time; a
          ::  cancelled withdrawal must not leave one lying about, and the
          ::  id stays in `used` for ever either way, so the request can
          ::  never be started again under the same name
          permits      (~(del by permits.s) id.a)
          halts        (~(del by halts.s) id.a)
        ==
      ==
    ::
        %withdraw-confirm
      ::  §18 a withdrawal cannot go final inside the hold either.  With no
      ::  hold set this is no gate at all, which is what every ledger
      ::  before today was.
      =/  wh  (~(get by withdrawals.s) id.a)
      =/  hw
        ?~  wh  ~
        (hold-why "going final" when.u.wh hold.s now.bowl)
      ?^  hw  (refuse u.hw)
      ?:  (~(has by halts.s) id.a)  (refuse "withdrawal {(trip id.a)} is halted")
      ::  §16 permit point 4: with %set-confirm-chain on, an agent's
      ::  word is not enough -- a withdrawal goes final only on the
      ::  chain's own answer, which is %withdraw-expire's %book path,
      ::  and that needs two nodes to agree.
      ?:  confirm-chain.s
        %-  refuse
        %+  weld  "a withdrawal goes final only on the chain's answer "
        "while %set-confirm-chain is on: use %withdraw-expire"
      =/  w  (~(get by withdrawals.s) id.a)
      ?:  |((used-key -.a id.a) ?=(~ w))
        (refuse "no matching request for {(trip id.a)}")
      ?>  ?=(^ w)
      %:  commit
        -.a
        id.a
        ~[[`[%withdrawal-pending who.u.w] [%withdrawn ~] amt.u.w]]
        ::  the permit has been spent on chain; the id stays in `used` for
        ::  ever, here and in the vault's own used[id].  THE PERMIT IS
        ::  KEPT: deleting it destroyed the proof at the moment it became
        ::  final, which was gap 2 of withdrawal-metamask-shape.md.  Only
        ::  the pending record goes.
        %=  s
          withdrawals  (~(del by withdrawals.s) id.a)
          ::  §14 the withdrawal history: `withdrew` never falls and is
          ::  the gate on re-depositing at all; `out` is what is still
          ::  out, and that is how much of a re-deposit credits at once
          withdrew  (~(put by withdrew.s) who.u.w (add (~(gut by withdrew.s) who.u.w 0) amt.u.w))
          out  (~(put by out.s) who.u.w (add (~(gut by out.s) who.u.w 0) amt.u.w))
        ==
      ==
    ::
        %deposit-request
      ::  §14.  This arm moves NO balance and credits nothing: it signs a
      ::  permit, or refuses.  With the switch off it always refuses, so
      ::  no permit exists, and the contract refuses a deposit that has
      ::  none -- the tokens never leave the depositor's wallet.
      ?:  (used-key -.a id.a)
        (refuse "deposit {(trip id.a)} already asked for")
      ?:  (~(has by deposits.s) id.a)
        (refuse "deposit {(trip id.a)} is already pending")
      =/  pm  (issue-deposit id.a who.a amt.a wallet.a)
      %:  commit
        -.a
        id.a
        ~
        %=  s
          deposits         (~(put by deposits.s) id.a [who.a amt.a wallet.a now.bowl])
          deposit-permits  ?~(pm deposit-permits.s (~(put by deposit-permits.s) id.a u.pm))
        ==
      ==
    ::
        %deposit-check
      ::  §14.  Like the withdrawal expiry, this asks Ethereum and does
      ::  nothing itself: ++on-arvo credits on the answer, and only on an
      ::  answer of at least min-confirms blocks.
      =/  why
        %:  check-why
          (~(has by deposits.s) id.a)
          (~(get by depositing.s) id.a)
          rpc.s
          rpc2.s
          check-retry
          now.bowl
        ==
      ?^  why  (refuse u.why)
      ::  §30 the credit waits for a reading of W1, so one must be possible
      =/  rw  read-w1-why
      ?^  rw  (refuse u.rw)
      %=  s
        depositing  (~(put by depositing.s) id.a now.bowl)
        answers     (~(put by answers.s) [%deposit id.a] [~ ~])
      ==
    ::
        %top-up-request
      ::  red-team finding 18.  Like %deposit-request: this moves NO
      ::  balance.  It signs a TopUp permit, or refuses; with the switch
      ::  off it always refuses.  The id is spent here, for ever.
      ?:  (used-key -.a id.a)
        (refuse "top-up {(trip id.a)} already asked for")
      ?:  (~(has by top-ups.s) id.a)
        (refuse "top-up {(trip id.a)} is already pending")
      =/  pm  (issue-top-up id.a who.a amt.a wallet.a)
      %:  commit
        -.a
        id.a
        ~
        %=  s
          top-ups         (~(put by top-ups.s) id.a [who.a amt.a wallet.a now.bowl])
          top-up-permits  ?~(pm top-up-permits.s (~(put by top-up-permits.s) id.a u.pm))
        ==
      ==
    ::
        %top-up-check
      ::  finding 18: ask both nodes; ++topped credits on the answer
      =/  why
        %:  check-why
          (~(has by top-ups.s) id.a)
          (~(get by topping.s) id.a)
          rpc.s
          rpc2.s
          check-retry
          now.bowl
        ==
      ?^  why  (refuse u.why)
      ?:  =(0x0 top-up-contract.s)
        (refuse "no top-up contract is set (%set-top-up-contract)")
      ::  §30 the credit waits for a reading of W1, so one must be possible
      =/  rw  read-w1-why
      ?^  rw  (refuse u.rw)
      %=  s
        topping  (~(put by topping.s) id.a now.bowl)
        answers  (~(put by answers.s) [%top-up id.a] [~ ~])
      ==
    ==
  ::  the chain's answer to one expiry check (Mike, 13 December 2026).
  ::  ~ means we could not read it, and that returns NOTHING: a failed
  ::  read must never pass for an unspent permit.
  ::
  ::  §16 permit point 5: RECONCILE the ledger against the chain.  Both
  ::  nodes have spoken and agreed about what the FHLO token says one
  ::  custody wallet holds; this is what that answer does.
  ::
  ::    The chain is the fact.  If the figure the ledger carries for that
  ::    wallet is the same, the agreement is journalled with a receipt, so
  ::    a reader can see WHEN the books were last checked against the
  ::    chain and not merely that they were.  If it differs, the chain's
  ::    figure replaces the ledger's -- a wallet holds what it holds --
  ::    the correction is journalled, a notice is filed and Mike is told
  ::    in the log.  And if the corrected figure means custody is no
  ::    longer covered (I2), the ledger FREEZES: a ledger that cannot
  ::    cover what it owes must stop before it pays anyone else.
  ::
  ++  reconciled
    |=  [slot=@t ans=(unit @ud)]
    ^-  state-17
    =/  which=@tas  ?:(=('w1' slot) %w1 %w2)
    =.  reconciling.s  (~(del by reconciling.s) which)
    =?  answers.s  =(%w1 which)  round-over
    ?~  ans
      %-  %-  slog
          :_  ~
          :-  %leaf
          "%fhlo-escrow: {(trip slot)}: the chain could not be read; nothing reconciled"
      ?.(=(%w1 which) s (w1-read-over |))
    ::  §33 the reserve is lower and W1's figure is older: W1 first
    ?:  &(=(%w2 which) (w2-waits u.ans))  (w2-wait u.ans)
    =?  answers.s  =(%w2 which)  w2-over
    ::  §29 W1 is where the vault pays from.  While a permit escrow signed
    ::  is still on the books the figure alone says nothing: the vault is
    ::  asked, id by id, which of them it has paid, and ++spent decides.
    =/  open=(list @t)
      ?.  =(%w1 which)  ~
      (signed-open withdrawals.s permits.s)
    ?~  open
      =.  s  (settle which u.ans 0)
      ?.(=(%w1 which) s (w1-read-over &))
    %=    s
        answers
      %-  ~(gas by (~(put by answers.s) [%short %w1] [``u.ans ~]))
      (turn open |=(id=@t [[%spent id] ~ ~]))
    ==
  ::  §33 (28 December 2026) A LOT SALE IS NOT A THEFT.  A sale moves a lot
  ::  from the reserve into W1 in one transaction, but the two are read one
  ::  at a time.  The reserve's new figure beside W1's old one is a lot
  ::  short, and that froze the ledger with nothing missing.
  ::
  ::  So a reserve figure that would leave what is owed uncovered is not
  ::  taken in yet.  It is kept under [%short %w2], W1 is asked AFTER it,
  ::  and once W1 has settled the reserve's figure is taken in as it
  ::  stands, whatever that does: a lot has arrived in W1 by then, and a
  ::  theft has not, so a theft freezes the ledger.  Until then nothing is
  ::  signed.  A shortfall still there at a reading of the reserve
  ::  w2-patience after the first, with no good reading of W1 between, is
  ::  taken in at once.
  ::
  ::  `one` of the kept pair is set once W1 has been asked since; `two` is
  ::  the figure.  When the first one came is kept under [%since %w2].
  ::
  ++  w2-held
    ^-  (unit [read=? fig=@ud since=@da])
    =/  h  (~(get by answers.s) [%short %w2])
    =/  t  (~(get by answers.s) [%since %w2])
    ?~  h  ~
    ?~  two.u.h  ~
    ?~  u.two.u.h  ~
    :^  ~  ?=(^ one.u.h)  u.u.two.u.h
    ?~  t  now.bowl
    ?~  one.u.t  now.bowl
    ?~  u.one.u.t  now.bowl
    `@da`u.u.one.u.t
  ::
  ++  w2-over
    ^+  answers.s
    (~(del by (~(del by answers.s) [%short %w2])) [%since %w2])
  ::
  ++  w2-covers
    |=  fig=@ud
    ^-  ?
    (lte (custody balances.s) (add w1.wallets.s fig))
  ::
  ++  w2-waits
    |=  fig=@ud
    ^-  ?
    ?:  ?=(^ halted.s)     |
    ?:  (w2-covers fig)    |
    ::  W1 cannot be asked at all, so there is nothing to wait for
    ?:  ?=(^ read-w1-why)  |
    =/  h  w2-held
    ?~  h  &
    (lth now.bowl (add since.u.h w2-patience))
  ::
  ++  w2-wait
    |=  fig=@ud
    ^-  state-17
    =/  h   w2-held
    =/  at  ?~(h now.bowl since.u.h)
    %-  %-  slog
        :_  ~
        :-  %leaf
        "%fhlo-escrow: the reserve is lower than W1's last figure can cover; reading W1 before it is taken in"
    =.  answers.s
      %-  ~(gas by answers.s)
      :~  [[%short %w2] [~ ``fig]]
          [[%since %w2] [```@ud`at ~]]
      ==
    read-w1
  ::  W1 has just settled.  A reading of W1 asked before the reserve's may
  ::  be too old to have the lot in it, so on that one alone the ledger
  ::  does not freeze: another goes out.
  ::
  ++  w2-settle
    ^-  state-17
    =/  h  w2-held
    ?~  h  s
    ?.  |(read.u.h (w2-covers fig.u.h))  s
    =.  answers.s  w2-over
    =.  s  (settle %w2 fig.u.h 0)
    ::  and the reserve once more: a lot sold between those two readings
    ::  would hide a theft of the same size until the next hour's check
    ?^  halted.s  s
    =/  adr  (~(get by custody-adr.s) %w2)
    ?:  |(?=(~ adr) (~(has by reconciling.s) %w2))  s
    %=  s
      reconciling  (~(put by reconciling.s) %w2 [u.adr now.bowl])
      answers      (~(del by answers.s) [%balance 'w2'])
    ==
  ::  why nothing is signed while a fall in the reserve is unexplained, or ~
  ::
  ++  w2-why
    ^-  (unit tape)
    =/  h  w2-held
    ?~  h  ~
    `"the reserve holds less and W1 is being read again: no permit is signed until that is settled"
  ::  §29 THE ROUND: what W1 held, kept under [%short %w1], and one
  ::  question for each permit, under [%spent id].  All of it is dropped
  ::  when it is decided, or when a newer reading of W1 comes in.
  ::
  ++  round
    ^-  (list [id=@t one=(unit (unit @ud)) two=(unit (unit @ud))])
    %+  murn  ~(tap by answers.s)
    |=  [k=[@tas @t] one=(unit (unit @ud)) two=(unit (unit @ud))]
    ?.(=(%spent -.k) ~ `[+.k one two])
  ::
  ++  round-over
    ^+  answers.s
    =/  r  round
    =/  m  (~(del by answers.s) [%short %w1])
    |-  ^+  m
    ?~(r m $(r t.r, m (~(del by m) [%spent id.i.r])))
  ::  §29 one permit's answer is in from both nodes.  Nothing is decided
  ::  until every one has a plain yes or no; a node that cannot be read
  ::  leaves it for the next reading, and with no agreement the stale
  ::  brake stops the signing.
  ::
  ++  spent
    ^+  s
    =/  fig  (~(get by answers.s) [%short %w1])
    ?~  fig  s
    ?~  one.u.fig  s
    ?~  u.one.u.fig  s
    =/  sum  (spent-sum round withdrawals.s permits.s)
    ?~  sum  (w1-read-over |)
    =.  answers.s  round-over
    =.  s  (settle %w1 u.u.one.u.fig u.sum)
    (w1-read-over &)
  ::  §29 what one custody wallet holds, plus what the chain says permits
  ::  of ours took out of it (0 but for W1), against the ledger.  The sum
  ::  is what is written down: the ledger still owes those permits until
  ::  they are booked, so I2 keeps testing the two like for like.
  ::
  ++  settle
    |=  [which=@tas fig=@ud paid=@ud]
    ^+  s
    =/  slot  (trip which)
    =/  have  ?:(=(%w1 which) w1.wallets.s w2.wallets.s)
    =/  full  (add fig paid)
    =/  also=tape
      ?:  =(0 paid)  ""
      "-and-{(a-co:co paid)}-paid-on-permits"
    ?:  =(full have)
      ::  §17: AGREEMENT is what makes the books fresh, and only
      ::  agreement.  A correction below says the ledger was wrong, which
      ::  is not the same as having checked and found nothing amiss, so it
      ::  does not stop the brake coming on.
      =.  reconciled.s  (~(put by reconciled.s) which now.bowl)
      (commit %reconcile (crip "{slot}-agrees-{(a-co:co fig)}{also}") ~ s)
    =/  why=@t
      %-  crip
      ;:  weld
        "THE CHAIN DISAGREES about "  slot
        ": the ledger said "  (a-co:co have)
        ", the chain says "  (a-co:co fig)
        ?:  =(0 paid)  ""
        " and that {(a-co:co paid)} was paid on this ledger's own permits"
      ==
    =.  wallets.s  ?:(=(%w1 which) [full w2.wallets.s] [w1.wallets.s full])
    =.  notices.s  [[now.bowl why] notices.s]
    %-  %-  slog
        :_  ~
        :-  %leaf
        "%fhlo-escrow: MIKE: {(trip why)}; the ledger now says what the chain says"
    =/  bad  (why-not (check s))
    ?~  bad
      (commit %reconcile (crip "{slot}-corrected-{(a-co:co fig)}{also}") ~ s)
    ?^  halted.s  s
    %-  %-  slog
        :_  ~
        :-  %leaf
        "%fhlo-escrow: HALTED: {(trip u.bad)}"
    s(halted `[now.bowl u.bad])
  ::
  ++  expired
    |=  [id=@t ans=(unit ?)]
    ^-  state-17
    =.  checking.s  (~(del by checking.s) id)
    =/  w  (~(get by withdrawals.s) id)
    ?~  w  s
    ::  the permit is KEPT whichever way this goes (gap 2): only the
    ::  pending record is cleared
    =/  gone  s(withdrawals (~(del by withdrawals.s) id))
    ?-    (expire-verdict ans)
        %nothing
      %-  %-  slog
          :_  ~
          :-  %leaf
          "%fhlo-escrow: {(trip id)}: the chain could not be read; nothing returned"
      s
    ::
        %refund
      %-  %-  slog
          :_  ~
          :-  %leaf
          "%fhlo-escrow: {(trip id)}: never paid on chain; back to {(scow %p who.u.w)}"
      %:  commit
        %withdraw-expire
        id
        ~[[`[%withdrawal-pending who.u.w] [%player who.u.w] amt.u.w]]
        gone
      ==
    ::
        %book
      ::  the vault DID pay it and we never heard: the tokens are gone
      ::  from custody, so the ledger says so (rule 26) and nothing goes
      ::  back.  The same legs %withdraw-confirm writes, under its kind,
      ::  so the id can never be confirmed twice.
      %-  %-  slog
          :_  ~
          :-  %leaf
          "%fhlo-escrow: {(trip id)}: the vault paid it; booking it out of custody"
      %:  commit
        %withdraw-confirm
        id
        ~[[`[%withdrawal-pending who.u.w] [%withdrawn ~] amt.u.w]]
        %=  gone
          withdrew  (~(put by withdrew.gone) who.u.w (add (~(gut by withdrew.gone) who.u.w 0) amt.u.w))
          out       (~(put by out.gone) who.u.w (add (~(gut by out.gone) who.u.w 0) amt.u.w))
        ==
      ==
    ==
  ::  §14 the chain's answer to one re-deposit check.  ~ is "we could not
  ::  read it", and that credits NOTHING; so does a deposit the contract
  ::  has not seen, and so does one not yet min-confirms blocks deep.
  ::  Only the credit moves FHLO, and it moves exactly the amount the
  ::  permit named, 1:1, out of %withdrawn and back to that ship.
  ::
  ::  §15 a lot paid for: one lot out of the Reserve to the winner.  The
  ::  credit itself, whoever decided it -- the sandbox at once, or both
  ::  nodes through ++collected (red-team finding 10).
  ::
  ++  lot-credit
    |=  [n=@ud price=@ud]
    ^-  state-17
    =/  key  (scot %ud n)
    =/  w  (~(get by pending-lots.s) n)
    ?:  |((used-key %lot-paid key) ?=(~ w))
      (refuse "no pending lot for auction {(trip key)}")
    ?>  ?=(^ w)
    %:  commit
      %lot-paid
      key
      ~[[`[%reserve ~] [%player u.w] lot-amt]]
      %_  s
        pending-lots  (~(del by pending-lots.s) n)
        lots-sold     +(lots-sold.s)
        ::  §15 THE LAST AUCTION CLEARING PRICE, which is the only
        ::  price this ledger knows: tUSD base units paid for one
        ::  lot of FHLO.  A price of 0 marks nothing, so a lot
        ::  recorded without one leaves the old mark standing.
        marked  ?:(=(0 price) marked.s `[price lot-amt])
      ==
    ==
  ::  red-team finding 10: both nodes' answer to collected(auction).
  ::  Exactly true credits the lot; false, unreadable or split credits
  ::  nothing, and the lot stays pending -- %lot-paid may ask again, and
  ::  %lot-default can still close it.  Never a crash here: this runs
  ::  from ++on-arvo, and a refusal there would lose the answer.
  ::
  ++  collected
    |=  [id=@t ans=(unit @ud)]
    ^-  state-17
    =/  n  (slaw %ud id)
    ?~  n  s
    =/  c  (~(get by collecting.s) u.n)
    =.  collecting.s  (~(del by collecting.s) u.n)
    ?~  c  s
    =/  say
      |=  m=tape
      %-  (slog leaf+"%fhlo-escrow: auction {(trip id)}: {m}" ~)
      s
    ?.  =(`%.y (used-of ans))
      ?~  (used-of ans)
        (say "the nodes could not read collected(); nothing credited")
      (say "the contract says NOT collected; nothing credited")
    ?.  (~(has by pending-lots.s) u.n)
      (say "no longer pending; nothing credited")
    ?:  (used-key %lot-paid id)
      (say "already credited; nothing credited")
    (lot-credit u.n price.u.c)
  ::
  ::  red-team finding 18: both nodes' answer to confirms(id) on the
  ::  top-up contract.  The re-deposit's verdict, word for word: no answer
  ::  and a shallow answer credit nothing and leave the top-up pending.
  ::  A credit brings exactly the permitted amount in from outside, to
  ::  the ship the wallet is linked to, under kind %top-up -- the one kind
  ::  rule 28 lets mint -- and ++commit's invariants still judge it.
  ::  Never a crash: this runs from ++on-arvo.
  ::
  ::  §30 (Mike, 25 December 2026) THE CREDIT WAITS FOR W1.  The tokens are
  ::  in W1 by now, but the ledger's own figure for W1 is older, and a
  ::  credit judged against it froze the ledger (I2) with nothing wrong.
  ::  So a confirmed top-up is parked under [%topped id], both nodes are
  ::  asked what W1 holds, and ++credit-read credits it when that settles.
  ::  A re-deposit lands in W1 too and waits the same way, under
  ::  [%deposited id] (Mike, 26 December 2026).
  ::
  ++  topped
    |=  [id=@t ans=(unit @ud)]
    ^-  state-17
    =.  topping.s  (~(del by topping.s) id)
    =/  d  (~(get by top-ups.s) id)
    ?~  d  s
    =/  say
      |=  m=tape
      %-  (slog leaf+"%fhlo-escrow: top-up {(trip id)}: {m}" ~)
      s
    ?-    (deposit-verdict ans min-confirms.s)
        %nothing  (say "the chain could not be read; nothing credited")
        %wait
      (say "not {(a-co:co min-confirms.s)} blocks deep yet; nothing credited")
    ::
        %credit
      ?:  (used-key %top-up id)
        (say "already credited; nothing credited")
      ?^  halted.s
        (say "confirmed, but the ledger is halted; nothing credited")
      =/  why  read-w1-why
      ?^  why
        (say "confirmed, but W1 cannot be read ({u.why}); nothing credited")
      %-  %-  slog
          :_  ~
          :-  %leaf
          "%fhlo-escrow: top-up {(trip id)}: confirmed on chain; reading W1 before it is credited"
      =?  answers.s  !(~(has by answers.s) [%topped id])
        (~(put by answers.s) [%topped id] [~ ~])
      read-w1
    ==
  ::  §30 every confirmed top-up and re-deposit not yet credited.  `read`
  ::  is & once a reading of W1 has been asked for SINCE both nodes
  ::  confirmed it: an older reading may not have the tokens in it.
  ::
  ++  parked
    ^-  (list [k=[kind=@tas id=@t] read=?])
    %+  murn  ~(tap by answers.s)
    |=  [k=[kind=@tas id=@t] one=(unit (unit @ud)) two=(unit (unit @ud))]
    ?.(?=(?(%topped %deposited) kind.k) ~ `[k ?=(^ one)])
  ::  why W1 cannot be asked about, or ~.  Its address is the one the last
  ::  %reconcile of W1 named.
  ::
  ++  read-w1-why
    ^-  (unit tape)
    =/  adr  (~(get by custody-adr.s) %w1)
    ?~  adr  `"W1 has never been read: %reconcile %w1 first"
    (reconcile-why token.s u.adr rpc.s rpc2.s ~ check-retry now.bowl)
  ::  ask both nodes what W1 holds, for everything parked.  Not while an
  ::  answer about W1 or its permits is still out: a second question on
  ::  the same wire could be given the first one's answer.
  ::
  ++  read-w1
    ^-  state-17
    =/  adr  (~(get by custody-adr.s) %w1)
    ?:  |(?=(~ adr) ?=(^ read-w1-why) w1-busy)  s
    =/  p  parked
    =/  m  (~(del by answers.s) [%balance 'w1'])
    =.  answers.s
      |-  ^+  m
      ?~(p m $(p t.p, m (~(put by m) k.i.p [`~ ~])))
    ::  §33 and for a figure of the reserve's that waits for it
    =/  h  (~(get by answers.s) [%short %w2])
    =?  answers.s  ?=(^ h)  (~(put by answers.s) [%short %w2] [`~ two.u.h])
    s(reconciling (~(put by reconciling.s) %w1 [u.adr now.bowl]))
  ::
  ++  w1-busy
    ^-  ?
    ?|  (~(has by reconciling.s) %w1)
        %+  lien  round
        |=  [id=@t one=(unit (unit @ud)) two=(unit (unit @ud))]
        |(?=(~ one) ?=(~ two))
    ==
  ::  a reading of W1 has ended; `good` is & if it settled the figure.  One
  ::  that did not leaves the credits parked for the next reading that
  ::  does.  One confirmed while it was under way gets its own.
  ::
  ++  w1-read-over
    |=  good=?
    ^-  state-17
    ::  §33 the reserve first: a credit is judged against both figures
    =?  s  good  w2-settle
    =?  s  good  credit-read
    =/  h  w2-held
    ?.  ?|  (lien parked |=([k=[@tas @t] read=?] !read))
            ?~(h | !read.u.h)
        ==
      s
    read-w1
  ::
  ++  credit-read
    ^-  state-17
    =/  p  parked
    |-  ^-  state-17
    ?~  p  s
    ?:  |(?=(^ halted.s) !read.i.p)  $(p t.p)
    =/  id  id.k.i.p
    $(p t.p, s ?:(=(%topped kind.k.i.p) (top-up-credit id) (deposit-credit id)))
  ::
  ++  top-up-credit
    |=  id=@t
    ^-  state-17
    =.  answers.s  (~(del by answers.s) [%topped id])
    =/  d  (~(get by top-ups.s) id)
    ?~  d  s
    ?:  (used-key %top-up id)  s
    =/  done=state-17
      %:  commit
        %top-up
        id
        ~[[~ [%player who.u.d] amt.u.d]]
        %=  s
          top-ups   (~(del by top-ups.s) id)
          total-in  (add total-in.s amt.u.d)
        ==
      ==
    %-  %-  slog
        :_  ~
        :-  %leaf
        ?^  halted.done
          "%fhlo-escrow: top-up {(trip id)}: confirmed, but NOT applied: {(trip why.u.halted.done)}"
        "%fhlo-escrow: top-up {(trip id)}: W1 read; credited {(a-co:co amt.u.d)} to {(scow %p who.u.d)}"
    done
  ::
  ++  deposited
    |=  [id=@t ans=(unit @ud)]
    ^-  state-17
    =.  depositing.s  (~(del by depositing.s) id)
    =/  d  (~(get by deposits.s) id)
    ?~  d  s
    =/  say
      |=  m=tape
      %-  (slog leaf+"%fhlo-escrow: {(trip id)}: {m}" ~)
      s
    ?-    (deposit-verdict ans min-confirms.s)
        %nothing  (say "the chain could not be read; nothing credited")
        %wait
      (say "not {(a-co:co min-confirms.s)} blocks deep yet; nothing credited")
    ::
        %credit
      ?:  (used-key %deposit-confirm id)
        (say "already credited; nothing credited")
      ?:  (gth amt.u.d (bal balances.s [%withdrawn ~]))
        (say "larger than all FHLO ever withdrawn; nothing recorded")
      ?^  halted.s
        (say "confirmed, but the ledger is halted; nothing credited")
      =/  why  read-w1-why
      ?^  why
        (say "confirmed, but W1 cannot be read ({u.why}); nothing credited")
      %-  %-  slog
          :_  ~
          :-  %leaf
          "%fhlo-escrow: {(trip id)}: confirmed on chain; reading W1 before it is credited"
      =?  answers.s  !(~(has by answers.s) [%deposited id])
        (~(put by answers.s) [%deposited id] [~ ~])
      read-w1
    ==
  ::  §30 W1 has been read since both nodes confirmed this re-deposit
  ::
  ++  deposit-credit
    |=  id=@t
    ^-  state-17
    =.  answers.s  (~(del by answers.s) [%deposited id])
    =/  d  (~(get by deposits.s) id)
    ?~  d  s
    ?:  (used-key %deposit-confirm id)  s
    =/  took  (~(gut by out.s) who.u.d 0)
    ::  IN FULL, ANY AMOUNT (Mike, 13 December 2026).  There is no
    ::  ceiling and there is no hold: a confirmed re-deposit credits
    ::  1:1, whatever its size.  What a large one gets instead is a
    ::  FLAG, recorded below, which refuses nothing.
    ::  the one thing that cannot be done is to book FHLO this ledger
    ::  has no source for: %withdrawn is what left custody, and rule 28
    ::  lets nothing be minted.  If a deposit were somehow larger than
    ::  everything ever withdrawn by anybody, nothing is recorded and
    ::  the id stays pending for a person to look at.
    ?:  (gth amt.u.d (bal balances.s [%withdrawn ~]))
      %-  %-  slog
          :_  ~
          :-  %leaf
          "%fhlo-escrow: {(trip id)}: larger than all FHLO ever withdrawn; nothing recorded"
      s
    =/  legs=(list leg)
      ~[`leg`[`[%withdrawn ~] [%player who.u.d] amt.u.d]]
    ::  §15 the rolling window: this deposit, then every earlier one
    ::  still inside the span.  Marked to market at the last auction
    ::  clearing price, which is the only price the ledger knows.
    =/  log=(list [when=@da amt=@ud])
      :-  [now.bowl amt.u.d]
      (window-trim (~(gut by deposit-log.s) who.u.d ~) now.bowl flag-span.s)
    =/  sum  (window-sum log)
    =/  hot  (flag-now sum marked.s flag-usd6.s)
    =/  done=state-17
      %:  commit
        %deposit-confirm
        id
        legs
        %=  s
          deposits     (~(del by deposits.s) id)
          out          (~(put by out.s) who.u.d (sub took (min took amt.u.d)))
          deposit-log  (~(put by deposit-log.s) who.u.d log)
        ==
      ==
    ?^  halted.done
      %-  %-  slog
          :_  ~
          :-  %leaf
          "%fhlo-escrow: {(trip id)}: confirmed, but NOT applied: {(trip why.u.halted.done)}"
      done
    %-  %-  slog
        :_  ~
        :-  %leaf
        "%fhlo-escrow: {(trip id)}: W1 read; credited {(a-co:co amt.u.d)} to {(scow %p who.u.d)}"
    ?~  hot  done
    ::  §15 THE FLAG, recorded and nothing more: its own entry in the
    ::  journal, its own receipt in the vault, and a notice, because
    ::  this is the number a person has to look at.
    %-  %-  slog
        :_  ~
        :-  %leaf
        ;:  weld
          "%fhlo-escrow: FLAG: {(scow %p who.u.d)} has re-deposited "
          "{(a-co:co (div sum one))} FHLO in {<flag-span.s>}, worth "
          "${(a-co:co (div u.hot (pow 10 6)))} at the last clearing price"
        ==
    %:  commit
      %deposit-flag
      id
      ~
      %=  done
        flags  [[now.bowl who.u.d sum u.hot flag-span.s] flags.done]
        notices
          :_  notices.done
          :-  now.bowl
          %-  crip
          ;:  weld
            "FLAG: {(scow %p who.u.d)} re-deposited ${(a-co:co (div u.hot (pow 10 6)))} "
            "worth of FHLO inside {<flag-span.s>} (threshold "
            "${(a-co:co (div flag-usd6.s (pow 10 6)))})"
          ==
      ==
    ==
  ::  §16 item 5: once a switch key is set, the host's own poke no longer
  ::  flips a switch -- only a flip signed by that key does (%switch).
  ::  Before one is set, the host is the authority, as it always was, and
  ::  the flip is journalled either way.
  ::
  ++  switch-flip
    |=  [what=@tas on=?]
    ^-  state-17
    ?^  switch-address.s
      %-  refuse
      %+  weld  "%{(trip what)} is a switch: with a switch key set it is "
      "flipped only by a flip that key signed (%switch)"
    =/  next=state-17
      ?+  what  (refuse "there is no switch called %{(trip what)}")
        %deposit        s(deposit on)
        %top-up         s(top-up on)
        %paused         s(paused on)
        %link-sig       s(link-sig on)
        %confirm-chain  s(confirm-chain on)
        ::  §18 the second key on a withdrawal
        %withdraw-sig   s(withdraw-sig on)
      ==
    (commit %switch (crip "{(trip what)}-{?:(on "on" "off")}") ~ next)
  ::  §9 admin (our only).  Red-team finding 2 (17 December 2026): with a
  ::  switch key set, a GUARDED SETTING is refused here unless it arrives
  ::  inside %signed, signed by that key.  The host's poke used to be
  ::  enough for every setting that was not an on/off switch, so the key
  ::  that was meant to stand between a compromised host and the brakes
  ::  stood in front of half of them.
  ::
  ++  adm
    |=  a=admin
    ^-  state-17
    ?:  ?=(%signed -.a)
      =/  why
        (setting-why a.a deadline.a sig.a switch-address.s now.bowl)
      ?^  why  (refuse u.why)
      =/  st  (need (setting-of a.a))
      ::  the deadline is in the key, as a %switch flip's is: one signed
      ::  setting applies ONCE, and can be signed afresh for ever
      =/  key=@t
        (crip "{(trip what.st)}|{val.st}|{(a-co:co deadline.a)}")
      ?:  (used-key %switch key)
        (refuse "that exact setting was already applied")
      =/  next=state-17
        ?.  ?=(%set-switch-key -.a.a)
          (adm-raw a.a)
        ::  red-team finding 6: THE KEY SIGNS ITS SUCCESSOR.  Unsetting
        ::  stays refused -- a ledger whose brakes went back to the host's
        ::  word would undo the reason the key was set.
        ?~  adr.a.a
          (refuse "a switch key is replaced, never removed")
        ?:  =(0x0 u.adr.a.a)  (refuse "the zero address is not a key")
        (commit %set-switch-key (scot %ux u.adr.a.a) ~ s(switch-address adr.a.a))
      ::  and the signature itself leaves a receipt in the vault: %switch
      ::  is in ++always-receipt
      (~(commit ledger bowl next) %switch key ~ next)
    ?:  &(?=(^ switch-address.s) ?=(^ (setting-of a)))
      %-  refuse
      ;:  weld
        "%{(trip -.a)} is a guarded setting: with a switch key set it "
        "changes only by %signed, signed by that key"
      ==
    (adm-raw a)
  ::  sandbox-only arms check the sandbox flag
  ::
  ++  adm-raw
    |=  a=admin
    ^-  state-17
    ?-    -.a
        %allow
      ::  §17 (Mike, 14 December 2026).  THE GRANT LEAVES A RECEIPT.
      ::  This is the one thing that decides who may move money, and it
      ::  used to be set with no journal entry and no receipt at all: the
      ::  vault was silent about who was given power and when.  It goes
      ::  through ++commit now, like a switch flip -- no legs, so nothing
      ::  moves, and ++always-receipt files the receipt anyway.  The key
      ::  names the ship, the roles IN FULL and the sequence number, so
      ::  the record says what was granted and not merely that something
      ::  was.
      %:  commit
        -.a
        (allow-key who.a roles.a next-seq.s)
        ~
        s(allow (~(put by allow.s) who.a roles.a))
      ==
    ::
        %deny
      ::  §17 and so does taking it away: the roles are rendered from
      ::  what the ship HAD, because that is what the record needs to say
      %:  commit
        -.a
        (allow-key who.a (~(gut by allow.s) who.a ~) next-seq.s)
        ~
        s(allow (~(del by allow.s) who.a))
      ==
    ::
        %set-wallets
      =/  sw  (sandbox-why %set-wallets sandbox.s)
      ?^  sw  (refuse u.sw)
      ::  a wallet drop is a fact: record it, then halt if it fails
      =.  wallets.s  [w1.a w2.a]
      =/  bad  (why-not (check s))
      ?~  bad  s
      ?^  halted.s  s
      %-  (slog leaf+"%fhlo-escrow: HALTED: {(trip u.bad)}" ~)
      s(halted `[now.bowl u.bad])
    ::
        %set-top-up
      (switch-flip %top-up on.a)
    ::
        %set-rpc
      ::  journalled: which node the ledger believes about used[id] is
      ::  part of the record, and '' means no expiry returns anything
      (commit -.a url.a ~ s(rpc url.a))
    ::
        %set-permit-domain
      ::  the chain and vault every later permit is bound to.  Permits already
      ::  out are kept: an old vault may still honour them.  Journalled.
      =/  key=@t  (crip "{(a-co:co chain.a)}/{(scow %ux contract.a)}")
      =/  cw  (contracts-why contract.a deposit-contract.s top-up-contract.s)
      ?^  cw  (refuse u.cw)
      (commit -.a key ~ s(permit-chain chain.a, permit-contract contract.a))
    ::
        %set-permit-window
      (commit -.a (scot %dr window.a) ~ s(permit-window window.a))
    ::
        %set-deposit
      ::  §14 the re-deposit switch.  Journalled: whether escrow would
      ::  sign a deposit permit at all is part of the record.
      (switch-flip %deposit on.a)
    ::
        %set-rpc-2
      ::  §16 item 5: the SECOND, independent provider.  Journalled like
      ::  the first, because which two nodes the ledger believes is part
      ::  of the record.  With one of them unset no check goes out.
      (commit -.a url.a ~ s(rpc2 url.a))
    ::
        %set-mark
      ::  §15 the clearing price by hand, for a ledger whose first lot
      ::  has not cleared yet.  %lot-paid sets it by itself from then on.
      ?:  =(0 fhlo.a)  (refuse "a price for no FHLO is not a price")
      =/  key  (crip "{(a-co:co paid.a)}/{(a-co:co fhlo.a)}")
      (commit -.a key ~ s(marked `[paid.a fhlo.a]))
    ::
        %set-flag-threshold
      ::  0 turns the flag off; any other number is the threshold in
      ::  tUSD base units.  Journalled: what was being watched for, and
      ::  from when, is part of the record.
      (commit -.a (scot %ud usd6.a) ~ s(flag-usd6 usd6.a))
    ::
        %set-caps
      ::  §32 the minting star's own setting: ++on-poke takes admin from
      ::  our ship and nobody else, and the change leaves a receipt.  The
      ::  key has a dash and no slash, so /x/vault/id/[key] can ask for it
      =/  key  (crip "{(a-co:co per.a)}-{(a-co:co day.a)}")
      %:  commit
        -.a
        key
        ~
        s(cap-permit per.a, cap-day day.a)
      ==
    ::
        %set-no-link
      ::  §16 permit point 3: the addresses no wallet may be linked to.
      ::  Already-linked wallets are not touched -- the ledger does not
      ::  rewrite history -- but nothing new is linked to one of these.
      (commit -.a (scot %ud ~(wyt in addrs.a)) ~ s(no-link addrs.a))
    ::
        %set-token
      ::  §16 point 5: the FHLO token contract, which is the only place a
      ::  custody wallet's real holding can be read from.  Journalled: a
      ::  ledger that reconciles against the wrong token reconciles
      ::  against nothing, so the record says which one it asked.
      (commit -.a (scot %ux adr.a) ~ s(token adr.a))
    ::
        %set-auction-contract
      ::  red-team finding 10: the auction's payment contract, read for
      ::  collected(auction) before any lot is credited.  Journalled and
      ::  guarded (++setting-of): whoever sets it decides what proof pays.
      (commit -.a (scot %ux adr.a) ~ s(auction-contract adr.a))
    ::
        %set-deposit-contract
      ::  red-team finding 12: the re-deposit contract, read for
      ::  confirms() and named in every deposit permit -- never the vault
      =/  cw  (contracts-why permit-contract.s adr.a top-up-contract.s)
      ?^  cw  (refuse u.cw)
      (commit -.a (scot %ux adr.a) ~ s(deposit-contract adr.a))
    ::
        %set-top-up-contract
      ::  red-team finding 18: the top-up contract, the same way
      =/  cw  (contracts-why permit-contract.s deposit-contract.s adr.a)
      ?^  cw  (refuse u.cw)
      (commit -.a (scot %ux adr.a) ~ s(top-up-contract adr.a))
    ::
        %reconcile
      ::  ask BOTH nodes what the token says one custody wallet holds.
      ::  Nothing is decided here: the answers arrive in ++on-arvo, and
      ::  ++reconciled below is what compares them with the ledger.
      =/  bad
        %:  reconcile-why
          token.s
          adr.a
          rpc.s
          rpc2.s
          (bind (~(get by reconciling.s) slot.a) |=([a=@ux w=@da] w))
          check-retry
          now.bowl
        ==
      ?^  bad  (refuse u.bad)
      ::  §17: remember the address, so the ledger's own clock can ask
      ::  again without a person naming it afresh every hour
      %=    s
          reconciling  (~(put by reconciling.s) slot.a [adr.a now.bowl])
          custody-adr  (~(put by custody-adr.s) slot.a adr.a)
          answers      (~(del by answers.s) [%balance (scot %tas slot.a)])
      ==
    ::
        %set-link-sig
      (switch-flip %link-sig on.a)
    ::
        %set-reconcile
      ::  §17 the brake and the clock.  Setting the clock does not arm it
      ::  here: ++on-arvo re-arms on every tick and ++on-load arms it, so
      ::  a change takes effect at the next tick or the next load.
      (commit -.a (crip "{<max.a>}-{<every.a>}") ~ s(reconcile-max max.a, reconcile-every every.a))
    ::
        %set-hold
      ::  §18 the hold.  It is a plain setting rather than a switch flip
      ::  because it is a SPAN and not an on/off, but it is guarded the
      ::  same way every other brake is: the sandbox check, then the
      ::  journal, so shortening a hold is a permanent, signed record.
      (commit -.a (crip "{<span.a>}") ~ s(hold span.a))
    ::
        %set-withdraw-sig
      ::  §18 a switch like the others, so once a switch key is set only a
      ::  flip that key signed can turn the second key off
      (switch-flip %withdraw-sig on.a)
    ::
        %set-ship-moves
      ::  §28 sandbox only: a go-live ledger can never turn these on
      =/  sw  (sandbox-why %set-ship-moves sandbox.s)
      ?^  sw  (refuse u.sw)
      (commit -.a ?:(on.a 'on' 'off') ~ s(ship-moves on.a))
    ::
        %set-paused
      (switch-flip %paused on.a)
    ::
        %set-confirm-chain
      (switch-flip %confirm-chain on.a)
    ::
        %set-switch-key
      ::  §16 the separate key.  Setting it is the LAST unsigned switch
      ::  decision: after this, every flip must be signed by that key,
      ::  and setting it again is a signed flip like any other.
      ?^  switch-address.s
        %-  refuse
        %+  weld  "a switch key is already set: the key itself signs its "
        "own replacement (%signed [%set-switch-key ...])"
      ?~  adr.a  (refuse "unsetting a switch key that is not set")
      ?:  =(0x0 u.adr.a)  (refuse "the zero address is not a key")
      (commit -.a (scot %ux u.adr.a) ~ s(switch-address adr.a))
    ::
        %switch
      ::  §16 item 5: A SWITCH FLIP IS SIGNED BY THE SWITCH KEY, and it
      ::  leaves a receipt -- ++commit files one for a %switch entry even
      ::  though it moves no FHLO.  This is the only way to flip
      ::  anything once a key is set.
      =/  why
        %:  switch-why
          what.a
          on.a
          deadline.a
          sig.a
          switch-address.s
          now.bowl
        ==
      ?^  why  (refuse u.why)
      ::  the deadline is part of the key, so one signed flip applies
      ::  ONCE and can never be replayed -- and a switch can still be
      ::  flipped back and forth for ever, each flip signed afresh
      =/  key
        %-  crip
        "{(trip what.a)}-{?:(on.a "on" "off")}-{(a-co:co deadline.a)}"
      ?:  (used-key -.a key)
        (refuse "that exact flip was already applied")
      =/  next=state-17
        ?+  what.a  (refuse "there is no switch called %{(trip what.a)}")
          %deposit        s(deposit on.a)
          %top-up         s(top-up on.a)
          %paused         s(paused on.a)
          %link-sig       s(link-sig on.a)
          %confirm-chain  s(confirm-chain on.a)
          ::  red-team finding 6 (17 December 2026): ++switches listed
          ::  %withdraw-sig, so ++switch-why passed it, and then this list
          ::  did not -- a signed flip of the withdrawal signature was
          ::  refused as "no such switch", and once a key was set NOTHING
          ::  could turn the second key on or off at all.
          %withdraw-sig   s(withdraw-sig on.a)
        ==
      (commit -.a key ~ next)
    ::
        %set-confirms
      ?:  =(0 blocks.a)
        (refuse "a deposit buried under no blocks at all is not confirmed")
      (commit -.a (scot %ud blocks.a) ~ s(min-confirms blocks.a))
    ::
        %set-withdrawal-signer
      ::  SANDBOX ONLY: a key in agent state is a key in the pier and in every
      ::  backup, and the real signer key comes last, where Mike says.  The
      ::  key is never journalled and on no scry path; the entry's key is the
      ::  address it derives, so the journal records which signer took over.
      =/  sw  (sandbox-why %set-withdrawal-signer sandbox.s)
      ?^  sw  (refuse u.sw)
      ?~  key.a
        (commit -.a 'unset' ~ s(signer-key ~, signer-address ~))
      ?:  =(0x0 u.key.a)  (refuse "zero key")
      =/  adr  (key-address u.key.a)
      (commit -.a (scot %ux adr) ~ s(signer-key key.a, signer-address `adr))
    ::
        %signed
      ::  ++adm takes every %signed before this arm is reached
      (refuse "a signed setting is applied by ++adm, never here")
    ::
        %resume
      ?~  halted.s  s
      =/  bad  (why-not (check s))
      ?^  bad  (refuse "cannot resume: {(trip u.bad)}")
      s(halted ~)
    ::
        %test-skew
      =/  sw  (sandbox-why %test-skew sandbox.s)
      ?^  sw  (refuse u.sw)
      ?:  =(0 amt.a)  (refuse "zero amount")
      (commit %test-skew '' ~[[~ acct.a amt.a]] s)
    ::
        %test-move-in
      ::  §20 SANDBOX ONLY.  The real %move-in takes the player's own
      ::  poke and nothing else, and a proof thread running on the host
      ::  cannot send one for ~sampel-palnet -- so this arm stands in for
      ::  that poke, and says so by asking ++move-in-why the same question
      ::  with who in the sender's place.  It is a SETUP arm: it proves
      ::  nothing about authorization, which is check 25's job, and a
      ::  go-live ledger refuses it outright (the sandbox flag is born
      ::  from ++go-live and no arm can flip it).
      =/  sw  (sandbox-why %test-move-in sandbox.s)
      ?^  sw  (refuse u.sw)
      =/  mw
        %:  move-in-why
          who.a
          app.a
          who.a
          (app-listed allow.s app.a)
        ==
      ?^  mw  (refuse u.mw)
      (move-in-legs -.a app.a who.a cap.a)
    ::
        %reset
      =/  sw  (sandbox-why %reset sandbox.s)
      ?^  sw  (refuse u.sw)
      (fresh allow.s sandbox.s)
    ==
  --
--
::
%-  maybe-dbug
=|  state-17
=*  state  -
^-  agent:gall
|_  =bowl:gall
+*  this  .
    def   ~(. (default-agent this %|) bowl)
::
++  on-init
  ^-  (quip card _this)
  ::  §9 the sandbox is the OPPOSITE of go-live, and ++go-live in
  ::  lib/fhlo-escrow is the one word that decides it.  A test install
  ::  starts sandboxed; the go-live install starts with the sandbox off
  ::  and nothing in this agent can turn it back on.  §17: and the
  ::  reconcile clock is armed with it, if this build has one.
  =^  cards  state  (tick-cards now.bowl (fresh ~ !go-live))
  [cards this]
::
++  on-save  !>(state)
::
++  on-load
  |=  old=vase
  ^-  (quip card _this)
  ::  the kernel defines no game account, so it cannot convert the %0
  ::  ledger that had one either.  Read the version off the noun and say
  ::  so, rather than failing a nest-check nobody can read.
  =/  ver  ?@(q.old q.old -.q.old)
  ?:  =(%0 ver)
    %-  refuse
    %+  weld  "a %0 ledger predates this kernel: convert it where its "
    "own accounts are defined and load the result as %1"
  =/  v
    !<  $%  state-1  state-2  state-3  state-4
            state-5  state-6  state-7  state-8
            state-9  state-10  state-11  state-12
            state-13  state-14  state-15  state-16
            state-17
        ==
    old
  ::  §17 and the clock is armed on the way through, for every version:
  ::  a ledger that wakes up with a clock set and no timer behind it
  ::  would never reconcile again, and one that wakes up with two would
  ::  reconcile twice an hour for ever.
  =/  st=state-17
    ?-  -.v
      %17  v
      %16  (from-16 v)
      %15  (from-16 (from-15 v))
      %14  (from-16 (from-15 (from-14 v)))
      %13  (from-16 (from-15 (from-14 (from-13 v))))
      %12  (from-16 (from-15 (from-14 (from-13 (from-12 v)))))
      %11  (from-16 (from-15 (from-14 (from-13 (from-12 (from-11 v))))))
      %10  (from-16 (from-15 (from-14 (from-13 (from-12 (from-11 (from-10 v)))))))
      %9   (from-16 (from-15 (from-14 (from-13 (from-12 (from-11 (from-10 (from-9 v))))))))
      %8   (from-16 (from-15 (from-14 (from-13 (from-12 (from-11 (from-10 (from-9 (from-8 v)))))))))
      %7   (from-16 (from-15 (from-14 (from-13 (from-12 (from-11 (from-10 (from-9 (from-8 (from-7 v))))))))))
      %6   (from-16 (from-15 (from-14 (from-13 (from-12 (from-11 (from-10 (from-9 (from-8 (from-7 (from-6 v)))))))))))
      %5   (from-16 (from-15 (from-14 (from-13 (from-12 (from-11 (from-10 (from-9 (from-8 (from-7 (from-6 (from-5 v))))))))))))
      %4   (from-16 (from-15 (from-14 (from-13 (from-12 (from-11 (from-10 (from-9 (from-8 (from-7 (from-6 (from-5 (from-4 v)))))))))))))
      %3   (from-16 (from-15 (from-14 (from-13 (from-12 (from-11 (from-10 (from-9 (from-8 (from-7 (from-6 (from-5 (from-4 (from-3 v))))))))))))))
      %2   (from-16 (from-15 (from-14 (from-13 (from-12 (from-11 (from-10 (from-9 (from-8 (from-7 (from-6 (from-5 (from-4 (from-3 (from-2 v now.bowl)))))))))))))))
      %1   (from-16 (from-15 (from-14 (from-13 (from-12 (from-11 (from-10 (from-9 (from-8 (from-7 (from-6 (from-5 (from-4 (from-3 (from-2 (from-1 v) now.bowl)))))))))))))))
    ==
  =^  cards  st  (tick-cards now.bowl st)
  =^  signs  st  (sign-cards now.bowl | st)
  [(weld cards signs) this(state st)]
::
++  on-poke
  |=  [=mark =vase]
  ^-  (quip card _this)
  ::  §9 the allow-list is checked first, before the mark is read --
  ::  with ONE exception, §20: a move into an app is the player's own
  ::  poke, and a player is not on the allow-list and never will be.  That
  ::  one action is let through to ++act, which refuses it unless the
  ::  ship that sent it IS the ship whose balance it names.  Every other
  ::  poke from a stranger stops here, as it always did.
  ::
  ::  §25 rule 45 adds the second: a ship confirming its own spend.
  ::  §18 red-team finding 13 adds the third: a ship calling off its own
  ::  withdrawal.  All three are let past the allow-list here and
  ::  refused in ++act unless src.bowl is the ship the action names --
  ::  the list is for the agents that run apps, and the ship whose money
  ::  it is was never going to be on it.
  =/  own-poke=?
    ?.  =(%fhlo-escrow-action mark)  |
    (own-act src.bowl !<(action vase))
  ?.  |(=(src.bowl our.bowl) (~(has by allow) src.bowl) own-poke)
    (refuse "{(scow %p src.bowl)} is not on the allow-list")
  ?+    mark  (refuse "unknown mark %{(trip mark)}")
      %fhlo-escrow-action
    =/  old  state
    =/  new  (~(act ledger bowl state) !<(action vase))
    ::  §27 the timer follows whatever this poke left waiting
    =^  signs  new  (sign-cards now.bowl | new)
    :_  this(state new)
    %+  weld  signs
    %+  weld  (halt-cards bowl old new)
    ::  TWO cards for each chain check this poke started (or restarted),
    ::  one per independent provider (§16, item 5).  Nothing is acted on
    ::  until both have answered and both said the same thing.
    %+  weld
      ^-  (list card)
      %-  zing
      %+  turn  ~(tap by checking.new)
      |=  [id=@t at=@da]
      ^-  (list card)
      ?:  =(`at (~(get by checking.old) id))  ~
      =/  pid  (chain-id new id)
      :~  (check-card rpc.new permit-contract.new id pid %one)
          (check-card rpc2.new permit-contract.new id pid %two)
      ==
    %+  weld
      ^-  (list card)
      %-  zing
      %+  turn  ~(tap by depositing.new)
      |=  [id=@t at=@da]
      ^-  (list card)
      ?:  =(`at (~(get by depositing.old) id))  ~
      =/  pid  (deposit-chain-id new id)
      ::  red-team finding 12: asked of the re-deposit contract
      :~  (deposit-card rpc.new deposit-contract.new id pid %one)
          (deposit-card rpc2.new deposit-contract.new id pid %two)
      ==
    %+  weld
      ::  red-team finding 18: two asks for each top-up now in question
      ^-  (list card)
      %-  zing
      %+  turn  ~(tap by topping.new)
      |=  [id=@t at=@da]
      ^-  (list card)
      ?:  =(`at (~(get by topping.old) id))  ~
      =/  pid  (top-up-chain-id new id)
      :~  (top-up-card rpc.new top-up-contract.new id pid %one)
          (top-up-card rpc2.new top-up-contract.new id pid %two)
      ==
    %+  weld
      ::  red-team finding 10: two asks for each lot payment now in question
      ^-  (list card)
      %-  zing
      %+  turn  ~(tap by collecting.new)
      |=  [n=@ud c=[price=@ud when=@da]]
      ^-  (list card)
      ?:  =(`c (~(get by collecting.old) n))  ~
      :~  (collect-card rpc.new auction-contract.new n %one)
          (collect-card rpc2.new auction-contract.new n %two)
      ==
    %+  weld
      ::  §18 and a notice to every ship whose withdrawal just started
      (notice-cards old new)
    %+  weld
      ::  §25 and its panels to every ship whose panels changed
      (confirm-cards old new)
    ::  §24 and a view to the agent of every app whose accounts changed,
    ::  because that agent runs on another ship and cannot scry this one
    (app-cards old new)
  ::
      %fhlo-escrow-admin
    ?.  =(src.bowl our.bowl)
      (refuse "admin is accepted only from {(scow %p our.bowl)}")
    =/  old  state
    =/  new  (~(adm ledger bowl state) !<(admin vase))
    ::  §17 %set-reconcile takes effect at once rather than at the next
    ::  load: a person who sets the clock should not have to reload the
    ::  agent to start it.  ++tick-cards arms nothing if a timer is
    ::  already in flight, so this cannot stack two clocks either.
    =^  tick  new  (tick-cards now.bowl new)
    =^  signs  new  (sign-cards now.bowl | new)
    :_  this(state new)
    ::  §16 point 5: two cards for each reconciliation this poke started,
    ::  one per independent node, the same way a chain check goes out
    ::  §24 and the app views, because an admin arm moves balances too
    ::  (%reset and, in a sandbox, %test-move-in): an agent following its
    ::  app must not be told less by one road than by the other.
    ::  finding 14: and a ship that is no longer an app's agent stops
    ::  hearing that app's accounts, at once
    =/  kicks=(list card)
      %+  turn  (deny-kicks our.bowl allow.new ~(val by sup.bowl))
      |=([who=ship =path] ^-(card [%give %kick ~[path] `who]))
    :(weld (reconcile-cards old new) (app-cards old new) kicks tick signs)
  ==
::
++  on-peek
  |=  =path
  ^-  (unit (unit cage))
  ?+    path  (on-peek:def path)
      [%x %status ~]
    ``noun+!>(`status`[halted next-seq sandbox top-up])
  ::
      [%x %totals ~]
    ``noun+!>((totals-of state))
  ::
      [%x %accounts ~]
    =/  l=(list [account amount])
      (turn ~(tap by balances) |=([k=account n=@ud] [k (view n)]))
    ``noun+!>(l)
  ::
      [%x %balance *]
    =/  k  (parse-account t.t.path)
    ?~  k  [~ ~]
    ``noun+!>((view (bal balances u.k)))
  ::
      [%x %app @ ~]
    ``noun+!>((app-view-of state `@tas`i.t.t.path))
  ::
      [%x %permit %settings ~]
    ``noun+!>((permits-of state))
  ::
      [%x %permit %all ~]
    =/  l=(list permit-line)
      (turn ~(tap by permits) |=([id=@t p=permit] `permit-line`[id p]))
    ``noun+!>(l)
  ::
      [%x %permit @ ~]
    ``noun+!>(`(unit permit)`(~(get by permits) i.t.t.path))
  ::
  ::  §12 THE VAULT: searched, queried and recalled.  Nothing is ever
  ::  deleted from it, so every path below answers for ever.
  ::    /count            how many receipts
  ::    /recent/<n>       the last n, newest first
  ::    /seq/<n>          recall one by its sequence number
  ::    /id/<id>          every receipt filed under a caller's own id
  ::    /ship/<@p>        every receipt whose legs name that ship
  ::    /app/<app>        every receipt inside that app
  ::    /kind/<kind>      every receipt of one kind
  ::    /find/<kind>/<app>/<ship>   all three at once, 'any' for any
  ::    /permits          every signed withdrawal permit, with its ship
  ::    /permits/<@p>     one ship's
  ::    /permit/<id>      one, by its ledger id
  ::    /deposits         every signed re-deposit permit, with its ship
  ::    /deposit/<id>     one, by its ledger id
      [%x %vault %count ~]  ``noun+!>(`@ud`~(wyt by vault))
  ::
      [%x %vault %recent @ ~]
    =/  n  (slaw %ud i.t.t.t.path)
    ?~  n  [~ ~]
    =/  l=(list receipt)  (turn (scag u.n (bap:von vault)) tail)
    ``noun+!>(l)
  ::
      [%x %vault %seq @ ~]
    =/  n  (slaw %ud i.t.t.t.path)
    ?~  n  [~ ~]
    ``noun+!>(`(unit receipt)`(get:von vault u.n))
  ::
      [%x %vault %id @ ~]
    =/  l  (vault-pull vault (~(get ja by-key) i.t.t.t.path))
    ``noun+!>(`(list receipt)`l)
  ::
      [%x %vault %ship @ ~]
    =/  w  (slaw %p i.t.t.t.path)
    ?~  w  [~ ~]
    =/  l  (vault-pull vault (~(get ja by-ship) u.w))
    ``noun+!>(`(list receipt)`l)
  ::
      [%x %vault %app @ ~]
    =/  l  (vault-pull vault (~(get ja by-app) `@tas`i.t.t.t.path))
    ``noun+!>(`(list receipt)`l)
  ::
      [%x %vault %kind @ ~]
    =/  l  (vault-find (vault-all vault) `@tas`i.t.t.t.path %$ ~)
    ``noun+!>(`(list receipt)`l)
  ::
      [%x %vault %find @ @ @ ~]
    =/  k=@tas  ?:(=('any' i.t.t.t.path) %$ `@tas`i.t.t.t.path)
    =/  ap=@tas  ?:(=('any' i.t.t.t.t.path) %$ `@tas`i.t.t.t.t.path)
    =/  w=(unit ship)
      ?:(=('any' i.t.t.t.t.t.path) ~ (slaw %p i.t.t.t.t.t.path))
    ?:  ?&(?=(~ w) ?!(=('any' i.t.t.t.t.t.path)))  [~ ~]
    ``noun+!>(`(list receipt)`(vault-find (vault-all vault) k ap w))
  ::
      [%x %vault %permits ~]
    =/  l=(list vault-permit)
      %+  turn  ~(tap by permits)
      |=  [id=@t p=permit]
      `vault-permit`[id (~(gut by permit-who) id *ship) p]
    ``noun+!>(l)
  ::
      [%x %vault %permits @ ~]
    =/  w  (slaw %p i.t.t.t.path)
    ?~  w  [~ ~]
    =/  l=(list vault-permit)
      %+  murn  ~(tap by permits)
      |=  [id=@t p=permit]
      ^-  (unit vault-permit)
      ?.  =(`u.w (~(get by permit-who) id))  ~
      `[id u.w p]
    ``noun+!>(l)
  ::
      [%x %vault %permit @ ~]
    =/  pm  (~(get by permits) i.t.t.t.path)
    ?~  pm  ``noun+!>(`(unit vault-permit)`~)
    =/  one=vault-permit
      [i.t.t.t.path (~(gut by permit-who) i.t.t.t.path *ship) u.pm]
    ``noun+!>(`(unit vault-permit)`[~ one])
  ::
      [%x %vault %deposits ~]
    =/  l=(list deposit-line)
      %+  turn  ~(tap by deposit-permits)
      |=  [id=@t p=deposit-permit]
      =/  d  (~(get by deposits) id)
      `deposit-line`[id ?~(d *ship who.u.d) p]
    ``noun+!>(l)
  ::
      [%x %vault %deposit @ ~]
    ``noun+!>(`(unit deposit-permit)`(~(get by deposit-permits) i.t.t.t.path))
  ::  §13 rule 31: the badges, public but for the EIN
      [%x %badges ~]
    =/  l=(list badge-view)
      %-  zing
      %+  turn  ~(tap by badges)
      |=  [app=@tas bs=(list badge)]
      (turn bs badge-seen)
    ``noun+!>(l)
  ::
      [%x %badge @ ~]
    =/  bs  (~(get ja badges) `@tas`i.t.t.path)
    ?~  bs  ``noun+!>(`(unit badge-view)`~)
    ``noun+!>(`(unit badge-view)`[~ (badge-seen i.bs)])
  ::
      [%x %badge @ %history ~]
    =/  bs  (~(get ja badges) `@tas`i.t.t.path)
    ``noun+!>(`(list badge-view)`(turn bs badge-seen))
  ::  §14 the re-deposit: its switch, its depth, and what is pending
      [%x %deposit %settings ~]  ``noun+!>((deposits-of state))
  ::
      [%x %deposit %pending ~]
    =/  l=(list deposit-status)
      %+  turn  ~(tap by deposits)
      |=  [id=@t d=[who=ship amt=@ud wallet=@ux when=@da]]
      `deposit-status`[id who.d amt.d wallet.d when.d]
    ``noun+!>(l)
  ::
      [%x %deposit %checking ~]  ``noun+!>(depositing)
      ::  red-team findings 12 and 18: the three contracts, and the top-ups
      [%x %contracts ~]
    ``noun+!>(`[vault=@ux deposit=@ux top-up=@ux]`[permit-contract deposit-contract top-up-contract])
      [%x %top-up %pending ~]
    ``noun+!>(`(list deposit-status)`(turn ~(tap by top-ups) |=([k=@t v=[who=ship amt=@ud wallet=@ux when=@da]] `deposit-status`[k v])))
      [%x %top-up %checking ~]  ``noun+!>(topping)
      [%x %top-up %permit @ ~]
    ``noun+!>(`(unit deposit-permit)`(~(get by top-up-permits) i.t.t.t.path))
  ::  §15 THE FLAG: every one recorded, newest first.  Each is a record
  ::  and nothing else -- the deposit it names was credited in full.
      [%x %deposit %flags ~]
    ``noun+!>(`(list flag)`flags)
  ::  §15 what one purchase was for, by its ledger key (app/id)
      [%x %sale @ ~]
    ``noun+!>(`(unit sale)`(~(get by sales) i.t.t.path))
  ::  §16 the limits, the switches and the notices
      [%x %guard ~]      ``noun+!>((guard-of state))
      [%x %notices ~]    ``noun+!>(`(list notice)`notices)
      [%x %answers ~]    ``noun+!>(answers)
  ::
      [%x %out @ ~]
    =/  w  (slaw %p i.t.t.path)
    ?~  w  [~ ~]
    ``noun+!>((view (~(gut by out) u.w 0)))
  ::  the whole withdrawal history, which never falls
      [%x %withdrew @ ~]
    =/  w  (slaw %p i.t.t.path)
    ?~  w  [~ ~]
    ``noun+!>((view (~(gut by withdrew) u.w 0)))
  ::
      [%x %reserve-check ~]
    =/  rv  (bal balances [%reserve ~])
    =/  rc=reserve-check
      [(view genesis-reserve) (view rv) lots-sold i3:(check state)]
    ``noun+!>(rc)
  ::
      [%x %journal @ ~]
    =/  n  (slaw %ud i.t.t.path)
    ?~  n  [~ ~]
    ``noun+!>(`(list entry)`(turn (scag u.n (bap:jon journal)) tail))
  ::
      [%x %allow ~]
    ``noun+!>(allow)
  ::  the wallets: every link, and which one each ship withdraws to
      [%x %links ~]     ``noun+!>(links)
      [%x %active ~]    ``noun+!>(active)
      [%x %active @ ~]
    =/  w  (slaw %p i.t.t.path)
    ?~  w  [~ ~]
    ``noun+!>(`(unit @ux)`(~(get by active) u.w))
  ::  the expiry checks in flight, and the node they are asked of
      [%x %checking ~]  ``noun+!>(checking)
      ::  §16 point 5: the token the ledger reconciles against, and the
      ::  custody wallets it is asking about right now
      [%x %reconcile ~]
    ``noun+!>(`reconcile-view`[token reconciling])
  ::
      ::  BOTH nodes, because one node is not a quorum (§16, item 5)
      [%x %rpc ~]       ``noun+!>(`[@t @t]`[rpc rpc2])
      ::  §17 the clock and its brake: how old an agreement may be, how
      ::  often the ledger asks, when it next asks, when each slot last
      ::  AGREED, and the address each slot is asked about
      ::  §19 why a ship is not admitted, in words it can read.  ~ means
      ::  it IS admitted.  /x/admit/claim/[ship] and /x/admit/app/[ship].
      [%x %admit @ @ ~]
    =/  what  i.t.t.path
    ?.  ?|(=(%claim what) =(%app what))  [~ ~]
    =/  w  (slaw %p i.t.t.t.path)
    ?~  w  [~ ~]
    =/  aw
      %:  admit-why
        ?:(=(%claim what) %claim %app)
        u.w
        (~(has in used) [%claim-airdrop (scot %p u.w)])
        (bal balances [%l2-reserved u.w])
      ==
    ``noun+!>(`(unit tape)`aw)
  ::
      [%x %clock ~]
    =/  cv=clock-view
      [reconcile-max reconcile-every next-tick reconciled custody-adr]
    ``noun+!>(cv)
  ::
      ::  §18 the hold and the second key, as a reader sees them
      [%x %hold ~]
    ``noun+!>(`hold-view`[hold withdraw-sig])
  ::
      ::  §27 what a person has halted, what still waits and until when,
      ::  and the timer
      [%x %halts ~]
    ``noun+!>(`(map @t halt)`halts)
      [%x %waiting ~]
    ``noun+!>(`[(unit @da) (list [until=@da id=@t])]`[next-sign (waiting withdrawals permits halts hold)])
  ::
      ::  §18 every withdrawal of this ship's that can still be called
      ::  off, newest first, each with the words and the action that call
      ::  it off.  A withdrawal whose hold has run out is NOT here: this
      ::  path answers what a ship can still do something about.
      [%x %notice @ ~]
    =/  who  (slaw %p i.t.t.path)
    ?~  who  ~
    :^  ~  ~  %noun
    !>  ^-  (list ship-notice)
    %+  sort
      %+  murn  ~(tap by withdrawals)
      |=  [id=@t w=withdrawal]
      ^-  (unit ship-notice)
      ?.  =(u.who who.w)  ~
      ?^  (cancel-why when.w hold now.bowl)  ~
      `(notice-of id who.w amt.w when.w hold)
    |=  [a=ship-notice b=ship-notice]
    (gth asked.a asked.b)
      ::  §16 item 5: the whole ledger in one noun, for the off-site backup.
      ::  The signer's secret key is blanked here and NOWHERE ELSE does it
      ::  leave the pier: a backup is a file that travels, so it must not
      ::  carry the key that signs money out.  Everything else is here --
      ::  balances, journal, vault, permits, flags, settings -- so a restore
      ::  needs nothing but this file and the key Mike keeps himself.
      [%x %backup ~]    ``noun+!>(`state-17`state(signer-key ~))
  ::  §26 one holder's buy-in in one app: the cap it named, what
  ::  settlements have taken and given since it moved in, and what a
  ::  settlement may still take.  An app reads this before it deals a
  ::  hand, so it never builds a settlement the ledger will refuse.
      [%x %buy-in @ @ ~]
    =/  who  (slaw %p i.t.t.t.path)
    ?~  who  ~
    =/  b  (~(gut by buy-ins) [`@tas`i.t.t.path u.who] *buy-in)
    ``noun+!>(`buy-in-view`[cap.b out.b in.b (buy-in-left b)])
  ::  §25 (rule 45) every panel open against one ship, with escrow's own
  ::  words.  A ship reads its own; the host may read any.  The panels
  ::  name only what is being asked OF that ship, so one ship learns
  ::  nothing of another's from here.
      [%x %confirm @ ~]
    =/  who  (slaw %p i.t.t.path)
    ?~  who  [~ ~]
    ?.  |(=(src.bowl our.bowl) =(src.bowl u.who))  [~ ~]
    ``noun+!>(`(list panel)`(panels-of state u.who))
  ==
::
::  §18 a ship subscribes to its own withdrawal notices, and to no other
::  ship's.  The host may listen to any, which is how a page on the host
::  shows a ship what is happening to its money.
::
++  on-watch
  |=  =path
  ^-  (quip card _this)
  ::  §24 an app's agent follows its own app's accounts, and nobody
  ::  else's: the allow-list is asked the same question ++act asks it, so
  ::  a subscription can see exactly what a settlement could change.
  ?:  ?=([%app @ ~] path)
    =/  app  `@tas`i.t.path
    ?.  |(=(src.bowl our.bowl) (~(has in (~(gut by allow) src.bowl ~)) [%app-agent app]))
      (refuse "{(scow %p src.bowl)} is not the agent of %{(trip app)}")
    :_  this
    :_  ~
    :*  %give  %fact
        ~
        noun+!>(`app-view`(app-view-of state app))
    ==
  ::  §25 (rule 45) a ship follows the panels opened against IT, and its
  ::  first fact is the list as it stands, so a ship that subscribes after
  ::  a panel was opened still sees it.  The same src check as a notice:
  ::  a ship's panels are the ship's own.
  ?:  ?=([%confirm @ ~] path)
    =/  who  (slaw %p i.t.path)
    ?~  who  (refuse "{<i.t.path>} is not a ship")
    ?.  |(=(src.bowl our.bowl) =(src.bowl u.who))
      (refuse "{(scow %p src.bowl)} may not read {(scow %p u.who)}'s panels")
    :_  this
    :_  ~
    :*  %give  %fact
        ~
        noun+!>(`(list panel)`(panels-of state u.who))
    ==
  ?.  ?=([%notice @ ~] path)  (on-watch:def path)
  =/  who  (slaw %p i.t.path)
  ?~  who  (refuse "{<i.t.path>} is not a ship")
  ?.  |(=(src.bowl our.bowl) =(src.bowl u.who))
    (refuse "{(scow %p src.bowl)} may not read {(scow %p u.who)}'s notices")
  `this
++  on-leave  on-leave:def
++  on-agent  on-agent:def
::  an expiry check's answer from Iris.  A response we cannot read leaves
::  the id in `checking` until check-retry has passed, so a node that
::  times out is asked again rather than jamming the withdrawal for ever.
::
++  on-arvo
  |=  [=wire =sign-arvo]
  ^-  (quip card _this)
  ::  §17 the reconcile clock woke up.  It asks the chain about every
  ::  custody slot it has ever been asked about, and re-arms itself --
  ::  it re-arms FIRST in the sense that nothing below can stop it, so a
  ::  node that is down or a token that is unset costs one quiet hour
  ::  and not the clock itself.
  ?:  ?=([%tick ~] wire)
    ?.  ?=([%behn %wake *] sign-arvo)
      (on-arvo:def wire sign-arvo)
    =/  new  ~(tick-start ledger bowl state)
    =/  cards  (reconcile-cards state new)
    =^  more  state  (tick-cards now.bowl new)
    [(weld cards more) this]
  ::  §27 a hold ran out.  Only the timer `next-sign` names may sweep:
  ::  one it no longer names was overtaken by an earlier one.
  ?:  ?=([%sign ~] wire)
    ?.  ?=([%behn %wake *] sign-arvo)
      (on-arvo:def wire sign-arvo)
    ?~  next-sign  `this
    ?:  (gth u.next-sign now.bowl)  `this
    =/  new  ~(sign-sweep ledger bowl state)
    =^  cards  new  (sign-cards now.bowl & new)
    [cards this(state new)]
  ?.  ?=([@ @ @ ~] wire)  (on-arvo:def wire sign-arvo)
  ?.  ?|  =(%expire i.wire)  =(%deposit i.wire)  =(%reconcile i.wire)
          =(%lot i.wire)  =(%top-up i.wire)  =(%spent i.wire)
      ==
    (on-arvo:def wire sign-arvo)
  ?.  ?|(=(%one i.t.t.wire) =(%two i.t.t.wire))
    (on-arvo:def wire sign-arvo)
  ?.  ?=([%iris %http-response *] sign-arvo)
    (on-arvo:def wire sign-arvo)
  =/  id  (slaw %t i.t.wire)
  ?~  id  `this
  =/  resp  client-response.sign-arvo
  ?.  ?=(%finished -.resp)  `this
  =/  body=@t
    ?~  full-file.resp  ''
    q.data.u.full-file.resp
  ::  §16 item 5: one node's answer is HALF an answer.  It is parked
  ::  under [kind id] until the other arrives; then the two must be the
  ::  same word, or the verdict is "we could not read it" -- which moves
  ::  nothing, anywhere, and leaves a notice for a person.
  =/  kind=@tas
    ?:  =(%deposit i.wire)    %deposit
    ?:  =(%reconcile i.wire)  %balance
    ?:  =(%lot i.wire)        %lot
    ?:  =(%top-up i.wire)     %top-up
    ?:  =(%spent i.wire)      %spent
    %expire
  ::  §29 an answer to a round that is over is nobody's answer
  ?:  &(=(%spent kind) !(~(has by answers) [kind u.id]))  `this
  =/  pair=[one=(unit (unit @ud)) two=(unit (unit @ud))]
    (~(gut by answers) [kind u.id] [~ ~])
  =/  word  (read-word body)
  =.  pair
    ?:  =(%one i.t.t.wire)  pair(one `word)
    pair(two `word)
  =/  both  (agreed pair)
  ?.  done.both
    =.  answers  (~(put by answers) [kind u.id] pair)
    `this
  =.  answers  (~(del by answers) [kind u.id])
  =/  split
    ?&  ?=(^ one.pair)
        ?=(^ two.pair)
        ?!(=(u.one.pair u.two.pair))
    ==
  =?  notices  split
    :_  notices
    :-  now.bowl
    (crip "THE TWO NODES DISAGREED about {(trip kind)} {(trip u.id)}: nothing moved")
  %-  %-  slog
      ?.  split  ~
      :_  ~
      :-  %leaf
      "%fhlo-escrow: MIKE: the two nodes disagreed about {(trip u.id)}; nothing moved"
  ?:  ?=(%deposit kind)
    =/  new  (~(deposited ledger bowl state) u.id ans.both)
    [(reconcile-cards state new) this(state new)]
  ?:  ?=(%balance kind)
    =/  new  (~(reconciled ledger bowl state) u.id ans.both)
    ::  §30 and a new reading of W1, if a credit was confirmed during this
    ::  one.  This one is over, so any entry left for it is a new one
    =/  was
      state(reconciling (~(del by reconciling) ?:(=('w1' u.id) %w1 %w2)))
    :_  this(state new)
    %+  weld  (reconcile-cards was new)
    ::  §29 two asks, one per node, for each permit W1's figure waits on
    ^-  (list card)
    ?.  =('w1' u.id)  ~
    %-  zing
    %+  turn  ~(round ledger bowl new)
    |=  [id=@t *]
    =/  pid  (chain-id new id)
    :~  (spent-card rpc.new permit-contract.new id pid %one)
        (spent-card rpc2.new permit-contract.new id pid %two)
    ==
  ?:  ?=(%spent kind)
    ::  both halves stay until the round is decided
    =.  answers  (~(put by answers) [kind u.id] pair)
    =/  new  ~(spent ledger bowl state)
    [(reconcile-cards state new) this(state new)]
  ?:  ?=(%lot kind)
    `this(state (~(collected ledger bowl state) u.id ans.both))
  ?:  ?=(%top-up kind)
    =/  new  (~(topped ledger bowl state) u.id ans.both)
    [(reconcile-cards state new) this(state new)]
  `this(state (~(expired ledger bowl state) u.id (used-of ans.both)))
++  on-fail   on-fail:def
--
