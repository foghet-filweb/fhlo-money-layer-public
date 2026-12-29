# FHLO kernel spec

Approved by Mike, 11 December 2026, 2:03 PM PT. Thirty stipulations, recorded verbatim, with two
additions of 13 December 2026 below them -- rule 31 (the vendor badge) and rule 32 (the vendor
rule) -- and four of 14 December 2026: rules 33, 34 and 35 (the three withdrawal protections)
and rule 36 (no wallet to claim or play).

1. FHLO is tokens on Urbit, kept as entries in one escrow ledger on the minting star.
2. All FHLO is minted once, on ~rap-nem, using our own fixed-supply contract. *(Reworded 24 December 2026 UTC; it read "using Slab as an outside service". Mike: "I'm not going to give them 10% and our elegant formula requires that SA/V calculation. Let's make our own code." The contract is `contracts/FhloToken.sol` on the escrow repo's `fhlo-mint-contract` branch; record `proof/mint-contract-20261224.txt`.)*
3. Total supply is 26,467,541,648,250 FHLO.
4. No Slab or tocwex code is copied or adapted into any Fhloston repo.
5. There is one airdrop, ever: 6,162 FHLO per Azimuth point, claimed once.
6. Claims go through the 0.007%-mint claim app; an L1 point claims once running and checked in with the minting star.
7. An L2 point's share is set aside in reserve; it can claim only once it is on L1.
8. Moons and comets get no airdrop.
9. A claimed balance moves whole into escrow.
10. Balances change only by signed instructions from a listed escrow agent, under fixed rules, with no arbitrators or judgment calls.
11. There are no direct transfers: every transfer has an escrow agent in between and a signed receipt.
12. A transfer between two L1 planets goes only through an escrow agent, and its record names the app the vendor used to provide the service or experience to the purchaser. A moon may also be the purchaser: it may buy a service, paying with tokens its planet granted it, and take the signed receipt like anyone else; and it may move its whole balance into a game app to play under that app's rules, the app giving back what is left (rule 27). A moon may never sell a service and never bid at the auction (rule 18). Each subscription charge is a separate purchase with its own signed receipt. *(Amended by Mike, 12 December 2026; the sentence this replaces is kept in the note below.)*
13. A planet may grant to its own moons; a moon receives only from its parent planet.
14. A planet can't take a grant back on its own.
15. A moon's tokens leave it only through escrow, and every movement gets a signed receipt; a moon never sells, bids or transfers ship to ship. *(Mike's words, 13 December 2026, replacing "Moons can't pass tokens on"; see the note below.)*
16. Any holder can withdraw, moons included.
17. The founder's reserve is 1,953,170,298 FHLO (0.0074% of the mint), sold only by Vickrey auction, eight lots of 6,162 a day.
18. Only L1 planets, stars and galaxies may bid. The higher number wins a bid in the event of a tie: the higher Azimuth point number takes the lot. *(Tie-break decided by Mike, 13 December 2026.)*
19. Winners pay USDC on Ethereum into one receiving wallet, and the lot becomes their escrow balance.
20. Stablecoins never enter escrow.
21. Unsold or unpaid lots go back to the reserve.
22. The mint never buys FHLO back.
23. Withdrawal is FHLO only: escrow signs a permit, and the withdrawer submits it and pays the gas.
24. Withdrawal works with no identity check; KYC is a separate switch, off until counsel decides.
25. Top-off is built but stays off until counsel signs off.
26. Exact accounting: balances plus everything on its way out equal everything in minus everything out, checked after every request; not one chip lost.
27. A balance moves whole, never copied; read-only views only.
28. Nothing is burned; tokens enter only by airdrop or auction and leave only by withdrawal.
29. No staking of any kind.
30. The minting star is its own LLC, and minting code lives in its own repo, apart from Fhloston's code.
31. *(Optional since 13 December 2026 -- see the decision below. As Mike first gave it:)* A planet's or a star's app receives money through escrow only after it registers its business entity type, its state and its state business ID -- all three shown publicly in the app, with a state-registry lookup button -- and uploads an image or PDF of its business proof, of which escrow stores a hash at registration, so any later edit of that file shows. The EIN is kept on file privately and is never shown. *(Mike, 13 December 2026. The thirty above are his verbatim stipulations of 11 December; this is the first addition to them. He added stars to it the same day: "Star are allowed.")*
32. A planet that sells SHOWS its business-entity proof in its own app, and showing it is OPTIONAL: every vendor page carries a state-registry lookup button and a badge that visibly reads filled or blank, the entity form and the state business ID are public when they are shown, the tax ID (EIN) is private and never shown, and the lookup link -- which the vendor supplies -- may point only at the official business registry of the state claimed, so it cannot be aimed at a look-alike site. **A badge means SHOWN, not VERIFIED:** nothing in the kernel asks a registry anything. *(Mike, 13 December 2026, 10:26 PM, as resolved by him on 14 December 2026 against the "rule 31 optional" decision: optional, not a gate. BUILT 14 December 2026 -- the lookup restriction and the filled-or-blank badge are in the kernel; the vendor PAGE itself is the core repo's web work and is not built yet.)*

33. Every withdrawal waits a 24-hour hold before its permit is issued. A request signs nothing: it sets the balance aside and starts the clock, and the permit is signed later, by a separate instruction that is refused until the hold has run out. *(Mike, 14 December 2026. BUILT the same day: `%withdraw-request` holds, `%withdraw-issue` signs, `++hold-why` refuses early; proved by `hold-proof`, which waits out a real hold.)*
34. Every withdrawal needs the linked wallet's single-use signature over the amount, the destination and an expiry. The wallet is the one the ship has linked and the one the FHLO is paid to; the amount, the destination address and the expiry are inside the text it signs, so relinking or redirecting breaks the signature, and the withdrawal's own id is in that text and is taken only once, which is what makes it single use. Escrow checks that the signature recovers the linked wallet and holds no power of its own. *(Mike, 14 December 2026. BUILT the same day: `fhlo-withdraw/1|id|ship|amount|to:address|expires:unix`, `++sig-signer`; proved by `permit-proof`.)*
35. When a withdrawal starts, the ship gets a notice carrying a Cancel. The Cancel works for the whole hold -- from the instant the request is taken to the instant the permit may be signed, and not one second in which both are possible -- and cancelling returns the balance with a journal entry and a signed receipt of its own, so a called-off withdrawal is as traceable as a paid one. *(Mike, 14 December 2026. BUILT the same day: `++notice-of`, a `%fact` on `/notice/[ship]` readable at `/x/notice/[ship]`; `++cancel-why` refuses from the instant `++hold-why` allows; proved by `hold-proof`.)*
36. No wallet is needed to claim a share or to play with it: a balance moves into a game only by a poke from the player's own ship, never by an app acting on the player's behalf. Urbit authenticates the sender and a sender cannot choose who it is, so the poke is the authorization, and a game whose agent nobody has listed takes nothing. A wallet is needed only to withdraw, where rules 33, 34 and 35 apply. *(Mike, 14 December 2026. BUILT the same day: `=(src.bowl who)` in `++move-in-why`, the wallet signature on a move in deleted, state `%9`; proved by `escrow-proof` check 25 on a fake ship with nothing linked, and by `go-live-proof` on both builds.)*

The kernel spec mentions nothing of Fhloston Paradise; keep it that way.

## Decisions recorded with it

- **Mike, 13 December 2026 -- rule 15's two readings, both settled, and both built.**
  (a) "Every movement gets a signed receipt" means every movement: a whole balance moving into an
  app and a withdrawal now carry a `receipt` of their own, not only a purchase. In the kernel the
  receipt is filed by `++commit`, the one gate every balance change goes through, so a movement can
  no more slip past the vault than past rule 28; an entry with no legs moves nothing and gets none.
  (b) "Never transfers ship to ship" does NOT forbid the one-line form, `%transfer`: a purchase
  inside an app that names it is rule 12's purchase, not a ship-to-ship transfer. What it forbids is
  any movement from one holder to another outside an app, and the kernel expresses none.
  **And the purchase itself is now gated:** a moon's payment to a vendor counts as a purchase only
  if the VENDOR issued the signed receipt. The vendor signs the purchase -- app, id, buyer, vendor,
  amount -- with the wallet it has active; escrow checks that the signature recovers that wallet and
  holds no power of its own, the same shape as a withdrawal permit and a confirmed USDC lock. A
  moon's purchase is a receipt of one line, because rule 12 makes every charge its own purchase.

- **Mike, 13 December 2026 -- the permanent receipt vault.** Every signed receipt and every signed
  withdrawal permit is kept for ever, searchable, queryable and recallable (by id, by ship, by app,
  by kind, by sequence number, or all at once). `%withdraw-confirm` no longer deletes the permit:
  deleting it destroyed the proof at the moment it became final. A receipt proves itself -- its
  digest is keccak-256 of a canonical text built from its own fields -- so anyone can re-check one
  with no ship and no chain, and with a signer set the ledger signs that digest too.

- **Mike, 13 December 2026 -- the permit-gated re-deposit, and its switch starts OFF.** This is not
  one of the thirty and Mike gave it no number, so it is recorded here rather than added to them.
  FHLO that was withdrawn may come back, under these rules: only an L1 planet, star or galaxy that
  has withdrawn FHLO may re-deposit, and a moon never; escrow signs a deposit permit only for such a
  ship and for a wallet linked to it, and the deposit contract refuses any deposit with no valid
  permit, so without one the tokens never move at all; escrow credits the same amount 1:1 to that
  ship's ledger only once the deposit is confirmed on Ethereum, twelve blocks deep as a setting, and
  no answer credits nothing; FHLO only, and no buy-back of any kind; a stray transfer to the
  contract is never credited and never logged to a ship, because the ledger credits only an id it
  signed a permit for; each re-deposit gets its own signed receipt in the vault. With the switch
  off, no permit is ever signed.
  **What this touches in the thirty:** rule 28's "FHLO that has left custody never comes back" is
  amended for exactly one kind of entry, `%deposit-confirm`, and nothing is minted by it -- the
  tokens are the ones this ledger paid out, and what credits at once is only what that ship still
  has out, which is how rule 22's "the mint never buys FHLO back" is kept structurally rather than
  by promise.
  **Mike, 13 December 2026 -- no cap, a hold instead, and no price.** Asked whether the ceiling
  should refuse a bigger deposit, he said there is to be no cap. So the ask is never refused for
  being large. When the chain confirmed, the part up to what that ship still had out of custody
  credited as normal, and anything above it was recorded with its own receipt but stayed
  **uncredited and flagged** in a `%held` account until a person released it by hand.
  **SUPERSEDED THE SAME AFTERNOON -- see the flag below.** The hold stood for three hours
  (commit `b63d0d9`) and the `%held` account is gone from the type.
  **Mike, 13 December 2026 -- the hold becomes a flag.** His words: *"Hold to flag: remove the
  %held hold from b63d0d9. Deposits credit in full, any amount. Flag (record only) when a ship's
  deposits, marked to market at last auction clearing price, reach $9,998 in any rolling 24h.
  Re-deposit switch stays OFF. Never buy back."* So a confirmed re-deposit now credits **in full**,
  whatever its size, and the only refusal left is rule 28's: a credit larger than all FHLO this
  ledger has ever paid out has no source, and nothing is minted. The flag **records and never
  refuses**: when the FHLO one ship re-deposits inside a rolling day, valued at the last auction
  clearing price, reaches $9,998, the ledger files a journal entry with no legs, a receipt in the
  vault, a notice for a person and a line in the log. A dollar price is used **only** to decide
  whether to write that line down; no dollar is ever paid, and nothing is held.
  **The contract is not written.** The one compile try allowed on 13 December was refused by the
  toolchain (`solc 0.9.0` against `pragma solidity 0.8.24`), so nothing about
  `contracts/FhloWithdrawal.sol` is verified; what it must do is written down in
  `withdrawal-metamask-shape.md`, and the twelve conditions on it in `permit-points-audit.md`.

- **Mike, 13 December 2026 -- rule 15 rewritten, and the tie-break decided.** Rule 15 is now his
  own sentence, replacing "Moons can't pass tokens on." The tie-break went into rule 18: "the
  higher number wins a bid in the event of a tie", which is the higher Azimuth point number, so a
  tie goes to the Little Guy rather than to a galaxy sitting at point 0. In the kernel that is one
  comparison in `lib/fhlo-auction ++clear`, with tests.
  **Two readings of rule 15 that the kernel will need settled.** (a) "Every movement gets a signed
  receipt": today every movement of a moon's tokens is a journalled entry on a listed agent's
  signed instruction (rule 10), but only a *purchase* is a `%receipt`. A whole-balance move into an
  app (rule 12 as amended) and the moon's own withdrawal (rule 16) are signed, journalled
  instructions, not receipts. If rule 15 means a `%receipt` for those too, say so and they will
  carry one. (b) "Never transfers ship to ship": a moon buying a service does move tokens to the
  vendor, inside an app and named by it -- that is rule 12's purchase, not a ship-to-ship transfer,
  and the kernel allows it through either `%receipt` or its one-line form `%transfer`. If "never
  transfers" is meant to forbid the one-line form by name, that is a one-line change.

- **Mike, 12 December 2026 -- rule 12 amended for moons.** What rule 12 said before, verbatim:
  "A transfer between two L1 planets goes only through an escrow agent, and its record names the
  app the vendor used to provide the service or experience to the purchaser." What changed: a moon
  may BUY a service with what its planet granted it and take the signed receipt, and may move its
  whole balance into a game app and get back what is left; it may never SELL a service and never
  bid. Each subscription charge is a separate purchase with its own receipt.
  **How rule 15 reads now:** a moon still cannot grant, cannot sell, and cannot hand tokens to
  another holder at all -- the only ways tokens leave a moon are a purchase under rule 12, a
  whole-balance move into an app that returns the remainder, and the moon's own withdrawal
  (rule 16). In the kernel this is two tests rather than one: `++payer-why` admits a moon,
  `++payee-why` refuses one (`lib/fhlo-escrow`, proven in `tests/lib/fhlo-escrow` and by
  `escrow-proof` check 18).

- Mike, 11 December 2026, 4:44 PM PT: "Keep both" -- the wallet-signed `++link-message` text
  `'Link ~zod to Fhloston, nonce 0'` is NOT renamed (renaming voids collected signatures, including
  `proof/permit-run-20261208.txt`), and `/tmp/fhloston-fakeship.lock` is NOT renamed.

- **Mike, 13 December 2026 -- rule 31 is optional, and the badge is the only thing registration
  buys.** His words: *"Rule 31 optional: any planet or star may sell, registered or not;
  registration just adds the public badge (EIN private)."* So the kernel has **no registration
  gate**: any planet or star may sell, be paid and take a receipt without registering, and
  `++badge-why` is gone rather than left unused. Registering still records the entity type, the
  state, the state business ID and the hash of the business proof, all public, with the EIN kept
  privately and never shown -- and that public badge is all it adds. Proved by `escrow-proof`
  check 20: money moves to an unregistered planet with no badge, a star may sell, and a galaxy, a
  moon and a comet still cannot.

- **Mike, 13 December 2026 -- ship to ship only as a signed purchase.** His words: *"Escrow will
  not aid or allow a ship-to-ship transfer within Urbit unless it is a purchase from a vendor of a
  good, service, subscription or experience, and every such purchase gets a signed receipt."* This
  settles the open question of 13 December about the one-line form: `%transfer` is allowed only as
  a purchase, it carries **what was sold** (`%good`, `%service`, `%subscription`, `%experience`),
  the kind is bound into what the vendor signs, and **a purchase with no vendor signature is
  refused** -- there is no longer an unsigned path to move tokens between ships. A purchase is one
  line with one id, so each subscription charge is its own purchase with its own receipt
  (rules 12, 15).

- **Mike, 13 December 2026 -- the twelve permit points, two nodes, a tested backup, and a switch
  key.** The twelve conditions on the withdrawal permit, each marked DONE, BUILT or PARKED with its
  evidence, are in `permit-points-audit.md`. Three of them changed the kernel's shape: **every chain
  read goes to two independent providers and nothing moves unless both return the same word** (one
  node, or the same node twice, means no read goes out at all); **the ledger reconciles itself
  against the chain**, and a mismatch corrects the figure from the chain, notifies Mike and freezes
  the ledger if custody is no longer covered; and **every switch flip needs a separate key and
  leaves a receipt**, after which no plain setter works. The locked-bid auction contract is written
  down and unbuilt, in `locked-bids-spec.md`. Sepolia stays parked: the signer has 0 ETH, the one
  compile try was refused, and no workaround was attempted.

- **Mike, 13 December 2026, 10:26 PM -- rule 32, the vendor rule, and what it does to rule 31.**
  A planet that sells must post business-entity proof publicly in its app: the entity form and the
  state business ID public, a lookup button anyone can use, the EIN private. **This is paper only.
  No code has been written for it, deliberately.**
  **It points the opposite way to the decision above it.** Earlier the same day Mike made rule 31
  optional -- *"any planet or star may sell, registered or not"* -- and the kernel was built to
  match: `++badge-why` was removed, and `escrow-proof` check 20 proves on purpose that money moves
  to an unregistered planet. Rule 32 came at 10:26 PM, which is the later of the two, and read in
  that order it **re-imposes the gate for anyone who sells**, leaving rule 31's optional badge for
  anyone who does not. Until Mike says which reading he means, the spec and the build differ here
  on purpose, and the difference is written down in both places rather than quietly resolved.
  **RESOLVED BY MIKE, 14 December 2026, and built the same day.** His decision: *showing a
  business ID stays optional.* So rule 32 is not a gate, and the two decisions no longer point
  opposite ways -- what rule 32 adds on top of rule 31's optional badge is the SHAPE of the
  showing: every vendor page carries a registry lookup button and a badge that visibly reads
  filled or blank, and the vendor-supplied lookup link is restricted to the official business
  registry of the state claimed, so a vendor cannot aim its own "registry" button at a site of
  its own. The kernel's half is built: `++lookup-why` and `++registry-host` in
  `lib/fhlo-escrow.hoon` hold the link to an exact official host over https, with what follows
  the host required to begin a path or a query -- which refuses `registry.gov.evil.example`,
  `registry.gov@evil.example`, a port on someone else's machine, plain http, and another state's
  real registry for a business that claims this one. `/x/badge/[app]` answers with the badge or
  with nothing, which is the filled-or-blank signal a page renders. Proved by `escrow-proof`
  check 27 and nine unit tests. **A badge means SHOWN, not VERIFIED:** nothing asks a registry
  anything, and the kernel claims nothing about whether anyone has checked. **The vendor page
  itself is core-repo web work and is not built.** `++registry-host` deliberately lists only
  hosts that could be stated with confidence -- ten states -- and refuses a state that is not on
  it by name rather than guessing; adding one is a single line.

  **What a VERIFIED badge would need, if Mike ever wants one** (`threat-review-20261214.md`,
  §3): the registration already
  carries every field it asks for -- entity, state, state business ID, the lookup URL, the hash of
  the proof file, and the EIN kept private and on no scry path. What is missing is the gate itself
  (one line in `++act`: a purchase from a vendor with no badge is refused) and any check that the
  lookup is real -- today it is only checked for being non-empty, so a badge is a self-assertion
  with a tamper-evident attachment. The smallest honest shape is one more field,
  `checked=(unit [when=@da by=ship])`, with the app showing UNVERIFIED until it is set.

- **Mike, 14 December 2026 -- the three withdrawal protections, and a wallet only for withdrawing
  (rules 33 to 36).** Rules 33, 34 and 35 write down protections the kernel was already given
  earlier the same day, in answer to `threat-review-20261214.md`; they are recorded here as rules
  because they are standing requirements on every withdrawal and not implementation detail. The
  three stand or fall together: the hold is kept by NOT SIGNING, since a permit is a signature the
  withdrawer submits himself and a hold that only refused the confirm would hold nothing; the
  signature binds the destination, so a hold cannot be used to redirect the money; and the Cancel
  is what makes a day's wait a protection for the ship rather than a day's delay.

  **Rule 36 amends rule 34's reach, and this is the one place the kernel changed direction in a
  day.** The morning's answer to the threat review's first fix asked a player's active wallet to
  sign a move into a game as well -- app, player, amount, expiry. It closed the hole and charged
  for it: a ship with no linked wallet could not play at all. Mike's answer, the same day: a ship
  must be able to play without a wallet, and the fix must hold another way. It does, and more
  tightly -- a signature can be captured and replayed inside its expiry, whereas a poke cannot be
  sent at all by anyone but the ship it comes from. So the wallet signature on a move in was
  DELETED, not switched off (`++move-in-text`, `++move-in-digest`, `++sign-move-in`,
  `++move-in-key` and `%set-move-sig` are gone; `move-sig` is dropped from state, `%8` to `%9`),
  and the authorization is now one comparison: the sender IS the player. In both builds. The
  wallet is a withdrawal's business alone.

  What an app may still do is not a hole, and is worth stating in the spec because it is what makes
  rule 36 safe: `%move-out` returns a whole balance to the player it came from, `%move-between`
  leaves it in that same player's hands under another app, and `%receipt` and `%transfer` are
  signed by the payee (rules 12, 15). The one instruction that reached into a player's own account
  is the one that now needs the player. A game with no listed agent is refused a move in, which is
  not decoration: with the role gate gone, nothing else stopped a ship from moving its balance
  somewhere only a `%move-out` reaches and nobody can send one.

  Records: `proof/withdrawal-protections-20261214.txt` and
  `proof/no-wallet-to-play-20261214.txt` in the escrow repo, and `DESIGN.md` §21 and §23.

## Amendments of 24 December 2026 (Mike: "That choices enacted with code, I approve the plan.")

Built on the branch `reserve-auction`. Where these differ from the rules above, these hold.

- **Rules 2 and 17, the reserve.** At the mint the token sends the reserve, 1,953,170,298 FHLO, straight
  to a reserve contract, and the rest, 6,162 x 2^32, to W1. The reserve contract has no owner, no key and
  no pause. It releases a lot of 6,162 into W1 only when the auction contract asks for a lot that was
  paid for, at most eight a day.
- **Rule 21, the term.** The sale runs 36,525 days from the first auction. A missed or paused day is
  missed for good. After the end anyone may send what is left to the minting star LLC's address, fixed
  at the deploy (the Wallet Windfall), and nowhere else.
- **Rules 18 and 19, the auction.** Sealed bids on chain, each behind a USDC lock; losers are refunded in
  full. The levers are the reserve price ($0.05), the payment token and the pause. A pause takes
  effect at once. Restarting, or changing a lever, needs 30 days' notice. Winning USDC goes to an
  extraction wallet that shares no key with W1.
- **Rule 25, top-offs and re-deposits** go straight into W1 and are credited one for one.
- **Rules 16 and 33, withdrawals.** Any credited balance may be withdrawn, whole or in part, whatever
  its source, moons included, and a holder may ask from its own ship. When the 24-hour hold ends, escrow
  signs the permit BY ITSELF, unless a person has halted it. A halt is for one withdrawal, a named batch
  or everything waiting (`%withdraw-halt`, `%withdraw-release`), and a halted ship is sent one message.
  A halted withdrawal may still be cancelled. A signed permit cannot be halted. The hold, the
  wallet's signature, the caps, the stale check and rule 46 all stand.
  **No lifetime cap (Mike, 27 December 2026).** What a ship has withdrawn before never refuses a withdrawal.
  Every limit that is left is a setting, only the minting star can change it, and each change leaves a receipt.
- **Rules 11, 12, 13 and 15, between ships.** The only ship-to-ship transfer is from an L1 planet to a
  moon it spawned. `%receipt`, `%transfer`, `%confirm-ask`, `%confirm` and `%app-settle` are refused.
  Their code is kept; `%set-ship-moves`, which turns it on, works only in a sandbox.
- **Cover charges.** Escrow takes none: `%app-settle` refuses any fee. A cover charge goes to the
  licensee's own wallet, set in the game's code.

Open, for Mike: a spent permit leaves W1 before the ledger books it, so an hourly check that falls between
the two sees a mismatch and freezes the ledger, and a frozen ledger signs nothing. The rule "a mismatch
freezes" is his, so it was not changed.
