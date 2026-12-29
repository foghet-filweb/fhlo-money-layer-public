# SPEC: the EIP-712 withdrawal permit (Mike, 2026-12-08, "Option A")
Written fresh from Mike's summary of the Dec 7 paper drafts (those drafts are not on the server).

Context: paradise-withdrawal (fhlo-escrow 43fb68e) stands as the ledger side. This job adds the permit.
Repo: /path/to/fhlo-escrow, NEW branch off paradise-withdrawal. Fake ships only; nothing on chain, livehost or poker.

1. contracts/FhloWithdrawal.sol: solidity 0.8.24, OpenZeppelin EIP712 + ECDSA + SafeERC20.
   - Domain EIP712("Fhloston Withdrawal","1").
   - Typehash Withdraw(address to,uint256 amount,bytes32 id,uint256 deadline).
   - Immutable token and signer; mapping used[id].
   - withdraw(to,amount,id,deadline,v,r,s): require block.timestamp<=deadline; require !used[id];
     recover the _hashTypedDataV4 digest == signer; mark used; safeTransfer; emit Withdrawn(id,to,amount).
   - Paper only: no deploy.
2. tools/permit_check.py: pure Python (secp256k1 + tools/keccak.py, tested against known vectors).
   Rebuilds that digest, ecrecovers (v 27/28 or 0/1, rejects high s), prints OK/BAD against the signer.
3. Job: the escrow signs Withdraw permits for player and %paradise-withdraw records.
   - permit_check.py says OK on every permit the proof makes, and BAD on a tampered amount, a wrong
     signer and a high s.
   - A void is refused before the deadline, and allowed after it passes with the permit unused.
4. Signer key: a throwaway test key made on the server, OUTSIDE every repo, never on a real ship.
   Where the real key lives stays Mike's decision: park only that line, not the job.

End with one DONE or PARKED line.
