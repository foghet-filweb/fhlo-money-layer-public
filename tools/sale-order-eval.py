#!/usr/bin/env python3
"""tools/sale-order-eval.py: an honest lot sale never freezes the ledger, in whatever order the two readings come
in, and every theft still does -- the REAL agent in `urbit eval`, no pier, no ship, no chain (28 December 2026).
DESIGN.md section 33, decision log entry 33.

    python3 -I tools/sale-order-eval.py       prints PASS/FAIL lines and ALL PASS   (-v: every step)

Each CASE is its own fresh ledger with the holdings of the real mint and nothing to spare.  The two nodes are played
here.  A question waits in a queue until an %an step answers the ones about that wallet, so an answer can come late,
or show the chain as it was before a sale.  Amounts are in BASE UNITS (10^-18 FHLO).  The signer key is a throwaway
made for this file: it is on no chain.
"""
import os, re, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ONE = 10 ** 18
POOL, RES, L = 26_465_588_477_952 * ONE, 1_953_170_298 * ONE, 6_162 * ONE
DRIVER = r"""
=/  bol
  |=  now=@da
  =/  b  *bowl:gall
  b(our ~zod, src ~zod, now now)
=/  hexd  |=(x=@ ^-(tape (weld "0x" (hex-nibbles:ad 64 `@ux`x))))
::  what an answer says: a wallet's holding, whether a permit is paid, and
::  whether node two is down
=/  chain  ,[has=@ud paid=? down=?]
=/  word  |=(n=@ud ^-(@t (crip :(weld "\{\"jsonrpc\":\"2.0\",\"id\":1,\"result\":\"" (hexd n) "\"}"))))
::  what a question is about: %w1, %w2, or the name of its wire
=/  about
  |=  p=path
  ^-  @tas
  ?.  ?=([@ @ @ ~] p)  %none
  ?.  =(%reconcile i.p)  i.p
  ?:(=('w1' (slav %t i.t.p)) %w1 %w2)
=/  answer
  |=  [c=chain p=path]
  ^-  @t
  ?.  ?=([@ @ @ ~] p)  ''
  ?:  &(down.c =(%two i.t.t.p))  'bad gateway'
  ?+  i.p  (word 0)
    %reconcile  (word has.c)
    %top-up     (word 12)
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
=/  p1  ~sampel-palnet
=/  look
  |=  [a=agent:gall now=@da todo=(list path)]
  ^-  tape
  =/  peek  |=(p=path =/(r (~(on-peek a (bol now)) p) ?~(r !! ?~(u.r !! q.q.u.u.r))))
  =/  s=STATE  ;;(STATE (peek /x/backup))
  =/  o  |=(k=@tas (a-co:co (lent (skim todo |=(p=path =(k (about p)))))))
  ;:  weld
    ?~(halted.s "open" ?:(=('invariant failed: I2 solvency' why.u.halted.s) "FROZEN" "FROZEN-OTHER"))
    " w1="       (a-co:co w1.wallets.s)
    " w2="       (a-co:co w2.wallets.s)
    " waits="    ?:((~(has by answers.s) [%short %w2]) "1" "0")
    " asksw1="   (o %w1)
    " asksw2="   (o %w2)
    " asksp="    (o %spent)
    " permits="  (a-co:co ~(wyt by permits.s))
    " bal="      (a-co:co (~(gut by balances.s) [%player p1] 0))
  ==
=/  go
  |=  [a=agent:gall ops=(list [what=@t now=@da k=@tas c=chain only=@tas v=vase])]
  ^-  wall
  =|  out=wall
  =|  todo=(list path)
  |-  ^-  wall
  ?~  ops  (flop out)
  =/  b  (bol now.i.ops)
  =/  n  (trip what.i.ops)
  ?:  =(%an k.i.ops)
    =/  mine  (skim todo |=(p=path =(only.i.ops (about p))))
    =.  todo  (skip todo |=(p=path =(only.i.ops (about p))))
    |-  ^-  wall
    ?^  mine
      =/  z
        %+  ~(on-arvo a b)  i.mine
        ^-  sign-arvo
        :^  %iris  %http-response  %finished
        [[200 ~] `['application/json' (as-octs:mimes:html (answer c.i.ops i.mine))]]
      =/  more  (asks -.z)
      $(mine t.mine, a +.z, todo (weld todo more))
    ^$(ops t.ops, out [:(weld "TAKEN " n " = " (look a now.i.ops todo)) out])
  =/  step
    |.  ^-  (quip card:agent:gall agent:gall)
    ?:  =(%ad k.i.ops)  (~(on-poke a b) %fhlo-escrow-admin v.i.ops)
    ?:  =(%ac k.i.ops)  (~(on-poke a b) %fhlo-escrow-action v.i.ops)
    ?:  =(%wk k.i.ops)  (~(on-arvo a b) /sign `sign-arvo`[%behn %wake ~])
    (~(on-arvo a b) /tick `sign-arvo`[%behn %wake ~])
  =/  r=(each ~ tang)  (mule |.(=/(x (step) ~)))
  ?:  ?=(%| -.r)
    =/  t=tape  (zing ^-(wall (turn `tang`p.r |=(k=tank ^-(tape (weld ~(ram re k) " ; "))))))
    $(ops t.ops, out [:(weld "REFUSED " n " = " t) out])
  =/  y  (step)
  =/  more  (asks -.y)
  =.  todo  (weld todo more)
  $(ops t.ops, a +.y, out [:(weld "TAKEN " n " = " (look +.y now.i.ops todo)) out])
=/  t0  ~2026.12.28
=/  a0=agent:gall  +:~(on-init ag (bol ~2026.12.1))
"""
SETUP = [
    ("ad", "[%allow ~zod (silt `(list role)`~[%airdrop %top-up %withdrawal])]"),
    ("ad", "[%set-permit-domain 11.155.111 0xbeef.0001]"), ("ad", "[%set-top-up-contract 0xbeef.0003]"),
    ("ad", "[%set-withdrawal-signer `0x1234.5678]"), ("ad", "[%set-link-sig |]"), ("ad", "[%set-withdraw-sig |]"),
    ("ad", "[%set-rpc 'http://one/']"), ("ad", "[%set-rpc-2 'http://two/']"), ("ad", "[%set-token 0xbeef.0002]"),
    ("ad", "[%set-hold `@dr`0]"), ("ad", "[%set-permit-window ~d7]"), ("ad", "[%set-confirms 12]"), ("ad", "[%set-top-up &]"),
    ("ac", "[%claim-airdrop p1 &]"), ("ac", "[%link 0xcafe p1 ~]"),
]
dot = lambda n: f"{n:,}".replace(",", ".")
cases, order = {}, []
class Case:
    def __init__(s, name, w1=True):
        s.name, s.ops, s.t = name, [], 0
        cases[name] = s; order.append(name)
        for i, (k, v) in enumerate(SETUP): s.op(f"setup {i}", k, v)
        s.ask("setup ask w2", "w2"); s.an("setup w2", "w2", RES)
        if w1: s.ask("setup ask w1", "w1"); s.an("setup w1", "w1", POOL)
    def op(s, n, k, v="", has=0, paid=False, down=False, only="none", wait=10):
        s.t += wait
        v = f"!>(`{'admin' if k == 'ad' else 'action'}`{v})" if v else "!>(~)"
        s.ops.append(f"['{s.name}/{n}' (add t0 (mul {dot(s.t)} ~s1)) %{k} [{dot(has)} {'&' if paid else '|'} {'&' if down else '|'}] %{only} {v}]")
    def an(s, n, only, has=0, **kw): s.op(n, "an", only=only, has=has, **kw)
    def ask(s, n, slot): s.op(n, "ad", f"[%reconcile %{slot} {'0xbeef.0001' if slot == 'w1' else '0xbeef.0005'}]")
    def tick(s, n="hour", wait=10): s.op(n, "tk", wait=wait)                      # the ledger's own hourly check: asks about both
    def permit(s, n): s.op("setup permit", "ac", f"[%withdraw-request 'w' p1 {dot(n)} ~ 0]")

HUND, BIG = 100 * ONE, 1_000_000 * ONE
# 1. an honest sale, in every order
c = Case("sale"); c.tick(); c.an("w2", "w2", RES - L); c.an("old w1", "w1", POOL); c.an("new w1", "w1", POOL + L); c.an("w2 once more", "w2", RES - L)
c.tick("next hour", 3600); c.an("next w2", "w2", RES - L); c.an("next w1", "w1", POOL + L)
c = Case("quick"); c.tick(); c.an("w2", "w2", RES - L); c.an("w1", "w1", POOL + L)
c = Case("w1-first"); c.tick(); c.an("w1", "w1", POOL + L); c.an("w2", "w2", RES - L)
c = Case("early-w1"); c.tick(); c.an("w1", "w1", POOL); c.an("w2", "w2", RES - L); c.an("new w1", "w1", POOL + L)
c = Case("hand"); c.ask("ask w2", "w2"); c.an("w2", "w2", RES - L); c.an("w1", "w1", POOL + L)
c = Case("eight"); c.tick(); c.an("w2", "w2", RES - 8 * L); c.an("old w1", "w1", POOL + 5 * L); c.an("new w1", "w1", POOL + 8 * L)
c = Case("dust"); c.tick(); c.an("w2", "w2", RES + 1 - L); c.an("old w1", "w1", POOL); c.an("new w1", "w1", POOL + L)
c = Case("two-sales"); c.tick(); c.an("w2", "w2", RES - L); c.an("old w1", "w1", POOL); c.ask("ask w2", "w2"); c.an("w2 again", "w2", RES - 2 * L)
c.an("w1 of one sale", "w1", POOL + L); c.an("w1 of both", "w1", POOL + 2 * L)
# 2. thefts from the reserve
def robbed(n, w2, w1=POOL):
    c = Case(n); c.tick(); c.an("w2", "w2", w2); c.an("old w1", "w1", POOL); c.an("new w1", "w1", w1)
robbed("r-lot", RES - L); robbed("r-unit", RES - 1); robbed("r-million", RES - BIG); robbed("r-all", 0)
robbed("r-beside", RES - L - 1, POOL + L)
# 3. thefts from W1, with a sale going on
robbed("a-lot", RES - L, POOL + L - L); robbed("a-unit", RES - L, POOL + L - 1); robbed("a-million", RES - L, POOL + L - BIG)
c = Case("w-plain"); c.tick(); c.an("w1", "w1", POOL - 1)
c = Case("w-waiting"); c.tick(); c.an("w2", "w2", RES - L); c.an("old w1", "w1", POOL - 1)
c = Case("w-hidden"); c.tick(); c.an("w2", "w2", RES - L); c.an("old w1", "w1", POOL); c.an("new w1", "w1", POOL + 2 * L - L)
c.an("w2 once more", "w2", RES - 2 * L); c.an("last w1", "w1", POOL + L)
# 4. a sale beside a permit the vault has paid
for n, short in (("p-paid", 0), ("p-unit", 1)):
    c = Case(n); c.permit(HUND); c.tick(); c.an("w2", "w2", RES - L); c.an("old w1", "w1", POOL - HUND); c.an("vault", "spent", paid=True)
    c.an("new w1", "w1", POOL + L - HUND - short); c.an("vault again", "spent", paid=True)
c = Case("p-unused"); c.permit(L // 2); c.tick(); c.an("w2", "w2", RES - L); c.an("old w1", "w1", POOL); c.an("vault", "spent"); c.an("new w1", "w1", POOL); c.an("vault again", "spent")
# 5. nodes that cannot be read
c = Case("n-sale"); c.tick(); c.an("w2", "w2", RES - L); c.an("old w1", "w1", POOL, down=True); c.an("new w1", "w1", POOL + L, down=True)
c.tick("next hour", 3600); c.an("next w2", "w2", RES - L); c.an("next w1", "w1", POOL + L)
c = Case("n-theft"); c.tick(); c.an("w2", "w2", RES - L); c.an("old w1", "w1", POOL, down=True); c.an("new w1", "w1", POOL, down=True)
c.tick("next hour", 3600); c.an("next w2", "w2", RES - L); c.an("next w1", "w1", POOL, down=True); c.an("next w1 again", "w1", POOL, down=True)
c.tick("hour after", 3600); c.an("last w2", "w2", RES - L)
c = Case("n-w2"); c.tick(); c.an("w2", "w2", RES - L, down=True); c.an("w1", "w1", POOL)
c = Case("n-back"); c.tick(); c.an("w2", "w2", RES - L); c.ask("ask w2", "w2"); c.an("w2 again", "w2", RES); c.an("w1", "w1", POOL)
#  a ledger starts by counting the whole supply as W1's, so the case where W1 was never read needs its figure set
c = Case("n-never", w1=False); c.op("setup wallets", "ad", f"[%set-wallets {dot(POOL)} {dot(RES)}]"); c.ask("ask w2", "w2"); c.an("w2", "w2", RES - L)
# 6. nothing is signed while it waits
c = Case("s-now"); c.tick(); c.an("w2", "w2", RES - L); c.op("request", "ac", f"[%withdraw-request 'w' p1 {dot(HUND)} ~ 0]"); c.an("w1", "w1", POOL + L)
c.op("request again", "ac", f"[%withdraw-request 'w' p1 {dot(HUND)} ~ 0]")
c = Case("s-held"); c.op("setup hold", "ad", "[%set-hold ~s30]"); c.op("setup request", "ac", f"[%withdraw-request 'w' p1 {dot(HUND)} ~ 0]")
c.tick(); c.an("w2", "w2", RES - L); c.op("hold over", "wk", wait=60); c.an("w1", "w1", POOL + L); c.op("ten minutes on", "wk", wait=700)
# 7. a top-up credited by the same reading
c = Case("t-both"); c.op("setup ask", "ac", f"[%top-up-request 'a' p1 {dot(HUND)} 0xcafe]"); c.op("setup check", "ac", "[%top-up-check 'a']"); c.an("confirmed", "top-up")
c.ask("ask w2", "w2"); c.an("w2", "w2", RES - L); c.an("w1", "w1", POOL + HUND); c.an("new w1", "w1", POOL + HUND + L)

def run():
    st = "state-" + str(max(int(x) for x in re.findall(r"^\+\$  state-(\d+)", open(os.path.join(HERE, "../desk/sur/fhlo-escrow.hoon")).read(), re.M)))
    prog = DRIVER.replace("STATE", st) + ";:  weld\n" + "".join(
        "  %+  go  a0\n  ^-  (list [@t @da @tas chain @tas vase])\n  :~\n" + "\n".join("    " + o for o in cases[n].ops) + "\n  ==\n" for n in order) + "==\n"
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
def no(step, why, what):
    global bad
    k, t = got.get(step, ("", "did not run")); ok = k == "REFUSED" and why in t
    bad += not ok; print(("PASS  " if ok else "FAIL  ") + what + ("" if ok else f"   got {k} {t}"))
ICE = "FROZEN"
for s, (k, t) in got.items():
    if "/setup" in s and (k != "TAKEN" or not t.startswith("open")): bad += 1; print("FAIL  a step that sets a case up went wrong:", s, t)
print("-- 1. an honest sale, in whatever order the readings come")
is_("sale/w2", "the reserve's new figure comes first: no freeze, and it is not taken in yet", w2=RES, waits=1)
is_("sale/old w1", "W1's figure is from before the sale: still no freeze, and W1 is asked again", w1=POOL, w2=RES, waits=1, asksw1=2)
is_("sale/new w1", "W1 has the lot: both figures are taken in, and the reserve is asked once more", w1=POOL + L, w2=RES - L, waits=0, asksw1=0, asksw2=2)
is_("sale/w2 once more", "which agrees, and nothing more is asked", w1=POOL + L, w2=RES - L, waits=0, asksw1=0, asksw2=0)
is_("sale/next w1", "and an hour later both agree", w1=POOL + L, w2=RES - L, waits=0, asksw1=0)
is_("quick/w1", "W1's figure already has the lot: one reading is enough", w1=POOL + L, w2=RES - L, waits=0, asksw1=0)
is_("w1-first/w2", "W1 first, then the reserve: taken in at once, as before", w1=POOL + L, w2=RES - L, waits=0, asksw1=0)
is_("early-w1/w2", "W1 first, but from before the sale: the reserve waits and W1 is asked again", w2=RES, waits=1, asksw1=2)
is_("early-w1/new w1", "and both are taken in", w1=POOL + L, w2=RES - L, waits=0)
is_("hand/w2", "a person asks about the reserve alone: the ledger asks about W1 by itself", waits=1, asksw1=2)
is_("hand/w1", "and both are taken in", w1=POOL + L, w2=RES - L, waits=0)
is_("eight/old w1", "eight lots, five of them in W1's older figure: it waits", waits=1, asksw1=2)
is_("eight/new w1", "and all eight are taken in", w1=POOL + 8 * L, w2=RES - 8 * L, waits=0)
is_("dust/new w1", "a stranger's dust in the reserve cannot make a sale freeze", w1=POOL + L, w2=RES + 1 - L, waits=0)
is_("two-sales/w1 of one sale", "a second sale while it waits: the reading that was out may be too old, so W1 is asked again", waits=1, asksw1=2)
is_("two-sales/w1 of both", "and both sales are taken in", w1=POOL + 2 * L, w2=RES - 2 * L, waits=0)
print("-- 2. stolen from the reserve")
for n, what in (("r-lot", "exactly one lot"), ("r-unit", "one base unit"), ("r-million", "1,000,000 FHLO"), ("r-all", "all of it"), ("r-beside", "one base unit beside an honest sale")):
    is_(n + "/new w1", f"{what}: FROZEN once W1 has been read again", ICE)
print("-- 3. stolen from W1 during a sale")
is_("a-lot/new w1", "the lot stolen as it arrives: FROZEN", ICE)
is_("a-unit/new w1", "one base unit of it: FROZEN", ICE)
is_("a-million/new w1", "1,000,000 FHLO: FROZEN", ICE)
is_("w-plain/w1", "one base unit with no sale at all: FROZEN at once", ICE)
is_("w-waiting/old w1", "one base unit while the reserve waits: FROZEN at once", ICE)
is_("w-hidden/new w1", "a lot stolen, and another lot sold in the seconds between the two readings: not seen yet, but the reserve is asked once more", asksw2=2)
is_("w-hidden/last w1", "and that finds it: FROZEN", ICE)
print("-- 4. a sale and a permit together")
is_("p-paid/vault again", "a paid permit explains its own amount, the sale the rest: no freeze", w1=POOL + L, w2=RES - L, waits=0)
is_("p-unit/vault again", "one base unit more is gone: FROZEN", ICE)
is_("p-unused/vault again", "a lot is gone and the only permit is unused: FROZEN", ICE)
print("-- 5. nodes that cannot be read")
is_("n-sale/new w1", "W1 cannot be read: it waits, and does not ask without end", waits=1, asksw1=0)
is_("n-sale/next w1", "the next hour it can: both are taken in", w1=POOL + L, w2=RES - L, waits=0)
is_("n-theft/next w1 again", "a theft, and W1 still cannot be read an hour later: it waits", waits=1)
is_("n-theft/last w2", "two hours after the first sign of it: FROZEN without W1", ICE)
is_("n-w2/w1", "the reserve itself cannot be read: nothing changes", w1=POOL, w2=RES, waits=0)
is_("n-back/w2 again", "a figure that was wrong and is right again: nothing waits any more", w2=RES, waits=0)
is_("n-never/w2", "W1 has never been read, so it cannot be asked: FROZEN at once, as before", ICE)
print("-- 6. nothing is signed while it waits")
no("s-now/request", "no permit is signed until that is settled", "a ledger with no hold refuses the request")
is_("s-now/request again", "and takes it once W1 has been read", permits=1)
is_("s-held/hold over", "a hold that runs out meanwhile: no permit yet", permits=0, waits=1)
is_("s-held/ten minutes on", "signed at the next try", permits=1, waits=0)
print("-- 7. a top-up and a sale in one reading")
is_("t-both/new w1", "the lot is taken in and the top-up is credited", w1=POOL + L + HUND, w2=RES - L, waits=0, bal=L + HUND)
print("ALL PASS" if not bad else f"{bad} FAILED")
sys.exit(bool(bad))
