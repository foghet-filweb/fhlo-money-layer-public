# The FHLO mint, step by step

Written for the person who runs the real mint. It was rehearsed from end to end on Sepolia on 28 December 2026
(`proof/sepolia-mint-rehearsal-20261228.txt`, decision log entry 32). The steps are the same on mint day. The settings file
and the keys are different.

**The script runs on Sepolia only.** It stops on any other chain. Opening it to mainnet is one of the items below, and needs
Mike's go.

## Who takes part

| Part | Does | Can do afterwards |
| --- | --- | --- |
| The deployer | Runs the script and pays the gas | Nothing. It holds no FHLO and has no rights over any contract |
| Three LLC officers | Sign. Any two of them are enough | Press both pauses, and change the vault's permit signer after a 48-hour wait. They cannot take FHLO out of the vault or the reserve directly |
| The minting star | Its ledger signs withdrawal permits | Pays holders out of the vault |

**Take the second row seriously:** two officers together can add a permit signer of their own to the vault. After 48 hours that
signer could empty it. The wait is there so that others can see it coming.

## Before mint day

- [ ] **Mike picks the token version** (`mint` in the settings).
  - `single`: the token of branch `fhlo-mint-contract`. The whole supply goes to the officers' Safe, and two officers send it
    on. Rehearsed live.
  - `split`: the later token of decision entry 2. It goes straight into the vault and the reserve, and nobody holds it in
    between. Step 6 falls away. Rehearsed in simulation only.
- [ ] **Mike picks the vault version.** The rehearsal used version 2, because version 1 has no pause and no place for officers.
- [ ] **Mike confirms 2 of 3.** On 17 December the plan for the vault was 3 of 5.
- [ ] Outside review of the contracts, version 2 of the vault above all. The red team is looking at version 1.
- [ ] Counsel's review.
- [ ] Decide where the permit key lives. Whoever holds it can empty the vault.
- [ ] Decide on the Windfall address and whether it is a multisig. **It can never be changed.**
- [ ] Decide on the extraction wallet. **It can never be changed.** Nobody who holds the permit key should hold this one.
- [ ] The officers make their Safe themselves at app.safe.global, on hardware wallets, and try it out with a small payment.
  Put its address in `safe`. The Safe never needs to be made by the deployer.
- [ ] Teach the ledger version 2 of the vault. It cannot yet build the list of permits that a paused vault still pays. In
  the rehearsal the script built that list.
- [ ] Give the officers a pause button that works for a Safe. `web/pause.html` works for a single wallet only.
- [ ] Copy `mint/mainnet.template.json` and fill in every line. Two people check each address against its source.
- [ ] Open `tools/mint-run.mjs` to chain 1, in a commit of its own that a second person reads. Leave the drill closed.
- [ ] Simulate the filled-in settings on mainnet: `rehearse`, which sends nothing. Officers' keys are needed for that on
  Sepolia only, so the mainnet simulation has to stand in for their signatures. **This is not built.**
- [ ] Measure the gas on mainnet. On Sepolia the whole mint took 37.7 million. The vault alone took 15,362,965, close to
  Ethereum's limit of 16,777,216 for one transaction.
- [ ] Decide whether to publish the source (Sourcify, Etherscan). The rehearsal did not.

## Mint day

Each time: `node tools/mint-run.mjs SETTINGS live`. If it stops, run the same line again. It carries on where it was and sends
nothing twice. Stop at the first FAIL and do not go round it.

| # | Step | What must be true before going on |
| --- | --- | --- |
| 1 | **Preflight** | Both nodes are on the right chain. The contracts are the committed ones. All parties have different addresses. The deployer has enough gas and nothing waiting |
| 2 | **The Safe** | Its owners are the three officers and nobody else. Two must sign. It is the standard Safe 1.4.1, with no module and no guard |
| 3 | **Vault, reserve, auction** | All are deployed. No FHLO exists yet, so a mistake up to here costs only gas |
| 4 | **They point at each other** | The code on chain is the compiled code. The vault and the auction have the Safe as their pause. The Windfall, extraction, USDC and Azimuth addresses and the start date are right. **Two people read these lines aloud against the settings** |
| 5 | **The mint** | The supply is 26,467,541,648,250. The deployer has none. The token refuses every back-door call |
| 6 | **The officers send the money** | See below. Afterwards the reserve holds 1,953,170,298, the vault holds 26,465,588,477,952, and the Safe and the deployer hold nothing |
| 7 | **The ledger** | See below. It reads both balances from two nodes and is not frozen |

**Do not let the deployer's wallet send anything else during steps 2 to 5.** The contracts are told each other's addresses in
advance, and those depend on its transaction count. If it happens, the run stops. Start again with a new run name.

**The auction must open well after step 6.** The rehearsal left two hours. For the real mint, leave days.

### Step 6, for each officer

The script writes one request for each payment and stops. Each officer, on their own machine:

1. Runs `node tools/mint-sign.mjs REQUEST.json`. It says in words what the request does, and works out the hash.
2. Checks the amount, the token and the receiving address against the settings and the lines of step 4.
3. Signs the same data on their hardware wallet, checks that the wallet shows the same hash, and saves the signature as
   `REQUEST.<their address>.sig`: `{"signer": "0x...", "signature": "0x..."}`.

   *(In the rehearsal: `--key KEYFILE`. That works on Sepolia only.)*

Once two officers have signed each request, run the script again. The reserve is paid first, then the vault.

### Step 7, on the minting star

In the rehearsal the script did this with the ledger's real code, off-ship. On mint day it is typed into the minting star's dojo, one
line for each, as `:fhlo-escrow &fhlo-escrow-admin [...]`:

| Line | Value |
| --- | --- |
| `[%set-rpc '...']`, `[%set-rpc-2 '...']` | The two nodes |
| `[%set-token 0x...]` | The token |
| `[%set-permit-domain 1 0x...]` | The chain, and the vault |
| `[%set-auction-contract 0x...]` | The auction |
| `[%set-withdrawal-signer ...]` | The permit key. **Never put it in a file, a message or a log** |
| `[%reconcile %w2 0x...]` | The reserve. **Always first on a new ledger** |
| `[%reconcile %w1 0x...]` | The vault, once the reserve has been read |

Then read `/x/status`: it must not say halted. The 24-hour hold, the signed links and the signed requests are on by themselves. The
rehearsal shortened the hold to five minutes.

## After the mint

- [ ] Save the output as a file in `proof/`, with every address and transaction.
- [ ] Two people compare the addresses in the ledger with that file.
- [ ] Put the new auction address in `web/pause.html`, or in what replaces it.
- [ ] The officers do **not** try the pauses on the real contracts. A pause of the auction cancels every open lot and lasts at
  least 30 days. A pause of the vault lasts at least 48 hours.

## If something goes wrong

| When | What to do |
| --- | --- |
| Before step 5 | Leave the contracts where they are and start again. Nothing of value exists yet |
| After step 5, `single` | The supply is safe in the Safe. If a contract is wrong, deploy a new set and a new token, and announce which one is real |
| After step 6 | Money in the reserve and the vault cannot be called back. This is why step 4 is read aloud |

## What the rehearsal did not prove

- Hardware wallets, the Safe app, and three people on three machines. The three test keys were on one machine.
- Real USDC and the real Azimuth. Both were stand-ins on Sepolia.
- The ledger on a running ship. Its real code ran off-ship.
- The sale of a lot into this vault, the end of the vault's pause after 48 hours, the restart of the auction and the Windfall after
  100 years. These were simulated on the live contracts.
- The airdrop snapshot and the first claims by real ships.
- Mainnet gas.
