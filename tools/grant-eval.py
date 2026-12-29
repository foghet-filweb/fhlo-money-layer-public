#!/usr/bin/env python3
"""tools/grant-eval.py: red-team finding 17 (18 December 2026) with `urbit eval` -- no pier, no ship.

Finding 17: "%grant has no planet poke; add it."  Rule 13 lets a planet grant to its OWN moon out of
its own escrow balance, but a %grant could only be relayed by an agent holding the %grant role, so a
planet could not give its own moon anything by itself.  ++own-act in lib/fhlo-escrow now names the
actions a ship may send for itself, past the allow-list and with no role, and a %grant is one of them
ONLY when the planet it names is the ship poking.  The app's two gates (++on-poke's allow-list and
++act's role check) both call ++own-act, so judging the arm judges both.  The %grant arm's own checks
(planet, its own moon, non-zero, once per id) are unchanged and still apply to every grant.

    python3 -I tools/grant-eval.py

Needs under 100 MB and does not take the fake-ship lock.  It judges the arm, not the agent; a
two-ship run (a planet poking a ledger on another ship) is still owed.
"""
import os, re, subprocess, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import importlib
hc = importlib.import_module("hoon-check")

CHECKS = '''
=/  t  |=([name=tape ok=?] ^-(tape ?:(ok "PASS  {name}" "FAIL  {name}")))
=/  planet  ~sampel-palnet
=/  other   ~sampel-marsev
=/  moon    ~dozbud-sampel-palnet
=/  agent   ~nec
=/  g=action  [%grant 'g1' planet moon 5]
=/  out=wall
  :~  (t "a planet's own grant to its own moon goes past the allow-list" (own-act planet g))
      (t "another planet cannot send it for that planet" !(own-act other g))
      (t "nor can the moon it would pay" !(own-act moon g))
      (t "nor an agent without the role (it still needs %grant)" !(own-act agent g))
      (t "a planet cannot grant out of another planet's balance" !(own-act planet [%grant 'g1' other moon 5]))
      (t "the three older own-pokes are unchanged: %move-in" (own-act other [%move-in %demo planet 0]))
      (t "  %withdraw-cancel" (own-act other [%withdraw-cancel 'w1']))
      (t "  %confirm" (own-act other [%confirm %demo 'n1']))
      (t "a role action stays a role action: %transfer" !(own-act planet [%transfer 'x' %demo planet other 1 ~ %good]))
      (t "  %top-up" !(own-act planet [%top-up 0x1 0x2 3]))
      (t "each planet its own id space: two planets, two keys" !=((grant-key planet 'g1') (grant-key other 'g1')))
      (t "  the key names the planet, path-safe ('.')" =('~sampel-palnet.g1' (grant-key planet 'g1')))
      (t "  a planet's used id blocks that planet" (grant-used (silt ~[[%grant (grant-key planet 'g1')]]) planet 'g1'))
      (t "  and NOT another planet" !(grant-used (silt ~[[%grant (grant-key planet 'g1')]]) other 'g1'))
      (t "  nor another id of the same planet" !(grant-used (silt ~[[%grant (grant-key planet 'g1')]]) planet 'g2'))
      (t "  a pre-change bare id blocks every planet (no replay)" &((grant-used (silt ~[[%grant 'g1']]) planet 'g1') (grant-used (silt ~[[%grant 'g1']]) other 'g1')))
      (t "  another kind's key with the same text is not a grant" !(grant-used (silt ~[[%claim-airdrop 'g1']]) planet 'g1'))
      (t "  an empty ledger has used nothing" !(grant-used ~ planet 'g1'))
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
