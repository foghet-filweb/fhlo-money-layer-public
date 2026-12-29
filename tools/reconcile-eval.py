#!/usr/bin/env python3
"""tools/reconcile-eval.py: the tight reconcile guard -- the REAL agent in `urbit eval`, no pier, no
ship, no chain (24 December 2026).  DESIGN.md section 29.

    python3 -I tools/reconcile-eval.py        prints PASS/FAIL lines and ALL PASS   (-v: every step)

Each CASE is its own fresh ledger.  The two nodes are played here: every request the agent sends is
answered from a pretend chain (what W1 holds, which ids the vault has paid), and the agent's own
state is what gets judged.  The signer key is a throwaway made for this file: it is on no chain.
"""
import os, re, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))

DRIVER = r"""
=/  bol
  |=  now=@da
  =/  b  *bowl:gall
  b(our ~zod, src ~zod, now now)
=/  hexd  |=(x=@ ^-(tape (weld "0x" (hex-nibbles:ad 64 `@ux`x))))
::  a pretend chain: what W1 and W2 hold, the ids paid, and node two's
::  own view when it differs.  `down` is a node that answers nonsense.
=/  chain  ,[w1=@ud w2=@ud paid=(set @t) two=(set @t) down=?]
=/  word  |=(n=@ud ^-(@t (crip :(weld "\{\"jsonrpc\":\"2.0\",\"id\":1,\"result\":\"" (hexd n) "\"}"))))
=/  answer
  |=  [c=chain p=path]
  ^-  @t
  ?.  ?=([@ @ @ ~] p)  ''
  =/  id  (slav %t i.t.p)
  ?:  =(%reconcile i.p)  (word ?:(=('w1' id) w1.c w2.c))
  ?:  &(down.c =(%two i.t.t.p))  'bad gateway'
  (word ?:((~(has in ?:(=(%one i.t.t.p) paid.c two.c)) id) 1 0))
=/  asks
  |=  l=(list card:agent:gall)
  ^-  (list path)
  %+  murn  l
  |=  c=card:agent:gall
  ^-  (unit path)
  =/  d=*  c
  ?.  ?=([%pass * %arvo %i %request *] d)  ~
  `;;(path +<.d)
=/  gen=@ud  (mul (add (mul 6.162 (bex 32)) 1.953.170.298) (pow 10 18))
=/  look
  |=  [a=agent:gall now=@da]
  ^-  tape
  =/  peek  |=(p=path =/(r (~(on-peek a (bol now)) p) ?~(r !! ?~(u.r !! q.q.u.u.r))))
  =/  st  ;;(status (peek /x/status))
  =/  ck  ;;(clock-view (peek /x/clock))
  =/  s=STATE  ;;(STATE (peek /x/backup))
  ;:  weld
    ?~(halted.st "open" "FROZEN")
    " short="  ?:((gth w1.wallets.s gen) (weld "-" (a-co:co (div (sub w1.wallets.s gen) (pow 10 18)))) (a-co:co (div (sub gen w1.wallets.s) (pow 10 18))))
    " at="  ?~(a=(~(get by reconciled.ck) %w1) "never" (scow %da u.a))
    " left="  (a-co:co (lent (skim ~(tap by answers.s) |=([k=[@tas @t] *] |(=(%spent -.k) =(%short -.k))))))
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
    ?:  =(%ac k.i.ops)  (~(on-poke a b) %fhlo-escrow-action v.i.ops)
    (~(on-arvo a b) /tick `sign-arvo`[%behn %wake ~])
  =/  r=(each ~ tang)  (mule |.(=/(x (step) ~)))
  ?:  ?=(%| -.r)
    =/  t=tape  (zing ^-(wall (turn `tang`p.r |=(k=tank ^-(tape (weld ~(ram re k) " ; "))))))
    $(ops t.ops, out [:(weld "REFUSED " n " = " t) out])
  =/  y  (step)
  ::  every request is answered, and so is every request that answer made
  =/  todo  (asks -.y)
  =.  a  +.y
  =/  sent=@ud  0
  |-  ^-  wall
  ?^  todo
    =/  z
      %+  ~(on-arvo a b)  i.todo
      ^-  sign-arvo
      :^  %iris  %http-response  %finished
      [[200 ~] `['application/json' (as-octs:mimes:html (answer c.i.ops i.todo))]]
    =/  more  (asks -.z)
    $(todo (weld t.todo more), a +.z, sent +(sent))
  ^$(ops t.ops, out [:(weld "TAKEN " n " = " (look a now.i.ops) " sent=" (a-co:co sent)) out])
=/  t0  ~2026.12.25
=/  fh  |=(n=@ud (mul n (pow 10 18)))
=/  p1  ~sampel-palnet
=/  p2  ~sampel-marsev
=/  req  |=([id=@t who=ship n=@ud] `action`[%withdraw-request id who (fh n) ~ 0])
=/  ids  |=(l=(list @t) (silt l))
=/  a0=agent:gall  +:~(on-init ag (bol ~2026.12.1))
"""

SETUP = [
    ("ad", "[%allow ~zod (silt `(list role)`~[%airdrop %top-up %withdrawal])]"),
    ("ad", "[%set-permit-domain 11.155.111 0xbeef.0001]"),
    ("ad", "[%set-withdrawal-signer `0x1234.5678]"),
    ("ad", "[%set-link-sig |]"), ("ad", "[%set-withdraw-sig |]"),
    ("ad", "[%set-rpc 'http://one/']"), ("ad", "[%set-rpc-2 'http://two/']"),
    ("ad", "[%set-token 0xbeef.0002]"), ("ad", "[%set-wallets gen 0]"),
    ("ad", "[%set-hold `@dr`0]"), ("ad", "[%set-permit-window ~d7]"),
    ("ac", "[%claim-airdrop p1 &]"), ("ac", "[%link 0xcafe p1 ~]"),
    ("ac", "[%claim-airdrop p2 &]"), ("ac", "[%link 0xbabe p2 ~]"),
]
cases, order = {}, []
def dot(n): return f"{n:,}".replace(",", ".")
class Case:
    def __init__(s, name):
        s.name, s.ops, s.k = name, [], 0
        cases[name] = s; order.append(name)
        for k, v in SETUP: s.op(f"setup {s.k}", "~s0", k, v)
    def op(s, n, t, k, v, short=0, paid=(), two=None, down=False):
        """short: how many whole tokens have left W1 on the pretend chain"""
        s.k += 1
        st = lambda l: "(ids ~[" + " ".join(f"'{x}'" for x in l) + "])" if l else "~"
        ch = f"[({'sub' if short >= 0 else 'add'} gen (fh {dot(abs(short))})) 0 {st(paid)} {st(paid if two is None else two)} {'&' if down else '|'}]"
        v = "!>(~)" if k == "wk" else f"!>(`{'admin' if k == 'ad' else 'action'}`{v})"
        s.ops.append(f"['{s.name}/{n}' (add t0 {t}) %{k} {ch} {v}]")
    def req(s, i, n, who="p1", t="~s0"): s.op("req " + i, t, "ac", f"(req '{i}' {who} {n})")
    def check(s, n, t, **kw): s.op(n, t, "ad", "[%reconcile %w1 0xbeef.0001]", **kw)
    def expire(s, i, t, **kw): s.op("expire " + i, t, "ac", f"[%withdraw-expire '{i}']", **kw)
    def tick(s, n, t, **kw): s.op(n, t, "wk", "", **kw)

# 1. a holder spends a permit: allowed, for as long as the withdrawal is on the books
c = Case("spent")
c.req("a", 100); c.req("b", 30, "p2")
c.check("whole", "~h1")
c.tick("low by a", "~h2", short=100, paid="a")
c.tick("low by a and b", "~h3", short=130, paid="ab")
c.req("c", 7, t="~h4")
c.tick("one more signed", "~h5", short=130, paid="ab")
c.tick("late in the window", "~d6", short=130, paid="ab")
c.tick("window over, not booked", "~d8", short=130, paid="ab")
c.expire("a", "~d9", short=130, paid="ab"); c.expire("b", "~d9", short=130, paid="ab"); c.expire("c", "~d9", short=130, paid="ab")
c.tick("after booking", "~d9.h1", short=130, paid="ab")
c.tick("and again", "~d9.h2", short=130, paid="ab")
c.tick("then one token goes", "~d9.h3", short=131, paid="ab")
# 2. a permit nobody used runs out
c = Case("unused"); c.req("a", 100); c.check("whole", "~h1"); c.expire("a", "~d9")
c.tick("amount is there", "~d9.h1")
c = Case("unused-gone"); c.req("a", 100); c.check("whole", "~h1"); c.expire("a", "~d9")
c.tick("amount is missing", "~d9.h1", short=100)
c = Case("unused-gone-unbooked"); c.req("a", 100); c.check("whole", "~h1")
c.tick("amount is missing", "~d9", short=100)
# 3. any gap beyond the permits
for n, short, paid in (("one-over", 101, "a"), ("one-under-unused", 99, ""), ("part", 60, "")):
    c = Case(n); c.req("a", 100); c.check("whole", "~h1"); c.tick("gap", "~h2", short=short, paid=paid)
# 4. a permit the ledger never signed
c = Case("stolen"); c.check("whole", "~h1"); c.tick("gap", "~h2", short=100, paid=["thief"])
c = Case("stolen-same-size"); c.req("a", 100); c.check("whole", "~h1"); c.tick("gap", "~h2", short=100, paid=["thief"])
c = Case("stolen-beside-spent"); c.req("a", 100); c.check("whole", "~h1"); c.tick("gap", "~h2", short=200, paid=["a", "thief"])
# 5. nodes that cannot settle it decide nothing, and the next reading does
c = Case("nodes"); c.req("a", 100); c.check("whole", "~h1")
c.tick("split", "~h2", short=100, paid="a", two="")
c.tick("one down", "~h3", short=100, paid="a", down=True)
c.tick("both well", "~h4", short=100, paid="a")
c = Case("nodes-gap"); c.req("a", 100); c.check("whole", "~h1")
c.tick("one down", "~h2", short=100, down=True); c.tick("both well", "~h3", short=100)
# 6. tokens sent in at the same time do not hide what a permit took out
c = Case("masked"); c.req("a", 10); c.check("whole", "~h1"); c.tick("ten in, ten out", "~h2", short=0, paid="a")

want = {}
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
def is_(step, what, frozen=False, short=None, at=None, left="0", sent=None):
    global bad
    k, t = got.get(step, ("", "did not run"))
    f = dict(re.findall(r"(\w+)=(\S+)", t))
    ok = k == "TAKEN" and t.startswith("FROZEN" if frozen else "open") and f.get("left") == left \
        and (short is None or f.get("short") == str(short)) and (at is None or f.get("at") == "~2026.12." + at) \
        and (sent is None or f.get("sent") == str(sent))
    if not ok: bad += 1
    print(("PASS  " if ok else "FAIL  ") + what + ("" if ok else f"   got {k} {t}"))

for s, (k, t) in got.items():
    if "/setup" in s or "/req" in s or "/expire" in s:
        if k != "TAKEN": bad += 1; print("FAIL  a step that sets a case up was refused:", s, t)
H = "25..0{}.00.00".format
print("-- 1. a permit in use")
is_("spent/whole", "two permits out, neither used: W1 is whole and agrees", short=0, at=H(1), sent=6)
is_("spent/low by a", "one is used: W1 is low by exactly that, no freeze, and it counts as agreement", short=0, at=H(2))
is_("spent/low by a and b", "both are used: low by both, no freeze", short=0, at=H(3))
is_("spent/one more signed", "the ledger still signs, and still agrees", short=0, at=H(5))
is_("spent/late in the window", "the same six days in", short=0, at="31")
is_("spent/window over, not booked", "window over, not booked yet, both nodes say paid: no freeze")
is_("spent/after booking", "booked out: the ledger's figure for W1 comes down by the two", short=130)
is_("spent/and again", "and the next check agrees with no permit left", short=130, sent=2)
is_("spent/then one token goes", "a used permit excuses nothing once it is booked", frozen=True)
print("-- 2. a permit nobody used")
is_("unused/amount is there", "it expires and its amount is in W1: no freeze", short=0)
is_("unused-gone/amount is missing", "it expires, goes back to the holder, and W1 lacks it: FROZEN", frozen=True)
is_("unused-gone-unbooked/amount is missing", "the same before anybody closes the withdrawal: FROZEN", frozen=True)
print("-- 3. a gap beyond the permits")
is_("one-over/gap", "one token more than the used permit: FROZEN", frozen=True)
is_("one-under-unused/gap", "one token less than an unused permit: FROZEN", frozen=True)
is_("part/gap", "part of an unused permit: FROZEN", frozen=True)
print("-- 4. a permit the ledger never signed")
is_("stolen/gap", "no permit on the books: FROZEN", frozen=True)
is_("stolen-same-size/gap", "the same size as one of ours that is live and unused: FROZEN at once", frozen=True)
is_("stolen-beside-spent/gap", "beside one of ours that was used: FROZEN", frozen=True)
print("-- 5. nodes that cannot settle it")
is_("nodes/split", "the nodes disagree: nothing decided, no agreement", at=H(1), left="2")
is_("nodes/one down", "one node is down: the same", at=H(1), left="2")
is_("nodes/both well", "both answer at the next check: it agrees", short=0, at=H(4))
is_("nodes-gap/one down", "a real gap with a node down: not decided yet", at=H(1), left="2")
is_("nodes-gap/both well", "and FROZEN at the next check", frozen=True)
print("-- 6. tokens in and out at once")
is_("masked/ten in, ten out", "ten sent in and ten paid out: both are on the books", short=-10)
print("ALL PASS" if not bad else f"{bad} FAILED")
sys.exit(bool(bad))
