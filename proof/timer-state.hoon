::  proof/timer-state.hoon (S178, read-only): every auction's phase, with
::  close-at for an open one, and %fhlo-auction's behn timers by wire
::  (sweep, close with each auction id, verify-retry), from behn's
::  /debug/timers.  Run it
::  through fhlo-click.sh's fill (drops these lines: click -i joins lines).
::
=/  m  (strand ,vase)
;<  =bowl:rand  bind:m  get-bowl
=/  pa  /(scot %p our.bowl)/fhlo-auction/(scot %da now.bowl)
=/  ids  .^((list @ud) %gx (weld pa /ids/noun))
=/  op  .^((list [n=@ud close-at=@da deadline=@ud]) %gx (weld pa /open/noun))
=/  ts  ;;((list [@da (list path)]) .^(* %bx /(scot %p our.bowl)//(scot %da now.bowl)/debug/timers))
=/  rows=(list [a=@da t=tape])  (turn ts |=([a=@da d=(list path)] [a (spud (zing d))]))
=/  mine  (skim rows |=([a=@da t=tape] ?=(^ (find "/gall/use/fhlo-auction/" t))))
=/  sw  (skim mine |=([a=@da t=tape] ?=(^ (find "/sweep" t))))
=/  cl  (skim mine |=([a=@da t=tape] ?=(^ (find "/close/" t))))
=/  vr  (skim mine |=([a=@da t=tape] ?=(^ (find "/verify-retry/" t))))
=/  cid=(list tape)
  %+  turn  cl
  |=  [a=@da t=tape]
  ^-  tape
  =/  i  (find "/close/" t)
  ?~  i  "?"
  =/  r  (slag (add u.i 7) t)
  =/  k  (find "/" r)
  ?~(k r (scag u.k r))
=/  ph  |=(n=@ud .^(@tas %gx (weld pa /phase/(scot %ud n)/noun)))
=/  ol  |=(n=@ud (skim op |=([k=@ud *] =(k n))))
%-  pure:m
!>  ^-  wall
%+  weld
  %+  turn  ids
  |=  n=@ud
  ^-  tape
  =/  o  (ol n)
  ?~  o  "auction {(a-co:co n)} {(trip (ph n))}"
  "auction {(a-co:co n)} {(trip (ph n))} close-at {(scow %da close-at.i.o)} {?:((lte close-at.i.o now.bowl) "PAST" "future")}"
:~  "now {(scow %da now.bowl)}"
    "timers sweep {(a-co:co (lent sw))}"
    "timers close {(a-co:co (lent cl))}"
    "timers close-ids{(zing (turn cid |=(t=tape " {t}")))}"
    "timers verify-retry {(a-co:co (lent vr))}"
    "timers other {(a-co:co (sub (lent mine) :(add (lent sw) (lent cl) (lent vr))))}"
==
