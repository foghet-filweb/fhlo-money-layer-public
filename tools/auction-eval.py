#!/usr/bin/env python3
"""tools/auction-eval.py: run lib/fhlo-auction's PURE arms with `urbit eval` -- no pier, no ship.

Every rule Mike has given the auction that does not need a chain, a key or a network lives in
lib/fhlo-auction as a pure arm, so it can be judged with nothing running: the banned-bidder
lookup (++bar-why, ++barred-text) and the live bid form's arithmetic (++most-to-pay, ++usd-text,
++most-text).  This builds that lib exactly as Clay's builder would -- reusing hoon-check.py's
own builder, so there is one implementation of it -- slaps a wall of named checks against it,
and prints PASS or FAIL for each.

    python3 -I tools/auction-eval.py

A fake ship needs 2,500 MB available to boot; this needs under 100 MB, and it does not take the
server-wide fake-ship lock, so it runs while another repo's rig holds it.  It is NOT a
substitute for the ship runs (-test /=fhlo=/tests, -fhlo!auction-lib-test, -fhlo!auction-proof):
it judges the arms, not the agent that calls them.
"""
import os, re, subprocess, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import importlib
hc = importlib.import_module("hoon-check")

CHECKS = '''
=/  t  |=([name=tape ok=?] ^-(tape ?:(ok "PASS  {name}" "FAIL  {name}")))
=/  mike  "This ship can't bid. It won an earlier lot and didn't pay."
=/  says  '0.050000 x 6,162 = 308.100000 USDC, the most you could pay (the winner pays the second-highest bid).'
=/  out=wall
  :~  ::  THE BANNED-BIDDER LIST
      (t "a ship the list does not hold may bid" =(~ (bar-why ~)))
      (t "a listed ship is refused" ?=(^ (bar-why `3)))
      (t "the refusal is Mike's words, exactly" =(`(unit tape)`[~ mike] (bar-why `3)))
      (t "++barred-text is those same words" =(mike barred-text))
      (t "the words do not name the auction" =((bar-why `1) (bar-why `99)))
      (t "nor any auction number at all" &(?=(~ (find "1" mike)) ?=(~ (find "9" mike))))
      (t "nor the list, nor its size" &(?=(~ (find "list" mike)) ?=(~ (find "ban" mike))))
      ::  RED-TEAM 15: THE BAR HOLDS THE WALLET TOO
      (t "an unlisted ship may link a free wallet" =(~ (link-bar-why ~ ~)))
      (t "an unlisted ship may link a wallet of an unlisted ship's" =(~ (link-bar-why ~ `~)))
      (t "a listed ship may not link again" =(`(unit tape)`[~ mike] (link-bar-why `3 ~)))
      (t "nor take another ship's wallet" =(`(unit tape)`[~ mike] (link-bar-why `3 `~)))
      (t "no ship may take a listed ship's wallet" =(`(unit tape)`[~ mike] (link-bar-why ~ ``7)))
      (t "and those words name no auction either" =((link-bar-why ~ ``1) (link-bar-why `99 ~)))
      ::  THE TIE-BREAK (rule 18; Mike, 13 December 2026), because the
      ::  sentence above ++clear claimed the opposite until 17 December
      (t "a tie goes to the HIGHER Azimuth point number" =(`[~nec 500.000.000] (clear ~[[~nec 500.000.000] [~zod 500.000.000]] reserve-price)))
      (t "and the order it was bid in does not matter" =(`[~nec 500.000.000] (clear ~[[~zod 500.000.000] [~nec 500.000.000]] reserve-price)))
      (t "a tie under the reserve is still no sale" =(~ (clear ~[[~nec 100.000.000] [~zod 100.000.000]] reserve-price)))
      ::  WHAT THE BID FORM SHOWS AS THE BIDDER TYPES
      (t "one lot is 6,162 tokens" =(6.162 lot-tokens))
      (t "0.05 a token x 6,162 is the reserve itself" =(reserve-price (most-to-pay 50.000)))
      (t "which is 308.100.000 base units" =(308.100.000 (most-to-pay 50.000)))
      (t "1 USDC a token is 6,162 USDC" =(6.162.000.000 (most-to-pay 1.000.000)))
      (t "a tenth of a cent is 6.162 USDC" =(6.162.000 (most-to-pay 1.000)))
      (t "nothing typed is nothing owed" =(0 (most-to-pay 0)))
      (t "the ceiling grows with the price" (gth (most-to-pay 50.001) (most-to-pay 50.000)))
      (t "base units print as USDC" =("308.100000" (usd-text 308.100.000)))
      (t "and pad to six places" =("0.050000" (usd-text 50.000)))
      (t "a bare unit is 0.000001" =("0.000001" (usd-text 1)))
      (t "nothing is 0.000000" =("0.000000" (usd-text 0)))
      (t "a whole dollar is 1.000000" =("1.000000" (usd-text 1.000.000)))
      (t "6,162 dollars print plain" =("6162.000000" (usd-text 6.162.000.000)))
      (t "the sentence the form prints" =(says (most-text 50.000)))
      (t "it says the most you could pay" ?=(^ (find "the most you could pay" (trip (most-text 50.000)))))
      (t "and that the winner pays the second-highest bid" ?=(^ (find "second-highest bid" (trip (most-text 50.000)))))
  ==
=.  out  (snoc out ?:((lien out |=(l=tape =("FAIL" (scag 4 l)))) "FAIL" "ALL PASS"))
(crip (zing (turn out |=(l=tape (weld l " | ")))))
'''


def main():
    prog = hc.build(("lib", "fhlo-auction"))
    prog += ("\n=/  fhlo-chk  (slap (slop fhlo-top fhlo-zuse) (fhlo-par " + hc.cord(CHECKS) + "))"
             "\n;;(@t q.fhlo-chk)\n")
    p = subprocess.run([hc.URBIT, "eval"], input=prog.encode(), capture_output=True)
    out = re.sub(r"\x1b\[[0-9;]*m", "", (p.stdout + p.stderr).decode(errors="replace"))
    # the product prints as one cord; an apostrophe in it comes back escaped
    m = re.search(r"'(.*)'", out, re.S)
    body = m.group(1).replace("\\'", "'") if m else out
    lines = [l.strip() for l in body.split("|") if l.strip()]
    for l in lines:
        print(l)
    bad = p.returncode != 0 or not lines or any(l.startswith("FAIL") for l in lines)
    if not lines:
        print(out[-2000:])
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
