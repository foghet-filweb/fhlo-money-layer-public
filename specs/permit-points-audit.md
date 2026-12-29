# The twelve permit points: what is met, and what is not

Mike, 13 December 2026 (second order of the day), item 4: *"Twelve permit points, all required… Check what is already met
first; report each DONE/BUILT/PARKED."*

Everything below was checked against the kernel on branch `kernel-split` of `fhlo-escrow` and proved
on fake ships on 13–13 December 2026: **137 unit-test arms** (`-test /=fhlo=/tests ~`, `ok=%.y`),
`ted/escrow-proof` **24/24 ALL PASS**, `ted/deposit-credit-proof` **ALL PASS**,
`ted/reconcile-proof` **ALL PASS**, `ted/backup-restore-proof` **ALL PASS**, `ted/escrow-lib-test`
and `ted/auction-lib-test` **ALL PASS**. Nothing is deployed; the signer has 0 ETH; no real ship was
touched.

**DONE** means built, tested, and proved on a ship. **BUILT** means the code is there and tested but
something outside it is still missing. **PARKED** means it waits on Mike or on somebody else.

---

## 1. Exact 20-byte address and 32-byte amount, `00`-padded, with a tested encode/decode compare — DONE

`++hex-nibbles` writes an address as exactly 40 nibbles and an amount as exactly 64, left-padded with
zeros, and `lib/fhlo-escrow` builds every digest and every call from those. The round trip is tested
both ways:

* `test-an-address-is-forty-nibbles-and-round-trips` — encode, then parse the text back, and compare
  the number: equal for `0x0`, for a one-byte address and for a full 20-byte one.
* `test-an-amount-is-thirty-two-bytes-and-round-trips` — the same for 32-byte amounts, including
  `10^18` and zero.
* `test-the-call-data-names-the-id`, `test-a-balance-read-is-the-token-and-the-wallet` — the call
  data is 74 characters: `0x`, 8 selector digits, 64 argument digits.

## 2. Byte check against ethers.js — DONE

`tools/ethers-check.js` builds the same permit with **ethers 6.17.0** and prints every intermediate
value; four unit arms pin the kernel's own bytes to that output:

* `test-ethers-agrees-about-the-typehashes` — the EIP-712 domain, `Withdraw` and `Deposit` typehashes.
* `test-ethers-agrees-about-the-domain-and-the-digests` — the domain separator and both digests.
* `test-ethers-agrees-about-the-signer-and-the-signature` — the address the key derives, and **the
  exact r and s bytes**: `ecdsa-raw-sign` is RFC-6979 deterministic, so the kernel's signature is
  byte-identical to ethers', not merely valid.
* `test-ethers-agrees-about-the-call-data` — `used(bytes32)` and `confirms(bytes32)` call data.

Done again end to end on 13 December 2026: a permit **the ship itself signed** was scried off the pier and
handed to ethers, which recovered `0x17c5185167401eD00cF5F5b2fc97D9BBfDb7D025` from both
`verifyTypedData` and `recoverAddress`, with the digests equal and `s` low.

## 3. Refuse the zero address, the FHLO contract and contract addresses; link only after the wallet signs — DONE

`++link-why`, proved by `ted/escrow-proof` check 24:

* the zero address is refused by name;
* every address in `no-link` (`%set-no-link`, where the FHLO token and the withdrawal contract
  belong) is refused as "a contract address, not a wallet: nobody could receive from it";
* with `link-sig` on — **which is how a fresh ledger starts** — a link is refused unless the wallet
  has signed `fhlo-link/1|~ship|…|expires:<deadline>` and the recovered signer is that wallet. A
  signature from another wallet, a signature naming another ship, and an expired one are each
  refused separately.

Already-linked wallets are not rewritten when the barred list changes: the ledger does not edit
history.

## 4. DONE only on chain success — the right amount, the right wallet, past the depth — BUILT (one half parked)

What the kernel does today:

* A withdrawal is marked `%withdraw-confirm` only against the chain. `++expire-verdict` reads
  `used(bytes32 id)` from **both** nodes: `%.n` (never paid) sends the tokens back, `%.y` books them
  out of custody, and **no answer returns nothing** — a failed read never passes for an unspent
  permit.
* A re-deposit is credited only when `confirms(bytes32 id)` is at least `min-confirms` (12 by
  default) deep, and a shallower or unreadable answer credits nothing.
* `%withdraw-confirm` by hand is refused outright once `%set-confirm-chain` is on, so an operator
  cannot say "paid" for the chain.
* The amount and the wallet are the ones the ledger **signed into the permit**, and the contract pays
  that permit or nothing: it is the signed `to` and `amount`, not a number anybody typed afterwards.

What is parked: the kernel does not **read back** the amount and the recipient from the chain,
because the contract exposes no view that returns them for an id. Adding
`function paid(bytes32) view returns (address to, uint256 amount, uint64 blockNumber)` would let the
kernel compare all three, and that is a contract change, not a kernel one. Until then the amount and
wallet are enforced by the signature, and the depth and the success are enforced by the chain.

## 5. Reconcile ledger against chain; a mismatch freezes and notifies Mike — DONE

Two reconciliations, at the two places money can actually diverge:

* **Per permit, at the moment it matters.** A withdrawal is only returned to a player after the
  permit's own on-chain deadline has passed, and only after both nodes agree that `used(id)` is
  false. Past the deadline the contract cannot pay the permit, so nothing can be paid twice. If the
  chain says it *was* paid, `%book` writes it out of custody instead (rule 26).
* **Standing, against the token.** `%set-token` names the FHLO contract; `%reconcile w1|w2 <wallet>`
  asks **both** nodes what `balanceOf(wallet)` says. If the figure matches the ledger's, the
  agreement is journalled with a receipt, so a reader can see *when* the books were last checked. If
  it does not, **the chain wins**: the figure is corrected, a notice is filed, Mike is told in the
  log — `MIKE: THE CHAIN DISAGREES about w1: the ledger said …, the chain says …` — and if the
  corrected figure leaves custody uncovered **the ledger freezes**, and will not resume until it can
  cover what it owes.

`ted/reconcile-proof` proves all of it on a fake ship: the refusals (no token, the zero address, one
node, the same node twice), then a disagreeing node freezing the ledger with a notice and a halt on
I2, then `%resume` refused while insolvent, then an agreeing node journalling
`w1-agrees-26467541648250000000000000000000` with its receipt and moving nothing.

## 6. Nonce, expiry, chain id and contract address in the signed message — DONE

The EIP-712 message is
`Withdraw(address to,uint256 amount,bytes32 id,uint256 deadline)`, signed under a domain of
`name`, `version`, `chainId` and `verifyingContract`. So the nonce (`id`), the expiry (`deadline`),
the chain and the contract are all inside the signature: a permit cannot be replayed on another
chain, at another contract, for another amount, or after its deadline. `%set-permit-domain` records
the chain and contract in the journal; permits already signed are kept when it changes, because an
old vault may still honour them.

## 7. Debit before signing; re-credit only after expiry with the nonce unused; a cancel path — DONE

* `%withdraw-request` moves the FHLO to `%withdrawal-pending` **and then** signs. A permit is never
  signed over money that is still spendable.
* The money comes back only through `%withdraw-expire`, which needs the permit's deadline to have
  passed **and** both nodes to agree that the nonce is unused. Anything else returns nothing.
* The cancel path is that same gate, said plainly: to cancel, let the permit expire and run
  `%withdraw-expire`. The kernel has no "cancel now", on purpose — a permit already handed out can
  be submitted until its deadline, so cancelling before it would be a lie to the holder.

## 8. Per-permit, daily and lifetime caps, and a pause on a separate key — DONE

**27 December 2026: the lifetime cap was removed (Mike: "There should be no lifetime cap on withdrawals."). `cap-life` below
no longer exists; DESIGN.md §32.**

`++caps-why` refuses a request above `cap-permit`, above `cap-day` inside a rolling day of that
ship's own asks, or above `cap-life` of everything it has ever asked for. `0` means "no cap", because
a cap is a number Mike sets and not one the kernel invents. `%set-paused` stops every withdrawal
request at the door. Both are proved in `ted/escrow-proof` check 24, and once a switch key is set the
pause itself can only be flipped by a signature from that key.

## 9. Where the signing key lives, how it is backed up, how it is rotated — PARKED (answered here)

The honest answer, which is why this is parked rather than done:

* **Today.** The withdrawal signer's secret key is held in agent state, is settable only by
  `%set-withdrawal-signer`, and that poke is **refused outside a sandbox**. It is never scried: `/x/permit/settings` returns the signer's *address*, never its key, and `/x/backup` blanks the key
  on the way out. No key is in this repo, and `ted/permit-proof` takes one as an argument for that
  reason.
* **Why it may not stay there.** A key in agent state is a key in the pier and in every pier backup.
  That is acceptable for a sandbox and not for real money.
* **What we recommend, for Mike to decide:** the real signer sits outside the ship — a hardware
  signer or a KMS the ship calls — and the ledger keeps only the address. Rotation is then
  `%set-withdrawal-signer` with the new key's address, which is journalled, with permits already
  signed kept and honoured until their deadlines; the backup of the key is the backup of the
  hardware, held by Mike, and never on this server. Nothing here is built until he says where the
  real key lives, and **nothing in this repo should ever hold it.**

## 10. Low-s signatures pass ethers `verifyTypedData`; the contract uses OpenZeppelin ECDSA — DONE

Every signature the kernel makes is normalised to the low half of the curve order (EIP-2), and
`test-ethers-agrees-about-the-signer-and-the-signature` asserts it directly:
`(expect !>((lte s.pm (div curve-order 2))))`, on the same permit whose exact r and s bytes it pins
to ethers'. ethers confirms the rest: `sig_s_is_low true`, and
`verifyTypedData` and `recoverAddress` both return the signer — for the test vector and for a permit
the ship signed itself. `contracts/FhloWithdrawal.sol` imports
`@openzeppelin/contracts/utils/cryptography/ECDSA.sol` and `EIP712.sol` and verifies through them, so
malleable and zero-address recoveries revert in the contract as well.

## 11. The link message names the `@p`, the purpose and an expiry — DONE

```
fhlo-link/1|~sampel-palnet|link this wallet to this ship for FHLO escrow withdrawals and re-deposits|expires:<unix>
```

`++link-text`, pinned by `test-the-link-message-names-the-ship-and-expires`, and enforced by
`++link-why`: a signature over any other ship's message, or past its expiry, does not link anything.

## 12. Audited by Neal and Bob before mainnet — PARKED

Not ours to do, and nothing is deployed in any case. What they should be given:

* `contracts/FhloWithdrawal.sol` and `/path/to/fhloston-specs/permit-SPEC.md`;
* `/path/to/fhloston-specs/locked-bids-spec.md`, the auction contract, written and unbuilt;
* this audit, and the proof files under `proof/`.

**The contract compiles; Sepolia itself is still parked.** The first try, on 13 December 2026, used
whatever npm gave as latest — `solc 0.9.0` — and was refused: `ParserError: Source file requires
different compiler version`, because the contract pins `pragma solidity 0.8.24;`. Per Mike's
instruction that try was parked with no workaround. He then asked for the right compiler, so later
the same day `solc@0.8.24` was installed from npm into a scratch directory — user level, no `sudo`,
nothing added to the system — and `FhloWithdrawal.sol` compiled against
`@openzeppelin/contracts 5.6.1` with **no errors and no warnings**: compiler
`0.8.24+commit.e11b9ed9`, optimizer on at 200 runs, EVM `cancun`, runtime 2,910 bytes against the
24,576-byte limit, 22 ABI entries. The ABI's `used(bytes32)` selector is `0xb07c411f`, exactly the
constant the Hoon lib sends.

**Nothing was deployed** — not to Sepolia, not anywhere; the compile stops at the artifact.

The gap this audit recorded at that point — that the escrow reads `confirms(bytes32)` (`0xf055eca3`)
and no contract implemented it — **is closed.** Later the same day `contracts/FhloDeposit.sol` was
written to this repo's own spec, compiled under the same `solc 0.8.24` with no errors and no
warnings (runtime 3,083 bytes), and unit-tested in an in-memory EVM: **28 checks, 0 failures**.
The tests pin the published `Deposit` typehash, the `0xf055eca3` selector and the exact call data
the Hoon lib builds; they walk a good permit through and show `confirms` reading 1 in the deposit
block and 12 eleven blocks later; and they show the contract refusing a repeated id, a stale
deadline, a stranger's signature, a permit spent by someone other than the wallet it names, a zero
amount, the zero address, a high-`s` signature and a permit spent for twice its amount. They also
check the three things the contract must NOT have: no `receive()`, no `fallback()`, and no
non-view arm but `deposit()` — so nothing in it pays anything out to anybody, which is rule 22.
Tokens pushed in without a permit confirm nothing and stay where they are. It has still never been
deployed, and the re-deposit switch is still off, so even a deployed copy would credit nobody.

A throwaway Sepolia signer was made for the deploy, on the server and **outside every repo**, which
is what `permit-SPEC.md` point 4 asks for. Its address is in the hand-off note; its private key is a
file readable only by root and appears in no repo, no ship and no message. It holds 0 ETH until Mike
funds it. The key that appears in the unit tests is a published test vector and must never be
funded. The real signing key (point 9) is a separate, still-open question.
