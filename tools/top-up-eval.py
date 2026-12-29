#!/usr/bin/env python3
"""tools/top-up-eval.py: red-team findings 12 and 18 (18 December 2026) with `urbit eval` -- no pier, no ship.

Finding 12: the re-deposit shared the withdrawal vault's address and EIP-712 name.  It now has its
own name ("Fhloston Deposit") and its own `deposit-contract`; no two of the vault, the re-deposit
contract and the top-up contract may share an address (++contracts-why).

Finding 18: %top-up credited on the role holder's word.  Top-ups now take the re-deposit's road,
proven on a fake ship by ted/deposit-credit-proof: a TopUp permit ("Fhloston Top-Up") for a wallet
linked to that ship, contracts/FhloTopUp.sol, and a credit only on confirms(id) >= min-confirms from
both nodes (++deposit-verdict, reused).  The old word survives only in a sandbox with no top-up
contract (++word-top-up-why).

The digests and separators are pinned to what ethers.js computes for the same fields (chain
11155111, deposit contract 0xbeef, top-up contract 0xcafe, from 0xabc001, 40 FHLO, id "dd",
deadline 1900000000) -- the same values contracts/*.sol compute (tools/deposit-test.mjs).

    python3 -I tools/top-up-eval.py

Needs under 100 MB and does not take the fake-ship lock.
"""
import os, re, subprocess, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import importlib
hc = importlib.import_module("hoon-check")

CHECKS = '''
=/  t  |=([name=tape ok=?] ^-(tape ?:(ok "PASS  {name}" "FAIL  {name}")))
=/  p1  ~sampel-palnet
=/  p2  ~sampel-marsev
=/  ch  11.155.111
=/  amt  (mul 40 (pow 10 18))
=/  from  `@ux`0xab.c001
=/  hid  (permit-id 'dd')
=/  dl  1.900.000.000
=/  key  `@ux`0x0
=/  tp  (sign-top-up key ch 0xcafe from amt 'dd' dl)
=/  out=wall
  :~  (t "finding 12: the re-deposit domain is its own name, as ethers computes it" =((domain-separator-in deposit-name ch 0xbeef) 0xad62.284e.150e.d723.45b7.9b8c.75a6.f719.c142.77e0.d998.9d96.787f.82c5.c49b.0646))
      (t "  and a deposit digest is what a wallet signs for FhloDeposit" =((deposit-digest ch 0xbeef from amt hid dl) 0xac2.2d6d.24a7.41c4.d8ea.42d6.c37b.8659.433a.7258.3a8a.0eb4.f048.c9fb.c42a.edb4))
      (t "  and no longer the digest under the vault's name" !=((deposit-digest ch 0xbeef from amt hid dl) (digest-of deposit-typehash ch 0xbeef from amt hid dl)))
      (t "  the vault's own digest is unchanged" =((permit-digest ch 0xbeef from amt hid dl) (digest-in withdrawal-name withdraw-typehash ch 0xbeef from amt hid dl)))
      (t "finding 18: the TopUp typehash" =(top-up-typehash 0xf8c7.6da7.9bca.4bcc.fc44.603c.d344.b869.6d73.16ab.b66c.42fc.7c3c.f485.484d.b641))
      (t "  the top-up domain, as ethers computes it" =((domain-separator-in top-up-name ch 0xcafe) 0xe17c.83d1.38b8.6524.4974.377f.c6ef.bd51.b22b.0d43.3392.ced5.cdc3.9509.8efa.3b56))
      (t "  a top-up digest is what a wallet signs for FhloTopUp" =((top-up-digest ch 0xcafe from amt hid dl) 0xc5b9.1679.7c4f.afc8.7992.17a0.7766.7129.df28.90a2.229e.6c6c.45ac.c331.d221.ad5b))
      (t "  a top-up digest is never a deposit digest, same fields" !=((top-up-digest ch 0xcafe from amt hid dl) (deposit-digest ch 0xcafe from amt hid dl)))
      (t "  a signed top-up permit recovers to the signer" =((deposit-signer tp) `(key-address key)))
      (t "  and names the wallet, the amount and keccak of the id" &(=(from.tp from) =(amt.tp amt) =(id.tp hid)))
      (t "top-up-why: off signs nothing" ?=(^ (top-up-why | p1 amt from `p1 ch 0xcafe)))
      (t "  on, a wallet linked to that ship: signed" =(~ (top-up-why & p1 amt from `p1 ch 0xcafe)))
      (t "  a wallet linked to no ship: refused" ?=(^ (top-up-why & p1 amt from ~ ch 0xcafe)))
      (t "  another ship's wallet: refused" ?=(^ (top-up-why & p1 amt from `p2 ch 0xcafe)))
      (t "  zero amount: refused" ?=(^ (top-up-why & p1 0 from `p1 ch 0xcafe)))
      (t "  the zero wallet: refused" ?=(^ (top-up-why & p1 amt 0x0 `p1 ch 0xcafe)))
      (t "  no chain id: refused" ?=(^ (top-up-why & p1 amt from `p1 0 0xcafe)))
      (t "  no top-up contract: refused" ?=(^ (top-up-why & p1 amt from `p1 ch 0x0)))
      (t "the old word: a sandbox with no top-up contract only" =(~ (word-top-up-why & 0x0)))
      (t "  a sandbox WITH a top-up contract refuses it" ?=(^ (word-top-up-why & 0xcafe)))
      (t "  a live ledger refuses it, contract or none" &(?=(^ (word-top-up-why | 0x0)) ?=(^ (word-top-up-why | 0xcafe))))
      (t "contracts-why: three addresses, fine" =(~ (contracts-why 0x1 0x2 0x3)))
      (t "  unset ones never clash" =(~ (contracts-why 0x1 0x0 0x0)))
      (t "  re-deposit = vault: refused" ?=(^ (contracts-why 0x1 0x1 0x3)))
      (t "  top-up = vault: refused" ?=(^ (contracts-why 0x1 0x2 0x1)))
      (t "  top-up = re-deposit: refused" ?=(^ (contracts-why 0x1 0x2 0x2)))
      (t "both new contract settings are guarded (switch-key signed)" &(?=(^ (setting-of [%set-deposit-contract 0x2])) ?=(^ (setting-of [%set-top-up-contract 0x3]))))
      (t "the verdict is the re-deposit's: 12 deep credits" =(%credit (deposit-verdict `12 12)))
      (t "  11 waits, 0 waits, no answer is nothing" &(=(%wait (deposit-verdict `11 12)) =(%wait (deposit-verdict `0 12)) =(%nothing (deposit-verdict ~ 12))))
      (t "rule 28: only kind %top-up mints, so the credit's kind may" =(~ (legs-why %top-up | ~[[~ [%player p1] 5]])))
      (t "  and a %top-up-request could not" ?=(^ (legs-why %top-up-request | ~[[~ [%player p1] 5]])))
      (t "the new actions are role actions, not own-pokes" &(!(own-act p1 [%top-up-request 'x' p1 1 0x1]) !(own-act p1 [%top-up-check 'x'])))
  ==
=.  out  (snoc out ?:((lien out |=(l=tape =("FAIL" (scag 4 l)))) "FAIL" "ALL PASS"))
(crip (zing (turn out |=(l=tape (weld l " | ")))))
'''


def main():
    prog = hc.build(("lib", "fhlo-escrow"))
    prog += ("\n=/  fhlo-sur  (~(got by fhlo-built) [%sur %fhlo-escrow])"
             "\n=/  fhlo-sub  (slop fhlo-top (slop fhlo-sur fhlo-zuse))"
             "\n=/  fhlo-chk  (slap fhlo-sub (fhlo-par " + hc.cord(CHECKS) + "))"
             "\n;;(@t q.fhlo-chk)\n")
    p = subprocess.run([hc.URBIT, "eval"], input=prog.encode(), capture_output=True)
    out = re.sub(r"\x1b\[[0-9;]*m", "", (p.stdout + p.stderr).decode(errors="replace"))
    m = re.search(r"'(.*)'", out, re.S)
    body = m.group(1).replace("\\'", "'") if m else out
    lines = [l.strip() for l in body.split("|") if l.strip()]
    for l in lines:
        print(l)
    if not lines:
        print(out[-3000:])
    return 1 if (p.returncode != 0 or not lines or any(l.startswith("FAIL") for l in lines)) else 0


if __name__ == "__main__":
    sys.exit(main())
