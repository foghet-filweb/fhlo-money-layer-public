# Money layer step 1, next piece: eligibility read from the chain

Replaces step 1's labelled test stub — a hard-coded L1 list — with a real read of Ethereum
mainnet. Built on `s180-airdrop-step1` (the merge, 59162ee). Escrow pieces 1, 2 and 5 are
untouched: this piece changes only `%fhlo-airdrop`'s own four files and its tests.

**Status: proven. It compiles, 29 unit tests pass, and all seven checks below ran on fake ships
against Ethereum mainnet.** Done on **three** ships in the end, not four: the fourth boot tripped
the swap guard, so that ship was given up rather than the guard.

## What is read

`Azimuth.getOwner(uint32 point)` at `0x223c067F8CF28ae173EE5CafEa60cA44C335fecB` on mainnet, by
`eth_call` at `latest`.

The job named "the Ecliptic read". Ecliptic is Azimuth's logic contract; the registry's storage,
including ownership, lives in Azimuth, and the two read the same `points` mapping. A point's L1
status *is* its ownership, so the owner is the datum to read. If the call should go literally to
Ecliptic instead, it is one address and one signature to change, both constants in
`lib/fhlo-airdrop.hoon`.

| owner | meaning | claim |
|---|---|---|
| `0x0` | never spawned | refused, "the point is not spawned on Azimuth" |
| `0x1111111111111111111111111111111111111111` | deposited to the L2 naive rollup | refused, "the point is on L2, not L1" |
| anything else | an L1 point | granted, if the clan gate also passes |

The deposit address is how Azimuth records an L2 point on L1: the point is transferred to it and
the rollup tracks the real owner. **Checked against mainnet, not assumed:**
`Azimuth.getOwnedPointCount(0x1111…1111)` is **336**, and reading all 336 back with
`getOwnedPointAtIndex` gives real galaxies, stars and planets — among them two planets under
`~marzod`, which is what makes an L2 claim provable on a fake ship (a fake ship's sponsor must be
running, and `~marzod` is).

The clan half of the gate — galaxy, star or planet — is unchanged and is **not** delegated to the
chain: a moon with an L1 owner in the cache is still refused (`test-a-moon-is-refused-even-when-
the-chain-says-l1`).

## Lazy, which is the agent's name

Gall cannot answer a poke with the result of an HTTP call: a nack rolls the event back and the
request card goes with it. So:

1. A point nobody has read claims → **ack**. One `eth_call` goes out, the point is noted in
   `asking` (so a hundred claims make one call) and in `pending`.
2. The answer lands in `on-arvo` → the owner is judged, cached in `chain`, and a `pending` claim
   is granted there and then if the chain said L1. No second poke is needed.
3. Any later claim is answered from the cache, with step 1's own words: `"already claimed"`, or
   `"refused: <what the chain said>"`, or `"refused"` for the clan gate.

A read that cannot be understood — an RPC error, a short result, rubbish — caches **nothing**, so
the next claim asks again and a failed read can never pass for an owner. The gate fails closed: an
unread point is not eligible.

## State

`state-2`, migrating from both earlier versions. Grants, `claims` and `airdropped-total` carry
forward; `chain`, `asking` and `pending` start empty, because a chain answer is only ever a cache
and a fresh read costs one `eth_call`. The step 1 test list is gone, so after a `state-1` migration
no unread point is eligible even though its grants stand.

```
+$  chain-answer  [l1=? owner=@ux why=@t when=@da]
+$  state-2
  $:  %2
      grants=(map ship grant)   claims=@ud   airdropped-total=@ud
      chain=(map ship chain-answer)          ::  what mainnet said
      asking=(set ship)                      ::  a read is in flight
      pending=(set ship)                     ::  a claim waiting on one
      rpc=@t                                 ::  the endpoint
  ==
```

## Pokes and scries

`%claim` is unchanged: no payload, `src.bowl` is the claimer. New admin mark
`%fhlo-airdrop-admin`, from `our` only: `[%read who]` reads a point now without it claiming,
`[%forget who]` drops a cached answer, `[%set-rpc url]` moves the endpoint. `%read` is what lets
the proof check real L2 and unspawned points without booting a ship for each.

Scries: step 1's `/x/totals`, `/x/grant/<ship>`, `/x/balance/<ship>`, `/x/eligible/<ship>`, plus
`/x/chain/<ship>` (the cached answer) and `/x/rpc` (the endpoint and what is in flight).

## Tests: 29 arms, no network

`tests/lib/fhlo-airdrop.hoon`. The chain answers in it are **real mainnet responses captured with
curl** on 2026-12-05, so the decoder is tested against bytes Ethereum actually sent:

- the selector: `derive-selector 'getOwner(uint32)'` in zuse against the constant `0x621b23e2`,
  so a byte-order slip in either fails a test instead of calling some other function on mainnet;
- the exact call data curl sent for `~sampel-marwes`;
- decoding an L1 owner, an unspawned `0x0`, the L2 deposit address, and refusing an RPC error, a
  short result, empty input and rubbish;
- the three judgements and their words;
- the migrations, including that a `state-1` carries its grants but no eligibility;
- the claim path: unread → ask, L1 → granted once then "already claimed", L2 and unspawned →
  refused with the reason, moon and comet → refused, a granted point answered without the chain.

One hoon detail was settled without a ship rather than left to the compiler: whether zuse hands
back a keccak digest big- or little-endian, which decides how the four selector bytes are taken.
`lib/naive.hoon` on this same desk carries three Azimuth event topics with the note that they were
"Generated with `(keccak-256:keccak:crypto (as-octs:mimes:html name))`", and all three equal
keccak-256 of the plain signature read in that order. So the digest is big-endian and the selector
is its high four bytes. `lib/naive.hoon` also states the L2 rule this piece turns on in its own
words — "Transfers on L1 to this address count as depositing to L2", for the same
`0x1111…1111` — which is the mechanism confirmed in code that has already been proven on ships.

`tools/keccak.py` is the independent ruler for the selector and call data: pure-python keccak-256,
because node's `sha3-256` is not keccak-256 and nothing on this server computes it. The product
does not use it — the agent builds its own call data — and it is checked against two published
ERC-20 selectors (`transfer`, `balanceOf`).

## The fake-ship proof, planned

Five ships, as step 1 — the rig fits with `airdrop-rig.sh reclaim` between boots — chosen so that
every claimer is a **real mainnet point of a known kind**, since a fake ship's `@p` is a real point
number:

| ship | point | mainnet owner | expected |
|---|---|---|---|
| `~zod` | 0 | `0x9f57…5e3c` | granted (galaxy, L1) |
| `~marzod` | 256 | `0x9f57…5e3c` | granted (star, L1) |
| `~doznec-dozzod-marzod` | moon | — | refused by the clan gate; carries the desk |
| `~sampel-marwes` | 65,792 | `0xd7cb…52cc` | granted (planet, L1) |
| planet 1,829,241,088 under `~marzod` | | `0x1111…1111` | refused, on L2 |

and `[%read]` on point 131,328 (unspawned, under `~marzod`) for the third judgement without a
sixth ship. `airdrop-rig.sh points <ship> <n>…` gives the `@p` of each number on a booted ship,
because planet names are obfuscated and cannot be derived in bash.

To check: each claim's answer; that the first claim acks and the grant follows from `on-arvo`;
that `/x/chain/<ship>` holds the owner mainnet really reports; `/x/totals` summing only the
granted points; that a second claim never re-reads; that `%forget` makes it read again; that
pieces 1, 2 and 5 still pass on the same desk; and that with the RPC pointed at a dead endpoint
every claim is refused rather than granted.

## What ran

### Compiles, and the tests pass

The whole merged desk installs on a fake ship and all four agents boot: `%fhlo-escrow`,
`%fhlo-auction`, `%fhlo-collect`, `%fhlo-airdrop`. All 44 desk files read back byte-identical to
the repo. **Unit tests: 29 passed, 0 failed, `ok=%.y`**, on `~zod` and again on the escrow moon.
Among them `test-selector-matches-keccak` — so zuse's digest really is big-endian and
`(rsh [3 28] h)` really does take the selector, as `lib/naive.hoon` said.

Eight faults were found getting there. Five by reading it, before any ship:

1. `++read-owner` skipped 11 characters past a 12-character needle, so every answer kept a leading
   `x`, `++parse-hex` refused it, nothing was ever cached and **no point could ever have been
   granted**.
2. `+$claim-result` was a `$%` with no faces, so `p.r` resolved to nothing.
3. The `%forget` branch returned `this` where `(quip card _this)` was wanted.
4. `++read-card` sat inside the `|_` door, where an extra arm risks not nesting under `agent:gall`.
5. `++rpc-body` leaned on the `\{` escape; `++ob` builds a brace from its byte now.

Three more by the compiler and the test runner:

6. `++parse-hex` looped on the same `t` its own `?~` had proved non-null, so the loop's null branch
   was **`mint-vain`** and the desk would not build at all.
7. `-.(claim …)` in a test is not a wing — a syntax error.
8. `chain.s0`, a wing straight through an arm, would not resolve (`-find.chain.s0`).

### The seven checks, on three fake ships

`~zod` (point 0, a real L1 galaxy), `~marzod` (256, a real L1 star, and the moon's sponsor) and the
escrow moon `~doznec-dozzod-marzod` carrying the desk. Every claimer's `@p` is a real Azimuth
point, so each answer is the real chain's.

| # | check | result |
|---|---|---|
| 1 | `~zod` claims, never read | ack, then `Azimuth says ~zod owner 0x9f57.c77b…5e3c, an L1 point`, then `~zod claimed 6.162.000.000.000.000.000.000` — the grant landing from `on-arvo`, no second poke. `/x/balance/~zod` = 6,162 x 10^18 |
| 2 | `~zod` claims again | `already claimed`, read on `~zod` itself; totals unmoved |
| 3 | `~marzod` claims | ack, read as an L1 point, granted — a star, by the same path |
| 4 | the escrow moon claims on its own agent | `refused`, with **no chain read at all**: the clan gate stands on its own, and the host cannot grant itself |
| 5 | the L2 point, by `[%read]` and a scry | `Azimuth says ~sampel-marsut owner 0x1111.1111…1111, the point is on L2, not L1`; `/x/eligible` is `%.n` |
| 6 | fails closed, and the cache | with the endpoint set to `http://127.0.0.1:1/` the read fails (`http: fail (8, 504)`), the agent logs `chain read failed` and **caches nothing**, so `/x/chain` stays `~`; restored, the same point reads as L2. `%forget` drops the answer and a re-read restores it. `/x/totals` is `[2 12.324…000 12.324…000]` — claims 2, and both figures exactly 2 x 6,162 x 10^18, counting only the two granted points |
| 7 | pieces 1, 2 and 5 on the same desk | `escrow-proof` **ALL PASS, 16 of 16**; `escrow-lib-test` **ALL PASS**; `auction-lib-test` **ALL PASS** |

All three judgements are now proven live against mainnet: an L1 owner (`~zod`, `~marzod`), an
unspawned `0x0` (`~sampel-mardur`, read earlier) and the L2 deposit address (`~sampel-marsut`).

Two of piece 5's threads were not run, and neither is this piece's to run. `ted/auction-proof`
builds and starts, but it is a multi-phase script that needs bids from the bidders' own ships and
auctions closed by admin poke — more ships than the swap guard allows. `ted/part-c` needs the
journal of a played poker session with `~sampel-binzod`, which fake ships cannot produce and this
job forbids.

### The ship budget, measured

The swap guard is Flank Speed's: stop if swap grows more than 500 MB over the baseline armed after
the first boot. It tripped on the **fourth** boot at **+639 MB**, as it had on the fifth the run
before. A `|pack`/`|meld` reclaim does not bring swap back — melding compacts the loom in RAM,
while swap only falls when pages are read back or a process exits. So the fourth ship was
`|exit`ed instead of the guard being loosened: that alone cleared it to **+442 MB**, and the three
remaining ships held steady at **+391 MB** through every check. Available memory was never the
constraint — the lowest reading was 2,053 MB against the 1,000 MB floor.

**Three ships is this server's budget for this desk**, with the desk built on one ship only (the
run before built it on two, which is where much of the swap went). On shutdown swap fell to 663 MB,
below the 958 MB baseline, which confirms the growth was the rig's and is released.

Giving up the fourth ship cost one thing: no planet claimed. `~sampel-marwes` (65,792, a real L1
planet) was to be the third granted claimer. Planets are what will actually claim, so that is the
one case proven only by `[%read]`-and-scry and by the unit tests rather than by a live claim.
