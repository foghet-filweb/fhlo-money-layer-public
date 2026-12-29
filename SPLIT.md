# The split: kernel code here, Fhloston Paradise code elsewhere

Mike, 11 December 2026: "begin the split in the repo between the Floston
code and the minting code."  The approved 30-rule FHLO kernel spec has it
as a rule: **no mention of Fhloston Paradise in mint code.**

This file records where the line falls, what has already been done, and
what is left.  It is written from the evidence in this repo, not from the
30-rule spec itself -- **the spec is not on this server** (see "Open
questions" below), so one rule here is quoted second-hand and one name is
left alone pending Mike's word.

## The direction is the reverse of the ask

The ask reads as "move the minting-star escrow code out of the Fhloston
Paradise code into its own repo".  That move already happened:
`0776fa0 "The minting star moves out of the sandbox and into its own
repo"`, and this repo's README has said so since.

What is actually crossing the line now goes the other way: **Fhloston
Paradise has leaked into the mint repo.**  Cover charges, poker-slot
deposits and Paradise withdrawal permits are all here.  So the split is
not an extraction out of a shared tree.  It is keeping the Paradise half
off the kernel line and landing it on the game side.

## Where the line already falls: `main` is clean

All of the Paradise work sits on three unmerged branches, stacked:

| branch | ahead of `main` | what it adds |
| --- | --- | --- |
| `s183-poker-slot-deposit` | 1 | a balance moves into a poker slot and back out |
| `paradise-withdrawal` | 2 | the above, plus Paradise's own cover-charge balance and withdrawal wallet (`PARADISE-WITHDRAWAL.md`, `ted/paradise-proof.hoon`, `ted/slot-proof.hoon`) |
| `paradise-permit` | 3 | the above, plus the withdrawal permit (`WITHDRAWAL-PERMIT.md`, `contracts/FhloWithdrawal.sol`, `ted/permit-proof.hoon`, `tools/permit_check.py`) |

**Nothing Paradise-shaped has been merged into `main`.**  That is the
single most useful fact about this split: the kernel line needs no
surgery, only discipline.  Do not merge those three branches into `main`
as they stand.

### Kernel, and staying

The four agents and their pure halves -- `%fhlo-escrow`, `%fhlo-auction`,
`%fhlo-collect`, `%fhlo-airdrop` -- bid parsing, the fingerprint, Vickrey
clearing, the Ethereum `personal_sign` wallet link, the bidder class, the
Ecliptic airdrop reads, and the timer proofs.  None of it names the game.

### Paradise, and leaving

Everything in the table above.  Its home is the Fhloston Paradise code
(`/path/to/core-repo`), beside the game-side ledger it talks to.

## Done on this branch (`kernel-split`)

The only Paradise mentions on the kernel line were in comments, and they
are now gone:

- `desk/lib/fhlo-auction.hoon` -- two comments pointed at the poker desk's
  `lib/poker-mint-class` as the bidder class's source.  The provenance is
  recorded here instead, which is where it belongs: **the bidder class in
  `++mint-class` was copied from `poker-r1 lib/poker-mint-class.hoon`.**
- `desk/ted/part-c.hoon` -- "are on the house (ted/part-c-ledger in the
  poker desk)" became "are checked on the game side, not here".

Comments only.  Every changed line begins `::`, checked mechanically, so
nothing the compiler reads moved.

## Two names that must NOT be renamed

The rule as stated would have both of these go.  Neither should.

1. **`++link-message` in `desk/lib/fhlo-auction.hoon`** produces
   `'Link ~zod to Fhloston, nonce 0'`.  That string is not a label: it is
   the exact text a bidder signs with their Ethereum wallet, which
   `++personal-hash` and `++recover` then verify, and which
   `desk/ted/auction-lib-test.hoon` pins.  Renaming it **invalidates every
   signature already collected**, including the run recorded in
   `proof/permit-run-20261208.txt`.  It is consensus-visible.  Left alone:
   **Mike's call.**
2. **`/tmp/fhloston-fakeship.lock` and `.owner` in `tools/airdrop-rig.sh`**
   are the server-wide flock every repo's fake-ship rig honours, under
   the FLANK-SPEED rule.  A rename here would break the mutual exclusion
   that stops two boots at once and takes the server's memory down with
   it.  A host resource name, not mint code.  Keep.

## What is left

1. **Decide the two names above** (Mike).  Until the link string is
   settled, the kernel line cannot be called rule-clean.
2. **Land the Paradise half on the game side.**  Take
   `paradise-permit` (it contains the other two) and move its Paradise
   content into `/path/to/core-repo` on a new branch there -- the cover-charge
   balance, the withdrawal wallet, the poker-slot deposit path, and the
   permit, with their proofs and docs.  Nothing goes on real ships.
3. **Decide what of the permit is generic.**  `contracts/FhloWithdrawal.sol`
   (paper only: compiled, never deployed) and `tools/permit_check.py` are
   EIP-2612 machinery.  If the kernel wants a withdrawal permit of its own,
   a Paradise-free version can land on `main`; if not, both leave with the
   rest.  This is a design question, not a mechanical one.
4. **Carry the `fakeship.sh` fix.**  `tools/fakeship.sh` exists only on the
   Paradise branches, and its copy still has the `--join` bug fixed in
   `bridle-repo`: it read the whole owner file with `awk`, so `$h` held
   every ship's name at once and the third boot of a run was always
   refused.  The fix is `head -1` on both reads.  Whichever repo keeps this
   script, carry it.

## Checked against the spec (12 December 2026)

The 30-rule kernel spec is now on the server: `/path/to/fhloston-specs/fhlo-kernel-spec.md`.
Mike settled the two names on 11 December 2026 at 4:44 PM PT ("Keep both"): the signed link
text and the rig lock stay as they are.

**Done in this increment**

- Paradise's half landed in `/path/to/core-repo`, on branch `paradise-escrow-import`, in
  `escrow-paradise/`. That folder holds the three-commit patch series, plain copies of the new
  files, and `fakeship.sh` with the `head -1` fix. It sits outside the desk and is not wired in.
  core-repo's own `tools/fakeship.sh` had the same `--join` bug and is fixed on that branch too.
- `PIECE2-DESIGN.md` (the poker-table escrow design) left this branch for the same folder.
- **The permit is kernel.** Rule 23: "escrow signs a permit, and the withdrawer submits it and
  pays the gas". So `contracts/FhloWithdrawal.sol` and `tools/permit_check.py` are not Paradise.
  They come to `main` in a form with no Paradise in it. Their EIP-712 domain `"Fhloston
  Withdrawal"` is signed text, like the link message, so it does not get renamed. It names the
  token's brand, not Paradise.
- Supply checks out: `pool-gen` + `res-gen` = 6,162 x 2^32 + 1,953,170,298 = 26,467,541,648,250
  (rules 3, 5, 17).

**`main` is NOT clean in code.** The earlier "nothing Paradise has been merged" holds only for
the three branches. The kernel's own escrow agent still carries game mechanics, and some of its
moves break the spec:

| rule | what `main` has | what the spec needs |
| --- | --- | --- |
| 30, 12 | `[%table room who]`, `%buy-in`, `%settle room hands final`, role `%game-host`: a poker table inside the mint (fee capped by `hands`) | no game in the kernel; a game's movement is a transfer between L1 planets through an escrow agent, **with the record naming the app** |
| 12 | `%transfer` has no app field | each record names the vendor's app |
| 13-15 | `%transfer` lets any ship send to any ship | a planet grants to its own moons only; a moon receives only from its parent and cannot pass tokens on; the planet cannot take a grant back on its own |
| 25, 28 | `%top-up` credits from outside, with no switch | top-off is built but OFF until counsel signs off |
| 18 | `moons-bid` flag in the auction (sandbox, off) | only L1 planets, stars and galaxies bid: delete the flag before any real value |
| 23 | `%withdraw-request` / `%withdraw-confirm` / `%withdraw-expire`, no permit on `main` | escrow signs a permit (to be extracted from `paradise-permit`); any number of linked wallets with one active (`%activate`); a pending permit expires and is settled only by what `used[id]` says on chain, and nothing moves if the chain cannot be read |
| 24 | no KYC switch | a separate switch, OFF (absent is equivalent for now) |

The agent's proofs (`escrow-proof`, `part-c`) cover these moves. Changing them is kernel work
that needs a rig run, so it is queued as the next kernel job, **"kernel ledger to spec"**:

1. Replace table, buy-in and settle with an agent-signed `%transfer` that carries `app=@tas`.
2. Add moon grants under rules 13-15.
3. Put top-up behind an off switch.
4. Delete `moons-bid`.
5. Extract the permit.
6. Re-prove on fake ships with a throwaway key.

## Open questions

- Rule 27 -- **DECIDED by Mike, 11 December 2026, 8:21 PM PT**: "The only way I can think of to
  defeat the double spend and fraud and stuff like that is to move the entire balance." / "I don't
  see why that should have to interfere with our ability to take a cover charge. The escrow will
  receive the receipt from the poker app and debit or credit the balance accordingly." So a balance
  moves from escrow into an app, or between apps, ONLY as the entire balance; cover charges, payouts
  and settlements are escrow debits/credits made from the app's signed receipt. A user who does not
  want to move the whole balance leaves it or withdraws it. Design in /path/to/fhloston-proven.md under
  "kernel ledger to spec".

## Step 5, the permit: extracted (12 December 2026)

From `paradise-permit` `d7b11bb`, with every game-side path left behind:
`desk/lib/fhlo-escrow.hoon` (EIP-712 digest, sign, recover: zuse's keccak-256 and secp256k1),
state `%2` (signer key and address, domain, window ~d7, permits), `%withdraw-request` signs a
permit over the player's one linked wallet when a signer is set (none: nothing signed, as before),
`%withdraw-confirm` spends it, admin `%set-permit-domain`, `%set-permit-window` and
`%set-withdrawal-signer` (sandbox only), peeks `/permit/settings`, `/permit/all`, `/permit/<id>`.
`ted/permit-proof.hoon` (5 checks), `tools/permit_check.py`, `contracts/FhloWithdrawal.sol`
(paper only, never deployed). Not brought: the void arm, Paradise withdrawals,
`WITHDRAWAL-PERMIT.md` (game-side prose; permit-SPEC.md on the server is the spec).

## The kernel is clean against all 30 rules (12 December 2026)

**Read the gap table above as a description of `main`, not of this branch.** `main` still holds
`[%table room who]`, `%game-host`, no `%app-agent`, no `%set-top-up`; an audit that reads `main`
and reports rules 12, 13-15, 18, 25 and 28 as missing is reading the right file on the wrong
branch. Every numbered item of "kernel ledger to spec" is done on `kernel-split`, the last of them
here, and no file under `desk/` now contains the words game, table, buy-in or the name of any
Fhloston app:

| rule | where it is kept | proven by |
| --- | --- | --- |
| 10-12 | `%receipt` / `%transfer`, signed by `[%app-agent app]`, idempotent on `app/id` -- which is why each subscription charge is its own purchase; every leg names the app in both accounts | escrow-proof 6, 7, 15, 18 |
| 13-15 | `%grant` planet -> its own moon (`sein:title`); no arm expresses a take-back; and since rule 12's amendment of 12 December 2026 a moon may BUY (`++payer-why`) and move its whole balance into an app, but may never be paid (`++payee-why`), never grant and never bid | escrow-proof 15 and 18; tests/lib/fhlo-escrow |
| 16 | a moon withdraws like anyone else | escrow-proof 15 |
| 17 | `++lot-pending-why`: reserve covers every pending lot plus one, one unpaid lot a ship | escrow-lib-test 7/7 |
| 18 | `++bidder-why` refuses a moon's and a comet's lot in the ledger, after `++eligible` has already refused them in the auction | escrow-proof 17 |
| 23 | the EIP-712 permit in `lib/fhlo-escrow` | permit-proof (12 December, unchanged since) |
| 25 | `%top-up` refused while `top-up=|`, and a fresh ledger starts `|` | escrow-proof 8 |
| 26, 27 | `++commit` checks I1-I3 on the candidate; whole-balance moves carry no amount field | escrow-proof 1-17 |
| 28 | `++legs-why`, called by `++commit` on the legs of EVERY entry: nothing mints but a confirmed top-off (and `%test-skew` in a sandbox), nothing reaches `%withdrawn` but a confirmed withdrawal, and nothing comes back out of it | tests/lib/fhlo-escrow, 13 cases |
| 30 | the %0 ledger's game accounts are no longer defined here, so `++on-load` refuses a %0 state in words instead of converting it | installs and loads on a fake ship |

**Rule 12 was amended on 12 December 2026** (Mike): a moon may buy a service and play in an app
with its whole balance; it may never sell or bid. The spec file carries the amendment and the
sentence it replaced. See `proof/moon-buys-20261212.txt`.

**What is NOT built, on purpose.** Rule 24's KYC switch stays absent: withdrawal takes no identity
check today, which is what the rule asks for, and an off switch nobody can turn on is the same
thing with more code. Rule 12's parties are "no moon, no comet", not "planets only" -- the rule
names two L1 planets, but rules 5 and 18 let a star or galaxy hold and bid, so refusing one as a
party to a receipt would be a business decision, not a spec reading. **It is Mike's call, and until
he makes it a star may be a party.** Rule 17's "eight lots of 6,162 a day" is a schedule, not a
ledger rule; nothing in this repo opens a daily lot by itself.

**The one thing that left with the table.** The %0 converter (`++from-0`: `[%table room who]` ->
`[%app %legacy-table who]`, summed over rooms, `%game-host` dropped from every allow-list) is in
git history at `8ce5910` and is the only way a pre-split ledger comes forward. No pier has ever
held a %0 state but a fake ship, so nothing is stranded; if one ever does, that converter belongs
in the game's own repo (core-repo `paradise-escrow-import`), not here.
