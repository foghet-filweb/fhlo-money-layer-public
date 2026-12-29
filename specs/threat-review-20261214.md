# Threat review — fhlo-escrow, branch kernel-split

14 December 2026. Read-only: nothing in this review changed a line of code, booted a ship or
touched the poker repo. Every claim below names the file and line it was read from, on
`kernel-split` at commit `09c751c`. Line numbers are of `desk/` unless the path says otherwise.

An outside critique raised four risks. Taken one at a time: what the kernel already does about it,
what is still open, and the smallest thing that would close it. **Gaps are ranked worst first
across all four**, at the end, because three of the four share one root.

---

## 1. Unauthorized transactions

### What the kernel already does

**One gate.** Every balance change in the ledger goes through `++commit`
(`app/fhlo-escrow.hoon:536`). It refuses while halted (`:538`), refuses a zero amount (`:539`),
applies rule 28 through `++legs-why` so no entry mints and none moves FHLO out of custody or back
into it except the one kind that may (`:542`), refuses a short balance (`:546`), files a signed
receipt into the vault (`:553`), and then checks invariants I1–I3 on the *candidate* state
(`:582`). If any fails, the old state stands and the ledger **halts** (`:585`). There is no second
path: no arm writes `balances` except through this one.

**Two doors, each gated.** `on-poke` checks the allow-list before it reads the mark
(`:1538–1541`), so a ship that is on no list cannot even get a parse error out of the agent.
`%fhlo-escrow-action` then needs the one role that request needs, from a fixed map
(`:672–695`); `%fhlo-escrow-admin` is accepted only from the host ship itself (`:1572–1574`).

**Replay.** Every keyed entry is recorded in `used` and refused the second time (`:573`,
`++used-key` `:587`). A signed switch flip binds its own deadline into the key, so one signed flip
applies once and can never be replayed (`:1448–1452`).

**No unsigned ship-to-ship movement.** A purchase — `%receipt` or `%transfer`, one shared path
(`:740`) — is refused unless it is exactly one line and the **vendor's active wallet signed** the
app, id, buyer, vendor, amount and what was sold (`:776` → `lib/fhlo-escrow.hoon:791–816`). A
vendor with no active wallet cannot sign at all (`lib:805`). The signature is recovered with the
same `++sig-signer` the withdrawal permit uses (`lib:583`).

**Chain facts need two independent nodes.** Nothing moves on one node's word: `++nodes-why`
refuses one node, a missing second, or the same provider twice (`lib:181–192`), and `++agreed`
treats "both arrived and both said the same word" as the only answer — anything else is *we could
not read it*, which moves nothing (`lib:195–212`). Each poke that starts a check sends two cards,
one per provider (`app:1554–1562`).

**Sandbox.** The four arms that could rewrite the world — `%set-wallets` (`:1309`),
`%set-withdrawal-signer` (`:1468`), `%test-skew` (`:1483`), `%reset` (`:1489`) — are refused when
the sandbox is off, and the go-live build starts with it off (`lib:54`, `++go-live`).

**A switch needs its own key.** Once a switch key is set, the host's own poke no longer flips
anything: only a flip that key signed does (`:1278–1294`, `:1413–1455`, `lib:327–373`).

### The gap

**The player's own signature is required nowhere.** A ship listed as `[%app-agent app]` may poke
`%move-in` and take **any** player's whole escrow balance into its app (`:714–727`). There is no
amount field, no signature field and no check that the player asked for it — `who.a` is any ship.
Inside the app, a receipt moving that balance onward is signed by the **payee** (`lib:791–816`),
which in a self-dealing app is the app's own owner. So the full path *player's balance → app →
app owner's balance* is authorized end to end without the player consenting to anything.

This is rule 10 working as written — "balances change only by signed instructions from a listed
escrow agent" — and the allow-list is the whole trust model. But it means the blast radius of one
compromised or dishonest app agent is every balance in escrow, not merely the balances already
inside that app.

**And the allow-list itself is written with no record.** `%allow` and `%deny`
(`:1302–1306`) set `allow` directly: they do **not** go through `++commit`. So the one state
change that hands out the power to move money leaves **no journal entry, no sequence number and no
receipt in the vault** — the permanent record is silent about who was given authority and when.
Every switch flip gets a receipt (`:47`, `always-receipt`); granting the withdrawal role does not.
Nor is `%allow` sandbox-gated or switch-key-signed, so at go-live it remains a plain unsigned poke
from the host.

### The smallest fix

Two small ones, in order of value:

1. **Route `%allow` and `%deny` through `++commit`** as zero-leg entries, and add both to
   `always-receipt` (`app:47`), exactly as `%switch` already is. Every grant of power then leaves a
   signed receipt in the vault that no arm can delete. Once a switch key is set, require its
   signature too, reusing `++switch-why` unchanged.
2. **Require the player's signature on `%move-in`**, over app, ship and amount, checked with the
   `++sig-signer` and `active.s` that `++purchase-why` already uses. No new machinery: the same
   shape as a purchase, a withdrawal permit and a wallet link, about fifteen lines.

---

## 2. Compromised signing keys

### What the kernel already does

**The ledger holds no power of its own on chain.** A withdrawal permit is a signed promise the
*player* submits and pays gas for (rule 23); whether it has been spent is the contract's answer,
not the ledger's — `used(bytes32)`, read through two nodes (`lib:412–440`), and a read that fails
returns nothing rather than "unspent" (`app:1070–1073`). `%withdraw-confirm` keeps the permit
rather than deleting it (`app:1019`), so the proof survives the moment it becomes final.

**Every signature is canonical or it is not a signature.** `++sig-signer` refuses a `v` outside
27/28, a zero or out-of-range `r` or `s`, and any high `s` under EIP-2 — the same conditions
`ECDSA.sol` enforces (`lib:583–609`). Signing normalises the same way (`lib:553–565`).

**Three separate keys, three separate jobs.** The withdrawal signer signs permits and receipts
(`app:1474`); the switch key signs every switch flip and nothing else (`app:1413`); a wallet's own
key signs its link to a ship, in plain readable text and with an expiry (`lib:272–325`). No one of
them can do another's job.

**The key is kept out of the backup.** `/x/backup` returns the whole ledger with `signer-key`
blanked, because a backup is a file that travels (`app:1796`). It is in no journal entry and on no
other scry path; a signer change records only the *address* it derives (`app:1474`).

**Setting it is sandbox-only.** `%set-withdrawal-signer` is refused once the sandbox is off
(`app:1468`), with the reason written beside it: *a key in agent state is a key in the pier and in
every backup*.

### The gap

Three things, all one subject.

**(a) `/x/dbug/state` hands out the key.** The agent is wrapped in `agent:dbug` (`app:1496`), and
dbug's own `on-peek` answers `/x/dbug/state` with `on-save:ag` — the entire state, `signer-key`
included (`lib/dbug.hoon:109`). So the comment at `app:1796` ("blanked here and NOWHERE ELSE does
it leave the pier") is not true while dbug is on. Dbug's *poke* side is properly fenced to the host
ship (`lib/dbug.hoon:37`); the scry is not fenced at all, so anything with local scry on the
host — another agent, a thread, the dojo — can read the key.

**(b) There is no go-live key ceremony.** Because `%set-withdrawal-signer` is sandbox-only, a
live ledger has **no way to be given a signer at all**. With none, `%withdraw-request` still moves
the player's balance into `withdrawal-pending` and simply signs no permit (`app:952–955`) — the
money is recoverable only through `%withdraw-expire`. So the live build either cannot pay anyone,
or the gate is lifted on the day, which is the moment the key enters agent state in the clear. What
Mike's note calls *"the real signer key comes last, where Mike says"* (`app:1465`) is not yet a
written procedure.

**(c) The key is a hot key.** However it gets in, a signer key in Gall state is in the event log
and in every pier copy, and it signs money out with no second factor and no per-permit human step.
The caps are the only brake, and they are off by default (see §4).

### The smallest fix

**Drop `agent:dbug` from the go-live build** — one line at `app:1496`, gated on `++go-live` the
same way the sandbox already is. That closes (a) outright.

For (b) and (c) the small code change is not the hard part: **write the ceremony down before the
day**. The decision to put to Mike is whether the live signer ever enters the ship at all, or
whether the ledger hands out an unsigned permit for an off-ship signer to finish — which is the
only shape where losing the pier does not lose the key. That is a decision, not a fix, so it is
parked here rather than guessed at.

---

## 3. Fraudulent merchants

### What the kernel already does

**A vendor cannot be paid without signing for it.** Every purchase is one line and carries the
vendor's own wallet signature over app, id, buyer, vendor, amount and kind
(`app:776` → `lib:791–816`). Escrow checks that the signature recovers the wallet that vendor has
**active** (`lib:814`) and holds no power of its own. So a receipt in the vault is evidence the
vendor itself produced, not something the house wrote down.

**A badge says the truth or it is refused.** `++registration-why` requires an app name, an entity
type, a state, a state business ID, a state-registry lookup URL and a hash of the business proof,
and refuses a proof file that is not an image or a PDF (`lib:859–881`). Only an L1 planet or a star
may register; a galaxy does not, a moon and a comet never (`lib:862`). A re-registration is
**appended**, keyed by app and proof hash, so an edited proof file shows up as a new hash with the
old one still on file, and nothing about a badge is ever deleted (`app:800–813`).

**The EIN is private and stays private.** It is on file, in no receipt, in no journal entry and on
no scry path; `badge-view` carries only `has-ein` (`sur:154–181`, `lib:884–905`).

**A moon can buy but never sell** (`lib:85`, `++payee-why`), so a fraudulent vendor cannot hide
behind a disposable moon — it must be a planet or a star with an Azimuth point to lose.

### The gap

**Registration is optional, and nothing checks it.** On 13 December Mike made rule 31 optional:
*"any planet or star may sell, registered or not; registration just adds the public badge."*
`++badge-why` was removed rather than left unused, so there is no gate — `escrow-proof` check 20
proves money moving to an unregistered planet on purpose (`ted/escrow-proof.hoon:1157`). And where
a badge does exist, `lookup` is only checked for being non-empty (`lib:875`): escrow never fetches
it, and the proof hash proves a file did not change, never that it was genuine in the first place.
A badge today is a self-assertion with a tamper-evident attachment.

**Mike's vendor rule of 13 December, 10:26 PM, reverses this for sellers** — a planet that sells
*must* post business-entity proof publicly in its app, entity form and state business ID public,
EIN private, with a lookup button anyone can use. That is now written into the kernel spec as
**rule 32** (`fhlo-kernel-spec.md`), paper only. It needs saying plainly that **rule 32 and the 13
December "rule 31 optional" decision contradict each other**, and 10:26 PM is the later of the two:
read in that order, rule 32 re-imposes for sellers the gate that was lifted hours earlier, leaving
rule 31's optional badge for anyone who is not selling. Paper and code now differ on purpose, and
the difference is listed here so no one mistakes the spec for the build.

**And there is no way back.** By rule 10 there are no arbitrators and no judgment calls; `++commit`
has no reverse entry and the vault never deletes. A purchase a buyer regrets is final on the
ledger. That is deliberate, but it is the residual risk: **the whole economic loss of a fraudulent
sale falls on the buyer**, and the ledger's contribution is evidence, not remedy.

### The smallest fix

Rule 32 is written. When Mike says build it, the smallest code shape is the one the gates were
designed for (`lib:818–821` says as much): add one field, `checked=(unit [when=@da by=ship])`, to
`registration`, surface it in `badge-view`, and have the app show **UNVERIFIED** until it is set.
The gate itself is then one line in `++act` beside the existing role check: a `%transfer` or
`%receipt` to a vendor with no badge is refused. One field, one gate, no new machinery — and the
day the state registries can be asked directly, the check moves into `++registration-why` where
the proof hash is today.

---

## 4. Economic losses

### What the kernel already does

**Three invariants, checked on every single change.** I1 conservation (total equals genesis plus
everything that ever came in), I2 solvency (custody never exceeds what the two custody wallets
hold on chain), I3 reserve (the reserve has fallen by exactly the lots sold, never more)
— `app:204–212`, named in plain words when one fails (`:214–225`), checked inside `++commit`
(`:582`) and never after the fact.

**A failure stops the ledger rather than continuing.** Any invariant failure keeps the old state
and sets `halted` (`:583–585`); every arm refuses while halted (`:538`, `:672`); `%resume` is
refused unless the invariants pass again (`:1477–1480`).

**The ledger corrects itself from the chain, not the other way round.** A reconcile reads a custody
wallet's token balance through two independent nodes; agreement is journalled with a receipt so a
reader can see *when* the books were last checked; disagreement replaces the ledger's figure with
the chain's, files a notice, tells Mike in the log, and — if custody is no longer covered —
**freezes the ledger** (`:1088–1130`).

**Three caps and a pause.** Per permit, per ship per day, per ship for ever (`lib:250–271`),
checked before a permit is issued, after the pause switch (`app:929–950`).

**A recording threshold, not a refusal.** A ship's re-deposits are marked to market at the last
auction clearing price and flagged at $9,998 in a rolling day (`lib:213–249`); with no price
nothing is marked and nothing is guessed (`lib:219`). Re-deposit starts off, and a deposit credits
only twelve blocks deep (`app:143–145`).

**A failed read never passes for good news.** Everywhere: expiry (`app:1070`), reconcile
(`app:1095`), `used` (`lib:440`), confirms (`lib:1061`).

### The gap

**Nothing schedules a reconcile.** It happens only when someone pokes `%reconcile`
(`app:1384–1400`); there is no timer anywhere in the agent — `on-arvo` handles only answers to
checks it already sent (`app:1806–1859`). So I2, the solvency invariant, is tested against
`w1`/`w2` figures that are **only as fresh as the last manual poke**. A custody wallet drained on
chain leaves every subsequent `++commit` passing I2 happily until someone remembers to ask.

**And the caps start at zero, which means no cap.** `++fresh` does not set them at all
(`app:125–162`) — they bunt to 0, and `++caps-why` reads 0 as "no cap" by design (`lib:258–262`).
A fresh go-live ledger therefore starts **unpaused, uncapped, with no switch key and no second
node**. The missing node is itself a brake (no chain read goes out at all), but the shape is worth
stating: the live build's safety depends on settings a person must remember to apply on the day,
not on where the build starts.

### The smallest fix

**Refuse to sign a withdrawal permit when the last agreed reconcile is stale.** One gate in
`%withdraw-request` beside the `++nodes-why` and `++caps-why` checks already there
(`app:929–950`): if the most recent `%reconcile`-agrees entry is older than a set age, no permit is
signed. It couples the brake to the risk without adding a scheduler, and it makes the staleness
visible instead of silent. A timer that pokes `%reconcile` hourly — the same cadence as the
snapshots in `snapshot-plan.md` — is the fuller answer, and belongs with that plan's go-live
switch-on rather than before it.

**And have the go-live build start capped.** `++go-live` already exists for exactly this kind of
one-word difference (`lib:54`); the caps belong beside it, so a live ledger cannot start with the
brakes off.

---

## The gaps, worst first

| # | Gap | Where | Smallest fix |
|---|-----|-------|--------------|
| 1 | A listed app agent takes any player's whole balance with `%move-in` and signs its own receipt out; the player signs nothing, anywhere | `app:714–727`, `lib:791–816` | a player signature on `%move-in`, same shape as a purchase (~15 lines) |
| 2 | `%allow`/`%deny` bypass `++commit`: the grant of money-moving power leaves no journal entry and no receipt | `app:1302–1306`, cf. `:47` | route both through `++commit`; add to `always-receipt` |
| 3 | `/x/dbug/state` returns the whole state, signer key included, undoing the blanking at `/x/backup`; and no go-live key ceremony exists | `lib/dbug.hoon:109`, `app:1468`, `:1496`, `:1796` | drop `agent:dbug` from the go-live build; write the ceremony down (decision for Mike) |
| 4 | Nothing schedules a reconcile, so I2 can pass on a stale custody figure; caps start at 0 | `app:1384–1400`, `lib:250–271` | refuse a permit on a stale reconcile; start the go-live build capped |
| 5 | A vendor badge is optional, self-asserted and unchecked, and no entry reverses, so a fraudulent sale is final on the buyer | `lib:859–881`, `ted/escrow-proof.hoon:1157` | rule 32 (written); later, a `checked` field and one gate |

Gaps 1, 2 and 3 share one root: **the host ship's authority is absolute and partly unrecorded**.
Nothing in the kernel limits what the host can authorize, and two of the paths by which it does so
leave nothing behind in the permanent record. That is the single most useful thing to fix, and
fixing it is cheap: gap 2 is a handful of lines, and gap 1 is the signature shape the kernel
already uses three times over.

Nothing here is a reason to stop. The money-moving paths — purchases, withdrawals, deposits,
switches — are each signed, each journalled and each receipted, and the one gate halts rather than
guesses. What is missing is a signature on the way *in* to an app, a receipt for the handing out of
power, and a key that never touches the pier.
