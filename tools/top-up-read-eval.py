#!/usr/bin/env python3
"""tools/top-up-read-eval.py: W1 is read again before a top-up or a re-deposit is credited -- the REAL agent in
`urbit eval`, no pier, no ship, no chain (26 December 2026).  DESIGN.md section 30.

    python3 -I tools/top-up-read-eval.py       prints PASS/FAIL lines and ALL PASS   (-v: every step)

Each CASE is its own fresh ledger with nothing to spare: W1 holds exactly what is owed.  The two nodes
are played here.  A question waits in a queue until an %an step answers the ones of that kind, so an
answer can be made to come in late, or before another.  The signer key is a throwaway made for this
file: it is on no chain.
"""
import os, re, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
DRIVER = r"""
=/  bol
  |=  now=@da
  =/  b  *bowl:gall
  b(our ~zod, src ~zod, now now)
=/  hexd  |=(x=@ ^-(tape (weld "0x" (hex-nibbles:ad 64 `@ux`x))))
::  what a node says: W1's holding in whole tokens over genesis (or under
::  it), how deep a top-up is, whether a permit is paid, and node two down
=/  chain  ,[over=@ud under=@ud deep=@ud paid=? down=?]
=/  word  |=(n=@ud ^-(@t (crip :(weld "\{\"jsonrpc\":\"2.0\",\"id\":1,\"result\":\"" (hexd n) "\"}"))))
=/  gen=@ud  (mul (add (mul 6.162 (bex 32)) 1.953.170.298) (pow 10 18))
=/  fh  |=(n=@ud (mul n (pow 10 18)))
=/  answer
  |=  [c=chain p=path]
  ^-  @t
  ?.  ?=([@ @ @ ~] p)  ''
  ?:  &(down.c =(%two i.t.t.p))  'bad gateway'
  ?+  i.p  (word 0)
    %reconcile  (word ?:(=('w1' (slav %t i.t.p)) (sub (add gen (fh over.c)) (fh under.c)) 0))
    %top-up     (word deep.c)
    %deposit    (word deep.c)
    %spent      (word ?:(paid.c 1 0))
    %expire     (word ?:(paid.c 1 0))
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
  =/  st  ;;(status (peek /x/status))
  =/  s=STATE  ;;(STATE (peek /x/backup))
  =/  n  |=(k=@tas (a-co:co (lent (skim ~(tap by answers.s) |=([q=[@tas @t] *] =(k -.q))))))
  =/  o  |=(k=@tas (a-co:co (lent (skim todo |=(p=path &(?=(^ p) =(k i.p)))))))
  ;:  weld
    ?~(halted.st "open" "FROZEN")
    " bal="      (a-co:co (div (~(gut by balances.s) [%player p1] 0) (pow 10 18)))
    " over="     ?:((lth w1.wallets.s gen) (weld "-" (a-co:co (div (sub gen w1.wallets.s) (pow 10 18)))) (a-co:co (div (sub w1.wallets.s gen) (pow 10 18))))
    " parked="   (n %topped)
    " pending="  (a-co:co ~(wyt by top-ups.s))
    " parkedd="  (n %deposited)
    " pendingd="  (a-co:co ~(wyt by deposits.s))
    " asksw1="   (o %reconcile)
    " asksp="    (o %spent)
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
    ::  answer every waiting question of one kind; what those answers make
    ::  the ledger ask goes to the back of the queue
    =/  mine  (skim todo |=(p=path &(?=(^ p) =(only.i.ops i.p))))
    =.  todo  (skip todo |=(p=path &(?=(^ p) =(only.i.ops i.p))))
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
    (~(on-arvo a b) /tick `sign-arvo`[%behn %wake ~])
  =/  r=(each ~ tang)  (mule |.(=/(x (step) ~)))
  ?:  ?=(%| -.r)
    =/  t=tape  (zing ^-(wall (turn `tang`p.r |=(k=tank ^-(tape (weld ~(ram re k) " ; "))))))
    $(ops t.ops, out [:(weld "REFUSED " n " = " t) out])
  =/  y  (step)
  =/  more  (asks -.y)
  =.  todo  (weld todo more)
  $(ops t.ops, a +.y, out [:(weld "TAKEN " n " = " (look +.y now.i.ops todo)) out])
=/  t0  ~2026.12.26
=/  a0=agent:gall  +:~(on-init ag (bol ~2026.12.1))
"""
SETUP = [
    ("ad", "[%allow ~zod (silt `(list role)`~[%airdrop %top-up %withdrawal %deposit])]"),
    ("ad", "[%set-permit-domain 11.155.111 0xbeef.0001]"), ("ad", "[%set-deposit-contract 0xbeef.0004]"),
    ("ad", "[%set-top-up-contract 0xbeef.0003]"), ("ad", "[%set-withdrawal-signer `0x1234.5678]"),
    ("ad", "[%set-link-sig |]"), ("ad", "[%set-withdraw-sig |]"),
    ("ad", "[%set-rpc 'http://one/']"), ("ad", "[%set-rpc-2 'http://two/']"),
    ("ad", "[%set-wallets gen 0]"), ("ad", "[%set-hold `@dr`0]"), ("ad", "[%set-permit-window ~d7]"),
    ("ad", "[%set-confirms 12]"), ("ad", "[%set-top-up &]"), ("ad", "[%set-deposit &]"),
    ("ac", "[%claim-airdrop p1 &]"), ("ac", "[%link 0xcafe p1 ~]"),
]
cases, order = {}, []
class Case:
    def __init__(s, name, token=True, read=True):
        s.name, s.ops, s.t = name, [], 0
        cases[name] = s; order.append(name)
        for i, (k, v) in enumerate(SETUP): s.op(f"setup {i}", k, v)
        if token: s.op("setup token", "ad", "[%set-token 0xbeef.0002]")
        if read: s.ask("setup ask"); s.an("setup w1", "reconcile")
    def op(s, n, k, v="", over=0, under=0, deep=12, paid=False, down=False, only="", wait=60):
        s.t += wait
        f = lambda b: "&" if b else "|"
        v = f"!>(`{'admin' if k == 'ad' else 'action'}`{v})" if v else "!>(~)"
        s.ops.append(f"['{s.name}/{n}' (add t0 (mul {s.t:,} ~s1)) %{k} [{over} {under} {deep} {f(paid)} {f(down)}] %{only or 'none'} {v}]".replace(",", "."))
    def an(s, n, only, **kw): s.op(n, "an", only=only, **kw)
    def ask(s, n): s.op(n, "ad", "[%reconcile %w1 0xbeef.0001]")
    def want(s, i, n): s.op("ask " + i, "ac", f"[%top-up-request '{i}' p1 (fh {n}) 0xcafe]")
    def check(s, i, n=None): s.op(n or "check " + i, "ac", f"[%top-up-check '{i}']")

c = Case("plain"); c.want("a", 50); c.check("a"); c.an("confirmed", "top-up"); c.an("read", "reconcile", over=50); c.check("a", "again")
c = Case("shallow"); c.want("a", 50); c.check("a"); c.an("confirmed", "top-up", deep=11)
c = Case("missing"); c.want("a", 50); c.check("a"); c.an("confirmed", "top-up"); c.an("read", "reconcile", over=49)
c = Case("unread"); c.want("a", 50); c.check("a"); c.an("confirmed", "top-up"); c.an("read", "reconcile", over=50, down=True)
c.ask("person asks"); c.an("read again", "reconcile", over=50)
c = Case("recheck"); c.want("a", 50); c.check("a"); c.an("confirmed", "top-up"); c.an("read", "reconcile", over=50, down=True)
c.check("a", "check again"); c.an("confirmed again", "top-up"); c.an("read again", "reconcile", over=50)
# the reading already out when the top-up is confirmed was asked for too early to count
c = Case("early"); c.want("a", 50); c.check("a"); c.ask("asked before"); c.an("confirmed", "top-up")
c.an("old reading", "reconcile"); c.an("new reading", "reconcile", over=50)
c = Case("two"); c.want("a", 50); c.want("b", 7); c.check("a"); c.an("a confirmed", "top-up"); c.check("b"); c.an("b confirmed", "top-up")
c.an("first reading", "reconcile", over=50); c.an("second reading", "reconcile", over=57)
c = Case("together"); c.want("a", 50); c.want("b", 7); c.check("a"); c.check("b"); c.an("confirmed", "top-up"); c.an("read", "reconcile", over=57); c.an("read 2", "reconcile", over=57)
# with a permit on the books the figure is not settled until the vault has been asked about it
P = "[%withdraw-request 'w' p1 (fh 100) ~ 0]"
c = Case("permit"); c.op("request", "ac", P); c.want("a", 50); c.check("a"); c.an("confirmed", "top-up")
c.an("read", "reconcile", under=50); c.an("vault asked", "spent", paid=True)
c = Case("permit-old"); c.op("request", "ac", P); c.want("a", 50); c.check("a"); c.ask("asked before"); c.an("old reading", "reconcile", under=100)
c.an("confirmed", "top-up"); c.an("old round ends", "spent", paid=True); c.an("read", "reconcile", under=50); c.an("vault asked", "spent", paid=True)
c = Case("permit-down"); c.op("request", "ac", P); c.want("a", 50); c.check("a"); c.an("confirmed", "top-up")
c.an("read", "reconcile", under=50); c.an("vault down", "spent", paid=True, down=True); c.check("a", "check again"); c.an("confirmed again", "top-up")
c.an("read again", "reconcile", under=50); c.an("vault asked", "spent", paid=True)
c = Case("frozen"); c.want("a", 50); c.check("a"); c.op("drop", "ad", "[%set-wallets 0 0]"); c.an("confirmed", "top-up")
c = Case("no-token", token=False, read=False); c.want("a", 50); c.check("a")
c = Case("never-read", read=False); c.want("a", 50); c.check("a")
# a re-deposit waits the same way.  100 out and booked, W1 read since, so nothing is left over; then 40 come back
def low(name):
    c = Case(name); c.op("out", "ac", P); c.op("book", "ac", "[%withdraw-confirm 'w']")
    c.ask("low"); c.an("read low", "reconcile", under=100); return c
def back(c, i, n): c.op("ask " + i, "ac", f"[%deposit-request '{i}' p1 (fh {n}) 0xcafe]")
def dcheck(c, i, n=None): c.op(n or "check " + i, "ac", f"[%deposit-check '{i}']")
c = low("d-plain"); back(c, "d", 40); dcheck(c, "d"); c.an("confirmed", "deposit"); c.an("read", "reconcile", under=60); dcheck(c, "d", "again")
c = low("d-shallow"); back(c, "d", 40); dcheck(c, "d"); c.an("confirmed", "deposit", deep=11)
c = low("d-missing"); back(c, "d", 40); dcheck(c, "d"); c.an("confirmed", "deposit"); c.an("read", "reconcile", under=61)
c = low("d-unread"); back(c, "d", 40); dcheck(c, "d"); c.an("confirmed", "deposit"); c.an("read", "reconcile", under=60, down=True)
dcheck(c, "d", "check again"); c.an("confirmed again", "deposit"); c.an("read again", "reconcile", under=60)
c = low("d-early"); back(c, "d", 40); dcheck(c, "d"); c.ask("asked before"); c.an("confirmed", "deposit")
c.an("old reading", "reconcile", under=100); c.an("new reading", "reconcile", under=60)
# both roads at once: one reading serves both, and one that is confirmed late gets its own
c = low("mixed"); back(c, "x", 40); c.want("x", 7); dcheck(c, "x", "check d"); c.check("x"); c.an("d confirmed", "deposit"); c.an("t confirmed", "top-up")
c.an("first reading", "reconcile", under=60); c.an("second reading", "reconcile", under=53)
# two that together are more than was ever withdrawn: the second is not minted
c = low("d-over"); back(c, "d", 60); back(c, "e", 60); dcheck(c, "d"); dcheck(c, "e"); c.an("confirmed", "deposit"); c.an("read", "reconcile", over=20); c.an("read 2", "reconcile", over=20)
c = low("d-permit"); c.op("request 2", "ac", "[%withdraw-request 'v' p1 (fh 30) ~ 0]"); back(c, "d", 40); dcheck(c, "d"); c.an("confirmed", "deposit")
c.an("read", "reconcile", under=90); c.an("vault asked", "spent", paid=True)
c = low("d-frozen"); back(c, "d", 40); dcheck(c, "d"); c.op("drop", "ad", "[%set-wallets 0 0]"); c.an("confirmed", "deposit")
c = Case("d-never-read", read=False); c.op("out", "ac", P); c.op("book", "ac", "[%withdraw-confirm 'w']"); back(c, "d", 40); dcheck(c, "d")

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
    ok = k == "TAKEN" and t.startswith(state) and all(f.get(a) == str(b) for a, b in want.items())
    bad += not ok; print(("PASS  " if ok else "FAIL  ") + what + ("" if ok else f"   got {k} {t}"))
def no(step, words, what):
    global bad
    k, t = got.get(step, ("", "did not run")); ok = k == "REFUSED" and words in t
    bad += not ok; print(("PASS  " if ok else "FAIL  ") + what + ("" if ok else f"   got {k} {t}"))
for s, (k, t) in got.items():
    if k != "TAKEN" and re.search(r"/(setup|ask |request|out|book|low)", s): bad += 1; print("FAIL  a step that sets a case up was refused:", s, t)
print("-- 1. one top-up")
is_("plain/confirmed", "confirmed: nothing credited yet, and both nodes are asked what W1 holds", bal=6162, parked=1, pending=1, asksw1=2)
is_("plain/read", "W1 read with the tokens in it: credited, no freeze", bal=6212, over=50, parked=0, pending=0, asksw1=0)
no("plain/again", "nothing is pending", "and it cannot be credited again")
is_("shallow/confirmed", "one block short of deep enough: nothing asked, nothing credited", bal=6162, parked=0, pending=1, asksw1=0)
is_("missing/read", "W1 read again and still one token short: FROZEN, as before", state="FROZEN", bal=6162, pending=1)
print("-- 2. a node that cannot be read")
is_("unread/read", "nothing credited, no freeze, the top-up waits", bal=6162, parked=1, pending=1, asksw1=0)
is_("unread/read again", "the next good reading credits it", bal=6212, parked=0, pending=0)
is_("recheck/confirmed again", "asking about the top-up again starts another reading", parked=1, asksw1=2)
is_("recheck/read again", "which credits it once", bal=6212, parked=0, pending=0)
print("-- 3. a reading asked for before the top-up was confirmed")
is_("early/confirmed", "one is under way: no second question goes out beside it", parked=1, asksw1=2)
is_("early/old reading", "it credits nothing, and a new one goes out", bal=6162, parked=1, asksw1=2)
is_("early/new reading", "the new one credits it", bal=6212, parked=0)
is_("two/first reading", "two top-ups: the first reading credits only the first", bal=6212, parked=1, asksw1=2)
is_("two/second reading", "and the second reading the second", bal=6219, parked=0, asksw1=0)
is_("together/read 2", "two confirmed at once: both credited, no freeze", bal=6219, parked=0, pending=0, asksw1=0)
print("-- 4. with a signed permit on the books")
is_("permit/read", "the figure alone credits nothing: the vault is asked about the permit", bal=6062, parked=1, asksp=2)
is_("permit/vault asked", "the permit explains the rest: credited, no freeze", bal=6112, over=50, parked=0)
is_("permit-old/confirmed", "a round on an older reading is not cut short", parked=1, asksw1=0, asksp=2)
is_("permit-old/old round ends", "it credits nothing, and a new reading goes out", bal=6062, parked=1, asksw1=2)
is_("permit-old/vault asked", "which credits it", bal=6112, parked=0)
is_("permit-down/vault down", "the vault cannot be read: nothing credited, no freeze", bal=6062, parked=1)
is_("permit-down/vault asked", "asked again, it is credited", bal=6112, parked=0)
print("-- 5. when it cannot be done")
is_("frozen/confirmed", "a frozen ledger credits nothing and does not crash", state="FROZEN", bal=6162, parked=0, pending=1)
no("no-token/check a", "W1 has never been read", "W1 never read and no token set: the check is refused")
no("never-read/check a", "W1 has never been read", "W1 never read: the check is refused")
print("-- 6. a re-deposit waits the same way")
is_("d-plain/confirmed", "confirmed: nothing credited yet, and both nodes are asked what W1 holds", bal=6062, parkedd=1, pendingd=1, asksw1=2)
is_("d-plain/read", "W1 read with the tokens in it: credited, no freeze", bal=6102, over=-60, parkedd=0, pendingd=0, asksw1=0)
no("d-plain/again", "nothing is pending", "and it cannot be credited again")
is_("d-shallow/confirmed", "one block short of deep enough: nothing asked, nothing credited", bal=6062, parkedd=0, pendingd=1, asksw1=0)
is_("d-missing/read", "W1 read again and still one token short: FROZEN, as before", state="FROZEN", bal=6062, pendingd=1)
is_("d-unread/read", "a node that cannot be read: nothing credited, no freeze, it waits", bal=6062, parkedd=1, pendingd=1)
is_("d-unread/read again", "asked again, it is credited once", bal=6102, parkedd=0, pendingd=0, asksw1=0)
is_("d-early/old reading", "a reading asked for too early credits nothing, and a new one goes out", bal=6062, parkedd=1, asksw1=2)
is_("d-early/new reading", "the new one credits it", bal=6102, parkedd=0)
is_("mixed/first reading", "with a top-up of the same id behind it: the first reading credits only the re-deposit", bal=6102, parkedd=0, parked=1, pending=1, pendingd=0, asksw1=2)
is_("mixed/second reading", "and the second reading the top-up", bal=6109, parked=0, pending=0, asksw1=0)
is_("d-over/read 2", "two that are more than was ever withdrawn: one credited, the other left pending", bal=6122, parkedd=0, pendingd=1, asksw1=0)
is_("d-permit/read", "with a signed permit on the books the vault is asked first", bal=6032, parkedd=1, asksp=2)
is_("d-permit/vault asked", "and the permit explains the rest: credited, no freeze", bal=6072, parkedd=0, pendingd=0)
is_("d-frozen/confirmed", "a frozen ledger credits nothing and does not crash", state="FROZEN", bal=6062, parkedd=0, pendingd=1)
no("d-never-read/check d", "W1 has never been read", "W1 never read: the check is refused")
print("ALL PASS" if not bad else f"{bad} FAILED")
sys.exit(bool(bad))
