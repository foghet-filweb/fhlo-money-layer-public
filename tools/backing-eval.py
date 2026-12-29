#!/usr/bin/env python3
"""tools/backing-eval.py: is the airdrop backing nobody has claimed yet counted as owed?  -- the REAL agent in
`urbit eval`, no pier, no ship, no chain (27 December 2026).  DESIGN.md section 29, decision log entry 30.

    python3 -I tools/backing-eval.py       prints PASS/FAIL lines and ALL PASS   (-v: every step)

Each CASE is its own fresh ledger with the holdings of the real mint: 26,465,588,477,952 FHLO in W1 and
1,953,170,298 in the reserve contract, which the ledger reads as W2.  Four points have claimed 6,162 each and
nobody else has.  The two nodes are played here.  Amounts on the pretend chain are in BASE UNITS (10^-18 FHLO),
so a gap of one unit can be tested.  The signer key is a throwaway made for this file: it is on no chain.
"""
import os, re, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ONE = 10 ** 18
POOL, RES, SHARE = 26_465_588_477_952 * ONE, 1_953_170_298 * ONE, 6_162 * ONE
assert POOL == 2 ** 32 * SHARE

DRIVER = r"""
=/  bol
  |=  now=@da
  =/  b  *bowl:gall
  b(our ~zod, src ~zod, now now)
=/  hexd  |=(x=@ ^-(tape (weld "0x" (hex-nibbles:ad 64 `@ux`x))))
::  a pretend chain: what W1 and W2 hold, and whether the vault says it
::  has paid the one permit
=/  chain  ,[w1=@ud w2=@ud paid=?]
=/  word  |=(n=@ud ^-(@t (crip :(weld "\{\"jsonrpc\":\"2.0\",\"id\":1,\"result\":\"" (hexd n) "\"}"))))
=/  answer
  |=  [c=chain p=path]
  ^-  @t
  ?.  ?=([@ @ @ ~] p)  ''
  ?+  i.p  (word 0)
    %reconcile  (word ?:(=('w1' (slav %t i.t.p)) w1.c w2.c))
    %deposit    (word 12)
    %spent      (word ?:(paid.c 1 0))
  ==
=/  asks
  |=  l=(list card:agent:gall)
  ^-  (list path)
  %+  murn  l
  |=  c=card:agent:gall
  ^-  (unit path)
  =/  d=*  c
  ?.  ?=([%pass * %arvo %i %request *] d)  ~
  `;;(path +<.d)
=/  look
  |=  [a=agent:gall now=@da]
  ^-  tape
  =/  peek  |=(p=path =/(r (~(on-peek a (bol now)) p) ?~(r !! ?~(u.r !! q.q.u.u.r))))
  =/  s=STATE  ;;(STATE (peek /x/backup))
  =/  has  |=(k=account (~(gut by balances.s) k 0))
  =/  all  (roll ~(val by balances.s) add)
  ;:  weld
    ?~(halted.s "open" ?:(=('invariant failed: I2 solvency' why.u.halted.s) "FROZEN-I2" "FROZEN-OTHER"))
    " pool="     (a-co:co (has [%airdrop-pool ~]))
    " reserve="  (a-co:co (has [%reserve ~]))
    " owed="     (a-co:co (sub all (has [%withdrawn ~])))
    " w1="       (a-co:co w1.wallets.s)
    " w2="       (a-co:co w2.wallets.s)
    " notices="  (a-co:co (lent notices.s))
  ==
=/  go
  |=  [a=agent:gall ops=(list [what=@t now=@da k=@tas c=chain v=vase])]
  ^-  wall
  =|  out=wall
  |-  ^-  wall
  ?~  ops  (flop out)
  =/  b  (bol now.i.ops)
  =/  n  (trip what.i.ops)
  =/  step
    |.  ^-  (quip card:agent:gall agent:gall)
    ?:  =(%ad k.i.ops)  (~(on-poke a b) %fhlo-escrow-admin v.i.ops)
    (~(on-poke a b) %fhlo-escrow-action v.i.ops)
  =/  r=(each ~ tang)  (mule |.(=/(x (step) ~)))
  ?:  ?=(%| -.r)
    =/  t=tape  (zing ^-(wall (turn `tang`p.r |=(k=tank ^-(tape (weld ~(ram re k) " ; "))))))
    $(ops t.ops, out [:(weld "REFUSED " n " = " t) out])
  =/  y  (step)
  ::  every request is answered, and so is every request that answer made
  =/  todo  (asks -.y)
  =.  a  +.y
  |-  ^-  wall
  ?^  todo
    =/  z
      %+  ~(on-arvo a b)  i.todo
      ^-  sign-arvo
      :^  %iris  %http-response  %finished
      [[200 ~] `['application/json' (as-octs:mimes:html (answer c.i.ops i.todo))]]
    =/  more  (asks -.z)
    $(todo (weld t.todo more), a +.z)
  ^$(ops t.ops, out [:(weld "TAKEN " n " = " (look a now.i.ops)) out])
=/  t0  ~2026.12.27
=/  p1  ~sampel-palnet
=/  p2  ~sampel-marsev
=/  p3  ~marnec
=/  p4  ~sampel-marwes
=/  a0=agent:gall  +:~(on-init ag (bol ~2026.12.1))
"""
#  the ledger's own genesis figures are left alone (no %set-wallets): both wallets are read from the nodes
SETUP = [
    ("ad", "[%allow ~zod (silt `(list role)`~[%airdrop %top-up %withdrawal %deposit %auction %auction-pay])]"),
    ("ad", "[%set-permit-domain 11.155.111 0xbeef.0001]"), ("ad", "[%set-deposit-contract 0xbeef.0004]"),
    ("ad", "[%set-withdrawal-signer `0x1234.5678]"), ("ad", "[%set-link-sig |]"), ("ad", "[%set-withdraw-sig |]"),
    ("ad", "[%set-rpc 'http://one/']"), ("ad", "[%set-rpc-2 'http://two/']"), ("ad", "[%set-token 0xbeef.0002]"),
    ("ad", "[%set-hold `@dr`0]"), ("ad", "[%set-permit-window ~d7]"), ("ad", "[%set-confirms 12]"), ("ad", "[%set-deposit &]"),
]
CLAIMS = [("ac", "[%claim-airdrop p1 &]"), ("ac", "[%link 0xcafe p1 ~]"), ("ac", "[%claim-airdrop p2 &]"),
          ("ac", "[%claim-airdrop p3 &]"), ("ac", "[%claim-airdrop p4 |]")]     # p4 is on layer 2: set aside
dot = lambda n: f"{n:,}".replace(",", ".")
cases, order = {}, []
class Case:
    def __init__(s, name, claims=True):
        s.name, s.ops, s.t = name, [], 0
        cases[name] = s; order.append(name)
        for i, (k, v) in enumerate(SETUP + (CLAIMS if claims else [])): s.op(f"setup {i}", k, v)
        s.read("setup w2", slot="w2"); s.read("whole")
    def op(s, n, k, v, w1=POOL, w2=RES, paid=False):
        s.t += 60
        s.ops.append(f"['{s.name}/{n}' (add t0 (mul {dot(s.t)} ~s1)) %{k} [{dot(w1)} {dot(w2)} {'&' if paid else '|'}] "
                     f"!>(`{'admin' if k == 'ad' else 'action'}`{v})]")
    def read(s, n, slot="w1", **kw): s.op(n, "ad", f"[%reconcile %{slot} {'0xbeef.0001' if slot == 'w1' else '0xbeef.0005'}]", **kw)
    def ask(s, n): s.op("setup request", "ac", f"[%withdraw-request 'w' p1 {dot(n)} ~ 0]")

BIG, HUND, FORTY = 1_000_000 * ONE, 100 * ONE, 40 * ONE
CLAIMED = 4 * SHARE
# 1. thefts out of backing nobody has claimed
for n, w1, claims in (("million", POOL - BIG, True), ("unit", POOL - 1, True), ("half", POOL // 2, True),
                      ("claimed-left", CLAIMED, True), ("all", 0, True), ("no-claims", POOL - BIG, False)):
    c = Case(n, claims); c.read("theft", w1=w1)
# 2. the exact-permit exemption
c = Case("permit"); c.ask(HUND); c.read("paid", w1=POOL - HUND, paid=True); c.read("theft", w1=POOL - HUND - 1, paid=True)
c = Case("permit-big"); c.ask(HUND); c.read("theft", w1=POOL - HUND - BIG, paid=True)
c = Case("permit-unused"); c.ask(HUND); c.read("theft", w1=POOL - BIG)
# 3. a withdrawal booked out, and a re-deposit after it
def booked(n):
    c = Case(n); c.ask(HUND); c.op("setup book", "ac", "[%withdraw-confirm 'w']"); c.read("booked", w1=POOL - HUND); return c
c = booked("booked"); c.read("theft", w1=POOL - HUND - 1)
c = booked("back"); c.op("setup back", "ac", f"[%deposit-request 'd' p1 {dot(FORTY)} 0xcafe]")
c.op("credited", "ac", "[%deposit-check 'd']", w1=POOL - HUND + FORTY); c.read("theft", w1=POOL - HUND + FORTY - 1)
# 4. what IS surplus: tokens somebody sent in by mistake, and only those
c = Case("gift"); c.read("sent in", w1=POOL + HUND); c.read("gift gone", w1=POOL); c.read("theft", w1=POOL - 1)

def run():
    st = "state-" + str(max(int(x) for x in re.findall(r"^\+\$  state-(\d+)", open(os.path.join(HERE, "../desk/sur/fhlo-escrow.hoon")).read(), re.M)))
    prog = DRIVER.replace("STATE", st) + ";:  weld\n" + "".join(
        "  %+  go  a0\n  ^-  (list [@t @da @tas chain vase])\n  :~\n" + "\n".join("    " + o for o in cases[n].ops) + "\n  ==\n" for n in order) + "==\n"
    p = subprocess.run([sys.executable, "-I", os.path.join(HERE, "ledger-eval.py")], input=prog.encode(), capture_output=True)
    if p.returncode:
        print(p.stderr.decode()[-3000:]); print("FAIL  the eval did not run"); sys.exit(1)
    if "-v" in sys.argv: print(p.stdout.decode())
    return {m[2]: (m[1], m[3]) for m in re.finditer(r"^(TAKEN|REFUSED) (.*?) = (.*)$", p.stdout.decode(), re.M)}
got = run(); bad = 0
def is_(step, what, state="open", **want):
    global bad
    k, t = got.get(step, ("", "did not run")); f = dict(re.findall(r"(\w+)=(\S+)", t))
    ok = k == "TAKEN" and t.split(" ")[0] == state and all(f.get(a) == str(b) for a, b in want.items())
    bad += not ok; print(("PASS  " if ok else "FAIL  ") + what + ("" if ok else f"   got {k} {t}"))
ICE = "FROZEN-I2"
for s, (k, t) in got.items():
    if "/setup" in s and (k != "TAKEN" or not t.startswith("open")): bad += 1; print("FAIL  a step that sets a case up went wrong:", s, t)
print("-- 1. the backing nobody has claimed")
is_("million/whole", "four claims, the rest unclaimed: W1 holds the whole pool, and claimed + unclaimed + reserve is owed",
    pool=POOL - CLAIMED, reserve=RES, owed=POOL + RES, w1=POOL, w2=RES)
is_("million/theft", "1,000,000 FHLO stolen, 40 times everything claimed: FROZEN", ICE)
is_("unit/theft", "one base unit stolen: FROZEN", ICE)
is_("half/theft", "half of W1 stolen: FROZEN", ICE)
is_("claimed-left/theft", "all the unclaimed backing stolen, every claimed token still there: FROZEN", ICE)
is_("all/theft", "W1 emptied: FROZEN", ICE)
is_("no-claims/whole", "nobody has claimed at all: the whole pool is owed", pool=POOL, owed=POOL + RES, w1=POOL)
is_("no-claims/theft", "and 1,000,000 stolen: FROZEN", ICE)
print("-- 2. the exact-permit exemption")
is_("permit/paid", "low by exactly one paid permit: no freeze")
is_("permit/theft", "one base unit more than the paid permit: FROZEN", ICE)
is_("permit-big/theft", "1,000,000 stolen beside a paid permit: FROZEN", ICE)
is_("permit-unused/theft", "1,000,000 stolen beside a permit nobody used: FROZEN", ICE)
print("-- 3. withdrawals booked out, and re-deposits")
is_("booked/booked", "100 booked out: that much less is owed, no freeze", owed=POOL + RES - HUND, w1=POOL - HUND)
is_("booked/theft", "then one base unit stolen: FROZEN", ICE)
is_("back/credited", "40 of it put back: that much more is owed, no freeze", owed=POOL + RES - HUND + FORTY, w1=POOL - HUND + FORTY)
is_("back/theft", "then one base unit stolen: FROZEN", ICE)
print("-- 4. the only surplus there is")
is_("gift/sent in", "100 sent in by mistake: W1 holds 100 more than is owed", owed=POOL + RES, w1=POOL + HUND)
is_("gift/gift gone", "those 100 go: a notice, no freeze, and nothing owed is missing", owed=POOL + RES, w1=POOL, notices=4)
is_("gift/theft", "one base unit more: FROZEN", ICE)
print("ALL PASS" if not bad else f"{bad} FAILED")
sys.exit(bool(bad))
