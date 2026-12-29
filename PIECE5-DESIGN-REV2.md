# FHLO Escrow — Piece 5 Design, Rev 2: The Auction (Sandbox)

**Date:** November 18, 2026 · **Replaces:** `FHLO-ESCROW-PIECE5-DESIGN.md` (Nov 16) · **Governing spec:** `FHLOSTON-MONEY-LAYER-SPEC-v3.md` §7.3, §10
**Status:** Approved by Mike, with revisions from the CC contract check (Nov 16) and two security reviews (Nov 16). Stages 1–3 are built, proven and merged to main (Nov 19); see §1.

**Rule zero:** test tokens with no value and testnet-only keys. Never paste a private key, seed phrase, RPC URL with a key, or +code into chat or CC.

---

## 1. Where It Stands

| Item | State |
|---|---|
| Branch | earlier-sandbox `main`; `s172-piece5-relay` merged in `2b947a0` |
| Commits | `443f4c5` relay · `89b81e4` review fixes (1b) · `f587f84` review fixes (1c) · `2b947a0` merge (Stages 2–3) · `48849ce` relay authentication (tag `s174-relay-auth-proven`) · `a6714bc` `%clear-bar` (tag `s175-clear-bar-e3-live`) · `8067055`…`33404c1` S176 hardening (TestFHLO address, named revert reasons, `%lot-pending` unit test, `ops/` units, readiness wait and bounded clicks; tag `s176-sandbox-hardening`) |
| Relay | Live on the server as user `fhlo`, `127.0.0.1:8547` only, unit `fhlo-relay.service` with state in `/path/to/relay-state` (0700). POST `/verify` and `/collect` need the bearer token in `/path/to/home/.fhlo-relay-token` (0600), made and rotated by `scripts/relay-token.sh`. `/health` → `match: true` |
| Binzod | Runs as systemd unit `urbit-binzod.service` (`/path/to/urbit -t --http-port 8083 /path/to/moon1`, after `urbit-livehost.service`, Restart=always); restart test passed (clean SIGTERM stop). Copies of both units in `ops/` |
| RPC | Free public endpoint `https://ethereum-sepolia-rpc.publicnode.com` (no key, no account) in `~/.fhlo-sepolia-url` |
| Proofs | Relay e2e 37/37 on a local hardhat chain · contract tests 15/15 · escrow Part A 16/16 + ALL PASS and `escrow-lib-test` on a local fakezod · Part C setup thread passes · Stage 3 checks on binzod (E3 rerun live Nov 19, ALL PASS) |
| Livehost | `%poker-ledger` switch flipped **OFF** Nov 18 (it had been left on from first install); scry reads `%.n` (rechecked Nov 19) |
| Piece 4 | Top-ups stay deferred (they need withdrawals, which are gated by counsel) |

## 2. Goal (Unchanged)

On Sepolia, with test tokens, a reserve lot of 6,162 FHLO is sold by sealed Vickrey auction:

1. The winner's signed bid is collected by the deployed `AuctionPayment` contract into W3, at the clearing price.
2. Escrow moves the lot from Reserve to the winner.
3. Nobody types anything after their bid.

## 3. Decisions (Final)

| # | Decision | Choice |
|---|---|---|
| A1 | Where it runs | **Binzod**, in the `%fhlo-escrow` desk: `%fhlo-auction` (bids, clearing, fingerprints, wallet links) and `%fhlo-collect` (collection through the relay). They hold escrow roles `%auction` and `%auction-pay`. A dedicated money ship (D8) comes before any real value. |
| A2 | Chain access and keys | **The relay** (built). Four calls: `GET /health`, `POST /verify {bid}`, `POST /collect {bid, price}`, `GET /receipt/:tx`. The ship reaches it through Iris. No key or URL ever sits on the ship, in chat or in CC. |
| A3 | Wallet linking | The bidder signs `"Link <ship> to Fhloston, nonce <n>"` with a small Node script. The link is checked (Hoon keccak + secp256k1 recover from zuse if available; otherwise a keyless relay call) and recorded one-to-one, `wallet ↔ ship`. |
| A4 | Bidding | The bid is `[%bid auction amount bid]`, where `bid` is the **full sign-bid output** (auctionId, payer, maxPrice, deadline, bidSignature, permit). Mike's action is **one server-bash line per bid**; the poke must originate from the bidder's own ship (src = bidder). |
| A5 | Who may bid | Verified L1 galaxies, stars and planets (`poker-mint-class`). Sandbox-only flag `moons-bid` (off by default) lets binzod bid. Deleted before any real value. |
| A6 | Cadence | **Open carries a planned close time.** An auction opens with `[%open n close-at]`. It closes at `close-at` by timer, or earlier by admin poke (proofs use the poke, so no clock pressure). A recurring timer with a `spacing` parameter (5 minutes for testers) is built but off by default. |
| A7 | Payment window | **10 minutes.** Twelve confirmations take about 2.5 minutes, so "half the spacing" would cause false defaults. |
| A8 | Units | tUSD per lot, 6 decimals. Reserve price = 0.05 × 6,162 = **308.10 tUSD** (308,100,000 base units). The contract enforces "never above the bid." |
| A9 | Sealed bids | Bids live only in agent state; no scry and no log shows an amount. Each bid's fingerprint (`sham` of the bid) goes to an append-only log. **The bidder computes the same fingerprint locally**, so no receipt message is needed; the poke-ack confirms acceptance (a nack carries the refusal reason). After close, only the bidder list, fingerprints and each bid's status are published. **Disclosure (accepted Nov 18):** once collected, the winner's maximum and the price paid are public on chain. Losing bids are never revealed. |
| A10 | Collection gas | Fhloston absorbs it in the sandbox. |
| A11 | Default | No confirmed collection by the bid deadline → `%lot-default`; the lot stays in Reserve, and the ship is barred from bidding while the default stands (a simple map; the reputation system hooks in later). |
| A12 | Bid deadline (new) | **Every bid's deadline = `close-at` + the window**, announced at open. Bids with any other deadline are refused. A default fires only after the deadline has passed, so a late transaction can never mine after the lot defaults. |
| A13 | One open bid per wallet (new) | A wallet may hold one unsettled bid at a time. This prevents two permits signed at the same nonce. |
| A14 | Losing bids (new) | Discarded from state at close; only fingerprints remain. |
| A15 | Signature check (new) | Each bid's signature is checked through the relay's `/verify` at close, before clearing. An invalid bid is excluded and published as `invalid`. |
| A16 | Collection result handling (new) | `%fhlo-collect` acts on the relay's codes: `sent` 200 → poll `/receipt`; `pending` 202 → keep polling, never resubmit; `collected` 409 → read the receipt, then credit; `busy` 423 → retry shortly; `refused` 400 → default; `error` 503 → retry until the deadline. |

## 4. Flow

1. **Open:** an admin poke opens auction *n* with `close-at`; the ship announces the bid deadline (`close-at` + 10 minutes).
2. **Bid:** each bid is checked:
   - the bidder's class (A5);
   - a linked wallet that equals the bid's payer;
   - no unpaid win and no standing default;
   - no other open bid from that wallet (A13);
   - auction id, amount = maxPrice, and deadline exactly as announced (A12);
   - the auction is open.

   Accepted: the fingerprint is logged and the poke is acked. Refused: a nack with the reason.
3. **Close** (timer or admin): `/verify` every bid (A15), then clear:
   - highest valid bid wins and pays the second-highest valid bid;
   - if the second bid is below the reserve price, the winner pays the reserve price;
   - if the highest bid is below the reserve price, there is no sale.

   Then: escrow gets `%lot-pending`; losing bids are discarded (A14); bidders, fingerprints and statuses are published.
4. **Collect:** `%fhlo-collect` sends `{winner's bid, price}` to `/collect` and handles the codes (A16). The relay polls the receipt until **12 confirmations**.
5. **Credit:** confirmed → `%lot-paid`; escrow moves 6,162 from Reserve to the winner.
6. **Fail:** no confirmed collection by the deadline → `%lot-default` (A11).

## 5. The Relay (As Built)

- **Where:** `relay/` in earlier-sandbox; runs on the server as `fhlo`; listens on `127.0.0.1:8547` only.
- **Secrets:** reads the RPC URL, the `DEPLOYER_AND_COLLECTOR` key and the relay token from `fhlo`'s 0600 files at startup; never prints, logs or returns them; error text is scrubbed. POST `/verify` and `/collect` need the bearer token (`48849ce`).
- **Safety:** one `/collect` at a time; every RPC call times out after 15 seconds; each auction's sent transaction is recorded in `/path/to/relay-state/sent.json` (0600) and survives restarts, so a collection is never sent twice.
- **Replies:** `busy` 423 · `pending` 202 · `collected` 409 · `refused` 400 · `sent` 200 · `error` 503 · `unauthorized` 401.
- **Scripts:** `sign-bid.js` takes `DEADLINE` (refused if past or more than 7 days ahead); `collect.js` refuses to run while the relay is up; `deploy.js` requires W1, W3 and the collector, and refuses deployer = W1.
- **Addresses:** `deployments/sepolia.json` (public addresses only).
- **Refusal reasons:** an on-chain refusal names the contract's or token's error (e.g. `ERC20InsufficientBalance (payer balance short)`), never its arguments (`aae5941`; it read "unknown custom error" before).

## 6. Proof (Short Version, Scripted)

**Setup** (once): livehost links BIDDER_TEST; binzod links W1; each wallet holds tUSD; `moons-bid` on.

| # | Check | Expect |
|---|---|---|
| E1 | L2 ship bids; moon bids with the flag off | Both refused |
| E2 | Two bids, 600 and 450 | Winner pays **450**; W3 +450; Reserve −6,162; winner +6,162; I1–I3 hold |
| E3 | A single bid of 500 | Pays **308.10** |
| E4 | A single bid of 200 | No sale; Reserve unchanged |
| E5 | Winner's wallet short of tUSD | Default after the deadline; lot stays in Reserve; that ship's next bid refused |
| E6 | After any close | Published: bidders, fingerprints and statuses only; each locally computed fingerprint matches; no amounts in any scry |
| E7 | A bid with a tampered signature | Excluded at close, published as `invalid` |
| E8 | A bid with the wrong deadline | Refused at bid time |

A check thread on binzod prints PASS or FAIL for each. Mike's only actions are the one-line bid commands.

## 7. Review Findings and Where They Went

| Finding | Severity | Disposition |
|---|---|---|
| Game-host can move any player's FHLO without consent | High | **Gate:** player-signed intents in escrow |
| Relay has no authentication | High (Medium in sandbox) | **Fixed** (`48849ce`): bearer token on POST `/verify` and `/collect`, `scripts/relay-token.sh` |
| Sandbox arms can't be switched off; proof left binzod as game-host | High (as gate) | **Fixed:** Part A ends with `%deny our`; Part C setup starts with it. **Gate:** delete the arms; D8 |
| Funds stranded (bad/missing record; room never started) | Medium | **Stage 2 (Poker repo):** refund for a room that never started, CC proposes first. **Gate:** dispute resolution |
| Sealed bids not sealed once collected | Medium | **Accepted** (A9) |
| Payment can land after a default | Medium | **Fixed by design** (A12) plus the relay's sent-tx record |
| Collector picks payer and price | Medium | **Partly** (A14). **Gate:** on-chain winner/price proof or permit for the price only (D14) |
| Overlapping auctions, same permit nonce | Low | **Fixed by design** (A13) |
| Reserve check ignored pending lots | Low | **Fixed** (`89b81e4`) |
| Deploy key fallbacks | Low | **Fixed** (`f587f84`). **Gate:** deployer ≠ collector, plus a rotation plan |
| L2 claims never become playable | Low | **Later:** the promote trigger, piece 3 follow-up |
| Lock held by a slow RPC; one code for two meanings; manual collect alongside the relay; verdict before cleanup; unbounded DEADLINE | Medium/Low | **Fixed** (`f587f84`) |
| Binzod ran in a tmux session (no restart on crash or reboot) | Low | **Fixed:** `urbit-binzod.service` (Restart=always, after livehost); copies in `ops/` |
| `%lot-pending` refusal branch untested | Info | **Fixed** (`5df15ec`): pure arm `lot-pending-why` in `lib/fhlo-escrow`, tested by `ted/escrow-lib-test` (fakezod only) |

## 8. Gates

**Before Phase 1 testers:**
- **Done** (`48849ce`): relay authentication (a tester's moon on the server could otherwise call `/collect`).
- A one-click signing page (MetaMask) that hands the signed bid to the bidder's ship; testers shouldn't run Node scripts.
- The `%poker-ledger` switch stays OFF until the never-started-room refund exists.

**Before any real value** (in addition to spec §3 and the S172 list):
- Player-signed intents for escrow's transfer, buy-in and withdraw arms.
- Delete `moons-bid`, the admin open/close, `%clear-bar`, `%test-skew`, `%reset`, `%set-wallets` and the proof threads from the money desk.
- Dedicated money ship (D8): not a player, not a moon of the host.
- Harden or replace the relay (Helios, D5).
- On-chain winner and price proof, or a permit for the price only (D14); revoke leftover allowance.
- Deployer ≠ collector, plus a key-rotation and redeploy plan.
- Dispute resolution for rooms whose records disagree or are missing.
- Outside audit of the contract (spec §6).
- Signing-page code control: whoever publishes %fhlo-bid can push updates to every tester's page, and an update could request a larger or different permit. Before real value, the %fhlo-bid desk falls under the spec §8 code-change notice rule (LLC authorization, a signed public announcement with the code's hash, the time-lock delay), and it is not published from the money ship (D8). The tester checks the desk hash with +vats %fhlo-bid in their own dojo against the announcement. The page's own hash display is a convenience only, since a modified page could show any hash.

## 9. Next

Stages 2–3 are done and merged to main (`2b947a0`). Next:

1. **S177:** the one-click MetaMask signing page that hands the signed bid to the bidder's ship (§8). CC does read-only recon and a proposal before building.
2. **Phase 1 testers.**
3. **The before-real-value gates** (§8).

## 10. Stage 2 Amendments (Nov 18)

Mike's rulings on the Stage 2 proposal, and what the build found. Sections 1–9 stand except where this section says otherwise.

### Rulings

| # | Issue | Ruling |
|---|---|---|
| 1 | Escrow roles belong to ships, not agents (`act` checks `src.bowl`) | A Stage 2 setup thread (`ted/auction-setup`) allows **our** `%auction` and `%auction-pay` only, never `%game-host` or `%top-up`. Run after Part C setup. The agent-level split (A1) waits for D8. |
| 2 | A16 "refused 400 → default" conflicted with A12 and E5 | Refused → retry every minute until the deadline, then default. |
| 3 | `collected` 409 with no tx | Hold the job and print it: no credit, no default. |
| 4 | §4.4 "the relay polls the receipt" | `%fhlo-collect` polls `/receipt`. |
| 5 | E1 needs an L2 ship | Test the class gate on a known L2 point inside the check thread (it searches binzod's `%azimuth`), plus a real moon bid with `moons-bid` off. No comets, no new ship. |
| 6 | E5 needs a short wallet | No third wallet, no `%unlink`. Livehost bids 2,000,000 and binzod bids 1,500,000; the clearing price exceeds both wallets' tUSD, so collection fails and the lot defaults after the deadline. |
| 7 | A5 on a moon | Binzod's `%azimuth` is synced (returns livehost as `%l1`). |
| 8 | Two link tables | `%fhlo-auction` keeps its own one-to-one links. Escrow's `%link` is untouched and `%top-up` is not granted. |
| 10 | Minor points (7-day `DEADLINE` cap; previous winner can't bid while collecting; Stage 3 sends Sepolia transactions) | Accepted as stated. |
| — | Refund for a room that never started (proposal 2d) | **Deferred.** See the new gate in §8. |

### Found while building

- **Auction ids collide with Part A's lot keys.** Escrow keys `%lot-pending`/`%lot-paid`/`%lot-default` by auction id, and Part A records lots 1–3. On binzod those ids would be refused at `%lot-pending` after the bidding. `%open` now refuses an id escrow has seen, and `/x/next-id` gives the first free one; the proof thread uses it. **Never run Part A on binzod again** after Stage 3 starts: it resets escrow to genesis.
- **E5 timing.** Its deadline is fixed at open (`close-at` + 10 min), so the proof opens E5 with a 5-minute `close-at`. The bids must go in within 5 minutes; the default comes about 20 minutes after open.
- **Balances.** Livehost (BIDDER_TEST) pays 450 in E2 and 308.10 in E3, so BIDDER_TEST needs at least 758.10 tUSD before E2. Both wallets must hold less than 1,500,000 tUSD for E5 (true with faucet amounts).

### What was built (desk `urbit/fhlo-escrow/desk`, scripts in `scripts/`)

- `app/fhlo-auction.hoon`, `app/fhlo-collect.hoon`, `sur/fhlo-auction.hoon`, `lib/fhlo-auction.hoon` (bid parsing, fingerprint, Vickrey clearing, personal_sign check, class gate), `lib/naive.hoon` and `lib/tiny.hoon` (copied from livehost's `%base`, identical to the fakezod's), four marks, `desk.bill` (adds both agents).
- `ted/auction-setup.hoon` (ruling 1), `ted/auction-proof.hoon` (E1–E8), `ted/auction-lib-test.hoon` (lib unit checks).
- `urbit/fhlo-escrow/bid/`: `bid-poke.hoon`, `link-poke.hoon`, `scry-text.hoon`. These run on the **bidder's** ship through `click -k` (khan-eval in `%base`), so nothing is installed on livehost.
- `scripts/bid.sh`, `scripts/link.sh`, `scripts/proof.sh`, `scripts/fhlo-click.sh` (shared), `scripts/sign-link.js`. Signing runs as `fhlo` with a clean environment; the key and RPC URL are read inside fhlo's shell and never printed or put in argv.
- No scry shows an amount. `%fhlo-collect`'s `/x/job/<n>` gives phase, tx and a note; E3/E2 read the paid price from the relay's `/receipt` (public on chain, A9).

### Mike's lines (all as root on the server)

**Install (once).** Copy the desk into binzod's mount, then commit in binzod's dojo:

```
rsync -a /path/to/home/earlier-sandbox/urbit/fhlo-escrow/desk/ /path/to/moon1/fhlo-escrow/
```
binzod dojo: `|commit %fhlo-escrow` (expect `gall: installing %fhlo-auction` and `gall: installing %fhlo-collect`)

```
bash /path/to/home/earlier-sandbox/scripts/proof.sh lib-test    # expect ALL PASS
bash /path/to/home/earlier-sandbox/scripts/proof.sh setup       # expect SETUP OK
bash /path/to/home/earlier-sandbox/scripts/link.sh livehost       # expect LINKED (BIDDER_TEST)
bash /path/to/home/earlier-sandbox/scripts/link.sh binzod       # expect LINKED (W1)
```

**Stage 3, per check, in this order: e1, e2, e3, e4, e7, e8, e5, then e6.** E5 goes last but one because it bars livehost.

```
bash /path/to/home/earlier-sandbox/scripts/proof.sh open eN
```
It prints the auction number, the exact `bid.sh` lines to run (one per bid), and the check line:
```
bash /path/to/home/earlier-sandbox/scripts/bid.sh livehost|binzod <n> <max whole tUSD>    # as printed; E7 adds TAMPER=1, E8 adds DEADLINE=...
bash /path/to/home/earlier-sandbox/scripts/proof.sh check eN <n>                         # PASS/FAIL lines, then ALL PASS or FAIL
```
Finally:
```
bash /path/to/home/earlier-sandbox/scripts/proof.sh e6
```

That is 4 install lines + 1 dojo line, then for each of the seven checks one open line, its bid lines (E1 1, E2 2, E3 1, E4 1, E5 2, E7 1, E8 1) and one check line, then `e6`.
