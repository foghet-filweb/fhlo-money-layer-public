::  ted/confirm-proof: rule 45 (the in-app Confirm) wired through the
::  live agent, on one fake ship.
::
::    tools/confirm-eval.py proves the pure arms with no ship.  This
::    proves the WIRING: the poke gates, the panel on /x/confirm, the
::    vault, the balances.  One ship is enough for the spoof, because
::    ++confirm-why compares src.bowl with the payer the REQUEST names:
::    a panel naming ~sampel-palnet, confirmed by our own ship, is the
::    spoof (proof/ship-runs-20261217.txt section 7).
::
::    k1  the app asks: a panel for our, readable at /x/confirm/[our],
::        and nothing moves
::    k2  a panel naming another payer, confirmed by our: refused, and
::        that payer's balance does not move
::    k3  the payer's own confirm: receipt in the vault, panel gone,
::        balances moved by exactly the amount; the same nonce again,
::        as a confirm and as a new ask, refused (replay)
::    k4  a panel already expired, or expiring past 30 minutes: refused
::
::    Resets the sandbox ledger first; prints one line per check and
::    ALL PASS only if every one passed.
::
/-  spider, *fhlo-escrow
/+  *strandio, *fhlo-escrow
=,  strand=strand:spider
|%
+$  res  [ok=? why=tape]
++  rm   (strand ,res)
++  one  ^~((pow 10 18))
++  nocap  ^~((pow 10 40))
++  f    |=(n=@ud (mul n one))
++  claim  (f 6.162)
++  p1    ~sampel-palnet
++  p2    ~sampel-marsev
::  throwaway keys (also in escrow-proof): the vendors' own wallets
++  vkey  ^~(`@ux`0x0)
++  wkey  ^~(`@ux`0x0)
++  vadr  ^~((key-address vkey))
++  wadr  ^~((key-address wkey))
++  vsig
  |=  [key=@ux app=@tas id=@t buyer=ship vendor=ship amt=@ud what=sale]
  ^-  (unit receipt-sig)
  `(sign-digest key (purchase-digest app id buyer vendor amt what))
++  pass  `res`[& ~]
++  fail  |=(why=tape `res`[| why])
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
++  expect
  |=  [want-ack=? =cage]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  r=(unit tang)  bind:m  (try cage)
  ?:  want-ack
    ?~  r  (pure:m pass)
    =/  why  ?~(u.r "no reason" ~(ram re i.u.r))
    (pure:m (fail "unexpected refusal of %{(trip p.cage)}: {why}"))
  ?~  r  (pure:m (fail "%{(trip p.cage)} {<-.q.q.cage>} was accepted, expected refusal"))
  (pure:m pass)
++  ok   |=(a=action (expect & %fhlo-escrow-action !>(a)))
++  no   |=(a=action (expect | %fhlo-escrow-action !>(a)))
++  aok  |=(a=admin (expect & %fhlo-escrow-admin !>(a)))
++  bal
  |=  [a=account want=@ud]
  =/  m  (strand ,res)
  ^-  form:m
  =/  p=path
    ?+  -.a  !!
      %player  /player/(scot %p who.a)
      %app     /app/[app.a]/(scot %p who.a)
    ==
  ;<  got=amount  bind:m
    (scry amount (weld /gx/fhlo-escrow/balance (snoc p %noun)))
  ?:  =(want base.got)  (pure:m pass)
  (pure:m (fail "{<a>} holds {<base.got>}, wanted {<want>}"))
::  the vault's receipt count
++  vc
  |=  want=@ud
  =/  m  (strand ,res)
  ^-  form:m
  ;<  got=@ud  bind:m  (scry @ud /gx/fhlo-escrow/vault/count/noun)
  ?:  =(want got)  (pure:m pass)
  (pure:m (fail "vault holds {<got>} receipts, wanted {<want>}"))
::  the panels /x/confirm/[who] shows: their keys, exactly
++  panels
  |=  [who=ship want=(list @t)]
  =/  m  (strand ,res)
  ^-  form:m
  ;<  l=(list panel)  bind:m
    (scry (list panel) /gx/fhlo-escrow/confirm/(scot %p who)/noun)
  =/  got=(list @t)  (turn l |=(p=panel key.p))
  ?:  =((silt got) (silt want))  (pure:m pass)
  (pure:m (fail "/x/confirm/{(scow %p who)} shows {<got>}, wanted {<want>}"))
++  all
  |=  steps=(list form:rm)
  =/  m  (strand ,res)
  ^-  form:m
  ?~  steps  (pure:m pass)
  ;<  r=res  bind:m  i.steps
  ?.  ok.r  (pure:m r)
  $(steps t.steps)
::  a request: our app %shop, id, payer, vendor (signing with key), amount
++  req
  |=  [id=@t who=ship to=ship key=@ux amt=@ud nonce=@t expires=@ud]
  ^-  confirm-req
  :*  %shop  id  who  to  amt  %good  nonce  expires
      (vsig key %shop id who to amt %good)
      ~
  ==
--
^-  thread:spider
|=  arg=vase
=/  m  (strand ,vase)
^-  form:m
;<  our=@p  bind:m  get-our
;<  now=@da  bind:m  get-time
=/  t  (secs now)
=/  soon  (add t 600)
;<  r0=res  bind:m
  %-  all
  :~  (aok [%reset ~])
      ::  §28 off by default: on here, in a sandbox, to prove the kept code
      (aok [%set-ship-moves &])
      (aok [%allow our (silt `(list role)`~[%airdrop %top-up [%app-agent %shop]])])
      (aok [%set-link-sig |])
      (ok [%claim-airdrop our &])
      (ok [%claim-airdrop p1 &])
      (ok [%link vadr p1 ~])
      (ok [%link wadr p2 ~])
      (ok [%move-in %shop our nocap])
      (bal [%app %shop our] claim)
  ==
?.  ok.r0
  %-  (slog leaf+"FAIL  setup: {why.r0}" ~)
  (pure:m !>(|))
::  the vault already holds the setup's own receipts (claims, the move
::  in): every count below is relative to this one
;<  c0=@ud  bind:m  (scry @ud /gx/fhlo-escrow/vault/count/noun)
::  k1: the app asks; a panel, and nothing else
;<  r1=res  bind:m
  %-  all
  :~  (vc c0)
      (ok [%confirm-ask (req 'buy1' our p1 vkey (f 25) 'n1' soon)])
      (panels our ~['shop/n1'])
      (bal [%app %shop our] claim)
      (bal [%app %shop p1] 0)
      (vc c0)
  ==
::  k2: a panel naming p1 as payer, confirmed by our: the spoof
;<  r2=res  bind:m
  %-  all
  :~  (ok [%confirm-ask (req 'buy2' p1 p2 wkey (f 5) 'n2' soon)])
      (panels p1 ~['shop/n2'])
      (no [%confirm %shop 'n2'])
      (panels p1 ~['shop/n2'])
      (bal [%player p1] claim)
      (bal [%app %shop p2] 0)
      (vc c0)
  ==
::  k3: the payer's own confirm, then the same nonce again
;<  r3=res  bind:m
  %-  all
  :~  (ok [%confirm %shop 'n1'])
      (vc +(c0))
      (panels our ~)
      (bal [%app %shop our] (sub claim (f 25)))
      (bal [%app %shop p1] (f 25))
      (no [%confirm %shop 'n1'])
      (no [%confirm-ask (req 'buy1' our p1 vkey (f 25) 'n1' soon)])
      (no [%confirm-ask (req 'buy3' our p1 vkey (f 25) 'n1' soon)])
      (vc +(c0))
      (bal [%app %shop our] (sub claim (f 25)))
  ==
::  k4: expiry, both edges of the 30 minutes
;<  r4=res  bind:m
  %-  all
  :~  (no [%confirm-ask (req 'buy4' our p1 vkey (f 1) 'n4' (sub t 1))])
      (no [%confirm-ask (req 'buy5' our p1 vkey (f 1) 'n5' (add t 1.900))])
      (panels our ~)
      (ok [%confirm-ask (req 'buy6' our p1 vkey (f 1) 'n6' (add t 1.700))])
      (panels our ~['shop/n6'])
  ==
::  leave nothing behind for the next proof: a fresh ledger
;<  rz=res  bind:m  (all ~[(aok [%reset ~]) (aok [%deny our])])
=/  rs=(list [tape res])
  :~  ["k1 the app asks: a panel, nothing moves" r1]
      ["k2 a panel naming another payer, confirmed by our: refused" r2]
      ["k3 the payer's own confirm settles; replay refused" r3]
      ["k4 expired or past 30 minutes: refused" r4]
      ["cleanup: reset, and our holds no role" rz]
  ==
=/  out=wall
  %+  turn  rs
  |=  [n=tape r=res]
  ?:(ok.r "PASS  {n}" "FAIL  {n}: {why.r}")
=/  good  (levy rs |=([* r=res] ok.r))
%-  (slog (turn (snoc out ?:(good "ALL PASS" "SOME FAILED")) |=(l=tape leaf+l)))
(pure:m !>(good))
