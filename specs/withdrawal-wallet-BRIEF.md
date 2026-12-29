# Brief for Claude Chat: Fhloston Withdrawal Wallet Spec
Mike Forbes, Head Monkey, Fhloston Paradise. Written Dec 7, 2026, 11:20 PM PT.
(Saved by the quarterback 2026-12-08. This is the BRIEF, not the spec: the build waits for the spec.)

## The Ask
Write a short spec for Fhloston Paradise's own withdrawal wallet and mechanism: how cover charges that Fhloston Paradise earns leave the FHLO escrow and reach a wallet the Fhloston Paradise LLC controls. The server found no written spec, so it parked the build. Return a spec a Claude Code worker can build from on fake ships and Sepolia, with open questions listed for Mike as yes/no.

## Mike's Decisions (His Words, Newest First)
- Dec 7, 2:03 PM: "We will do the withdrawal. We will need to give Fhloston its own withdrawal wallet and mechanism." This replaces the Dec 6 rule that cover charges go back to the auction pool.
- Dec 7, 2:01 PM: "Fhloston hosting fees need to be able to be withdrawn from the Star wallet and then listed on exchanges or sold privately." (He considered redemption from the auction wallet at a floating rate and chose withdrawal.)
- Dec 7, 1:50 PM: "Fhloston Paradise collects a hosting fee. It is also held by a separate LLC from the star... Fhloston needs a way to convert FHLO into stablecoins or dollars."
- Dec 7: Escrow lives in its own repo, fhlo-escrow: "I want the division between the minting star and Fhloston Paradise to begin here." One ledger on the star; Fhloston keeps its own Vault and record-keeping.
- Dec 6: "We need absolute accounting. Not 1 chip can be lost, or unaccounted for, or untraceable so long as it stays within the system." The cover charge needs its own label.
- Dec 6: Tokens stay in escrow as internal-ledger entries until withdrawn out of the system. Withdrawals are in FHLO only. Stablecoins never enter escrow.
- Dec 4: Withdrawal gas "always be paid by the person withdrawing. Fhloston is not to incur any cost for a transaction initiated by a human."

## What Already Exists (On Paper, Not Deployed)
- Player withdrawals: FhloWithdrawal.sol, an EIP-712 vault that pays FHLO only against a permit signed by the escrow's withdrawal signer. The withdrawer submits the permit and pays gas; each permit id pays once and expires at a deadline. permit_check.py verifies the same signature off chain.
- Escrow agents: %fhlo-escrow, %fhlo-slot, %fhlo-airdrop, %fhlo-auction, %fhlo-collect in the fhlo-escrow repo.
- The new piece is the host side: Fhloston Paradise's cover-charge balance, labelled as its own account, withdrawn to an LLC wallet.

## Questions the Spec Should Answer
1. Is the Fhloston Paradise account just a labelled escrow balance that uses the same permit path as players, or a separate mechanism?
2. Which ship requests the withdrawal (~sampel-binzod as host?), and who signs the permit?
3. Which wallet receives it, and how is it set and changed safely?
4. How is every cover-charge chip traced from table to withdrawal, so the accounting stays absolute?
5. Who pays gas (per Dec 4, the requester)?

## Firm Limits
- Words: "gaming" not gambling, "tokens" not currency, "cover charge" not rake or fee.
- Fake ships and Sepolia only. No mainnet and no real-money withdrawal until counsel signs off.
- Fhloston Poker is locked for the Tue Dec 8 SCCG demo; this touches only fhlo-escrow.
- The minting star and Fhloston Paradise are separate LLCs; keep their books separate.

## Return
A spec under two pages: data shapes, pokes, the permit flow for the host account, the proof plan on fake ships, and a yes/no list of open decisions for Mike.
