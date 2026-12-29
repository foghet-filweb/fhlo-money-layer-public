::  lib/fhlo-auction: pure arms for %fhlo-auction and %fhlo-collect
::
::    Bid parsing, the fingerprint, Vickrey clearing, unix time, the
::    Ethereum personal_sign check for wallet links (zuse keccak-256 and
::    secp256k1 recovery, as app/azimuth.hoon checks L2 signatures) and
::    and the bidder class.
::
/-  *fhlo-auction
/+  naive
|%
::  unix seconds <-> @da
::
++  unix       |=(d=@da `@ud`(div (sub d ~1970.1.1) ~s1))
++  from-unix  |=(s=@ud `@da`(add ~1970.1.1 (mul s ~s1)))
::  A9: the bidder computes the same value on its own ship
::
++  fingerprint
  |=  [n=@ud amount=@ud json=@t]
  ^-  @uv
  (sham n amount json)
::  '0x...' hex and decimal text to atoms
::
++  hex-to  |=(t=@t `(unit @)`(rush t ;~(pfix (jest '0x') (bass 16 (plus hit)))))
++  dec-to  |=(t=@t `(unit @ud)`(rush t (bass 10 (plus dit))))
++  hex-64  |=(x=@ `@t`(crip (weld "0x" ((x-co:co 64) x))))
++  addr    |=(x=@ `@t`(crip (weld "0x" ((x-co:co 40) x))))
::
::  the sign-bid.js output (A4)
::
+$  parsed
  $:  auction-id=@ud
      payer=@ux
      max-price=@ud
      deadline=@ud
      permit-value=@ud
      permit-deadline=@ud
  ==
++  parse-bid
  |=  t=@t
  ^-  (unit parsed)
  =/  j  (de:json:html t)
  ?~  j  ~
  =/  top
    %.  u.j
    =,  dejs-soft:format
    %-  ot
    :~  'auctionId'^so
        'payer'^so
        'maxPrice'^so
        'deadline'^so
        'bidSignature'^so
        'permit'^(ot ~['value'^so 'deadline'^so 'v'^ni 'r'^so 's'^so])
    ==
  ?~  top  ~
  =/  [aid=@t pay=@t max=@t dl=@t sig=@t pv=@t pd=@t v=@ud r=@t s=@t]  u.top
  =/  a   (dec-to aid)
  =/  p   (hex-to pay)
  =/  mx  (dec-to max)
  =/  d   (dec-to dl)
  =/  vv  (dec-to pv)
  =/  vd  (dec-to pd)
  ?.  ?&  ?=(^ a)  ?=(^ p)  ?=(^ mx)  ?=(^ d)  ?=(^ vv)  ?=(^ vd)
          ?=(^ (hex-to sig))  ?=(^ (hex-to r))  ?=(^ (hex-to s))
      ==
    ~
  `[u.a u.p u.mx u.d u.vv u.vd]
::
::  clearing (§4.3): highest valid bid wins and pays the second-highest
::  valid bid, or the reserve price if that is higher; no sale if the
::  highest is below the reserve.  A TIE GOES TO THE HIGHER AZIMUTH POINT
::  NUMBER (rule 18; Mike, 13 December 2026), which is what ++clear below
::  has done since 43fc2a7 -- this sentence said "the lower @p" until 17
::  December and was simply wrong about the code under it.
::
++  clear
  |=  [valid=(list [who=ship amount=@ud]) reserve=@ud]
  ^-  (unit [who=ship price=@ud])
  =/  s
    %+  sort  valid
    |=  [a=[who=ship amount=@ud] b=[who=ship amount=@ud]]
    ::  Mike, 13 December 2026: "the higher number wins a bid in the event
    ::  of a tie" -- the higher Azimuth point number, so a tie goes to the
    ::  Little Guy, the later and smaller ship, not to the galaxy.
    ?:  =(amount.a amount.b)  (gth who.a who.b)
    (gth amount.a amount.b)
  ?~  s  ~
  ?:  (lth amount.i.s reserve)  ~
  `[who.i.s (max reserve ?~(t.s 0 amount.i.t.s))]
::
::  WHAT THE BID FORM SHOWS AS THE BIDDER TYPES (Mike, 17 December 2026).
::  One reserve lot is 6,162 FHLO (rule 17), so a price PER TOKEN is a bid
::  for the whole lot: per x 6,162 is THE MOST THE BIDDER COULD PAY.  It is
::  a ceiling and not a price -- the auction is Vickrey, so the winner pays
::  the SECOND-highest bid and the difference comes back with its lock.
::    `per` and every figure below are tUSD base units, 6 dp, like every
::  other amount in this desk: 0.05 USDC a token is 50.000, and the whole
::  lot at that price is 308.100.000, which is ++reserve-price itself.
::
++  lot-tokens  6.162                       ::  FHLO in one reserve lot
++  most-to-pay
  |=  per=@ud
  ^-  @ud
  (mul per lot-tokens)
::  plain digits, no dot grouping: a form prints these, not the dojo
::
++  dec-text
  |=  a=@ud
  ^-  tape
  ?:  =(0 a)  "0"
  =|  out=tape
  |-  ^-  tape
  ?:  =(0 a)  out
  $(a (div a 10), out (weld (trip (add '0' (mod a 10))) out))
::  the six decimal places of a base-unit amount, zeroes and all
::
++  dp-6
  |=  a=@ud
  ^-  tape
  =|  out=tape
  =/  i  6
  |-  ^-  tape
  ?:  =(0 i)  out
  $(i (dec i), a (div a 10), out (weld (trip (add '0' (mod a 10))) out))
::  base units as USDC: 308.100.000 -> "308.100000"
::
++  usd-text
  |=  a=@ud
  ^-  tape
  ;:  weld
    (dec-text (div a 1.000.000))
    "."
    (dp-6 (mod a 1.000.000))
  ==
::  the sentence itself, in Mike's words
::
++  most-text
  |=  per=@ud
  ^-  @t
  %-  crip
  ;:  weld
    (usd-text per)  " x 6,162 = "  (usd-text (most-to-pay per))
    " USDC, the most you could pay (the winner pays the second-highest bid)."
  ==
::
::  THE LOCKED BID (Mike, 12 December 2026).  Pure, so every case below
::  is a unit test in tests/lib/fhlo-auction rather than a thread.
::
::  ++lock-why: may this confirmed lock be recorded?  ~ if so, else why
::  not.  One lock per bidder per auction, placed by the bidder's own
::  linked wallet, out of a transaction no other lock has used.
::
++  lock-why
  |=  $:  have=(unit lock)                  ::  a lock already recorded
          linked=(unit @ux)                 ::  the bidder's linked wallet
          wallet=@ux                        ::  the wallet that locked
          amount=@ud
          seen=?                            ::  this tx already counted
          why-not=(unit tape)               ::  ++eligible's answer
      ==
  ^-  (unit tape)
  ?^  why-not  why-not
  ?:  =(0 amount)  `"a lock of nothing"
  ?:  seen  `"that transaction already backs a lock"
  ?^  have  `"a lock is already recorded for this auction"
  ?~  linked  `"no wallet is linked, so no lock can be matched to a bidder"
  ?.  =(u.linked wallet)
    `"the lock was placed by a wallet that is not the bidder's"
  ~
::  ++bid-lock-why: may this sealed bid rest on this lock?  A bid is
::  refused unless a CONFIRMED lock of at least the bid amount is already
::  recorded for that bidder and that auction.
::
++  bid-lock-why
  |=  [have=(unit lock) wallet=@ux amount=@ud]
  ^-  (unit tape)
  ?~  have  `"no confirmed USDC lock covers this bid"
  ?.  ?=(%held state.u.have)
    `"the lock is {(trip `@tas`state.u.have)}, not held"
  ?.  =(wallet.u.have wallet)
    `"the lock was placed by another wallet"
  ?:  (lth amount.u.have amount)
    `"the lock covers {(a-co:co amount.u.have)}, the bid is {(a-co:co amount)}"
  ~
::  ++at-close: one lock's disposition the moment the auction clears.
::  The winner's pays the clearing price (Vickrey: at most what it bid,
::  and the difference goes back with the rest); everyone else's is
::  released in full, and `pays` stays ~ because they owe nothing.
::
++  at-close
  |=  [lk=lock won=? price=@ud]
  ^-  lock
  ?.  won  lk(state %released, pays ~)
  lk(state %settling, pays `price)
::  ++at-result: what %fhlo-collect's answer does to the winner's lock.
::  %default is the bidder's own failure: the lock is NOT released and
::  the ship is barred for ever.  %void is our failure, so the lock goes
::  back in full.  %held means the relay is still trying.
::
++  at-result
  |=  [lk=lock what=?(%paid %default %held %void)]
  ^-  lock
  ?-  what
    %paid     lk(state %settled)
    %default  lk(state %defaulted)
    %void     lk(state %released, pays ~)
    %held     lk
  ==
::  ++owed: what a lock still has to pay, and what comes back with it
::
++  owed
  |=  lk=lock
  ^-  [pays=@ud returns=@ud]
  ?~  pays.lk  [0 amount.lk]
  [u.pays.lk (sub amount.lk (min amount.lk u.pays.lk))]
::
::  THE BANNED-BIDDER LIST (Mike, 12 December 2026, worded 17 December).
::  A winner that does not pay is written onto the list by ++result the
::  moment %fhlo-collect answers %default, and NO ARM TAKES IT OFF: the
::  loss of bidding rights is permanent.
::
::    The list is the host's own.  It is never published, no ship can
::    scry it, and the refusal below names no auction and no other ship,
::    so a bidder learns that it may not bid and nothing more.
::
++  barred-text  "This ship can't bid. It won an earlier lot and didn't pay."
::  ++bar-why: the lookup.  `had` is what the list holds for this ship --
::  the auction it won and did not pay for -- or ~ if it is not listed.
::  ~ accepts the bid; a tape is the refusal, word for word.
::
++  bar-why
  |=  had=(unit @ud)
  ^-  (unit tape)
  ?~  had  ~
  `barred-text
::
::  ++link-bar-why (red-team finding 15, 18 December 2026): the bar holds
::  the WALLET as well as the ship.  A listed ship may not link again, so
::  the wallet it won with stays tied to it for ever (links are one to
::  one), and no ship may take a wallet whose owner is listed.  `me` is
::  what the list holds for the linking ship; `owner` is ~ for a free
::  wallet, else what the list holds for the ship it is linked to.  The
::  refusal is ++barred-text again: it names no auction and no ship.
::
++  link-bar-why
  |=  [me=(unit @ud) owner=(unit (unit @ud))]
  ^-  (unit tape)
  ?^  me  `barred-text
  ?:  ?=([~ ^] owner)  `barred-text
  ~
::
::  A3: wallet links, Ethereum personal_sign
::
++  link-message
  |=  [who=ship n=@ud]
  ^-  @t
  (crip "Link {(scow %p who)} to Fhloston, nonce {(a-co:co n)}")
::
++  personal-hash
  |=  msg=@t
  ^-  @
  =/  len  (met 3 msg)
  =/  lt=@t  (crip (a-co:co len))
  =/  lb  (met 3 lt)
  %-  keccak-256:keccak:crypto
  :-  (add 26 (add lb len))
  (can 3 ~[[26 '\19Ethereum Signed Message:\0a'] [lb lt] [len msg]])
::  the signer's address, or ~; sig is the 65-byte r|s|v hex as an atom
::
++  recover
  |=  [hash=@ sig=@]
  ^-  (unit @ux)
  =/  v  (end 3 sig)
  =/  s  (cut 3 [1 32] sig)
  =/  r  (cut 3 [33 32] sig)
  =?  v  (gte v 27)  (sub v 27)
  ?:  (gth v 3)  ~
  =/  res
    %-  mule
    |.
    =,  secp256k1:secp:crypto
    =/  pub  (serialize-point (ecdsa-raw-recover hash v r s))
    (end [3 20] (keccak-256:keccak:crypto 64 (rev 3 64 pub)))
  ?:  ?=(%| -.res)  ~
  `p.res
::
::  A5: the bidder class, read from our own %azimuth
::    %pay      galaxy; star or planet on L1 (dominion %l1 or %spawn)
::    %reserve  star or planet on L2
::    %never    moon, comet, or a point our %azimuth does not know
::
++  mint-class
  |=  [our=@p now=@da ship=@p]
  ^-  ?(%pay %reserve %never)
  =/  rank  (clan:title ship)
  ?:  ?=(%czar rank)  %pay
  ?.  ?=(?(%king %duke) rank)  %never
  =/  pt=(unit point:naive)
    .^((unit point:naive) %gx /(scot %p our)/azimuth/(scot %da now)/point/(scot %p ship)/noun)
  ?~  pt  %never
  ?-  dominion.u.pt
    %l1     %pay
    %spawn  %pay
    %l2     %reserve
  ==
--
