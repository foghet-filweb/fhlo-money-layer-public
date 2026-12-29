=/  m  (strand ,vase)
;<  ~  bind:m  (send-raw-card [%pass /part-b %agent [~doznec-sampel-binzod %fhlo-escrow] %poke %noun !>([%buy-in %room1 ~sampel-binzod 1])])
;<  r=(unit tang)  bind:m
  =/  n  (strand ,(unit tang))
  ^-  form:n
  |=  tin=strand-input:rand
  ?+  in.tin  `[%skip ~]
    ~  `[%wait ~]
    [~ %agent * %poke-ack *]
  ?.  =(/part-b wire.u.in.tin)  `[%skip ~]
  `[%done p.sign.u.in.tin]
  ==
?~  r  (pure:m !>(`wall`~["FAIL B: accepted"]))
(pure:m !>(`wall`~["PASS B: livehost refused: {?~(u.r "no reason" (zing (join " | " (turn u.r |=(t=tank ~(ram re t))))))}"]))
