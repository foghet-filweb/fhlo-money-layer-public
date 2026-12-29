# Decision log: the money layer, 23 to 28 December 2026

Written for Neal, who is auditing the money layer. One entry for each choice: what was chosen, why, where it is
in the code, and what to look at hard. Mike asked for it on 24 December, 4:37 PM: "I want the money layer to have a lot
of notes or handoffs to explain choices when Neal comes in to audit the money layer."

**How to read it**
- **Words in quotation marks under "Mike's words" are Mike's own.** Where an entry has none, no exact words are on
  record, and the choice comes from the plan he approved.
- **Where the quotes come from:** Claude Duet, the assistant that briefs this work, copied them from its records of
  its talks with Mike. They were not checked against the original messages here. Times are Pacific, 2026.
- That plan is "FHLO Reserve and Auction: Final Plan". Mike's approval, 24 December: "That choices enacted with
  code, I approve the plan." It covers entries 1 to 14, except where an entry says otherwise.
- **Why** gives the reason on record. Where none was written down, the entry says so.
- **Where the code is:** all of it is on branch `reserve-auction`, which is built on `kernel-split` and not merged into
  it yet. Entry 19 was written on `kernel-split` and merged into `reserve-auction` on 25 December (entry 21).
  The copy of this log on `reserve-auction` is the newer one.
- All of it has run on test networks and throwaway ships only. Nothing is on mainnet.

**Words used here**
- **W1**: the withdrawal vault contract, `FhloWithdrawal.sol`. It holds the tokens behind every ship's balance.
- **The ledger** or **escrow**: the Urbit agent `%fhlo-escrow`, which records what each ship is owed.
- **Permit**: a signed message from escrow that lets one wallet take one amount out of W1 once, before a deadline.
- **Lot**: 6,162 FHLO.

| # | Choice |
| --- | --- |
| 1 | [Our own fixed-supply mint, not Slab](#1-our-own-fixed-supply-mint-not-slab) |
| 2 | [The mint splits the supply in two](#2-the-mint-splits-the-supply-in-two) |
| 3 | [A reserve contract with no owner](#3-a-reserve-contract-with-no-owner) |
| 4 | [Eight lots a day for 36,525 days](#4-eight-lots-a-day-for-36525-days) |
| 5 | [A separate wallet for the auction's USDC](#5-a-separate-wallet-for-the-auctions-usdc) |
| 6 | [Deposits go straight into W1](#6-deposits-go-straight-into-w1) |
| 7 | [Withdraw any balance, whole or part](#7-withdraw-any-balance-whole-or-part) |
| 8 | [24-hour hold, then escrow signs and the holder submits](#8-24-hour-hold-then-escrow-signs-and-the-holder-submits) |
| 9 | [A person can halt withdrawals](#9-a-person-can-halt-withdrawals) |
| 10 | [Moons can withdraw](#10-moons-can-withdraw) |
| 11 | [One kind of ship-to-ship transfer](#11-one-kind-of-ship-to-ship-transfer) |
| 12 | [Test chips](#12-test-chips) |
| 13 | [The road from games to escrow is kept and is off](#13-the-road-from-games-to-escrow-is-kept-and-is-off) |
| 14 | [Cover charges stay out of escrow](#14-cover-charges-stay-out-of-escrow) |
| 15 | [A pause cancels lots not yet settled](#15-a-pause-cancels-lots-not-yet-settled) |
| 16 | [An unpaid sale lapses after 30 days](#16-an-unpaid-sale-lapses-after-30-days) |
| 17 | [The pause wallet is fixed](#17-the-pause-wallet-is-fixed) |
| 18 | [Multisig for the Windfall address is deferred](#18-multisig-for-the-windfall-address-is-deferred) |
| 19 | [The tight reconcile guard](#19-the-tight-reconcile-guard) |
| 20 | [A bidder who never reveals gets a full refund](#20-a-bidder-who-never-reveals-gets-a-full-refund) |
| 21 | [The guard goes in before the auction test ends](#21-the-guard-goes-in-before-the-auction-test-ends) |
| 22 | [How the Sepolia run tests the guard](#22-how-the-sepolia-run-tests-the-guard) |
| 23 | [Found, not changed: a top-up can freeze the ledger](#23-found-not-changed-a-top-up-can-freeze-the-ledger) |
| 24 | [The full audit passes on the merged code](#24-the-full-audit-passes-on-the-merged-code) |
| 25 | [A top-up waits for a fresh reading of W1](#25-a-top-up-waits-for-a-fresh-reading-of-w1) |
| 26 | [Found, not changed: a re-deposit can freeze the ledger the same way](#26-found-not-changed-a-re-deposit-can-freeze-the-ledger-the-same-way) |
| 27 | [A re-deposit waits for a fresh reading of W1 too](#27-a-re-deposit-waits-for-a-fresh-reading-of-w1-too) |
| 28 | [The Sepolia sale, and the auction left paused](#28-the-sepolia-sale-and-the-auction-left-paused) |
| 29 | [A halted ship gets a DM from the host](#29-a-halted-ship-gets-a-dm-from-the-host) |
| 30 | [Is unclaimed airdrop backing counted as owed? It always was](#30-is-unclaimed-airdrop-backing-counted-as-owed-it-always-was) |
| 31 | [A reserve and auction on Sepolia for the red team](#31-a-reserve-and-auction-on-sepolia-for-the-red-team) |
| 32 | [The mint rehearsed on Sepolia, with two of three officers](#32-the-mint-rehearsed-on-sepolia-with-two-of-three-officers) |
| 33 | [A lot sale no longer freezes the ledger](#33-a-lot-sale-no-longer-freezes-the-ledger) |
| 34 | [No lifetime cap on withdrawals](#34-no-lifetime-cap-on-withdrawals) |

---

## 1. Our own fixed-supply mint, not Slab

- **Chosen:** our own token contract. The full 26,467,541,648,250 FHLO is made once, when the contract is deployed.
  It has no owner, fee, pause, burn or upgrade, and nobody can make more.
- **Why:** Slab, the token launcher made by tocwex, takes a 10% fee in the minted token. That is 2,646,754,164,825
  FHLO. What was left would not have covered the airdrop, before counting any reserve. Slab also had an invite
  list, and its form stops at 100,000,000 tokens.
- **Mike's words:** "I'm not going to give them 10% and our elegant formula requires that SA/V calculation. Let's make our own
  code." (23 Dec, 5:35 PM)
- **Code:** `contracts/FhloToken.sol`. Tests: `tools/mint-test.mjs`.
- **Look at:** that no function can add supply. Rule 4 also holds: Slab's code is under the GPL, and none of it was
  copied. The check, and its caveat: `docs/PROVENANCE-tocwex-20261226.md`.

## 2. The mint splits the supply in two

- **Chosen:** at the mint, 1,953,170,298 FHLO goes straight to the reserve contract. The other
  26,465,588,477,952 FHLO, which is 6,162 x 2^32, goes to W1.
- **Why:** the first version sent everything to one address, and someone would then have had to move the reserve
  by hand. This way nobody holds it in between.
- **Mike's words:** none on record beyond the approval.
- **Code:** the constructor of `contracts/FhloToken.sol`.
- **Look at:** the contracts name each other, so their addresses are worked out before they exist. The token is
  deployed last and refuses unless W1, the reserve and the auction are in place and agree.

## 3. A reserve contract with no owner

- **Chosen:** the reserve has no owner, no admin key, no pause and no setting. Tokens leave by two doors only:
  - **Lot delivery:** the auction contract reports a paid lot, and 6,162 FHLO goes into W1.
  - **Wallet Windfall:** after the term ends, anyone may trigger it, and everything left goes to the minting star's
    LLC address, fixed at deploy.
- **Why:** nobody, Mike included, can move the reserve in any other way. A lot goes to W1 and not to the winner's
  wallet, so a bought balance is held and withdrawn under the same rules as any other.
- **Mike's words:** 
  - "Prepare the time-locked 100 year contract for the remainder of the air drop. Should be about 1.9B tokens."
    (23 Dec, 6:11 PM)
  - "The reserve must iron clad." "What I really don't want to do is have the auction get fouled once deployed."
    (24 Dec, 9:25 AM)
- **Code:** `contracts/FhloReserve.sol`. Tests: `tools/reserve-test.mjs`.
- **Look at:** with no owner, a mistake in this contract cannot be repaired after mainnet. It deserves the hardest
  reading of all.

## 4. Eight lots a day for 36,525 days

- **Chosen:** at most eight lots a day, for 36,525 days (100 years) from the first auction. A missed or paused day
  is missed for good. The end date never moves.
- **Why:** the pace and the end are known from the first day, and no one can change them. No longer reason was
  written down.
- **Mike's words:** "Prepare the time-locked 100 year contract for the remainder of the air drop." (23 Dec, 6:11 PM)
- **Code:** `LOTS_A_DAY` and `TERM_DAYS` in `contracts/FhloReserve.sol`.
- **Look at:** the most that can ever be sold is 8 x 36,525 x 6,162 = 1,800,536,400 FHLO. So at least
  152,633,898 FHLO goes to the Windfall address even if every lot sells.

## 5. A separate wallet for the auction's USDC

- **Chosen:** a winner's USDC goes to an "extraction wallet" that a person empties. It never shares a key with W1.
- **Why:** sale money and holders' tokens stay apart. A key lost on one side does not open the other.
- **Mike's words:** "We need total separation." (24 Dec, 9:25 AM)
- **Code:** `extraction` in `contracts/FhloAuction.sol`. The address is fixed at deploy.
- **Look at:** the contract refuses W1's address and the address of the key that signs W1's permits. It cannot know
  whether one person holds both keys. That part is a matter of practice.

## 6. Deposits go straight into W1

- **Chosen:** a holder brings FHLO back through the deposit contract. It goes from their wallet into W1 in the same
  step, and escrow credits the ship one for one. There is no separate top-off wallet.
- **Why:** the first deposit and top-up contracts kept what they received and had no way to pass it on. W1 could
  not have paid those tokens out again.
- **Mike's words:** none on record beyond the approval.
- **Code:** `contracts/FhloDeposit.sol` and `contracts/FhloTopUp.sol`. Tests: `tools/deposit-test.mjs`.
- **Look at:** escrow credits only after 12 blocks, and only when two nodes agree. Both roads are switched off.

## 7. Withdraw any balance, whole or part

- **Chosen:** a holder may withdraw any credited balance, all of it or some of it, whether it was airdropped,
  bought, deposited or granted.
- **Why:** the plan calls this "a core job of escrow".
- **Mike's words:** "The escrow app should allow withdrawal in whole or in part, regardless of the source of funds."
  (24 Dec, 1:42 PM)
- **Code:** `%withdraw-request` in `desk/app/fhlo-escrow.hoon`. A ship can ask for its own withdrawal and needs no
  role to do so.
- **Look at:** two caps still apply: 6,162 FHLO a permit and 61,620 a day. They are starting settings for a live ledger,
  and the minting star can change them. The cap for the life of a ship is gone (entry 34).

## 8. 24-hour hold, then escrow signs and the holder submits

- **Chosen:** a request waits 24 hours. Then escrow signs the permit by itself, unless a person has halted it. The
  holder sends the permit to W1 and pays the gas.
- **Why:**
  - The hold gives a holder time to cancel a request they did not make.
  - Signing by itself means no person has to approve each withdrawal.
  - A contract cannot charge the holder's wallet, so the holder has to be the one who submits.
- **Mike's words:** "Approve withdrawals 24 hours after validity in order to allow a human to review." (24 Dec, 1:04 PM)
- **Code:** `++sign-sweep` and `++issue-held` in `desk/app/fhlo-escrow.hoon`. Tests: `tools/auto-sign-eval.py`.
- **Look at:**
  - These checks stay: the linked wallet's signature, the caps, the pause, the stale check and a destination fixed
    at the time of the request.
  - A signed permit cannot be called back. W1 pays it until its deadline.
  - Whoever holds the signer key can empty W1. Where the real key will live is **not decided**. It must be before
    any real tokens are held.

## 9. A person can halt withdrawals

- **Chosen:** a person can halt one withdrawal, a named batch, or every one still waiting. Each ship affected gets
  one automatic notice, with the reason. A halted withdrawal can be released, or cancelled by its holder.
- **Why:** permits now sign themselves, so a person needs a way to stop one in time.
- **Mike's words:** "A human should be able to halt a withdrawal by batch or by individual withdrawal, but the transactions
  should proceed if no human calls for a halt." (24 Dec, 1:22 PM)
- **Code:** `%withdraw-halt` and `%withdraw-release` in `desk/app/fhlo-escrow.hoon`.
- **Look at:** a halt must land before the permit is signed. The notice is a line in the ship's
  dojo, an entry for the tile and, since 27 December, a Tlon DM from the host (entry 29).

## 10. Moons can withdraw

- **Chosen:** a moon may withdraw its balance, under the same rules as any ship.
- **Why:** a planet can grant tokens to its own moon (entry 11), and a balance nobody could withdraw would be stuck.
  This reason is ours; none was written down.
- **Mike's words:** none on record beyond the approval.
- **Code:** the same `%withdraw-request`. It has no rule against moons.
- **Look at:** a moon needs its own linked wallet, and the wallet signs. A moon is not on Azimuth, so it cannot bid
  in an auction. The airdrop goes to L1 galaxies, stars and planets, not to moons.

## 11. One kind of ship-to-ship transfer

- **Chosen:** the only transfer between ships is from an L1 planet to a moon it spawned. Escrow refuses every other.
- **Why:** the plan says it "blocks laundering while letting a casino run a gaming parlor from its planet".
- **Mike's words:** "The only ship-to-ship transfers allowed should be from L1 planet to moons spawned under its own auspices."
  (24 Dec, 1:33 PM)
- **Code:** `%grant` in `desk/app/fhlo-escrow.hoon`, and `++ship-move-why` in `desk/lib/fhlo-escrow.hoon`.
- **Look at:** the code for purchases and app settlements is still there and is refused. `%set-ship-moves` turns it
  on in a sandbox only, and a live ledger refuses that setting. A grant cannot be taken back.

## 12. Test chips

- **Chosen:** games use "test chips", which are never called FHLO. A player starts with 1,000 and can refill at
  will. Ships cannot pass them to each other. **Every test-chip balance goes to zero at go-live.**
- **Why:** games can be played and tested with nothing of value in them. Nothing promises that test chips become
  tokens.
- **Mike's words:** "Let's leave the balance of test chips at 1000 and allow people to replenish at will. We will move all
  balances to zero when we go live with the game." (24 Dec, 1:44 PM)
- **Code:** branch `test-chips` in nine game repos, each with `docs/TEST-CHIPS.md`. Fhloston Poker is separate work
  and is not covered here.
- **Look at:** the escrow ledger never sees test chips. Setting them to zero is a go-live step that someone must do
  and check.

## 13. The road from games to escrow is kept and is off

- **Chosen:** the code that could connect a game to escrow stays in place, switched off, until a license and a legal
  opinion are in hand.
- **Why:** this is the legal fail-safe. Until then no game can move FHLO.
- **Mike's words:** 
  - "We keep the code to connect, but leave it switched off. Please DO NOT strip existing code." (24 Dec, 1:33 PM)
  - "Our fail-safe to prevent violating gambling laws is not to hook-up the escrow app to the gaming app until we
    have permission: a license and legal opinion." (24 Dec, 1:42 PM)
- **Code:** `app/fhlo-adapter.hoon` in the game repos, and the bridge in Core's `app/fhloston-ledger.hoon`.
- **Look at:** a fresh install of five games used to start with this switch **on**. That was found and fixed on
  24 December. Check the default on a fresh install, not only on an upgraded one. Counsel has still to confirm that
  "no connection" is enough.

## 14. Cover charges stay out of escrow

- **Chosen:** escrow takes no cover charge. Each licensee's cover charge goes to that licensee's own wallet, named
  on one line of the game's code.
- **Why:** the plan says "Escrow only debits and credits ships."
- **Mike's words:** none on record beyond the approval.
- **Code:** `%app-settle` refuses any fee. The line is in `lib/cover-wallet.hoon` in each game repo.
- **Look at:** the wallet is not set anywhere yet, and nothing pays to it yet.

## 15. A pause cancels lots not yet settled

- **Chosen:** the legal pause takes effect at once. It cancels every lot that has opened and is not settled, and all
  bidders on those lots can take back their full lock. Starting again needs 30 days' notice, and so does a change of
  reserve price or payment token.
- **Why:** if there is a legal reason to stop, a half-finished sale should not complete during the stop.
- **Mike's words:** "Agreed. Immediate pause and 30-day notice. Let's make sure we know where to find that button." (24 Dec,
  12:03 PM). Those words cover the pause and the notice. Cancelling the open lots was the builder's reading, listed for
  Mike and then kept as a choice.
- **Code:** `pause` and `_void` in `contracts/FhloAuction.sol`. The button is `web/pause.html`.
- **Look at:** a winner who has not settled yet loses the lot. A pause does not stop withdrawals; entry 9 does that.

## 16. An unpaid sale lapses after 30 days

- **Chosen:** a sold lot must be settled within 30 days. After that the sale is off, the winner can take back their
  lock, and the lot stays in the reserve.
- **Why:** without a limit, a winner's USDC could be locked for ever if a lot could not be settled.
- **Mike's words:** none on record. This was also the builder's choice, listed for Mike and then kept.
- **Code:** `SETTLE_WINDOW` and `_lapsed` in `contracts/FhloAuction.sol`.
- **Look at:** anyone can settle a lot, so a winner cannot block a sale by staying quiet. They could only gain if
  nobody at all settled it for 30 days.

## 17. The pause wallet is fixed

- **Chosen:** one wallet, the `manager`, holds the pause and the two other levers. It is set at deploy and can never
  be changed. On mainnet it will be a multisig. **Its signers are still to be decided.**
- **Why:** a wallet that could be swapped would be one more way in. With a multisig, one lost key does not lose the
  button.
- **Mike's words:** none on record.
- **Code:** `manager` in `contracts/FhloAuction.sol`. On Sepolia it is a single test key.
- **Look at:** if this wallet is lost, nobody can ever pause again, and if it is lost during a pause, the auctions
  never restart. The manager cannot touch a lock, pick a winner, redirect money or reach the reserve.

## 18. Multisig for the Windfall address is deferred

- **Chosen:** decide later whether the LLC address that receives the Wallet Windfall is a multisig.
- **Why:** the Windfall cannot happen for 100 years. No other reason was written down.
- **Mike's words:** "Deferred." (24 Dec, 1:04 PM)
- **Code:** `llc` in `contracts/FhloReserve.sol`.
- **Look at:** the address is fixed at deploy, so this has to be settled **before mainnet**. It cannot be changed
  later.

## 19. The tight reconcile guard

- **Chosen:** every hour escrow compares what W1 holds with its own books. W1 may be low only by the exact amounts of
  permits that escrow signed, that are on its books by id, and that the vault says it has paid. Any other shortfall
  freezes the ledger.
- **Why:** when a holder used a permit, W1 went down before the books did. The old check froze the whole ledger on
  that ordinary event. Loosening the check in general would have let a theft pass as a withdrawal.
- **Mike's words:** none on record. He approved this job on 24 December.
- **Code:** `++reconciled`, `++spent` and `++settle` in `desk/app/fhlo-escrow.hoon`, and
  `++spent-sum` in `desk/lib/fhlo-escrow.hoon`. `DESIGN.md` §29 has the full account. Tests:
  `tools/reconcile-eval.py`.
- **What the tests show:**

  | Case | Result |
  | --- | --- |
  | A holder uses a permit | No freeze. The check counts as agreement |
  | An unused permit expires and its amount is in W1 | No freeze |
  | An unused permit expires and its amount is missing | Freeze |
  | A gap larger than the used permits, by one token | Freeze |
  | A permit that is not on the books, as with a stolen signer key | Freeze, even when it is the same size as a real unused one |

- **One difference from the rule as it was put to Mike.** He was told a permit stops explaining a gap when it
  expires. As built, a permit the vault has **paid** still explains its amount after that date, until the
  withdrawal is booked. Otherwise every paid withdrawal would freeze the ledger at the end of its window. An
  **unused** permit never explains a gap, before or after it expires.
- **Look at:**
  - If W1 holds more than is owed, for instance tokens sent there by mistake, a theft up to that surplus gives a
    notice and not a freeze. No holder's balance is short in that case. Airdrop backing nobody has claimed is
    owed, not surplus (entry 30).
  - If the two nodes disagree, or one is down, nothing is decided. After six hours without agreement escrow stops
    signing.
  - A freeze stops escrow from signing. It does not stop W1 from paying a permit already signed, or one signed with
    a stolen key. W1 has no pause of its own; branch `withdrawal-contract-v2` has a version that does.

## 20. A bidder who never reveals gets a full refund

- **Chosen:** a bidder who locks USDC and never opens their sealed bid gets the whole lock back.
- **Why:** no rule set a penalty, so the contract has none. It was listed for Mike as a question, and he approved it.
- **Mike's words:** "#5. I approve all choices" (24 Dec, 4:23 PM)
- **Code:** `refund` in `contracts/FhloAuction.sol`.
- **Look at:** staying silent costs a bidder only the gas and two days without the USDC. A bidder with several points can
  seal several bids and open only the ones that suit them. The contract cannot be changed after mainnet.

## 21. The guard goes in before the auction test ends

- **Chosen:** the tight guard (entry 19) was merged into `reserve-auction` on 25 December, before the reveals were sent.
  The auction test's last part, the sale, comes a day later and will run with the guard in place.
- **Why:** the earlier note said to wait for the last part, or first to teach the test script to answer the guard's new
  questions. The brief for this run asked for the reveals with the guard in place, so the script was taught.
- **Mike's words:** "Here we are! Reveal time?" (25 Dec, 3:37 PM). The brief itself was written by Claude Duet.
- **Code:** the merge into `reserve-auction`; `tools/sepolia-reserve.mjs`; `reconcile-eval` added to
  `tools/audit-run.sh`.
- **Look at:**
  - The contracts did not change. The auction on Sepolia is the one deployed on 24 December.
  - The guard lives in the ledger, and the reveals happen in the auction contract. A reveal does not pass through the
    guard. What runs with the guard is the ledger half of the same test.
  - **Checked after the merge:** the compile check and all seven off-ship evals
    (`proof/reserve-auction-guard-evals-20261225.txt`), the rehearsal of every day
    (`proof/sepolia-reserve-rehearsal-guard-20261225.txt`) and the live reveals
    (`proof/sepolia-reserve-live-day1-20261225.txt`).
  - **Checked on 26 December:** the part of `tools/audit-run.sh` that needs a fake ship (entry 24).
  - `tools/sepolia-proof.mjs`, the finished test of 23 December, was not taught the new questions. Its record stands for
    the code of that day. It cannot be run again as it is.

## 22. How the Sepolia run tests the guard

- **Chosen:** three changes to `tools/sepolia-reserve.mjs`.
  1. The first readings of W1 and the reserve now reach the ledger before the permit is signed. The script used to hand
     them over afterwards, though they were taken before. Nothing about the chain or the permit changed.
  2. A second copy of the ledger never books the withdrawal. W1 is then low by a real permit that the real vault has
     paid. The ledger must ask both nodes about that permit, take their answers, and not freeze.
  3. The same copy is then given two made-up figures: W1 with the permit as the whole gap, which must not freeze, and
     one base unit less (10^-18 of a token), which must.
- **Why:** the guard's other test plays a pretend chain. This one uses what two Sepolia nodes really answered. The
  figures in step 3 are made up because 10 test tokens came into W1 after the withdrawal, and because taking tokens
  out of the live vault without a permit is not possible.
- **Mike's words:** none on record for how to test it.
- **Code:** the part headed THE TIGHT GUARD in `tools/sepolia-reserve.mjs`.
- **Look at:** the ledger here is the real agent run off-ship, with a clock the script sets. An unused permit that
  expires is not tested on Sepolia. `tools/reconcile-eval.py` covers it: its amount must be back in W1, or the ledger
  freezes.

## 23. Found, not changed: a top-up can freeze the ledger

- **Found on 25 December**, while testing the guard. When a top-up is confirmed, escrow credits the ship but does not
  raise its own figure for W1. If the books were exact until then, it now owes more than it thinks W1 holds. It
  refuses the credit and freezes, with the reason "I2 solvency; top-up not applied".
- **When:** the top-up is confirmed after the tokens reach W1 but before the ledger has read W1 again. It does not
  happen if booked withdrawals or other tokens leave W1 with more than is owed. That is why the earlier runs passed.
- **Chosen:** leave the code alone and write it down. The fix touches what may freeze the ledger, and that is
  Mike's call. The code is older than the guard, and the guard does not cause it. Top-ups are switched off.
- **Mike's words:** none at the time. He has since approved the fix: entry 25.
- **Code:** `++topped` and `++commit` in `desk/app/fhlo-escrow.hoon`.
- **Look at:** one way to fix it is to read W1 again before crediting. It fails on the safe side: nothing is lost or
  overpaid, but the whole ledger stops.

## 24. The full audit passes on the merged code

- **Result, 26 December:** `tools/audit-run.sh` on commit `bdf3437`, on a fresh fake ship: 23 of 23 checks pass, on the
  first run. The Hoon is the same as in the merge `92ef555`.
- **What it covers:** the compile, the seven off-ship evals, the unit tests, every proof on the ship, the backup and
  restore, and the go-live proof on a go-live build.
- **Mike's words:** none on record; this is a check, not a choice.
- **Record:** `proof/reserve-auction-guard-audit-20261226.txt`.
- **Look at:**
  - The nodes in this audit are stand-ins that give one fixed answer to every question. The answers of real nodes are
    covered by the Sepolia test (entry 22).
  - No on-ship proof has a signed permit spent while W1 is read. That is covered off-ship by `tools/reconcile-eval.py`
    and on Sepolia.
  - It does not cover entry 23.

## 25. A top-up waits for a fresh reading of W1

- **Chosen, 26 December:** the fault in entry 23 is fixed. When both nodes confirm a top-up, the ledger no longer
  credits it at once. It asks both nodes what W1 holds now, and credits when that reading settles.
- **Why:** the tokens are already in W1 by then, but the ledger's figure for W1 is older. Judged against the old figure,
  an ordinary top-up could freeze the whole ledger.
- **Mike's words:** "Yes to 2 and 3" (25 Dec, 11:48 PM), where 2 was "Have the audit worker fix the top-up freeze next
  (re-read W1 before crediting a top-up)?"
- **Code:** `++topped`, `++read-w1`, `++w1-read-over` and `++top-up-credit` in `desk/app/fhlo-escrow.hoon`; DESIGN.md
  section 30.
- **Look at:**
  - The reading must be asked for after the top-up was confirmed. One already under way credits nothing, and a new one
    follows it. `tools/top-up-read-eval.py` plays those orders of arrival.
  - What may freeze the ledger did not change. If W1, read again, still cannot cover the top-up, the ledger freezes.
  - If the nodes cannot be read, nothing is credited and nothing freezes. The top-up waits for the next good reading.
  - The top-up contract and its permit did not change. Top-ups stay switched off.
  - `tools/sepolia-reserve.mjs` was taught to answer the new reading, before the sale on Sepolia.
- **Checked:** `proof/top-up-reads-w1-20261226.txt`: the freeze on the old code, the full audit (24 of 24), the Sepolia
  rehearsal (68 of 68).

## 26. Found, not changed: a re-deposit can freeze the ledger the same way

- **Found on 26 December**, while testing entry 25. A re-deposit is credited on the old figure for W1, as top-ups were.
  If the books were exact, the credit fails and the ledger freezes.
- **When:** a withdrawal has been booked, W1 has been read since, so nothing is left over, and then tokens come back in.
- **Chosen:** leave it and write it down. Mike approved the change for top-ups; this is the same change for another road.
- **Mike's words:** none at the time. He has since approved the fix: entry 27.
- **Code:** `++deposited` in `desk/app/fhlo-escrow.hoon`. Commit `41f145c` still has the fault.
- **Look at:** it fails on the safe side: nothing is lost or overpaid, but the whole ledger stops. Re-deposits are
  switched off.

## 27. A re-deposit waits for a fresh reading of W1 too

- **Chosen, 26 December:** the fault in entry 26 is fixed the way entry 25 fixed top-ups. When both nodes confirm a
  re-deposit, the ledger asks both what W1 holds now, and credits when that reading settles.
- **Why:** the tokens are already in W1, but the ledger's figure for W1 is older. Judged against the old figure, an
  ordinary re-deposit could freeze the whole ledger.
- **Mike's words:** not on record here. His approval reached the worker through Claude Duet on 26 December.
- **Code:** `++deposited`, `++deposit-credit`, `++parked` and `++credit-read` in `desk/app/fhlo-escrow.hoon`; DESIGN.md
  section 30.
- **Look at:**
  - Top-ups and re-deposits share one waiting list and one reading. One that is confirmed while a reading is out waits
    for the next, so two questions about W1 are never out at once.
  - What may freeze the ledger did not change. If W1, read again, still cannot cover the re-deposit, the ledger freezes.
  - The credit can never be more than was ever withdrawn. That is tested again at the moment of the credit, because
    another re-deposit may have been credited while this one waited.
  - `%deposit-check` is now refused until W1 has been read once.
  - No change to the state, the deposit contract or its permit. Re-deposits stay switched off.
- **Checked:** `proof/re-deposit-reads-w1-20261226.txt`: the full audit on a fresh fake ship (24 of 24), and the Sepolia
  rehearsal (71 of 71).

## 28. The Sepolia sale, and the auction left paused

- **Chosen, 27 December (UTC):** run the last part of the Sepolia test exactly as rehearsed, with the script unchanged.
  Its last step pauses the auction and gives notice to restart, so the Sepolia auction is now paused. It takes bids
  again from 26 January 2027, 23:33 UTC, with nothing more to do.
- **Why:** the pause is one of the things under test, and it voids open lots, so it had to come after the sale. It was
  left as the script leaves it: the contract has no quicker way back than the 30-day notice.
- **Mike's words:** "Start the sale."
- **Result:** the highest bid ($700) won and paid the second price, $500. Exactly 6,162 FHLO moved from the reserve into
  W1. Every bidder got back all they were owed, including the one who never revealed a bid. The ledger credited the
  winner 6,162.
- **Code:** `tools/sepolia-reserve.mjs`, from DAY 2 to the end. No code changed.
- **Look at:**
  - The ledger here is the real agent's code run off-ship, given the replies of two Sepolia nodes, with a clock we set.
    No ship took part in this run.
  - One lot, three bidders, all our own test keys. A tie, a full day of eight lots and a lapsed sale were not run on
    Sepolia.
  - A new sale on this Sepolia auction has to wait for the restart, or use a fresh deployment.
- **Checked:** `proof/sepolia-reserve-live-day2-20261227.txt` (54 of 54), with every transaction hash.

## 29. A halted ship gets a DM from the host

- **Chosen, 27 December (UTC):** when a person halts withdrawals, the host ship also sends a Tlon DM to each ship affected:
  one DM for each halt, single or batch, naming every withdrawal of that ship's it stopped, and the reason. The dojo
  line and the tile notice stay. The words now say "halted ... for review".
- **Why:** a dojo line is easily missed, and the plan had said "DM" from the start (entry 9).
- **Mike's words:** "A halted ship should a DM from the host." (26 Dec, 6:27 PM; typed so)
- **Ours, not Mike's:**
  - The host's own Tlon sends it, so it comes from the host and cannot come from anyone else.
  - A host whose Tlon is missing or suspended still halts. Its dojo says that no DM went, and none is sent later.
  - A release sends no DM. Nobody asked for one.
  - **The dojo line is now one short sentence, without the ids or the reason.** The two-ship test showed that the old
    one never worked: Urbit prints only a hash for a line over 100 bytes from another ship, and ours was about 190.
    The full text is in the DM and the tile notice.
- **Code:** `++halt-cards`, `++dm-card` and `++tlon-up` in `desk/app/fhlo-escrow.hoon`; `++halt-line` in its lib; DESIGN.md section 31.
- **Look at:**
  - A first DM from a ship you have never talked to shows in Tlon as an invitation to chat, not as an open chat.
  - A ship without Tlon, or one that has blocked the host, sees no DM. The dojo line and the tile notice do not
    depend on Tlon.
  - It uses Tlon's message format `chat-dm-action-1`. If a later Tlon drops that format, the DM fails, the host's dojo
    says so, and the halt still stands.
- **Checked:** `proof/halt-dm-two-ship-20261227.txt`. On two fake ships with the whole Tlon app: a single halt, a halt of
  all and a halt by list each brought exactly one DM from the host and one readable dojo line. One check of the test
  script itself failed (whether Tlon had restarted); it is corrected but was not run again. Full audit: 24 of 24.

## 30. Is unclaimed airdrop backing counted as owed? It always was

- **The worry (27 December):** at the mint W1 holds 26,465,588,477,952 FHLO, one share of 6,162 for every point, and at
  first almost nobody has claimed. If the ledger counted only claimed balances as owed, all the rest would look like
  surplus, and by the limit written in entry 19 a theft up to that size would bring only a notice, not a freeze.
- **What we found: there is no such hole, and the guard was not changed.** The ledger does not start empty. It starts with
  the whole pool on its books, in an account of its own called the Airdrop Pool. A claim only moves 6,162 from that
  account to the ship. "Owed" is the sum of every account except what has been withdrawn, so it is always:
  **claimed + unclaimed + put back - withdrawn and booked + the reserve's unsold tokens.** W1 and the reserve contract
  (which the ledger calls W2) must cover that between them. At the mint they cover it exactly, with nothing to spare.
- **Chosen:** keep the code, and add the test that was missing, so that a later change cannot open this hole unseen.
- **Mike's words:** none on record. The question reached the worker in a brief from Claude Duet.
- **Code:** `++custody` and `++check` in `desk/app/fhlo-escrow.hoon`, and `++fresh`, which puts the pool on the books. Test:
  `tools/backing-eval.py`, now part of `tools/audit-run.sh`.
- **What the test shows,** with the real mint's figures and four claims (24,648 FHLO):

  | Case | Result |
  | --- | --- |
  | 1,000,000 FHLO stolen from W1, 40 times everything claimed | Freeze |
  | A single base unit (10^-18 FHLO) stolen | Freeze |
  | All the unclaimed backing stolen, every claimed token left in place | Freeze |
  | The same thefts before anybody has claimed, beside a permit, after a booked withdrawal, after a re-deposit | Freeze |
  | W1 low by exactly one permit the vault says it paid | No freeze |
  | 100 FHLO sent in by mistake, and then those 100 taken | A notice, no freeze |

  The test was also run on a copy of the ledger broken on purpose, so that unclaimed backing was not counted. There the
  thefts go through without a freeze and 11 checks fail. So the test does see the hole when it is there.
- **Look at:**
  - The limit in entry 19 is real but small: "surplus" means tokens beyond ALL of the above, such as tokens sent to W1 by
    mistake. Unclaimed backing is not part of it.
  - W1 and the reserve are added together, so both must have been read. A new ledger must read the reserve (W2) first and then W1. In the
    other order it freezes at once, because the reserve's tokens have not been seen yet.
  - **Found on the way, not changed: an honest auction lot can freeze the ledger.** A lot moves 6,162 FHLO from the
    reserve to W1. If the new reserve figure is taken in before the new W1 figure, the sum is 6,162 short for a moment and
    the ledger freezes with nothing missing. The hourly check asks about both at once and does not wait for W1 first. The
    Sepolia script avoids it by reading W1 first. It is a false alarm and not a way to steal. **Fixed on
    28 December:** entry 33.
- **Checked:** `proof/unclaimed-backing-20261227.txt`.

## 31. A reserve and auction on Sepolia for the red team

- **Chosen, 28 December (UTC):** put a fresh reserve and auction on Sepolia, tied to the FHLO test token that was already
  there, so the Urbit collaboration group can attack live contracts. No contract code changed.
- **Why a fresh pair:** the Sepolia auction of 24 December is paused until 26 January (entry 28), and it is tied to
  another test token for good.
- **Mike's words:** none on record. The job and his yes to publishing the source reached the worker in a brief from Claude Duet.

  | Contract | Sepolia address |
  | --- | --- |
  | `FhloReserve` | `0xa84d9289c6471fA4aF1D88BAc92aC151bec25454` |
  | `FhloAuction` | `0x1aF72f5473459956B39755C7523AD9D7C0791f95` |
  | W1, `FhloWithdrawal` | `0xA92b508AAcD4f1d129906146622506f5461110F3` |
  | FHLO test token, already there | `0x5aCdb885841de07219eBA829BF87e7B0EF888e3A` |
  | Test USDC, already there; anyone may mint it | `0xa8003837f9aB575Ef56b3046Cdfa5650105A087c` |
  | Test Azimuth, already there; anyone may claim a free point | `0x4FD34af575fb7Bfac6575445f4C90Fc3CF0f2Ae9` |

- **Ours, not Mike's:**
  - **A third contract, W1.** The auction asks W1 which key signs its permits, and refuses to deploy without an answer. The
    older W1s are tied to other tokens. Its source went to Sourcify a little later the same day, once Mike had said yes to that too.
  - **The reserve was funded by a transfer.** The mint of entry 2 pays the reserve itself, and checks first that the
    contracts name each other. This token was minted before that design, so the script made the checks, and then the
    deployer sent 1,953,170,298 FHLO. The deployer keeps the rest. W1 starts empty and fills only as lots sell.
  - **The live pause was not pressed.** It would void every open lot and close the auction to the red team for at least 30
    days. It was simulated on the deployed contracts instead.
  - **The sale and the daily limit were simulated too.** A lot takes two days from bid to sale, and the contracts have no
    short cut. Two real sealed bids stand on lot 1, for a real sale from 30 December.
- **Lots left over at the end date go to the LLC wallet. This is settled.** It is the Wallet Windfall of entry 3. From the
  end on, no lot can be released, and anyone may call `windfall()`, which sends everything left to the LLC address fixed
  at deploy. It does not happen until somebody calls. Here the address is a test key.
  - **Mike's words:** "Those leftover tokens are to be transferred to the LLC wallet. It's the wallet windfall. This is a
    basic tenet of our design." (24 Dec and again 28 Dec, as given in a brief from Claude Duet)
  - Still open is only whether that address is a multisig (entry 18).
- **Code:** `tools/sepolia-redteam.mjs`.
- **Look at:**
  - Anyone can mint the test USDC and claim test points, so a stranger can outbid our bids or fill a day's eight lots.
    That is fair play here and says nothing about mainnet, where both cost money.
  - The manager, extraction, LLC, signer and deployer keys are our own test keys on one machine. Taking one of them is not
    a finding about the contracts.
  - `web/pause.html` still points at the 24 December auction. Its `const AUCTION` line has to be changed to use it here.
- **Checked:** `proof/sepolia-redteam-20261228.txt`, with every transaction hash.

## 32. The mint rehearsed on Sepolia, with two of three officers

- **Chosen, 28 December:** run the whole mint on Sepolia the way the real one would go, with three test keys standing in for the
  LLC's officers. The script and `docs/MINT-CHECKLIST.md` are meant to be used again on the day.
- **Why:** the parts had been tested one at a time. The order of the steps, and the officers' signatures, had not.
- **Mike's words:** none on record. His yes (28 Dec, 10:38 AM) reached the worker in a brief from Claude Duet.

  | Contract | Sepolia address |
  | --- | --- |
  | The officers' Safe, 2 of 3 | `0xA93132F16085C3B2dC5CE3646099975e77d7e153` |
  | W1, the vault, version 2 | `0x9c45DA71E00d8786F9488ee9fE7f3aE96ab9fC1B` |
  | Its permit checker, `EcdsaVerifier` | `0x5C11d7240135d53DB4633588007c5b3cb07B176F` |
  | `FhloReserve` | `0x6c8Ee08F8574F95488Fed48936a83eBF44BFA1F6` |
  | `FhloAuction` | `0x193e973Fb4dB62E790CfC97F7Ef79B98b9409a02` |
  | `FhloToken` | `0xb3c51E7D3c539bF668E8834c8C9cb9BcEe88e12b` |
  | Windfall, a test address for the minting star's LLC | `0x513ec1de4aD2e14CEc0791eBF92D64EDF181e171` |

- **Ours, not Mike's:**
  - **Version 2 of the vault.** The brief asked for a vault wired to 2-of-3 signers. Version 1 has no officers and no pause, so it
    cannot be. Version 2 (branch `withdrawal-contract-v2`) was built for this and had never been deployed.
  - **One small addition to it.** The auction asks the vault which key signs permits, and version 2 could not answer, so **the
    two could not be deployed together**. We added a read-only `signer()` to the vault. The auction is unchanged, so it is
    still the code the red team is attacking.
  - **The token of branch `fhlo-mint-contract`, as the brief says, minted to the officers' Safe.** That way no single key ever
    holds the supply. Entry 2 chose a later token, which mints straight into the vault and the reserve. That one passes the same
    script in simulation. **Which of the two goes to mainnet is Mike's choice.**
  - **One Safe for both pauses.** The auction's manager and the vault's admin are the same three people.
  - **The token is deployed last,** after every contract has been read back. Until then nothing of value exists.
  - **Officers sign files and send nothing.** They need no ether, and the signing tool says in words what they sign.
  - **The deployer ends with nothing:** no FHLO, and no rights over any contract.
  - **Both pauses were pressed live.** These contracts are for this rehearsal only. The red team's were not touched.
- **Code:** `tools/mint-run.mjs`, `tools/mint-sign.mjs`, `tools/safe-lib.mjs`, `contracts/v2/`, `contracts/mint/FhloToken.sol`, `mint/`.
- **Look at:**
  - **Two officers can give the vault a new permit signer after 48 hours, and that signer could empty it.** Version 1 has no
    such road, and no way to replace a lost key either.
  - The auction checks the extraction wallet against the first permit signer only. A signer added later is not checked.
  - The ledger cannot yet build the list of permits that a paused vault still pays. The script built it here.
  - The officers here are 2 of 3. The plan of 17 December said 3 of 5 for Sepolia.
  - Deploying the vault took 15,362,965 gas on Sepolia. Ethereum's limit for one transaction is 16,777,216.
- **Checked:** `proof/sepolia-mint-rehearsal-20261228.txt`: 114 checks in the live runs, 0 failed, some of them simulated and marked so. The
  vault's own tests: 121, 0 failed.

## 33. A lot sale no longer freezes the ledger

- **The problem (entry 30):** a sale moves 6,162 FHLO from the reserve to W1. The ledger reads the two one at a time. If it
  took in the reserve's new figure before W1's, it was 6,162 short on paper and froze everybody, with nothing missing.
- **Chosen:** a reserve figure that would leave the ledger short is set aside. The ledger asks both nodes what W1 holds, and
  only then takes the reserve's figure in, whatever it does. A sold lot has arrived in W1 by then. A stolen lot has not,
  so the ledger freezes.
- **Mike's words:** none quoted. His yes of 28 December, 10:38 AM Pacific, reached the worker in a brief from Claude Duet:
  take W1 in before the reserve, or find another fix that keeps every theft freezing. The points below are the worker's.
- **Why this way:**
  - **Not simply "always ask W1 first".** The two answers can come back in any order, and a sale can land between two
    questions. What matters is that W1 was asked after the reserve's figure came, so that is what the code checks.
  - **Not "ignore a fall of exactly one lot".** A thief could take exactly one lot.
  - **Not "freeze at once unless the fall is a whole number of lots".** This would catch some thefts a little sooner, but
    anybody could send a speck of FHLO to the reserve and make the next honest sale freeze the ledger.
- **What the worker chose besides:**

  | Choice | Why |
  | --- | --- |
  | No permit is signed while a figure is set aside | No money should leave while a theft is possible |
  | A wait has an end: 90 minutes, so in practice the second hourly check | If W1 cannot be read, a theft must still freeze |
  | The reserve is read once more after the wait | A second lot, sold between the two readings, could hide a theft for an hour |
  | A fall in W1 itself still freezes at once | No honest sale lowers W1 |

- **Code:** the `w2-` arms in `desk/app/fhlo-escrow.hoon`; DESIGN section 33. The saved state did not change shape.
- **Look at:**
  - **A theft from the reserve now freezes later than before:** by seconds, or by up to about two hours if W1 cannot be read.
    Nothing is signed in between.
  - **One old limit stays.** If a lot is sold after the reserve was read and before W1 was, W1 looks one lot richer, and
    that can hide a theft of up to the same size until the next hourly check.
  - **Seen, older, and left alone:** on a ledger that is already frozen, a chain reading that agrees makes the event crash.
    Nothing changes and the ledger stays frozen, but the host's dojo shows an error.
  - **Merged, 29 December:** the three branches now meet on `money-layer-combined`, with saved state 17 (entry 34).
- **Checked:** `proof/sale-order-20261228.txt`.

## 34. No lifetime cap on withdrawals

- **Chosen, 27 December:** a ship may withdraw as much as it holds, over any number of withdrawals, for ever. Each limit that
  is left is a setting that only the minting star can change, and every change leaves a receipt.
- **Whose call:** Mike's. Removing the cap was his decision; he confirmed it on 29 December (a brief from Claude Duet).
- **Mike's words:** "There should be no lifetime cap on withdrawals. Any limit should changeable, but only by the minting
  star. If this is a stipulation that has come into being by the time-locked smart contract then I would like to re-think
  things." (typed so)
- **Did it come from the time-locked contract? No.** It was a starting setting in the ledger, 616,200 FHLO a ship (100 lots).
  Where it came from: the twelve permit points Mike ordered on 13 December are recorded with "per-permit, daily and lifetime
  caps" as point 8 (`specs/permit-points-audit.md`; his exact words for that point are not on record here). The number was a
  worker's placeholder of 14 December. No contract limits how much a ship may
  withdraw: W1 pays any permit the ledger signs, once, before its deadline. No contract was changed.
- **What the time-locked contract does fix:** the reserve sells at most eight lots of 6,162 FHLO a day, for 36,525 days
  (entry 4). That is a limit on auction sales, not on withdrawals. Nobody can change it, the minting star included.
- **What is left, and the value a live ledger starts with:** 6,162 FHLO a permit, 61,620 FHLO a ship in any 24 hours, a 24-hour hold,
  no permit when the last agreement with the chain is over 6 hours old, a permit good for 7 days, the pause (off), and
  the linked wallet's signature (on).
- **Code:** `++caps-why` in `desk/lib/fhlo-escrow.hoon`; `++go-live-caps`, `++always-receipt`, `++from-16` and `++on-poke` in
  `desk/app/fhlo-escrow.hoon`. DESIGN section 32. Test: `tools/caps-eval.py`, now part of `tools/audit-run.sh`.
- **Look at:**
  - Red-team finding 11 made the lifetime cap count withdrawals still open. That code went with the cap. The daily cap
    counts what was asked for, so open withdrawals were always in it.
  - If the signer key is stolen, none of these limits help. The thief signs permits that never pass through the ledger, and
    W1 pays them.
  - With a switch key set, a change needs both the minting star's own poke and that key's signature.
- **Checked:** `proof/no-lifetime-cap-20261227.txt`.

---

## Still open

| Question | When it is needed |
| --- | --- |
| Where the real signer key lives | Before any real tokens are held |
| Who signs for the pause multisig | Before mainnet |
| Whether the Windfall address is a multisig | Before mainnet; it is fixed at deploy |
| Which token goes to mainnet: minted to the officers, or straight into the vault and reserve (entry 32) | Before mainnet |
| Whether the vault is version 2, and whether its officers are 2 of 3 or 3 of 5 (entry 32) | Before mainnet |
| Counsel's review of the plan and of the fail-safe in entry 13 | Before mainnet |
