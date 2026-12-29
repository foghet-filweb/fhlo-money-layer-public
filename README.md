# FHLO Money Layer

## What FHLO Is

FHLO is a fixed-supply token used by Fhloston Paradise, a set of games on Urbit. This repository holds its money layer:

- **The ledger**, an Urbit agent (`%fhlo-escrow`, in `desk/`) that records what each ship is owed.
- **The vault**, an Ethereum contract (W1) that holds the tokens behind those balances and pays only against a signed permit.
- **The reserve and auction**, contracts that sell FHLO in lots of 6,162 through sealed bids.

Start with `docs/decisions/README.md`, which explains each choice and where to look hard. `DESIGN.md` has the detail.

## Test Network Only

Everything here runs on Sepolia and on throwaway ships. Nothing is on mainnet. The test tokens have no value.

## The Red Team Contracts

| Contract | Sepolia Address | Source |
| --- | --- | --- |
| FHLO token | `0x5aCdb885841de07219eBA829BF87e7B0EF888e3A` | [Sourcify, exact match](https://repo.sourcify.dev/11155111/0x5aCdb885841de07219eBA829BF87e7B0EF888e3A) |
| Reserve (`FhloReserve`) | `0xa84d9289c6471fA4aF1D88BAc92aC151bec25454` | [Sourcify, exact match](https://repo.sourcify.dev/11155111/0xa84d9289c6471fA4aF1D88BAc92aC151bec25454) |
| Auction (`FhloAuction`) | `0x1aF72f5473459956B39755C7523AD9D7C0791f95` | [Sourcify, exact match](https://repo.sourcify.dev/11155111/0x1aF72f5473459956B39755C7523AD9D7C0791f95) |
| Auction's withdrawal vault (`FhloWithdrawal`) | `0xA92b508AAcD4f1d129906146622506f5461110F3` | [Sourcify, exact match](https://repo.sourcify.dev/11155111/0xA92b508AAcD4f1d129906146622506f5461110F3) |
| Escrow withdrawal vault (`FhloWithdrawal`) | `0x77152f11c7B6A71fc543FecFD7cB3C0c13006461` | [Sourcify, exact match](https://repo.sourcify.dev/11155111/0x77152f11c7B6A71fc543FecFD7cB3C0c13006461) |
| Deposit contract (`FhloDeposit`) | `0x6eCA8bf8Db22F315f36a0d6d01B6a7a5C303576a` | [Sourcify, exact match](https://repo.sourcify.dev/11155111/0x6eCA8bf8Db22F315f36a0d6d01B6a7a5C303576a) |

**Two token addresses are in play.** The escrow withdrawal vault and the deposit contract hold an older stand-in token, `0xe53476897750226fC8a8F4BBb4fe8d6BE7509334`, not the FHLO token above. The source of that older token is not published.

The manager, extraction, LLC, signer and deployer wallets are our own test keys. Taking one of them is not a finding about the contracts.

## How to Report a Hole

Post it in the Red Team channel. **Anything that could lose money goes to Mike by direct message first**, not to the channel.

## Test Keys Are Left Out

This copy holds no private keys. Where a test needs one, the code has `0x0` or makes a random key. Put in a throwaway key of your own to run those tests. Expected signatures and addresses in them were made with our keys, so they will need remaking. Never use a key that holds anything real.

## Names and Paths Are Made Up

Ship names, server paths and host names in the notes and code are placeholders. A test that expects a particular ship number or sponsor may need adjusting.

## License

Apache License 2.0, in `LICENSE`. A file that carries its own license line keeps it.
