#!/usr/bin/env python3
"""tools/withdraw-eval.py: the red-team fixes 1-7, judged with `urbit eval` -- no pier, no ship.

The 17 December 2026 red-team review found seven critical and high faults in the money layer.
Everything that DECIDES any of them is a pure arm in lib/fhlo-escrow, so the decision can be judged
with nothing running -- which is the point: a fix with nothing checking it is a nicer-sounding
guess.  Each block below is written so that it FAILS against the arm as it stood before the fix and
PASSES against the arm as it stands now; the comment over each says which.

    python3 -I tools/withdraw-eval.py

It reuses hoon-check.py's builder, needs under 100 MB, and does NOT take the server-wide fake-ship
lock, so it runs while another repo's rig holds it.  It judges the ARMS; the agent's wiring (the
role gates, the pinned destination travelling in state, the cards) still owes the fake-ship run in
desk/ted/escrow-proof.hoon.

The private keys below are THROWAWAYS made for this file.  They are on no chain and sign nothing
but test digests.
"""
import os, re, subprocess, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import importlib
hc = importlib.import_module("hoon-check")

CHECKS = '''
=/  t  |=([name=tape ok=?] ^-(tape ?:(ok "PASS  {name}" "FAIL  {name}")))
=/  why  |=(u=(unit tape) ^-(tape ?~(u "" u.u)))
::  two throwaway wallets: the one the ship signed for, and the one a
::  role holder would rather be paid
=/  mine   0x0
=/  yours  0xfeed.face.feed.face.feed.face.feed.face.feed.face.feed.face.feed.face.feed.cafe
=/  mine-adr   (key-address mine)
=/  yours-adr  (key-address yours)
=/  p1  ~sampel-palnet
=/  now  ~2026.12.17
=/  dl   (secs ~2026.12.20)
::  the ship's own authorization: this id, this amount, THIS DESTINATION
=/  sig  (sign-withdraw mine 'w1' p1 100 mine-adr dl)
::  red-team findings 2-6
=/  guarded=(list admin)
  :~  [%allow p1 ~]  [%set-rpc '']  [%set-rpc-2 '']  [%set-hold ~d1]
      [%set-permit-window ~d7]  [%set-confirms 12]  [%set-token 0x1]
      [%set-permit-domain 1 0x1]  [%set-caps 0 0]  [%set-reconcile ~h1 ~h1]
      [%set-switch-key `0x1]  [%set-no-link (silt `(list @ux)`~[0x1 0x2])]
  ==
=/  pm  (sign-permit mine 11.155.111 0x1 mine-adr 100 'w1' dl)
=/  wd=withdrawal  [p1 100 now mine-adr]
=/  ets=link-sig
  :*  dl  27
      0x7d51.ccc8.67bb.2fac.1bd0.c4b0.d9f7.1300.54ad.b7d4.5a9e.52af.3f3a.89a5.5900.f9fc
      0x59ab.f485.8540.44f5.224d.8f4d.c139.3246.d0ba.8beb.36a7.31af.ab4b.95d1.bd87.f3b7
  ==
=/  blind=link-sig
  =/  b  (sign-digest mine (ktxt (link-text p1 dl)))
  [dl v.b r.b s.b]
::  finding 7: p1 and p2 moved in with caps 100 and 1,000; ~zod is the house
=/  p2  ~sampel-marsev
=/  p3  ~doznec-sampel-palnet
=/  hs  ~zod
=/  bi1  (buy-in-add (buy-in-add *(map [@tas ship] buy-in) %demo p1 100) %demo p2 1.000)
=/  out=wall
  :~  ::  ====================================================
      ::  FINDING 1: THE WITHDRAWAL WALLET SIGNATURE BYPASS
      ::  ====================================================
      ::  ++withdraw-why used to take the whole `active` map and look the
      ::  destination up in it, and ++issue looked it up AGAIN when the
      ::  permit was signed -- two reads of a mutable map with a 24-hour
      ::  hold between them.  It takes ONE pinned address now.
      ::
      (t "a withdrawal signed for the pinned wallet is taken" =(~ (withdraw-why 'w1' p1 100 mine-adr dl `sig & now)))
      ::  THE BYPASS ITSELF: the same signature, a different destination.
      ::  Against the old arm this address was never compared with the
      ::  signature at all, so the redirect went through.
      (t "the same signature does NOT authorize another wallet" ?=(^ (withdraw-why 'w1' p1 100 yours-adr dl `sig & now)))
      ::  and the refusal names THE PINNED DESTINATION: over the wrong
      ::  digest ecrecover returns an unrelated address, so naming "the
      ::  signer" would print a stranger.  What the ship needs told is
      ::  which address this withdrawal pays.
      (t "the refusal names the destination it pays" ?=(^ (find (scow %ux yours-adr) (why (withdraw-why 'w1' p1 100 yours-adr dl `sig & now)))))
      ::  the destination is one of the five signed fields, so a
      ::  signature for one address cannot be read as one for another
      (t "the destination is inside the signed digest" !=((withdraw-digest 'w1' p1 100 mine-adr dl) (withdraw-digest 'w1' p1 100 yours-adr dl)))
      (t "and inside the signed words a person reads" ?=(^ (find (trip (crip (scow %ux mine-adr))) (trip (withdraw-text 'w1' p1 100 mine-adr dl)))))
      ::  a ship with no active wallet pins 0x0 and is refused by name,
      ::  rather than having a destination chosen for it afterwards
      (t "no wallet pinned is no withdrawal" =((why (withdraw-why 'w1' p1 100 0x0 dl `sig & now)) (no-wallet-text p1)))
      ::  the amount, the id and the ship are still signed over too
      (t "another amount is not authorized" ?=(^ (withdraw-why 'w1' p1 101 mine-adr dl `sig & now)))
      (t "another id is not authorized" ?=(^ (withdraw-why 'w2' p1 100 mine-adr dl `sig & now)))
      (t "an expired authorization is refused" ?=(^ (withdraw-why 'w1' p1 100 mine-adr dl `sig & ~2026.12.21)))
      (t "and a request with no signature at all" ?=(^ (withdraw-why 'w1' p1 100 mine-adr dl ~ & now)))
      ::  with the requirement off the arm asks for nothing, as it always did
      (t "with the requirement off nothing is asked for" =(~ (withdraw-why 'w1' p1 100 0x0 dl ~ | now)))
      ::  ----------------------------------------------------
      ::  FINDING 1, the other half: NO WALLET MOVES UNDER AN OPEN
      ::  WITHDRAWAL.  Pinning stops the redirect; this stops the target
      ::  moving under a request the ship has already been told about.
      ::  There was no such arm before the fix at all.
      (t "with nothing open a wallet may be activated" =(~ (wallet-hold-why "activating a wallet" p1 |)))
      (t "with one open it may not" ?=(^ (wallet-hold-why "activating a wallet" p1 &)))
      (t "and the refusal names the way out" ?=(^ (find "%withdraw-cancel" (why (wallet-hold-why "activating a wallet" p1 &)))))
      ::  ----------------------------------------------------
      ::  FINDING 13 is finding 1's: the ship the notice names must be
      ::  able to send the poke the notice names.  The words are built
      ::  from the withdrawal itself, so they cannot promise an action
      ::  the kernel refuses.
      (t "the notice names the cancel poke" ?=(^ (find "%withdraw-cancel" (trip text:(notice-of 'w1' p1 100 now ~d1)))))
      ::  ====================================================
      ::  FINDING 2: THE SWITCH KEY GUARDS THE SETTINGS, NOT ONLY THE
      ::  SWITCHES.  There was no ++setting-of and no ++setting-why: every
      ::  one of these was the host's word alone, key or no key.
      ::  ====================================================
      ::  `mine` plays the switch key here
      (t "the nodes are guarded settings" &(?=(^ (setting-of [%set-rpc 'http://a/'])) ?=(^ (setting-of [%set-rpc-2 'http://a/']))))
      (t "and so is every brake that is a number" (levy guarded |=(a=admin ?=(^ (setting-of a)))))
      (t "%deny is not: taking a role away stays the host's" =(~ (setting-of [%deny p1])))
      (t "nor is a switch flip, which has its own message" =(~ (setting-of [%switch %paused & dl ~])))
      (t "a node set by the switch key is taken" =(~ (setting-why [%set-rpc 'http://a/'] dl `(sign-setting mine %set-rpc "http://a/" dl) `mine-adr now)))
      (t "an unsigned node is refused" ?=(^ (setting-why [%set-rpc 'http://a/'] dl ~ `mine-adr now)))
      (t "a node signed by another key is refused" ?=(^ (setting-why [%set-rpc 'http://a/'] dl `(sign-setting yours %set-rpc "http://a/" dl) `mine-adr now)))
      (t "a signature for one node does not set another" ?=(^ (setting-why [%set-rpc 'http://evil/'] dl `(sign-setting mine %set-rpc "http://a/" dl) `mine-adr now)))
      (t "nor one setting another" ?=(^ (setting-why [%set-rpc 'http://a/'] dl `(sign-setting mine %set-rpc-2 "http://a/" dl) `mine-adr now)))
      (t "a signed hold of a day does not shorten it to a second" ?=(^ (setting-why [%set-hold ~s1] dl `(sign-setting mine %set-hold (scow %dr ~d1) dl) `mine-adr now)))
      (t "a signed hold of a day sets a day" =(~ (setting-why [%set-hold ~d1] dl `(sign-setting mine %set-hold (scow %dr ~d1) dl) `mine-adr now)))
      (t "caps are signed as written" =(~ (setting-why [%set-caps 1 2] dl `(sign-setting mine %set-caps "1/2" dl) `mine-adr now)))
      (t "a role grant is signed with the roles in full" =(~ (setting-why [%allow p1 (silt `(list role)`~[%withdrawal])] dl `(sign-setting mine %allow "~sampel-palnet|withdrawal|0" dl) `mine-adr now)))
      (t "an expired setting is refused" ?=(^ (setting-why [%set-rpc 'http://a/'] dl `(sign-setting mine %set-rpc "http://a/" dl) `mine-adr ~2026.12.21)))
      (t "with no key set nothing is signed" ?=(^ (setting-why [%set-rpc 'http://a/'] dl `(sign-setting mine %set-rpc "http://a/" dl) ~ now)))
      (t "a switch message is byte for byte what it was" =((switch-text %paused & 5) 'fhlo-switch/1|paused|on|expires:5'))
      ::  ====================================================
      ::  FINDING 6: THE KEY SIGNS ITS SUCCESSOR.  %set-switch-key was
      ::  refused once a key was set and pointed at a %switch that could
      ::  not carry an address: no key could ever be rotated.
      ::  ====================================================
      (t "the switch key signs its own successor" =(~ (setting-why [%set-switch-key `yours-adr] dl `(sign-setting mine %set-switch-key (scow %ux yours-adr) dl) `mine-adr now)))
      (t "and the successor cannot sign itself in" ?=(^ (setting-why [%set-switch-key `yours-adr] dl `(sign-setting yours %set-switch-key (scow %ux yours-adr) dl) `mine-adr now)))
      (t "the withdrawal signature is a switch the key signs" =(~ (switch-why %withdraw-sig | dl `(sign-switch mine %withdraw-sig | dl) `mine-adr now)))
      ::  ====================================================
      ::  FINDING 3: NO REFUND ON THE DEADLINE'S OWN HEELS.  ++expire-why
      ::  used to start the check the instant this ship's clock passed the
      ::  permit's deadline, and read used[id] at the LATEST block.
      ::  ====================================================
      (t "a minute past the deadline nothing is asked" ?=(^ (expire-why `wd `pm ~ 'http://a/' 'http://b/' ~d7 ~m5 (add (from-secs dl) ~m1))))
      (t "past the grace it is" =(~ (expire-why `wd `pm ~ 'http://a/' 'http://b/' ~d7 ~m5 (add (from-secs dl) ~h2))))
      (t "the grace is past the vault's own deadline" (gth (refund-after now `pm ~d7) (expires-at now `pm ~d7)))
      (t "with no permit there is nothing on chain to race" =((refund-after now ~ ~d7) (add now ~d7)))
      (t "the chain is asked at its finalized block" ?=(^ (find "finalized" (trip (used-body 0x1 0x2)))))
      (t "and never at its latest" ?=(~ (find "latest" (trip (used-body 0x1 0x2)))))
      ::  ====================================================
      ::  FINDING 5: A WALLET SIGNS WHAT A WALLET CAN SIGN.  The digests
      ::  were keccak(text), which only blind eth_sign can produce.
      ::  ethers' signMessage below is exactly MetaMask's personal_sign;
      ::  key `mine`, made by tools in /tmp with ethers 6, 17 December.
      ::  ====================================================
      (t "eth-msg is ethers' hashMessage" =((eth-msg 'hello') 0x50b2.c43f.d391.06ba.fbba.0da3.4fc4.30e1.f91e.3c96.ea2a.cee2.bc34.119f.92b3.7750))
      (t "the throwaway key is the wallet ethers says" =(mine-adr 0x3fc2.2fae.7715.9d92.5385.1f4c.7fa9.9786.da04.1f43))
      (t "a wallet's own Sign message links it" =(~ (link-why mine-adr p1 `ets & ~ now)))
      (t "the bare keccak a wallet cannot sign does not" ?=(^ (link-why mine-adr p1 `blind & ~ now)))
      (t "the withdrawal is the same hash" =((withdraw-digest 'w1' p1 100 mine-adr dl) (eth-msg (withdraw-text 'w1' p1 100 mine-adr dl))))
      (t "and so is a setting" =((setting-digest %set-rpc "x" dl) (eth-msg (setting-text %set-rpc "x" dl))))
      ::  ====================================================
      ::  FINDING 7: THE BUY-IN CAP (Mike, 17 December).  A settlement
      ::  moved whatever the app's agent said.  Before the fix there was
      ::  no ++buy-in-settle at all; now a player's %move-in names a cap
      ::  and no settlement takes more than that, net, out of its balance.
      ::  ====================================================
      (t "a move in names a cap" =(cap:(~(got by bi1) [%demo p1]) 100))
      (t "a hand inside the cap settles" ?=([%& *] (buy-in-settle bi1 %demo hs ~[[p1 p2 60]] ~)))
      (t "a hand past it does not" ?=([%| *] (buy-in-settle bi1 %demo hs ~[[p1 p2 101]] ~)))
      (t "nor does the fee that tips it over" ?=([%| *] (buy-in-settle bi1 %demo hs ~[[p1 p2 100]] ~[[p1 1]])))
      (t "the refusal names the player and the cap" =/(r (buy-in-settle bi1 %demo hs ~[[p1 p2 101]] ~) ?:(?=(%& -.r) | &(?=(^ (find "~sampel-palnet" p.r)) ?=(^ (find "100" p.r))))))
      (t "two hands add up" =/(r (buy-in-settle bi1 %demo hs ~[[p1 p2 60]] ~) ?:(?=(%| -.r) | ?=([%| *] (buy-in-settle p.r %demo hs ~[[p1 p2 41]] ~)))))
      (t "and the cap is exact" =/(r (buy-in-settle bi1 %demo hs ~[[p1 p2 60]] ~) ?:(?=(%| -.r) | ?=([%& *] (buy-in-settle p.r %demo hs ~[[p1 p2 40]] ~)))))
      (t "winnings may be lost again" =/(r (buy-in-settle bi1 %demo hs ~[[p2 p1 50]] ~) ?:(?=(%| -.r) | ?=([%& *] (buy-in-settle p.r %demo hs ~[[p1 p2 150]] ~)))))
      (t "but no further" =/(r (buy-in-settle bi1 %demo hs ~[[p2 p1 50]] ~) ?:(?=(%| -.r) | ?=([%| *] (buy-in-settle p.r %demo hs ~[[p1 p2 151]] ~)))))
      (t "the order of lines cannot matter" ?=([%& *] (buy-in-settle bi1 %demo hs ~[[p1 p2 150] [p2 p1 50]] ~)))
      (t "a holder who never moved in has a cap of 0" ?=([%| *] (buy-in-settle bi1 %demo hs ~[[p3 p1 1]] ~)))
      (t "the house can pay back only what it was paid" =/(r (buy-in-settle bi1 %demo hs ~ ~[[p1 5]]) ?:(?=(%| -.r) | &(?=([%& *] (buy-in-settle p.r %demo hs ~[[hs p1 5]] ~)) ?=([%| *] (buy-in-settle p.r %demo hs ~[[hs p1 6]] ~))))))
      (t "a cap in one app is not a cap in another" ?=([%| *] (buy-in-settle bi1 %other hs ~[[p1 p2 1]] ~)))
      (t "a second move in adds, never lowers" =(cap:(~(got by (buy-in-add bi1 %demo p1 0)) [%demo p1]) 100))
      (t "moving out ends the session" !(~(has by (buy-in-end bi1 %demo p1)) [%demo p1]))
      (t "moving between carries what was left, no more" =/(r (buy-in-settle bi1 %demo hs ~[[p1 p2 30]] ~) ?:(?=(%| -.r) | =(70 cap:(~(got by (buy-in-carry p.r %demo %other p1)) [%other p1])))))
      (t "and leaves nothing behind" =/(r (buy-in-carry bi1 %demo %other p1) !(~(has by r) [%demo p1])))
      ::  ====================================================
      ::  FINDING 10: THE RELAY IS NOT THE PROOF OF PAYMENT.
      ::  With an auction contract set, %lot-paid ASKS both nodes;
      ::  without one, only a sandbox pays at once.
      ::  ====================================================
      (t "sandbox, no contract: paid at once, as before" =([%& %now] (lot-paid-why & 0x0 ~ '' '' ~m5 now)))
      (t "live, no contract: refused, never paid on the relay's word" ?=([%| *] (lot-paid-why | 0x0 ~ 'a' 'b' ~m5 now)))
      (t "contract set: ASK the nodes, even in a sandbox" =([%& %ask] (lot-paid-why & 0xa0c7 ~ 'http://a' 'http://b' ~m5 now)))
      (t "contract set, live: ask" =([%& %ask] (lot-paid-why | 0xa0c7 ~ 'http://a' 'http://b' ~m5 now)))
      (t "contract set, no second node: refused" ?=([%| *] (lot-paid-why | 0xa0c7 ~ 'http://a' '' ~m5 now)))
      (t "an ask already in flight: refused" ?=([%| *] (lot-paid-why | 0xa0c7 `now 'http://a' 'http://b' ~m5 (add now ~m1))))
      (t "a stale ask may be sent again" =([%& %ask] (lot-paid-why | 0xa0c7 `now 'http://a' 'http://b' ~m5 (add now ~m6))))
      (t "the call is collected(uint256) on auction 7" =("0x77e840ed{(reap 63 '0')}7" (collected-call 7)))
      (t "only exactly 1 is collected" &(=(`%.y (used-of `1)) =(`%.n (used-of `0)) =(~ (used-of `12)) =(~ (used-of ~))))
      ::  ====================================================
      ::  FINDING 14: A DENIED AGENT STOPS LISTENING.  Before the fix
      ::  there was no ++deny-kicks and %deny sent no card at all.
      ::  p1 is %demo's agent; p2 was, and has been denied.
      ::  ====================================================
      (t "a denied agent is kicked off its app" =(~[[p2 /app/demo]] (deny-kicks hs (my ~[[p1 (silt `(list role)`~[[%app-agent %demo]])]]) ~[[p1 /app/demo] [p2 /app/demo]])))
      (t "the agent still listed is not" =(~ (deny-kicks hs (my ~[[p1 (silt `(list role)`~[[%app-agent %demo]])]]) ~[[p1 /app/demo]])))
      (t "an agent of another app is kicked off this one" =(~[[p1 /app/other]] (deny-kicks hs (my ~[[p1 (silt `(list role)`~[[%app-agent %demo]])]]) ~[[p1 /app/other]])))
      (t "this ship may always listen" =(~ (deny-kicks hs ~ ~[[hs /app/demo]])))
      (t "a ship's own notices are not an app's" =(~ (deny-kicks hs ~ ~[[p2 /notice/(scot %p p2)] [p2 /confirm/(scot %p p2)]])))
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
