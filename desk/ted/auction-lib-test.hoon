::  ted/auction-lib-test: unit checks for lib/fhlo-auction (no state, no pokes)
::
::    Signatures below were made by ethers wallet.signMessage with the
::    public hardhat dev key #2 (0x3C44...93BC); test data only.
::
/-  spider, *fhlo-auction
/+  *strandio, *fhlo-auction
=,  strand=strand:spider
|%
++  dev   0x3c44.cddd.b6a9.00fa.2b58.5dd2.99e0.3d12.fa42.93bc
++  sig1
  0x9.d859.29c1.0743.ce0a.eeaa.36ec.5c0a.0822.eab8.26d3.ea4d.5e2f.7358.7c23.27dd.a44c.1749.431b.648a.faa1.3bb4.75f2.e9d7.40c5.f80a.0e6e.5e64.e9bb.7d7a.5aa5.feda.b91c
++  sig2
  0x45.a41b.8b01.7428.d7fd.712d.a35f.26b6.c3a4.dbfa.6ad4.9714.3bd9.5c11.95b6.aa91.1418.23c6.b8fb.7507.fe78.fce5.3a77.5a01.7222.f362.ed92.1b46.842f.7555.5801.e5ea.871c
++  bid-json
  '{"auctionId":"7","payer":"0x3C44CdDdB6a900fa2b585dd299e03d12FA4293BC","maxPrice":"600000000","deadline":"1795000600","bidSignature":"0x09d85929c10743ce0aeeaa36ec5c0a0822eab826d3ea4d5e2f73587c2327dda44c1749431b648afaa13bb475f2e9d740c5f80a0e6e5e64e9bb7d7a5aa5fedab91c","permit":{"value":"600000000","deadline":"1795000600","v":28,"r":"0x01","s":"0x02"}}'
++  t
  |=  [name=tape ok=?]
  ^-  tape
  ?:(ok "PASS  {name}" "FAIL  {name}")
--
^-  thread:spider
|=  arg=vase
=/  m  (strand ,vase)
^-  form:m
=/  m1  (link-message ~zod 0)
=/  m2  (link-message ~doznec-sampel-binzod 12)
=/  pb  (parse-bid bid-json)
=/  e   ~[[~zod 600.000.000] [~nec 450.000.000]]
=/  out=wall
  :~  (t "link message text" =(m1 'Link ~zod to Fhloston, nonce 0'))
      (t "recover sig1 = dev wallet" =(`dev (recover (personal-hash m1) sig1)))
      (t "recover sig2 = dev wallet" =(`dev (recover (personal-hash m2) sig2)))
      (t "sig1 on another message != dev" !=(`dev (recover (personal-hash m2) sig1)))
      (t "tampered sig != dev" !=(`dev (recover (personal-hash m1) (mix 0xff00 sig1))))
      (t "garbage sig -> ~ or other" !=(`dev (recover (personal-hash m1) 0x1234)))
      (t "parse-bid fields" =(pb `[7 dev 600.000.000 1.795.000.600 600.000.000 1.795.000.600]))
      (t "parse-bid rejects junk" =(~ (parse-bid '{"auctionId":"x"}')))
      (t "parse-bid rejects non-json" =(~ (parse-bid 'nope')))
      (t "E2 600/450 pays 450" =(`[~zod 450.000.000] (clear e reserve-price)))
      (t "E3 single 500 pays 308.10" =(`[~zod 308.100.000] (clear ~[[~zod 500.000.000]] reserve-price)))
      (t "E4 single 200 no sale" =(~ (clear ~[[~zod 200.000.000]] reserve-price)))
      (t "E5 2,000,000/1,500,000 pays 1,500,000" =(`[~nec 1.500.000.000.000] (clear ~[[~zod 1.500.000.000.000] [~nec 2.000.000.000.000]] reserve-price)))
      (t "second below reserve pays reserve" =(`[~nec 308.100.000] (clear ~[[~zod 100.000.000] [~nec 400.000.000]] reserve-price)))
      (t "tie goes to the HIGHER @p" =(`[~nec 500.000.000] (clear ~[[~nec 500.000.000] [~zod 500.000.000]] reserve-price)))
      (t "no bids no sale" =(~ (clear ~ reserve-price)))
      (t "fingerprint is sham of the poke fields" =((fingerprint 7 600.000.000 bid-json) (sham 7 600.000.000 bid-json)))
      (t "unix round trip" =(~2026.11.18..12.00.00 (from-unix (unix ~2026.11.18..12.00.00))))
      (t "unix epoch" =(0 (unix ~1970.1.1)))
      (t "hex-64 pads" =('0x00000000000000000000000000000000000000000000000000000000000000ab' (hex-64 0xab)))
      ::  the banned-bidder list (Mike, 12 December; worded 17 December)
      (t "a ship not on the list may bid" =(~ (bar-why ~)))
      (t "a listed ship gets Mike's words" =(`(unit tape)`[~ "This ship can't bid. It won an earlier lot and didn't pay."] (bar-why `3)))
      (t "the refusal names no auction" =((bar-why `1) (bar-why `99)))
      ::  the live bid form's read (Mike, 17 December)
      (t "one lot is 6,162 tokens" =(6.162 lot-tokens))
      (t "0.05 a token is the reserve itself" =(reserve-price (most-to-pay 50.000)))
      (t "1 USDC a token is 6,162 USDC" =(6.162.000.000 (most-to-pay 1.000.000)))
      (t "nothing typed yet is nothing" =(0 (most-to-pay 0)))
      (t "base units print as USDC" =("308.100000" (usd-text 308.100.000)))
      (t "and pad to six places" =("0.050000" (usd-text 50.000)))
      (t "the sentence the form prints" =('0.050000 x 6,162 = 308.100000 USDC, the most you could pay (the winner pays the second-highest bid).' (most-text 50.000)))
  ==
=/  bad  (lien out |=(l=tape =("FAIL" (scag 4 l))))
=.  out  (snoc out ?:(bad "FAIL" "ALL PASS"))
%-  (slog (turn out |=(l=tape leaf+l)))
(pure:m !>(out))
