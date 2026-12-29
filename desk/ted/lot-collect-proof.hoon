::  ted/lot-collect-proof: red-team finding 10, end to end on a fake ship
::
::    %lot-paid used to credit a whole lot out of the Reserve on the word
::    of one agent, fhlo-collect.  With the auction payment contract set
::    (%set-auction-contract) it only ASKS: both nodes read
::    collected(auction) on that contract, and the lot is credited only
::    when both say true.  A sandbox with no contract pays as before.
::
::    It needs two throwaway nodes that exit by themselves (no kill):
::
::      python3 -I tools/collect-node.py 8733 1 900 &   (collected: true)
::      python3 -I tools/collect-node.py 8734 0 900 &   (collected: false)
::
::    then, in the dojo:  -fhlo!lot-collect-proof
::
/-  spider, *fhlo-escrow
/+  *strandio, *fhlo-escrow
=,  strand=strand:spider
|%
+$  res  [ok=? why=tape]
++  rm    (strand ,res)
++  yes    'http://127.0.0.1:8733/'
++  yes2   'http://127.0.0.1:8733/?second'
++  nay    'http://127.0.0.1:8734/'
++  nay2   'http://127.0.0.1:8734/?second'
++  con    ^~(`@ux`0xa0c7.0001)
++  one   ^~((pow 10 18))
++  f     |=(n=@ud (mul n one))
++  lot   ^~((f 6.162))
++  p1    ~sampel-palnet
++  p2    ~sampel-marper
++  roles
  ^-  (set role)
  (silt `(list role)`~[%auction %auction-pay])
++  pass  `res`[& ~]
++  fail  |=(why=tape `res`[| why])
::
++  try
  |=  =cage
  =/  m  (strand ,(unit tang))
  ^-  form:m
  ;<  our=@p  bind:m  get-our
  ;<  ~  bind:m
    (send-raw-card %pass /proof %agent [our %fhlo-escrow] %poke cage)
  ^-  form:m
  |=  tin=strand-input:strand
  ?+  in.tin  `[%skip ~]
      ~  `[%wait ~]
      [~ %agent * %poke-ack *]
    ?.  =(/proof wire.u.in.tin)  `[%skip ~]
    `[%done p.sign.u.in.tin]
  ==
::
++  say  |=(t=tang ?~(t "no reason" ~(ram re i.t)))
::
++  expect
  |=  [want-ack=? =cage]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  r=(unit tang)  bind:m  (try cage)
  ?:  want-ack
    ?~  r  (pure:m pass)
    (pure:m (fail "unexpected refusal of %{(trip p.cage)}: {(say u.r)}"))
  ?~  r  (pure:m (fail "%{(trip p.cage)} was accepted, expected refusal"))
  (pure:m pass)
::
++  ok   |=(a=action (expect & %fhlo-escrow-action !>(a)))
++  no   |=(a=action (expect | %fhlo-escrow-action !>(a)))
++  aok  |=(a=admin (expect & %fhlo-escrow-admin !>(a)))
++  ano  |=(a=admin (expect | %fhlo-escrow-admin !>(a)))
::
++  bal
  |=  [p=path want=@ud]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  got=amount  bind:m
    (scry amount (weld /gx/fhlo-escrow/balance (snoc p %noun)))
  ?:  =(want base.got)  (pure:m pass)
  (pure:m (fail "{<p>}: want {(a-co:co want)}, got {(a-co:co base.got)}"))
::
++  then
  |=  [prior=res steps=(list form:rm)]
  =/  m  (strand ,res)
  ^-  form:m
  ?.  ok.prior  (pure:m prior)
  (all steps)
++  nap
  =/  m  (strand ,res)
  ^-  form:m
  ;<  ~  bind:m  (sleep ~s5)
  (pure:m pass)
::
++  all
  |=  steps=(list form:rm)
  =/  m  (strand ,res)
  ^-  form:m
  ?~  steps  (pure:m pass)
  ;<  r=res  bind:m  i.steps
  ?.  ok.r  (pure:m r)
  (all t.steps)
::
++  inv
  =/  m  (strand ,res)
  ^-  form:m
  ;<  t=totals  bind:m  (scry totals /gx/fhlo-escrow/totals/noun)
  ?:  &(i1.t i2.t i3.t)  (pure:m pass)
  (pure:m (fail "invariants i1={<i1.t>} i2={<i2.t>} i3={<i3.t>}"))
--
::
^-  thread:spider
|=  arg=vase
=/  m  (strand ,vase)
^-  form:m
;<  our=@p  bind:m  get-our
::  A. a sandbox with no contract set pays at once, as it always did
;<  ra=res  bind:m
  %-  all
  :~  (aok [%reset ~])
      (aok [%allow our roles])
      (ok [%lot-pending 1 p2])
      (ok [%lot-paid 1 0])
      (bal /player/[(scot %p p2)] lot)
      inv
  ==
::  B. the contract is set and both nodes say collected: the ask moves
::  nothing, a second ask while it is in flight is refused, and the
::  answer credits the lot once
;<  rb=res  bind:m
  %+  then  ra
  :~  (aok [%set-auction-contract con])
      (aok [%set-rpc yes])
      (aok [%set-rpc-2 yes2])
      (ok [%lot-pending 2 p1])
      (ok [%lot-paid 2 0])
      (bal /player/[(scot %p p1)] 0)
      (no [%lot-paid 2 0])
      nap
      (bal /player/[(scot %p p1)] lot)
      (no [%lot-paid 2 0])
      inv
  ==
::  C. the nodes disagree (true / false): nothing is credited, the lot
::  stays pending and may be asked about again
;<  rc=res  bind:m
  %+  then  rb
  :~  (aok [%set-rpc-2 nay2])
      (ok [%lot-pending 3 p1])
      (ok [%lot-paid 3 0])
      nap
      (bal /player/[(scot %p p1)] lot)
      inv
  ==
::  D. both nodes say NOT collected: nothing is credited, and
::  %lot-default can still close the lot
;<  rd=res  bind:m
  %+  then  rc
  :~  (aok [%set-rpc nay])
      (ok [%lot-paid 3 0])
      nap
      (bal /player/[(scot %p p1)] lot)
      (ok [%lot-default 3])
      (no [%lot-paid 3 0])
      inv
  ==
;<  e=res  bind:m  (aok [%reset ~])
;<  g=res  bind:m  (aok [%deny our])
=/  out=wall
  :~  ?:(ok.ra "PASS  A. sandbox, no contract: the lot is paid at once" "FAIL  A. {why.ra}")
      ?:(ok.rb "PASS  B. both nodes say collected: credited once, only after they answer" "FAIL  B. {why.rb}")
      ?:(ok.rc "PASS  C. the nodes disagree: nothing credited" "FAIL  C. {why.rc}")
      ?:(ok.rd "PASS  D. both say not collected: nothing credited; %lot-default closes it" "FAIL  D. {why.rd}")
      ?:(&(ok.e ok.g) "cleanup: %reset, %deny our" "FAIL  cleanup")
      ?:(&(ok.ra ok.rb ok.rc ok.rd ok.e ok.g) "ALL PASS" "FAIL")
  ==
%-  (slog (turn out |=(l=tape leaf+l)))
(pure:m !>(out))
