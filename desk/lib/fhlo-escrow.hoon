::  lib/fhlo-escrow: pure checks and pure crypto for app/fhlo-escrow, so they
::  can be tested without state or pokes (ted/escrow-lib-test, ted/permit-proof)
::
/-  *fhlo-escrow
::  ad: this desk's own airdrop lib, for the hex and JSON-RPC arms it
::  already has (selector derivation, hex-nibbles, parse-hex).  Our code,
::  tested in tests/lib/fhlo-airdrop against answers mainnet really sent.
::
/+  ad=fhlo-airdrop
|%
::  §6 %lot-pending: ~ if a lot for who may be recorded, else why not.
::  Reserve must cover every lot already pending plus this one; a ship
::  holds one unpaid lot at a time.  (The used-key check stays in the
::  agent: it needs the journal.)
::
++  lot-pending-why
  |=  [reserve=@ud pending=(map @ud ship) who=ship lot=@ud]
  ^-  (unit tape)
  =/  need=@ud  (mul +(~(wyt by pending)) lot)
  ?:  (lth reserve need)
    `"reserve below the pending lots plus one"
  ?:  (lien ~(val by pending) |=(w=ship =(w who)))
    `"{(scow %p who)} already has an unpaid lot"
  ~
::  rules 13-15: what a ship is.  A moon is %earl; its parent is the
::  planet sein:title names, which for a moon is fixed by its address.
::
++  is-moon    |=(w=ship ?=(%earl (clan:title w)))
++  is-comet   |=(w=ship ?=(%pawn (clan:title w)))
::  §9 GO-LIVE: the ONE build setting that says whether a ledger built
::  from this desk is a test ledger or the real one.  Mike, 13 December
::  2026: "at go-live, test mode is off."
::
::    ++go-live  `?`|     a TEST install.  ++on-init starts it with
::                        sandbox %.y, so %reset, %test-skew,
::                        %set-wallets and %set-withdrawal-signer are
::                        allowed and minting out of thin air is allowed.
::                        Every pier today, fake or not, is this.
::
::    ++go-live  `?`&     the GO-LIVE install.  ++on-init starts it with
::                        sandbox %.n, and from that moment NOTHING in
::                        the ledger can turn the sandbox back on: the
::                        flag is written in ++fresh and nowhere else, no
::                        poke sets it, and every state migration carries
::                        it through untouched.  The vault is the
::                        permanent record from then on.
::
::  Flipping this is a ONE-WAY door, and it is deliberately the whole
::  change: one word, in one file, with nothing else in the diff, so that
::  whoever reviews the go-live build can see it at a glance.  It belongs
::  with a NEW, EMPTY escrow and never with a restore into a live one
::  (Mike, same day).  A built ledger reports which it is at /x/status.
::
++  go-live  `?`|
::  ++sandbox-why: the gate every sandbox-only admin arm asks, so that
::  the refusal can be tested without a ship.  ~ means "allowed here".
::  With the sandbox off, these arms are refused for ever: there is no
::  key, no switch and no poke that re-opens them.
::
++  sandbox-why
  |=  [arm=@tas sb=?]
  ^-  (unit tape)
  ?:  sb  ~
  `:(weld "%" (trip arm) " is sandbox-only")
::  §6 the two sides of a receipt line are NOT the same test (rule 12,
::  amended by Mike on 12 December 2026).
::
::  ++payer-why: who may be charged.  A comet never: it has nothing and
::  can get nothing.  A moon MAY: it buys a service with what its planet
::  granted it and takes the signed receipt like anyone else.  Each
::  charge is its own receipt with its own id -- a subscription is a
::  string of purchases, and no arm in this ledger expresses a standing
::  authority to charge again.
::
++  payer-why
  |=  w=ship
  ^-  (unit tape)
  ?:  (is-comet w)  `"{(scow %p w)} is a comet"
  ~
::  ++payee-why: who may be paid.  A moon never SELLS a service (rule 15
::  stands on the selling side), and a comet is no vendor either.  So a
::  moon's tokens can leave it only as a purchase, a whole-balance move
::  into an app that gives it back, or its own withdrawal (rule 16).
::
++  payee-why
  |=  w=ship
  ^-  (unit tape)
  ?:  (is-comet w)  `"{(scow %p w)} is a comet"
  ?:  (is-moon w)
    `"{(scow %p w)} is a moon: a moon may buy a service but never sell one"
  ~
::  §24 AN APP SETTLES INSIDE ITSELF (Mike, 14 December 2026).  ~ if the
::  settlement may be applied, else the first reason it may not.
::
::  What it does NOT ask, and why each absence is deliberate:
::
::    * NO SIGNATURE.  A payout is not a purchase: there is no vendor, no
::      price and nothing sold, so a receipt-signature would be a
::      signature over a fiction.  What authorizes a settlement is the
::      poke of the app's listed agent, which ++act checks the same way
::      it checks every other arm of that agent's.
::    * NO VENDOR RULE.  ++payee-why forbids a moon from being paid,
::      because a moon may never SELL.  A moon may play (rule 12 as Mike
::      amended it on 12 December), and a moon that wins a hand is not
::      selling anything, so the winner here may be a moon.  A comet still
::      may not: a comet never had a balance to play with.
::    * NO LIMIT ON WHAT THE OUTCOME IS.  The kernel does not know what
::      the app's rules are and does not judge them.  Rule 12 says a
::      holder moves its balance in "to play under that app's rules, the
::      app giving back what is left".  This is the arm those rules settle
::      through, and the bound on it is not fairness, which the kernel
::      cannot see: it is that NOTHING LEAVES THE APP.  Every line is
::      [%app app _] to [%app app _], every fee is [%app app _] to
::      [%reserve ~], and ++legs-why refuses the rest.  A holder's way out
::      is %move-out, which the holder's own agent cannot refuse to honour
::      without answering for it, and which returns the WHOLE balance.
::
++  settle-why
  |=  $:  lines=(list [from=ship to=ship amt=@ud])
          fee=(list [who=ship amt=@ud])
      ==
  ^-  (unit tape)
  ::  the app has a listed agent by the time this is asked: ++act's role
  ::  gate refuses the poke unless the sender IS that agent, so there is
  ::  no ++app-listed check here to go stale.
  ::  §28 (Mike, 24 December 2026): a cover charge goes to the licensee's
  ::  own wallet, set in the game's code.  Escrow takes none.  The field
  ::  stays so that an app still sending one is told, and not misread.
  ?^  fee  `"escrow takes no cover charge: it goes to the licensee's own wallet"
  ?:  =(~ lines)  `"a settlement that moves nothing"
  =/  bad=(unit tape)
    |-  ^-  (unit tape)
    ?~  lines  ~
    ?:  =(0 amt.i.lines)  `"zero amount"
    ?:  =(from.i.lines to.i.lines)
      `"{(scow %p from.i.lines)} cannot settle with itself"
    =/  w  (payer-why from.i.lines)
    ?^  w  w
    ::  a winner may be a moon; see the note above
    ?:  (is-comet to.i.lines)  `"{(scow %p to.i.lines)} is a comet"
    $(lines t.lines)
  bad
::  §26 RED-TEAM FINDING 7: THE BUY-IN CAP (Mike, 17 December 2026).
::
::  A settlement moved whatever the app's listed agent said, so an app
::  that went wrong -- or was taken -- could drain every balance inside
::  it in one poke.  The player now names a cap on %move-in, and these
::  arms are the whole of what the kernel does with it.  Nothing else
::  about per-hand settlement changes: an app still settles inside
::  itself, as often as it likes, on its listed agent's poke.
::
::  ++buy-in-left: what a settlement may still take from a holder, net.
::
++  buy-in-left
  |=  b=buy-in
  ^-  @ud
  =/  room  (add in.b cap.b)
  ?:((gth out.b room) 0 (sub room out.b))
::
::  ++buy-in-add: a move in names a cap.  A second move in during the
::  same session ADDS its cap and never replaces the first, because a
::  player who could lower a cap while a hand was in play could set it
::  to what was already lost and have the losing settlement refused.
::
++  buy-in-add
  |=  [bi=(map [@tas ship] buy-in) app=@tas who=ship cap=@ud]
  ^-  (map [@tas ship] buy-in)
  =/  b  (~(gut by bi) [app who] *buy-in)
  (~(put by bi) [app who] b(cap (add cap.b cap)))
::
::  ++buy-in-end: the session is over when the balance moves out of
::  the app, and the next move in starts a new one from nothing.
::
++  buy-in-end
  |=  [bi=(map [@tas ship] buy-in) app=@tas who=ship]
  ^-  (map [@tas ship] buy-in)
  (~(del by bi) [app who])
::
::  ++buy-in-carry: %move-between ends the session in one app and
::  carries what was still allowed into the other, so the most a holder
::  can lose stays the most that holder agreed to.  No agent can make a
::  cap larger than the player set it by moving the balance about.
::
++  buy-in-carry
  |=  [bi=(map [@tas ship] buy-in) from=@tas to=@tas who=ship]
  ^-  (map [@tas ship] buy-in)
  =/  left  (buy-in-left (~(gut by bi) [from who] *buy-in))
  (buy-in-add (buy-in-end bi from who) to who left)
::
::  ++deny-kicks: red-team finding 14.  A ship whose role over an app is
::  taken away (%deny, or an %allow that leaves it out) kept its
::  subscription to /app/[app] and went on hearing every balance in the
::  app.  Every subscriber to an /app path that `allow` no longer names as
::  that app's agent -- and that is not this ship, which may always
::  listen -- is kicked, and ++on-watch refuses it if it comes back.
::  A subscriber on any other path is not this arm's business.
::
++  deny-kicks
  |=  [our=ship allow=(map ship (set role)) sup=(list [who=ship =path])]
  ^-  (list [who=ship =path])
  %+  skim  sup
  |=  [who=ship =path]
  ?.  ?=([%app @ ~] path)  |
  ?:  =(who our)  |
  !(~(has in (~(gut by allow) who ~)) [%app-agent `@tas`i.t.path])
::
::  ++buy-in-settle: the settlement's effect on every holder it names,
::  or the words that refuse it.  Each line counts out for its from and
::  in for its to; each fee counts out for its payer and in for the
::  house, the agent that sent the poke.  The totals are taken over the
::  WHOLE settlement before anything is judged, so the order of its
::  lines can never matter.  A holder with no entry has a cap of 0.
::
++  buy-in-settle
  |=  $:  bi=(map [@tas ship] buy-in)
          app=@tas
          house=ship
          lines=(list [from=ship to=ship amt=@ud])
          fee=(list [who=ship amt=@ud])
      ==
  ^-  (each (map [@tas ship] buy-in) tape)
  =/  legs=(list [from=ship to=ship amt=@ud])
    %+  weld  lines
    %+  turn  fee
    |=([who=ship amt=@ud] ^-([from=ship to=ship amt=@ud] [who house amt]))
  =/  acc=(map [@tas ship] buy-in)
    =/  l  legs
    |-  ^-  (map [@tas ship] buy-in)
    ?~  l  bi
    =/  f=buy-in  (~(gut by bi) [app from.i.l] *buy-in)
    =.  bi  (~(put by bi) [app from.i.l] f(out (add out.f amt.i.l)))
    =/  g=buy-in  (~(gut by bi) [app to.i.l] *buy-in)
    $(l t.l, bi (~(put by bi) [app to.i.l] g(in (add in.g amt.i.l))))
  ::  only the holders this settlement names can have moved
  ::  (a holder named twice is judged twice, the same way both times)
  =/  named=(list ship)
    %-  zing
    %+  turn  legs
    |=(l=[from=ship to=ship amt=@ud] `(list ship)`~[from.l to.l])
  =/  over=(list [w=ship b=buy-in])
    %+  murn  named
    |=  w=ship
    ^-  (unit [w=ship b=buy-in])
    =/  b=buy-in  (~(gut by acc) [app w] *buy-in)
    ?.((gth out.b (add in.b cap.b)) ~ `[w b])
  ?~  over  [%& acc]
  =/  w=ship    w.i.over
  =/  b=buy-in  b.i.over
  :-  %|
  ;:  weld
    "{(scow %p w)} capped what %{(trip app)} may settle out of its "
    "balance at {(a-co:co cap.b)} when it moved in; this settlement "
  "would take {(a-co:co (sub out.b in.b))} net"
  ==
::
::  rule 18: only L1 planets, stars and galaxies may bid, so a lot is
::  recorded for one of those and for nobody else.  %fhlo-auction checks
::  this before it pokes at all (++eligible, which also checks L1 and
::  past defaults); the ledger checks the rank again on its own side,
::  because a lot moves reserve FHLO and the ledger filters for itself.
::
++  bidder-why
  |=  w=ship
  ^-  (unit tape)
  =/  why=tape  "only L1 planets, stars and galaxies may bid"
  ?:  (is-comet w)  `"{(scow %p w)} is a comet: {why}"
  ?:  (is-moon w)  `"{(scow %p w)} is a moon: {why}"
  ~
::  rule 28: nothing is burned; FHLO enters only by airdrop or auction
::  and leaves only by withdrawal.  The airdrop and the auction move what
::  genesis already minted, so the ONLY legs that may bring FHLO in from
::  outside (from=~) are a confirmed top-off -- itself off until counsel
::  signs off (rule 25) -- and %test-skew, the sandbox's fault injector.
::  FHLO leaves custody only into %withdrawn, only by a confirmed
::  withdrawal, and %withdrawn is a sink: what has left never comes back,
::  so no later entry can re-spend a withdrawal.  Every other kind can
::  only shuffle FHLO that is already in custody, which is why I1 holds.
::
++  mints   |=(l=leg ?=(~ from.l))
++  exits   |=(l=leg ?=([%withdrawn ~] to.l))
++  unwithdraws
  |=  l=leg
  ^-  ?
  ?~  from.l  |
  ?=([%withdrawn ~] u.from.l)
::  ~ if these legs are allowed for this kind of entry, else why not
::
::  §14 amends the last of these, and only the last: FHLO that left
::  custody comes back under ONE kind, %deposit-confirm, which is written
::  only by the chain's own answer to a permit escrow signed.  Nothing is
::  minted by it -- the tokens are the ones this ledger paid out, and the
::  ship can put back no more than it took (++deposit-why) -- so rule 28
::  still holds: nothing enters but by airdrop or auction, and nothing
::  leaves but by withdrawal.
::
++  legs-why
  |=  [kind=@tas sandbox=? legs=(list leg)]
  ^-  (unit tape)
  =/  may-mint  ?|(=(%top-up kind) &(=(%test-skew kind) sandbox))
  ?:  &((lien legs mints) ?!(may-mint))
    `"{(trip kind)} may not bring FHLO in from outside"
  ?:  &((lien legs exits) ?!(=(%withdraw-confirm kind)))
    `"only a confirmed withdrawal takes FHLO out of custody"
  ?:  &((lien legs unwithdraws) ?!(=(%deposit-confirm kind)))
    `"FHLO that has left custody comes back only as a confirmed re-deposit"
  ~
::  §8 THE BALANCE ARITHMETIC.  Moved here from app/fhlo-escrow on 17
::  December 2026, unchanged, so that the ledger's all-or-nothing rule
::  can be judged with no pier: ++apply-legs IS that rule, and rule 45
::  asks for it to be shown.  The agent imports this lib with *, so its
::  call sites did not change.
::
++  bal
  |=  [b=(map account @ud) a=account]
  ^-  @ud
  (~(gut by b) a 0)
::  a zero balance is removed from the map
::
++  put-bal
  |=  [b=(map account @ud) a=account n=@ud]
  ^-  (map account @ud)
  ?:  =(0 n)  (~(del by b) a)
  (~(put by b) a n)
::  ALL LEGS OR NONE: ~ if any debit is short, and the caller that gets ~
::  (++commit) refuses the whole request, so there is no state in which
::  some of an entry's legs have landed.  The legs are applied in order
::  and a short debit anywhere answers ~ for all of them -- including a
::  short SECOND leg, which is the case worth testing.
::
++  apply-legs
  |=  [b=(map account @ud) legs=(list leg)]
  ^-  (unit (map account @ud))
  ?~  legs  `b
  =/  d=(unit (map account @ud))
    ?~  from.i.legs  `b
    =/  have  (bal b u.from.i.legs)
    ?:  (lth have amt.i.legs)  ~
    `(put-bal b u.from.i.legs (sub have amt.i.legs))
  ?~  d  ~
  %=  $
    legs  t.legs
    b     (put-bal u.d to.i.legs (add amt.i.legs (bal u.d to.i.legs)))
  ==
::
++  total
  |=  b=(map account @ud)
  ^-  @ud
  (roll ~(val by b) add)
::
::  THE ACTIVE WALLET (Mike, 13 December 2026).  A ship may link any
::  number of wallets; exactly one is active, and that is the only one a
::  permit ever pays.  ~ if a withdrawal may be paid, else why not.
::
++  wallet-why
  |=  [act=(unit @ux) who=ship]
  ^-  (unit tape)
  ?~  act
    `"{(scow %p who)} has no active wallet: no permit can be signed"
  ?:  =(0x0 u.act)
    `"{(scow %p who)}'s active wallet is the zero address"
  ~
::  THE STUCK WITHDRAWAL (Mike, 13 December 2026).  A pending withdrawal
::  expires, and expiry is a QUESTION PUT TO ETHEREUM, never an
::  assumption: did the vault ever pay this id?
::
::  ++expires-at: when the window runs out.  With a permit it is the
::  permit's own deadline -- the moment the vault itself stops honouring
::  it, so there is no gap in which both a refund and a payout are
::  possible.  With no permit (none was ever signed) it is the ask plus
::  the window, so a withdrawal cannot sit pending for ever either.
::
++  expires-at
  |=  [when=@da pm=(unit permit) window=@dr]
  ^-  @da
  ?~  pm  (add when window)
  (from-secs deadline.u.pm)
::
++  from-secs  |=(s=@ud `@da`(add ~1970.1.1 (mul s ~s1)))
::  ++refund-after: when an expiry may first be ASKED about (red-team
::  finding 3, 17 December 2026).  ++expires-at is the moment the vault
::  stops honouring a permit, and the ledger used to ask the chain the
::  instant its own clock passed it.  That is a race: the vault takes a
::  permit up to and INCLUDING its deadline second, by the block's own
::  timestamp, and a block stamped at the deadline can still be unmined,
::  unpropagated or reorganised when this ship's clock has moved on --
::  so "used[id] is false" read at that instant could be followed by a
::  payout, and the ledger would have refunded what the vault then paid.
::
::  Two things close it.  The question waits EXPIRE-GRACE past the
::  deadline, and it is asked of the chain's FINALIZED block (++used-body)
::  rather than its latest, so the answer is about state no reorg can
::  undo.  A withdrawal that never had a permit has nothing on chain that
::  could pay it, and keeps the plain window.
::
++  expire-grace  ~h1
++  refund-after
  |=  [when=@da pm=(unit permit) window=@dr]
  ^-  @da
  =/  out  (expires-at when pm window)
  ?~  pm  out
  (add out expire-grace)
::  ++expire-why: may this expiry be STARTED?  (It still returns nothing
::  by itself -- only the chain's answer does that.)
::
::  §16 TWO INDEPENDENT PROVIDERS (item 5, 13 December 2026).  The ledger
::  acts on what the chain says only when TWO nodes say the same thing.
::  One node is not a quorum, so with one node set nothing goes out at
::  all: a single provider that lies, or that is merely wrong, could
::  otherwise return a withdrawal or credit a deposit by itself.
::
++  nodes-why
  |=  [rpc=@t rpc2=@t]
  ^-  (unit tape)
  ?:  =('' rpc)
    `"no node is configured, so the chain cannot be checked and nothing moves"
  ?:  =('' rpc2)
    `"a second, independent node is not configured: two must agree before anything moves"
  ?:  =(rpc rpc2)
    `"both nodes are the same provider: two INDEPENDENT ones must agree"
  ~
::  ++agreed: the two answers, as one answer.  Both must have arrived and
::  both must be the same word; anything else is "we could not read it",
::  which moves nothing anywhere in this ledger.
::
++  agreed
  |=  [one=(unit (unit @ud)) two=(unit (unit @ud))]
  ^-  [done=? ans=(unit @ud)]
  ?~  one  [| ~]
  ?~  two  [| ~]
  ?.  =(u.one u.two)  [& ~]
  [& u.one]
::  §15 THE FLAG (Mike, 13 December 2026).  A deposit is never refused
::  for being large; what the ledger does is RECORD one when a ship's
::  re-deposits, marked to market at the last auction clearing price,
::  reach the threshold inside a rolling window.
::
::  ++usd-of: what an amount of FHLO was worth at the last clearing.
::  ~ if no auction has ever cleared and no price was set by hand: with
::  no price there is no mark to market, and the ledger says so rather
::  than guessing a number.  The arithmetic is exact: multiply first,
::  divide once, no floating anything.
::
++  usd-of
  |=  [amt=@ud mark=(unit clearing)]
  ^-  (unit @ud)
  ?~  mark  ~
  ?:  =(0 fhlo.u.mark)  ~
  `(div (mul amt paid.u.mark) fhlo.u.mark)
::  ++window-trim: one ship's deposits inside the window, oldest dropped
::
++  window-trim
  |=  [log=(list [when=@da amt=@ud]) now=@da span=@dr]
  ^-  (list [when=@da amt=@ud])
  %+  skim  log
  |=  [when=@da amt=@ud]
  ?:  (gth when now)  &
  (lte (sub now when) span)
::
++  window-sum
  |=  log=(list [when=@da amt=@ud])
  ^-  @ud
  (roll (turn log |=([* a=@ud] a)) add)
::  ++flag-now: is this ship's rolling window worth the threshold or
::  more?  The flag is recorded if it is; nothing is refused either way,
::  and with no price nothing is flagged, because nothing can be marked.
::
++  flag-now
  |=  [sum=@ud mark=(unit clearing) usd6=@ud]
  ^-  (unit @ud)
  ?:  =(0 usd6)  ~
  =/  v  (usd-of sum mark)
  ?~  v  ~
  ?.  (gte u.v usd6)  ~
  v
::  §16 THE CAPS (permit point 8): per permit, and per ship per day.  0 is
::  "no cap", which is how a fresh test ledger starts: a cap is a number
::  Mike sets, not one the kernel invents.
::
::  §32 THERE IS NO LIFETIME CAP (Mike, 27 December 2026: "There should be
::  no lifetime cap on withdrawals.").  What a ship has taken out before
::  never refuses a withdrawal, so nothing here is told that figure.
::
++  caps-why
  |=  $:  amt=@ud
          day=@ud                             ::  asked inside the window
          cap-permit=@ud
          cap-day=@ud
      ==
  ^-  (unit tape)
  ?:  &(?!(=(0 cap-permit)) (gth amt cap-permit))
    `"one permit may be for at most {(a-co:co cap-permit)}"
  ?:  &(?!(=(0 cap-day)) (gth (add day amt) cap-day))
    `"that ship may withdraw at most {(a-co:co cap-day)} in a day"
  ~
::
::  §16 THE LINK MESSAGE (permit points 3 and 11).  A wallet is linked
::  only after the wallet itself signs a message that NAMES the ship, the
::  purpose and an expiry.  It is plain text, not EIP-712: a person
::  signing it in a wallet can read every word of what they are agreeing
::  to, which is the point of the requirement.
::
++  link-text
  |=  [who=ship deadline=@ud]
  ^-  @t
  %-  crip
  ;:  weld
    "fhlo-link/1|"  (scow %p who)
    "|link this wallet to this ship for FHLO escrow withdrawals and re-deposits"
    "|expires:"  (a-co:co deadline)
  ==
::
++  link-digest
  |=  [who=ship deadline=@ud]
  ^-  @ux
  (eth-msg (link-text who deadline))
::
++  sign-link
  |=  [key=@ux who=ship deadline=@ud]
  ^-  link-sig
  =/  sg  (sign-digest key (link-digest who deadline))
  [deadline v.sg r.sg s.sg]
::  ++link-why: may this wallet be linked to this ship?  The zero
::  address never; an address on the no-link list never (the FHLO token
::  itself, the withdrawal vault, the deposit contract: a wallet nobody
::  holds the key to is a withdrawal nobody can ever receive); and while
::  the requirement is on, only with the wallet's own signature, over a
::  message naming that ship, still inside its expiry.
::
++  link-why
  |=  $:  wallet=@ux
          who=ship
          sig=(unit link-sig)
          need=?
          no-link=(set @ux)
          now=@da
      ==
  ^-  (unit tape)
  ?:  =(0x0 wallet)  `"the zero address is not a wallet"
  ?:  (~(has in no-link) wallet)
    `"{(scow %ux wallet)} is a contract address, not a wallet: nobody could receive from it"
  ?.  need  ~
  ?~  sig
    `"a wallet is linked only after it signs the link message naming {(scow %p who)}"
  ?:  (gth (secs now) deadline.u.sig)
    `"that link signature expired at {(a-co:co deadline.u.sig)}"
  =/  got  (sig-signer (link-digest who deadline.u.sig) [v.u.sig r.u.sig s.u.sig])
  ?~  got  `"the link signature is not a signature"
  ?.  =(wallet u.got)
    `"the link message was signed by {(scow %ux u.got)}, not by {(scow %ux wallet)}"
  ~
::  §16 THE SWITCH KEY (permit point 8, item 5).  Once an address is set,
::  every flip of a switch must be signed by THAT key -- not the signer's
::  and not the host's -- over a message naming the switch, the position
::  and an expiry, and each flip leaves a receipt in the vault.  With no
::  address set, the host's own poke is the authority, as it was.
::
::  §16 red-team finding 2 (17 December 2026): a SETTING is signed the
::  same way.  ++setting-text is the one message shape, and a switch flip
::  is the setting whose value is "on" or "off" -- so every switch
::  message reads exactly as it did.  The deadline is the last field and
::  is digits only, and `what` is a fixed name with no bar in it, so one
::  text can be read back into one (what, val, deadline) and no other.
::
++  setting-text
  |=  [what=@tas val=tape deadline=@ud]
  ^-  @t
  %-  crip
  ;:  weld
    "fhlo-switch/1|"  (trip what)
    "|"  val
    "|expires:"  (a-co:co deadline)
  ==
::
++  setting-digest
  |=  [what=@tas val=tape deadline=@ud]
  ^-  @ux
  (eth-msg (setting-text what val deadline))
::
++  sign-setting
  |=  [key=@ux what=@tas val=tape deadline=@ud]
  ^-  receipt-sig
  (sign-digest key (setting-digest what val deadline))
::
++  switch-text
  |=  [what=@tas on=? deadline=@ud]
  ^-  @t
  (setting-text what ?:(on "on" "off") deadline)
::
++  switch-digest
  |=  [what=@tas on=? deadline=@ud]
  ^-  @ux
  (setting-digest what ?:(on "on" "off") deadline)
::
++  sign-switch
  |=  [key=@ux what=@tas on=? deadline=@ud]
  ^-  receipt-sig
  (sign-digest key (switch-digest what on deadline))
::
++  switches
  ^~  ^-  (set @tas)
  %-  silt
  ^-  (list @tas)
  :~  %deposit  %top-up  %paused  %link-sig  %confirm-chain
      ::  §18 the wallet signature on a withdrawal is a switch too, so
      ::  once a switch key is set only that key can turn it off
      %withdraw-sig
  ==
::
++  switch-why
  |=  $:  what=@tas
          on=?
          deadline=@ud
          sig=(unit receipt-sig)
          adr=(unit @ux)
          now=@da
      ==
  ^-  (unit tape)
  ?.  (~(has in switches) what)
    `"there is no switch called %{(trip what)}"
  ?~  adr
    `"no switch key is set: set one before a signed flip means anything"
  ?~  sig
    `"a switch flip is signed by the switch key and by nothing else"
  ?:  (gth (secs now) deadline)
    `"that flip expired at {(a-co:co deadline)}"
  =/  got  (sig-signer (switch-digest what on deadline) u.sig)
  ?~  got  `"the flip's signature is not a signature"
  ?.  =(u.adr u.got)
    `"the flip was signed by {(scow %ux u.got)}, not by the switch key"
  ~
::  §16 red-team finding 2 (17 December 2026): THE SETTINGS THE SWITCH
::  KEY GUARDS.  Only the on/off switches used to need its signature, so
::  a host whose switch key was set could still point the ledger at nodes
::  of its own choosing (%set-rpc, %set-rpc-2) -- and the two-node rule
::  is the only thing between a lying node and a refund -- or loosen
::  every brake that is a number rather than a switch: the hold, the
::  caps, the reconcile brake, the confirmations, the permit domain and
::  window, the token reconciled against, the no-link list, and who
::  holds a role.  Each of those is now a SETTING: with a switch key set
::  it changes only by %signed, over ++setting-text naming the setting,
::  its value written out, and an expiry.  With no key set the host's own
::  poke is the authority, as it always was.
::
::  %deny is deliberately NOT here: taking a role away is the one move a
::  halted, compromised ledger must always still be able to make.  And
::  %set-switch-key is: with a key set, the key signs its own successor
::  (red-team finding 6), which is how a key is rotated at all.
::
::  ++setting-of renders each one's value ONE canonical way, so the text a
::  person signs and the text the kernel checks are the same bytes.
::
++  setting-of
  |=  a=admin
  ^-  (unit [what=@tas val=tape])
  ?+  -.a  ~
    %allow              `[-.a (trip (allow-key who.a roles.a 0))]
    %set-rpc            `[-.a (trip url.a)]
    %set-rpc-2          `[-.a (trip url.a)]
    %set-hold           `[-.a (scow %dr span.a)]
    %set-permit-window  `[-.a (scow %dr window.a)]
    %set-confirms       `[-.a (a-co:co blocks.a)]
    %set-token          `[-.a (scow %ux adr.a)]
    %set-auction-contract  `[-.a (scow %ux adr.a)]
    %set-deposit-contract  `[-.a (scow %ux adr.a)]
    %set-top-up-contract   `[-.a (scow %ux adr.a)]
    %set-permit-domain  `[-.a "{(a-co:co chain.a)}/{(scow %ux contract.a)}"]
    %set-caps           `[-.a "{(a-co:co per.a)}/{(a-co:co day.a)}"]
    %set-reconcile      `[-.a "{(scow %dr max.a)}/{(scow %dr every.a)}"]
    %set-switch-key     `[-.a ?~(adr.a "none" (scow %ux u.adr.a))]
  ::
      %set-no-link
    :+  ~  -.a
    %+  roll  (sort ~(tap in addrs.a) lth)
    |=  [x=@ux t=tape]
    ?~(t (scow %ux x) :(weld t "," (scow %ux x)))
  ==
::
::  ++setting-why: may this signed setting be applied?  The same checks as
::  ++switch-why, over the setting's own text.
::
++  setting-why
  |=  $:  a=admin
          deadline=@ud
          sig=(unit receipt-sig)
          adr=(unit @ux)
          now=@da
      ==
  ^-  (unit tape)
  =/  st  (setting-of a)
  ?~  st
    `"%{(trip -.a)} is not a setting the switch key signs"
  ?~  adr
    `"no switch key is set: the host's own poke sets %{(trip -.a)}"
  ?~  sig
    `"a setting is signed by the switch key and by nothing else"
  ?:  (gth (secs now) deadline)
    `"that setting expired at {(a-co:co deadline)}"
  =/  got  (sig-signer (setting-digest what.u.st val.u.st deadline) u.sig)
  ?~  got  `"the setting's signature is not a signature"
  ?.  =(u.adr u.got)
    `"the setting was signed by {(scow %ux u.got)}, not by the switch key"
  ~
::
++  expire-why
  |=  $:  have=(unit withdrawal)
          pm=(unit permit)
          started=(unit @da)                  ::  a check already in flight
          rpc=@t
          rpc2=@t
          window=@dr
          retry=@dr
          now=@da
      ==
  ^-  (unit tape)
  ?~  have  `"no withdrawal is pending under that id"
  =/  nw  (nodes-why rpc rpc2)
  ?^  nw  nw
  =/  out  (refund-after when.u.have pm window)
  ?.  (gth now out)
    `"the permit is still live until {<out>}: nothing expires early"
  ?^  started
    ?.  (gth now (add u.started retry))
      `"a check for that id is already in flight"
    ~
  ~
::  ++expire-verdict: what the chain's answer means.  ~ is "we could not
::  read it", and that returns NOTHING -- a failed read must never pass
::  for an unspent permit.  %.n (used[id] false) is the only answer that
::  sends the tokens back; %.y means the vault paid, so the ledger books
::  them out of custody where the chain already has them.
::
++  expire-verdict
  |=  ans=(unit ?)
  ^-  ?(%refund %book %nothing)
  ?~  ans      %nothing
  ?:  u.ans    %book
  %refund
::  the vault's used(bytes32) mapping, read by eth_call.  The selector is
::  pinned and also derived, and a test holds the two against each other
::  (as tests/lib/fhlo-airdrop does for getOwner).
::
++  used-selector  ^~(`@ux`0xb07c.411f)
++  derive-used    ^~((derive-selector:ad 'used(bytes32)'))
::
++  used-call
  |=  id=@ux
  ^-  tape
  :(weld "0x" (hex-nibbles:ad 8 used-selector) (hex-nibbles:ad 64 id))
::
++  used-body
  |=  [contract=@ux id=@ux]
  ^-  @t
  %-  crip
  ;:  weld
    ob:ad
    "\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"eth_call\",\"params\":["
    ob:ad
    "\"to\":\""
    (trip (addr-text contract))
    "\",\"data\":\""
    (used-call id)
    ::  red-team finding 3: the FINALIZED block, never the latest.  A
    ::  refund is the one answer that cannot be taken back, so it is
    ::  only ever given on state no reorganisation can undo.
    "\"},\"finalized\"]}"
  ==
::
++  addr-text  |=(x=@ux `@t`(crip (weld "0x" (hex-nibbles:ad 40 x))))
::  red-team finding 10 (18 December 2026): the auction payment
::  contract's own record, collected(uint256), read on the LATEST block.
::  Not the finalized one, as used() is: fhlo-collect sends %lot-paid
::  once the tx has its confirmations, minutes before finality, and the
::  ledger does not ask again by itself -- a finalized read would refuse
::  every honest payment.  The depth is the relay's confirmations, as it
::  was; what this adds is two independent nodes saying the contract
::  itself holds the payment.  Selector: keccak-256("collected(uint256)").
::
++  collected-selector  ^~(`@ux`0x77e8.40ed)
++  collected-call
  |=  auction=@ud
  ^-  tape
  :(weld "0x" (hex-nibbles:ad 8 collected-selector) (hex-nibbles:ad 64 auction))
++  collected-body
  |=  [contract=@ux auction=@ud]
  ^-  @t
  %-  crip
  ;:  weld
    ob:ad
    "\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"eth_call\",\"params\":["
    ob:ad
    "\"to\":\""
    (trip (addr-text contract))
    "\",\"data\":\""
    (collected-call auction)
    "\"},\"latest\"]}"
  ==
::  ++lot-paid-why: may %lot-paid go on, and how?  ~ with %now: credit at
::  once (a sandbox with no contract set, as before finding 10).  ~ with
::  %ask: ask both nodes.  A tape: refuse.  Outside the sandbox an unset
::  contract is a refusal, never a credit on the relay's word.
::
++  lot-paid-why
  |=  $:  sandbox=?
          contract=@ux
          started=(unit @da)
          rpc=@t
          rpc2=@t
          retry=@dr
          now=@da
      ==
  ^-  (each ?(%now %ask) tape)
  ?:  =(0x0 contract)
    ?:  sandbox  [%& %now]
    :-  %|
    %+  weld  "no auction contract is set: a lot is paid only when both "
    "nodes read it as collected there (%set-auction-contract)"
  =/  why  (check-why & started rpc rpc2 retry now)
  ?^  why  [%| u.why]
  [%& %ask]
::  ++read-used: the vault's answer to used(id).  ~ unless it is exactly
::  32 bytes of 0 or of 1: an error, a short answer, a missing result or
::  any other number is not an answer, and the caller returns nothing.
::
++  read-used  |=(body=@t `(unit ?)`(used-of (read-word body)))
::  the EIP-712 withdrawal permit (permit-SPEC.md, Mike, 2026-12-08)
::
::    Built with urbit's own keccak-256 and secp256k1, out of zuse.  The same
::    digest is rebuilt two more times, by hand, and all three must agree:
::    contracts/FhloWithdrawal.sol (OpenZeppelin EIP712 + ECDSA) is what pays
::    it out, and tools/permit_check.py is a pure-Python ruler that needs
::    neither a ship nor a chain.
::
::    Byte order, once, for all of it: an octs is [length atom] whose LOWEST
::    byte is the message's FIRST byte, and ++can at bloq 3 lays its list out
::    in message order.  So every 32-byte EIP-712 word is big-endian on the
::    wire, which is (rev 3 32 n) as an atom.  keccak-256 returns the digest
::    as a number, which is already the hex you read.
::
::  the order of the secp256k1 group, written out rather than reached for
::  inside zuse: the same constant tools/permit_check.py and ECDSA.sol hold
::
++  curve-order
  ^-  @ux
  0xffff.ffff.ffff.ffff.ffff.ffff.ffff.fffe.
  baae.dce6.af48.a03b.bfd2.5e8c.d036.4141
::
++  kec   |=(=octs `@ux`(keccak-256:keccak:crypto octs))
++  wrd   |=(n=@ `[@ud @]`[32 (rev 3 32 n)])
++  ktxt  |=(t=@t (kec (as-octs:mimes:html t)))
::  ++eth-msg: the EIP-191 personal_sign hash of a text, which is what a
::  wallet's "Sign message" actually signs (red-team finding 5, 17
::  December 2026).  The wallet checks -- the link, the withdrawal and
::  the switch key -- used to be over keccak(text) alone, and a wallet
::  can only produce a signature over a bare 32-byte hash through
::  eth_sign, the BLIND signing MetaMask refuses by default and warns
::  against when it does not.  A player could not sign the very message
::  the kernel was asking for.  Over this hash the wallet shows the words
::  and signs them, which is the point of plain-text messages.  The
::  receipts and the purchase are signed by the LEDGER's own key and are
::  not wallet checks, so they keep ++ktxt.  The prefix is the one
::  lib/fhlo-auction's ++personal-hash uses for wallet links.
::
++  eth-msg
  |=  t=@t
  ^-  @ux
  =/  len  (met 3 t)
  =/  lt=@t  (crip (a-co:co len))
  =/  lb  (met 3 lt)
  %-  kec
  :-  (add 26 (add lb len))
  (can 3 ~[[26 '\19Ethereum Signed Message:\0a'] [lb lt] [len t]])
::  keccak256("Withdraw(address to,uint256 amount,bytes32 id,uint256 deadline)")
::
++  withdraw-typehash
  ^~  (ktxt 'Withdraw(address to,uint256 amount,bytes32 id,uint256 deadline)')
::
++  domain-typehash
  ^~  %-  ktxt
      %^  cat  3
        'EIP712Domain(string name,string version,uint256 chainId,'
      'address verifyingContract)'
::  EIP712("Fhloston Withdrawal","1"), bound to a chain and a vault address
::
++  domain-separator
  |=  [chain=@ud contract=@ux]
  ^-  @ux
  (domain-separator-in withdrawal-name chain contract)
::  red-team finding 12 (18 December 2026): each contract the ledger signs
::  for has its OWN EIP-712 name, so a permit for one is never a permit for
::  another even before the verifying address is compared
::
++  withdrawal-name  'Fhloston Withdrawal'
++  deposit-name     'Fhloston Deposit'
++  top-up-name      'Fhloston Top-Up'
::
++  domain-separator-in
  |=  [name=@t chain=@ud contract=@ux]
  ^-  @ux
  %-  kec
  :-  160
  %+  can  3
  :~  (wrd domain-typehash)
      (wrd (ktxt name))
      (wrd (ktxt '1'))
      (wrd chain)
      (wrd contract)
  ==
::
::  both permits have the same four fields under different typehashes --
::  Withdraw(to,…) and Deposit(from,…) -- so one arm hashes either
::
++  struct-hash-of
  |=  [th=@ux addr=@ux amt=@ud id=@ux deadline=@ud]
  ^-  @ux
  %-  kec
  :-  160
  %+  can  3
  :~  (wrd th)
      (wrd addr)
      (wrd amt)
      (wrd id)
      (wrd deadline)
  ==
::
++  struct-hash
  |=  [to=@ux amt=@ud id=@ux deadline=@ud]
  (struct-hash-of withdraw-typehash to amt id deadline)
::  "\x19\x01" || domainSeparator || hashStruct, as EIP-712 fixes it
::
++  digest-of
  |=  [th=@ux chain=@ud contract=@ux addr=@ux amt=@ud id=@ux deadline=@ud]
  ^-  @ux
  (digest-in withdrawal-name th chain contract addr amt id deadline)
::  the same, under a named domain (finding 12)
::
++  digest-in
  |=  [name=@t th=@ux chain=@ud contract=@ux addr=@ux amt=@ud id=@ux deadline=@ud]
  ^-  @ux
  %-  kec
  :-  66
  %+  can  3
  :~  [2 (rev 3 2 0x1901)]
      (wrd (domain-separator-in name chain contract))
      (wrd (struct-hash-of th addr amt id deadline))
  ==
::
++  permit-digest
  |=  [chain=@ud contract=@ux to=@ux amt=@ud id=@ux deadline=@ud]
  (digest-of withdraw-typehash chain contract to amt id deadline)
::  the ledger's id is a cord of any length; the contract's is 32 bytes, so
::  the contract sees keccak-256 of the cord.  That keeps used[id] on chain
::  one-to-one with the ledger's own ids, which are already unique across
::  everywhere in the ledger.
::
++  permit-id  |=(id=@t (ktxt id))
::  unix seconds, which is what the EIP-712 deadline and block.timestamp are
::
++  secs  |=(now=@da `@ud`(div (sub now ~1970.1.1) ~s1))
::
++  deadline-of
  |=  [now=@da window=@dr]
  ^-  @ud
  (secs (add now window))
::  the address a secret key derives: the last 20 bytes of keccak-256 over the
::  64-byte uncompressed public key (as lib/fhlo-auction recovers one)
::
++  key-address
  |=  key=@ux
  ^-  @ux
  =,  secp256k1:secp:crypto
  (end [3 20] (kec 64 (rev 3 64 (serialize-point (priv-to-pub key)))))
::  sign one permit.  zuse normalises s into the low half of the order and
::  gives v as a recovery id, so 27 + v is what the contract takes; the
::  assertion catches the (astronomically unlikely) x >= n case, which would
::  need a v of 29 or 30 and is not a permit anything would accept.
::
++  sign-permit
  |=  [key=@ux chain=@ud contract=@ux to=@ux amt=@ud id=@t deadline=@ud]
  ^-  permit
  =/  hid  (permit-id id)
  =/  dig  (permit-digest chain contract to amt hid deadline)
  ::  zuse types the hash it signs as @uvI; it is the same 32 bytes
  =+  (ecdsa-raw-sign:secp256k1:secp:crypto `@uvI`dig key)
  ?>  (lte v 1)
  [to amt hid deadline dig (add 27 v) r s]
::  the address that signed a permit, from the permit alone: the same
::  recovery FhloWithdrawal.sol does with ECDSA.recover, and the same
::  tools/permit_check.py does in Python.  ~ if the signature is not
::  canonical (a v outside 27/28, a high s, or no point at r at all).
::
++  permit-signer
  |=  p=permit
  ^-  (unit @ux)
  (sig-signer digest.p [v.p r.p s.p])
::  the same recovery for a re-deposit permit
::
++  deposit-signer
  |=  p=deposit-permit
  ^-  (unit @ux)
  (sig-signer digest.p [v.p r.p s.p])
::  ++sig-signer: the address behind one signature over one digest.  ~ if
::  the signature is not canonical (a v outside 27/28, a zero or
::  out-of-range r or s, a high s, or no point at r at all).  This is what
::  FhloWithdrawal.sol's ECDSA.recover does and what tools/permit_check.py
::  does in Python; every signature this ledger checks goes through it.
::
++  sig-signer
  |=  [dig=@ux sg=receipt-sig]
  ^-  (unit @ux)
  ?.  ?|(=(27 v.sg) =(28 v.sg))  ~
  =/  ord  curve-order
  ?:  |(=(0 r.sg) (gte r.sg ord))  ~
  ?:  |(=(0 s.sg) (gte s.sg ord))  ~
  ::  EIP-2: only the low half of the order, as ECDSA.sol insists
  ?:  (gte (mul 2 s.sg) ord)  ~
  =/  res
    %-  mule
    |.
    =,  secp256k1:secp:crypto
    =/  pub  (serialize-point (ecdsa-raw-recover dig (sub v.sg 27) r.sg s.sg))
    `@ux`(end [3 20] (kec 64 (rev 3 64 pub)))
  ?:  ?=(%| -.res)  ~
  `p.res
::  ++sign-digest: one signature over one digest, normalised as zuse
::  normalises a permit's: s in the low half of the order, v as 27 or 28.
::
::  §12 THE PERMANENT RECEIPT VAULT (rule 15: "every movement gets a
::  signed receipt").  A receipt is built from the entry the ledger is
::  about to write and from nothing else, so it can be rebuilt and
::  re-checked by anyone, in any language, with no ship and no chain.
::
::  ++account-text: an account in one word, the same vocabulary the
::  /x/balance scry path uses, so a receipt reads like the ledger.
::
++  account-text
  |=  a=account
  ^-  tape
  ?-  -.a
    %airdrop-pool        "airdrop-pool"
    %reserve             "reserve"
    %llc                 "llc"
    %withdrawn           "withdrawn"
    %l2-reserved         (weld "l2-reserved/" (scow %p who.a))
    %player              (weld "player/" (scow %p who.a))
    %withdrawal-pending  (weld "withdrawal-pending/" (scow %p who.a))
    %unmatched           (weld "unmatched/" (scow %ux wallet.a))
    %app                 :(weld "app/" (trip app.a) "/" (scow %p who.a))
  ==
::
++  leg-text
  |=  l=leg
  ^-  tape
  ;:  weld
    ?~(from.l "~" (account-text u.from.l))
    "->"
    (account-text to.l)
    ":"
    (a-co:co amt.l)
  ==
::
++  legs-text
  |=  legs=(list leg)
  ^-  tape
  ?~  legs  ""
  ?~  t.legs  (leg-text i.legs)
  :(weld (leg-text i.legs) ";" $(legs t.legs))
::  ++leg-app: the app the legs name, or '' if they name none.  Every
::  movement inside an app has an %app account on one side or the other,
::  so this is how a receipt knows which app it belongs to without the
::  action being passed down into ++commit.
::
++  leg-app
  |=  legs=(list leg)
  ^-  @tas
  ?~  legs  %$
  =/  a=@tas
    ?:  ?=([%app *] to.i.legs)  app.to.i.legs
    ?:  ?=([~ [%app *]] from.i.legs)  app.u.from.i.legs
    %$
  ?.  =(%$ a)  a
  $(legs t.legs)
::  ++legs-ships: every ship the legs name, once each, so the vault can
::  be asked for everything of one holder's
::
++  legs-ships
  |=  legs=(list leg)
  ^-  (list ship)
  =|  out=(set ship)
  |-  ^-  (list ship)
  ?~  legs  ~(tap in out)
  =/  one
    |=  [a=account st=(set ship)]
    ^-  (set ship)
    ?+  -.a  st
      ?(%player %l2-reserved %withdrawal-pending)  (~(put in st) who.a)
      %app                                         (~(put in st) who.a)
    ==
  =.  out  (one to.i.legs out)
  =.  out  ?~(from.i.legs out (one u.from.i.legs out))
  $(legs t.legs)
::  ++key-id: the caller's own id inside an idempotency key.  A receipt's
::  key is 'app/id' (one id may be used once per app); every other kind's
::  key is the id itself.
::
++  key-id
  |=  [app=@tas key=@t]
  ^-  @t
  ?:  =(%$ app)  key
  =/  pre=tape  (weld (trip app) "/")
  =/  txt=tape  (trip key)
  ?.  =(pre (scag (lent pre) txt))  key
  (crip (slag (lent pre) txt))
::  ++receipt-text: the canonical text of a receipt.  Version 1; the
::  fields in the order the receipt holds them, separated by '|', the legs
::  by ';'.  Whatever reads it must read it exactly like this.
::
++  receipt-text
  |=  [seq=@ud when=@da src=ship kind=@tas key=@t id=@t app=@tas legs=(list leg)]
  ^-  @t
  %-  crip
  ;:  weld
    "fhlo-receipt/1|"  (a-co:co seq)
    "|"  (scow %da when)
    "|"  (scow %p src)
    "|"  (trip kind)
    "|"  (trip key)
    "|"  (trip id)
    "|"  (trip app)
    "|"  (legs-text legs)
  ==
::
++  receipt-digest
  |=  [seq=@ud when=@da src=ship kind=@tas key=@t id=@t app=@tas legs=(list leg)]
  ^-  @ux
  (ktxt (receipt-text seq when src kind key id app legs))
::  ++make-receipt: the vault's record of one entry's legs.  With a signer
::  key the ledger signs the digest; with none -- every pier today -- the
::  digest still stands on its own and the entry is still the listed
::  agent's signed instruction (rule 10).
::
++  make-receipt
  |=  $:  seq=@ud
          when=@da
          src=ship
          kind=@tas
          key=@t
          legs=(list leg)
          signer=(unit @ux)
      ==
  ^-  receipt
  =/  app  (leg-app legs)
  =/  id   (key-id app key)
  =/  dig  (receipt-digest seq when src kind key id app legs)
  :*  seq  when  src  kind  key  id  app  legs  dig
      ?~(signer ~ `(sign-digest u.signer dig))
  ==
::  ++receipt-ok: does a receipt prove itself?  The digest must be the
::  one its own fields give, and a signature, if it carries one, must
::  recover the address given.
::
++  receipt-ok
  |=  [r=receipt signer=(unit @ux)]
  ^-  ?
  ?.  =(digest.r (receipt-digest seq.r when.r src.r kind.r key.r id.r app.r legs.r))
    |
  ?~  sig.r  ?=(~ signer)
  ?~  signer  |
  =(signer (sig-signer digest.r u.sig.r))
::  ++vault-find: the vault searched rather than scanned by hand.  A
::  kind or an app of '' means "any", and who=~ means "any ship".
::
++  vault-find
  |=  [rs=(list receipt) kind=@tas app=@tas who=(unit ship)]
  ^-  (list receipt)
  %+  skim  rs
  |=  r=receipt
  ?&  ?|(=(%$ kind) =(kind kind.r))
      ?|(=(%$ app) =(app app.r))
      ?|  ?=(~ who)
          (lien (legs-ships legs.r) |=(w=ship =(w u.who)))
      ==
  ==
::  §12 RULE 15's PURCHASE (Mike, 13 December 2026): a moon's payment to
::  a vendor inside an app counts as a purchase only if the VENDOR issues
::  the signed receipt through escrow.  The vendor signs the purchase
::  itself -- app, id, buyer, vendor, amount -- before any entry exists,
::  with the wallet it has active; escrow checks the recovery and holds
::  no power of its own, exactly as it does for a withdrawal permit and a
::  confirmed USDC lock.
::
++  purchase-text
  |=  [app=@tas id=@t buyer=ship vendor=ship amt=@ud what=sale]
  ^-  @t
  %-  crip
  ;:  weld
    "fhlo-purchase/2|"  (trip app)
    "|"  (trip id)
    "|"  (scow %p buyer)
    "|"  (scow %p vendor)
    "|"  (a-co:co amt)
    "|"  (trip what)
  ==
::
++  purchase-digest
  |=  [app=@tas id=@t buyer=ship vendor=ship amt=@ud what=sale]
  ^-  @ux
  (ktxt (purchase-text app id buyer vendor amt what))
::  ~ if these lines may be applied as a receipt, else why not.  A line
::  paid by a moon needs the vendor's signature; a receipt that offers a
::  signature is always checked, whoever is paying.  A moon's purchase is
::  a receipt of ONE line, because rule 12 makes every charge a separate
::  purchase with its own receipt -- so there is never a question of
::  which line a signature covers.
::
++  purchase-why
  |=  $:  app=@tas
          id=@t
          lines=(list [from=ship to=ship amt=@ud])
          sig=(unit receipt-sig)
          what=sale
          active=(map ship @ux)
      ==
  ^-  (unit tape)
  ?.  ?=([^ ~] lines)
    :-  ~
    %+  weld  "a purchase is a receipt of ONE line, signed by the vendor: "
    "each charge is its own purchase with its own id (rules 12, 15)"
  =/  l  i.lines
  ?~  sig
    :-  ~
    %+  weld  "{(scow %p from.l)}'s payment to {(scow %p to.l)} is a "
    %+  weld  "ship-to-ship movement, which escrow aids only as a purchase "
    "from a vendor: the vendor must sign the receipt (rule 15)"
  =/  act  (~(get by active) to.l)
  ?~  act
    `"{(scow %p to.l)} has no active wallet, so it cannot sign a receipt"
  =/  got  (sig-signer (purchase-digest app id from.l to.l amt.l what) u.sig)
  ?~  got
    `"the vendor signature on {(trip id)} is not a signature"
  ?.  =(u.act u.got)
    `"{(trip id)} is not signed by {(scow %p to.l)}'s active wallet"
  ~
::  §20 A MOVE INTO AN APP IS THE PLAYER'S OWN POKE (Mike, 14
::  December 2026).  The threat review's first finding was that a listed
::  app agent moved any player's WHOLE balance on its own word, so the
::  blast radius of one dishonest app was every balance in escrow.  The
::  first answer was a wallet signature over the move; this is the
::  second, and it replaces it.
::
::  A ship that poked this agent is authenticated by Urbit itself --
::  src.bowl is not something the sender chooses -- so the player's own
::  poke IS the authorization, and nothing needs signing.  That buys one
::  thing a signature could not: A SHIP WITH NO WALLET CAN PLAY.  The
::  wallet is asked for where it is genuinely needed, which is a
::  withdrawal: money leaving custody has to have somewhere to go, and
::  the ship that is paid has to have said so with a key.
::
::    ++move-src-text  what a ship hears when it asks for a balance that
::                     is not its own
::    ++no-app-text    and when it asks to move into an app no agent is
::                     listed for, which would put its balance somewhere
::                     only a %move-out could reach and nobody could send
::    ++app-listed     is there any listed agent for this app at all
::
++  move-src-text
  |=  [src=ship who=ship]
  ^-  tape
  %+  weld  "A balance moves into an app only on the poke of the ship "
  %+  weld  "whose balance it is.  {(scow %p src)} cannot move "
  %+  weld  "{(scow %p who)}'s: that move has to come from "
  "{(scow %p who)} itself (rule 27, Mike 14 December 2026)."
::
++  no-app-text
  |=  app=@tas
  ^-  tape
  %+  weld  "No agent is listed for %{(trip app)}, so a balance moved "
  %+  weld  "into it could not be moved on or given back.  An app takes "
  "money only once its agent is on the allow-list (rule 11)."
::
++  app-listed
  |=  [allow=(map ship (set role)) app=@tas]
  ^-  ?
  %+  lien  ~(val by allow)
  |=(rs=(set role) (~(has in rs) [%app-agent app]))
::  ++move-in-why: ~ if this move may be applied.  The poke's sender and
::  the player it names must be the same ship, and the app must have an
::  agent that can move the balance back out again.
::
++  move-in-why
  |=  [src=ship app=@tas who=ship listed=?]
  ^-  (unit tape)
  ?.  =(src who)  `(move-src-text src who)
  ?.  listed      `(no-app-text app)
  ~
::  §18 (Mike, 14 December 2026) THE SECOND KEY ON A WITHDRAWAL.
::
::  A withdrawal used to need the ship's request and nothing else: a ship
::  whose Urbit was taken could be drained by whoever held it.  Now it
::  needs TWO keys -- the ship's request, and a signature from the wallet
::  that ship linked, over what is leaving, where it is going and when
::  the authorization dies.  Neither key alone moves anything.
::
::  The destination is in the signed text on purpose.  The permit pays
::  the ACTIVE wallet, so a ship that signs for one address and relinks
::  to another has signed for an address the permit will not pay, and
::  the signature stops matching.  That is the point: the signature is
::  over the whole instruction, not just the amount.
::
++  withdraw-text
  |=  [id=@t who=ship amt=@ud to=@ux deadline=@ud]
  ^-  @t
  %-  crip
  ;:  weld
    "fhlo-withdraw/1|"  (trip id)
    "|"  (scow %p who)
    "|"  (a-co:co amt)
    "|to:"  (scow %ux to)
    "|expires:"  (a-co:co deadline)
  ==
::
++  withdraw-digest
  |=  [id=@t who=ship amt=@ud to=@ux deadline=@ud]
  ^-  @ux
  (eth-msg (withdraw-text id who amt to deadline))
::
++  sign-withdraw
  |=  [key=@ux id=@t who=ship amt=@ud to=@ux deadline=@ud]
  ^-  receipt-sig
  (sign-digest key (withdraw-digest id who amt to deadline))
::  the ledger's key for one authorized withdrawal, recorded in `used` so
::  one signature cannot start two withdrawals
::
++  withdraw-key
  |=  [id=@t who=ship amt=@ud to=@ux deadline=@ud]
  ^-  @t
  %-  crip
  ;:  weld
    (trip id)  "/"  (scow %p who)
    "/"  (a-co:co amt)
    "/"  (scow %ux to)
    "/"  (a-co:co deadline)
  ==
::  ++withdraw-why: ~ if this request may be taken.  With the requirement
::  off (%set-withdraw-sig) nothing is asked for and the behaviour is what
::  it always was.  The wallet is checked BEFORE the signature, for the
::  same reason as a move into an app: a ship that has linked nothing
::  cannot sign anything, and should hear so in the words /x/admit uses.
::
::  §18 red-team finding 1 (17 December 2026): `to` is the destination
::  the CALLER has already pinned -- resolved once, written into the
::  withdrawal, and the only address a permit will ever be signed to.
::  This arm no longer reads the active map: it is handed the one address
::  and checks the signature against that, so the address the ship signed
::  for and the address the vault is told to pay are the same noun.
::
++  withdraw-why
  |=  $:  id=@t
          who=ship
          amt=@ud
          to=@ux
          deadline=@ud
          sig=(unit receipt-sig)
          need=?
          now=@da
      ==
  ^-  (unit tape)
  ?.  need  ~
  ?:  =(0x0 to)  `(no-wallet-text who)
  ?~  sig
    :-  ~
    %+  weld  "a withdrawal needs two keys: {(scow %p who)}'s request AND "
    "a signature from the wallet it linked (rule 23, Mike 14 December 2026)"
  ?:  (gth (secs now) deadline)
    `"that authorization expired at {(a-co:co deadline)}"
  =/  got  (sig-signer (withdraw-digest id who amt to deadline) u.sig)
  ?~  got  `"the withdrawal's signature is not a signature"
  ?.  =(to u.got)
    ::  red-team finding 1: the refusal names THE PINNED DESTINATION, not
    ::  "the active wallet".  The two were the same thing while this arm
    ::  looked the address up for itself; they are not now, and the
    ::  address this withdrawal will pay is the one worth printing.  The
    ::  recovered signer is printed too, but it is only meaningful when
    ::  the signature was made over these very fields: over any other
    ::  digest ecrecover returns an unrelated address, which is itself
    ::  the answer -- nobody signed THIS withdrawal.
    :-  ~
    ;:  weld
      "this withdrawal pays "  (scow %ux to)
      " and nothing else, and no signature from that wallet authorizes "
      "it: the one offered recovers to "  (scow %ux u.got)
      ".  A withdrawal's destination is pinned when it is asked for."
    ==
  ~
::  §18 NO WALLET MOVES UNDER AN OPEN WITHDRAWAL (red-team finding 1, 17
::  December 2026).  The destination is pinned into the withdrawal, so a
::  wallet activated during the hold can no longer redirect it -- but a
::  ledger that let the target change under an open request would still
::  be telling the ship one thing and the vault another, and a ship
::  reading /x/notice would see a withdrawal whose destination it could
::  no longer account for.  So the answer is the simpler of the two Mike
::  was offered: while a ship has a withdrawal open, that ship's wallets
::  do not move.  Cancel it (%withdraw-cancel, which the ship itself may
::  now send) or wait it out, then activate.
::
++  wallet-hold-why
  |=  [what=tape who=ship open=?]
  ^-  (unit tape)
  ?.  open  ~
  :-  ~
  ;:  weld
    what  " is refused while "  (scow %p who)
    " has a withdrawal still open: its destination was pinned when the "
    "request was taken, and a ledger that let the target move under an "
    "open request would pay an address the ship never signed for.  Call "
    "the withdrawal off (%withdraw-cancel) or let it finish first."
  ==
::  §18 THE HOLD.  Every withdrawal waits between the request and a
::  permit that can pay it out, so a drain is not instant: the ship gets
::  a notice and a whole day in which one poke takes it all back.
::
::  ++hold-why guards the PERMIT (and going final): ~ once the hold has
::  run out.  ++cancel-why guards the CANCEL, and is its mirror: ~ while
::  the hold is still running.  Between them there is no moment when
::  both are refused, and none when both are allowed.
::
++  hold-until
  |=  [asked=@da span=@dr]
  ^-  @da
  (add asked span)
::
++  hold-why
  |=  [what=tape asked=@da span=@dr now=@da]
  ^-  (unit tape)
  ?:  =(`@dr`0 span)  ~
  =/  until  (hold-until asked span)
  ?:  (gte now until)  ~
  :-  ~
  ;:  weld
    what  " waits out the hold first: it was asked for at "
    (scow %da asked)  ", the hold is "  (scow %dr span)
    ", and nothing can be paid out before "  (scow %da until)
    ".  Until then the withdrawal can be called off (%withdraw-cancel)."
  ==
::
++  cancel-why
  |=  [asked=@da span=@dr now=@da]
  ^-  (unit tape)
  =/  until  (hold-until asked span)
  ::  THE BOUNDARY BELONGS TO THE PERMIT, not to the cancel.  At the one
  ::  instant the hold runs out, a ledger that allowed both would allow a
  ::  permit to be signed and the same withdrawal to be called off in the
  ::  same breath -- and a permit, once signed, is out of the ledger's
  ::  hands.  So the cancel closes as the permit opens, and the two
  ::  together cover every moment exactly once.
  ?.  (gte now until)  ~
  :-  ~
  ;:  weld
    "the hold ran out at "  (scow %da until)
    ", so this withdrawal is no longer the ledger's to call off: the "
    "permit is signed and it is the withdrawer's to spend."
  ==
::  §18 THE NOTICE.  When a withdrawal starts, the ship is told what is
::  leaving, until when it can be called off, and the exact action that
::  calls it off.  It is built from the withdrawal and the hold and from
::  nothing else, so what the ship is told and what the kernel will
::  accept cannot drift apart.  A ledger with no hold says so plainly
::  rather than promising a window that is already shut.
::
++  notice-of
  |=  [id=@t who=ship amt=@ud asked=@da span=@dr]
  ^-  ship-notice
  =/  until  (hold-until asked span)
  =/  body=tape
    ?:  =(`@dr`0 span)
      ;:  weld
        "A withdrawal of "  (a-co:co (div amt (pow 10 18)))
        " FHLO has started for "  (scow %p who)
        " (id "  (trip id)  ").  This ledger holds nothing back, so it "
        "cannot be called off.  If you did not ask for this, your ship "
        "or your wallet key is in somebody else's hands."
      ==
    ;:  weld
      "A withdrawal of "  (a-co:co (div amt (pow 10 18)))
      " FHLO has started for "  (scow %p who)
      " (id "  (trip id)  ").  It waits until "  (scow %da until)
      " -- "  (scow %dr span)  " -- before any permit is signed, and "
      "nothing can leave custody before then.  At that moment the permit "
      "is signed by itself, unless a person halts it.  To call it off, poke "
      "%fhlo-escrow with [%withdraw-cancel '"  (trip id)
      "'] any time up to that moment, and the balance comes straight "
      "back.  If you did not ask for this, cancel it now and relink a "
      "wallet you still hold the key to."
    ==
  [id who amt asked until (crip body)]
::
::  §27 (Mike, 24 December 2026) PERMITS THAT SIGN THEMSELVES: the pure half.
::
::    ++waiting    every withdrawal with no permit and no halt, and the
::                 moment its hold runs out
::    ++sign-due   those whose hold has run out, oldest first
::    ++sign-next  when the next one is due, if any is waiting
::    ++halt-why   may this one be halted?
::    ++halt-text  what the ship is told
::
++  waiting
  |=  [w=(map @t withdrawal) p=(map @t permit) h=(map @t halt) span=@dr]
  ^-  (list [until=@da id=@t])
  %+  sort
    %+  murn  ~(tap by w)
    |=  [id=@t one=withdrawal]
    ^-  (unit [@da @t])
    ?:  |((~(has by p) id) (~(has by h) id))  ~
    `[(hold-until when.one span) id]
  |=([a=[@da @t] b=[@da @t]] (lth -.a -.b))
::
++  sign-due
  |=  [l=(list [until=@da id=@t]) now=@da]
  ^-  (list @t)
  (murn l |=([u=@da id=@t] ?:((lth now u) ~ `id)))
::
++  sign-next
  |=  l=(list [until=@da id=@t])
  ^-  (unit @da)
  ?~(l ~ `until.i.l)
::
++  halt-why
  |=  [id=@t have=? signed=? halted=?]
  ^-  (unit tape)
  ?.  have    `"no pending withdrawal {(trip id)}"
  ?:  signed  `"withdrawal {(trip id)} already has a permit: the vault will pay it, and no halt can stop that"
  ?:  halted  `"withdrawal {(trip id)} is already halted"
  ~
::
++  halt-text
  |=  [who=ship l=(list [id=@t amt=@ud why=@t])]
  ^-  @t
  =/  why=@t  ?~(l '' why.i.l)
  =/  what=tape
    ?:  =(1 (lent l))  "a withdrawal"
    "{(a-co:co (lent l))} withdrawals"
  =/  each=wall
    %+  turn  l
    |=  [id=@t amt=@ud why=@t]
    ^-  tape
    " {(trip id)} ({(a-co:co (div amt (pow 10 18)))} FHLO)"
  =/  tail=tape  ?:(=('' why) "" "  Reason: {(trip why)}")
  %-  crip
  ;:  weld
    "FHLO escrow: a person has halted {what} of yours for review, {(scow %p who)}:"
    `tape`(zing each)
    ".  No permit will be signed while it is halted.  The balance is "
    "still yours."
    tail
  ==
::  the same halt as one short line for the ship's dojo.  Urbit prints only
::  a hash in place of any |hi over 100 bytes, so ++halt-text never showed
::  there; this must stay under that, whatever the count.
::
++  halt-line
  |=  n=@ud
  ^-  @t
  =/  what=tape  ?:(=(1 n) "a withdrawal" "{(a-co:co n)} withdrawals")
  %-  crip
  ;:  weld
    "FHLO escrow: a person halted "
    what
    " of yours for review. The balance is still yours."
  ==
::  §28 (Mike, 24 December 2026): "The only ship-to-ship transfer allowed is
::  from an L1 planet to moons it spawned itself."  These five are the
::  others: a purchase (by receipt, transfer or confirm) and a settlement
::  between the holders in an app.  Their code is kept and is switched off.
::
++  ship-move-why
  |=  [on=? a=action]
  ^-  (unit tape)
  ?:  on  ~
  ?.  ?=(?(%receipt %transfer %confirm-ask %confirm %app-settle) -.a)  ~
  :-  ~
  %+  weld  "%{(trip -.a)} moves FHLO from one ship to another, and the only "
  "ship-to-ship transfer escrow allows is a planet's to a moon it spawned"
::
::  §25 (rule 45, Mike 16 December 2026) IN-APP CONFIRM: the pure half.
::
::  An app asks escrow to open a panel; escrow owns the panel; the paying
::  ship's own poke is the only thing that spends.  Everything a confirm
::  is allowed or refused for is decided HERE, with no state and no ship,
::  so every case Mike named -- a spoofed sender, a replay, an expired
::  request, and the reserved slot -- is a check that runs with no pier
::  (tools/confirm-eval.py).  The agent holds the panels and does the
::  arithmetic; it decides nothing.
::
::    ++confirm-key      app/nonce, the key a panel lives under and the
::                       pair the paying ship pokes back
::    ++confirm-text     the panel itself, in escrow's words
::    ++confirm-src-text what a ship hears when it confirms a spend that
::                       is not its own
::    ++confirm-old-text and when it confirms one that has expired
::    ++standing-text    and when an app asks for the reserved slot
::    ++ask-why          may this panel be opened?
::    ++confirm-why      may this panel be turned into a spend?
::
++  confirm-key
  |=  [app=@tas nonce=@t]
  ^-  @t
  (rap 3 ~[app '/' nonce])
::  ++own-act: the actions a ship may send FOR ITSELF, with no role and
::  not on the allow-list.  Each is refused in ++act unless src.bowl is
::  the ship whose money it is: a player moving into an app (§20), a
::  payer confirming its own spend (rule 45), a ship calling off its own
::  withdrawal (red-team 13), and -- red-team 17, 18 December 2026 -- a
::  PLANET granting to its own moon out of its own balance (rule 13).
::  Before 17 a grant could only be relayed by a %grant agent, so a
::  planet had no way to give its own moon anything by itself.  A grant
::  is let through here only when the planet it names is the poker.
::
++  own-act
  |=  [src=ship a=action]
  ^-  ?
  ?|  ?=(?(%move-in %confirm %withdraw-cancel) -.a)
      &(?=(%grant -.a) =(src planet.a))
      ::  §27: a holder asks for its own withdrawal.  The wallet signature
      ::  is still the second key.
      &(?=(%withdraw-request -.a) =(src who.a))
  ==
::  ++grant-key (19 December 2026, Mike): EACH PLANET HAS ITS OWN GRANT-ID
::  SPACE.  Before this a grant's idempotency key was its bare id, one key
::  space for every planet, so once a planet could poke its own %grant
::  (red-team 17) it could take an id another planet, or a %grant relay,
::  had planned to use -- a nuisance refusal, no money moved.  The key is
::  now the planet and the id, so 'g1' for ~sampel-palnet and 'g1' for
::  ~sampel-marsev are two different grants.  The key is also the grant's
::  receipt id, and /x/vault/id/<id> reads it as ONE path element, so the
::  separator is '.', never '/': ~sampel-palnet.g1.  A @p holds no '.',
::  so the first '.' always splits planet from id.
::
++  grant-key
  |=  [planet=ship id=@t]
  ^-  @t
  (crip "{(scow %p planet)}.{(trip id)}")
::  ++grant-used: has this planet used this grant id?  A grant taken
::  BEFORE the change is in `used` under its bare id and names no planet,
::  so a bare id still counts as used for every planet: an old grant can
::  never be replayed, and the only cost is that a pre-change id stays
::  taken for all -- the old behaviour, kept for old ids alone.
::
++  grant-used
  |=  [used=(set [@tas @t]) planet=ship id=@t]
  ^-  ?
  ?|  (~(has in used) [%grant (grant-key planet id)])
      (~(has in used) [%grant id])
  ==
::  ++live-confirms (red-team finding 16, 18 December 2026): the open
::  panels with every EXPIRED one taken out.  `expires` is inclusive, so
::  a panel dying this very second stays.  A pruned panel can never be
::  re-opened: its request has expired, and ++ask-why refuses that.
::
++  live-confirms
  |=  [c=(map @t confirm) now=@ud]
  ^-  (map @t confirm)
  %-  ~(rep by c)
  |=  [[k=@t v=confirm] acc=(map @t confirm)]
  ?:  (lth expires.req.v now)  acc
  (~(put by acc) k v)
::  ++confirm-life (red-team 16, Mike 18 December 2026): every Confirm
::  code carries a SHORT expiry.  A request must expire no later than
::  this many seconds after it is asked (30 minutes), or it is refused.
::
++  confirm-life  1.800
::  ++live-nonces (red-team 16, Mike 18 December 2026: "I don't want to
::  have to keep a long list of codes"): the used codes, each with the
::  second its request expires, with every one past that second dropped.
::  Inclusive like the panel: a code whose request dies this very second
::  is kept.  Dropping is safe because the request it came on is dead:
::  ++ask-why refuses a request whose expiry has passed, so replaying it
::  is refused on the expiry once it is no longer refused on the nonce.
::  And a code is never re-usable inside its window, because it is kept
::  for exactly as long as its request can be opened.
::
++  live-nonces
  |=  [n=(map @t @ud) now=@ud]
  ^-  (map @t @ud)
  %-  ~(rep by n)
  |=  [[k=@t e=@ud] acc=(map @t @ud)]
  ?:  (lth e now)  acc
  (~(put by acc) k e)
::  the four things sold, in words a panel can print
::
++  sale-text
  |=  what=sale
  ^-  tape
  ?-  what
    %good          "a good"
    %service       "a service"
    %subscription  "a subscription"
    %experience    "an experience"
  ==
::
++  confirm-text
  |=  [=confirm-req asked=@da by=ship]
  ^-  @t
  %-  crip
  ;:  weld
    "%"  (trip app.confirm-req)  " asks you to pay "
    (a-co:co (div amt.confirm-req (pow 10 18)))  " FHLO to "
    (scow %p to.confirm-req)  " for "  (sale-text what.confirm-req)
    " (its id "  (trip id.confirm-req)  ").  "
    "THIS PANEL IS %fhlo-escrow'S, NOT THE APP'S: the app cannot press "
    "it and cannot spend your balance by asking.  Nothing moves unless "
    "your own ship pokes %fhlo-escrow with [%confirm %"
    (trip app.confirm-req)  " '"  (trip nonce.confirm-req)
    "'].  It is good once and it expires at "
    (scow %da (from-secs expires.confirm-req))
    "; if you do nothing it expires and no money moves.  Asked by "
    (scow %p by)  " at "  (scow %da asked)  "."
  ==
::
++  confirm-src-text
  |=  [src=ship who=ship]
  ^-  tape
  %+  weld  "A spend is confirmed by the ship that pays it and by no "
  %+  weld  "one else.  {(scow %p src)} cannot confirm {(scow %p who)}'s "
  "purchase: that poke has to come from {(scow %p who)} itself (rule 45)."
::
++  confirm-old-text
  |=  [nonce=@t expires=@ud]
  ^-  tape
  %+  weld  "That confirm expired at {(scow %da (from-secs expires))} and "
  %+  weld  "nothing moved.  An expired request cannot be re-opened: "
  "ask the app for a new one."
::
++  standing-text
  ^-  tape
  %+  weld  "A standing allowance is a RESERVED SLOT and nothing "
  %+  weld  "implements it: send ~ and ask for each charge, which is "
  %+  weld  "what rule 12 asks for anyway -- every subscription charge "
  "is its own purchase with its own signed receipt (rules 12, 45)."
::  ++ask-why: may this panel be opened?  ~ if so, else why not.
::
::    seen     this nonce has been asked before and its request has not
::             expired yet (the used codes kept by ++live-nonces).  A
::             nonce is good once, so this refuses a replayed request
::             inside its window; after the window the expiry refuses it.
::    charged  app/id has already been paid, by EITHER road into a
::             purchase (%confirm or %receipt).  This is the double
::             charge Mike named: asking twice for the same charge under
::             two nonces is refused on the id, not on the nonce.
::    listed   the app has an agent on the allow-list at all
::    now      unix seconds.  A request must expire in the FUTURE:
::             `expires` equal to now is already dead, since there is no
::             moment left in which the ship could answer it.
::
++  ask-why
  |=  [=confirm-req seen=? charged=? listed=? now=@ud]
  ^-  (unit tape)
  ?^  standing.confirm-req  `standing-text
  ?:  =('' nonce.confirm-req)
    `"a confirm needs a nonce: it is what makes the request good once"
  ?:  =('' id.confirm-req)
    `"a confirm needs the app's own id for the charge"
  ?:  seen
    :-  ~
    %+  weld  "nonce '{(trip nonce.confirm-req)}' of %"
    %+  weld  "{(trip app.confirm-req)} has been asked once already, and "
    "a nonce is good once (rule 45)"
  ?:  charged
    :-  ~
    %+  weld  "purchase '{(trip id.confirm-req)}' of %"
    "{(trip app.confirm-req)} has already been paid"
  ?.  listed  `(no-app-text app.confirm-req)
  ?:  =(0 amt.confirm-req)  `"a confirm for nothing"
  ?:  =(who.confirm-req to.confirm-req)
    `"the payer and the vendor are the same ship"
  ?:  (lte expires.confirm-req now)
    :-  ~
    %+  weld  "a panel that has already expired cannot be opened: "
    "expires {(a-co:co expires.confirm-req)}, now {(a-co:co now)}"
  ?:  (gth expires.confirm-req (add now confirm-life))
    :-  ~
    %+  weld  "a Confirm code must expire within 30 minutes of being "
    %+  weld  "asked (red-team 16): expires {(a-co:co expires.confirm-req)}, "
    "latest {(a-co:co (add now confirm-life))}"
  ::  rule 12 as amended: the buyer may be a moon, the vendor may not
  =/  w  (payer-why who.confirm-req)
  ?^  w  w
  =/  v  (payee-why to.confirm-req)
  ?^  v  v
  ~
::  ++confirm-why: may this panel be turned into a spend?  ~ if so.
::
::    src   the ship whose poke this is, as Urbit authenticated it.  THE
::          WHOLE RULE IS THIS COMPARISON: a confirm from anyone but the
::          payer is refused, so an app that holds the nonce -- it wrote
::          it -- still cannot spend with it.
::    paid  app/id has been paid since the panel was opened
::    now   unix seconds; `expires` is INCLUSIVE, so a confirm landing in
::          the same second the panel dies still counts
::
++  confirm-why
  |=  [src=ship have=(unit confirm) paid=? now=@ud]
  ^-  (unit tape)
  ?~  have
    `"no confirm panel is open under that app and nonce"
  ?:  paid
    `"that purchase has already been paid"
  ?.  =(src who.req.u.have)
    `(confirm-src-text src who.req.u.have)
  ?:  (gth now expires.req.u.have)
    `(confirm-old-text nonce.req.u.have expires.req.u.have)
  ~
::  §19 WHY A SHIP WAS NOT ADMITTED (Mike, 14 December 2026).  A ship
::  that is turned away should be told why, in words it can read, rather
::  than being left to guess from a poke that failed somewhere behind an
::  app.  These are the words.  The refusals below use them AND the scry
::  paths /x/admit/claim/[ship] and /x/admit/app/[ship] answer with them,
::  so what a page shows and what a nack says are the same sentence --
::  and a page can ask BEFORE a ship tries, which is the only way a ship
::  with nothing of ours installed hears anything at all.
::
::  The kernel cannot poke a stranger's ship: it does not know which
::  agent to poke, and a refusal crashes the poke it came in on, so no
::  card can ride out with it.  A notice a ship can always read is what
::  a ledger can honestly offer, and this is it.
::
++  comet-text
  |=  who=ship
  ^-  tape
  %+  weld  "{(scow %p who)} is a comet.  A comet is not a registered "
  %+  weld  "Azimuth point, and the airdrop is one share for each point, "
  "so there is nothing here to claim (rule 8)."
::
++  moon-text
  |=  who=ship
  ^-  tape
  ;:  weld
    "{(scow %p who)} is a moon.  Moons get no airdrop (rule 8), and a "
    "moon never sells, bids or transfers ship to ship (rules 15, 18).  "
    "A moon's FHLO comes from its own planet, which may grant it any "
    "amount (rule 13); from there a moon may buy and may play."
  ==
::
++  l2-text
  |=  [who=ship amt=@ud]
  ^-  tape
  %+  weld  "{(scow %p who)} is on Azimuth's layer 2.  Its share is set "
  %+  weld  "aside -- {(a-co:co (div amt (pow 10 18)))} FHLO are reserved "
  %+  weld  "for it and belong to nobody else -- and it becomes a balance "
  "the moment the point is on layer 1 (rule 7, then %promote-l2)."
::
++  claimed-text
  |=  who=ship
  ^-  tape
  %+  weld  "{(scow %p who)} has already claimed its share.  There is one "
  "claim for each point, ever (rule 5)."
::
::  §20 (Mike, 14 December 2026) THE ONE THING A WALLET IS FOR.  No
::  wallet is needed to claim a share or to play: a claim asks for none
::  and a move into an app is the player's own poke.  A WITHDRAWAL needs
::  one, because that is the only path out of custody -- the permit pays
::  the wallet the ship linked, and that wallet signs for the amount and
::  the destination.  So these are the words of a withdrawal, and the
::  notice says what the wallet is not needed for as well, because a ship
::  that reads "link a wallet" and gives up on its share has been told
::  the wrong thing.
::
++  no-wallet-text
  |=  who=ship
  ^-  tape
  %+  weld  "No wallet is linked to {(scow %p who)}.  A withdrawal pays "
  %+  weld  "the wallet a ship has linked and is signed by it, so link "
  %+  weld  "one first (%link) -- the first one linked becomes the "
  %+  weld  "active one.  Nothing is needed to claim a share or to play: "
  "both of those are this ship's own poke and no wallet is asked for."
::
::  ++admit-why: ~ if this ship is admitted, else the reason in plain
::  words.  Everything it reads is something the ledger KNOWS -- the
::  ship's rank, whether its share is claimed, whether anything is
::  reserved for it, and which wallet it has active -- so the same answer
::  serves a refusal and a scry.
::
::    what      %claim: may this ship claim its airdrop share
::              %app:   may this ship move its balance into an app
::    claimed   this point's share has been claimed already
::    reserved  base units waiting on layer 1 for this point
::
::  §20 (Mike, 14 December 2026) NO WALLET IS ASKED FOR HERE, by
::  either question.  It used to be the fifth reason a ship could be
::  turned away from playing; a move into an app is the player's own poke
::  now, so the wallet has nothing to do with being admitted.  It is
::  asked for at a withdrawal and nowhere else (++no-wallet-text).
::
++  admit-why
  |=  $:  what=?(%claim %app)
          who=ship
          claimed=?
          reserved=@ud
      ==
  ^-  (unit tape)
  =/  rank  (clan:title who)
  ?:  =(%pawn rank)
    ?:  =(%claim what)  `(comet-text who)
    :-  ~
    %+  weld  (comet-text who)
    "  A comet holds no FHLO here, so it has none to move into an app."
  ?:  =(%earl rank)
    ::  a moon is barred from CLAIMING, never from playing: rule 12 as
    ::  Mike amended it on 12 December lets a moon move its whole granted
    ::  balance into an app and take back what is left
    ?:  =(%claim what)  `(moon-text who)
    ~
  ?:  =(%app what)  ~
  ::  a reservation is the more useful answer of the two: a point that
  ::  claimed on layer 2 HAS claimed, and what it wants to know is that
  ::  its share is waiting rather than gone
  ?.  =(0 reserved)  `(l2-text who reserved)
  ?:  claimed  `(claimed-text who)
  ~
::
::  §17 THE ALLOW-LIST LEAVES A RECEIPT (Mike, 14 December 2026).  %allow
::  and %deny set the one thing that decides who may move money, and they
::  used to set it with no journal entry and no receipt at all -- the
::  permanent record was silent about who was given power and when.  They
::  go through ++commit now, like a switch flip, and the key below is what
::  the receipt says: the ship, the roles in full, and the sequence
::  number, which is what makes one grant distinguishable from the next.
::
++  role-text
  |=  r=role
  ^-  @t
  ?@  r  r
  (crip "app-agent/{(trip app.r)}")
::
++  roles-text
  |=  rs=(set role)
  ^-  tape
  =/  ts=(list @t)  (sort (turn ~(tap in rs) role-text) aor)
  ?~  ts  "none"
  =/  acc=tape     (trip i.ts)
  =/  rest=(list @t)  t.ts
  |-  ^-  tape
  ?~  rest  acc
  $(acc :(weld acc "," (trip i.rest)), rest t.rest)
::
++  allow-key
  |=  [who=ship rs=(set role) seq=@ud]
  ^-  @t
  %-  crip
  ;:  weld
    (scow %p who)  "|"  (roles-text rs)
    "|"  (a-co:co seq)
  ==
::  §17 A STALE RECONCILE SIGNS NOTHING (Mike, 14 December 2026).  I2
::  tests custody against what the two custody wallets hold, and those
::  two figures are only as fresh as the last reconcile.  So a ledger
::  that has not agreed with the chain lately does not sign a permit:
::  the brake is tied to the risk rather than to a person remembering.
::
::    sandbox  a test ledger reconciles against nothing, so the check
::             does not apply to one
::    max      how old the last agreement may be; 0 is "do not check"
::    last     when the chain last AGREED about a custody wallet
::
++  stale-why
  |=  [sandbox=? max=@dr last=(unit @da) now=@da]
  ^-  (unit tape)
  ?:  sandbox  ~
  ?:  =(`@dr`0 max)  ~
  ?~  last
    :-  ~
    %+  weld  "the ledger has never agreed with the chain about custody: "
    "no permit is signed until it has (%reconcile)"
  ?:  (gte u.last now)  ~
  ?.  (gth (sub now u.last) max)  ~
  :-  ~
  %+  weld  "the last agreement with the chain is older than {<max>}: "
  "no permit is signed until the ledger has reconciled again"
::
::  §13 RULE 31, the vendor badge.  Everything about it is in these two
::  gates and in the registration's own fields, so the day the state
::  registries can be asked directly, the proof file becomes one more
::  field and these gates are where it is swapped.
::
::  SHOWING A BUSINESS ID IS OPTIONAL, and that is now settled both ways
::  (Mike, 13 December 2026, and again 14 December 2026 resolving rule
::  32 against it).  Any planet or star may sell, registered or not;
::  registration adds the PUBLIC BADGE and nothing else, and there is no
::  ++badge-why any more because there is no gate for it to hold.  What a
::  registration must contain, and who may file one, is unchanged -- a
::  badge that says anything says the truth or it is refused.
::
::  AND THE BADGE MEANS "SHOWN", NOT "VERIFIED".  Nothing here asks a
::  state registry anything.  What it checks is that every public field
::  is there, that the proof file is an image or a PDF, and that the
::  lookup link points at the official registry of the state claimed
::  (++lookup-why) -- so a reader can go and check it themselves, and
::  cannot be sent to a site dressed up as a registry.  Whether anyone
::  HAS checked is not something this ledger knows or claims.
::
::  §18 THE REGISTRY LOOKUP (Mike, 14 December 2026).  Showing a business
::  id stays OPTIONAL -- rule 32 as Mike resolved it -- and every vendor
::  page carries a lookup button and a badge that is either filled or
::  blank.  The link behind that button is the VENDOR'S OWN, and a link a
::  vendor chooses is a link a vendor can aim at a site of its own that
::  looks like a registry.  So the link is restricted to the official
::  business registry of the state the vendor registered in.
::
::  ++registry-host is that list, and it is deliberately SHORT: it holds
::  only hosts that could be stated with confidence, and a state that is
::  not on it is refused with "add it" rather than guessed at.  It is a
::  settings list, not a law -- adding a state is one line here.
::
++  registry-host
  |=  st=@tas
  ^-  (unit @t)
  ?+  st  ~
    %ca  `'bizfileonline.sos.ca.gov'
    %de  `'icis.corp.delaware.gov'
    %ny  `'apps.dos.ny.gov'
    %fl  `'search.sunbiz.org'
    %wy  `'wyobiz.wyo.gov'
    %wa  `'ccfs.sos.wa.gov'
    %oh  `'businesssearch.ohiosos.gov'
    %ga  `'ecorp.sos.ga.gov'
    %il  `'apps.ilsos.gov'
    %az  `'ecorp.azcc.gov'
  ==
::  ++lookup-why: ~ if this lookup link may be shown as a registry button.
::  It must be https, its host must be EXACTLY the official registry for
::  that state, and what follows the host must begin a path or a query --
::  so neither "registry.gov.evil.com" nor "registry.gov@evil.com" nor a
::  port on someone else's machine can wear the host's name.
::
++  lookup-why
  |=  [st=@tas url=@t]
  ^-  (unit tape)
  =/  want  (registry-host st)
  ?~  want
    :-  ~
    %+  weld  "no official business registry is on file for %{(trip st)}: "
    "add it to ++registry-host before an app of that state registers"
  =/  pre=tape  (weld "https://" (trip u.want))
  =/  txt=tape  (trip url)
  ?.  =(pre (scag (lent pre) txt))
    :-  ~
    %+  weld  "the lookup must be an https link to {(trip u.want)}, the "
    "official business registry for %{(trip st)}"
  =/  rest=tape  (slag (lent pre) txt)
  ?:  ?|(?=(~ rest) =('/' i.rest) =('?' i.rest))  ~
  :-  ~
  %+  weld  "the lookup's host must be exactly {(trip u.want)}: a link "
  "that continues the host is how a look-alike site is dressed up as one"
::
++  proof-ok
  |=  mime=@t
  ^-  ?
  =/  t=tape  (trip mime)
  ?|  =("application/pdf" t)
      =("image/" (scag 6 t))
  ==
::
++  same-business
  |=  [a=registration b=registration]
  ^-  ?
  ?&  =(entity.a entity.b)
      =(state.a state.b)
      =(biz-id.a biz-id.b)
      =(lookup.a lookup.b)
      =(proof-hash.a proof-hash.b)
      =(proof-mime.a proof-mime.b)
  ==
::  ++registration-why: ~ if this registration may be filed.  Nothing
::  here is optional: an app that has not said all of it does not
::  receive money.  The EIN is the one field that may be absent, because
::  it is private and the three public ones are what the lookup button
::  checks.
::
::  Mike, 13 December 2026, asked whether a star may register: "Star are
::  allowed."  So an L1 planet or a star registers; a galaxy does not,
::  and a moon and a comet never (a moon may buy but never sell, rule 15).
::
++  registration-why
  |=  [r=registration have=(list badge)]
  ^-  (unit tape)
  ?.  ?=(?(%duke %king) (clan:title who.r))
    :-  ~
    %+  weld  "rule 31 registers a planet's or a star's app: "
    "{(scow %p who.r)} is neither"
  ?:  =(%$ app.r)       `"no app is named"
  ?:  =(%$ entity.r)    `"no business entity type"
  ?:  =(%$ state.r)     `"no state of registration"
  ?:  =('' biz-id.r)    `"no state business id"
  ?:  =('' lookup.r)    `"no state-registry lookup for that business id"
  ::  §18 the lookup is the vendor's own link, so it is held to the
  ::  official registry of the state it claims
  =/  lw  (lookup-why state.r lookup.r)
  ?^  lw  lw
  ?:  =(0x0 proof-hash.r)
    `"no hash of the business proof file"
  ?.  (proof-ok proof-mime.r)
    `"the business proof must be an image or a PDF, not {(trip proof-mime.r)}"
  ?~  have  ~
  ?.  =(who.r who.registration.i.have)
    `"%{(trip app.r)} is {(scow %p who.registration.i.have)}'s business"
  ?:  (same-business r registration.i.have)
    `"that registration is the one already on file"
  ~
::  ++badge-seen: what a reader may see.  The EIN is never in it; that it
::  is on file is.
::
++  badge-seen
  |=  b=badge
  ^-  badge-view
  :*  app.registration.b
      who.registration.b
      entity.registration.b
      state.registration.b
      biz-id.registration.b
      lookup.registration.b
      proof-hash.registration.b
      proof-mime.registration.b
      ?=(^ ein.registration.b)
      when.b
      by.b
  ==
::  §14 THE PERMIT-GATED RE-DEPOSIT (Mike, 13 December 2026), off by
::  default.  FHLO only; no buy-back; a moon never; and the tokens move
::  on chain only under a permit escrow signed, so with the switch off
::  nothing can even be attempted.
::
::  keccak256("Deposit(address from,uint256 amount,bytes32 id,uint256 deadline)")
::
++  deposit-typehash
  ^~  %-  ktxt
      %^  cat  3
        'Deposit(address from,uint256 amount,bytes32 id,'
      'uint256 deadline)'
::
++  deposit-digest
  |=  [chain=@ud contract=@ux from=@ux amt=@ud id=@ux deadline=@ud]
  ^-  @ux
  (digest-in deposit-name deposit-typehash chain contract from amt id deadline)
::
++  sign-deposit
  |=  [key=@ux chain=@ud contract=@ux from=@ux amt=@ud id=@t deadline=@ud]
  ^-  deposit-permit
  =/  hid  (permit-id id)
  =/  dig  (deposit-digest chain contract from amt hid deadline)
  =/  sg   (sign-digest key dig)
  [from amt hid deadline dig v.sg r.sg s.sg]
::  ++depositor-why: who may put FHLO back.  Only an L1 planet, a star or
::  a galaxy, and only one that has taken FHLO out of this ledger at all:
::  `ever` is its whole withdrawal history, which never falls.
::
::  THERE IS NO CEILING and THERE IS NO HOLD (Mike, 13 December
::  2026: "no cap", then "deposits credit in full, any amount").  The
::  only thing this gate wants of the history is that there BE one -- a
::  ship that never withdrew is not re-depositing, it is selling FHLO to
::  the mint, and the mint never buys (rule 22).  What a large deposit
::  gets instead of a refusal is a FLAG, recorded after the fact by
::  ++flag-now, which refuses nothing.
::
++  depositor-why
  |=  [who=ship amt=@ud ever=@ud]
  ^-  (unit tape)
  =/  why=tape  "only an L1 planet, star or galaxy may re-deposit"
  ?:  (is-comet who)  `"{(scow %p who)} is a comet: {why}"
  ?:  (is-moon who)   `"{(scow %p who)} is a moon: {why}"
  ?:  =(0 amt)        `"zero amount"
  ?:  =(0 ever)
    `"{(scow %p who)} has withdrawn no FHLO: there is nothing to put back"
  ~
::  ++deposit-why: may a deposit permit be signed at all?  The switch
::  first: with it off, no permit is ever signed, for anybody.  Then the
::  wallet must be linked to that very ship -- the link is the wallet's
::  own signature, which is what "a verified ship" means -- and the
::  domain must be set, or the signature would be over nothing.
::
++  deposit-why
  |=  $:  on=?
          who=ship
          amt=@ud
          wallet=@ux
          ever=@ud
          link=(unit ship)
          chain=@ud
          contract=@ux
      ==
  ^-  (unit tape)
  ?.  on
    `"re-deposit is off: no deposit permit is signed while it is"
  =/  dw  (depositor-why who amt ever)
  ?^  dw  dw
  ?:  =(0x0 wallet)  `"the zero address is not a wallet"
  ?~  link
    `"{(scow %ux wallet)} is linked to no ship: a permit is signed only for a verified one"
  ?.  =(u.link who)
    `"{(scow %ux wallet)} is {(scow %p u.link)}'s wallet, not {(scow %p who)}'s"
  ?:  =(0 chain)     `"the permit domain has no chain id"
  ?:  =(0x0 contract)
    `"the permit domain has no verifying contract"
  ~
::  the deposit contract's confirms(bytes32) view: 0 if it never saw that
::  id, else how many blocks the deposit is buried under, counting its
::  own.  One read answers both questions, and a number this ledger
::  cannot read is not an answer.
::
::  §16 point 5: balanceOf(address) on the FHLO token, which is how a
::  custody wallet's real holding is read.  The selector is the first four
::  bytes of keccak('balanceOf(address)'), pinned against ethers.js in the
::  unit tests like every other byte string this ledger puts on a wire.
::
++  balance-selector  ^~(`@ux`0x70a0.8231)
++  balance-call
  |=  adr=@ux
  ^-  tape
  :(weld "0x" (hex-nibbles:ad 8 balance-selector) (hex-nibbles:ad 64 adr))
::
++  balance-body
  |=  [token=@ux adr=@ux]
  ^-  @t
  %-  crip
  ;:  weld
    ob:ad
    "\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"eth_call\",\"params\":["
    ob:ad
    "\"to\":\""
    (trip (addr-text token))
    "\",\"data\":\""
    (balance-call adr)
    "\"},\"latest\"]}"
  ==
::  the token's answer is one 32-byte word, read by the same arm as every
::  other view: no answer is not a balance, and nothing is reconciled.
::
++  read-balance  read-word
::  ++reconcile-why: may a reconciliation start?  It needs a token to ask,
::  a wallet to ask about, TWO independent nodes (one node is not a
::  quorum), and no answer already in flight for that slot.
::
++  reconcile-why
  |=  $:  token=@ux
          adr=@ux
          rpc=@t
          rpc2=@t
          started=(unit @da)
          retry=@dr
          now=@da
      ==
  ^-  (unit tape)
  ?:  =(0x0 token)
    `"no FHLO token contract is set, so no custody balance can be read"
  ?:  =(0x0 adr)
    `"the zero address holds nothing: that is not a custody wallet"
  =/  nw  (nodes-why rpc rpc2)
  ?^  nw  nw
  ?~  started  ~
  ?:  (gth now (add u.started retry))  ~
  `"a reconciliation of that wallet is already in flight"
::
++  confirms-selector   ^~(`@ux`0xf055.eca3)
++  derive-confirms     ^~((derive-selector:ad 'confirms(bytes32)'))
::
++  confirms-call
  |=  id=@ux
  ^-  tape
  :(weld "0x" (hex-nibbles:ad 8 confirms-selector) (hex-nibbles:ad 64 id))
::
++  confirms-body
  |=  [contract=@ux id=@ux]
  ^-  @t
  %-  crip
  ;:  weld
    ob:ad
    "\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"eth_call\",\"params\":["
    ob:ad
    "\"to\":\""
    (trip (addr-text contract))
    "\",\"data\":\""
    (confirms-call id)
    "\"},\"latest\"]}"
  ==
::  ++read-confirms: the number the contract gave, or ~ for "no answer".
::  An error, a short reply, a missing result: all ~, and ~ credits
::  nothing.  Zero IS an answer -- the contract has never seen that id --
::  and it credits nothing either.
::
++  read-confirms  read-word
::  ++read-word: the first 32-byte word of an eth_call result, as a
::  number.  An error, a short answer or a missing result is not an
::  answer, and the caller moves nothing.  Both views the ledger reads --
::  used(bytes32) and confirms(bytes32) -- are one word, so both are read
::  here and the two providers' answers can be compared as words.
::
++  read-word
  |=  body=@t
  ^-  (unit @ud)
  =/  txt=tape  (trip body)
  =/  i=(unit @ud)  (find "\"result\":\"0x" txt)
  ?~  i  ~
  =/  rest=tape  (slag (add u.i 12) txt)
  ?.  (gte (lent rest) 64)  ~
  =/  w  (parse-hex:ad (scag 64 rest))
  ?~  w  ~
  [~ `@ud`u.w]
::  ++used-of: the used(bytes32) word as the boolean it is.  Exactly 0 or
::  exactly 1; any other number is not an answer.
::
++  used-of
  |=  w=(unit @ud)
  ^-  (unit ?)
  ?~  w  ~
  ?:  =(0 u.w)  `%.n
  ?:  =(1 u.w)  `%.y
  ~
::  §29 THE TIGHT RECONCILE GUARD (Mike, 24 December 2026).  A permit is
::  spent on the chain when its holder likes, and the ledger books it out
::  only later, so in between W1 holds less than the ledger says it owes.
::  That much less is right, and not one token more.
::
::  ++signed-open: the permits escrow itself signed whose withdrawals are
::  still on the books.  These ids, and no others, may explain a low W1.
::
++  signed-open
  |=  [w=(map @t withdrawal) p=(map @t permit)]
  ^-  (list @t)
  (skim ~(tap in ~(key by w)) |=(id=@t (~(has by p) id)))
::  ++spent-sum: how much of W1 the chain says those permits took.  Each
::  id counts for its own amount, and only if BOTH nodes say the vault has
::  paid it: a permit nobody has used explains nothing, live or expired.
::  ~ while any id has no such answer, which decides nothing.  An id whose
::  withdrawal was closed since it was asked about counts for nothing, as
::  the ledger no longer owes it.
::
++  spent-sum
  |=  $:  asked=(list [id=@t one=(unit (unit @ud)) two=(unit (unit @ud))])
          w=(map @t withdrawal)
          p=(map @t permit)
      ==
  ^-  (unit @ud)
  =|  sum=@ud
  |-  ^-  (unit @ud)
  ?~  asked  `sum
  =/  pm  (~(get by p) id.i.asked)
  ?:  |(?=(~ pm) !(~(has by w) id.i.asked))  $(asked t.asked)
  =/  yes  (used-of ans:(agreed one.i.asked two.i.asked))
  ?~  yes  ~
  $(asked t.asked, sum ?:(u.yes (add sum amt.u.pm) sum))
::  ++deposit-verdict: what the answer means.  %credit only once the
::  deposit is at least `need` blocks deep; %wait while it is shallower
::  or has not been seen at all; %nothing when there was no answer, and
::  %nothing moves nothing.
::
++  deposit-verdict
  |=  [ans=(unit @ud) need=@ud]
  ^-  ?(%credit %wait %nothing)
  ?~  ans  %nothing
  ?:  =(0 u.ans)  %wait
  ?:  (gte u.ans need)  %credit
  %wait
::  ++check-why: may a chain check for this id be started?  (It still
::  moves nothing by itself: only the answer does.)  The same shape the
::  withdrawal expiry uses, and the same rule -- one check in flight per
::  id, retried no sooner than the retry window.
::
++  check-why
  |=  $:  have=?
          started=(unit @da)
          rpc=@t
          rpc2=@t
          retry=@dr
          now=@da
      ==
  ^-  (unit tape)
  ?.  have  `"nothing is pending under that id"
  =/  nw  (nodes-why rpc rpc2)
  ?^  nw  nw
  ?~  started  ~
  ?.  (gth now (add u.started retry))
    `"a check for that id is already in flight"
  ~
::  RED-TEAM FINDING 18 (18 December 2026; Mike: "Use the existing shape
::  as a model or template ... if it has been proven on fakeships").  A
::  top-up was credited on the %top-up role holder's word about a tx.  It
::  now takes the re-deposit's road, which ted/deposit-credit-proof proves
::  on a fake ship: the ledger signs a TopUp permit for one wallet linked
::  to one ship, contracts/FhloTopUp.sol takes the tokens only under it,
::  and the credit waits for confirms(id) >= min-confirms from BOTH nodes
::  -- the same ++confirms-body, ++read-word and ++deposit-verdict.
::
::  keccak256("TopUp(address from,uint256 amount,bytes32 id,uint256 deadline)")
::
++  top-up-typehash
  ^~  %-  ktxt
      %^  cat  3
        'TopUp(address from,uint256 amount,bytes32 id,'
      'uint256 deadline)'
::
++  top-up-digest
  |=  [chain=@ud contract=@ux from=@ux amt=@ud id=@ux deadline=@ud]
  ^-  @ux
  (digest-in top-up-name top-up-typehash chain contract from amt id deadline)
::
++  sign-top-up
  |=  [key=@ux chain=@ud contract=@ux from=@ux amt=@ud id=@t deadline=@ud]
  ^-  deposit-permit
  =/  hid  (permit-id id)
  =/  dig  (top-up-digest chain contract from amt hid deadline)
  =/  sg   (sign-digest key dig)
  [from amt hid deadline dig v.sg r.sg s.sg]
::  ++top-up-why: may a top-up permit be signed?  The switch first (rules
::  25, 28: off until counsel signs off), then a wallet linked to that very
::  ship, then a domain and a top-up contract to sign for.
::
++  top-up-why
  |=  $:  on=?
          who=ship
          amt=@ud
          wallet=@ux
          link=(unit ship)
          chain=@ud
          contract=@ux
      ==
  ^-  (unit tape)
  ?.  on  `"top-off is off until counsel signs off"
  ?:  =(0 amt)  `"zero amount"
  ?:  =(0x0 wallet)  `"the zero address is not a wallet"
  ?~  link
    `"{(scow %ux wallet)} is linked to no ship: a top-up is credited only to a verified one"
  ?.  =(u.link who)
    `"{(scow %ux wallet)} is {(scow %p u.link)}'s wallet, not {(scow %p who)}'s"
  ?:  =(0 chain)  `"the permit domain has no chain id"
  ?:  =(0x0 contract)
    `"no top-up contract is set (%set-top-up-contract)"
  ~
::  ++word-top-up-why (finding 18): the old %top-up, on the role holder's
::  word about a tx, survives ONLY in a sandbox with no top-up contract,
::  where the proofs written before today fill pools with it.  A live
::  ledger, or any ledger with a top-up contract, credits a top-up only on
::  the chain's answer -- the precedent finding 10 set for lots.
::
++  word-top-up-why
  |=  [sandbox=? contract=@ux]
  ^-  (unit tape)
  ?:  &(sandbox =(0x0 contract))  ~
  %-  some
  %+  weld  "a top-up is credited only on the chain's answer: "
  "%top-up-request, then %top-up-check"
::  ++contracts-why (finding 12): the vault, the re-deposit contract and
::  the top-up contract are three contracts at three addresses.  Any two
::  set to one address are refused: a read or a permit meant for one would
::  be answered by the other.
::
++  contracts-why
  |=  [vault=@ux dep=@ux top=@ux]
  ^-  (unit tape)
  =/  same  |=([a=@ux b=@ux] &(?!(=(0x0 a)) =(a b)))
  ?:  (same vault dep)  `"the re-deposit contract cannot be the withdrawal vault"
  ?:  (same vault top)  `"the top-up contract cannot be the withdrawal vault"
  ?:  (same dep top)    `"the top-up contract cannot be the re-deposit contract"
  ~
++  sign-digest
  |=  [key=@ux dig=@ux]
  ^-  receipt-sig
  =+  (ecdsa-raw-sign:secp256k1:secp:crypto `@uvI`dig key)
  ?>  (lte v 1)
  [(add 27 v) r s]
--
