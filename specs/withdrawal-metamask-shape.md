# FHLO withdrawal to a player's MetaMask: one shape

Design only, 13 December 2026. No code changed, nothing deployed, no key touched. Starts from the
withdrawal permit already in `fhlo-escrow` branch `kernel-split` (rule 23: escrow signs a permit,
the withdrawer submits it and pays the gas; FHLO only; no identity check, rule 24).

**Nothing was borrowed.** `github.com/321bobbyv/xchange` was read at README level only, and there
is no withdrawal pattern in it to borrow: it is **xchange-classifieds**, a P2P marketplace desk,
whose MetaMask wallet attachment is a *planned* milestone pointing at the `fund` project as its
guide. Its licence is the **Prosperity Public License 3.0.0** — non-commercial, with a single
thirty-day commercial trial per entity. Fhloston is a business, so that licence rules its code out
whatever it contained; no file of it was opened and none of it is adapted here. If Mike wants the
MetaMask-attachment precedent, it is in `fund`, and **its licence must be read before anyone looks**.

## Three keys, three holders, and none of them is the player's money

| key | who holds it | what it can do |
| --- | --- | --- |
| the **withdrawal signer** | **not the ship.** A signer service on its own machine, under the LLC (rule 30) | sign one permit for an amount, an address, an id and a deadline the ledger chose |
| the **player's wallet** | the player, in MetaMask | prove the wallet is theirs, once, at link time; submit the permit and pay gas |
| the **vault's own** | nobody: `FhloWithdrawal.sol` holds the FHLO, with `signer` immutable | pay out exactly one permit per id |

The ledger's `signer-key` field stays **sandbox-only for ever**. Production inverts it: the kernel
builds the digest (pure: domain + struct hash), asks for a signature, and takes the answer as an
**input it checks** — `[%permit-signed id v r s]`, refused unless `++permit-signer` recovers the
address the ledger already holds. That is the same shape the auction now uses for a confirmed USDC
lock: the kernel never holds the power, only the check. A key in agent state is a key in the pier
and in every backup, and this is how Fhloston never has that.

## The steps a player takes

1. **Link, once.** In the web page, MetaMask signs the link message; escrow records wallet↔ship.
2. **Ask.** "Withdraw N FHLO." The ask goes to the withdrawal app, which pokes the ledger; the
   player never pokes the ledger (rule 10 — only a listed agent, under fixed rules).
3. **Wait a beat.** The ledger debits (below), chooses the id and the deadline, and gets the
   permit signed. The page shows: amount, destination address, deadline, and the id.
4. **Submit.** One MetaMask transaction: `withdraw(to, amount, id, deadline, v, r, s)`. The player
   pays gas. The vault checks the deadline, checks `used[id]`, recovers the signer, transfers, and
   emits `Withdrawn(id, to, amount)`.
5. **Done.** The watcher sees the event and pokes `%withdraw-confirm id`; the ledger books the
   amount out of custody and the receipt goes final. Nothing else is asked of the player.

## What escrow debits before release

At **step 3**, before any signature exists: the whole amount moves `[%player who]` →
`[%withdrawal-pending who]`, in one journalled entry keyed on the id. The player cannot spend it
twice from that moment. Custody is unchanged, so I2 (solvency: custody ≤ wallets) still holds — the
FHLO has not left, it is only unspendable. It leaves custody at **step 5** and only then, into
`[%withdrawn ~]`, which rule 28's check makes the one leg `%withdraw-confirm` may write and a sink
nothing comes back out of. So: **debit at the ask, exit at the proof.**

## A crash completes, it does not repeat

The **id is the only thing that has to survive a crash**, and it is the key in all three places
that matter: the ledger's `used` set (for ever), the `permits` map, and `used[id]` on chain.

| crash after | what is true | what resumes |
| --- | --- | --- |
| the debit, before signing | pending balance, no permit | ask the signer again for the **stored** deadline; same digest, not a new one |
| signing, before submit | the permit is stored and re-readable | the page serves the same permit again; the player submits when ready |
| submit, before confirm | the chain has paid; the ledger has not booked it | the watcher re-reads `Withdrawn(id,…)` and pokes confirm; a second confirm is refused |
| confirm | the id is spent in the ledger and on chain | nothing to do |

The deadline is **stored, never recomputed** — recomputing it would make a second valid permit for
one id. Two signatures for one id can still only be paid once (`used[id]`), but the shape should
not need that backstop.

## The receipt

One record the player keeps, and anyone can check **without a ship and without a chain**: the id,
the amount, the destination address, the deadline, the EIP-712 digest, `v`/`r`/`s`, the signer's
address, the ledger's journal sequence number, and the transaction hash. `tools/permit_check.py`
rebuilds the digest from the id up and recovers the signer, so the receipt proves itself.

## The three gaps: ALL CLOSED

1. **Nothing came back from `%withdrawal-pending`.** ~~If a player never submits, the balance is
   stranded for ever.~~ **Closed 13 December 2026** (Mike's rule, implemented on `kernel-split`):
   a pending permit carries a deadline, a fixed window from the ask. After it passes, anyone may
   poke `%withdraw-expire id`, and escrow does **not** return the tokens on the clock alone — it
   reads `used[id]` on the vault through an Ethereum node and acts only on the answer:

   | the chain says | escrow does |
   | --- | --- |
   | `used[id]` is false | returns pending → player, under kind `%withdraw-expire` |
   | `used[id]` is true | books pending → `%withdrawn`, under kind `%withdraw-confirm`, so the id can never be confirmed twice |
   | no answer (no node, unreachable, a reply that is neither 0 nor 1) | **nothing moves**, and the permit stays pending for the next try |

   The last row is the rule that matters: *if the check can't be made, nothing is returned.* The
   refusal power counsel was warned about is therefore not discretionary — escrow cannot refuse or
   release a withdrawal on its own judgement, only on what the chain says.
2. **`%withdraw-confirm` deleted the permit** — ~~the proof is destroyed exactly when it becomes
   final.~~ **Closed 13 December 2026:** nothing in the ledger deletes a permit any more. The
   permit stays in `permits` for ever, `permit-who` records the ship it was signed for, and
   `/x/vault/permit/<id>`, `/x/vault/permits` and `/x/vault/permits/<@p>` answer after a withdrawal
   has gone final, when the pending record is gone. Only `withdrawals` is cleared at confirm, which
   is what "pending" means. **The receipt is kept too, and it is kept for every movement**, not only
   for a withdrawal: `++commit` files one into the permanent vault for the legs of every entry
   (rule 15 as Mike put it). A receipt's digest is keccak-256 of a canonical text built from its own
   fields, so the player's copy and escrow's copy can be held against each other by anyone, with no
   ship and no chain.
3. **A ship could link two wallets and block its own withdrawal.** ~~Linking must replace.~~
   **Closed 13 December 2026, and not by replacing:** a ship may link **any number** of wallets,
   and exactly one of them is **active**. `%link` sets the active wallet only if the ship has none;
   `%activate wallet who` moves it afterwards. Withdrawals go to the active wallet, so a second
   wallet no longer makes `++player-wallet` refuse. A permit already signed is untouched by a later
   `%activate`: it names the wallet it was signed for, and that is what the vault pays and what the
   receipt says.

## For counsel

- **Custody.** Whoever holds the signer can release the vault's FHLO. Who that is, under what
  authority, and what happens when they are unavailable, is a legal question before it is a
  technical one. Rule 30 puts the mint in its own LLC; the signer should sit inside it.
- **Cash-out stays open** (Mike, 12 December 2026, so it can be offered to SCCG), so this path is a
  redemption that the public can use. The §15 gambling and money-transmission questions are live
  and counsel should see this whole shape, not the permit alone.
- **Rule 24: no KYC, switch off.** No identity check appears anywhere above, by design. Whether a
  **destination-address screen** (sanctions, not identity) is required is counsel's call; the shape
  has no place to put one today, and adding one is a refusal power, like gap 1.
- **A withdrawal fee** is not in the shape. If business wants one, the account `[%llc ~]` already
  exists and the fee would be a line in the same entry as the debit — a decision for Mike, with tax
  and transmission questions for counsel. It stays out until both say so.
- **Licence hygiene.** Prosperity-licensed code (xchange) and any other non-commercial source must
  not be read for implementation detail by anyone writing Fhloston code. Pattern at README level,
  as done here, and no further.

## The re-deposit, and what its contract must do (13 December 2026)

Mike's fifth change: FHLO that was withdrawn may come back, **and the switch starts off**. The
kernel half is built (`kernel-split`; `DESIGN.md` §18 and the kernel spec's decisions). This section
was written when there was no Solidity compiler on the server and the contract could not be
written; `solc 0.8.24` is installed now, and **`contracts/FhloDeposit.sol` is written, compiles with
no warnings and passes 28 unit tests in an in-memory EVM** (`tools/deposit-test.mjs`,
`proof/deposit-contract-20261213.txt`). It has still never been deployed, and the re-deposit switch
is still off. What follows is what it had to do, and every line of it is now a test.

`FhloDeposit.sol`, as the kernel assumes it:

- **`deposit(address from, uint256 amount, bytes32 id, uint256 deadline, uint8 v, bytes32 r, bytes32 s)`**
  takes the FHLO only under a permit escrow signed: EIP-712, domain `EIP712("Fhloston Withdrawal","1")`
  on the same chain and this contract, type
  `Deposit(address from,uint256 amount,bytes32 id,uint256 deadline)`, typehash
  `0x53a81b73461e9198c30bdaab672e4bb7ffcffd1cb1c11d3f6c470038de3d6d15`. It must revert unless
  `ECDSA.recover` gives the immutable `signer`, unless `msg.sender == from`, unless
  `block.timestamp <= deadline`, and unless `depositBlock[id] == 0`. **With no valid permit the
  tokens never move**, which is the whole gate: the kernel cannot be made to credit what the
  contract would not take.
- **`depositBlock[id] = block.number`** on success, and
  **`confirms(bytes32 id) view returns (uint256)`** = `0` if that id was never deposited, else
  `block.number - depositBlock[id] + 1`. One read answers both questions, and escrow credits only
  on an answer of at least `min-confirms` (12 by default). A number it cannot read is not an answer,
  and no answer credits nothing.
- **No `receive()`, no `fallback()`, and no crediting of bare ERC-20 transfers.** A stray transfer
  into the contract is not a deposit: it has no id, so the ledger has nothing to credit and nobody
  to credit it to. It must be recoverable only by a sweep that cannot touch permitted balances, and
  that sweep is a decision for Mike and counsel, not a kernel rule.
- **It never pays anything out.** Withdrawal is `FhloWithdrawal.sol`'s business. A contract that
  both takes and pays is a contract that can be made to buy FHLO back (rule 22).

For counsel, beside the withdrawal questions above: a re-deposit takes custody of a token the
public holds, so **whether taking it back is a redemption, a purchase, or a deposit of client
property is a legal question before it is a technical one.** The kernel's answer today, after
Mike's second order of 13 December, is this: a confirmed re-deposit **credits in full, whatever its
size**, and the only structural limit left is that escrow can credit no more than all the FHLO it
has ever paid out -- so it credits only FHLO it issued itself, and nothing is minted. There is no
hold and no human release any more; the hold stood for three hours and was replaced by a **flag**.
When one ship's re-deposits inside a rolling 24 hours, valued at the last auction clearing price,
reach **$9,998**, the ledger writes a flagged entry with its own receipt, files a notice and says
so in the log. **It refuses nothing and returns nothing**, and no dollar is ever paid: the price is
used only to decide whether the line is written down. The switch is off until someone decides, and
escrow never buys FHLO back.

## The guard rails on a permit (13 December 2026)

Mike's twelve conditions on the withdrawal permit are audited one by one in
`permit-points-audit.md`. The three that counsel should see, because they are about who may do what
rather than about bytes:

- **Two independent providers must agree.** Every read of the chain -- was this permit paid, is this
  deposit buried deep enough, what does this custody wallet hold -- goes out to two different
  providers, and nothing moves unless both return the same word. One provider, or the same provider
  twice, means **no read goes out at all**, and a disagreement leaves a notice and moves nothing.
  So no single node operator can make the ledger believe anything.
- **Caps and a pause, on a key that is not the signer's.** A withdrawal may be refused for being
  above a per-permit or daily cap (no lifetime cap since 27 December 2026), and all withdrawals may be paused. Once a **switch
  key** is set, every plain setter is refused and only a message signed by that key -- naming the
  switch, the position and an expiry -- flips anything, and each flip leaves a receipt in the vault.
  Setting the key is the last decision anybody makes unsigned, and it is deliberately one-way in
  practice: whoever holds the signer cannot change the switches, and whoever holds the switch key
  cannot sign a permit.
- **The ledger audits itself against the chain.** `%reconcile` asks the FHLO token what a custody
  wallet holds; if the chain disagrees with the books, the chain wins, the correction is recorded
  with a notice, Mike is told, and if custody is no longer covered **the ledger freezes and will not
  resume until it is**. An encrypted off-site backup of the whole ledger exists with a restore that
  has been tested byte for byte, and it carries no signing key.
