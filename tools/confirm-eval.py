#!/usr/bin/env python3
"""tools/confirm-eval.py: run the IN-APP CONFIRM (rule 45) with `urbit eval` -- no pier, no ship.

Rule 45, in Mike's words (16 December 2026): an app asks %escrow on the buyer's own ship to open a
Confirm panel owned by %escrow, not the app's own button; escrow accepts the spend only when
src.bowl is the paying ship; each request carries a single-use nonce and an expiry, so a replay or
a double charge is refused; and it is all-or-nothing -- a signed receipt returns or nothing moves.

Everything that decides any of that is a pure arm, so all of it can be judged with nothing running:
++ask-why and ++confirm-why in lib/fhlo-escrow (the panel's gates), ++purchase-why (rule 15's
vendor signature, which a confirm needs like any other purchase), ++apply-legs (all legs or none, moved into the lib
on 17 December so it can be judged here), and ++make-receipt / ++receipt-ok (the receipt that comes back).  The private
key below is a THROWAWAY made for this file: it is not on any chain and signs nothing but test
digests.

    python3 -I tools/confirm-eval.py

It reuses hoon-check.py's builder, needs under 100 MB, and does NOT take the server-wide
fake-ship lock, so it runs while another repo's rig holds it.  It judges the ARMS and the ledger's
all-or-nothing primitive; it does not run the agent, so the wiring (the role bypass, the panel
cards, the scry paths) still owes a fake-ship run.
"""
import os, re, subprocess, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import importlib
hc = importlib.import_module("hoon-check")

CHECKS = '''
=/  t  |=([name=tape ok=?] ^-(tape ?:(ok "PASS  {name}" "FAIL  {name}")))
::  the words of a refusal, or "" if there was none.  NOT ++need: a check
::  that crashes the run reports nothing at all, and a negative control
::  has to come back as a FAIL line, not as a bail.
=/  why  |=(u=(unit tape) ^-(tape ?~(u "" u.u)))
::  a throwaway key, made for this file and on no chain
=/  key  0x0
=/  adr  (key-address key)
=/  buyer   ~sampel-palnet
=/  vendor  ~sampel-marsev
=/  asker   ~nec                            ::  the app's listed agent
=/  moon    ~doznec-sampel-binzod
=/  app  %demo
=/  id   'inv-7'
=/  amt  100
=/  dig  (purchase-digest app id buyer vendor amt %good)
=/  sig  (sign-digest key dig)
=/  active=(map ship @ux)  (my ~[[vendor adr]])
::  the request as an app would send it: nonce good once, expiry at unix
::  2.000, the vendor's signature over the purchase, and the reserved
::  standing slot empty
=/  req=confirm-req  [app id buyer vendor amt %good 'n1' 2.000 `sig ~]
=/  open=confirm  [req ~2026.12.17 asker]
=/  words  (trip (confirm-text req ~2026.12.17 asker))
=/  bals=(map account @ud)
  (my ~[[[%app app buyer] 500] [[%app app vendor] 7]])
=/  good=leg  [`[%app app buyer] [%app app vendor] amt]
=/  short=leg  [`[%app app buyer] [%app app vendor] 501]
=/  landed  (apply-legs bals ~[good])
=/  both    (apply-legs bals ~[good short])
=/  pk  `@t`(rap 3 ~[app '/' id])
=/  rc  (make-receipt 42 ~2026.12.17 asker %confirm pk ~[good] `key)
::  red-team 16: two open panels, one dying at 1.000 and one at 2.000
=/  cm=(map @t confirm)
  (my ~[['a/n1' open] ['a/n2' open(expires.req 1.000)]])
::  red-team 16 (Mike 18 December): used codes kept only until expiry.
::  `used` is the code list just after req ('n1', expires 2.000) was
::  asked; ++live-nonces at the time of a replay says whether it is seen.
=/  used=(map @t @ud)  (my ~[['demo/n1' 2.000] ['demo/n0' 1.200]])
=/  seen-at  |=(now=@ud (~(has by (live-nonces used now)) 'demo/n1'))
=/  out=wall
  :~  ::  THE PANEL IS ESCROW'S, NOT THE APP'S
      (t "the panel says whose it is" ?=(^ (find "%fhlo-escrow'S, NOT THE APP'S" words)))
      (t "and that the app cannot press it" ?=(^ (find "the app cannot press it" words)))
      (t "it names the poke the ship must send" ?=(^ (find "[%confirm %demo 'n1']" words)))
      (t "it says doing nothing moves nothing" ?=(^ (find "no money moves" words)))
      ::  THE ASK
      (t "a clean request opens a panel" =(~ (ask-why req | | & 1.000)))
      (t "an app with no listed agent is refused" ?=(^ (ask-why req | | %.n 1.000)))
      (t "a confirm for nothing is refused" ?=(^ (ask-why req(amt 0) | | & 1.000)))
      (t "a nonce-less request is refused" ?=(^ (ask-why req(nonce '') | | & 1.000)))
      (t "an id-less request is refused" ?=(^ (ask-why req(id '') | | & 1.000)))
      (t "paying yourself is refused" ?=(^ (ask-why req(to buyer) | | & 1.000)))
      ::  RULE 12 AS AMENDED: the buyer may be a moon, the vendor may not
      (t "a moon may be asked to pay" =(~ (ask-why req(who moon) | | & 1.000)))
      (t "a moon may not be the vendor" ?=(^ (ask-why req(to moon) | | & 1.000)))
      ::  THE RESERVED SLOT (unbuilt, and refused by name)
      (t "a standing allowance is refused" ?=(^ (ask-why req(standing `[~h1 0 0]) | | & 1.000)))
      (t "and told it is a reserved slot" ?=(^ (find "RESERVED SLOT" (why (ask-why req(standing `[~h1 0 0]) | | & 1.000)))))
      (t "the slot is empty in an ordinary request" =(~ standing.req))
      ::  REPLAY
      (t "a nonce asked once is never asked again" ?=(^ (ask-why req & | & 1.000)))
      (t "the refusal says a nonce is good once" ?=(^ (find "good once" (why (ask-why req & | & 1.000)))))
      (t "a charge already paid cannot be asked again" ?=(^ (ask-why req | & & 1.000)))
      (t "a panel cannot be confirmed twice" ?=(^ (confirm-why buyer `open & 1.000)))
      ::  EXPIRY
      (t "a request that expires now cannot be opened" ?=(^ (ask-why req | | & 2.000)))
      (t "nor one that expired long ago" ?=(^ (ask-why req | | & 9.000)))
      (t "an expired panel refuses the confirm" ?=(^ (confirm-why buyer `open | 2.001)))
      (t "and says so, and that nothing moved" ?=(^ (find "nothing moved" (why (confirm-why buyer `open | 2.001)))))
      (t "the last second of a panel still counts" =(~ (confirm-why buyer `open | 2.000)))
      ::  SPOOFED SRC -- the whole of the authorization
      (t "the paying ship's own poke is accepted" =(~ (confirm-why buyer `open | 1.000)))
      (t "the vendor cannot confirm the purchase" ?=(^ (confirm-why vendor `open | 1.000)))
      (t "the app that asked cannot confirm it either" ?=(^ (confirm-why asker `open | 1.000)))
      (t "nor the host ship" ?=(^ (confirm-why ~zod `open | 1.000)))
      (t "the refusal names the ship that must send it" ?=(^ (find "~sampel-palnet itself" (why (confirm-why asker `open | 1.000)))))
      (t "a nonce with no panel confirms nothing" ?=(^ (confirm-why buyer ~ | 1.000)))
      ::  RULE 15: a confirm is a purchase, signed by the vendor
      (t "the vendor's signature is accepted" =(~ (purchase-why app id ~[[buyer vendor amt]] `sig %good active)))
      (t "an unsigned confirm is refused" ?=(^ (purchase-why app id ~[[buyer vendor amt]] ~ %good active)))
      (t "a signature for another amount is refused" ?=(^ (purchase-why app id ~[[buyer vendor 101]] `sig %good active)))
      (t "a signature for another id is refused" ?=(^ (purchase-why app 'inv-8' ~[[buyer vendor amt]] `sig %good active)))
      ::  ALL OR NOTHING
      (t "a leg the payer covers applies" ?=(^ landed))
      (t "the payer is debited exactly" =(400 (bal (need landed) [%app app buyer])))
      (t "the vendor is credited exactly" =(107 (bal (need landed) [%app app vendor])))
      (t "and not one chip is made or lost" =((total bals) (total (need landed))))
      (t "a leg the payer cannot cover moves NOTHING" =(~ (apply-legs bals ~[short])))
      (t "a short SECOND leg undoes the first" =(~ both))
      (t "and a short FIRST leg stops the second" =(~ (apply-legs bals ~[short good])))
      ::  THE RECEIPT THAT COMES BACK
      (t "the receipt proves itself" (receipt-ok rc `adr))
      (t "it is signed by the ledger's key" ?=(^ sig.rc))
      (t "its kind is the confirm" =(%confirm kind.rc))
      (t "it names the app" =(app app.rc))
      (t "and the app's own id" =(id id.rc))
      (t "it carries the legs that moved" =(~[good] legs.rc))
      (t "a receipt with the legs changed does not prove itself" !(receipt-ok rc(legs ~) `adr))
      (t "nor one signed by another key" !(receipt-ok rc `(key-address 0x2)))
      ::  RED-TEAM 16: AN EXPIRED PANEL IS PRUNED (the nonce never is)
      (t "a panel that has expired is pruned" =(~['a/n1'] ~(tap in ~(key by (live-confirms cm 1.500)))))
      (t "one that dies this very second is kept (expiry is inclusive)" =(2 ~(wyt by (live-confirms cm 1.000))))
      (t "a live panel is kept untouched" =(`open (~(get by (live-confirms cm 1.500)) 'a/n1')))
      (t "once every panel has expired, none is left" =(~ (live-confirms cm 2.001)))
      ::  RED-TEAM 16 AS MIKE DECIDED IT: CODES EXPIRE (18 December 2026)
      (t "a request may expire 30 minutes after it is asked" =(~ (ask-why req(expires 2.800) | | & 1.000)))
      (t "but not one second later: every code carries a SHORT expiry" ?=(^ (ask-why req(expires 2.801) | | & 1.000)))
      (t "and is told the limit" ?=(^ (find "within 30 minutes" (why (ask-why req(expires 2.801) | | & 1.000)))))
      (t "a used code is still kept the second before it expires" (seen-at 1.999))
      (t "and on its last second (inclusive)" (seen-at 2.000))
      (t "so a REPLAY inside its window is refused as used" ?=(^ (find "good once" (why (ask-why req (seen-at 1.500) | & 1.500)))))
      (t "  ...and on the window's last second" ?=(^ (ask-why req (seen-at 1.999) | & 1.999)))
      (t "past its expiry the used code is DROPPED" !(seen-at 2.001))
      (t "only the expired codes go; a live one stays" =(~['demo/n1'] ~(tap in ~(key by (live-nonces used 1.500)))))
      (t "and the list empties once every code has expired" =(~ (live-nonces used 2.001)))
      (t "an EXPIRED code is refused even though it is no longer listed" ?=(^ (ask-why req (seen-at 2.001) | & 2.001)))
      (t "  ...and told it has expired" ?=(^ (find "already expired" (why (ask-why req (seen-at 2.001) | & 2.001)))))
      (t "  ...a day later too" ?=(^ (ask-why req (seen-at 88.401) | & 88.401)))
      (t "an expired panel cannot be confirmed either" ?=(^ (confirm-why buyer `open | 2.001)))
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
