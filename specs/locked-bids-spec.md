# Locked bids: the auction contract

**Built 24 December 2026, with changes: `contracts/FhloAuction.sol`.** Mike approved the reserve and auction plan
that day ("That choices enacted with code, I approve the plan."). Where this older spec and the contract differ, the
contract is what was built:

| This spec said | The contract |
| --- | --- |
| Everything fixed, no levers | Three levers, held by one `manager` address: reserve price, payment token, legal pause. A price or token change, and a restart after a pause, take effect at the first day boundary at least 30 days after notice. The pause is immediate, and voids every lot not yet settled |
| The kernel's relay names the winner and price | The contract works out both. No key can choose a winner |
| The kernel alone checks who may bid | The bidder must own the point on Azimuth, on L1 |
| Someone opens each lot | Eight lots open each day by themselves. Lot n of day d is number d x 8 + n |
| `lock`, then `commit` | One call, `bid` |
| Proceeds collect here and are swept to the LLC wallet | They go to the extraction wallet as the lot settles, in the same transaction that releases the lot into W1 |

Still as written below: the seal, the lock at or above the bid, refunds pulled and never pushed, the second price, the
tie to the higher point, and no penalty for a bidder who never reveals. Mike has not ruled on that penalty.

**Status: written spec only.** Mike, 13 December 2026 (second order of the day), item 6: *"Locked bids:
written spec only (USDC in auction contract, sealed commit-reveal, pull
refunds, proceeds only to LLC wallet)."* Nothing here is deployed, and no
Solidity for it exists in the repo. The Urbit half is built and tested; this
document is the Ethereum half it already expects, written down so it can be
reviewed before anyone writes it.

## 1. What is already built, and what this spec adds

The kernel (`%fhlo-auction`, `lib/fhlo-auction`, 22 unit tests) already treats
a **confirmed USDC lock as an input it checks and never as something it can
cause**:

| Already in the kernel | Arm |
| --- | --- |
| A lock is recorded only for a bidder's own linked wallet, once, from a transaction never counted before | `++lock-why` |
| A sealed bid is refused unless a confirmed lock of **at least** the bid already stands | `++bid-lock-why` |
| At clearing the winner's lock pays the clearing price; **every loser's is released in full** | `++at-close` |
| What the relay's answer does to the winner's lock: `%paid`, `%default` (barred for ever, rule 21), `%void` (released in full) | `++at-result` |
| What a lock still owes and what comes back with it | `++owed` |
| Lock states | `%held %settling %settled %released %defaulted` |

So the contract has one job: **hold the money, and let the right person take
it back.** It decides nothing about who may bid, what a bid means, or who won.

## 2. The money

* **USDC only** (6 decimals), the test token on Sepolia first. Stablecoins
  never enter escrow (rule 20): no FHLO account ever holds one of these
  amounts, and the escrow ledger never sees them.
* The contract holds locks in its own balance. It is not an escrow of FHLO
  and never touches the FHLO token.
* **Proceeds go to the LLC wallet and nowhere else.** The address is set at
  construction and is `immutable`; there is no setter, no `owner` who may
  redirect it, and no function that sends USDC to a caller-supplied address.

## 3. Sealed bids: commit, then reveal

A bid is sealed by **commitment**, not by secrecy of the amount paid in:

```
commitment = keccak256(abi.encode(
    bidder,        // msg.sender, the bidder's linked wallet
    auctionId,     // the lot
    amount,        // the bid, in USDC base units
    salt,          // 32 random bytes the bidder keeps
    address(this), // this contract
    block.chainid  // this chain
))
```

Binding the contract address and the chain id into the commitment means a
commitment cannot be replayed on another deployment or another network.

* **`lock(auctionId, ceiling)`** — the bidder transfers `ceiling` USDC in and
  the contract records a lock. Then **`commit(auctionId, commitment)`**.
  A commitment is refused unless a lock already stands for that bidder.
* `ceiling` is **not** the bid. A bidder locks any amount at or above its bid,
  so the chain shows a ceiling and not the sealed amount. This is the point of
  `++bid-lock-why` taking "at least": locking the exact bid would publish it.
* **`reveal(auctionId, amount, salt)`** — in the reveal window only, and only
  if `keccak256(...) == commitment` and `amount <= ceiling`. A revealed amount
  cannot be changed.
* The commit window closes at the `deadline` announced when the lot opened
  (unix seconds, the same number the kernel keeps in `auction.deadline`); the
  reveal window runs from the close to `deadline + reveal-span`. Both are set
  at construction per auction and are never extended: a window that can be
  extended is a window in which the last bidder wins.
* The kernel is still the gate on **who** may bid (rule 18: L1 planets, stars
  and galaxies only; a moon never bids, rule 15). The contract cannot know a
  `@p`, so it must not be relied on for eligibility. An ineligible lock is
  simply refundable: the kernel refuses the bid and the money goes back.

## 4. Clearing

* The auction is a **Vickrey** auction: the highest revealed bid wins and
  pays the **second** highest revealed amount, with the tie going to the
  higher Azimuth point number (rule 18). That comparison is the kernel's
  (`++clear`, with tests); the contract is told the result.
* `settle(auctionId, winner, price)` may be called only by the kernel's relay
  key, only once per auction, only in the settlement window, and only with
  `price <= revealed[winner]` and `price` equal to a revealed amount or zero
  (a one-bid lot pays the reserve). It moves `price` of the winner's lock to
  the proceeds balance and marks the rest refundable.
* If no winner is settled before the settlement window ends, every lock
  becomes refundable in full (`%void` in the kernel's terms). A stuck relay
  must never strand a bidder's money.

## 5. Refunds are pulled, never pushed

* The contract **never loops over bidders** and never pushes a transfer. Each
  bidder calls `refund(auctionId)` and receives its own refundable balance.
* A refund is computed as `owed()` is in the kernel: a loser gets its whole
  lock; the winner gets `ceiling - price`.
* Balances are zeroed **before** the transfer (checks-effects-interactions),
  the transfer uses OpenZeppelin `SafeERC20`, and the function is guarded by
  `ReentrancyGuard`. One bidder whose wallet reverts, or who never calls,
  cannot delay the auction or anybody else's money.
* `sweepProceeds()` sends the proceeds balance to the LLC wallet. It may be
  called by anyone — the destination is fixed, so there is nothing to steal —
  and it can never reach into the locks: the proceeds balance is a separate
  accumulator, and the invariant below is checked after every call.

## 6. Invariants

1. `usdc.balanceOf(this) >= sum(refundable) + proceeds` — always, after every
   function.
2. One lock per bidder per auction; no two locks from one transaction (the
   kernel enforces the second as well, by `tx`).
3. A revealed amount is never above that bidder's `ceiling`.
4. `price` at settlement is never above the winner's revealed amount.
5. USDC leaves the contract by exactly two doors: `refund` to the locker, and
   `sweepProceeds` to the LLC wallet. There is no third.
6. Nothing in the contract can move FHLO, and nothing in escrow can move USDC.

## 7. Events the kernel's watcher reads

`Locked(auctionId, bidder, amount, tx)`, `Committed(auctionId, bidder,
commitment)`, `Revealed(auctionId, bidder, amount)`, `Settled(auctionId,
winner, price)`, `Refunded(auctionId, bidder, amount)`,
`Swept(amount, to)`.

Every one of these is read under the **two-provider rule** (§16 item 5): two
independent RPC providers must return the same answer or the kernel moves
nothing and records a notice. A single provider is not a quorum.

## 8. What is deliberately not here

* **Deployment.** Sepolia is parked: the signer has 0 ETH, and the one compile
  try the brief allowed was refused by the toolchain (see the §16 audit).
* **An audit.** Neal and Bob review this contract before any mainnet address
  exists (point 12). This document is written to be the thing they read.
* **A penalty for not revealing.** A bidder who commits and never reveals has
  locked money the contract cannot refund without a rule. Nothing in the
  kernel rules sets a forfeit, and a forfeit invented here would be a fine
  Mike never agreed to. **Decision for Mike:** until he says otherwise, a
  non-revealer's lock is refundable in full once the settlement window ends,
  exactly like a loser's. The alternative — forfeiting it to the LLC — is one
  line in the contract and must be his call, not ours.
