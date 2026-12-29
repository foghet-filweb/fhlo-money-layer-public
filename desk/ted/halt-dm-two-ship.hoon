::  ted/halt-dm-two-ship: a halted ship gets a Tlon DM from the host (§31).
::
::    tools/halt-dm-two-ship.sh drives it.  The host runs the ledger and
::    Tlon; the player runs Tlon and nothing of ours.  %read runs on the
::    player and looks in the player's OWN Tlon, at its DM with the host.
::    Every mode prints one verdict line, `OK: ...` or `BAD: ...`.
::
::    -fhlo!halt-dm-two-ship [%setup ~sampel-marwes]              host
::    -fhlo!halt-dm-two-ship [%ask ~sampel-marwes ~['a']]         host
::    -fhlo!halt-dm-two-ship [%halt ~['a'] 'why']                 host
::    -fhlo!halt-dm-two-ship [%halt-all 'why']                    host
::    -fhlo!halt-dm-two-ship [%read ~zod 1 'part of the newest']  player
::
/-  spider, *fhlo-escrow
/+  *strandio
=,  strand=strand:spider
|%
+$  arg
  $%  [%setup who=ship]
      [%ask who=ship ids=(list @t)]
      [%halt ids=(list @t) why=@t]
      [%halt-all why=@t]
      [%read host=ship count=@ud part=@t]
  ==
+$  memo  [text=@t by=@p sent=@da]
::  poke our %fhlo-escrow; ~ on ack, the nack's tang on refusal
::
++  try
  |=  =cage
  =/  m  (strand ,(unit tang))
  ^-  form:m
  ;<  our=@p  bind:m  get-our
  ;<  ~  bind:m
    (send-raw-card %pass /hdm %agent [our %fhlo-escrow] %poke cage)
  ^-  form:m
  |=  tin=strand-input:strand
  ?+  in.tin  `[%skip ~]
      ~  `[%wait ~]
      [~ %agent * %poke-ack *]
    ?.  =(/hdm wire.u.in.tin)  `[%skip ~]
    `[%done p.sign.u.in.tin]
  ==
::
++  ac  |=(a=action `cage`[%fhlo-escrow-action !>(a)])
++  ad  |=(a=admin `cage`[%fhlo-escrow-admin !>(a)])
::  every poke in order; the number of the first one refused, if any
::
++  tries
  |=  l=(list cage)
  =/  m  (strand ,(unit [@ud tang]))
  =/  n  1
  |-  ^-  form:m
  ?~  l  (pure:m ~)
  ;<  r=(unit tang)  bind:m  (try i.l)
  ?^  r  (pure:m `[n u.r])
  $(l t.l, n +(n))
::  every plain message in a Tlon reply, whatever is wrapped around it:
::  [content author sent], where content is one line of text.  This desk
::  has none of Tlon's types.
::
++  memos
  |=  n=*
  ^-  (list memo)
  ?@  n  ~
  =/  hit=?  ?=([[[%inline @ ~] ~] @ @] n)
  ?:  hit  [;;(memo [-<+<.n +.n]) ~]
  (weld $(n -.n) $(n +.n))
--
^-  thread:spider
|=  arg=vase
=/  m  (strand ,vase)
^-  form:m
=/  a  ;;(^arg +.q.arg)
;<  our=@p  bind:m  get-our
=/  done
  |=  out=tape
  =/  n  (strand ,vase)
  ^-  form:n
  %-  (slog leaf+out ~)
  (pure:n !>(out))
=/  judge
  |=  [what=tape l=(list cage)]
  =/  n  (strand ,vase)
  ^-  form:n
  ;<  r=(unit [n=@ud t=tang])  bind:n  (tries l)
  ?~  r  (done "OK: {what}")
  %-  (slog t.u.r)
  (done "BAD: {what}, poke {<n.u.r>} refused")
?-    -.a
    %setup
  %+  judge  "setup for {(scow %p who.a)}"
  :~  (ad [%allow our (silt `(list role)`~[%airdrop %top-up %withdrawal])])
      (ad [%set-permit-domain 11.155.111 0xbeef.0001])
      (ad [%set-withdrawal-signer `0x1234.5678])
      (ad [%set-link-sig |])
      (ad [%set-withdraw-sig |])
      (ac [%claim-airdrop who.a &])
      (ac [%link 0xcafe who.a ~])
      (ad [%set-hold ~d1])
  ==
::
    %ask
  %+  judge  "{(scow %p who.a)} has {<(lent ids.a)>} more waiting"
  %+  turn  ids.a
  |=(id=@t (ac [%withdraw-request id who.a (mul 5 (pow 10 18)) ~ 0]))
::
    %halt
  (judge "halt {<ids.a>}" ~[(ac [%withdraw-halt `(silt ids.a) why.a])])
::
    %halt-all
  (judge "halt all that wait" ~[(ac [%withdraw-halt ~ why.a])])
::
    %read
  ::  the DM crosses the network, so look every three seconds, 60 times
  =/  left  60
  |-  ^-  form:m
  ;<  ask=(set ship)  bind:m  (scry (set ship) /gx/chat/dm/invited/noun)
  ;<  got=(list memo)  bind:m
    =/  n  (strand ,(list memo))
    ?.  (~(has in ask) host.a)  (pure:n ~)
    ;<  raw=*  bind:n
      (scry * /gx/chat/v4/dm/(scot %p host.a)/writs/newest/20/heavy/noun)
    (pure:n (memos raw))
  =/  l=(list memo)
    (sort ~(tap in (silt got)) |=([x=memo y=memo] (gth sent.x sent.y)))
  ?:  &((lth (lent l) count.a) !=(0 left))
    ;<  ~  bind:m  (sleep ~s3)
    $(left (dec left))
  ::  a little longer, so that one too many would be seen
  ?:  &(!=(0 left) =(count.a (lent l)))
    ;<  ~  bind:m  (sleep ~s10)
    $(left 0)
  ?~  l  (done "BAD: no DM from {(scow %p host.a)}")
  %-  (slog (turn l |=(d=memo leaf+"DM from {(scow %p by.d)}: {(trip text.d)}")))
  =/  fits=?
    ?&  =(count.a (lent l))
        (levy `(list memo)`l |=(d=memo =(host.a by.d)))
        ?=(^ (find (trip part.a) (trip text.i.l)))
    ==
  (done "{?:(fits "OK" "BAD")}: {<(lent l)>} DM from {(scow %p host.a)}, wanted {<count.a>}")
==
