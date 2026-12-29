::  bid/bid-poke.hoon: runs on the BIDDERs ship through click -k
::  (khan-eval, %base subject; nothing is installed on the bidder).
::  bid.sh fills in the @@...@@ fields.  Pokes the auction ships
::  %fhlo-auction with [%bid n amount bid] from our own ship (src is the
::  bidder), waits for the ack, and prints the fingerprint the auction
::  logs, (sham n amount bid), computed here (A9).
::  (scripts/fhlo-click.sh drops these comment lines: click -i joins lines)
::
=/  m  (strand ,vase)
=/  to=ship      (slav %p '@@AUCTION-SHIP@@')
=/  n=@ud        (rash '@@N@@' dem)
=/  amount=@ud   (rash '@@AMOUNT@@' dem)
=/  bid=@t       '@@BID@@'
=/  fp=@uv       (sham n amount bid)
;<  ~  bind:m
  (send-raw-card [%pass /fhlo-bid %agent [to %fhlo-auction] %poke %fhlo-auction-action !>([%bid n amount bid])])
;<  r=(unit tang)  bind:m
  =/  k  (strand ,(unit tang))
  ^-  form:k
  |=  tin=strand-input:rand
  ?+  in.tin  `[%skip ~]
    ~  `[%wait ~]
    [~ %agent * %poke-ack *]
  ?.  =(/fhlo-bid wire.u.in.tin)  `[%skip ~]
  `[%done p.sign.u.in.tin]
  ==
?~  r
  (pure:m !>(`wall`~["ACCEPTED auction {(a-co:co n)}" "fingerprint {(scow %uv fp)}"]))
::  a nack from another ship starts with a poke-ack line; the reason follows
=/  lines  (skip (turn u.r |=(t=tank ~(ram re t))) |=(l=tape =("poke-ack" l)))
=/  why  ?~(lines "no reason given" i.lines)
(pure:m !>(`wall`~["REFUSED auction {(a-co:co n)}: {why}"]))
