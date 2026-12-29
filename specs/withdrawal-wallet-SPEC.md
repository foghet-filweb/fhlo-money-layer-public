# SPEC: Fhloston Paradise withdrawal wallet (Mike, 2026-12-08; this is the spec, not a brief)

GOAL: cover charges become Fhloston Paradise's own escrow balance, withdrawable as FHLO to the LLC wallet. Replaces covers-to-Reserve.

1. Account [%paradise ~], cover charges only.
2. %slot-cover credits [%paradise ~], not Reserve; keep %cover-charge key per hand id; covers counts all.
3. Conservation: Reserve = genesis reserve minus lots sold. New: paradise balance + Paradise withdrawals = covers. Custody sums all accounts.
4. Settings paradise-host=(unit ship), paradise-wallet=(unit @ux); admin poke only; changes logged.
5. Poke [%paradise-withdraw id=@t amt=@ud], only from paradise-host: moves amt to %withdrawal-pending, signs the same EIP-712 permit with to = paradise-wallet (never from the poke). Confirm/void as for players.
6. No new contract; LLC submits permit, pays gas.

REFUSE (prove each): other ship; wallet unset; over balance; reused id; player on paradise or paradise on another account.

PROOF: covers land with hand id; partial withdraw + permit_check.py; confirm one, void an expired one (returns to paradise); conservation after each step; all refusals.

LIMITS: fake ships only, nothing on chain (Sepolia needs Mike's yes); nothing on livehost; poker locked; no fake ships 8:00-10:45 AM PT Dec 8; >=8 GB disk.

DEFAULTS (yes/no only if you disagree): livehost sole Paradise withdrawer; same contract and signer; old test covers stay in Reserve.

End with one DONE or PARKED line.

---
Quarterback's reading of item 3 (an interpretation, not a disagreement): "Paradise withdrawals" counts
the paradise amounts in %withdrawal-pending and the confirmed ones, so the identity holds at every
step. A void moves pending back to paradise.
