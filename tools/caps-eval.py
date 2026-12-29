#!/usr/bin/env python3
"""tools/caps-eval.py: no lifetime cap, and every other withdrawal limit is the minting star's own setting -- the REAL
agent in `urbit eval`, no pier, no ship, no chain (27 December 2026).  DESIGN.md section 32.

    python3 -I tools/caps-eval.py       prints PASS/FAIL lines and ALL PASS

It writes a state-%16 ledger with a lifetime cap set and already passed, brings it through ++on-load, and then
withdraws far more than that cap.  Then it tries to change each limit from ships that are not the minting star.
The switch key is a throwaway made for this file: it is on no chain.
"""
import os, re, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
SUR = open(os.path.join(HERE, "../desk/sur/fhlo-escrow.hoon")).read()
#  the %16 ledger, field by field from the one in hand, with the lifetime cap put back where it was
old = re.search(r"^\+\$  state-16\n(.*?)^  ==$", SUR, re.S | re.M)[1]
FIELDS = [f for f in re.findall(r"^      ([a-z0-9-]+)=", old, re.M)]
O16 = "[%16 " + " ".join("(fh 616.200)" if f == "cap-life" else f + ".s" for f in FIELDS) + "]"
PROG = r"""
=/  fh  |=(n=@ud (mul n (pow 10 18)))
=/  p1  ~sampel-palnet
=/  t0  ~2026.12.27
=/  lot  (fh 6.162)
=/  bol
  |=  [who=ship now=@da]
  =/  b  *bowl:gall
  b(our ~zod, src who, now now)
=/  peek
  |=  [a=agent:gall p=path]
  =/  r  (~(on-peek a (bol ~zod t0)) p)
  ?~(r !! ?~(u.r !! q.q.u.u.r))
=/  full  |=(a=agent:gall ;;(state-17 (peek a /x/backup)))
::  one poke: the agent after it, or the words it was refused with
=/  ad
  |=  [a=agent:gall who=ship now=@da v=admin]
  ^-  (each agent:gall tape)
  =/  r  (mule |.(+:(~(on-poke a (bol who now)) %fhlo-escrow-admin !>(v))))
  ?:  ?=(%& -.r)  r
  [%| (zing (turn `tang`p.r |=(k=tank ^-(tape ~(ram re k)))))]
=/  ac
  |=  [a=agent:gall now=@da v=action]
  ^-  (each agent:gall tape)
  =/  r  (mule |.(+:(~(on-poke a (bol ~zod now)) %fhlo-escrow-action !>(v))))
  ?:  ?=(%& -.r)  r
  [%| (zing (turn `tang`p.r |=(k=tank ^-(tape ~(ram re k)))))]
=/  must  |=(r=(each agent:gall tape) ^-(agent:gall ?:(?=(%& -.r) p.r ~|(p.r !!))))
=/  yes   |=(r=(each agent:gall tape) ?=(%& -.r))
=/  says  |=([r=(each agent:gall tape) w=tape] ?:(?=(%& -.r) | ?=(^ (find w p.r))))
=/  t  |=([n=tape f=?] ^-(tape (weld ?:(f "PASS  " "FAIL  ") n)))
=/  roles  (silt `(list role)`~[%airdrop %top-up %withdrawal %deposit %grant])
=/  a0=agent:gall
  =/  a=agent:gall  +:~(on-init ag (bol ~zod ~2026.12.1))
  =/  l=(list admin)
    :~  [%allow ~zod roles]  [%allow ~bus roles]
        [%set-link-sig |]  [%set-withdraw-sig |]  [%set-hold `@dr`0]
    ==
  |-  ^-  agent:gall
  ?~  l  (must (ac a t0 [%claim-airdrop p1 &]))
  $(l t.l, a (must (ad a ~zod t0 i.l)))
::  p1 holds two million and has already withdrawn 700,000 for good
=/  s=state-17
  =/  s  (full a0)
  =/  b  (need (apply-legs balances.s ~[[`[%airdrop-pool ~] [%player p1] (fh 2.000.000)]]))
  %_  s
    balances    b
    withdrew    (~(put by withdrew.s) p1 (fh 700.000))
    cap-permit  lot
    cap-day     (mul 10 lot)
  ==
=/  o=state-16  O16
=/  a1=agent:gall  +:(~(on-load a0 (bol ~zod t0)) !>(o))
=/  w  |=([a=agent:gall now=@da id=@ud n=@ud] (ac a now [%withdraw-request (scot %ud id) p1 n ~ 0]))
::  ten lots a day for eleven days: 677,820 FHLO, one permit's worth at a time
=/  many
  =/  i  0
  |-  ^-  (each agent:gall tape)
  ?:  =(110 i)  [%& a1]
  =/  r  $(i +(i))
  ?:  ?=(%| -.r)  r
  (w p.r (add t0 (mul (sub 109 i) ~h2.m25)) i lot)
=/  day1
  =/  i  0
  =/  a  a1
  |-  ^-  agent:gall
  ?:  =(10 i)  a
  $(i +(i), a (must (w a (add t0 i) i lot)))
::  every limit on a withdrawal, a new value for each, and what it reads as
=/  moon  `ship`(lsh [5 1] 7)
=/  vkey  0x0
=/  dl  (add (secs t0) 3.600)
=/  limits=(list [n=tape v=admin ok=$-(state-17 ?)])
  :~  ["the cap on one permit, and the cap on a day" [%set-caps 5 9] |=(s=state-17 =([5 9] [cap-permit.s cap-day.s]))]
      ["both caps off" [%set-caps 0 0] |=(s=state-17 =([0 0] [cap-permit.s cap-day.s]))]
      ["the hold" [%set-hold ~h3] |=(s=state-17 =(~h3 hold.s))]
      ["the reconcile brake" [%set-reconcile ~h2 ~h1] |=(s=state-17 =(~h2 reconcile-max.s))]
      ["how long a permit lives" [%set-permit-window ~d3] |=(s=state-17 =(~d3 permit-window.s))]
      ["the pause" [%set-paused &] |=(s=state-17 paused.s)]
      ["the wallet signature" [%set-withdraw-sig &] |=(s=state-17 withdraw-sig.s)]
  ==
::  the newest receipt: sent by the minting star, and it proves itself
=/  new-receipt
  |=  [a=agent:gall b=agent:gall n=@ud]
  =/  x  (full a)
  =/  y  (full b)
  =/  seqs  (gulf next-seq.x (dec next-seq.y))
  ?&  =(n (lent seqs))
      %+  levy  seqs
      |=  q=@ud
      =/  r  (get:((on @ud receipt) lth) vault.y q)
      ?~  r  |
      &(=(~zod src.u.r) (receipt-ok u.r ~))
  ==
=/  first=wall
  :~  "-- 1. a ledger that had a lifetime cap, brought forward"
      (t "it loads, and every figure and setting is as it was, the lifetime cap gone" =(s (full a1)))
      (t "700,000 withdrawn already, past the old cap of 616,200: the next withdrawal is taken" (yes (w a1 t0 1 lot)))
      (t "110 more, 677,820 FHLO at ten a day: all taken" (yes many))
      (t "and all of it is out of the ship's balance" ?:(?=(%| -.many) | =((sub (fh 2.006.162) (mul 110 lot)) (~(gut by balances:(full p.many)) [%player p1] 0))))
      "-- 2. the two caps that stay still work"
      (t "one base unit over the cap on one permit: refused" (says (w a1 t0 1 +(lot)) "one permit may be for at most"))
      (t "an eleventh in one day: refused" (says (w day1 (add t0 ~h1) 11 lot) "in a day"))
      (t "a day later: taken" (yes (w day1 (add t0 ~d1.m1) 11 lot)))
      (t "with both caps off, a million in one permit: taken" (yes (w (must (ad a1 ~zod t0 [%set-caps 0 0])) t0 1 (fh 1.000.000))))
      "-- 3. who may change a limit: the minting star, and a receipt each time"
  ==
=/  second=wall
  %-  zing
  %+  turn  limits
  |=  [n=tape v=admin ok=$-(state-17 ?)]
  ^-  wall
  =/  r  (ad a1 ~zod t0 v)
  :~  (t (weld n ": the minting star changes it") ?:(?=(%| -.r) | (ok (full p.r))))
      (t (weld n ": one receipt, and it proves itself") ?:(?=(%| -.r) | (new-receipt a1 p.r 1)))
      (t (weld n ": a stranger is refused") (says (ad a1 ~nec t0 v) "not on the allow-list"))
      (t (weld n ": a ship that holds every role is refused") (says (ad a1 ~bus t0 v) "admin is accepted only from ~zod"))
      (t (weld n ": the star's own moon is refused") (says (ad a1 moon t0 v) "not on the allow-list"))
  ==
=/  third=wall
  =/  k  (must (ad a1 ~zod t0 [%set-switch-key `(key-address vkey)]))
  =/  sg  `admin`[%signed [%set-caps 5 9] dl `(sign-setting vkey %set-caps "5/9" dl)]
  =/  r  (ad k ~zod t0 sg)
  :~  "-- 4. with a switch key set"
      (t "the star's poke alone changes no cap" (says (ad k ~zod t0 [%set-caps 5 9]) "guarded setting"))
      (t "the key's signature, sent by the star: changed" ?:(?=(%| -.r) | =([5 9] [cap-permit cap-day]:(full p.r))))
      (t "a receipt for the change and one for the signature" ?:(?=(%| -.r) | (new-receipt k p.r 2)))
      (t "the same signed setting sent by a ship with every role: refused" (says (ad k ~bus t0 sg) "admin is accepted only from ~zod"))
  ==
^-  wall
(zing `(list wall)`~[first second third])
"""
p = subprocess.run([sys.executable, "-I", os.path.join(HERE, "ledger-eval.py")], input=PROG.replace("O16", O16).encode(), capture_output=True)
out = p.stdout.decode()
if p.returncode or "PASS" not in out:
    print(p.stderr.decode()[-3000:]); print("FAIL  the eval did not run"); sys.exit(1)
print(out, end="")
bad = len(re.findall(r"^FAIL", out, re.M))
print("ALL PASS" if not bad and len(re.findall(r"^PASS", out, re.M)) == 47 else f"{bad} FAILED")
sys.exit(bool(bad))
