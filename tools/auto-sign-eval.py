#!/usr/bin/env python3
"""tools/auto-sign-eval.py: permits that sign themselves, halts and own requests -- the REAL agent
in `urbit eval`, no pier, no ship (24 December 2026).

    python3 -I tools/auto-sign-eval.py        prints PASS/FAIL lines and ALL PASS

Every step below is a real poke or timer event given to app/fhlo-escrow, in order, on one ledger.
What each step answered (taken, refused and why, the timers it set, the messages it sent) is judged
at the end.  The signer key is a throwaway made for this file: it is on no chain.
"""
import os, re, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))

DRIVER = r"""
=/  bol
  |=  [src=ship now=@da]
  =/  b  *bowl:gall
  b(our ~zod, src src, now now)
=/  cards
  |=  [n=tape l=(list card:agent:gall)]
  ^-  wall
  %+  murn  l
  |=  c=card:agent:gall
  ^-  (unit tape)
  =/  d=*  c
  ?:  ?=([%pass [%sign ~] %arvo %b %wait @] d)
    `:(weld "WAIT " n " = " (scow %da +>+>+.d))
  ?:  ?=([%pass * %agent [@ %hood] %poke %helm-hi *] d)
    =/  h  ;;([%pass p=path %agent [who=@p %hood] %poke %helm-hi t=* m=@t] d)
    `:(weld "HI " n " = " (scow %p who.h) " " (trip m.h))
  ?:  ?=([%give %fact [[%notice @ ~] ~] %noun * @] d)
    =/  h  ;;([%give %fact [[%notice w=@ta ~] ~] %noun t=* m=@t] d)
    `:(weld "NOTICE " n " = " (trip w.h) " " (trip m.h))
  ?:  ?=([%pass * %agent [@ %chat] *] d)
    =/  h
      ;;  $:  %pass  p=path  %agent  [by=@p %chat]  %poke-as  %chat-dm-action-1  %noun  t=*
              who=@p  [id=@p at=@da]  %add
              [[[[%inline m=@t ~] ~] au=@p sent=@da] [%chat ~] ~ ~]  ~
          ==
      d
    ?.  &(=(by.h id.h) =(by.h au.h) =(at.h sent.h))  `(weld "DM " (weld n " = BAD"))
    `:(weld "DM " n " = " (scow %p who.h) " from " (scow %p by.h) " " (trip m.h))
  ~
=/  go
  |=  [a=agent:gall ops=(list [what=@t now=@da src=ship k=@tas w=path v=vase])]
  ^-  wall
  =|  out=wall
  |-  ^-  wall
  ?~  ops  (flop out)
  =/  b  (bol src.i.ops now.i.ops)
  =/  k  k.i.ops
  =/  n  (trip what.i.ops)
  ?:  =(%pk k)
    =/  r  (~(on-peek a b) w.i.ops)
    =/  t=tape
      ?~  r  "~"
      ?~  u.r  "~"
      (zing (wash [0 4.000] (sell q.u.u.r)))
    $(ops t.ops, out [:(weld "PEEK " n " = " t) out])
  =/  step
    |.  ^-  (quip card:agent:gall agent:gall)
    ?:  =(%ad k)  (~(on-poke a b) %fhlo-escrow-admin v.i.ops)
    ?:  =(%ac k)  (~(on-poke a b) %fhlo-escrow-action v.i.ops)
    ?:  =(%ld k)  (~(on-load a b) v.i.ops)
    (~(on-arvo a b) /sign `sign-arvo`[%behn %wake ~])
  ::  the one thing the agent asks its ship is whether Tlon is running:
  ::  it is, but for one day of these tests
  =/  sky  |=(^ ^-((unit (unit)) ``!=(now.i.ops (add ~2026.12.25 ~d7))))
  =/  r=toon  (mock [step [%9 2 %0 1]] sky)
  ?:  ?=(%1 -.r)  $(ops t.ops, out [:(weld "REFUSED " n " = blocked") out])
  ?:  ?=(%2 -.r)
    =/  t=tape  (zing ^-(wall (turn `tang`p.r |=(k=tank ^-(tape (weld ~(ram re k) " ; "))))))
    $(ops t.ops, out [:(weld "REFUSED " n " = " t) out])
  =/  y  !<((quip card:agent:gall agent:gall) [-:!>(*(quip card:agent:gall agent:gall)) p.r])
  $(ops t.ops, a +.y, out (weld (flop (cards n -.y)) [(weld "TAKEN " n) out]))
=/  t0  ~2026.12.25
=/  fh  |=(n=@ud (mul n (pow 10 18)))
=/  p1  ~sampel-palnet
=/  p2  ~sampel-marsev
=/  req  |=([id=@t who=ship n=@ud] `action`[%withdraw-request id who (fh n) ~ 0])
=/  one  |=(id=@t `(unit (set @t))``(silt `(list @t)`~[id]))
=/  s15
  =/  s  *state-15
  %_  s
    hold            ~d1
    paused          |
    sandbox         &
    signer-key      `0x1234.5678
    permit-chain    11.155.111
    permit-contract  0xbeef.0001
    withdrawals     (my ~[['old' [p1 (fh 5) t0 0xcafe]]])
  ==
^-  wall
%+  go  +:~(on-init ag (bol ~zod ~2026.12.1))
^-  (list [@t @da ship @tas path vase])
:~
"""

STEPS = []
def ad(n, t, a, src="~zod"): STEPS.append(f"['{n}' (add t0 {t}) {src} %ad / !>(`admin`{a})]")
def ac(n, t, a, src="~zod"): STEPS.append(f"['{n}' (add t0 {t}) {src} %ac / !>(`action`{a})]")
def pk(n, t, p): STEPS.append(f"['{n}' (add t0 {t}) ~zod %pk {p} !>(~)]")
def wk(n, t): STEPS.append(f"['{n}' (add t0 {t}) ~zod %wk / !>(~)]")
bal = lambda w: f"/x/balance/player/(scot %p {w})"
per = lambda i: f"/x/permit/'{i}'"

ad("roles", "~s0", "[%allow ~zod (silt `(list role)`~[%airdrop %top-up %withdrawal])]")
ad("domain", "~s0", "[%set-permit-domain 11.155.111 0xbeef.0001]")
ad("signer", "~s0", "[%set-withdrawal-signer `0x1234.5678]")
ad("links unsigned", "~s0", "[%set-link-sig |]")
ad("one key", "~s0", "[%set-withdraw-sig |]")
for p, w in (("p1", "0xcafe"), ("p2", "0xbabe")):
    ac(f"claim {p}", "~s0", f"[%claim-airdrop {p} &]")
    ac(f"link {p}", "~s0", f"[%link {w} {p} ~]")
ad("hold", "~s0", "[%set-hold ~d1]")
pk("p1 at first", "~s0", bal("p1"))
# a holder asks for its own; nobody without the role asks for another's
ac("a", "~s0", "(req 'a' p1 5)", "p1")
ac("a by a stranger", "~s0", "(req 'x' p1 5)", "p2")
ac("b", "~h1", "(req 'b' p1 5)", "p1")
ac("c", "~h2", "(req 'c' p1 5)", "p1")
wk("early wake", "~h23")
pk("a in the hold", "~h23", per("a"))
ac("halt by a stranger", "~h3", "[%withdraw-halt (one 'c') 'no']", "p1")
ac("halt unknown", "~h3", "[%withdraw-halt (one 'zz') 'no']")
ac("halt c", "~h3", "[%withdraw-halt (one 'c') 'looking into it']")
ac("halt c again", "~h3", "[%withdraw-halt (one 'c') 'no']")
wk("wake a", "~d1")
pk("a signed", "~d1", per("a")); pk("b not yet", "~d1", per("b"))
ac("halt a signed", "~d1", "[%withdraw-halt (one 'a') 'late']")
ac("issue a twice", "~d1", "[%withdraw-issue 'a']")
wk("wake b", "~d1.h1")
pk("b signed", "~d1.h1", per("b"))
wk("wake late", "~d1.h3")
pk("c while halted", "~d1.h3", per("c"))
ac("issue c halted", "~d1.h3", "[%withdraw-issue 'c']")
ac("confirm c halted", "~d1.h3", "[%withdraw-confirm 'c']")
ac("release by a stranger", "~d2", "[%withdraw-release (one 'c')]", "p1")
ac("release c", "~d2", "[%withdraw-release (one 'c')]")
wk("wake c", "~d2"); pk("c signed", "~d2", per("c"))
ac("release c again", "~d2", "[%withdraw-release (one 'c')]")
ac("halt all, none waiting", "~d2", "[%withdraw-halt ~ 'x']")
# a batch: three withdrawals, two ships, one message each
ac("d", "~d3", "(req 'd' p1 5)", "p1"); ac("e", "~d3", "(req 'e' p1 6)", "p1"); ac("f", "~d3", "(req 'f' p2 7)", "p2")
ac("half a batch", "~d3", "[%withdraw-halt `(silt `(list @t)`~['d' 'zz']) 'x']")
pk("none halted", "~d3", "/x/halts")
ac("halt all", "~d3", "[%withdraw-halt ~ 'everything']")
wk("wake all halted", "~d5")
pk("d halted", "~d5", per("d"))
pk("p1 before cancel", "~d5", bal("p1"))
ac("cancel d", "~d5", "[%withdraw-cancel 'd']", "p1")
pk("p1 after cancel", "~d5", bal("p1"))
ac("cancel a signed", "~d5", "[%withdraw-cancel 'a']", "p1")
ac("release all", "~d5", "[%withdraw-release ~]")
# the pause stops the timer, and lifting it starts the timer again
ad("pause", "~d5", "[%set-paused &]")
wk("wake paused", "~d5"); pk("e paused", "~d5", per("e"))
ad("unpause", "~d6", "[%set-paused |]")
wk("wake e f", "~d6"); pk("e signed", "~d6", per("e")); pk("f signed", "~d6", per("f"))
pk("waiting at the end", "~d6", "/x/waiting")
# a host with no Tlon: the halt stands, the dojo line goes, and no DM waits in gall
ac("g", "~d7", "(req 'g' p1 5)", "p1"); ac("halt g, no Tlon", "~d7", "[%withdraw-halt (one 'g') 'no Tlon']")
pk("g halted", "~d7", "/x/halts")
# no ship-to-ship move but a planet's to its moon, and no cover charge
ad("demo app", "~d6", "[%allow ~zod (silt `(list role)`~[[%app-agent %demo] %withdrawal])]")
ac("settle", "~d6", "[%app-settle %demo 's' ~[[p1 p2 5]] ~]")
# a ledger saved before this change wakes with its timer set, and signs what was waiting
STEPS.append("['load' (add t0 ~h1) ~zod %ld / !>(s15)]")
wk("wake old", "~d1"); pk("old signed", "~d1", per("old"))

p = subprocess.run([sys.executable, "-I", os.path.join(HERE, "ledger-eval.py")],
                   input=(DRIVER + "\n".join("  " + s for s in STEPS) + "\n==\n").encode(), capture_output=True)
if p.returncode:
    print(p.stderr.decode()[-3000:]); print("FAIL  the eval did not run"); sys.exit(1)
how, waits, his, dms, notes = {}, {}, {}, {}, {}
for l in p.stdout.decode().split("\n"):
    m = re.match(r"(TAKEN|REFUSED|PEEK|WAIT|HI|DM|NOTICE) (.*?)(?: = (.*))?$", l)
    if not m: continue
    k, n, t = m[1], m[2], m[3] or ""
    if k == "WAIT": waits.setdefault(n, []).append(t)
    elif k == "HI": his.setdefault(n, []).append(t)
    elif k == "DM": dms.setdefault(n, []).append(t)
    elif k == "NOTICE": notes.setdefault(n, []).append(t)
    else: how[n] = (k, t)
if "-v" in sys.argv: print(p.stdout.decode())
bad = 0
def ok(c, what, got=""):
    global bad
    if not c: bad += 1
    print(("PASS  " if c else "FAIL  ") + what + ("" if c else f"   got {got}"))
def taken(n, what): ok(how.get(n, ("",))[0] == "TAKEN", what, how.get(n))
def refused(n, frag, what): h = how.get(n, ("", "")); ok(h[0] == "REFUSED" and frag in h[1], what, h)
def signed(n, want, what): t = how.get(n, ("", ""))[1]; ok(bool(t) and (t != "~") == want, what, t[:200])
def wait(n, want, what): ok(waits.get(n, []) == want, what, waits.get(n))

for n in ("roles domain signer hold".split() + ["links unsigned", "one key", "claim p1", "link p1", "claim p2", "link p2"]):
    taken(n, "setup: " + n)
taken("a", "a holder asks for its own withdrawal, with no role")
refused("a by a stranger", "not on the allow-list", "and no other ship may ask for it")
wait("a", ["~2026.12.26"], "one timer is set, for the moment the hold runs out")
wait("b", [], "a later request sets no second timer")
signed("a in the hold", False, "no permit inside the hold")
wait("early wake", [], "a wake before the time does nothing")
refused("halt by a stranger", "not on the allow-list", "a ship without the role halts nothing, even its own")
refused("halt unknown", "no pending withdrawal", "an unknown id is refused")
taken("halt c", "a person halts one")
ok(len(his.get("halt c", [])) == 1 and his["halt c"][0] == "~sampel-palnet FHLO escrow: a person halted a withdrawal of yours for review. The balance is still yours.",
   "its ship gets one dojo line", his.get("halt c"))
ok(all(len(x.split(" ", 1)[1].encode()) <= 100 for l in his.values() for x in l), "short enough that Urbit prints it, not a hash", his)
ok(len(notes.get("halt c", [])) == 1 and "looking into it" in notes["halt c"][0], "and one tile notice, with the reason", notes)
refused("halt c again", "already halted", "a second halt is refused")
ok("halt c again" not in his, "and sends no second message")
same = lambda n: sorted(x.replace(" from ~zod ", " ", 1) for x in dms.get(n, [])) == sorted(notes.get(n, [])) != []
ok(same("halt c") and " from ~zod " in dms["halt c"][0], "and one Tlon DM from the host, saying the same", dms.get("halt c"))
ok("halted a withdrawal of yours for review" in dms.get("halt c", [""])[0], "that a withdrawal was halted for review", dms.get("halt c"))
ok("halt c again" not in dms, "a refused halt sends no DM")
signed("a signed", True, "at 24 hours the permit is signed with no poke")
signed("b not yet", False, "and the one asked an hour later still waits")
wait("wake a", ["~2026.12.26..01.00.00"], "the timer moves to the next one")
refused("halt a signed", "already has a permit", "a signed permit cannot be halted")
refused("issue a twice", "already has a permit", "nor signed twice")
signed("b signed", True, "the second is signed at its own time")
wait("wake b", [], "with only a halted one left, no timer runs")
signed("c while halted", False, "a halted one is not signed after its hold")
refused("issue c halted", "is halted", "nor by hand")
refused("confirm c halted", "is halted", "nor made final")
refused("release by a stranger", "not on the allow-list", "a ship without the role releases nothing")
taken("release c", "a person releases it")
wait("release c", ["~2026.12.27"], "a released one already due is signed at once")
signed("c signed", True, "and its permit is there")
refused("release c again", "not halted", "releasing what is not halted is refused")
refused("halt all, none waiting", "no withdrawal waiting", "a batch halt with nothing waiting is refused")
refused("half a batch", "no pending withdrawal", "a named batch is all or none")
ok(how.get("none halted", ("", "x"))[1] in ("~", "{}"), "so nothing was halted", how.get("none halted"))
taken("halt all", "a batch halt takes every waiting one")
h = his.get("halt all", [])
ok(len(h) == 2 and sorted(x.split()[0] for x in h) == ["~sampel-marsev", "~sampel-palnet"], "one message to each ship", h)
ok(any("2 withdrawals" in x for x in h), "naming both of the ship's", h)
ok(len(dms.get("halt all", [])) == 2 and same("halt all"), "and one DM to each ship, saying the same", dms.get("halt all"))
ok(set(dms) <= {"halt c", "halt all"}, "nothing but a halt sends a DM", list(dms))
signed("d halted", False, "none of them is signed")
taken("cancel d", "the holder cancels a halted one after its hold")
ok(how["p1 before cancel"][1] != how["p1 after cancel"][1], "and has the balance back", how.get("p1 after cancel"))
refused("cancel a signed", "no longer", "a signed one cannot be cancelled")
taken("release all", "a batch release")
wait("release all", ["~2026.12.30"], "what is overdue is asked for at once")
signed("e paused", False, "nothing is signed while paused")
wait("wake paused", [], "and no timer runs")
wait("unpause", ["~2026.12.31"], "lifting the pause starts it again")
signed("e signed", True, "one wake signs everything due"); signed("f signed", True, "for both ships")
ok(how["waiting at the end"][1].replace(" ", "") in ("[~~]", "~", "[~~~]"), "nothing is left waiting", how["waiting at the end"])
taken("halt g, no Tlon", "a halt on a host with no Tlon is taken")
ok("'g'" in how["g halted"][1] or "g" in how["g halted"][1].split(), "and stands", how["g halted"])
ok(len(his.get("halt g, no Tlon", [])) == 1 and "halt g, no Tlon" not in dms, "with the dojo line and no DM left waiting", dms.get("halt g, no Tlon"))
refused("settle", "only ship-to-ship transfer", "a settlement between ships is refused")
taken("load", "a state saved before this change loads")
wait("load", ["~2026.12.26"], "its waiting withdrawal gets a timer")
signed("old signed", True, "and its permit when the hold ends")
print("ALL PASS" if not bad else f"{bad} FAILED")
sys.exit(bool(bad))
