# specs/ — the written half, copied here for the hand-off

These are copies of `/path/to/fhloston-specs/` on the server, taken 13 December 2026 so that the
written decisions live on GitHub beside the code they describe. The server copy is still the one
being edited; if the two differ, check the dates.

**`test-keys/` is deliberately absent, and must stay absent.** The server folder holds two real
private keys in plaintext — `withdrawal-signer.key` and a retired one, mode 600 in a mode 700
directory. They are test keys, but a key in a repository is a key anyone with the repository has, and
this repository already carries a published test vector in its unit tests for exactly that reason. Any
future sync of `/path/to/fhloston-specs/` must exclude `test-keys/`.

| file | what it is |
|---|---|
| `fhlo-kernel-spec.md` | Mike's thirty-one rules and every decision taken against them |
| `permit-SPEC.md` | the withdrawal permit, as first specified |
| `permit-points-audit.md` | the twelve permit conditions, each DONE / BUILT / PARKED with its evidence |
| `withdrawal-wallet-BRIEF.md`, `withdrawal-wallet-SPEC.md` | the wallet link, brief then spec |
| `withdrawal-metamask-shape.md` | the permit's shape in a wallet, the re-deposit contract, the guard rails |
| `locked-bids-spec.md` | sealed commit-reveal bidding in USDC — written only, nothing built |
| `snapshot-plan.md` | hourly encrypted off-site snapshots: planned, **not scheduled** |
