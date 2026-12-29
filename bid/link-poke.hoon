::  bid/link-poke.hoon: runs on the BIDDERs ship through click -k
::  (khan-eval, %base subject).  link.sh fills in the @@...@@ fields.
::  Pokes the auction ships %fhlo-auction with [%link wallet sig] from
::  our own ship; sig is the wallets personal_sign of the auction ships
::  link message for us (A3).
::  (scripts/fhlo-click.sh drops these comment lines: click -i joins lines)
::
=/  m  (strand ,vase)
=/  to=ship      (slav %p '@@AUCTION-SHIP@@')
=/  hx           ;~(pfix (jest '0x') (bass 16 (plus hit)))
=/  wallet=@ux   (rash '@@WALLET@@' hx)
=/  sig=@ux      (rash '@@SIG@@' hx)
;<  ~  bind:m
  (send-raw-card [%pass /fhlo-link %agent [to %fhlo-auction] %poke %fhlo-auction-action !>([%link wallet sig])])
;<  r=(unit tang)  bind:m
  =/  k  (strand ,(unit tang))
  ^-  form:k
  |=  tin=strand-input:rand
  ?+  in.tin  `[%skip ~]
    ~  `[%wait ~]
    [~ %agent * %poke-ack *]
  ?.  =(/fhlo-link wire.u.in.tin)  `[%skip ~]
  `[%done p.sign.u.in.tin]
  ==
?~  r  (pure:m !>(`wall`~["LINKED {(scow %ux wallet)}"]))
::  a nack from another ship starts with a poke-ack line; the reason follows
=/  lines  (skip (turn u.r |=(t=tank ~(ram re t))) |=(l=tape =("poke-ack" l)))
=/  why  ?~(lines "no reason given" i.lines)
(pure:m !>(`wall`~["REFUSED link: {why}"]))
