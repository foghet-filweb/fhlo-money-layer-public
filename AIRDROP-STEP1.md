# Money layer step 1: the Lazy Airdrop

Built on escrow pieces 1 and 2 (tag `s172-escrow-piece2-proven`, 2aae06d). Pieces 1 and 2 are
unchanged: `app/fhlo-escrow.hoon`, `sur/fhlo-escrow.hoon`, `mar/fhlo-escrow/*`,
`ted/escrow-proof.hoon` and `ted/part-c.hoon` are byte-identical to that tag. The only edit to
anything they own is one added line in `desk.bill`, so Gall starts the new agent beside them.

## Why a second agent and not a new version of `%fhlo-escrow`

The job asks for `/x/totals` to answer `claims`, `airdropped-total` and the sum of balances.
`%fhlo-escrow` already serves `/x/totals`, with piece 1's own `+$ totals` (genesis, total-in,
custody, withdrawn, wallets, margin, I1, I2, I3), and `ted/escrow-proof` and `ted/part-c` both
read it and cast to that type. Redefining that path would break pieces 1 and 2 and their tests,
which this job forbids. So the airdrop is its own agent, `%fhlo-airdrop`, with its own
`/x/totals` at `/gx/fhlo-airdrop/totals/noun`. It shares no state and no path with the ledger.

## Files

```
desk/sur/fhlo-airdrop.hoon          grant, action, state-0, state-1, totals
desk/lib/fhlo-airdrop.hoon          every rule, pure: the amount, the gate, migrate, claim, totals
desk/app/fhlo-airdrop.hoon          the Gall wiring: on-load, the %claim poke, /x/…
desk/mar/fhlo-airdrop/action.hoon   mark %fhlo-airdrop-action
desk/tests/lib/fhlo-airdrop.hoon    12 unit tests
desk/lib/test.hoon                  %base's test utilities, so -test runs in this desk
desk/desk.bill                      + %fhlo-airdrop
tools/airdrop-rig.sh                the fake-ship rig (five ships, @p names, not galaxies only)
tools/migrate-stub/app/…            version 0 of the agent, for the live migration test only
```

## 1. State

Per ship, in `grants=(map ship grant)`:

| field | type | meaning |
|---|---|---|
| `airdropped` | `@ud` | base units granted, once, for ever |
| `balance` | `@ud` | base units held now (step 1 never spends, so the two are equal) |
| `claimed-at` | `@da` | when the claim landed |

Totals in state: `claims=@ud` and `airdropped-total=@ud`.

**The new state version.** `state-0` is the empty pre-airdrop state; `state-1` adds the three
fields above. `++migrate` brings a `state-0` in with every new field empty — no grants, no
claims, nothing airdropped — and passes a `state-1` through unchanged. `on-load` is the only
caller.

## 2. The eligibility gate

Yes only for a **galaxy, star or planet** (`clan:title` is `%czar`, `%king` or `%duke`) that is
on the **L1 test list**.

> **TEST STUB.** `++l1-test-list` in `lib/fhlo-airdrop.hoon` is a hard-coded list standing in for
> the Ecliptic read — asking the Azimuth L1 contract whether the point is held on L1 rather than
> deposited to the naive rollup. That read is not built, and nothing in this step touches a chain.
> The stub is labelled as such in the code, in a banner comment, and it is the only thing standing
> in for Ecliptic. The `clan:title` half of the gate is real and stays.

The stub list deliberately carries a moon and a comet as well as points that should pass, so a
test that refuses them proves the clan check on its own rather than merely that they are absent
from the list.

## 3. The `%claim` poke

No payload: `[%claim ~]`, as mark `%fhlo-airdrop-action` from a point that carries the desk, or as
`%noun` from one that does not. The claimer is `src.bowl`, so **a claim is only ever accepted from
the claiming point itself** — there is no "claim for that point there" call to abuse.

| case | effect | answer |
|---|---|---|
| eligible, unclaimed | `airdropped` and `balance` both `6,162 x 10^18`, `claimed-at` stamped, `claims` and `airdropped-total` bumped | ack |
| already claimed | nothing changes | `"already claimed"` |
| ineligible | nothing changes | `"refused"` |

An answer is a nack carrying that exact tape, which is how it reaches a claimer on another ship,
and it is printed on the host too. `6,162 x 10^18 = 6162000000000000000000` base units.

## 4. Scries

| path | answer |
|---|---|
| `/x/totals` | `[claims airdropped-total balance-sum]`, the last being the sum of every balance |
| `/x/grant/<ship>` | that ship's `grant` (zeroes if it never claimed) |
| `/x/balance/<ship>` | that ship's `balance` |
| `/x/eligible/<ship>` | the gate's answer for that ship |

## 5. Proof

### Unit tests — 12 passed, 0 failed

`-test /=fhlo-escrow=/tests ~`, `ok=%.y`, run on fake `~zod` and again on the escrow moon at the
final code. The five the job names, and seven more:

- `test-comet-refused` — a comet, though the stub list carries it
- `test-moon-refused` — a moon, though the stub list carries it
- `test-unlisted-planet-refused` — a planet that is not on the list
- `test-listed-planet-accepted-once` — granted once; the second claim answers "already claimed"
- `test-claim-amount` — `claim-amt` is `6162000000000000000000`
- `test-one-fhlo-is-ten-to-the-eighteen`, `test-migrate-0-to-1-is-empty`,
  `test-migrate-1-keeps-the-ledger`, `test-galaxy-and-star-on-the-list-are-eligible`,
  `test-a-refused-claim-moves-nothing`, `test-rig-planet-eligible-its-moon-is-not`,
  `test-two-claims-sum-in-totals`

### Fake-ship run, 2026-12-04, five fresh fake ships

| ship | clan | sponsor | part |
|---|---|---|---|
| `~zod` | galaxy | — | the fake network's root; also the first compile and test host |
| `~marzod` | star | `~zod` | sponsor of the moon and the planet |
| `~doznec-dozzod-marzod` | moon | `~marzod` | the escrow moon: carries the desk and both agents |
| `~sampel-marwes` | planet | `~marzod` | on the L1 stub list; the claimer |
| `~doznec-sampel-marwes` | moon | `~sampel-marwes` | on the stub list, and still a moon |

Results, every one as the job specifies:

1. The desk was `|new-desk`'d empty and built from this sandbox's files alone; `|install` booted
   `%fhlo-escrow` and `%fhlo-airdrop`. All 27 desk files byte-identical to the repo.
2. **The migration, live.** `tools/migrate-stub` (version 0, state `[%0 ~]`) was committed and
   installed first; committing the real agent over it made Gall call `on-load` with a live
   `state-0` vase — `gall: reloading`, `gall: bumped`, no `%load-failed`, no Clay rollback — and
   `/x/totals` then read `[0 0 0]`.
3. `~sampel-marwes` claims: ack. Host: `~sampel-marwes claimed 6.162.000.000.000.000.000.000`.
   `/x/balance/~sampel-marwes` = `6162000000000000000000`.
4. `~sampel-marwes` claims again: nack `already claimed`, read on the planet itself. Totals
   unmoved.
5. `~doznec-sampel-marwes` (the planet's moon) claims: nack `refused`, read on the moon itself.
   Totals unmoved. It is **on** the stub list, so this is the clan gate refusing it.
6. `/x/totals` = `[1 6.162.000.000.000.000.000.000 6.162.000.000.000.000.000.000]` — claims 1,
   `airdropped-total` and the balance sum both 6,162 x 10^18.
7. Also checked: the escrow moon claiming on its own agent is `refused` (it is a moon), so the
   host cannot grant itself.

### Pieces 1 and 2 still pass

- `-fhlo-escrow!escrow-proof` (DESIGN §13 Part A): **ALL PASS, 15 of 15**, on `~zod` and again on
  the escrow moon with `%fhlo-airdrop` installed beside it.
- Part B's substitute: `~sampel-marwes` sent the escrow moon a `%buy-in` over Ames and was
  refused, `~sampel-marwes is not on the allow-list`. The published Part B pokes `~binzod` from
  `~sampel-binzod`; this job is fake ships only, so a fake planet stood in for livehost. The check
  is the same one.
- `ted/part-c` builds (`-build-file`) but was not run: it audits the journal of a played poker
  session with `~sampel-binzod`, which no fake ship can produce and this job forbids.
- `%fhlo-escrow`'s own `/x/totals` still answers piece 1's shape.

### Limits kept

Fake ships only, every pier under `/tmp/money-fakes`, each a fresh boot, every one shut down with
`|exit` and its pier removed. No comet, nothing on `~sampel-binzod`, `~binzod`, Sepolia or any
chain, and `/path/to/poker-repo` untouched. One rig at a time: the first urbit held
`/tmp/fhloston-fakeship.lock` for its whole life, and the lock is free again. Every boot started
at or above 2,500 MB available; the live floor (1,000 MB) was never approached — the lowest
reading was 2,251 MB — and swap grew 291 MB against its 500 MB limit.

**Five ships fit without lowering the boot floor** because `|pack` + `|meld` on a just-booted
fake ship gives back the ~500 MB of loom it will never use again (`airdrop-rig.sh reclaim`). Two
boots were refused by the floor at 2,433 and 2,377 MB available and were retried after a reclaim,
which is the guard working, not a failure.

### Two faults found and fixed

1. `on-poke` read a `%noun` poke with `!<(action vase)`. The `%noun` mark's type is `*`, which
   does not nest under `action`, so the first real claim nacked `nest-fail` instead of being
   granted. A point without the desk can only poke `%noun`, so this was the whole cross-ship
   path. Now `%noun` is clammed with `;;` and the typed mark still uses `!<`.
2. `airdrop-rig.sh`'s `--join` guard read the owner file with `awk` across every line, so it saw
   `money` and `+` once a second ship had joined and refused the third boot. It reads the first
   line now. The rig's own ruler, not the product.
