::  sur/fhlo-escrow: FHLO escrow ledger types (DESIGN.md §4–§11)
::
::    Every amount is @ud in base units; 1 FHLO = 10^18.
::
|%
::  §4 accounts
::
::  §24 WHAT AN APP'S AGENT SEES (Mike, 14 December 2026).  An app that
::  settles inside itself has to know what its holders have, and it runs on
::  another ship, so it cannot scry this ledger.  It subscribes to
::  /app/[app] and is sent this on every change to that app's accounts;
::  the same thing is readable at /x/app/[app] for an agent that was not
::  listening, or that wants to start from a known figure.  The sequence
::  number is the ledger's own, so a subscriber can tell a later view from
::  an earlier one and can name the entry a change came from.
::
+$  app-view  [app=@tas seq=@ud bals=(map ship @ud)]
::
+$  account
  $%  [%airdrop-pool ~]
      [%reserve ~]
      [%llc ~]
      [%withdrawn ~]                          ::  out of custody
      [%l2-reserved who=ship]
      [%player who=ship]
      ::  a holder's WHOLE balance, moved into one app (rule 27): the app
      ::  takes charges and pays out by signed receipt, inside these accounts
      [%app app=@tas who=ship]
      [%unmatched wallet=@ux]
      [%withdrawal-pending who=ship]
  ==
::  §5 entry shape; from=~ means "from outside" (confirmed top-up only)
::
+$  leg    [from=(unit account) to=account amt=@ud]
+$  entry
  $:  seq=@ud                                 ::  1, 2, 3 … never reused
      when=@da
      src=ship                                ::  who asked
      kind=@tas
      key=@t                                  ::  idempotency key
      legs=(list leg)
  ==
::  §9 roles.  An app's escrow agent is listed FOR THAT APP: it may move
::  balances into and out of that app and sign its receipts, and nothing
::  else.  %grant relays a planet's grant to its own moon (rules 11, 13).
::
::  %vendor-badge registers a planet's app as a business (rule 31); it
::  moves no balance and only that role may file a registration.
::  %deposit asks for a re-deposit permit and starts its chain check; it
::  cannot credit anything -- only the chain's own answer does that.
+$  role
  $@  ?(%airdrop %top-up %auction %auction-pay %withdrawal %grant %vendor-badge %deposit)
  [%app-agent app=@tas]
::  the EIP-712 Withdraw permit the escrow signs for a pending withdrawal
::  (rule 23: "escrow signs a permit, and the withdrawer submits it and pays
::  the gas"; permit-SPEC.md).  contracts/FhloWithdrawal.sol pays it out;
::  tools/permit_check.py rebuilds it from the ledger id up.
::
::    to        the wallet the vault pays: the one linked to the player
::    amt       base units, the same amount the ledger moved to pending
::    id        keccak-256 of the ledger's own id, the contract's bytes32
::    deadline  unix seconds, inclusive: the vault takes it while
::              block.timestamp <= deadline, and the ledger refuses to void it
::              until it has passed
::    digest    the EIP-712 digest that was signed
::    v r s     the signature; v is 27 or 28 and s is always the low half
::
+$  permit
  $:  to=@ux
      amt=@ud
      id=@ux
      deadline=@ud
      digest=@ux
      v=@ud
      r=@ux
      s=@ux
  ==
::  §18 A WITHDRAWAL, AND THE DESTINATION IT WAS SIGNED FOR (red-team
::  finding 1, 17 December 2026).  `to` is the wallet the withdrawing
::  ship's own signature named, PINNED WHEN THE REQUEST WAS TAKEN, and it
::  is the only address %withdraw-issue will sign a permit to.
::
::    Until today the pending record held no destination at all and
::    ++issue read the ship's ACTIVE wallet afresh at signing time.  So a
::    %withdrawal role holder could take a request against a wallet the
::    ship had signed for, %link and %activate a wallet of its own during
::    the 24-hour hold, and have the permit pay that one instead: the
::    ship's signature authorized one address and the vault was sent
::    another.  Two things close it, and both are kept: the destination
::    is written down here and read from here, and no wallet of a ship
::    with an open withdrawal may be activated or first-linked at all.
::
::  §26 RED-TEAM FINDING 7, THE BUY-IN CAP (Mike, 17 December 2026).
::  A move in still moves the WHOLE balance (rule 27), but the player
::  names, on the same poke, the most that app's %app-settle may take
::  out of it for the session.  out and in count what settlements have
::  taken from and given to this holder in this app since the session
::  began; a settlement is refused if it would make out exceed in + cap,
::  so winnings may be lost again but never more than the cap beyond
::  them.  A holder who never moved in (the house, paid its fee) has a
::  cap of 0: it can give back what settlements gave it and nothing
::  more.  The session ends when %move-out takes the balance out.
::
+$  buy-in  [cap=@ud out=@ud in=@ud]
::
+$  withdrawal
  $:  who=ship
      amt=@ud
      when=@da
      to=@ux
  ==
::  §12 THE MINT ESCROW VAULT (rule 15 as Mike put it, 13 December 2026:
::  "every movement gets a signed receipt").  Every receipt and every
::  signed withdrawal permit is kept FOR EVER: nothing in this ledger
::  deletes one.  ++commit files a receipt for the legs of every entry
::  that moves FHLO, so a movement cannot slip past the vault any more
::  than it can slip past rule 28.
::
::    v r s     the ledger's signature over the receipt's digest, the
::              same secp256k1 shape a withdrawal permit carries.  It is
::              present only when the ledger has a signer; the entry
::              itself is the listed agent's signed instruction either
::              way (rule 10), and the digest proves itself without one.
::
+$  receipt-sig  [v=@ud r=@ux s=@ux]
::  §15 WHAT WAS SOLD (Mike, 13 December 2026).  Escrow will not aid or
::  allow a ship-to-ship transfer within Urbit unless it is a purchase
::  from a vendor, of one of these four things, and every such purchase
::  gets a signed receipt.  A closed union: a purchase that is none of
::  these cannot be written down, so there is no arm through which a
::  bare transfer between ships can be dressed as one.
::
+$  sale  ?(%good %service %subscription %experience)
::  §16 THE LINK MESSAGE (permit point 11).  A wallet is linked only
::  after it signs a message that names the ship, the purpose and an
::  expiry, so a signature cannot be lifted from somewhere else or
::  replayed years later.  deadline is unix seconds, inclusive.
::
+$  link-sig  [deadline=@ud v=@ud r=@ux s=@ux]
::  §15 one recorded flag.  It is a RECORD, never a refusal: the deposit
::  it names was credited in full.
::
::    amt    the base units of FHLO deposited in the window
::    usd6   what that was worth at the last auction clearing price,
::           in tUSD base units (6 dp), which is the only price the
::           kernel knows
::    span   the window it was summed over (24 hours)
::
+$  flag   [when=@da who=ship amt=@ud usd6=@ud span=@dr]
::  the last auction clearing, as the kernel marks FHLO to market:
::  `paid` tUSD base units were paid for `fhlo` base units of FHLO
::
+$  clearing  [paid=@ud fhlo=@ud]
::  something a person has to look at, kept in state and on a scry path
::  because a slog scrolls away
::
+$  notice  [when=@da why=@t]
::  §18 what the escrow sends the SHIP when a withdrawal starts: what is
::  leaving, when the hold runs out, and the exact action that calls it
::  off.  It is derived from the withdrawal itself and from the hold, so
::  it cannot drift from what the kernel will actually accept.
::
::    id      the withdrawal's id, which %withdraw-cancel takes
::    amt     base units on their way out
::    asked   when the request was taken
::    until   when the hold runs out: cancel works up to and including
::            this moment, and the permit can be signed from it
::    text    the whole notice in words the ship can read
::
+$  ship-notice
  $:  id=@t
      who=ship
      amt=@ud
      asked=@da
      until=@da
      text=@t
  ==
::  §27 a withdrawal a person has halted: when, by which ship, and why
::
+$  halt  [when=@da by=ship why=@t]
::  §18 what a reader may see of the hold
::
+$  hold-view  [span=@dr sig=?]
::    seq       the journal sequence this receipt belongs to; the two are
::              one record read two ways, and seq never repeats
::    src       the listed agent whose instruction it was
::    key       the idempotency key the ledger stored
::    id        the caller's own id inside that key ('' if it had none)
::    app       the app the legs name, '' if they name none
::    digest    keccak-256 of ++receipt-text, which is built from the
::              fields below it and from nothing else, so any reader can
::              rebuild it with no ship and no chain
::
+$  receipt
  $:  seq=@ud
      when=@da
      src=ship
      kind=@tas
      key=@t
      id=@t
      app=@tas
      legs=(list leg)
      digest=@ux
      sig=(unit receipt-sig)
  ==
::  a stored permit with the ship it was signed for; the vault's answer
::  about a withdrawal that has already gone final (the proof must
::  outlive the withdrawal, not die with it)
::
+$  vault-permit  [id=@t who=ship =permit]
::  §13 RULE 31, the vendor badge.  A planet's app receives money through
::  escrow only once its business is registered: entity type, state and
::  state business ID (all three public, with a state-registry lookup the
::  app can offer as a button), plus an image or PDF of the business
::  proof, of which escrow stores only the HASH -- so the file can be
::  shown by whoever holds it and any later edit of it shows at once.
::
::    entity    the business entity type, e.g. %llc, %s-corp, %sole-prop.
::              Deliberately an open @tas and not a closed union: the list
::              is a business decision and must stay swappable.
::    state     the US state of registration, e.g. %ca
::    biz-id    the state business ID, shown publicly
::    lookup    the state registry URL for that ID: the public button
::    proof     the hash of the uploaded image or PDF, and its type
::    ein       PRIVATE.  On file, on NO scry path, never journalled and
::              in no receipt: it is kept, and it is never shown.
::
+$  registration
  $:  app=@tas
      who=ship
      entity=@tas
      state=@tas
      biz-id=@t
      lookup=@t
      proof-hash=@ux
      proof-mime=@t
      ein=(unit @t)
  ==
+$  badge  [=registration when=@da by=ship]
::  the badge a reader may see: everything but the EIN, which is on file
::  (has-ein says so) and on no path
::
+$  badge-view
  $:  app=@tas
      who=ship
      entity=@tas
      state=@tas
      biz-id=@t
      lookup=@t
      proof-hash=@ux
      proof-mime=@t
      has-ein=?
      when=@da
      by=ship
  ==
::  §14 THE RE-DEPOSIT PERMIT (Mike, 13 December 2026).  FHLO that was
::  withdrawn may come back, and only under a permit escrow signed: the
::  deposit contract refuses a deposit with no valid permit, so without
::  one the tokens never move at all.
::
::    from      the wallet the contract must take the FHLO from.  It is
::              linked to the depositing ship, which is what "a verified
::              ship" means here: the link is the wallet's own signature.
::    amt       base units, credited 1:1 and never more
::    id        keccak-256 of the ledger's id, the contract's bytes32
::    deadline  unix seconds, inclusive, as the withdrawal permit's is
::
+$  deposit-permit
  $:  from=@ux
      amt=@ud
      id=@ux
      deadline=@ud
      digest=@ux
      v=@ud
      r=@ux
      s=@ux
  ==
+$  deposit-line  [id=@t who=ship =deposit-permit]
::  §6 requests, mark %fhlo-escrow-action
::
::  §25 (rule 45, Mike 16 December 2026) IN-APP CONFIRM.
::
::    An app cannot spend a ship's balance by asking nicely, and it
::    cannot put its own OK button in front of the ship either: a button
::    an app draws is a button an app can press.  So the app asks THIS
::    agent to open a Confirm panel, the panel is escrow's own -- its
::    words, its state, read by the ship from escrow at
::    /x/confirm/[ship] and pushed on /confirm/[ship] -- and the only
::    thing that turns it into a spend is a poke from the paying ship
::    itself.  Urbit authenticates src.bowl and a sender cannot choose
::    who it is, so that one comparison is the authorization, exactly as
::    it is for a move into an app (rule 36).
::
::    nonce    good ONCE.  A nonce that has been asked is not asked
::             again while its request lives (red-team 16: kept until
::             `expires`, then dropped, when the request is dead
::             anyway), so a request cannot be replayed, and
::             app/id is taken once across BOTH roads into a purchase
::             (%confirm and %receipt), so the same charge cannot be
::             paid twice by asking twice.
::    expires  unix seconds, and the panel dies with it.  Doing nothing
::             is how a ship says no: an expired confirm moves nothing.
::             It must be SHORT: no later than ++confirm-life (30
::             minutes) after the request is asked.
::    sig      the vendor's own signature over the purchase, required of
::             every purchase whoever is paying (rule 15).  A confirm is
::             a purchase, so it is signed like one.
::
+$  confirm-req
  $:  app=@tas
      id=@t                                   ::  the app's own id
      who=ship                                ::  the ship that pays
      to=ship                                 ::  the vendor it pays
      amt=@ud
      what=sale
      nonce=@t
      expires=@ud
      sig=(unit receipt-sig)
      ::  RESERVED AND UNBUILT: see +$standing below.  Every request that
      ::  carries one is refused by name.
      standing=(unit standing)
  ==
::  RESERVED SLOT, NOTHING IMPLEMENTS IT (rule 45, Mike's own words: "a
::  reserved slot for a future standing allowance").  A standing
::  allowance would be a ship's advance permission for an app to charge
::  it again without a panel each time -- what a subscription wants,
::  against rule 12's "each subscription charge is a separate purchase
::  with its own signed receipt".  The SLOT is here so that the request
::  type does not change when it is built; the fields are indicative and
::  NO ARM READS ANY OF THEM.  ++ask-why refuses a request carrying one,
::  so the unbuilt feature cannot be half-used by accident.  Building it
::  means saying who may set one, how it is revoked, what it caps and
::  what the ship is shown while it stands -- rules, not fields, and
::  Mike's to give.
::
+$  standing
  $:  every=@dr                               ::  how often a charge may recur
      cap=@ud                                 ::  the most one charge may be
      until=@ud                               ::  unix seconds it dies
  ==
::  a panel that is open: the request, when it was opened and which
::  agent opened it
::
+$  confirm  [req=confirm-req asked=@da by=ship]
::  what the paying ship is shown.  `key` is what its own poke needs
::  ([%confirm app nonce]); `text` is the whole panel in escrow's words,
::  built from the request itself so it cannot drift from what the
::  kernel will accept.
::
+$  panel
  $:  key=@t
      req=confirm-req
      asked=@da
      by=ship
      text=@t
  ==
+$  action
  $%  [%claim-airdrop who=ship l1=?]
      [%promote-l2 who=ship]
      ::  rule 27: a balance moves WHOLE.  No amount field exists on these
      ::  three, so a partial move cannot even be written down.
      ::  §20 (Mike, 14 December 2026) A MOVE IN IS THE PLAYER'S OWN
      ::  POKE, AND NOTHING ELSE.  There is no signature here and no
      ::  expiry: the authority is the Urbit poke, and ++act refuses the
      ::  move unless src.bowl IS who.  An app agent asking for a
      ::  player's balance is refused however well it asks -- which is
      ::  the whole of the threat review's first finding -- and a player
      ::  who has linked no wallet can still play.  who stays in the
      ::  action so that a refusal can name the balance that was asked
      ::  for; it is never read as permission.
      ::  §26 cap: the most this app's %app-settle may take from it,
      ::  net of what it pays back, until the balance moves out
      [%move-in app=@tas who=ship cap=@ud]
      [%move-out app=@tas who=ship]           ::  all of app -> player
      [%move-between from=@tas to=@tas who=ship]
      ::  rules 11-12: a receipt signed by the app's listed agent, naming
      ::  the app; each line debits one holder's app account and credits
      ::  another's.  A cover charge is a line to the vendor.
      ::  sig is the VENDOR's own signature over the purchase (rule 15 as
      ::  Mike put it, 13 December 2026): a moon's payment to a vendor
      ::  counts as a purchase only if the vendor issued the receipt, so a
      ::  moon-paid line is refused without it.  Nobody else needs one,
      ::  and a signature that is offered is always checked.
      ::  what: which of the four things was sold (§15).  EVERY purchase
      ::  carries the vendor's signature now, whoever is paying: a
      ::  ship-to-ship movement that is not a signed purchase from a
      ::  vendor is not something this ledger will aid or allow.
      [%receipt id=@t app=@tas lines=(list [from=ship to=ship amt=@ud]) sig=(unit receipt-sig) what=sale]
      ::  a receipt with one line
      [%transfer id=@t app=@tas from=ship to=ship amt=@ud sig=(unit receipt-sig) what=sale]
      ::  §24 AN APP SETTLES INSIDE ITSELF (Mike, 14 December 2026).
      ::  Rule 12 as amended lets a holder move its whole balance into an
      ::  app "to play under that app's rules, the app giving back what is
      ::  left".  This is the arm those rules settle through, and it is
      ::  DELIBERATELY GENERIC: a game, a tournament, a market, anything
      ::  whose outcome moves value between the holders already inside it.
      ::  The kernel knows nothing of tables, hands or seats; what is
      ::  settled and why is the app's business, and the app's agent
      ::  answers for it.  (Rule 30: Fhloston's own game logic lives in
      ::  Fhloston's repo, never here.)
      ::
      ::  lines: each debits one holder's app account and credits
      ::  another's, so a settlement conserves by construction.  No
      ::  signature is asked for and none would mean anything: a payout is
      ::  not a purchase, there is no vendor, and a winner may be a moon.
      ::  What authorizes it is the poke of the app's LISTED AGENT, and
      ::  what bounds it is that nothing can leave the app this way.
      ::  fee: the app's own charge, which moves to the ACCOUNT OF THE
      ::  AGENT THAT RUNS THE APP, inside the same app, and leaves by
      ::  %move-out like anyone else's.  It is a separate field from the
      ::  lines so that a charge cannot be dressed up as a payout to a
      ::  third party: a fee can only ever be paid to the house.  It does
      ::  NOT go to the reserve -- I3 pins the reserve to the genesis
      ::  reserve less 6,162 a lot, so a credit there is a failed
      ::  invariant -- and it never goes to the LLC, whose revenue is
      ::  stablecoins and never FHLO (rules 19, 20, 28).
      ::  id: the app's own id for this settlement.  Taken once, for ever,
      ::  so the same hand, round or trade can never be settled twice.
      [%app-settle app=@tas id=@t lines=(list [from=ship to=ship amt=@ud]) fee=(list [who=ship amt=@ud])]
      ::  rule 31: a planet's app registers its business before it may
      ::  receive any money through escrow.  Filing it again with a new
      ::  proof hash is how an edited file shows: both stay on record.
      [%register-vendor reg=registration]
      ::  rule 13: a planet grants to its OWN moon, relayed by a %grant
      ::  agent.  There is no take-back (rule 14): no action can express one.
      [%grant id=@t planet=ship moon=ship amt=@ud]
      ::  a ship may link ANY NUMBER of wallets (Mike, 13 December 2026);
      ::  a wallet belongs to one ship only.  The first link a ship makes
      ::  becomes its active wallet; after that %activate chooses, because
      ::  a new link must never silently redirect anybody's withdrawal.
      ::  sig is the WALLET's own signature over the link message, which
      ::  names the ship, the purpose and an expiry (§16, permit point
      ::  11).  While %set-link-sig is on -- it is on at genesis -- a
      ::  link with no signature is refused.
      [%link wallet=@ux who=ship sig=(unit link-sig)]
      [%activate wallet=@ux who=ship]
      ::  red-team finding 18: the old word-of-the-role-holder top-up.  Only
      ::  a sandbox with no top-up contract still takes it (++word-top-up-why).
      [%top-up tx=@ux wallet=@ux amt=@ud]
      ::  finding 18: THE top-up.  %top-up-request signs a TopUp permit for
      ::  a wallet linked to that ship and moves nothing; %top-up-check asks
      ::  both nodes confirms(id) on the top-up contract, and only an answer
      ::  of at least min-confirms from both credits -- the re-deposit's road.
      [%top-up-request id=@t who=ship amt=@ud wallet=@ux]
      [%top-up-check id=@t]
      [%lot-pending auction=@ud who=ship]
      ::  price: the tUSD base units the winner paid for the lot.  It is
      ::  the LAST AUCTION CLEARING PRICE, and the only price the kernel
      ::  knows; §15 marks a re-deposit to market with it.
      [%lot-paid auction=@ud price=@ud]
      [%lot-default auction=@ud]
      ::  §18 (Mike, 14 December 2026) TWO KEYS AND A HOLD.
      ::
      ::  sig       the player's own signature, from the wallet it linked,
      ::            over the amount, the destination and the expiry.  The
      ::            ship's request alone no longer moves money: the second
      ::            key is the wallet's.  Single use, like a move into an
      ::            app -- the key is recorded and never accepted twice.
      ::  deadline  unix seconds that signature expires, inclusive
      [%withdraw-request id=@t who=ship amt=@ud sig=(unit receipt-sig) deadline=@ud]
      ::  §18 the permit for a held withdrawal, which ++withdraw-request
      ::  did not sign: it is signed here, and only once the hold has run
      ::  out, so there is nothing to submit to the vault before then.
      [%withdraw-issue id=@t]
      ::  §18 the ship changed its mind inside the hold.  The balance goes
      ::  straight back, the permit (if a hold-free ledger signed one) is
      ::  dropped, and the journal and the vault both keep the record.
      ::  Once the hold has run out this is refused: by then the permit is
      ::  the withdrawer's to spend, and the ledger cannot take it back.
      [%withdraw-cancel id=@t]
      ::  §27 (Mike, 24 December 2026) A PERSON STOPS THE CLOCK.  When a
      ::  hold runs out the ledger signs the permit by itself; %withdraw-halt
      ::  is how a person stops that, for the ids named or, with ~, for
      ::  every withdrawal still waiting.  It moves no balance.  A permit
      ::  already signed cannot be halted: the vault will pay it.
      ::  %withdraw-release starts it again, and %withdraw-cancel still
      ::  gives the balance back.
      [%withdraw-halt ids=(unit (set @t)) why=@t]
      [%withdraw-release ids=(unit (set @t))]
      [%withdraw-confirm id=@t]
      ::  a withdrawal whose permit has expired unspent (Mike, 13 December
      ::  2026).  This does NOT return the tokens: it asks Ethereum
      ::  whether the vault ever paid that id.  Only a readable "never
      ::  used" sends them back to the ship's ledger balance; a readable
      ::  "used" books them out of custody, where the chain already has
      ::  them; and no readable answer returns nothing at all.
      [%withdraw-expire id=@t]
      ::  §14 re-deposit, OFF by default (%set-deposit).  %deposit-request
      ::  signs a permit for a ship that has withdrawn and for a wallet
      ::  linked to that ship -- and nothing else: no balance moves.
      ::  %deposit-check asks Ethereum how deep the deposit is buried; the
      ::  credit happens only on an answer of at least min-confirms
      ::  blocks, and no answer credits nothing.
      [%deposit-request id=@t who=ship amt=@ud wallet=@ux]
      [%deposit-check id=@t]
      ::  §25 rule 45: the app's listed agent asks for a panel, and the
      ::  PAYING SHIP's own poke is what spends.  %confirm goes round the
      ::  allow-list the way %move-in does -- a payer is not an app agent
      ::  -- and ++act refuses it unless src.bowl is the ship that pays.
      [%confirm-ask req=confirm-req]
      [%confirm app=@tas nonce=@t]
  ==
::  §9 admin, mark %fhlo-escrow-admin, accepted from our only
::
+$  admin
  $%  [%allow who=ship roles=(set role)]
      [%deny who=ship]
      [%set-wallets w1=@ud w2=@ud]            ::  sandbox only
      [%resume ~]
      ::  rules 25 and 28: top-off is built but OFF until counsel signs off
      [%set-top-up on=?]
      ::  the permit's domain, how long one stays live, and the withdrawal
      ::  signer's secret key.  The key is SANDBOX ONLY until Mike says where
      ::  the real one lives (the real signer key comes last): a key in agent
      ::  state is a key in the pier and in every backup.  It is never scried
      ::  and never journalled; only the address it derives is.
      ::  the JSON-RPC node the ledger reads the vault's used[id] with.
      ::  It starts EMPTY, and with no node no expiry ever returns a
      ::  token: not being able to check is the safe answer, not a
      ::  reason to guess.
      [%set-rpc url=@t]
      [%set-permit-domain chain=@ud contract=@ux]
      [%set-permit-window window=@dr]
      ::  §14: the re-deposit switch, off at genesis, and how many blocks
      ::  a deposit must be buried under before it is credited
      [%set-deposit on=?]
      [%set-confirms blocks=@ud]
      ::  §16 THE SECOND NODE (item 5).  Two independent providers must
      ::  AGREE before the ledger acts on anything the chain says.  With
      ::  only one set, no check goes out at all.
      [%set-rpc-2 url=@t]
      ::  §15 the last auction clearing, by hand: `paid` tUSD base units
      ::  for `fhlo` base units.  %lot-paid sets it by itself from then
      ::  on; this is for a ledger whose first lot has not cleared yet.
      [%set-mark paid=@ud fhlo=@ud]
      ::  the flag's threshold in tUSD base units; $9,998 is 9.998e9
      [%set-flag-threshold usd6=@ud]
      ::  §16 permit point 8, §32: the two caps, in base units.  0 is "no
      ::  cap".  per is one permit; day is one ship in 24 hours.  There is
      ::  NO LIFETIME CAP (Mike, 27 December 2026).
      [%set-caps per=@ud day=@ud]
      ::  §16 permit point 3/11: require the wallet's signature to link
      [%set-link-sig on=?]
      ::  §17 the reconcile brake and the reconcile clock.  max is how
      ::  old the last agreement with the chain may be before no permit is
      ::  signed; every is how often the ledger reconciles itself.  0 for
      ::  either is "do not", which is where a test ledger starts.
      [%set-reconcile max=@dr every=@dr]
      ::  §16 permit point 8: the pause.  Nothing is signed while it is
      ::  on -- no withdrawal permit, and so no withdrawal.
      [%set-paused on=?]
      ::  §16 permit point 3: addresses no wallet may ever be linked to
      ::  -- the FHLO token, the withdrawal vault, the deposit contract
      [%set-no-link addrs=(set @ux)]
      ::  §16 permit point 4: while this is on, a withdrawal goes final
      ::  only on the chain's own answer, never on an agent's poke
      [%set-confirm-chain on=?]
      ::  §16 permit point 8 and item 5: the PAUSE and the switch key.
      ::  Once an address is set here, every switch flip must be signed
      ::  by that key -- a key that is not the signer's and not the
      ::  host's -- and each flip leaves a receipt in the vault.
      ::  §16 permit point 5: RECONCILE the ledger against the chain.
      ::  %set-token is the FHLO token's own contract -- the only place a
      ::  custody balance can be read from -- and %reconcile asks both
      ::  nodes what that token says one custody wallet holds.  A figure
      ::  that disagrees with the ledger's is corrected from the chain and
      ::  recorded; if the corrected figure breaks solvency the ledger
      ::  FREEZES and says so, which is the notice Mike asked for.
      [%set-token adr=@ux]
      ::  red-team finding 10 (18 December 2026): the auction's payment
      ::  contract.  Once it is set, %lot-paid credits nothing on the relay's
      ::  word alone: BOTH nodes must read collected(auction) as true there.
      [%set-auction-contract adr=@ux]
      ::  red-team finding 12: the re-deposit contract, which is NOT the
      ::  withdrawal vault (it used to be read at permit-contract), and
      ::  finding 18: the top-up contract.  Guarded settings, journalled;
      ::  no two of the three contracts may share an address.
      [%set-deposit-contract adr=@ux]
      [%set-top-up-contract adr=@ux]
      [%reconcile slot=?(%w1 %w2) adr=@ux]
      [%set-switch-key adr=(unit @ux)]
      [%switch what=@tas on=? deadline=@ud sig=(unit receipt-sig)]
      ::  red-team findings 2 and 6 (17 December 2026): a GUARDED SETTING
      ::  (lib/fhlo-escrow ++setting-of names them) signed by the switch
      ::  key.  Once a key is set this is the only way to change one --
      ::  the nodes, the hold, the caps, the brakes, the roles, and the
      ::  switch key itself, which signs its own successor.
      [%signed a=admin deadline=@ud sig=(unit receipt-sig)]
      ::  §18 the hold every withdrawal waits out, and the wallet
      ::  signature it must carry.  Both are switches, so once a switch
      ::  key is set only that key may loosen them.
      [%set-hold span=@dr]
      [%set-withdraw-sig on=?]
      ::  §28 SANDBOX ONLY: let purchases and app settlements move FHLO
      ::  between ships, so the proofs can still run that code.  A go-live
      ::  ledger refuses it, so there it is off and stays off.
      [%set-ship-moves on=?]
      [%set-withdrawal-signer key=(unit @ux)]   ::  sandbox only
      [%test-skew acct=account amt=@ud]       ::  sandbox only
      ::  §20 SANDBOX ONLY, and there is exactly one reason for it: a
      ::  proof needs a player's balance INSIDE an app, and the real
      ::  %move-in takes only that player's own poke, which a thread
      ::  running on the host cannot send for ~sampel-palnet.  It moves
      ::  the same whole balance by the same legs through ++commit, under
      ::  its own journal kind, so no test entry can ever be read as a
      ::  player's own move.  A go-live ledger refuses it: the sandbox
      ::  flag is born from ++go-live and no arm can flip it.
      [%test-move-in app=@tas who=ship cap=@ud]   ::  sandbox only
      [%reset ~]                              ::  sandbox only
  ==
::  §10 state.  %1 is the oldest ledger this kernel loads.  The %0 that
::  came before it carried a game's own accounts and a game's role, which
::  the kernel spec puts outside the kernel; the kernel therefore no
::  longer defines that shape and ++on-load refuses a %0 state in words
::  rather than guessing at it.  Its converter belongs with the game that
::  needs it.  (A changed shape under an unchanged label is what crashes
::  ++on-load, so %1 and %2 are never edited in place.)
::
+$  state-1
  $:  %1
      balances=(map account @ud)
      genesis=@ud
      genesis-reserve=@ud
      total-in=@ud
      wallets=[w1=@ud w2=@ud]
      allow=(map ship (set role))
      used=(set [@tas @t])                    ::  idempotency keys
      links=(map @ux ship)
      pending-lots=(map @ud ship)
      lots-sold=@ud
      withdrawals=(map @t [who=ship amt=@ud])
      journal=((mop @ud entry) lth)
      next-seq=@ud
      halted=(unit [when=@da why=@t])
      sandbox=?
      ::  rules 25, 28: %top-up is refused while this is |, and it starts |
      top-up=?
  ==
+$  state-2
  $:  %2
      balances=(map account @ud)
      genesis=@ud
      genesis-reserve=@ud
      total-in=@ud
      wallets=[w1=@ud w2=@ud]
      allow=(map ship (set role))
      used=(set [@tas @t])                    ::  idempotency keys
      links=(map @ux ship)
      pending-lots=(map @ud ship)
      lots-sold=@ud
      withdrawals=(map @t [who=ship amt=@ud])
      journal=((mop @ud entry) lth)
      next-seq=@ud
      halted=(unit [when=@da why=@t])
      sandbox=?
      ::  rules 25, 28: %top-up is refused while this is |, and it starts |
      top-up=?
      ::  the withdrawal permits.  signer-key is the secret the ledger signs
      ::  with, and it leaves the pier by no path at all; signer-address is
      ::  what it derives, and what FhloWithdrawal.sol holds.  permit-chain and
      ::  permit-contract are the EIP-712 domain; permit-window is how long a
      ::  fresh permit stays live, so how long a pending withdrawal cannot be
      ::  voided.  permits is keyed on the ledger id and holds no balance.
      signer-key=(unit @ux)
      signer-address=(unit @ux)
      permit-chain=@ud
      permit-contract=@ux
      permit-window=@dr
      permits=(map @t permit)
  ==
::  state-3 (Mike, 13 December 2026): many wallets with one active for
::  withdrawal, a node to read the vault with, the time each withdrawal
::  was asked for (so a withdrawal with no permit still has a window),
::  and the expiry checks in flight.
::
+$  state-3
  $:  %3
      balances=(map account @ud)
      genesis=@ud
      genesis-reserve=@ud
      total-in=@ud
      wallets=[w1=@ud w2=@ud]
      allow=(map ship (set role))
      used=(set [@tas @t])
      links=(map @ux ship)                    ::  wallet -> its one ship
      ::  a ship's active wallet: the one a permit pays, and the only one
      active=(map ship @ux)
      pending-lots=(map @ud ship)
      lots-sold=@ud
      withdrawals=(map @t [who=ship amt=@ud when=@da])
      journal=((mop @ud entry) lth)
      next-seq=@ud
      halted=(unit [when=@da why=@t])
      sandbox=?
      top-up=?
      signer-key=(unit @ux)
      signer-address=(unit @ux)
      permit-chain=@ud
      permit-contract=@ux
      permit-window=@dr
      permits=(map @t permit)
      ::  the node for eth_call, '' until an admin sets one
      rpc=@t
      ::  an expiry check in flight: id -> when it was sent, so a read
      ::  that never comes back can be asked again instead of jamming
      checking=(map @t @da)
  ==
::  state-4 (13 December 2026): the permanent receipt vault (rule 15),
::  the vendor badges (rule 31), and the permit-gated re-deposit, whose
::  switch starts OFF.  Nothing is ever deleted from the vault, from the
::  badge record or from either map of permits -- a proof that dies when
::  the thing it proves goes final is no proof.
::
+$  state-4
  $:  %4
      balances=(map account @ud)
      genesis=@ud
      genesis-reserve=@ud
      total-in=@ud
      wallets=[w1=@ud w2=@ud]
      allow=(map ship (set role))
      used=(set [@tas @t])
      links=(map @ux ship)
      active=(map ship @ux)
      pending-lots=(map @ud ship)
      lots-sold=@ud
      withdrawals=(map @t [who=ship amt=@ud when=@da])
      journal=((mop @ud entry) lth)
      next-seq=@ud
      halted=(unit [when=@da why=@t])
      sandbox=?
      top-up=?
      signer-key=(unit @ux)
      signer-address=(unit @ux)
      permit-chain=@ud
      permit-contract=@ux
      permit-window=@dr
      ::  the withdrawal permits, kept FOR EVER: %withdraw-confirm used
      ::  to delete the permit, which destroyed the proof at the moment
      ::  it became final (gap 2 of withdrawal-metamask-shape.md)
      permits=(map @t permit)
      ::  which ship each permit was signed for, so the vault can still
      ::  answer "show me everything of mine" once a withdrawal is final
      ::  and its pending record is gone
      permit-who=(map @t ship)
      rpc=@t
      checking=(map @t @da)
      ::  §12 the vault: seq -> the signed receipt for that entry's legs,
      ::  and three indices so it can be searched rather than scanned
      vault=((mop @ud receipt) lth)
      by-key=(jar @t @ud)                     ::  a receipt's own id
      by-ship=(jar ship @ud)                  ::  every ship its legs name
      by-app=(jar @tas @ud)                   ::  the app its legs name
      ::  §13 rule 31: an app's badges, newest first.  A re-registration
      ::  is pushed on top and the old one stays, so an edited proof file
      ::  shows as a changed hash with the old hash still on record.
      badges=(jar @tas badge)
      ::  §14 the re-deposit.  deposit is the switch and it starts OFF:
      ::  with it off no deposit permit is signed at all.  out is what
      ::  each ship has taken out of custody, which is the most it can
      ::  ever put back -- escrow credits only FHLO it paid out itself,
      ::  so there is no buy-back in this and cannot be (rule 22).
      deposit=?
      min-confirms=@ud
      out=(map ship @ud)
      deposits=(map @t [who=ship amt=@ud wallet=@ux when=@da])
      deposit-permits=(map @t deposit-permit)
      depositing=(map @t @da)
  ==
::  state-5 (13 December 2026, Mike's answers): the re-deposit has no
::  ceiling any more.  A re-deposit up to what the ship has withdrawn
::  through escrow credits as normal; the amount above that history is
::  recorded on chain-confirm, with its receipt in the vault, and waits
::  in [%held who] for a manual release.  No price is used anywhere in
::  this: FHLO is compared with FHLO.
::
::  the accounts a %5 ledger had: ours, plus the %held account the hold
::  lived in for one day (13 December 2026).  The hold is gone from the
::  kernel, but a %5 state on disk still carries the KEY, so %5 must be
::  read with the union it was written with -- a migration that cannot
::  read the old shape is not a migration.
::
+$  account-5
  $%  [%airdrop-pool ~]
      [%reserve ~]
      [%llc ~]
      [%withdrawn ~]
      [%l2-reserved who=ship]
      [%player who=ship]
      [%app app=@tas who=ship]
      [%unmatched wallet=@ux]
      [%withdrawal-pending who=ship]
      [%held who=ship]
  ==
::  and the shapes that carry an account inside them.  A state is read
::  with the TYPE it was written with, so %5's journal and vault must be
::  declared with account-5 even where no entry ever named the account.
::
+$  leg-5      [from=(unit account-5) to=account-5 amt=@ud]
+$  entry-5    [seq=@ud when=@da src=ship kind=@tas key=@t legs=(list leg-5)]
+$  receipt-5
  $:  seq=@ud
      when=@da
      src=ship
      kind=@tas
      key=@t
      id=@t
      app=@tas
      legs=(list leg-5)
      digest=@ux
      sig=(unit receipt-sig)
  ==
+$  state-5
  $:  %5
      balances=(map account-5 @ud)
      genesis=@ud
      genesis-reserve=@ud
      total-in=@ud
      wallets=[w1=@ud w2=@ud]
      allow=(map ship (set role))
      used=(set [@tas @t])
      links=(map @ux ship)
      active=(map ship @ux)
      pending-lots=(map @ud ship)
      lots-sold=@ud
      withdrawals=(map @t [who=ship amt=@ud when=@da])
      journal=((mop @ud entry-5) lth)
      next-seq=@ud
      halted=(unit [when=@da why=@t])
      sandbox=?
      top-up=?
      signer-key=(unit @ux)
      signer-address=(unit @ux)
      permit-chain=@ud
      permit-contract=@ux
      permit-window=@dr
      permits=(map @t permit)
      permit-who=(map @t ship)
      rpc=@t
      checking=(map @t @da)
      vault=((mop @ud receipt-5) lth)
      by-key=(jar @t @ud)
      by-ship=(jar ship @ud)
      by-app=(jar @tas @ud)
      badges=(jar @tas badge)
      deposit=?
      min-confirms=@ud
      ::  THE WITHDRAWAL HISTORY, two numbers that mean two things.
      ::  withdrew is every base unit a ship has ever taken out through
      ::  escrow and never falls: it is the gate, because only a ship
      ::  that has withdrawn re-deposits at all.  out is what it has not
      ::  yet put back, and that is how much of a re-deposit credits at
      ::  once; above it the rest is held, and nothing is REFUSED for
      ::  being above it (Mike, 13 December 2026: "no cap").
      withdrew=(map ship @ud)
      out=(map ship @ud)
      deposits=(map @t [who=ship amt=@ud wallet=@ux when=@da])
      deposit-permits=(map @t deposit-permit)
      depositing=(map @t @da)
      ::  the held part of a confirmed re-deposit, by its ledger id: in
      ::  custody, uncredited, and flagged until %release-held
      holds=(map @t [who=ship amt=@ud when=@da])
  ==
::  state-6 (Mike, 13 December 2026).  THE HOLD IS GONE: a confirmed
::  re-deposit credits in full, any amount, and what the ledger does
::  instead is RECORD a flag when one ship's re-deposits, marked to
::  market at the last auction clearing price, reach the threshold in any
::  rolling 24 hours.  Nothing is refused for it and nothing waits on a
::  person.  The re-deposit switch is still off, and nothing is ever
::  bought back.  The rest of what %6 adds is the twelve permit points:
::  a second node that must agree, the three caps, the pause, the switch
::  key, the link signature and the notices a person must read.
::
+$  state-6
  $:  %6
      balances=(map account @ud)
      genesis=@ud
      genesis-reserve=@ud
      total-in=@ud
      wallets=[w1=@ud w2=@ud]
      allow=(map ship (set role))
      used=(set [@tas @t])
      links=(map @ux ship)
      active=(map ship @ux)
      pending-lots=(map @ud ship)
      lots-sold=@ud
      withdrawals=(map @t [who=ship amt=@ud when=@da])
      journal=((mop @ud entry) lth)
      next-seq=@ud
      halted=(unit [when=@da why=@t])
      sandbox=?
      top-up=?
      signer-key=(unit @ux)
      signer-address=(unit @ux)
      permit-chain=@ud
      permit-contract=@ux
      permit-window=@dr
      permits=(map @t permit)
      permit-who=(map @t ship)
      rpc=@t
      checking=(map @t @da)
      vault=((mop @ud receipt) lth)
      by-key=(jar @t @ud)
      by-ship=(jar ship @ud)
      by-app=(jar @tas @ud)
      badges=(jar @tas badge)
      deposit=?
      min-confirms=@ud
      withdrew=(map ship @ud)
      out=(map ship @ud)
      deposits=(map @t [who=ship amt=@ud wallet=@ux when=@da])
      deposit-permits=(map @t deposit-permit)
      depositing=(map @t @da)
      ::  §15 what each purchase was for, by its ledger key (app/id).
      ::  The vendor's signature covers it, so this is the ledger's own
      ::  copy of a fact the signature already binds.
      sales=(map @t sale)
      ::  §15 the flag.  mark is the last auction clearing price;
      ::  deposit-log is each ship's confirmed re-deposits, pruned to the
      ::  window; flags is what has been recorded, newest first.
      ::  `marked`, not `mark`: an agent's state faces are in scope all
      ::  through it, and `mark` is a type zuse defines (a file's kind).
      marked=(unit clearing)
      flag-usd6=@ud
      flag-span=@dr
      deposit-log=(map ship (list [when=@da amt=@ud]))
      flags=(list flag)
      ::  §16 the second node, and the answers waiting for their pair.
      ::  A chain answer is acted on only when both nodes gave the same
      ::  one; each entry is keyed by the kind of check and the id.
      rpc2=@t
      answers=(map [@tas @t] [one=(unit (unit @ud)) two=(unit (unit @ud))])
      ::  §16 the caps (0 is no cap), the asks inside the day, the pause
      cap-permit=@ud
      cap-day=@ud
      cap-life=@ud
      asked=(map ship (list [when=@da amt=@ud]))
      paused=?
      ::  §16 the separate key every switch flip must be signed by, the
      ::  link-signature requirement, and the chain-only confirmation
      switch-address=(unit @ux)
      link-sig=?
      confirm-chain=?
      ::  what a person must look at, newest first
      notices=(list notice)
      ::  addresses no wallet may be linked to
      no-link=(set @ux)
      ::  §16 point 5: the FHLO token contract (0x0 = unset, and then no
      ::  reconciliation can start), and the reconciliations in flight,
      ::  one per custody wallet slot
      token=@ux
      reconciling=(map @tas [adr=@ux when=@da])
  ==
::  state-7 (Mike, 14 December 2026).  The threat review of 14 December
::  found three things this adds: a move into an app now needs the
::  PLAYER'S own signature (move-sig), the ledger remembers when the
::  chain last agreed about custody and refuses to sign a permit on a
::  stale agreement (reconciled, reconcile-max), and it keeps the address
::  each custody slot was reconciled against so its own clock can ask
::  again (custody-adr, reconcile-every).  Nothing in %6 is dropped.
::
+$  state-7
  $:  %7
      balances=(map account @ud)
      genesis=@ud
      genesis-reserve=@ud
      total-in=@ud
      wallets=[w1=@ud w2=@ud]
      allow=(map ship (set role))
      used=(set [@tas @t])
      links=(map @ux ship)
      active=(map ship @ux)
      pending-lots=(map @ud ship)
      lots-sold=@ud
      withdrawals=(map @t [who=ship amt=@ud when=@da])
      journal=((mop @ud entry) lth)
      next-seq=@ud
      halted=(unit [when=@da why=@t])
      sandbox=?
      top-up=?
      signer-key=(unit @ux)
      signer-address=(unit @ux)
      permit-chain=@ud
      permit-contract=@ux
      permit-window=@dr
      permits=(map @t permit)
      permit-who=(map @t ship)
      rpc=@t
      checking=(map @t @da)
      vault=((mop @ud receipt) lth)
      by-key=(jar @t @ud)
      by-ship=(jar ship @ud)
      by-app=(jar @tas @ud)
      badges=(jar @tas badge)
      deposit=?
      min-confirms=@ud
      withdrew=(map ship @ud)
      out=(map ship @ud)
      deposits=(map @t [who=ship amt=@ud wallet=@ux when=@da])
      deposit-permits=(map @t deposit-permit)
      depositing=(map @t @da)
      ::  §15 what each purchase was for, by its ledger key (app/id).
      ::  The vendor's signature covers it, so this is the ledger's own
      ::  copy of a fact the signature already binds.
      sales=(map @t sale)
      ::  §15 the flag.  mark is the last auction clearing price;
      ::  deposit-log is each ship's confirmed re-deposits, pruned to the
      ::  window; flags is what has been recorded, newest first.
      ::  `marked`, not `mark`: an agent's state faces are in scope all
      ::  through it, and `mark` is a type zuse defines (a file's kind).
      marked=(unit clearing)
      flag-usd6=@ud
      flag-span=@dr
      deposit-log=(map ship (list [when=@da amt=@ud]))
      flags=(list flag)
      ::  §16 the second node, and the answers waiting for their pair.
      ::  A chain answer is acted on only when both nodes gave the same
      ::  one; each entry is keyed by the kind of check and the id.
      rpc2=@t
      answers=(map [@tas @t] [one=(unit (unit @ud)) two=(unit (unit @ud))])
      ::  §16 the caps (0 is no cap), the asks inside the day, the pause
      cap-permit=@ud
      cap-day=@ud
      cap-life=@ud
      asked=(map ship (list [when=@da amt=@ud]))
      paused=?
      ::  §16 the separate key every switch flip must be signed by, the
      ::  link-signature requirement, and the chain-only confirmation
      switch-address=(unit @ux)
      link-sig=?
      confirm-chain=?
      ::  what a person must look at, newest first
      notices=(list notice)
      ::  addresses no wallet may be linked to
      no-link=(set @ux)
      ::  §16 point 5: the FHLO token contract (0x0 = unset, and then no
      ::  reconciliation can start), and the reconciliations in flight,
      ::  one per custody wallet slot
      token=@ux
      reconciling=(map @tas [adr=@ux when=@da])
      ::  §17 (Mike, 14 December 2026) THE RECONCILE MEMORY AND BRAKE.
      ::
      ::    custody-adr  the address each slot was last reconciled
      ::                 against, remembered so the ledger's own clock can
      ::                 ask again without a person naming it afresh
      ::    reconciled   when the chain last AGREED about each slot; this
      ::                 is what "stale" is measured from, and only an
      ::                 agreement sets it, never a correction
      ::    reconcile-max    how old that agreement may be before no
      ::                     withdrawal permit is signed (0: do not check)
      ::    reconcile-every  how often the ledger reconciles itself
      ::                     (0: no clock, which is where a test starts)
      ::    move-sig     §17: a move into an app needs the player's own
      ::                 signature.  On at genesis.
      custody-adr=(map @tas @ux)
      reconciled=(map @tas @da)
      reconcile-max=@dr
      reconcile-every=@dr
      move-sig=?
      ::    next-tick  when the reconcile clock next fires, so a reload
      ::               does not leave two clocks running
      next-tick=(unit @da)
  ==
::
::  §18 (Mike, 14 December 2026) %8 adds the 24-hour hold and the
::  wallet signature a withdrawal must carry.  A ledger carried over from
::  %7 starts with NEITHER on (hold 0, withdraw-sig off), so nothing a
::  running ledger was doing changes under it; the go-live build is born
::  with both.
::
+$  state-8
  $:  %8
      balances=(map account @ud)
      genesis=@ud
      genesis-reserve=@ud
      total-in=@ud
      wallets=[w1=@ud w2=@ud]
      allow=(map ship (set role))
      used=(set [@tas @t])
      links=(map @ux ship)
      active=(map ship @ux)
      pending-lots=(map @ud ship)
      lots-sold=@ud
      withdrawals=(map @t [who=ship amt=@ud when=@da])
      journal=((mop @ud entry) lth)
      next-seq=@ud
      halted=(unit [when=@da why=@t])
      sandbox=?
      top-up=?
      signer-key=(unit @ux)
      signer-address=(unit @ux)
      permit-chain=@ud
      permit-contract=@ux
      permit-window=@dr
      permits=(map @t permit)
      permit-who=(map @t ship)
      rpc=@t
      checking=(map @t @da)
      vault=((mop @ud receipt) lth)
      by-key=(jar @t @ud)
      by-ship=(jar ship @ud)
      by-app=(jar @tas @ud)
      badges=(jar @tas badge)
      deposit=?
      min-confirms=@ud
      withdrew=(map ship @ud)
      out=(map ship @ud)
      deposits=(map @t [who=ship amt=@ud wallet=@ux when=@da])
      deposit-permits=(map @t deposit-permit)
      depositing=(map @t @da)
      ::  §15 what each purchase was for, by its ledger key (app/id).
      ::  The vendor's signature covers it, so this is the ledger's own
      ::  copy of a fact the signature already binds.
      sales=(map @t sale)
      ::  §15 the flag.  mark is the last auction clearing price;
      ::  deposit-log is each ship's confirmed re-deposits, pruned to the
      ::  window; flags is what has been recorded, newest first.
      ::  `marked`, not `mark`: an agent's state faces are in scope all
      ::  through it, and `mark` is a type zuse defines (a file's kind).
      marked=(unit clearing)
      flag-usd6=@ud
      flag-span=@dr
      deposit-log=(map ship (list [when=@da amt=@ud]))
      flags=(list flag)
      ::  §16 the second node, and the answers waiting for their pair.
      ::  A chain answer is acted on only when both nodes gave the same
      ::  one; each entry is keyed by the kind of check and the id.
      rpc2=@t
      answers=(map [@tas @t] [one=(unit (unit @ud)) two=(unit (unit @ud))])
      ::  §16 the caps (0 is no cap), the asks inside the day, the pause
      cap-permit=@ud
      cap-day=@ud
      cap-life=@ud
      asked=(map ship (list [when=@da amt=@ud]))
      paused=?
      ::  §16 the separate key every switch flip must be signed by, the
      ::  link-signature requirement, and the chain-only confirmation
      switch-address=(unit @ux)
      link-sig=?
      confirm-chain=?
      ::  what a person must look at, newest first
      notices=(list notice)
      ::  addresses no wallet may be linked to
      no-link=(set @ux)
      ::  §16 point 5: the FHLO token contract (0x0 = unset, and then no
      ::  reconciliation can start), and the reconciliations in flight,
      ::  one per custody wallet slot
      token=@ux
      reconciling=(map @tas [adr=@ux when=@da])
      ::  §17 (Mike, 14 December 2026) THE RECONCILE MEMORY AND BRAKE.
      ::
      ::    custody-adr  the address each slot was last reconciled
      ::                 against, remembered so the ledger's own clock can
      ::                 ask again without a person naming it afresh
      ::    reconciled   when the chain last AGREED about each slot; this
      ::                 is what "stale" is measured from, and only an
      ::                 agreement sets it, never a correction
      ::    reconcile-max    how old that agreement may be before no
      ::                     withdrawal permit is signed (0: do not check)
      ::    reconcile-every  how often the ledger reconciles itself
      ::                     (0: no clock, which is where a test starts)
      ::    move-sig     §17: a move into an app needs the player's own
      ::                 signature.  On at genesis.
      custody-adr=(map @tas @ux)
      reconciled=(map @tas @da)
      reconcile-max=@dr
      reconcile-every=@dr
      move-sig=?
      ::    next-tick  when the reconcile clock next fires, so a reload
      ::               does not leave two clocks running
      next-tick=(unit @da)
      ::  §18 (Mike, 14 December 2026) THE TWO KEYS AND THE HOLD.
      ::
      ::    hold          how long every withdrawal waits between the
      ::                  request and a permit that can pay it out.  0 is
      ::                  no hold, which is where a test ledger starts;
      ::                  the go-live build starts at ~d1.  A held
      ::                  withdrawal has NO permit until %withdraw-issue,
      ::                  so there is nothing to submit to the vault
      ::                  before the hold runs out -- the hold is kept by
      ::                  not signing, not by asking politely.
      ::    withdraw-sig  a withdrawal carries the player's own signature,
      ::                  from the wallet it linked, over the amount, the
      ::                  destination and the expiry.  On at genesis.
      hold=@dr
      withdraw-sig=?
  ==
::  §20 (Mike, 14 December 2026) %9 DROPS move-sig, because the
::  requirement it switched is gone.  A ship may play without a wallet:
::  a move into an app is authorized by the player's own poke instead of
::  by a signature, so there is no longer anything for a switch to turn
::  on or off, and a dead field in a money ledger's state is worse than
::  no field.  ++from-8 drops it and changes nothing else -- no ledger
::  carried over behaves differently, except that moves an app agent
::  used to make for a player are now refused in every build.
::
+$  state-9
  $:  %9
      balances=(map account @ud)
      genesis=@ud
      genesis-reserve=@ud
      total-in=@ud
      wallets=[w1=@ud w2=@ud]
      allow=(map ship (set role))
      used=(set [@tas @t])
      links=(map @ux ship)
      active=(map ship @ux)
      pending-lots=(map @ud ship)
      lots-sold=@ud
      withdrawals=(map @t [who=ship amt=@ud when=@da])
      journal=((mop @ud entry) lth)
      next-seq=@ud
      halted=(unit [when=@da why=@t])
      sandbox=?
      top-up=?
      signer-key=(unit @ux)
      signer-address=(unit @ux)
      permit-chain=@ud
      permit-contract=@ux
      permit-window=@dr
      permits=(map @t permit)
      permit-who=(map @t ship)
      rpc=@t
      checking=(map @t @da)
      vault=((mop @ud receipt) lth)
      by-key=(jar @t @ud)
      by-ship=(jar ship @ud)
      by-app=(jar @tas @ud)
      badges=(jar @tas badge)
      deposit=?
      min-confirms=@ud
      withdrew=(map ship @ud)
      out=(map ship @ud)
      deposits=(map @t [who=ship amt=@ud wallet=@ux when=@da])
      deposit-permits=(map @t deposit-permit)
      depositing=(map @t @da)
      ::  §15 what each purchase was for, by its ledger key (app/id).
      ::  The vendor's signature covers it, so this is the ledger's own
      ::  copy of a fact the signature already binds.
      sales=(map @t sale)
      ::  §15 the flag.  mark is the last auction clearing price;
      ::  deposit-log is each ship's confirmed re-deposits, pruned to the
      ::  window; flags is what has been recorded, newest first.
      ::  `marked`, not `mark`: an agent's state faces are in scope all
      ::  through it, and `mark` is a type zuse defines (a file's kind).
      marked=(unit clearing)
      flag-usd6=@ud
      flag-span=@dr
      deposit-log=(map ship (list [when=@da amt=@ud]))
      flags=(list flag)
      ::  §16 the second node, and the answers waiting for their pair.
      ::  A chain answer is acted on only when both nodes gave the same
      ::  one; each entry is keyed by the kind of check and the id.
      rpc2=@t
      answers=(map [@tas @t] [one=(unit (unit @ud)) two=(unit (unit @ud))])
      ::  §16 the caps (0 is no cap), the asks inside the day, the pause
      cap-permit=@ud
      cap-day=@ud
      cap-life=@ud
      asked=(map ship (list [when=@da amt=@ud]))
      paused=?
      ::  §16 the separate key every switch flip must be signed by, the
      ::  link-signature requirement, and the chain-only confirmation
      switch-address=(unit @ux)
      link-sig=?
      confirm-chain=?
      ::  what a person must look at, newest first
      notices=(list notice)
      ::  addresses no wallet may be linked to
      no-link=(set @ux)
      ::  §16 point 5: the FHLO token contract (0x0 = unset, and then no
      ::  reconciliation can start), and the reconciliations in flight,
      ::  one per custody wallet slot
      token=@ux
      reconciling=(map @tas [adr=@ux when=@da])
      ::  §17 (Mike, 14 December 2026) THE RECONCILE MEMORY AND BRAKE.
      ::
      ::    custody-adr  the address each slot was last reconciled
      ::                 against, remembered so the ledger's own clock can
      ::                 ask again without a person naming it afresh
      ::    reconciled   when the chain last AGREED about each slot; this
      ::                 is what "stale" is measured from, and only an
      ::                 agreement sets it, never a correction
      ::    reconcile-max    how old that agreement may be before no
      ::                     withdrawal permit is signed (0: do not check)
      ::    reconcile-every  how often the ledger reconciles itself
      ::                     (0: no clock, which is where a test starts)
      custody-adr=(map @tas @ux)
      reconciled=(map @tas @da)
      reconcile-max=@dr
      reconcile-every=@dr
      ::    next-tick  when the reconcile clock next fires, so a reload
      ::               does not leave two clocks running
      next-tick=(unit @da)
      ::  §18 (Mike, 14 December 2026) THE TWO KEYS AND THE HOLD.
      ::
      ::    hold          how long every withdrawal waits between the
      ::                  request and a permit that can pay it out.  0 is
      ::                  no hold, which is where a test ledger starts;
      ::                  the go-live build starts at ~d1.  A held
      ::                  withdrawal has NO permit until %withdraw-issue,
      ::                  so there is nothing to submit to the vault
      ::                  before the hold runs out -- the hold is kept by
      ::                  not signing, not by asking politely.
      ::    withdraw-sig  a withdrawal carries the player's own signature,
      ::                  from the wallet it linked, over the amount, the
      ::                  destination and the expiry.  On at genesis.
      hold=@dr
      withdraw-sig=?
  ==
::  state-10 adds the in-app Confirm (rule 45, Mike 16 December 2026).
::
::    confirms  the panels that are open, keyed app/nonce
::    nonces    every nonce ever ASKED, by the same key.  NOTHING IS EVER
::              TAKEN OUT OF IT: that is what makes a nonce single-use,
::              and it has to outlive the panel -- a panel that expired
::              unused must not be re-openable with the same nonce, or
::              the expiry would be a delay rather than a limit.
::
+$  state-10
  $:  %10
      balances=(map account @ud)
      genesis=@ud
      genesis-reserve=@ud
      total-in=@ud
      wallets=[w1=@ud w2=@ud]
      allow=(map ship (set role))
      used=(set [@tas @t])
      links=(map @ux ship)
      active=(map ship @ux)
      pending-lots=(map @ud ship)
      lots-sold=@ud
      withdrawals=(map @t [who=ship amt=@ud when=@da])
      journal=((mop @ud entry) lth)
      next-seq=@ud
      halted=(unit [when=@da why=@t])
      sandbox=?
      top-up=?
      signer-key=(unit @ux)
      signer-address=(unit @ux)
      permit-chain=@ud
      permit-contract=@ux
      permit-window=@dr
      permits=(map @t permit)
      permit-who=(map @t ship)
      rpc=@t
      checking=(map @t @da)
      vault=((mop @ud receipt) lth)
      by-key=(jar @t @ud)
      by-ship=(jar ship @ud)
      by-app=(jar @tas @ud)
      badges=(jar @tas badge)
      deposit=?
      min-confirms=@ud
      withdrew=(map ship @ud)
      out=(map ship @ud)
      deposits=(map @t [who=ship amt=@ud wallet=@ux when=@da])
      deposit-permits=(map @t deposit-permit)
      depositing=(map @t @da)
      sales=(map @t sale)
      marked=(unit clearing)
      flag-usd6=@ud
      flag-span=@dr
      deposit-log=(map ship (list [when=@da amt=@ud]))
      flags=(list flag)
      rpc2=@t
      answers=(map [@tas @t] [one=(unit (unit @ud)) two=(unit (unit @ud))])
      cap-permit=@ud
      cap-day=@ud
      cap-life=@ud
      asked=(map ship (list [when=@da amt=@ud]))
      paused=?
      switch-address=(unit @ux)
      link-sig=?
      confirm-chain=?
      notices=(list notice)
      no-link=(set @ux)
      token=@ux
      reconciling=(map @tas [adr=@ux when=@da])
      custody-adr=(map @tas @ux)
      reconciled=(map @tas @da)
      reconcile-max=@dr
      reconcile-every=@dr
      next-tick=(unit @da)
      hold=@dr
      withdraw-sig=?
      ::  §25 rule 45
      confirms=(map @t confirm)
      nonces=(set @t)
  ==
+$  state-11
  $:  %11
      balances=(map account @ud)
      genesis=@ud
      genesis-reserve=@ud
      total-in=@ud
      wallets=[w1=@ud w2=@ud]
      allow=(map ship (set role))
      used=(set [@tas @t])
      links=(map @ux ship)
      active=(map ship @ux)
      pending-lots=(map @ud ship)
      lots-sold=@ud
      ::  §18 red-team finding 1: the destination rides with it
      withdrawals=(map @t withdrawal)
      journal=((mop @ud entry) lth)
      next-seq=@ud
      halted=(unit [when=@da why=@t])
      sandbox=?
      top-up=?
      signer-key=(unit @ux)
      signer-address=(unit @ux)
      permit-chain=@ud
      permit-contract=@ux
      permit-window=@dr
      permits=(map @t permit)
      permit-who=(map @t ship)
      rpc=@t
      checking=(map @t @da)
      vault=((mop @ud receipt) lth)
      by-key=(jar @t @ud)
      by-ship=(jar ship @ud)
      by-app=(jar @tas @ud)
      badges=(jar @tas badge)
      deposit=?
      min-confirms=@ud
      withdrew=(map ship @ud)
      out=(map ship @ud)
      deposits=(map @t [who=ship amt=@ud wallet=@ux when=@da])
      deposit-permits=(map @t deposit-permit)
      depositing=(map @t @da)
      sales=(map @t sale)
      marked=(unit clearing)
      flag-usd6=@ud
      flag-span=@dr
      deposit-log=(map ship (list [when=@da amt=@ud]))
      flags=(list flag)
      rpc2=@t
      answers=(map [@tas @t] [one=(unit (unit @ud)) two=(unit (unit @ud))])
      cap-permit=@ud
      cap-day=@ud
      cap-life=@ud
      asked=(map ship (list [when=@da amt=@ud]))
      paused=?
      switch-address=(unit @ux)
      link-sig=?
      confirm-chain=?
      notices=(list notice)
      no-link=(set @ux)
      token=@ux
      reconciling=(map @tas [adr=@ux when=@da])
      custody-adr=(map @tas @ux)
      reconciled=(map @tas @da)
      reconcile-max=@dr
      reconcile-every=@dr
      next-tick=(unit @da)
      hold=@dr
      withdraw-sig=?
      ::  §25 rule 45
      confirms=(map @t confirm)
      nonces=(set @t)
  ==
::  state-12 adds the buy-in cap (§26, red-team finding 7).
::
+$  state-12
  $:  %12
      balances=(map account @ud)
      genesis=@ud
      genesis-reserve=@ud
      total-in=@ud
      wallets=[w1=@ud w2=@ud]
      allow=(map ship (set role))
      used=(set [@tas @t])
      links=(map @ux ship)
      active=(map ship @ux)
      pending-lots=(map @ud ship)
      lots-sold=@ud
      ::  §18 red-team finding 1: the destination rides with it
      withdrawals=(map @t withdrawal)
      journal=((mop @ud entry) lth)
      next-seq=@ud
      halted=(unit [when=@da why=@t])
      sandbox=?
      top-up=?
      signer-key=(unit @ux)
      signer-address=(unit @ux)
      permit-chain=@ud
      permit-contract=@ux
      permit-window=@dr
      permits=(map @t permit)
      permit-who=(map @t ship)
      rpc=@t
      checking=(map @t @da)
      vault=((mop @ud receipt) lth)
      by-key=(jar @t @ud)
      by-ship=(jar ship @ud)
      by-app=(jar @tas @ud)
      badges=(jar @tas badge)
      deposit=?
      min-confirms=@ud
      withdrew=(map ship @ud)
      out=(map ship @ud)
      deposits=(map @t [who=ship amt=@ud wallet=@ux when=@da])
      deposit-permits=(map @t deposit-permit)
      depositing=(map @t @da)
      sales=(map @t sale)
      marked=(unit clearing)
      flag-usd6=@ud
      flag-span=@dr
      deposit-log=(map ship (list [when=@da amt=@ud]))
      flags=(list flag)
      rpc2=@t
      answers=(map [@tas @t] [one=(unit (unit @ud)) two=(unit (unit @ud))])
      cap-permit=@ud
      cap-day=@ud
      cap-life=@ud
      asked=(map ship (list [when=@da amt=@ud]))
      paused=?
      switch-address=(unit @ux)
      link-sig=?
      confirm-chain=?
      notices=(list notice)
      no-link=(set @ux)
      token=@ux
      reconciling=(map @tas [adr=@ux when=@da])
      custody-adr=(map @tas @ux)
      reconciled=(map @tas @da)
      reconcile-max=@dr
      reconcile-every=@dr
      next-tick=(unit @da)
      hold=@dr
      withdraw-sig=?
      ::  §25 rule 45
      confirms=(map @t confirm)
      nonces=(set @t)
      ::  §26 red-team finding 7: the buy-in cap of each holder in each app
      buy-ins=(map [@tas ship] buy-in)
  ==
::  state-13 adds the auction payment check (red-team finding 10).
::
+$  state-13
  $:  %13
      balances=(map account @ud)
      genesis=@ud
      genesis-reserve=@ud
      total-in=@ud
      wallets=[w1=@ud w2=@ud]
      allow=(map ship (set role))
      used=(set [@tas @t])
      links=(map @ux ship)
      active=(map ship @ux)
      pending-lots=(map @ud ship)
      lots-sold=@ud
      ::  §18 red-team finding 1: the destination rides with it
      withdrawals=(map @t withdrawal)
      journal=((mop @ud entry) lth)
      next-seq=@ud
      halted=(unit [when=@da why=@t])
      sandbox=?
      top-up=?
      signer-key=(unit @ux)
      signer-address=(unit @ux)
      permit-chain=@ud
      permit-contract=@ux
      permit-window=@dr
      permits=(map @t permit)
      permit-who=(map @t ship)
      rpc=@t
      checking=(map @t @da)
      vault=((mop @ud receipt) lth)
      by-key=(jar @t @ud)
      by-ship=(jar ship @ud)
      by-app=(jar @tas @ud)
      badges=(jar @tas badge)
      deposit=?
      min-confirms=@ud
      withdrew=(map ship @ud)
      out=(map ship @ud)
      deposits=(map @t [who=ship amt=@ud wallet=@ux when=@da])
      deposit-permits=(map @t deposit-permit)
      depositing=(map @t @da)
      sales=(map @t sale)
      marked=(unit clearing)
      flag-usd6=@ud
      flag-span=@dr
      deposit-log=(map ship (list [when=@da amt=@ud]))
      flags=(list flag)
      rpc2=@t
      answers=(map [@tas @t] [one=(unit (unit @ud)) two=(unit (unit @ud))])
      cap-permit=@ud
      cap-day=@ud
      cap-life=@ud
      asked=(map ship (list [when=@da amt=@ud]))
      paused=?
      switch-address=(unit @ux)
      link-sig=?
      confirm-chain=?
      notices=(list notice)
      no-link=(set @ux)
      token=@ux
      reconciling=(map @tas [adr=@ux when=@da])
      custody-adr=(map @tas @ux)
      reconciled=(map @tas @da)
      reconcile-max=@dr
      reconcile-every=@dr
      next-tick=(unit @da)
      hold=@dr
      withdraw-sig=?
      ::  §25 rule 45
      confirms=(map @t confirm)
      nonces=(set @t)
      ::  §26 red-team finding 7: the buy-in cap of each holder in each app
      buy-ins=(map [@tas ship] buy-in)
      ::  red-team finding 10: the auction payment contract, and the lots
      ::  whose payment both nodes are being asked about (price, asked at)
      auction-contract=@ux
      collecting=(map @ud [price=@ud when=@da])
  ==
::  state-14: Confirm codes EXPIRE (red-team finding 16, Mike 18 December
::  2026: "Expiration sounds much better").  `nonces` was a set kept for
::  ever; it is now each used code with the unix second it expires, and
::  a code is dropped once that second has passed.  Nothing is lost by
::  dropping it: the request it came on has expired too, and ++ask-why
::  refuses an expired request whatever its nonce.  Every request must
::  expire within ++confirm-life of being asked, so the list stays short.
::
+$  state-14
  $:  %14
      balances=(map account @ud)
      genesis=@ud
      genesis-reserve=@ud
      total-in=@ud
      wallets=[w1=@ud w2=@ud]
      allow=(map ship (set role))
      used=(set [@tas @t])
      links=(map @ux ship)
      active=(map ship @ux)
      pending-lots=(map @ud ship)
      lots-sold=@ud
      ::  §18 red-team finding 1: the destination rides with it
      withdrawals=(map @t withdrawal)
      journal=((mop @ud entry) lth)
      next-seq=@ud
      halted=(unit [when=@da why=@t])
      sandbox=?
      top-up=?
      signer-key=(unit @ux)
      signer-address=(unit @ux)
      permit-chain=@ud
      permit-contract=@ux
      permit-window=@dr
      permits=(map @t permit)
      permit-who=(map @t ship)
      rpc=@t
      checking=(map @t @da)
      vault=((mop @ud receipt) lth)
      by-key=(jar @t @ud)
      by-ship=(jar ship @ud)
      by-app=(jar @tas @ud)
      badges=(jar @tas badge)
      deposit=?
      min-confirms=@ud
      withdrew=(map ship @ud)
      out=(map ship @ud)
      deposits=(map @t [who=ship amt=@ud wallet=@ux when=@da])
      deposit-permits=(map @t deposit-permit)
      depositing=(map @t @da)
      sales=(map @t sale)
      marked=(unit clearing)
      flag-usd6=@ud
      flag-span=@dr
      deposit-log=(map ship (list [when=@da amt=@ud]))
      flags=(list flag)
      rpc2=@t
      answers=(map [@tas @t] [one=(unit (unit @ud)) two=(unit (unit @ud))])
      cap-permit=@ud
      cap-day=@ud
      cap-life=@ud
      asked=(map ship (list [when=@da amt=@ud]))
      paused=?
      switch-address=(unit @ux)
      link-sig=?
      confirm-chain=?
      notices=(list notice)
      no-link=(set @ux)
      token=@ux
      reconciling=(map @tas [adr=@ux when=@da])
      custody-adr=(map @tas @ux)
      reconciled=(map @tas @da)
      reconcile-max=@dr
      reconcile-every=@dr
      next-tick=(unit @da)
      hold=@dr
      withdraw-sig=?
      ::  §25 rule 45
      confirms=(map @t confirm)
      nonces=(map @t @ud)                     ::  used code -> its expiry
      ::  §26 red-team finding 7: the buy-in cap of each holder in each app
      buy-ins=(map [@tas ship] buy-in)
      ::  red-team finding 10: the auction payment contract, and the lots
      ::  whose payment both nodes are being asked about (price, asked at)
      auction-contract=@ux
      collecting=(map @ud [price=@ud when=@da])
  ==
::  state-15: red-team findings 12 and 18 (18 December 2026).  The
::  re-deposit contract gets its own address (it was read at the vault's)
::  and its own EIP-712 name; top-ups go through a contract of the same
::  proven shape, with their own permits and checks in flight.
::
+$  state-15
  $:  %15
      balances=(map account @ud)
      genesis=@ud
      genesis-reserve=@ud
      total-in=@ud
      wallets=[w1=@ud w2=@ud]
      allow=(map ship (set role))
      used=(set [@tas @t])
      links=(map @ux ship)
      active=(map ship @ux)
      pending-lots=(map @ud ship)
      lots-sold=@ud
      ::  §18 red-team finding 1: the destination rides with it
      withdrawals=(map @t withdrawal)
      journal=((mop @ud entry) lth)
      next-seq=@ud
      halted=(unit [when=@da why=@t])
      sandbox=?
      top-up=?
      signer-key=(unit @ux)
      signer-address=(unit @ux)
      permit-chain=@ud
      permit-contract=@ux
      permit-window=@dr
      permits=(map @t permit)
      permit-who=(map @t ship)
      rpc=@t
      checking=(map @t @da)
      vault=((mop @ud receipt) lth)
      by-key=(jar @t @ud)
      by-ship=(jar ship @ud)
      by-app=(jar @tas @ud)
      badges=(jar @tas badge)
      deposit=?
      min-confirms=@ud
      withdrew=(map ship @ud)
      out=(map ship @ud)
      deposits=(map @t [who=ship amt=@ud wallet=@ux when=@da])
      deposit-permits=(map @t deposit-permit)
      depositing=(map @t @da)
      sales=(map @t sale)
      marked=(unit clearing)
      flag-usd6=@ud
      flag-span=@dr
      deposit-log=(map ship (list [when=@da amt=@ud]))
      flags=(list flag)
      rpc2=@t
      answers=(map [@tas @t] [one=(unit (unit @ud)) two=(unit (unit @ud))])
      cap-permit=@ud
      cap-day=@ud
      cap-life=@ud
      asked=(map ship (list [when=@da amt=@ud]))
      paused=?
      switch-address=(unit @ux)
      link-sig=?
      confirm-chain=?
      notices=(list notice)
      no-link=(set @ux)
      token=@ux
      reconciling=(map @tas [adr=@ux when=@da])
      custody-adr=(map @tas @ux)
      reconciled=(map @tas @da)
      reconcile-max=@dr
      reconcile-every=@dr
      next-tick=(unit @da)
      hold=@dr
      withdraw-sig=?
      ::  §25 rule 45
      confirms=(map @t confirm)
      nonces=(map @t @ud)                     ::  used code -> its expiry
      ::  §26 red-team finding 7: the buy-in cap of each holder in each app
      buy-ins=(map [@tas ship] buy-in)
      ::  red-team finding 10: the auction payment contract, and the lots
      ::  whose payment both nodes are being asked about (price, asked at)
      auction-contract=@ux
      collecting=(map @ud [price=@ud when=@da])
      ::  red-team finding 12: the re-deposit contract, apart from the vault
      deposit-contract=@ux
      ::  red-team finding 18: the top-up contract and the top-up road, the
      ::  same three maps the re-deposit keeps (asked, permits, in flight)
      top-up-contract=@ux
      top-ups=(map @t [who=ship amt=@ud wallet=@ux when=@da])
      top-up-permits=(map @t deposit-permit)
      topping=(map @t @da)
  ==
::  state-16: §27 permits signed by themselves when the hold runs out, and
::  a person's halt; §28 no ship-to-ship transfer but a planet's grant to
::  its own moon (both Mike, 24 December 2026).
::
+$  state-16
  $:  %16
      balances=(map account @ud)
      genesis=@ud
      genesis-reserve=@ud
      total-in=@ud
      wallets=[w1=@ud w2=@ud]
      allow=(map ship (set role))
      used=(set [@tas @t])
      links=(map @ux ship)
      active=(map ship @ux)
      pending-lots=(map @ud ship)
      lots-sold=@ud
      ::  §18 red-team finding 1: the destination rides with it
      withdrawals=(map @t withdrawal)
      journal=((mop @ud entry) lth)
      next-seq=@ud
      halted=(unit [when=@da why=@t])
      sandbox=?
      top-up=?
      signer-key=(unit @ux)
      signer-address=(unit @ux)
      permit-chain=@ud
      permit-contract=@ux
      permit-window=@dr
      permits=(map @t permit)
      permit-who=(map @t ship)
      rpc=@t
      checking=(map @t @da)
      vault=((mop @ud receipt) lth)
      by-key=(jar @t @ud)
      by-ship=(jar ship @ud)
      by-app=(jar @tas @ud)
      badges=(jar @tas badge)
      deposit=?
      min-confirms=@ud
      withdrew=(map ship @ud)
      out=(map ship @ud)
      deposits=(map @t [who=ship amt=@ud wallet=@ux when=@da])
      deposit-permits=(map @t deposit-permit)
      depositing=(map @t @da)
      sales=(map @t sale)
      marked=(unit clearing)
      flag-usd6=@ud
      flag-span=@dr
      deposit-log=(map ship (list [when=@da amt=@ud]))
      flags=(list flag)
      rpc2=@t
      answers=(map [@tas @t] [one=(unit (unit @ud)) two=(unit (unit @ud))])
      cap-permit=@ud
      cap-day=@ud
      cap-life=@ud
      asked=(map ship (list [when=@da amt=@ud]))
      paused=?
      switch-address=(unit @ux)
      link-sig=?
      confirm-chain=?
      notices=(list notice)
      no-link=(set @ux)
      token=@ux
      reconciling=(map @tas [adr=@ux when=@da])
      custody-adr=(map @tas @ux)
      reconciled=(map @tas @da)
      reconcile-max=@dr
      reconcile-every=@dr
      next-tick=(unit @da)
      hold=@dr
      withdraw-sig=?
      ::  §25 rule 45
      confirms=(map @t confirm)
      nonces=(map @t @ud)                     ::  used code -> its expiry
      ::  §26 red-team finding 7: the buy-in cap of each holder in each app
      buy-ins=(map [@tas ship] buy-in)
      ::  red-team finding 10: the auction payment contract, and the lots
      ::  whose payment both nodes are being asked about (price, asked at)
      auction-contract=@ux
      collecting=(map @ud [price=@ud when=@da])
      ::  red-team finding 12: the re-deposit contract, apart from the vault
      deposit-contract=@ux
      ::  red-team finding 18: the top-up contract and the top-up road, the
      ::  same three maps the re-deposit keeps (asked, permits, in flight)
      top-up-contract=@ux
      top-ups=(map @t [who=ship amt=@ud wallet=@ux when=@da])
      top-up-permits=(map @t deposit-permit)
      topping=(map @t @da)
      ::  §27 the withdrawals a person has halted, and the one timer that
      ::  signs what is due (~ when nothing waits)
      halts=(map @t halt)
      next-sign=(unit @da)
      ::  §28 may FHLO pass between ships in any way but a planet's grant?
      ship-moves=?
  ==
::  state-17: §32 no lifetime cap on withdrawals (Mike, 27 December 2026).
::  The one change from state-16 is that cap-life is gone.
::
+$  state-17
  $:  %17
      balances=(map account @ud)
      genesis=@ud
      genesis-reserve=@ud
      total-in=@ud
      wallets=[w1=@ud w2=@ud]
      allow=(map ship (set role))
      used=(set [@tas @t])
      links=(map @ux ship)
      active=(map ship @ux)
      pending-lots=(map @ud ship)
      lots-sold=@ud
      ::  §18 red-team finding 1: the destination rides with it
      withdrawals=(map @t withdrawal)
      journal=((mop @ud entry) lth)
      next-seq=@ud
      halted=(unit [when=@da why=@t])
      sandbox=?
      top-up=?
      signer-key=(unit @ux)
      signer-address=(unit @ux)
      permit-chain=@ud
      permit-contract=@ux
      permit-window=@dr
      permits=(map @t permit)
      permit-who=(map @t ship)
      rpc=@t
      checking=(map @t @da)
      vault=((mop @ud receipt) lth)
      by-key=(jar @t @ud)
      by-ship=(jar ship @ud)
      by-app=(jar @tas @ud)
      badges=(jar @tas badge)
      deposit=?
      min-confirms=@ud
      withdrew=(map ship @ud)
      out=(map ship @ud)
      deposits=(map @t [who=ship amt=@ud wallet=@ux when=@da])
      deposit-permits=(map @t deposit-permit)
      depositing=(map @t @da)
      sales=(map @t sale)
      marked=(unit clearing)
      flag-usd6=@ud
      flag-span=@dr
      deposit-log=(map ship (list [when=@da amt=@ud]))
      flags=(list flag)
      rpc2=@t
      answers=(map [@tas @t] [one=(unit (unit @ud)) two=(unit (unit @ud))])
      cap-permit=@ud
      cap-day=@ud
      asked=(map ship (list [when=@da amt=@ud]))
      paused=?
      switch-address=(unit @ux)
      link-sig=?
      confirm-chain=?
      notices=(list notice)
      no-link=(set @ux)
      token=@ux
      reconciling=(map @tas [adr=@ux when=@da])
      custody-adr=(map @tas @ux)
      reconciled=(map @tas @da)
      reconcile-max=@dr
      reconcile-every=@dr
      next-tick=(unit @da)
      hold=@dr
      withdraw-sig=?
      ::  §25 rule 45
      confirms=(map @t confirm)
      nonces=(map @t @ud)                     ::  used code -> its expiry
      ::  §26 red-team finding 7: the buy-in cap of each holder in each app
      buy-ins=(map [@tas ship] buy-in)
      ::  red-team finding 10: the auction payment contract, and the lots
      ::  whose payment both nodes are being asked about (price, asked at)
      auction-contract=@ux
      collecting=(map @ud [price=@ud when=@da])
      ::  red-team finding 12: the re-deposit contract, apart from the vault
      deposit-contract=@ux
      ::  red-team finding 18: the top-up contract and the top-up road, the
      ::  same three maps the re-deposit keeps (asked, permits, in flight)
      top-up-contract=@ux
      top-ups=(map @t [who=ship amt=@ud wallet=@ux when=@da])
      top-up-permits=(map @t deposit-permit)
      topping=(map @t @da)
      ::  §27 the withdrawals a person has halted, and the one timer that
      ::  signs what is due (~ when nothing waits)
      halts=(map @t halt)
      next-sign=(unit @da)
      ::  §28 may FHLO pass between ships in any way but a planet's grant?
      ship-moves=?
  ==
::  §11 scry results; each amount in base units and whole FHLO
::
::  §17 what a reader may see of the reconcile clock and its brake
::
+$  clock-view
  $:  max=@dr
      every=@dr
      next=(unit @da)
      reconciled=(map @tas @da)
      custody-adr=(map @tas @ux)
  ==
+$  amount  [base=@ud fhlo=@ud]
+$  status  [halted=(unit [when=@da why=@t]) next-seq=@ud sandbox=? top-up=?]
+$  totals
  $:  genesis=amount
      total-in=amount
      custody=amount
      withdrawn=amount
      wallets=[w1=amount w2=amount]
      margin=[short=? amt=amount]             ::  short=& means wallets < custody
      i1=?
      i2=?
      i3=?
  ==
::  the permit settings a reader may see: the secret key is on no path
::
+$  permit-view
  $:  signer=(unit @ux)
      chain=@ud
      contract=@ux
      window=@dr
      typehash=@ux
      domain-separator=@ux
      issued=@ud
  ==
::  one permit, with the ledger id it was signed for
::
+$  permit-line  [id=@t =permit]
::  the re-deposit settings a reader may see (the signer key never is)
::
+$  deposit-view
  $:  on=?
      min-confirms=@ud
      typehash=@ux
      pending=@ud
      issued=@ud
      ::  §15 the flag: how many have been recorded, the threshold they
      ::  are measured against, and the price they are marked at
      flags=@ud
      flag-usd6=@ud
      flag-span=@dr
      mark=(unit clearing)
  ==
::  one pending re-deposit, as a reader sees it
::
+$  deposit-status  [id=@t who=ship amt=@ud wallet=@ux when=@da]
::  one held re-deposit, waiting for a manual release
::
::  one recorded flag, as a reader sees it
+$  flag-line  [=flag]
::  §16 what a reader may see of the permit's limits and switches.  No
::  key, no address of the signer's: the switch key's address only, so a
::  reader can check a flip's signature for themselves.
::
+$  guard-view
  $:  rpc-two=?
      cap-permit=@ud
      cap-day=@ud
      paused=?
      switch-address=(unit @ux)
      link-sig=?
      confirm-chain=?
      notices=@ud
      no-link=@ud
  ==
::  §16 point 5: what a person can see of the reconciliation -- the token
::  it reads, and which custody wallets are being asked about right now.
::
+$  reconcile-view
  $:  token=@ux
      in-flight=(map @tas [adr=@ux when=@da])
  ==
::  §26 one holder's buy-in in one app: what is left is what a
::  settlement may still take from it, net
+$  buy-in-view  [cap=@ud out=@ud in=@ud left=@ud]
+$  reserve-check
  [genesis-reserve=amount reserve=amount lots-sold=@ud ok=?]
--
