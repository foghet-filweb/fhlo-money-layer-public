# FHLO Escrow Ledger — Design Note (Piece 1)

**Date:** November 16, 2026 · **Step:** Sandbox §2, Step 9 · **Governing spec:** `FHLOSTON-MONEY-LAYER-SPEC-v3.md` (where the two disagree, the spec governs)
**Status:** For Mike's approval. Nothing here is built.

---

## 1. Goal and Scope

The escrow ledger is the money record. It keeps a record of who owns which FHLO; it holds no tokens itself. Piece 1 builds the ledger by itself, tested entirely in play money. When piece 1 is done:

- every balance change goes through one gate, which is the only code that changes a balance;
- both spec §11 invariants are checked after every change, and if either fails, the ledger halts;
- only allow-listed ships, each holding the right role, can request a change;
- totals can be read by scry from dojo;
- one scripted proof prints PASS or FAIL for each check, and you do no math.

**Built now:** every ledger-side arm (the accounts and moves for claims, play, top-ups, lots and withdrawals). **Built later (pieces 2–6):** the ships that call those arms (the game host's claims, %poker-idwatch, the top-up watcher, the auction ships and the withdrawal ship). Each later piece only connects a caller; the ledger doesn't change.

## 2. Where It Runs (Decision S1, Decided)

| Item | Value |
|---|---|
| Ship | binzod (`~doznec-sampel-binzod`) |
| Desk / agent | `%fhlo-escrow` / `%fhlo-escrow` |
| Source | `foghet-filweb/earlier-sandbox`, folder `urbit/fhlo-escrow/` |
| Moves when | Piece 4 (chain-watching), to a dedicated money ship (spec D8 stays open) |

The poker desk (v613) and its vault are not touched.

## 3. Units

- Every amount is an unsigned integer (`@ud`) in base units, where 1 FHLO = 10^18. No fractions and no floating point.
- The fixed amounts are constants in the agent: claim = 6,162 FHLO, hosting fee = 1 FHLO, lot = 6,162 FHLO. **A caller never supplies them.**
- An amount of 0 is refused.

## 4. Accounts (Spec §11)

```hoon
+$  account
  $%  [%airdrop-pool ~]
      [%reserve ~]
      [%llc ~]
      [%withdrawn ~]                          :: out of custody
      [%l2-reserved who=ship]
      [%player who=ship]
      [%table room=@ta who=ship]
      [%unmatched wallet=@ux]
      [%withdrawal-pending who=ship]
  ==
```

- **Custody** = every account except `%withdrawn`.
- **Genesis** (set on install): Airdrop Pool = 6,162 × 2^32 = 26,465,588,477,952 FHLO; Reserve = 1,953,170,298 FHLO; total = 26,467,541,648,250 FHLO.
- An account with a zero balance is removed from the map.

## 5. Entry Shape

Each accepted request becomes one journal **entry** made of one or more **legs**. A leg moves an amount from one account to another. `from=~` means "from outside" and is used only by a confirmed top-up.

```hoon
+$  leg    [from=(unit account) to=account amt=@ud]
+$  entry
  $:  seq=@ud          :: 1, 2, 3 … never reused
      when=@da
      src=ship         :: who asked (Ames-authenticated)
      kind=@tas        :: e.g. %buy-in
      key=@t           :: idempotency key (§7)
      legs=(list leg)
  ==
```

- An entry applies **all of its legs or none of them**.
- The journal is append-only (`((mop @ud entry) lth)`).

## 6. Requests (What Each Caller May Do)

Each request is a narrow arm with fixed source and destination accounts. **No generic "move X from A to B" arm exists.** If an arm isn't listed here, the ledger can't do it.

| Request | Role Required | Legs | Refused If | Key (Once Only) |
|---|---|---|---|---|
| `[%claim-airdrop who l1=?]` | game-host | Airdrop Pool → Player/who (L1) or L2-Reserved/who (L2) | `who` is a moon or comet (`clan:title`), or already claimed | `who` |
| `[%promote-l2 who]` | game-host | L2-Reserved/who → Player/who | nothing reserved | `who` |
| `[%buy-in room who amt]` | game-host | Player/who → Table/room/who | balance short ("no token, no play") | none |
| `[%hosting-fee room hand players]` | game-host | Table/room/p → LLC, 1 FHLO each | duplicate player, or a Table account short | room + hand |
| `[%settle room session final]` | game-host | Table/room/* → Player/* (§6.1) | Σ final ≠ Σ room's Table balances, or the list doesn't cover every seated ship exactly once | room + session |
| `[%link wallet who]` | top-up | Unmatched/wallet → Player/who (if any) | wallet already linked | wallet |
| `[%top-up tx wallet amt]` | top-up | outside → Player/linked-ship, or → Unmatched/wallet | tx already credited | tx |
| `[%lot-pending auction who]` | auction | none (records the pending lot) | Reserve < 1 lot, or `who` already has an unpaid lot | auction |
| `[%lot-paid auction]` | auction-pay | Reserve → Player/winner, 6,162 | no pending lot | auction |
| `[%lot-default auction]` | auction-pay | none (clears the pending lot; the lot stays in Reserve) | no pending lot | auction |
| `[%withdraw-request id who amt]` | game-host | Player/who → Withdrawal-Pending/who | balance short | id |
| `[%withdraw-confirm id]` | withdrawal | Withdrawal-Pending/who → Withdrawn, exactly the requested amount | no matching request | id |

- **Reserve rule (spec §9):** `%lot-paid` is the only arm that debits Reserve. The Wallet Windfall arm is not built; it's due in 100 years.
- **Unmatched** never expires and is never sent back.
- **Withdrawals** exist in the sandbox for play money only. They stay unreachable for real value until G-COUNSEL.

### 6.1 Settle (Heads-Up)

`final` lists every seated ship's ending amount. Escrow computes the legs deterministically, in list order:
1. Each ship's Table balance pays its own Player account, up to its final amount.
2. Any surplus from ships that ended lower goes to ships that ended higher.

The legs net to zero, and the room's Table accounts end empty. Any bug in this math is caught by I1 (§8).

## 7. Refuse vs. Halt

| Outcome | Meaning | Ledger State | Sender Sees |
|---|---|---|---|
| **Refuse** | The request is invalid: not on the allow-list, wrong role, balance short, duplicate key, wrong ship class, zero amount | Unchanged; keeps running | A nack carrying a reason (`%fhlo-escrow: refused …`) |
| **Halt** | An invariant failed, which means a bug or a fact the ledger can't square | Offending entry **not applied**; `halted` set with time and reason | An ack; `status` shows halted |

**While halted, every request is refused.** Only these admin actions still work: `%set-wallets`, `%resume`, `%allow`, `%deny` and `%reset`. `%resume` re-checks every invariant and clears the halt only if all of them pass. Fail closed.

## 8. Invariants (Checked After Every Change, in One Gate)

Every change runs through one arm, `++commit`:

1. If halted, refuse.
2. Build the candidate state.
3. Check the invariants on the candidate.
4. All pass → save it and add it to the journal. Any fails → keep the old state and halt.

| # | Invariant | Check |
|---|---|---|
| **I1 Conservation** (§11.1) | Value is neither created nor lost | Σ all accounts (Withdrawn included) = genesis + total confirmed top-ups |
| **I2 Solvency** (§11.2) | The ledger never claims more than the wallets hold | Σ custody accounts ≤ observed W1 + W2 FHLO |
| **I3 Reserve** (§9) | The reserve is released only by sold lots | genesis reserve − Reserve = lots sold × 6,162 |

- **Observed wallets:** in piece 1, the operator sets them with `%set-wallets`; they start at the genesis total. In piece 4, the chain reader supplies them, and the admin arm is removed.
- A wallet drop is a fact, so it is recorded and the ledger halts. It clears only when the observed wallets cover custody again.

## 9. Allow-List and Admin

```hoon
+$  role  ?(%game-host %top-up %auction %auction-pay %withdrawal)
allow=(map ship (set role))       :: starts empty
```

- **The allow-list is checked first, before the mark is read.** A poke from an unlisted ship is refused whatever it carries.
- **Admin actions are accepted only from binzod itself** (`our`), on a separate mark, `%fhlo-escrow-admin`:

| Admin Action | Purpose | Status |
|---|---|---|
| `[%allow who roles]` / `[%deny who]` | Edit the allow-list | Becomes an LLC time-locked change later (D6) |
| `[%set-wallets w1 w2]` | Observed wallet FHLO | **Sandbox only**; replaced by the chain reader in piece 4 |
| `[%resume ~]` | Clear a halt if all invariants pass | Kept |
| `[%test-skew acct amt]` | Fault injection: tries to credit an account from nowhere | **Sandbox only**; deleted before any real value |
| `[%reset ~]` | Back to genesis, for a re-run of the proof | **Sandbox only**; deleted before any real value |

A `sandbox=?` flag is set at install, and **`++go-live` in `lib/fhlo-escrow.hoon` is the one word that
decides it**: `` `?`| `` builds a test ledger, which `++on-init` starts with the sandbox on, and
`` `?`& `` builds the go-live ledger, which starts with it off (Mike, 13 December 2026: "at go-live,
test mode is off"). Flipping it is a one-way door and deliberately the whole change — one word, one
file, nothing else in the diff — and it belongs with a new, empty escrow, never with a restore into a
live one.

Nothing in the ledger can turn the sandbox back on: the flag is written in `++fresh` and nowhere
else, no poke sets it, and every state migration carries it through untouched. The sandbox-only arms
— `%reset`, `%test-skew`, `%set-wallets`, `%set-withdrawal-signer` — all ask one gate,
`++sandbox-why`, so the refusal is testable without a ship; `test-reset-is-refused-when-the-sandbox-is-off`
is the one that matters, because `%reset` throws the whole ledger away. They are still to be deleted
from the code outright before the ledger moves to a money ship; the gate is the belt, not the braces.

An hourly encrypted off-site snapshot is planned from go-live — hourly kept 2 days, daily 30 days,
monthlies with no automatic expiry — and **nothing is scheduled today**: see
`/path/to/fhloston-specs/snapshot-plan.md`. The vault stays the permanent record; snapshots are for
recovery, not for truth.

## 10. State

```hoon
+$  state-0
  $:  %0
      balances=(map account @ud)
      genesis=@ud
      genesis-reserve=@ud
      total-in=@ud
      wallets=[w1=@ud w2=@ud]
      allow=(map ship (set role))
      used=(set [@tas @t])                   :: idempotency keys
      links=(map @ux ship)
      pending-lots=(map @ud ship)
      lots-sold=@ud
      withdrawals=(map @t [who=ship amt=@ud])
      journal=((mop @ud entry) lth)
      next-seq=@ud
      halted=(unit [when=@da why=@t])
      sandbox=?
  ==
```

**The live state is now `%6`** (`sur/fhlo-escrow.hoon`): `%0`'s game accounts left the kernel with
the repo split; `%1` added nothing; `%2` added the withdrawal permits; `%3` added many wallets with
one active, a node to read the vault with and the expiry checks in flight; `%4` adds the permanent
receipt vault, the rule-31 badges and the re-deposit (§16–§18 below); `%5` splits what a ship has
ever withdrawn from what it still has out. `%6` is Mike's second order of 13 December: **the hold is gone**
(§19), what each purchase was sold as, the rolling-day flag, the second node, the caps, the pause,
the switch key, the signed wallet links, the notices a person must read, the FHLO token the ledger
reconciles against (§20) and the reconciliations in flight. A `%0` ledger is refused in words by
`++on-load`; `%1`, `%2`, `%3`, `%4` and `%5` convert. A `%5` carrying a `%held` balance cannot be
read at all, deliberately: `%5` ran in a sandbox and nowhere else, so there is no such ledger, and
`++from-5` says so rather than guessing where somebody's money should go. The shape above is kept here as `%0`'s was. The
state is versioned so that later upgrades migrate it. Durability comes from the ship's event log; tested backup is gate G-BACKUP, required before any real value.

## 11. Totals Scries (Dojo-Readable)

| Path | Returns |
|---|---|
| `/x/status` | halted (and why), next seq, sandbox flag |
| `/x/totals` | genesis, total-in, custody, withdrawn, observed wallets, solvency margin, and I1/I2/I3 each as `%.y`/`%.n` |
| `/x/accounts` | every non-zero account with its balance |
| `/x/balance/<account>` | one balance, e.g. `/x/balance/player/~sampel-palnet` |
| `/x/reserve-check` | genesis reserve, Reserve, lots sold, ok |
| `/x/journal/<n>` | last n entries |
| `/x/allow` | the allow-list |
| `/x/links`, `/x/active`, `/x/active/<@p>` | every linked wallet, and the one each ship withdraws to |
| `/x/permit/settings`, `/x/permit/all`, `/x/permit/<id>` | the permit domain and signer address, and the permits |
| `/x/vault/count`, `/x/vault/recent/<n>`, `/x/vault/seq/<n>` | the vault's size, its last n receipts, one recalled by sequence number |
| `/x/vault/id/<id>`, `/x/vault/ship/<@p>`, `/x/vault/app/<app>`, `/x/vault/kind/<kind>` | the vault queried by one index |
| `/x/vault/find/<kind>/<app>/<ship>` | all three at once; `any` in a segment matches anything |
| `/x/vault/permits`, `/x/vault/permits/<@p>`, `/x/vault/permit/<id>` | every withdrawal permit ever signed, with the ship it was signed for |
| `/x/vault/deposits`, `/x/vault/deposit/<id>` | every re-deposit permit ever signed |
| `/x/badges`, `/x/badge/<app>`, `/x/badge/<app>/history` | rule 31: the badges, public but for the EIN, newest first |
| `/x/deposit/settings`, `/x/deposit/pending`, `/x/deposit/checking` | the re-deposit switch and depth, what is pending, what is in flight |
| `/x/deposit/flags` | §19: every re-deposit flag — who, how much, what it was worth at the last clearing price, over what window |
| `/x/out/<@p>` | what one ship still has out of custody: the amount a re-deposit credits at once |
| `/x/withdrew/<@p>` | what one ship has ever taken out, which never falls: the gate on re-depositing at all |
| `/x/sale/<app>/<id>` | what one purchase was sold as: a good, a service, a subscription or an experience |
| `/x/guard` | §20: both nodes configured or not, the three caps, the pause, the switch key, whether links must be signed, whether a confirm may be hand-entered, how many notices wait, how many addresses are barred from being linked |
| `/x/notices` | what a person has to read: a node disagreement, a flag, a chain correction |
| `/x/answers` | the chain answers parked half-finished, waiting for the second node |
| `/x/reconcile` | §20 point 5: the FHLO token the ledger reads balances from, and which custody wallets it is asking about right now |
| `/x/rpc` | BOTH nodes, because one node is not a quorum |
| `/x/backup` | the whole ledger in one noun for the off-site backup, with the signer's key blanked |

Each amount is returned in base units and in whole FHLO, so it reads cleanly in dojo. JSON for public totals comes later.

## 12. Files (CC Builds These)

```
urbit/fhlo-escrow/desk/
  sur/fhlo-escrow.hoon         types (§4–§10)
  app/fhlo-escrow.hoon         agent: one commit gate, arms per §6
  mar/fhlo-escrow/action.hoon
  mar/fhlo-escrow/admin.hoon
  ted/escrow-proof.hoon        the scripted proof (§13)
  desk.bill, sys.kelvin, and the standard base dependencies
```

## 13. Scripted Proof

**Part A** is one thread on binzod, started with a single command from **server bash** (the exact command comes at build time). It resets to genesis, temporarily gives binzod itself every role, runs the checks below, and verifies I1, I2 and I3 by scry after each one. It prints one line per check, then `ALL PASS` or the first `FAIL`.

| # | Check | Expect |
|---|---|---|
| 1 | Genesis totals | Airdrop Pool and Reserve as in §4; I1, I2, I3 hold |
| 2 | Planet claims; claims again | +6,162; second claim refused |
| 3 | Moon claim; comet claim | Both refused |
| 4 | L2 claim, then promote | Lands in L2-Reserved, then Player |
| 5 | Two buy-ins of 1,000; an overdrawn buy-in | Accepted; overdraw refused |
| 6 | Hosting fee, hand 1; same hand again | LLC +2; repeat refused |
| 7 | Settle with a wrong sum; then the correct one | Wrong sum refused; correct sum pays out, and the room's Table accounts are empty |
| 8 | Top-up from a linked wallet; same tx again | Credited once; repeat refused |
| 9 | Top-up from an unlinked wallet, then link it | Unmatched, then moved to Player |
| 10 | Lot pending → paid; paid again | Reserve −6,162, winner +6,162; repeat refused; I3 holds |
| 11 | Withdraw request → confirm | Custody falls, Withdrawn rises; I1 holds |
| 12 | `%test-skew` (forced conservation break) | Halted; balances unchanged; next buy-in refused; `%resume` clears it |
| 13 | `%set-wallets` below custody | Halted; restore the wallets, then `%resume` clears it |
| 14 | `%deny` binzod, then a buy-in | Refused |

**Part B** is one short command from **server bash** that runs a thread on livehost. Livehost, which is unlisted, sends binzod a buy-in. **Expect:** a refusal naming the allow-list, printed on livehost's side. This is the real cross-ship test through Ames.

## 14. Refinements to the Spec (Approve With This Note)

1. **Withdrawal-Pending is kept per ship.** That makes spec §6's "every batch line matches a pending entry" a direct lookup.
2. **Settle is room-wide** (heads-up: when one player leaves, the session ends). A player who stays buys in again.
3. **A third check, I3 (spec §9's reserve identity), runs inside the halt gate** alongside I1 and I2.
4. **Escrow re-checks ship class itself:** moons and comets are refused even if the game host asks. This is defense in depth.

## 15. After Approval

1. **CC:** build §12 on a new branch, `escrow-ledger`. It must compile cleanly, then be pushed. It is not merged.
2. **Mike:** install the desk on binzod and run Part A, then Part B (Claude supplies the exact blocks).
3. All PASS → merge and tag `s172-escrow-ledger-proven`. Next is piece 2, connecting the game host's claims.

## 16. The Permanent Receipt Vault (rule 15)

Mike's rule 15, taken at its word: *"A moon's tokens leave it only through escrow, and every
movement gets a signed receipt."* Every movement, not only a purchase.

- **It is filed in the one gate.** `++commit` already is the only code that changes a balance, and
  it is where the receipt is written. A movement can therefore no more slip past the vault than it
  can slip past rule 28. An entry with no legs moves nothing and gets no receipt: `%lot-pending`,
  `%activate` and the admin settings are journalled and nothing more.
- **A receipt proves itself.** `digest` is keccak-256 of `++receipt-text`, a canonical one-line text
  built from the receipt's own fields and from nothing else (version, sequence, time, the agent that
  signed the instruction, kind, key, id, app, and the legs as `from->to:amount`). Anything that can
  keccak can re-check one, with no ship and no chain. With a signer key set, the ledger signs that
  digest as well, and `++receipt-ok` checks both at once.
- **Nothing is ever deleted.** Not a receipt, not a badge, and not a permit. `%withdraw-confirm`
  used to delete the permit, which destroyed the proof at the moment it became final; it keeps it
  now, and only the *pending* record is cleared.
- **It is searched, queried and recalled**, by id, by ship, by app, by kind, by sequence number, or
  by all three at once (§11). Three jars index the receipts as they are filed, so a query is a
  lookup rather than a scan of the journal.

## 17. The Vendor Badge (rule 31)

A planet's or a star's app receives money through escrow only after it registers its business: the **entity
type**, the **state** and the **state business ID**, all three public with a **state-registry
lookup** the app can offer as a button, plus an image or PDF of its **business proof**, of which
escrow stores only the **hash**. The **EIN** is kept on file and is on no scry path at all.

- **The gate is on receiving, never on returning.** `%move-in`, `%move-between` (into the receiving
  app) and every receipt are refused for an app with no badge. `%move-out` is not: a lapsed badge
  must never strand anybody's balance inside an app.
- **An edit shows.** Registering again with a different proof hash pushes a new badge on top and
  keeps the old one, so the file's history is the hash's history. The same registration twice is
  refused as saying nothing new, and an app belongs to the planet that registered it.
- **A planet or a star, and nothing else.** Mike, 13 December 2026: "Star are allowed." A galaxy's
  app does not register (a galaxy is not a business in this rule), and a moon's and a comet's never:
  a moon's money is its planet's (rules 13-15).
- **It is swappable.** The entity type is an open `@tas`, not a closed union, because the list is a
  business decision; and the whole rule is two pure gates in `lib/fhlo-escrow`
  (`++registration-why`, `++badge-why`). The day a state registry can be asked directly, the proof
  file becomes one more field and those two gates are where it is swapped.

## 18. The Permit-Gated Re-Deposit (switch OFF)

FHLO that was withdrawn may come back. **The switch starts off, and with it off no deposit permit
is ever signed**, which is the whole of the mechanism: the deposit contract refuses a deposit that
carries no valid permit, so without one the tokens never move at all.

| step | who | what |
|---|---|---|
| 1 | the depositor | asks; a `%deposit` agent pokes `%deposit-request id who amt wallet` |
| 2 | escrow | checks the switch, the ship and the wallet's link, and signs a permit. There is **no ceiling** on the ask, and **no balance moves.** |
| 3 | the depositor | submits the permit to the deposit contract and pays the gas |
| 4 | anyone | pokes `%deposit-check id`; escrow reads `confirms(bytes32)` through an Ethereum node |
| 5 | the chain | at least `min-confirms` blocks deep (12 by default) → credited 1:1, up to what that ship still has out; **the rest is held**. Shallower, unseen, or unreadable → **nothing** |

- **Only an L1 planet, star or galaxy that has withdrawn**, and **never a moon** or a comet.
- **No cap, but a hold** (Mike, 13 December 2026). A ship may ask to put back any amount. What is
  credited when the chain confirms is `out`, the FHLO that ship still has out of custody; anything
  above that is **held**: an entry of its own into a `%held` account, with its receipt in the vault
  and a flag on `/x/deposit/holds`, uncredited until an admin `%release-held id` moves it across in
  full. Nothing times out into a release and no agent can ask for one, because the held part is
  FHLO the mint did not pay this ship, and crediting it on sight would be the buy-back rule 22
  forbids. **No dollar price is used anywhere in this**: the hold is counted in FHLO.
- **Two numbers, not one.** `withdrew` is what a ship has *ever* taken out and never falls: it is
  the gate, so a ship that has withdrawn nothing can put nothing back. `out` is what it still has
  out, and that is the allowance that credits at once. Keeping them apart is what makes "no cap"
  true rather than a cap of another shape: a ship that puts everything back may withdraw and put
  back again, for ever.
- **Nothing is minted for a hold either.** Both legs come out of `%withdrawn`, so a deposit larger
  than all the FHLO ever withdrawn by anybody records nothing at all and stays pending for a person
  to look at.
- **A stray transfer to the contract is never credited and never logged to a ship**, because the
  ledger credits only an id it signed a permit for; there is no path from a bare transfer to a
  ledger entry.
- **Rule 28 is amended for exactly one kind.** `%deposit-confirm` is the only entry that may move
  FHLO out of `%withdrawn`, and nothing is minted by it: the FHLO is the ledger's own, coming back.
- **Each re-deposit gets its signed receipt**, like every other movement (§16).
- **The contract is written, compiled and unit-tested, and still undeployed.**
  `contracts/FhloDeposit.sol` implements the one view this ledger reads — `confirms(bytes32)`,
  selector `0xf055eca3`, 0 for an id it has never seen and otherwise how many blocks the deposit is
  buried under, counting its own. It takes FHLO only under an EIP-712 `Deposit` permit this ledger
  signed, from the wallet the permit names and nobody else; it has no `receive()`, no `fallback()`
  and no non-view arm but `deposit()`, so it pays nothing out to anybody (rule 22), and a bare
  transfer into it confirms nothing. `solc 0.8.24` compiles it with no warnings, and
  `tools/deposit-test.mjs` runs 28 checks against it in an in-memory EVM, all passing
  (`proof/deposit-contract-20261213.txt`). **Nothing has been deployed**, to Sepolia or anywhere,
  and the switch above is still off, so even a deployed copy would credit nobody.

## 19. The Flag, Which Replaced the Hold (Mike, 13 December 2026)

For three hours the ledger **held** a re-deposit above the depositing ship's withdrawal history. Mike
ended that the same afternoon: *"Hold to flag… Deposits credit in full, any amount. Flag (record only)
when a ship's deposits, marked to market at last auction clearing price, reach $9,998 in any rolling
24h."* So:

- A confirmed re-deposit **credits in full**, whatever its size. One leg, `%withdrawn → %player`.
  The `%held` account and the `%release-held` admin are gone from the type, not left vestigial.
- The only refusal left is rule 28's: a credit larger than all FHLO ever withdrawn has no source,
  because `%withdrawn` is what left custody. Nothing is minted, ever.
- **The flag records; it never refuses.** Each credit is added to that ship's rolling window. When
  the FHLO credited inside `flag-span` (a day), valued at the **last auction clearing price**,
  reaches `flag-usd6` ($9,998.000000 in tUSD base units), the ledger files a `%deposit-flag` journal
  entry with **no legs and a receipt in the vault anyway**, adds a notice, and says so in the log.
  Nothing is held, nothing is returned, and no dollar is ever paid out.
- The price comes from the auction, not from us: `%fhlo-collect` sends `[%lot-paid auction price]`
  when a lot clears, and that pair is what the window is marked at. `%set-mark` exists for a ledger
  whose first lot has not cleared yet.
- **The re-deposit switch stays OFF**, and escrow never buys FHLO back.

Ship to ship, in the same order: escrow **will not aid or allow a transfer between two ships inside
Urbit unless it is a purchase from a vendor** — a good, a service, a subscription or an experience —
**and every such purchase gets a signed receipt.** A purchase is one line with one id, the kind sold
is bound into what the vendor signs, and an unsigned purchase is refused however the sender words it.
Rule 31's badge became **optional** in the same breath: any planet or star may sell, registered or
not; registration only adds the public badge, and the EIN stays private.

## 20. The Twelve Permit Points (Mike, 13 December 2026)

Mike's twelve conditions on the withdrawal permit, and what each one is today. The full audit, with
the evidence for each verdict, is `/path/to/fhloston-specs/permit-points-audit.md`.

| # | The point | Today |
|---|---|---|
| 1 | Exact 20-byte address and 32-byte amount, `00`-padded, with a tested encode/decode compare | **DONE** |
| 2 | Byte check against ethers.js | **DONE** |
| 3 | Refuse the zero address, the FHLO contract and contract addresses; link only after the wallet signs | **DONE** |
| 4 | DONE only on chain success: the right amount, the right wallet, past the depth | **BUILT**, one half parked on a contract view |
| 5 | Reconcile ledger against chain; a mismatch freezes and notifies Mike | **DONE** |
| 6 | Nonce, expiry, chain id, contract address in the signed message | **DONE** |
| 7 | Debit before signing; re-credit only after expiry with the nonce unused; a cancel path | **DONE** |
| 8 | Per-permit and daily caps, and a pause on a separate key (the lifetime cap was removed, §32) | **DONE** |
| 9 | Where the signing key lives, how it is backed up, how it is rotated | **PARKED** on Mike's decision; the question is answered in the audit |
| 10 | Low-s signatures pass ethers `verifyTypedData`; the contract uses OpenZeppelin ECDSA | **DONE** |
| 11 | The link message names the `@p`, the purpose and an expiry | **DONE** |
| 12 | Audited by Neal and Bob before mainnet | **PARKED** — not ours to do |

Three things carry the whole of it:

- **Two independent providers must agree.** Every chain read goes out twice, to two different
  providers, and is parked half-finished until both have answered the same word. One node, or the
  same node twice, means **no check goes out at all**. A disagreement records a notice, says so in
  the log, and moves nothing.
- **An encrypted off-site backup with a tested restore.** `/x/backup` hands out the whole ledger as
  one noun with the signer's key blanked; `tools/ledger-backup.sh` seals it with
  `aes-256-cbc`/`pbkdf2` and tests the restore byte for byte; `ted/backup-restore-proof` proves on
  the ship that what came back through openssl cues to the very ledger the agent holds, and that the
  dump carries no key while the ledger has one. Restoring **into** a live agent stays parked: a poke
  that overwrites balances is a back door into all of them.
- **Switch flips need a separate key and leave a receipt.** Once `%set-switch-key` is set, every
  plain setter is refused and only a `%switch` signed by that key — over a message naming the switch,
  the position and an expiry — flips anything, and each flip is journalled with a receipt. Setting
  the key is the last unsigned decision anyone makes.

## 21. The Five Gaps of the Threat Review (Mike, 14 December 2026)

`specs/threat-review-20261214.md` read this branch against four risks an outside critique raised
and found five gaps. All five are built; `proof/five-gaps-20261214.txt` is the record, and the
state goes **%6 to %7** for the three of them that needed new state. An existing ledger is carried
over with the three new brakes **off**, so a running ship does not wake up refusing what it took
yesterday; a fresh go-live ledger starts with all of them on.

**A move into an app needs the player's own signature.** The worst of the five: a listed app agent
moved any player's *whole* balance on its own word, and because the receipt out is signed by the
payee, the player signed nothing anywhere on that path — so one dishonest app's reach was every
balance in escrow, not merely the balances already inside it. The player's active wallet signed the
app, the player, the amount and an expiry (`++move-in-why`), checked by the same `++sig-signer` as a
purchase, a link and a switch flip, behind a switch `%set-move-sig`, on at genesis.
**This fix was AMENDED the same day and the signature is gone — see §23.** The finding stands; the
answer changed.

**Handing out power leaves a receipt.** `%allow` and `%deny` set the one thing that decides who may
move money, and they set it with no journal entry and no receipt at all. Both go through `++commit`
now and are in `++always-receipt`; `++allow-key` names the ship, the roles in full and the sequence
number, so the record says *what* was granted. That fix uncovered one of its own: `++commit`
refuses everything on a halted ledger, and a halted ledger must still be able to take the power away
from whatever made it halt. `++halt-safe` names the kinds a halt lets past — only `%deny`, which
moves nothing — and an already-halted ledger keeps the candidate rather than re-halting and
throwing the record away.

**No signer-key view in the go-live build.** dbug's poke side is fenced to the host ship, but its
scry side answered `/x/dbug/state` with the whole of `++on-save`, the signer's secret key included,
undoing the one careful thing `/x/backup` does. `++maybe-dbug` is dbug when `++go-live` is `|` and
the agent itself when it is `&`. The live signer *ceremony* is deliberately not built: that is
Mike's call and comes last.

**A stale reconcile signs nothing, and a clock keeps it fresh.** I2 tests custody against what the
two custody wallets hold, and those figures were only as fresh as the last hand-poked
`%reconcile` — nothing scheduled one. `++stale-why` refuses to sign a permit when the last
*agreement* with the chain is older than `reconcile-max`, measured from the older of the two slots;
only an agreement stamps `reconciled`, because a correction says the ledger was wrong, which is not
the same as having checked. The ledger remembers the address each slot was asked about and arms one
behn timer (`++tick-cards`, `++tick-start`) under the same conditions a person's poke must meet.
`/x/clock` is what a reader sees of it. The go-live caps and the brake are placeholder settings in
`++go-live-caps`, expressed in lots of 6,162 FHLO: one lot a permit, ten lots a day,
a six-hour brake and an hourly clock. (There was a lifetime cap of a hundred lots too, until §32.)

**The vendor rule, as Mike resolved it.** Showing a business id stays optional, so rule 32 is not a
gate. What it adds is the shape of the showing: `++registry-host` and `++lookup-why` hold the
vendor's own lookup link to the official registry of the state it claims — https, the host exactly,
and what follows the host must begin a path or a query — and `/x/badge/[app]` answers with the badge
or with nothing, which is the filled-or-blank signal a page renders. **A badge means shown, not
verified**: nothing here asks a registry anything. The vendor page itself is core-repo web work and
is not built.

## 22. The Three Withdrawal Protections (Mike, 14 December 2026)

State `%8`. Three things stand between a stolen ship and somebody else's FHLO, and the first one
is the only one of the three that is not obvious.

**A 24-hour hold, kept by not signing.** A permit is an EIP-712 signature the withdrawer submits
to the vault himself; once it exists, no poke to this agent calls it back. So a hold enforced by
refusing `%withdraw-confirm` would hold nothing — the permit would already be out. `%withdraw-request`
therefore signs **nothing** while `hold` is set: the balance is reserved as `%withdrawal-pending`
exactly as before, and the permit is signed later by the new `%withdraw-issue`, which refuses until
the hold has run out (`++hold-why`). `%withdraw-confirm` refuses inside the hold too, so no road out
of custody is open during it. The six-hour stale-reconcile brake is a **different** brake and is now
asked twice — at the request, and again at the issue, because that is the moment a permit is really
signed.

**Two keys.** `++withdraw-why` asks the wallet the ship linked to sign
`fhlo-withdraw/1|<id>|<ship>|<amount>|to:<address>|expires:<unix>`, checked by the same
`++sig-signer` as a purchase, a link and a switch flip. The destination is in the signed text on
purpose: the permit pays the *active* wallet, so a ship that signs for one address and relinks to
another has signed for an address the permit will not pay. The wallet is checked **before** the
signature, so a ship with nothing linked hears "link a wallet" in the §19 words rather than "you did
not sign". It is single use with no second record: the id is inside the signed text, and an id is
refused the second time. `%set-withdraw-sig` makes it a switch like the others.

**A cancel notice.** `++notice-of` builds the notice from the withdrawal and the hold and from
nothing else — the amount, when the hold runs out, and the exact action that calls it off. It goes
out as a `%fact` on `/notice/[ship]` (`++on-watch` admits that ship and the host, nobody else) by the
same diff-the-state idiom the chain checks use, and is readable at `/x/notice/[ship]`. A cancel
inside the hold returns the balance through `++commit`, so it leaves a journal entry and a signed
receipt; `%withdraw-cancel` and `%withdraw-issue` both joined `++always-receipt`, because signing a
permit moves no balance and is still the moment money becomes spendable.

**The boundary belongs to the permit.** `++cancel-why` refuses from the instant the hold runs out
(`gte`) while `++hold-why` allows from that same instant. At every moment exactly one of the two says
yes: a withdrawal is always either cancellable or payable, never neither and never both. A ledger
that allowed both for one second would let a permit be signed and the same withdrawal called off in
the same breath, and custody would be short by the difference.

**Who may cancel:** whoever holds the `%withdrawal` role — the host, or the agent that asked on the
ship's behalf, which is the one a ship can actually reach, since a ship with nothing of ours installed
pokes no agent of ours at all. A cancel returns a balance and can take nothing away, so the worst a
role holder can do with it is undo its own work.

`++from-7` carries a running ledger over with **neither** protection on, so nothing it was doing
changes under it; the go-live build is born with both (`hold ~d1`). Proved on fake ships by
`-fhlo!hold-proof` (five checks, one of which waits out a real twenty-second hold) and by
`-fhlo!go-live-proof` on both builds: `proof/withdrawal-protections-20261214.txt`.

## 23. A Ship Plays Without a Wallet (Mike, 14 December 2026)

The first answer to the threat review's worst finding asked the player's wallet to sign every move
into an app (§21). It closed the hole and charged for it: **a ship with no wallet could not play.**
Mike's amendment keeps the hole closed and drops the charge.

**A `%move-in` must come from the player's own ship, and that is the whole rule.** Urbit
authenticates `src.bowl` — a sender cannot choose who it is — so the poke itself is the
authorization, and it is a stronger one than a signature: a signature can be captured and replayed
within its expiry, and a poke cannot be sent at all by anyone but the ship it comes from. So
`++move-in-why` is two comparisons now (`src` is `who`; the app has a listed agent) and asks nothing
about a wallet, a key or an expiry. The action lost its `sig` and `deadline` fields; the state lost
`move-sig` and the admin lost `%set-move-sig`; **state goes %8 to %9**, and `++from-8` drops the
field and changes nothing else.

**What an app can still do.** `%move-out` returns a whole balance to the player it came from and
`%move-between` leaves it in that same player's hands under another app, so both stay the app
agent's: neither can take money away from a player. `%receipt` and `%transfer` move money *inside*
an app and are signed by the payee, as before. What is gone is the one arm that reached into a
player's own account.

**Two consequences worth stating.** A `%move-in` is the only poke this agent takes from a ship that
is not on the allow-list, and `++on-poke` says so in one place — a player is not on the allow-list
and never will be, since the allow-list is for the agents that run apps. And an app with no listed
agent is refused a move in, because a balance inside such an app could never be moved on or given
back: only a `%move-out` reaches it and only that absent agent could send one.

**The wallet is asked for at a withdrawal and nowhere else**, which is where it was always needed
for a reason: money leaving custody has to have somewhere to go, and the ship being paid has to have
said so with a key. The 24-hour hold, the second key and the cancel notice (§22) are untouched.
`++no-wallet-text` is a withdrawal's words now and says what a wallet is *not* needed for in the
same breath — a ship that reads "link a wallet" and gives up on a share it already owns has been
told the wrong thing. `++admit-why` is down to four reasons; no linked wallet is not one of them.

**How the proof suite says all this.** A thread can only poke as the ship it runs on, so it cannot
send `~sampel-palnet`'s own poke. Check 25 therefore proves the rule with the one player whose own
poke it *can* make — our own fake ship, which has linked nothing — and proves the refusal against
`p1` from the listed agent of `%demo`. The checks that merely need a balance *inside* an app use
`%test-move-in`, a **sandbox-only** admin arm that runs the same `++move-in-legs` through the same
`++commit` under its own journal kind. A go-live ledger refuses it: `sandbox` is born from
`++go-live` and no arm can flip it.

Record: `proof/no-wallet-to-play-20261214.txt`.

## §24 An App Settles Inside Itself (Mike, 14 December 2026)

Rule 12, as Mike amended it on 12 December, lets a holder move its whole
balance into an app "to play under that app's rules, the app giving back what
is left". Until today the kernel had no arm those rules could settle through.

**What was missing.** A game's outcome moves value between the holders inside
the game. The ledger's only ship-to-ship arms are `%receipt` and `%transfer`,
and rule 15 as Mike settled it makes both *purchases*: the payee is a vendor,
the payee signs, and `++payee-why` refuses a moon outright, because a moon may
never sell. None of that fits a payout. A winner is not selling anything, a
winner may be a moon, and a hand has no price. Asking a winner's wallet to sign
its winnings would also undo §20 the same day it was written: no wallet is
needed to play.

**The arm.** `%app-settle` takes an app, the app's own id for the settlement, a
list of lines — each debiting one holder's app account and crediting another's
— and an optional fee per holder. The legs go through `++commit` like
everything else, so I1, I2 and I3 are checked on the result and the settlement
is journalled and gets a receipt in the vault. Authorization is the poke of the
app's **listed agent**: `++act`'s role table asks for `[%app-agent app]` and
the allow-list answers, exactly as it does for `%move-out` and `%receipt`.

**What bounds it, since the kernel cannot judge fairness.** It cannot see
whether a hand was dealt honestly and it does not pretend to. What it can see
is where money goes:

  * every line is `[%app app _]` to `[%app app _]` — the same app on both
    sides, so a settlement cannot reach a `%player` account, another app's
    holders, the reserve by the back door, or outside custody. `++legs-why`
    refuses the rest by kind.
  * every fee is `[%app app _]` to `[%app app <the agent>]` — the house's own
    account, inside the same app, which it empties with `%move-out` like any
    other holder. **Never to the LLC**, whose revenue is stablecoins and never
    FHLO (rules 19, 20, 28).
  * the id is taken once, for ever, so the same hand, round or trade can never
    be settled twice — the same guard a receipt's id gets.
  * a holder's way out is `%move-out`, which returns the **whole** balance
    (rule 27).

So the power an app's agent has over the holders inside it is real and is
bounded: it can rearrange what is in the app and take its own charge, and it
can do nothing else with it. That is what rule 12's "under that app's rules"
means, and writing it down is better than pretending the kernel is deciding
poker hands.

**The charge cannot go to the reserve, and the invariants are what said so.**
The slot design of 7 December sent a poker table's cover charge to the reserve,
on the reasoning that the LLC's revenue is stablecoins and FHLO belongs in the
auction pool. Written that way, the first settlement this arm ever made
**halted the ledger**: I3 pins the reserve to the genesis reserve less 6,162
for each lot sold (rule 17), so *any* credit to it is a failed invariant, and
`++commit` refused the kernel's own new arm and halted rather than let the
figures drift. That is the invariants working exactly as intended, on the first
day they had something new to catch, and it is worth writing down as such.

So a charge goes to the house as a holder inside the app. The money is still in
escrow, still inside the app, and still leaves only by `%move-out`. Sending it
to the reserve instead would mean giving I3 a fees term —
`rv = genesis-reserve - lots x 6,162 + fees` — which weakens the one invariant
that pins the founder's reserve, and that is Mike's call, not this arm's. Until
he makes it, the kernel keeps the exact invariant and the house keeps its cut
where every other balance lives.

**`/app/[app]` and `/x/app/[app]`.** An app's agent runs on another ship and
cannot scry this ledger, so it has to be told. Every change to an app's
accounts is pushed as an `app-view` — the app, the ledger's sequence number,
and what each holder has — to whoever is subscribed to `/app/[app]`;
`++on-watch` lets that app's listed agent subscribe and nobody else, asking the
allow-list the same question `++act` asks. The same view is readable at
`/x/app/[app]`, so an agent that was not listening can start from a known
figure. Both come from `++app-view-of`, so what is pushed and what is read are
one answer, and the push is a diff of old state against new, so a poke that
changed nothing sends nothing.

**The kernel still knows nothing of poker.** There are no tables, hands or
seats in any of this and there must never be: Fhloston's game logic lives in
Fhloston's own repo (rule 30). What the kernel provides is the generic arm and
the generic view; a poker room, a tournament or a market builds its own meaning
on top. This is deliberately **not** the `s183-poker-slot-deposit` branch
re-applied -- that branch put `%buy-in` and `%hand-result` inside the kernel
agent, which is exactly what the split forbids. Its *rules* survive here (one
settlement per id, settled hand by hand by a listed host, the cover charge to
the reserve, nothing created, the balance back whole); its poker vocabulary
does not.

Proved by `ted/app-settle-proof.hoon` (seven checks, I1–I3 after each) and six
unit tests on `++settle-why`.

## §26 The Buy-In Cap, and What It Does Not Cover (Mike, 17 December 2026)

Red-team finding 7: `%app-settle` lines and the fee could drain a player's whole
moved-in balance on the listed app's word alone. So `%move-in` (and the sandbox's
`%test-move-in`) now carries `cap`, named by the player on the same poke, and
`%app-settle` refuses any settlement that would take a holder past `in + cap`, net,
for the session (`++buy-in-settle`; the figures are readable at
`/x/buy-in/[app]/[ship]`). The record is `proof/redteam-finding7-buyin-cap-20261217.txt`.
Every caller of `%move-in` sends the cap: Core's `%fhloston-player` (`%buy-in` takes
it from the player) and the one `%fhlo-adapter` every game desk carries.

**Purchases stay uncapped (Mike, 17 December 2026, "Yes to all 4").** Vendor-signed
receipts (`%receipt`, `%confirm`) and transfers (`%transfer`) are NOT counted against
any buy-in cap. The cap is about one thing: what an app may settle out of a balance
the player moved into it, on the app's word. A purchase is different: it is signed by
the vendor it pays (rule 15), so the payer is not trusting the app's word for the amount.
Its own limits, the signature, rule 15's closed list of what may be bought and the
once-only id, are what guard it.

## §29 The Tight Reconcile Guard (Mike, 24 December 2026)

A holder may spend a signed permit whenever they like inside its window, and the ledger books the
withdrawal out only afterwards. In between, W1 holds less than the ledger's figure. Before this change the
hourly check froze the ledger on that ordinary event, because I2 (custody owed is covered by W1 plus W2)
failed.

**The rule now.** W1 may be low by the exact amounts of permits that are on the ledger by id and that the
vault itself says it has paid. Nothing else explains a gap.

**How it is checked.** `++reconciled` takes the figure both nodes agree W1 holds. If any withdrawal still on
the books has a signed permit (`++signed-open`), the figure is parked and both nodes are asked `used(id)`
for each of those ids. When every id has a plain yes or no from both nodes, `++spent-sum` adds up the
amounts of the ids marked paid, and `++settle` compares W1 plus that sum with the ledger's figure:

| W1 plus the paid permits | What happens |
| --- | --- |
| equals the ledger's figure | agreement, and the stale brake is fresh again |
| differs, and still covers what is owed | the ledger's figure is corrected, with a notice, as before |
| does not cover what is owed | the ledger FREEZES, as before |

- **A live permit nobody has used explains nothing.** So a stolen signer key cannot hide behind one of the
  same size, and an expired unused permit needs no special case: its amount must be in W1 all along.
- **Asked in this order on purpose:** first the balance, then the ids. A permit used before the balance was
  read shows as used afterwards. One used in the seconds between the two reads can make the sum too high for
  that one check; the next check reads both afresh.
- **No answer decides nothing.** If the nodes disagree or one is down, there is no agreement and no freeze.
  The next hourly check starts again, and after `reconcile-max` (six hours) the stale brake stops signing.
- **It books nothing and refunds nothing.** That is still `%withdraw-expire`'s work, after the window. The
  questions go out on their own wire, `/spent`, so an answer cannot be taken for an expiry answer.
- **A paid permit whose window is over but which nobody has booked yet still counts,** because the chain
  proves where the amount went. Once it is booked, it explains nothing more.
- **No state change.** The parked figure and the answers live in `answers`, under `%short` and `%spent`.

**Known limits.**
- The freeze is I2: what is owed must be covered. If W1 holds tokens beyond what is owed (sent in by
  mistake, or a deposit not credited yet), a theft up to that surplus gives a correction and a notice, not a
  freeze. This was so before.
  Airdrop backing nobody has claimed is NOT such a surplus: it is on the books from genesis, in the Airdrop Pool,
  and I2 counts it as owed. `tools/backing-eval.py` shows it with the real mint's figures.
- After a withdrawal is booked, the next check corrects the ledger's W1 figure and the one after it agrees.
  If withdrawals were booked every single hour for six hours, no check would count as agreement and signing
  would pause until one did.
- Each check asks two nodes one question per signed withdrawal still on the books.

Proved off-ship by `tools/reconcile-eval.py`, which runs the real agent against a pretend chain.

## §30 A Top-Up or a Re-Deposit Waits for a Reading of W1 (Mike, 25 and 26 December 2026)

When a top-up is confirmed its tokens are already in W1, but the ledger's own figure for W1 is older. The
ledger used to credit at once, against the old figure. With nothing to spare that failed I2 and FROZE the
whole ledger, although nothing was wrong.

**The rule now.** Confirmed by both nodes, a top-up is parked. Both nodes are then asked what W1 holds, and
the top-up is credited only when that reading settles.

- **The reading must be asked for after the top-up was confirmed.** One already under way may be too old, so
  it credits nothing, and a new one goes out when it ends. Two questions about W1 are never out at once.
- **The guard of section 29 applies.** With signed permits on the books, the figure settles only when the
  vault has been asked about each of them.
- **No answer credits nothing and freezes nothing.** The top-up stays parked for the next good reading: the
  hourly one, a `%reconcile` by hand, or a new `%top-up-check`.
- **What freezes the ledger has not changed.** If W1, read again, still cannot cover the top-up, the ledger
  freezes as before: the top-up contract and the token contract then disagree about where the tokens are.
- **`%top-up-check` is refused until W1 has been read once,** because that is how the ledger learns its address.
- **No state change.** Parked top-ups live in `answers`, under `%topped`, and parked re-deposits under `%deposited`.

**A re-deposit follows the same rule** (26 December 2026). It lands in W1 too, and it froze the ledger the same way
once W1 had been read after the withdrawal it came from. One reading serves everything that was confirmed before it
was asked for. `%deposit-check` is refused until W1 has been read once. The two tests a re-deposit always had, not more than was
ever withdrawn and the flag for large amounts, are applied when it is credited.

Each top-up or re-deposit makes the ledger correct its W1 figure upward, with the usual notice that the chain disagreed.
The next hourly check did that before.

**Known limit.**
- `%top-up`, the old word-only credit, still does not read W1. It works only in a sandbox with no top-up contract.

Proved off-ship by `tools/top-up-read-eval.py`, and on a fake ship by the last part of `ted/deposit-credit-proof`.

## §31 A Halted Ship Gets a Tlon DM From the Host (Mike, 27 December 2026)

> "A halted ship should a DM from the host."

`%withdraw-halt` tells each ship it touched three ways: a fact on `/notice/[ship]` for the tile and
a Tlon DM, both with the full text (`++halt-text`), and one short line in that ship's dojo (`++halt-line`). One halt sends each ship one DM, however many
of its withdrawals were stopped.

- **Who sends it.** Escrow pokes `%chat` on its own ship, and Tlon sends the DM. Tlon takes this poke from its own ship
  only, so the DM is from the host.
- **No Tlon code on this desk.** The poke is a `%poke-as`: Gall turns escrow's plain noun into Tlon's
  `%chat-dm-action-1` with the mark on Tlon's own desk.
- **No Tlon on the host.** Escrow asks Gall whether `%chat` is running, and only when there is a halt to tell of. If it
  is not, the host's dojo says that no DM went. Without that question the poke would wait in Gall and go out whenever
  Tlon was started.
- **A DM can fail; the halt cannot fail with it.** The halt is in the ledger before the poke goes out. A refusal from
  Tlon is printed in the host's dojo. Nothing is tried again.
- **The dojo line must stay under 100 bytes.** For anything longer from another ship Urbit prints a hash and a size.
  The old line was about 190 bytes, so no ship could ever read it. The ids and the reason are in the DM and the notice.
- **No state change.**

Proved off-ship by `tools/auto-sign-eval.py`, and with the whole Tlon app on two fake ships by `tools/halt-dm-two-ship.sh`.

## §32 No Lifetime Cap, and Who May Change a Limit (Mike, 27 December 2026)

> "There should be no lifetime cap on withdrawals. Any limit should changeable, but only by the minting star. If this is
> a stipulation that has come into being by the time-locked smart contract then I would like to re-think things."

**It did not come from a contract.** The lifetime cap, 616,200 FHLO a ship, was a starting setting in this ledger
(`++go-live-caps`). No contract limits how much a ship may withdraw. State `%17` has no such figure at all, `%set-caps`
takes two numbers, and `++caps-why` is not told what a ship withdrew before. `++from-16` drops the old figure from a
ledger that had one, whatever it was, and changes nothing else. `withdrew` stays: the re-deposit reads it.

What is left, all of it in this ledger. Each is a setting, for every ship alike:

| Limit | A live ledger starts with | Set by |
|---|---|---|
| The most one permit may pay | 6,162 FHLO | `%set-caps` |
| The most one ship may ask for in any 24 hours | 61,620 FHLO | `%set-caps` |
| The hold between the request and the permit | 24 hours | `%set-hold` |
| How old the last agreement with the chain may be | 6 hours | `%set-reconcile` |
| How long a permit lives | 7 days | `%set-permit-window` |
| The pause on all withdrawals | off | `%set-paused` |
| The linked wallet must sign the request | on | `%set-withdraw-sig` |

- **Only the minting star.** These are admin pokes, and `++on-poke` takes admin from our own ship and from nobody else: not
  a ship that holds every role, and not the star's own moon. That was already so. With a switch key set the star's poke
  must also carry that key's signature, so the key adds a second lock and never replaces the first.
- **A receipt for every change.** New: `%set-caps`, `%set-hold`, `%set-reconcile` and `%set-permit-window` are in
  `++always-receipt`. Before, they were in the journal and had no receipt. The pause and the wallet signature are
  switches and had one already.
- **0 turns a cap off.** The day is always 24 hours; its length is not a setting.

Proved off-ship on the real agent by `tools/caps-eval.py`, and on a fake ship by `escrow-proof`, `go-live-proof` and
`tools/old-state-rig.sh` with `OLD=dae9b78 FROM=16`.

## §33 A Lot Sale Is Not a Theft: a Fall in the Reserve Waits for W1 (28 December 2026)

A sale moves 6,162 FHLO from the reserve (W2) into W1 in one transaction. The ledger reads the two one at a time. The
reserve's new figure beside W1's old one is a lot short, and I2 FROZE the ledger with nothing missing.

**The rule now.** A reserve figure that would leave what is owed uncovered is kept aside and not taken in. Both nodes are
asked what W1 holds, AFTER that figure came. When that reading settles, the reserve's figure is taken in as it stands.
A sold lot is in W1 by then. A stolen one is not, and the ledger freezes.

- **The reading of W1 must be asked for after the reserve's.** One already under way may be too old, so another goes out.
- **The reserve is then read once more.** Otherwise a second lot, sold in the seconds between the two readings, would
  hide a theft of the same size until the next hourly check.
- **Nothing is signed while it waits.** A permit that is due waits for the next try. A new request is refused only on a
  ledger with no hold, which would have signed it at once.
- **If W1 cannot be read,** the wait has an end. A shortfall still there at a reading of the reserve 90 minutes
  (`++w2-patience`) after the first one freezes the ledger without W1. With hourly checks that is the second hour.
- **If W1 has never been read,** the ledger does not know its address and cannot ask. It freezes at once, as before.
- **A fall in W1 itself still freezes at once** (section 29's guard is unchanged), and so does one during the wait.
- **No state change.** The figure waits in `answers`, under `[%short %w2]`, and its time under `[%since %w2]`.

**Known limits.**
- A theft from the reserve now freezes the ledger a few seconds later than before, or up to about two hours later if W1
  cannot be read. No permit is signed in between.
- A lot sold after the reserve was read but before W1 was read makes W1 look a lot richer. That can hide a theft of up to
  the same size until the reserve's next reading, at most an hour away. This was so before and has not changed.

Proved off-ship by `tools/sale-order-eval.py`.
