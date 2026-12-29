::  ted/grant-two-ship: red-team finding 17 across two ships.
::
::    A planet may poke ITS OWN %grant to ITS OWN moon at the ledger
::    host, with no role and not on the allow-list (lib ++own-act); any
::    other grant, and any other action, from that planet is refused.
::    tools/grant-two-ship.sh drives it: the same thread runs on the
::    host (setup, relay, reads) and on the planet (its own pokes, sent
::    over the network to the host's %fhlo-escrow).  Every mode prints
::    one verdict line, `OK: ...` or `BAD: ...`, for the script to judge.
::
::    -fhlo!grant-two-ship [%setup ~sampel-marwes]           host
::    -fhlo!grant-two-ship [%allow ~[%grant]]                host
::    -fhlo!grant-two-ship [%grant ~zod 'id' p m amt &]      either ship
::    -fhlo!grant-two-ship [%claim ~zod ~sampel-marwes |]    either ship
::    -fhlo!grant-two-ship [%expect ~[[p amt] [m amt]]]      host
::
/-  spider, *fhlo-escrow
/+  *strandio
=,  strand=strand:spider
|%
+$  arg
  $%  [%setup who=ship]
      [%allow roles=(list role)]
      [%grant host=ship id=@t planet=ship moon=ship amt=@ud want=?]
      [%claim host=ship who=ship want=?]
      [%expect want=(list [who=ship base=@ud])]
  ==
::  poke host's %fhlo-escrow; ~ on ack, the nack's tang on refusal
::
++  try
  |=  [host=ship =cage]
  =/  m  (strand ,(unit tang))
  ^-  form:m
  ;<  ~  bind:m
    (send-raw-card %pass /g2s %agent [host %fhlo-escrow] %poke cage)
  ^-  form:m
  |=  tin=strand-input:strand
  ?+  in.tin  `[%skip ~]
      ~  `[%wait ~]
      [~ %agent * %poke-ack *]
    ?.  =(/g2s wire.u.in.tin)  `[%skip ~]
    `[%done p.sign.u.in.tin]
  ==
::
++  judge
  |=  [what=tape want=? r=(unit tang)]
  ^-  tape
  =/  got  ?~(r "ACK" "NACK")
  =/  ok   =(want ?=(~ r))
  "{?:(ok "OK" "BAD")}: {what} -> {got} (wanted {?:(want "ACK" "NACK")})"
::
++  bal
  |=  who=ship
  =/  m  (strand ,@ud)
  ^-  form:m
  ;<  a=amount  bind:m
    (scry amount /gx/fhlo-escrow/balance/player/(scot %p who)/noun)
  (pure:m base.a)
--
^-  thread:spider
|=  arg=vase
=/  m  (strand ,vase)
^-  form:m
::  dojo passes the argument as [~ u=arg]
=/  a  ;;(^arg +.q.arg)
;<  our=@p  bind:m  get-our
=/  done
  |=  out=tape
  =/  n  (strand ,vase)
  ^-  form:n
  %-  (slog leaf+out ~)
  (pure:n !>(out))
?-    -.a
    %setup
  ::  our takes %airdrop, then credits the planet its claim: the
  ::  planet's escrow balance the grants are made out of
  ;<  r1=(unit tang)  bind:m
    %+  try  our
    fhlo-escrow-admin+!>(`admin`[%allow our (silt `(list role)`~[%airdrop])])
  ;<  r2=(unit tang)  bind:m
    (try our fhlo-escrow-action+!>(`action`[%claim-airdrop who.a &]))
  ;<  b=@ud  bind:m  (bal who.a)
  ?.  &(?=(~ r1) ?=(~ r2) !=(0 b))
    (done "BAD: setup ({<?=(~ r1)>} {<?=(~ r2)>}), {(scow %p who.a)} holds {(a-co:co b)}")
  (done "OK: setup, {(scow %p who.a)} holds {(a-co:co b)}")
::
    %allow
  ;<  r=(unit tang)  bind:m
    (try our fhlo-escrow-admin+!>(`admin`[%allow our (silt roles.a)]))
  (done (judge "{(scow %p our)} takes {<roles.a>}" & r))
::
    %grant
  ;<  r=(unit tang)  bind:m
    %+  try  host.a
    fhlo-escrow-action+!>(`action`[%grant id.a planet.a moon.a amt.a])
  %-  done
  %^  judge
      "{(scow %p our)} pokes [%grant {<id.a>} {(scow %p planet.a)} {(scow %p moon.a)} {(a-co:co amt.a)}]"
    want.a
  r
::
    %claim
  ;<  r=(unit tang)  bind:m
    (try host.a fhlo-escrow-action+!>(`action`[%claim-airdrop who.a &]))
  (done (judge "{(scow %p our)} pokes [%claim-airdrop {(scow %p who.a)}]" want.a r))
::
    %expect
  =|  bad=wall
  =|  said=wall
  |-  ^-  form:m
  ?~  want.a
    ?^  bad  (done "BAD: balances {<(flop bad)>}")
    (done "OK: balances {<(flop said)>}")
  ;<  b=@ud  bind:m  (bal who.i.want.a)
  =/  line  "{(scow %p who.i.want.a)}={(a-co:co b)}"
  ?:  =(b base.i.want.a)
    $(want.a t.want.a, said [line said])
  $(want.a t.want.a, bad [(weld line " want {(a-co:co base.i.want.a)}") bad])
==
