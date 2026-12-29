::  tests/lib/fhlo-escrow: unit tests for the kernel's pure ledger rules
::
::    Run on the ship that carries the desk:
::
::      -test /=fhlo-escrow=/tests ~
::
::    Rules 12, 15, 18 and 28 are decided by gates in lib/fhlo-escrow, so
::    they are tested here with no agent, no state, no ship and no
::    network.  ++legs-why is the one that matters most: it is the gate
::    ++commit calls on the legs of EVERY entry before any of them
::    applies, so these are the cases in which the ledger refuses to mint
::    FHLO, to let it leave custody, or to let it come back.
::
/-  *fhlo-escrow
/+  *test, *fhlo-escrow, ad=fhlo-airdrop
::
|%
++  p1     ~sampel-palnet                   ::  a planet
++  p2     ~sampel-marsev                   ::  another planet
++  star   `@p`256                          ::  ~marzod
++  gal    ~zod
++  moon   `@p`(add `@`~sampel-palnet (bex 32))
++  comet  `@p`(bex 100)
++  non    `(unit tape)`~
::  legs, by what rule 28 calls them
::
++  mint      `leg`[~ [%player p1] 100]
++  exit      `leg`[`[%withdrawal-pending p1] [%withdrawn ~] 100]
++  back-in   `leg`[`[%withdrawn ~] [%player p1] 100]
++  ordinary  `leg`[`[%app %demo p1] [%app %demo p2] 100]
::  §12-§14.  Two throwaway secp256k1 scalars, used nowhere but here and
::  in ted/escrow-proof: vkey stands for a VENDOR's own wallet key and
::  skey for the ledger's signer.  Neither is a real key and neither ever
::  leaves this desk.
::
++  vkey  ^~(`@ux`0x0)
++  skey  ^~(`@ux`0x0)
++  bkey  ^~(`@ux`0x0)
++  vadr  ^~((key-address vkey))
++  sadr  ^~((key-address skey))
::  one movement to file: a whole balance into an app (rule 15's first
::  case), as ++commit would hand it to the vault
::
++  in-legs   `(list leg)`~[[`[%player p1] [%app %demo p1] 500]]
++  out-legs  `(list leg)`~[[`[%withdrawal-pending p1] [%withdrawn ~] 500]]
++  t0        `@da`~2026.12.13..12.00.00
::  a registration that wants for nothing (rule 31)
::
++  reg-with
  |=  ein=(unit @t)
  ^-  registration
  :*  %demo
      p1
      %llc
      %ca
      '201912345678'
      'https://bizfileonline.sos.ca.gov/search/business'
      0xabcd.ef01
      'application/pdf'
      ein
  ==
++  good-reg    (reg-with `'88-1234567')
++  no-ein      (reg-with ~)
++  good-badge  `badge`[good-reg t0 p1]
--
::
::    Clay composes a file's top-level hoons with =>, so the constants
::    above are the subject of the tests below.
::
|%
::  rule 12 as amended (Mike, 12 December 2026): a moon may BUY a
::  service and take the signed receipt; it may never SELL one.  So the
::  two sides of a receipt line are different tests.
::
++  test-a-planet-may-buy-and-sell
  ;:  weld
    (expect-eq !>(non) !>((payer-why p1)))
    (expect-eq !>(non) !>((payee-why p1)))
    (expect-eq !>(non) !>((payer-why p2)))
    (expect-eq !>(non) !>((payee-why p2)))
  ==
::
++  test-a-star-or-galaxy-may-buy-and-sell
  ;:  weld
    (expect-eq !>(non) !>((payer-why star)))
    (expect-eq !>(non) !>((payee-why star)))
    (expect-eq !>(non) !>((payer-why gal)))
    (expect-eq !>(non) !>((payee-why gal)))
  ==
::
++  test-a-moon-may-buy
  (expect-eq !>(non) !>((payer-why moon)))
::
++  test-a-moon-may-never-sell
  %+  expect-eq
    !>(`(unit tape)`[~ "{(scow %p moon)} is a moon: a moon may buy a service but never sell one"])
  !>((payee-why moon))
::
++  test-a-comet-neither-buys-nor-sells
  ;:  weld
    (expect-eq !>(`(unit tape)`[~ "{(scow %p comet)} is a comet"]) !>((payer-why comet)))
    (expect-eq !>(`(unit tape)`[~ "{(scow %p comet)} is a comet"]) !>((payee-why comet)))
  ==
::
::  rule 18: only L1 planets, stars and galaxies take a lot
::
++  test-planets-stars-and-galaxies-may-bid
  ;:  weld
    (expect-eq !>(non) !>((bidder-why p1)))
    (expect-eq !>(non) !>((bidder-why star)))
    (expect-eq !>(non) !>((bidder-why gal)))
  ==
::
++  test-a-moon-may-not-bid
  (expect-eq !>(%.y) !>(?=(^ (bidder-why moon))))
::
++  test-a-comet-may-not-bid
  (expect-eq !>(%.y) !>(?=(^ (bidder-why comet))))
::
++  test-what-a-ship-is
  ;:  weld
    (expect-eq !>(%.y) !>((is-moon moon)))
    (expect-eq !>(%.n) !>((is-moon p1)))
    (expect-eq !>(%.y) !>((is-comet comet)))
    (expect-eq !>(%.n) !>((is-comet gal)))
  ==
::
::  rule 28: nothing mints but a confirmed top-off
::
++  test-an-ordinary-entry-may-not-mint
  ;:  weld
    %+  expect-eq
      !>(`(unit tape)`[~ "claim-airdrop may not bring FHLO in from outside"])
    !>((legs-why %claim-airdrop | ~[mint]))
    (expect-eq !>(%.y) !>(?=(^ (legs-why %receipt & ~[mint]))))
    (expect-eq !>(%.y) !>(?=(^ (legs-why %grant & ~[ordinary mint]))))
  ==
::
++  test-a-top-off-may-mint
  ;:  weld
    (expect-eq !>(non) !>((legs-why %top-up | ~[mint])))
    (expect-eq !>(non) !>((legs-why %top-up & ~[mint])))
  ==
::
++  test-test-skew-mints-in-a-sandbox-only
  ;:  weld
    (expect-eq !>(non) !>((legs-why %test-skew & ~[mint])))
    (expect-eq !>(%.y) !>(?=(^ (legs-why %test-skew | ~[mint]))))
  ==
::
::  §9 the sandbox gate, which is what keeps the vault permanent.  %reset
::  throws the WHOLE ledger away -- every receipt, every permit, the
::  journal and the notices -- and keeps only the allow list.  So the one
::  thing that must be true of it is that a ledger with the sandbox off
::  refuses it, and goes on refusing it: nothing in the agent can turn the
::  sandbox back on, because ++fresh is the only arm that writes the flag.
::
++  test-reset-is-refused-when-the-sandbox-is-off
  ;:  weld
    (expect-eq !>(%.y) !>(?=(^ (sandbox-why %reset |))))
    (expect-eq !>("%reset is sandbox-only") !>((need (sandbox-why %reset |))))
    (expect-eq !>(non) !>((sandbox-why %reset &)))
  ==
::
++  test-every-sandbox-only-arm-is-refused-when-the-sandbox-is-off
  ;:  weld
    (expect-eq !>("%test-skew is sandbox-only") !>((need (sandbox-why %test-skew |))))
    (expect-eq !>("%set-wallets is sandbox-only") !>((need (sandbox-why %set-wallets |))))
    %+  expect-eq
      !>("%set-withdrawal-signer is sandbox-only")
    !>((need (sandbox-why %set-withdrawal-signer |)))
    (expect-eq !>(non) !>((sandbox-why %test-skew &)))
  ==
::
::  the build setting itself: a test build is sandboxed, a go-live build
::  is not, and ++on-init passes the negation of it to ++fresh.
::
++  test-a-test-build-is-sandboxed-and-go-live-is-not
  ;:  weld
    ::  a go-live ledger refuses %reset; a test ledger allows it.  Written
    ::  against ++go-live itself, so it holds whichever way the setting is
    ::  built and does not have to be edited on the day it is flipped.
    (expect-eq !>(go-live) !>(?=(^ (sandbox-why %reset !go-live))))
    ::  and the two settings, spelled out, so neither branch is untested
    (expect-eq !>(%.y) !>(?=(^ (sandbox-why %reset !&))))
    (expect-eq !>(non) !>((sandbox-why %reset !|)))
  ==
::
::  rule 28: FHLO leaves custody only by a confirmed withdrawal
::
++  test-only-a-confirmed-withdrawal-leaves-custody
  ;:  weld
    (expect-eq !>(non) !>((legs-why %withdraw-confirm & ~[exit])))
    %+  expect-eq
      !>(`(unit tape)`[~ "only a confirmed withdrawal takes FHLO out of custody"])
    !>((legs-why %receipt & ~[exit]))
    (expect-eq !>(%.y) !>(?=(^ (legs-why %withdraw-request & ~[exit]))))
    (expect-eq !>(%.y) !>(?=(^ (legs-why %transfer & ~[ordinary exit]))))
  ==
::
::  rule 28: and what has left custody never comes back
::
::  §14 amends this one rule, and only for %deposit-confirm: see
::  ++test-a-re-deposit-is-the-one-way-back below.
::
++  test-withdrawn-fhlo-never-comes-back
  =/  why=(unit tape)
    :-  ~
    %+  weld  "FHLO that has left custody comes back only as a "
    "confirmed re-deposit"
  ;:  weld
    (expect-eq !>(why) !>((legs-why %withdraw-confirm & ~[back-in])))
    (expect-eq !>(%.y) !>(?=(^ (legs-why %top-up & ~[back-in]))))
    (expect-eq !>(%.y) !>(?=(^ (legs-why %receipt & ~[ordinary back-in]))))
  ==
::
::  the entries that only shuffle what is already in custody, and the
::  ones that move no FHLO at all (%lot-pending, %lot-default, the admin
::  settings), pass whatever kind they carry
::
++  test-an-ordinary-entry-passes
  ;:  weld
    (expect-eq !>(non) !>((legs-why %receipt & ~[ordinary])))
    (expect-eq !>(non) !>((legs-why %transfer | ~[ordinary ordinary])))
    (expect-eq !>(non) !>((legs-why %lot-pending | ~)))
    (expect-eq !>(non) !>((legs-why %set-permit-window | ~)))
  ==
::
::  §6 the reserve rule, the other gate the agent calls (rule 17)
::
++  test-a-lot-needs-reserve-for-every-pending-lot-plus-one
  =/  lot  ^~((mul 6.162 (pow 10 18)))
  ;:  weld
    (expect-eq !>(non) !>((lot-pending-why lot ~ p1 lot)))
    (expect-eq !>(%.y) !>(?=(^ (lot-pending-why (dec lot) ~ p1 lot))))
    (expect-eq !>(%.y) !>(?=(^ (lot-pending-why (mul 2 lot) (my ~[[2 p1]]) p1 lot))))
  ==
::
::  THE ACTIVE WALLET (Mike, 13 December 2026): a ship may link any
::  number of wallets, and the permit pays the active one.  Two links
::  used to block every withdrawal; now only having none does.
::
++  test-an-active-wallet-may-be-paid
  (expect-eq !>(non) !>((wallet-why `0xdead.beef p1)))
::
++  test-no-active-wallet-is-no-permit
  %+  expect-eq
    !>(`(unit tape)`[~ "{(scow %p p1)} has no active wallet: no permit can be signed"])
  !>((wallet-why ~ p1))
::
++  test-the-zero-address-is-not-a-wallet
  (expect-eq !>(%.y) !>(?=(^ (wallet-why `0x0 p1))))
::
::  §18 RED-TEAM FINDING 1 (17 December 2026): THE SIGNED DESTINATION.
::
::    ++withdraw-why used to be handed the whole `active` map and look
::    the destination up in it, so the address the signature was checked
::    against was whatever was active AT THAT MOMENT -- and ++issue
::    looked it up again, separately, when the permit was signed.  Two
::    lookups of a mutable map, a 24-hour hold between them, and a
::    %withdrawal role holder who could %link and %activate inside it.
::
::    It is handed ONE ADDRESS now, the one the caller has pinned into
::    the withdrawal, and that is the address the signature must match.
::    These are the checks that fail against the old arm and pass
::    against this one.
::
++  test-the-signature-must-match-the-pinned-destination
  ::  this file's own throwaway wallet key, not a fresh one: a scalar past
  ::  the curve order makes ++sign-digest crash rather than refuse, and a
  ::  check that crashes proves nothing about the arm under it
  =/  wadr  (key-address vkey)
  =/  dl    (secs ~2026.12.20)
  =/  sig   (sign-withdraw vkey 'w1' p1 100 wadr dl)
  ;:  weld
    ::  signed for wadr, pinned to wadr: taken
    (expect-eq !>(non) !>((withdraw-why 'w1' p1 100 wadr dl `sig & ~2026.12.19)))
    ::  THE FINDING: the same signature, a DIFFERENT pinned destination.
    ::  The old arm never compared the two -- it compared the signature
    ::  with whatever the active map said -- so a redirected withdrawal
    ::  passed it.  Here it is refused, and named.
    (expect !>(?=(^ (withdraw-why 'w1' p1 100 0xdead.beef dl `sig & ~2026.12.19))))
  ==
::
++  test-a-pinned-destination-of-zero-is-no-wallet
  ::  a ship with no active wallet pins 0x0 and hears the same sentence
  ::  /x/admit uses, rather than having a wallet chosen for it later
  %+  expect-eq
    !>(`(unit tape)`[~ (no-wallet-text p1)])
  !>((withdraw-why 'w1' p1 100 0x0 (secs ~2026.12.20) ~ & ~2026.12.19))
::
++  test-the-pinned-destination-is-inside-the-signed-text
  ::  the destination is one of the five fields the ship signs over, so
  ::  a signature for one address cannot be a signature for another
  =/  dl  (secs ~2026.12.20)
  =/  a   (withdraw-digest 'w1' p1 100 0xaaaa dl)
  =/  b   (withdraw-digest 'w1' p1 100 0xbbbb dl)
  (expect !>(?!(=(a b))))
::
::  §18 RED-TEAM FINDING 1, the other half: NO WALLET MOVES UNDER AN
::  OPEN WITHDRAWAL.  Pinning stops the redirect; this stops the target
::  moving under a request the ship has already been told about.
::
++  test-no-wallet-moves-under-an-open-withdrawal
  =/  shut  (wallet-hold-why "activating a wallet" p1 &)
  ;:  weld
    ::  nothing open: activate away
    (expect-eq !>(non) !>((wallet-hold-why "activating a wallet" p1 |)))
    ::  one open: refused
    (expect !>(?=(^ shut)))
    ::  and the refusal names the way out, so it is usable
    (expect !>(?=(^ (find "%withdraw-cancel" (need shut)))))
  ==
::
::  THE STUCK WITHDRAWAL: when it expires
::
++  test-a-permit-expires-at-its-own-deadline
  ::  the permit's deadline is what the vault itself stops honouring, so
  ::  there is no window in which a refund and a payout are both possible
  =/  dl  (secs ~2026.12.20..12.0.0)
  =/  pm  `permit`[0xdead.beef 100 0xabc dl 0x1 27 0x2 0x3]
  ;:  weld
    (expect-eq !>(~2026.12.20..12.0.0) !>((expires-at ~2026.12.13 `pm ~d7)))
    ::  with no permit ever signed, the ask plus the window
    (expect-eq !>(~2026.12.20) !>((expires-at ~2026.12.13 ~ ~d7)))
  ==
::
++  test-nothing-expires-early
  =/  have  `[who=p1 amt=100 when=~2026.12.13 to=0xdead.beef]
  ;:  weld
    ::  one second before the window runs out
    (expect-eq !>(%.y) !>(?=(^ (expire-why have ~ ~ 'http://node' 'http://other' ~d7 ~m5 ~2026.12.19..23.59.59))))
    ::  one second after it, with a node, the check may start
    (expect-eq !>(non) !>((expire-why have ~ ~ 'http://node' 'http://other' ~d7 ~m5 ~2026.12.20..0.0.1)))
  ==
::
++  test-an-unknown-id-expires-nothing
  %+  expect-eq
    !>(`(unit tape)`[~ "no withdrawal is pending under that id"])
  !>((expire-why ~ ~ ~ 'http://node' 'http://other' ~d7 ~m5 ~2027.1.1))
::
::  with no node there is no check, and with no check nothing is returned
::
++  test-no-node-returns-nothing
  =/  have  `[who=p1 amt=100 when=~2026.12.13 to=0xdead.beef]
  =/  want=(unit tape)
    [~ "no node is configured, so the chain cannot be checked and nothing moves"]
  ;:  weld
    (expect-eq !>(want) !>((expire-why have ~ ~ '' 'http://other' ~d7 ~m5 ~2027.1.1)))
    ::  §16 item 5: and ONE node is not a check either
    (expect !>(?=(^ (expire-why have ~ ~ 'http://node' '' ~d7 ~m5 ~2027.1.1))))
  ==
::
++  test-one-check-at-a-time-until-the-retry
  =/  have  `[who=p1 amt=100 when=~2026.12.13 to=0xdead.beef]
  ;:  weld
    (expect-eq !>(%.y) !>(?=(^ (expire-why have ~ `~2027.1.1 'http://node' 'http://other' ~d7 ~m5 ~2027.1.1..0.4.0))))
    (expect-eq !>(non) !>((expire-why have ~ `~2027.1.1 'http://node' 'http://other' ~d7 ~m5 ~2027.1.1..0.5.1)))
  ==
::
::  WHAT THE CHAIN'S ANSWER MEANS.  Only "never used" sends tokens back.
::
++  test-only-an-unspent-permit-is-refunded
  ;:  weld
    (expect-eq !>(%refund) !>((expire-verdict `%.n)))
    (expect-eq !>(%book) !>((expire-verdict `%.y)))
    (expect-eq !>(%nothing) !>((expire-verdict ~)))
  ==
::
::  READING used(bytes32).  The selector is pinned and derived, and the
::  two must agree; anything that is not exactly 0 or 1 is no answer.
::
++  test-the-used-selector-is-what-keccak-says
  ;:  weld
    (expect-eq !>(`@ux`0xb07c.411f) !>(used-selector))
    (expect-eq !>(used-selector) !>(derive-used))
  ==
::
++  test-the-call-data-names-the-id
  =/  d  (used-call 0xabc1)
  ;:  weld
    ::  "0x" + 8 selector digits + 64 id digits
    (expect-eq !>(74) !>((lent d)))
    (expect-eq !>("0xb07c411f") !>((scag 10 d)))
    (expect-eq !>(%.y) !>(?=(^ (find "0000abc1" d))))
  ==
::
++  test-a-used-permit-reads-used
  %+  expect-eq
    !>(`(unit ?)`[~ %.y])
  !>((read-used '{"jsonrpc":"2.0","id":1,"result":"0x0000000000000000000000000000000000000000000000000000000000000001"}'))
::
++  test-an-unused-permit-reads-unused
  %+  expect-eq
    !>(`(unit ?)`[~ %.n])
  !>((read-used '{"jsonrpc":"2.0","id":1,"result":"0x0000000000000000000000000000000000000000000000000000000000000000"}'))
::
++  test-no-answer-is-not-an-unused-permit
  ;:  weld
    ::  an RPC error
    (expect-eq !>(`(unit ?)`~) !>((read-used '{"jsonrpc":"2.0","id":1,"error":{"code":-32000,"message":"nope"}}')))
    ::  nothing at all
    (expect-eq !>(`(unit ?)`~) !>((read-used '')))
    ::  a short result
    (expect-eq !>(`(unit ?)`~) !>((read-used '{"result":"0x0001"}')))
    ::  a word that is neither 0 nor 1
    (expect-eq !>(`(unit ?)`~) !>((read-used '{"result":"0x0000000000000000000000000000000000000000000000000000000000000002"}')))
    ::  rubbish where the hex should be
    (expect-eq !>(`(unit ?)`~) !>((read-used '{"result":"0xzzzz000000000000000000000000000000000000000000000000000000000000"}')))
  ==
::  §12 THE VAULT.  A receipt is built from the entry and from nothing
::  else, so it proves itself: the digest is keccak-256 of a canonical
::  text, and anything that can keccak can check one.
::
++  test-a-receipt-names-its-movement
  =/  r  (make-receipt 7 t0 p1 %move-in '' in-legs ~)
  ;:  weld
    (expect-eq !>(`@ud`7) !>(seq.r))
    (expect-eq !>(`@tas`%move-in) !>(kind.r))
    (expect-eq !>(`@tas`%demo) !>(app.r))
    (expect-eq !>(`(unit receipt-sig)`~) !>(sig.r))
  ==
::
++  test-the-receipt-text-is-canonical
  %+  expect-eq
    !>  ^-  @t
    %^    cat
        3
      'fhlo-receipt/1|7|~2026.12.13..12.00.00|~sampel-palnet|move-in|||demo|'
    'player/~sampel-palnet->app/demo/~sampel-palnet:500'
  !>  (receipt-text 7 t0 p1 %move-in '' '' %demo in-legs)
::
++  test-a-receipt-proves-itself
  =/  r  (make-receipt 7 t0 p1 %move-in '' in-legs ~)
  ;:  weld
    (expect-eq !>(digest.r) !>((ktxt (receipt-text 7 t0 p1 %move-in '' '' %demo in-legs))))
    (expect !>((receipt-ok r ~)))
  ==
::
++  test-a-withdrawal-gets-a-receipt-too
  ::  rule 15: the movement out of custody is a movement like any other
  =/  r  (make-receipt 9 t0 p1 %withdraw-confirm 'w1' out-legs `skey)
  ;:  weld
    (expect-eq !>(`@t`'w1') !>(id.r))
    (expect-eq !>(`@tas`%$) !>(app.r))
    (expect !>(?=(^ sig.r)))
    (expect !>((receipt-ok r `sadr)))
  ==
::
++  test-a-signed-receipt-recovers-the-signer
  =/  r  (make-receipt 7 t0 p1 %move-in '' in-legs `skey)
  ?~  sig.r  (expect !>(|))
  ;:  weld
    (expect-eq !>(`(unit @ux)`[~ sadr]) !>((sig-signer digest.r u.sig.r)))
    (expect !>(!(receipt-ok r `vadr)))
  ==
::
++  test-a-tampered-receipt-does-not-prove-itself
  =/  r  (make-receipt 7 t0 p1 %move-in '' in-legs ~)
  =/  bad  r(legs out-legs)
  (expect !>(!(receipt-ok bad ~)))
::
++  test-the-app-a-movement-names
  ;:  weld
    (expect-eq !>(`@tas`%demo) !>((leg-app in-legs)))
    (expect-eq !>(`@tas`%$) !>((leg-app out-legs)))
    (expect-eq !>(`@tas`%$) !>((leg-app ~)))
  ==
::
++  test-the-ships-a-movement-names
  ;:  weld
    (expect-eq !>(`(list ship)`~[p1]) !>((legs-ships in-legs)))
    (expect-eq !>(`(list ship)`~[p1]) !>((legs-ships out-legs)))
    (expect-eq !>(`@ud`2) !>((lent (legs-ships ~[ordinary]))))
  ==
::
++  test-an-id-inside-its-key
  ;:  weld
    (expect-eq !>(`@t`'r1') !>((key-id %demo 'demo/r1')))
    (expect-eq !>(`@t`'w1') !>((key-id %$ 'w1')))
    (expect-eq !>(`@t`'other/r1') !>((key-id %demo 'other/r1')))
  ==
::
++  test-the-vault-is-searched-not-scanned
  =/  a  (make-receipt 1 t0 p1 %move-in '' in-legs ~)
  =/  b  (make-receipt 2 t0 p1 %withdraw-confirm 'w1' out-legs ~)
  =/  c  (make-receipt 3 t0 p2 %receipt 'demo/r1' ~[ordinary] ~)
  =/  all  `(list receipt)`~[a b c]
  ;:  weld
    (expect-eq !>(`@ud`3) !>((lent (vault-find all %$ %$ ~))))
    (expect-eq !>(`@ud`2) !>((lent (vault-find all %$ %demo ~))))
    (expect-eq !>(`@ud`1) !>((lent (vault-find all %move-in %$ ~))))
    (expect-eq !>(`@ud`3) !>((lent (vault-find all %$ %$ `p1))))
    (expect-eq !>(`@ud`1) !>((lent (vault-find all %$ %$ `p2))))
    (expect-eq !>(`@ud`0) !>((lent (vault-find all %$ %$ `moon))))
    (expect-eq !>(`@ud`1) !>((lent (vault-find all %receipt %demo `p2))))
  ==
::
::  §15 THE PURCHASE (Mike, 13 December 2026).  Escrow will not aid or
::  allow a ship-to-ship transfer within Urbit unless it is a purchase
::  from a vendor of a good, a service, a subscription or an experience,
::  and EVERY such purchase gets a signed receipt -- whoever is paying.
::  The vendor signs the purchase, not the entry, so it can sign before
::  the ledger has written anything.
::
++  live   `(map ship @ux)`(my ~[[p1 vadr]])
++  buy    `(list [from=ship to=ship amt=@ud])`~[[moon p1 100]]
++  vsig   `receipt-sig`(sign-digest vkey (purchase-digest %demo 'r1' moon p1 100 %service))
::
++  test-a-vendor-signed-purchase-passes
  (expect-eq !>(non) !>((purchase-why %demo 'r1' buy `vsig %service live)))
::
++  test-every-purchase-needs-the-vendors-signature
  =/  want=(unit tape)
    :-  ~
    %+  weld  "{(scow %p moon)}'s payment to {(scow %p p1)} is a "
    %+  weld  "ship-to-ship movement, which escrow aids only as a purchase "
    "from a vendor: the vendor must sign the receipt (rule 15)"
  ;:  weld
    (expect-eq !>(want) !>((purchase-why %demo 'r1' buy ~ %service live)))
    ::  and a planet paying a planet is no different: no signature, no
    ::  purchase, and with no purchase escrow will not move it
    (expect !>(?=(^ (purchase-why %demo 'r1' ~[[p1 p2 100]] ~ %good live))))
  ==
::
++  test-a-vendor-with-no-wallet-cannot-sign
  %+  expect-eq
    !>(`(unit tape)`[~ "{(scow %p p1)} has no active wallet, so it cannot sign a receipt"])
  !>((purchase-why %demo 'r1' buy `vsig %service ~))
::
++  test-another-key-is-not-the-vendor
  =/  bad  `receipt-sig`(sign-digest bkey (purchase-digest %demo 'r1' moon p1 100 %service))
  %+  expect-eq
    !>(`(unit tape)`[~ "r1 is not signed by {(scow %p p1)}'s active wallet"])
  !>((purchase-why %demo 'r1' buy `bad %service live))
::
++  test-the-signature-covers-this-purchase-only
  ::  the same signature, a different amount, id, app -- or a different
  ::  THING SOLD, which the vendor signed over too
  ;:  weld
    (expect !>(?=(^ (purchase-why %demo 'r1' ~[[moon p1 101]] `vsig %service live))))
    (expect !>(?=(^ (purchase-why %demo 'r2' buy `vsig %service live))))
    (expect !>(?=(^ (purchase-why %other 'r1' buy `vsig %service live))))
    (expect !>(?=(^ (purchase-why %demo 'r1' buy `vsig %good live))))
  ==
::
++  test-what-was-sold-is-in-what-the-vendor-signed
  ::  four things may be sold, and the text names which
  =/  t  (trip (purchase-text %demo 'r1' moon p1 100 %subscription))
  ;:  weld
    (expect !>(?=(^ (find "|subscription" t))))
    (expect !>(?=(^ (find "fhlo-purchase/2|" t))))
    %+  expect-eq
      !>  `(list @ux)`~
      !>  ^-  (list @ux)
      =/  ds
        %+  turn  `(list sale)`~[%good %service %subscription %experience]
        |=(w=sale (purchase-digest %demo 'r1' moon p1 100 w))
      (skim ds |=(d=@ux (gth (lent (skim ds |=(e=@ux =(e d)))) 1)))
  ==
::
++  test-a-purchase-is-one-line
  =/  two  `(list [from=ship to=ship amt=@ud])`~[[moon p1 100] [p1 p2 1]]
  %+  expect-eq
    !>  ^-  (unit tape)
    :-  ~
    %+  weld  "a purchase is a receipt of ONE line, signed by the vendor: "
    "each charge is its own purchase with its own id (rules 12, 15)"
  !>  (purchase-why %demo 'r1' two `vsig %service live)
::
::  §13 RULE 31 IS OPTIONAL (Mike, 13 December 2026): any planet or star
::  may sell, registered or not.  There is no ++badge-why to test any
::  more -- the registration is a public badge and gates nothing -- so
::  what is tested is that a registration still has to be true.
::
++  test-a-registration-wants-all-of-it
  =/  r  good-reg
  ;:  weld
    (expect-eq !>(non) !>((registration-why good-reg ~)))
    (expect !>(?=(^ (registration-why r(entity %$) ~))))
    (expect !>(?=(^ (registration-why r(state %$) ~))))
    (expect !>(?=(^ (registration-why r(biz-id '') ~))))
    (expect !>(?=(^ (registration-why r(lookup '') ~))))
    (expect !>(?=(^ (registration-why r(proof-hash 0x0) ~))))
    (expect !>(?=(^ (registration-why r(proof-mime 'text/plain') ~))))
    (expect !>(?=(^ (registration-why r(app %$) ~))))
  ==
::
++  test-the-proof-is-an-image-or-a-pdf
  ;:  weld
    (expect !>((proof-ok 'application/pdf')))
    (expect !>((proof-ok 'image/png')))
    (expect !>((proof-ok 'image/jpeg')))
    (expect !>(!(proof-ok 'application/zip')))
    (expect !>(!(proof-ok '')))
  ==
::
::  Mike, 13 December 2026: "Star are allowed."  So a planet or a star
::  registers; a galaxy does not, and a moon and a comet never.
::
++  test-a-planet-or-a-star-registers
  =/  r  good-reg
  ;:  weld
    (expect-eq !>(non) !>((registration-why r ~)))
    (expect-eq !>(non) !>((registration-why r(who star) ~)))
    (expect !>(?=(^ (registration-why r(who gal) ~))))
    (expect !>(?=(^ (registration-why r(who moon) ~))))
    (expect !>(?=(^ (registration-why r(who comet) ~))))
  ==
::
++  test-an-edited-proof-file-shows
  ::  the same registration again is refused; a new hash is a new badge
  =/  r  good-reg
  ;:  weld
    (expect !>(?=(^ (registration-why good-reg ~[good-badge]))))
    (expect-eq !>(non) !>((registration-why r(proof-hash 0x9999) ~[good-badge])))
  ==
::
++  test-an-app-belongs-to-one-planet
  =/  r  good-reg
  %+  expect-eq
    !>(`(unit tape)`[~ "%demo is {(scow %p p1)}'s business"])
  !>((registration-why r(who p2) ~[good-badge]))
::
++  test-a-badge-never-shows-the-ein
  =/  v  (badge-seen good-badge)
  ;:  weld
    (expect !>(has-ein.v))
    (expect-eq !>(`@t`'201912345678') !>(biz-id.v))
    (expect-eq !>(`@ux`0xabcd.ef01) !>(proof-hash.v))
    (expect !>(!has-ein:(badge-seen `badge`[no-ein t0 p1])))
  ==
::
::  §14 THE PERMIT-GATED RE-DEPOSIT, off by default
::
++  test-the-switch-off-signs-nothing
  %+  expect-eq
    !>(`(unit tape)`[~ "re-deposit is off: no deposit permit is signed while it is"])
  !>((deposit-why | p1 100 vadr 100 `p1 1 0x1))
::
::  NO CAP (Mike, 13 December 2026).  Nothing is refused for being above
::  what the ship has outstanding; the third argument is its whole
::  withdrawal history, which never falls, and a ship with none of that
::  is still not re-depositing anything.
::
++  test-a-re-deposit-has-no-ceiling
  ;:  weld
    (expect-eq !>(non) !>((depositor-why p1 100 100)))
    (expect-eq !>(non) !>((depositor-why p1 50 100)))
    (expect-eq !>(non) !>((depositor-why star 100 100)))
    (expect-eq !>(non) !>((depositor-why p1 101 100)))
    (expect-eq !>(non) !>((depositor-why p1 1.000.000 1)))
    (expect !>(?=(^ (depositor-why p1 100 0))))
    (expect !>(?=(^ (depositor-why p1 0 100))))
  ==
::
++  test-the-switch-is-still-the-switch-with-no-cap
  ;:  weld
    (expect !>(?=(^ (deposit-why | p1 1.000 vadr 1 `p1 1 0x1))))
    (expect-eq !>(non) !>((deposit-why & p1 1.000 vadr 1 `p1 1 0x1)))
  ==
::  §15 THE FLAG REPLACES THE HOLD (Mike, 13 December 2026).  A deposit
::  credits in full, any amount; what a big one gets is a RECORD.  It is
::  marked to market at the last auction clearing price -- the only price
::  this kernel knows -- and $9,998 inside a rolling 24 hours is the
::  threshold.  Nothing here refuses anything.
::
::  one lot: 6,162 FHLO for 6,162.000000 tUSD, so FHLO is $1 exactly
++  dollar  `clearing`[(mul 6.162 (pow 10 6)) (mul 6.162 (pow 10 18))]
++  usd     |=(n=@ud `@ud`(mul n (pow 10 6)))
++  fhlo    |=(n=@ud `@ud`(mul n (pow 10 18)))
::
++  test-fhlo-is-marked-at-the-last-clearing-price
  ;:  weld
    (expect-eq !>(`(unit @ud)`[~ (usd 100)]) !>((usd-of (fhlo 100) `dollar)))
    (expect-eq !>(`(unit @ud)`[~ (usd 9.998)]) !>((usd-of (fhlo 9.998) `dollar)))
    ::  with no auction cleared and no price set there is NO mark: the
    ::  ledger says so rather than inventing a number
    (expect-eq !>(`(unit @ud)`~) !>((usd-of (fhlo 100) ~)))
    (expect-eq !>(`(unit @ud)`~) !>((usd-of (fhlo 100) `[1.000 0])))
    ::  and at half a dollar a lot, twice the FHLO is the same money
    =/  half  `clearing`[(mul 3.081 (pow 10 6)) (mul 6.162 (pow 10 18))]
    (expect-eq !>(`(unit @ud)`[~ (usd 50)]) !>((usd-of (fhlo 100) `half)))
  ==
::
++  test-the-window-rolls
  =/  log=(list [when=@da amt=@ud])
    :~  [(sub t0 ~h1) 100]
        [(sub t0 ~h23) 200]
        [(sub t0 ~h25) 400]
        [(sub t0 ~d3) 800]
    ==
  =/  kept  (window-trim log t0 ~d1)
  ;:  weld
    (expect-eq !>(`@ud`2) !>((lent kept)))
    (expect-eq !>(`@ud`300) !>((window-sum kept)))
    ::  the whole log without a window is the whole log
    (expect-eq !>(`@ud`1.500) !>((window-sum log)))
    ::  a deposit dated in the future is kept, not thrown away
    (expect-eq !>(`@ud`1) !>((lent (window-trim ~[[(add t0 ~h1) 5]] t0 ~d1))))
  ==
::
++  test-the-flag-fires-at-the-threshold
  =/  mark  `(unit clearing)`[~ dollar]
  =/  line  (usd 9.998)
  ;:  weld
    ::  $9,997 is not $9,998
    (expect-eq !>(`(unit @ud)`~) !>((flag-now (fhlo 9.997) mark line)))
    ::  exactly the threshold DOES flag: "reach $9,998" (Mike)
    (expect-eq !>(`(unit @ud)`[~ (usd 9.998)]) !>((flag-now (fhlo 9.998) mark line)))
    (expect-eq !>(`(unit @ud)`[~ (usd 20.000)]) !>((flag-now (fhlo 20.000) mark line)))
    ::  no price, no flag -- and a threshold of 0 turns it off
    (expect-eq !>(`(unit @ud)`~) !>((flag-now (fhlo 20.000) ~ line)))
    (expect-eq !>(`(unit @ud)`~) !>((flag-now (fhlo 20.000) mark 0)))
  ==
::
++  test-a-credit-comes-out-of-withdrawn-whole
  ::  the hold is gone, so a confirmed re-deposit is ONE leg and the
  ::  %held account it used to need no longer exists in the type
  =/  back  `(list leg)`~[[`[%withdrawn ~] [%player p1] 500]]
  ;:  weld
    (expect-eq !>(non) !>((legs-why %deposit-confirm | back)))
    (expect !>(?=(^ (legs-why %withdraw-confirm | back))))
    (expect-eq !>(`(list ship)`~[p1]) !>((legs-ships back)))
  ==
::
++  test-a-moon-never-re-deposits
  =/  why=(unit tape)
    :-  ~
    %+  weld  "{(scow %p moon)} is a moon: only an L1 planet, star or "
    "galaxy may re-deposit"
  ;:  weld
    (expect-eq !>(why) !>((depositor-why moon 100 100)))
    (expect !>(?=(^ (depositor-why comet 100 100))))
  ==
::
++  test-a-deposit-wallet-is-linked-to-that-ship
  ;:  weld
    (expect-eq !>(non) !>((deposit-why & p1 100 vadr 100 `p1 1 0x1)))
    (expect !>(?=(^ (deposit-why & p1 100 vadr 100 ~ 1 0x1))))
    (expect !>(?=(^ (deposit-why & p1 100 vadr 100 `p2 1 0x1))))
    (expect !>(?=(^ (deposit-why & p1 100 0x0 100 `p1 1 0x1))))
    (expect !>(?=(^ (deposit-why & p1 100 vadr 100 `p1 0 0x1))))
    (expect !>(?=(^ (deposit-why & p1 100 vadr 100 `p1 1 0x0))))
  ==
::
++  test-the-deposit-typehash-is-what-keccak-says
  %+  expect-eq
    !>  ^-  @ux
    0x53a8.1b73.461e.9198.c30b.daab.672e.4bb7.
      ffcf.fd1c.b1c1.1d3f.6c47.0038.de3d.6d15
  !>  deposit-typehash
::
++  test-a-deposit-permit-recovers-its-signer
  =/  pm  (sign-deposit skey 11.155.111 0xaaaa vadr 100 'd1' 1.800.000.000)
  ::  a withdrawal permit and a deposit permit over the same four fields
  ::  are DIFFERENT digests: the typehash parts them
  =/  as-withdrawal
    (permit-digest 11.155.111 0xaaaa vadr 100 (permit-id 'd1') 1.800.000.000)
  ;:  weld
    (expect-eq !>(`(unit @ux)`[~ sadr]) !>((deposit-signer pm)))
    (expect-eq !>(`@ux`vadr) !>(from.pm))
    (expect-eq !>(`@ux`(permit-id 'd1')) !>(id.pm))
    (expect !>(?!(=(digest.pm as-withdrawal))))
  ==
::
++  test-the-confirms-selector-is-what-keccak-says
  (expect-eq !>(confirms-selector) !>(derive-confirms))
::
++  test-the-deposit-call-names-the-id
  =/  want
    %+  weld  "0xf055eca3"
    "0000000000000000000000000000000000000000000000000000000000000001"
  (expect-eq !>(want) !>((confirms-call 0x1)))
::
++  test-only-a-buried-deposit-credits
  ;:  weld
    (expect-eq !>(`?(%credit %wait %nothing)`%credit) !>((deposit-verdict `12 12)))
    (expect-eq !>(`?(%credit %wait %nothing)`%credit) !>((deposit-verdict `13 12)))
    (expect-eq !>(`?(%credit %wait %nothing)`%wait) !>((deposit-verdict `11 12)))
    (expect-eq !>(`?(%credit %wait %nothing)`%wait) !>((deposit-verdict `0 12)))
    (expect-eq !>(`?(%credit %wait %nothing)`%nothing) !>((deposit-verdict ~ 12)))
  ==
::
++  test-a-deposit-answer-is-a-number-or-nothing
  =/  twelve=@t
    %^    cat
        3
      '{"jsonrpc":"2.0","id":1,"result":"0x'
    '000000000000000000000000000000000000000000000000000000000000000c"}'
  ;:  weld
    (expect-eq !>(`(unit @ud)`[~ 12]) !>((read-confirms twelve)))
    (expect-eq !>(`(unit @ud)`~) !>((read-confirms '{"error":{"code":-32000}}')))
    (expect-eq !>(`(unit @ud)`~) !>((read-confirms '')))
    (expect-eq !>(`(unit @ud)`~) !>((read-confirms '{"result":"0x0c"}')))
  ==
::
++  test-a-re-deposit-is-the-one-way-back
  ::  rule 28, amended only here: %deposit-confirm may move FHLO out of
  ::  %withdrawn, and nothing else may, ever
  ;:  weld
    (expect-eq !>(non) !>((legs-why %deposit-confirm | ~[back-in])))
    (expect !>(?=(^ (legs-why %withdraw-expire | ~[back-in]))))
    (expect !>(?=(^ (legs-why %receipt | ~[back-in]))))
    (expect !>(?=(^ (legs-why %deposit-confirm | ~[mint]))))
    (expect !>(?=(^ (legs-why %deposit-confirm | ~[exit]))))
  ==
::
++  test-a-chain-check-needs-two-nodes
  ;:  weld
    (expect !>(?=(^ (check-why | ~ 'http://x/' 'http://y/' ~m5 t0))))
    (expect !>(?=(^ (check-why & ~ '' 'http://y/' ~m5 t0))))
    ::  §16 item 5: ONE node is not a quorum, so one node is no check
    (expect !>(?=(^ (check-why & ~ 'http://x/' '' ~m5 t0))))
    (expect !>(?=(^ (check-why & ~ 'http://x/' 'http://x/' ~m5 t0))))
    (expect-eq !>(non) !>((check-why & ~ 'http://x/' 'http://y/' ~m5 t0)))
    (expect !>(?=(^ (check-why & `t0 'http://x/' 'http://y/' ~m5 t0))))
    (expect-eq !>(non) !>((check-why & `t0 'http://x/' 'http://y/' ~m5 (add t0 ~m6))))
  ==
::
::  §16 point 5: RECONCILING THE LEDGER AGAINST THE CHAIN.  The call data
::  is pinned to ethers.js, like every other byte string the ledger puts
::  on a wire: ethers' own Interface.encodeFunctionData for
::  balanceOf(0x0abc0001) is
::
::    0x70a08231000000000000000000000000000000000000000000000000000000000abc0001
::
++  test-a-balance-read-is-the-token-and-the-wallet
  =/  d  (balance-call 0xabc.0001)
  ;:  weld
    (expect-eq !>(74) !>((lent d)))
    (expect-eq !>("0x70a08231") !>((scag 10 d)))
    %+  expect-eq
      !>("0x70a08231000000000000000000000000000000000000000000000000000000000abc0001")
    !>(d)
    ::  and the body names the TOKEN, not the withdrawal contract
    (expect !>(?=(^ (find "0x00000000000000000000000000000000beef0002" (trip (balance-body 0xbeef.0002 0xabc.0001))))))
    (expect !>(?=(^ (find "eth_call" (trip (balance-body 0xbeef.0002 0xabc.0001))))))
  ==
::
++  test-a-reconciliation-needs-a-token-and-two-nodes
  ;:  weld
    ::  no token: nothing to ask
    (expect !>(?=(^ (reconcile-why 0x0 0xabc.0001 'http://x/' 'http://y/' ~ ~m5 t0))))
    ::  the zero address is not a custody wallet
    (expect !>(?=(^ (reconcile-why 0xbeef.0002 0x0 'http://x/' 'http://y/' ~ ~m5 t0))))
    ::  one node is not a quorum, and the same node twice is one node
    (expect !>(?=(^ (reconcile-why 0xbeef.0002 0xabc.0001 'http://x/' '' ~ ~m5 t0))))
    (expect !>(?=(^ (reconcile-why 0xbeef.0002 0xabc.0001 '' 'http://y/' ~ ~m5 t0))))
    (expect !>(?=(^ (reconcile-why 0xbeef.0002 0xabc.0001 'http://x/' 'http://x/' ~ ~m5 t0))))
    ::  with a token, a wallet and two nodes it may go out
    (expect-eq !>(non) !>((reconcile-why 0xbeef.0002 0xabc.0001 'http://x/' 'http://y/' ~ ~m5 t0)))
    ::  but not twice at once, until the retry window has passed
    (expect !>(?=(^ (reconcile-why 0xbeef.0002 0xabc.0001 'http://x/' 'http://y/' `t0 ~m5 t0))))
    %+  expect-eq
      !>(non)
    !>((reconcile-why 0xbeef.0002 0xabc.0001 'http://x/' 'http://y/' `t0 ~m5 (add t0 ~m6)))
  ==
::
++  test-a-balance-answer-is-one-word
  ;:  weld
    %+  expect-eq
      !>(`(unit @ud)`[~ 42])
    !>((read-balance '{"jsonrpc":"2.0","id":1,"result":"0x000000000000000000000000000000000000000000000000000000000000002a"}'))
    ::  no answer is not a balance, and nothing is reconciled
    (expect-eq !>(`(unit @ud)`~) !>((read-balance '{"error":{"code":-32000}}')))
    (expect-eq !>(`(unit @ud)`~) !>((read-balance '{"jsonrpc":"2.0","id":1,"result":"0x2a"}')))
  ==
::
::  §16 TWO INDEPENDENT PROVIDERS MUST AGREE (item 5, 13 December 2026)
::
++  test-one-node-is-not-a-quorum
  ;:  weld
    (expect !>(?=(^ (nodes-why '' ''))))
    (expect !>(?=(^ (nodes-why 'http://a/' ''))))
    (expect !>(?=(^ (nodes-why '' 'http://b/'))))
    ::  the same URL twice is one provider, not two
    (expect !>(?=(^ (nodes-why 'http://a/' 'http://a/'))))
    (expect-eq !>(non) !>((nodes-why 'http://a/' 'http://b/')))
  ==
::
++  test-nothing-moves-until-both-nodes-have-spoken
  =/  one  `(unit (unit @ud))`[~ [~ 12]]
  =/  two  `(unit (unit @ud))`[~ [~ 12]]
  =/  odd  `(unit (unit @ud))`[~ [~ 11]]
  =/  mum  `(unit (unit @ud))`[~ ~]
  ;:  weld
    ::  half an answer is no answer, and it does not even finish
    (expect-eq !>(`[done=? ans=(unit @ud)]`[| ~]) !>((agreed ~ two)))
    (expect-eq !>(`[done=? ans=(unit @ud)]`[| ~]) !>((agreed one ~)))
    ::  two that agree are the answer
    (expect-eq !>(`[done=? ans=(unit @ud)]`[& [~ 12]]) !>((agreed one two)))
    ::  two that DISAGREE are no answer at all, which moves nothing
    (expect-eq !>(`[done=? ans=(unit @ud)]`[& ~]) !>((agreed one odd)))
    ::  and one node that could not read it is the same: no answer
    (expect-eq !>(`[done=? ans=(unit @ud)]`[& ~]) !>((agreed one mum)))
    (expect-eq !>(`[done=? ans=(unit @ud)]`[& ~]) !>((agreed mum mum)))
  ==
::
++  test-one-word-reads-both-views
  =/  twelve=@t
    %^    cat
        3
      '{"jsonrpc":"2.0","id":1,"result":"0x'
    '000000000000000000000000000000000000000000000000000000000000000c"}'
  =/  yes=@t
    %^    cat
        3
      '{"jsonrpc":"2.0","id":1,"result":"0x'
    '0000000000000000000000000000000000000000000000000000000000000001"}'
  ;:  weld
    (expect-eq !>(`(unit @ud)`[~ 12]) !>((read-word twelve)))
    (expect-eq !>(`(unit @ud)`[~ 1]) !>((read-word yes)))
    ::  used(bytes32) is that word as a flag: 0 or 1 and nothing else
    (expect-eq !>(`(unit ?)`[~ %.y]) !>((used-of (read-word yes))))
    (expect-eq !>(`(unit ?)`~) !>((used-of (read-word twelve))))
    (expect-eq !>(`(unit ?)`~) !>((used-of ~)))
    (expect-eq !>(`(unit ?)`[~ %.y]) !>((read-used yes)))
  ==
::
::  §16 THE CAPS (permit point 8): per permit and per day.  §32: there is
::  no lifetime cap, so ++caps-why is not even told what went out before.
::
++  test-the-two-caps
  ;:  weld
    ::  0 is no cap, which is where a fresh test ledger starts
    (expect-eq !>(non) !>((caps-why 1.000.000 0 0 0)))
    ::  per permit
    (expect-eq !>(non) !>((caps-why 100 0 100 0)))
    (expect !>(?=(^ (caps-why 101 0 100 0))))
    ::  per day, counting what was already asked for inside the window
    (expect-eq !>(non) !>((caps-why 100 900 0 1.000)))
    (expect !>(?=(^ (caps-why 101 900 0 1.000))))
    ::  and both at once: the smaller one refuses
    (expect !>(?=(^ (caps-why 50 0 40 1.000))))
  ==
::
::  §16 THE LINK MESSAGE (permit points 3 and 11): a wallet is linked
::  only after it signs, over a message naming the ship, the purpose and
::  an expiry
::
++  dl    `@ud`(secs (add t0 ~d1))
++  lsig  `link-sig`(sign-link vkey p1 dl)
++  nolk  `(set @ux)`(silt ~[0xf10.0001])
::
++  test-the-link-message-names-the-ship-and-expires
  =/  t  (trip (link-text p1 dl))
  ;:  weld
    (expect !>(?=(^ (find (scow %p p1) t))))
    (expect !>(?=(^ (find "escrow withdrawals" t))))
    (expect !>(?=(^ (find "expires:" t))))
    ::  another ship's link message is another message
    (expect !>(?!(=((link-digest p1 dl) (link-digest p2 dl)))))
    (expect !>(?!(=((link-digest p1 dl) (link-digest p1 +(dl))))))
  ==
::
++  test-a-wallet-is-linked-only-after-it-signs
  ;:  weld
    (expect-eq !>(non) !>((link-why vadr p1 `lsig & nolk t0)))
    ::  with no signature, nothing is linked while the rule is on
    (expect !>(?=(^ (link-why vadr p1 ~ & nolk t0))))
    ::  with the rule off, a link needs none (which is how the pre-%6
    ::  ledgers worked, and how a sandbox proves the rest)
    (expect-eq !>(non) !>((link-why vadr p1 ~ | nolk t0)))
    ::  the signature must be THIS wallet's, over THIS ship
    (expect !>(?=(^ (link-why sadr p1 `lsig & nolk t0))))
    (expect !>(?=(^ (link-why vadr p2 `lsig & nolk t0))))
    ::  and it expires
    (expect !>(?=(^ (link-why vadr p1 `lsig & nolk (add t0 ~d2)))))
    ::  the zero address and a contract address, never
    (expect !>(?=(^ (link-why 0x0 p1 `lsig & nolk t0))))
    (expect !>(?=(^ (link-why 0xf10.0001 p1 `lsig & nolk t0))))
  ==
::
::  §16 THE SWITCH KEY (item 5): a flip is signed by a separate key, over
::  a message naming the switch, the position and an expiry
::
++  test-a-switch-flip-is-signed-by-the-switch-key
  =/  sg  `receipt-sig`(sign-switch bkey %deposit & dl)
  =/  adr  `(unit @ux)`[~ (key-address bkey)]
  ;:  weld
    (expect-eq !>(non) !>((switch-why %deposit & dl `sg adr t0)))
    ::  no key set: a signed flip means nothing yet
    (expect !>(?=(^ (switch-why %deposit & dl `sg ~ t0))))
    ::  no signature, another key, the other position, another switch
    (expect !>(?=(^ (switch-why %deposit & dl ~ adr t0))))
    (expect !>(?=(^ (switch-why %deposit & dl `(sign-switch vkey %deposit & dl) adr t0))))
    (expect !>(?=(^ (switch-why %deposit | dl `sg adr t0))))
    (expect !>(?=(^ (switch-why %top-up & dl `sg adr t0))))
    ::  there is no switch called that
    (expect !>(?=(^ (switch-why %everything & dl `sg adr t0))))
    ::  and a flip expires like a permit
    (expect !>(?=(^ (switch-why %deposit & dl `sg adr (add t0 ~d2)))))
  ==
::
::  §16 THE BYTE CHECK AGAINST ETHERS.JS (permit points 1, 2 and 10).
::  Every number below was printed by tools/ethers-check.js -- ethers
::  6.17.0, a different implementation in a different language by other
::  people -- for the same inputs.  If this kernel and ethers ever
::  disagree about a permit, these tests fail and the permit does not go
::  out.  The inputs: Sepolia (11155111), the vault at 0xbeef0001, paying
::  0x0abc0001 40 FHLO under the ledger id 'wd', deadline 1800000000.
::
++  e-chain     `@ud`11.155.111
++  e-vault     `@ux`0xbeef.0001
++  e-to        `@ux`0xabc.0001
++  e-amt       `@ud`(mul 40 (pow 10 18))
++  e-deadline  `@ud`1.800.000.000
++  e-id        `@ux`(permit-id 'wd')
::
++  test-ethers-agrees-about-the-typehashes
  ;:  weld
    %+  expect-eq
      !>(`@ux`0x8b73.c3c6.9bb8.fe3d.512e.cc4c.f759.cc79.239f.7b17.9b0f.faca.a9a7.5d52.2b39.400f)
    !>(domain-typehash)
    %+  expect-eq
      !>(`@ux`0xfcb8.c467.d33c.d0ab.1adb.038f.c9ec.16c1.5b0d.0fcd.1f71.30e1.4c8d.9d0a.a03e.6af8)
    !>(withdraw-typehash)
    %+  expect-eq
      !>(`@ux`0x53a8.1b73.461e.9198.c30b.daab.672e.4bb7.ffcf.fd1c.b1c1.1d3f.6c47.0038.de3d.6d15)
    !>(deposit-typehash)
  ==
::
++  test-ethers-agrees-about-the-domain-and-the-digests
  ;:  weld
    ::  ethers.TypedDataEncoder.hashDomain
    %+  expect-eq
      !>(`@ux`0x4f9c.b3e0.faae.37ed.cdfc.4db6.c5a8.a510.2ae4.736c.0d56.8c94.3bcc.de53.2612.4e53)
    !>((domain-separator e-chain e-vault))
    ::  ethers.TypedDataEncoder.hashStruct("Withdraw", …)
    %+  expect-eq
      !>(`@ux`0xe286.010f.700f.df6e.0e83.5bed.b840.af03.f755.bf10.3c47.4325.381d.7074.4c10.a285)
    !>((struct-hash e-to e-amt e-id e-deadline))
    ::  ethers.TypedDataEncoder.hash, which is what a wallet signs
    %+  expect-eq
      !>(`@ux`0x3b1.bb60.57c7.68ae.0102.a30b.90b4.1277.2de3.bec6.ac01.c891.269d.9416.58b7.341b)
    !>((permit-digest e-chain e-vault e-to e-amt e-id e-deadline))
    ::  and the re-deposit's, under the Deposit typehash AND, since
    ::  red-team finding 12, its own domain name "Fhloston Deposit" (the
    ::  old shared-name digest was 0x6350.3543...2f1d)
    %+  expect-eq
      !>(`@ux`0xd18b.89b8.2d6f.8238.8fa5.a304.3166.6f8d.8a30.9025.2992.c07f.7447.d304.4e62.d153)
    !>((deposit-digest e-chain e-vault e-to e-amt e-id e-deadline))
    ::  finding 18: the top-up's, TopUp under "Fhloston Top-Up"
    %+  expect-eq
      !>(`@ux`0x3188.cc46.aef5.4298.2390.2b08.e433.ac71.b6b1.3fd5.f6c2.4fd8.eed8.50b2.d8ec.c0cd)
    !>((top-up-digest e-chain e-vault e-to e-amt e-id e-deadline))
    ::  the ledger id as the contract's bytes32: keccak of the cord
    %+  expect-eq
      !>(`@ux`0x2ab2.a3b9.6c35.54bf.b1c8.eebb.ec13.154e.28be.75f0.74d3.0d7d.169d.9e8f.bc6f.8659)
    !>(e-id)
  ==
::
++  test-ethers-agrees-about-the-signer-and-the-signature
  ::  new ethers.Wallet(0x4242…42).address, and the signature it makes
  ::  over the digest above.  zuse's ecdsa-raw-sign is RFC-6979
  ::  deterministic, like ethers' -- so the bytes match exactly, not
  ::  merely the recovery.
  =/  pm  (sign-permit skey e-chain e-vault e-to e-amt 'wd' e-deadline)
  ;:  weld
    %+  expect-eq
      !>(`@ux`0x17c5.1851.6740.1ed0.0cf5.f5b2.fc97.d9bb.fdb7.d025)
    !>((key-address skey))
    (expect-eq !>(`@ud`28) !>(v.pm))
    %+  expect-eq
      !>(`@ux`0x78d7.fbf1.f20b.4789.9b9a.3700.23ce.7cac.77f7.f46c.c49d.5344.91aa.aeb6.dfe8.a5ce)
    !>(r.pm)
    %+  expect-eq
      !>(`@ux`0x5296.b220.86cd.4b40.f0d8.f999.1019.9c33.855a.0674.8aa5.d650.0df9.d27f.9734.c865)
    !>(s.pm)
    ::  low-s (EIP-2), which is what ethers' verifyTypedData and
    ::  OpenZeppelin's ECDSA.recover both require
    (expect !>((lte s.pm (div curve-order 2))))
    ::  and the kernel recovers the same address ethers recovers
    (expect-eq !>(`(unit @ux)`[~ (key-address skey)]) !>((permit-signer pm)))
  ==
::
++  test-ethers-agrees-about-the-call-data
  ;:  weld
    ::  id("used(bytes32)").slice(0,10) + abi.encode(["bytes32"],[id])
    %+  expect-eq
      !>  %+  weld  "0xb07c411f"
          "2ab2a3b96c3554bfb1c8eebbec13154e28be75f074d30d7d169d9e8fbc6f8659"
    !>((used-call e-id))
    %+  expect-eq
      !>  %+  weld  "0xf055eca3"
          "2ab2a3b96c3554bfb1c8eebbec13154e28be75f074d30d7d169d9e8fbc6f8659"
    !>((confirms-call e-id))
  ==
::
::  §16 permit point 1: the exact 20 bytes of an address and the exact 32
::  of an amount, zero-padded, and ENCODE-DECODE COMPARED -- the number
::  in, the text out, the number back, equal.
::
++  test-an-address-is-forty-nibbles-and-round-trips
  =/  cases=(list @ux)
    :~  e-to
        0x0
        0x1
        0xf
        0x17c5.1851.6740.1ed0.0cf5.f5b2.fc97.d9bb.fdb7.d025
        0xffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff
        0xff
    ==
  %+  expect-eq
    !>(`(list ?)`(reap (lent cases) &))
  !>  ^-  (list ?)
  %+  turn  cases
  |=  a=@ux
  =/  txt  (trip (addr-text a))
  ::  "0x" and exactly forty nibbles, zero-padded on the left
  ?&  =(42 (lent txt))
      =("0x" (scag 2 txt))
      ::  and the text decodes back to the very same number
      =(`a (parse-hex:ad (slag 2 txt)))
  ==
::
++  test-an-amount-is-thirty-two-bytes-and-round-trips
  =/  cases=(list @ud)
    :~  e-amt
        0
        1
        (pow 10 18)
        (mul 9.998 (pow 10 18))
        (dec (pow 2 256))
    ==
  %+  expect-eq
    !>(`(list ?)`(reap (lent cases) &))
  !>  ^-  (list ?)
  %+  turn  cases
  |=  n=@ud
  =/  txt  (hex-nibbles:ad 64 n)
  ?&  =(64 (lent txt))
      =(`n (parse-hex:ad txt))
  ==
::
::  §20 (Mike, 14 December 2026) A MOVE INTO AN APP IS THE PLAYER'S OWN
::  POKE.  There is no signature to pin any more: the rule is a
::  comparison of two ships, and the point of testing it here is that the
::  comparison is the WHOLE rule -- nothing about a wallet, a key or an
::  expiry can let a third party past it, because there is nothing about
::  a wallet left in the arm.
::
++  listed  `(map ship (set role))`(my ~[[gal (silt ~[[%app-agent %demo]])]])
++  bare    `(map ship (set role))`(my ~[[gal (silt ~[`role`%airdrop])]])
::
++  test-a-ship-moves-its-own-balance-into-an-app
  %+  expect-eq  !>(non)
  !>  (move-in-why p1 %demo p1 &)
::
++  test-no-other-ship-may-move-that-balance
  =/  t  (move-in-why gal %demo p1 &)
  %-  expect
  !>  ?&  ?=(^ t)
          ?=(^ (find "only on the poke of the ship" u.t))
          ?=(^ (find "~zod cannot move" u.t))
          ?=(^ (find "~sampel-palnet" u.t))
      ==
::
++  test-not-even-the-app-whose-agent-it-is
  ::  ~zod IS the listed agent of %demo here, which is exactly the
  ::  authority the threat review of 14 December found too wide
  %-  expect
  !>  ?=(^ (move-in-why gal %demo p1 &))
::
++  test-a-moon-moves-its-own-balance-and-nobody-moves-it-for-it
  %+  expect-eq  !>(`(list ?)`~[%.y %.y])
  !>  ^-  (list ?)
  :~  =(non (move-in-why moon %demo moon &))
      ?=(^ (move-in-why p1 %demo moon &))
  ==
::
++  test-an-app-with-no-listed-agent-takes-nothing
  ::  a balance moved into an app nobody runs could never be moved on or
  ::  given back: only %move-out reaches it, and only that agent can send
  ::  one
  =/  t  (move-in-why p1 %demo p1 |)
  %-  expect
  !>  ?&  ?=(^ t)
          ?=(^ (find "No agent is listed" u.t))
      ==
::
++  test-app-listed-finds-the-agent-of-that-app-and-only-that-app
  %+  expect-eq  !>(`(list ?)`~[%.y %.n %.n %.n])
  !>  ^-  (list ?)
  :~  (app-listed listed %demo)
      (app-listed listed %other)
      (app-listed bare %demo)
      (app-listed *(map ship (set role)) %demo)
  ==
::
::  §24 AN APP SETTLES INSIDE ITSELF (Mike, 14 December 2026).  What the
::  kernel asks of a settlement, and -- just as much -- what it does not.
::
++  test-a-settlement-that-moves-nothing-is-refused
  %+  expect-eq  !>(`(unit tape)`[~ "a settlement that moves nothing"])
  !>((settle-why ~ ~))
::
++  test-a-ship-cannot-settle-with-itself
  %+  expect-eq  !>(`?`%.y)
  !>  ^-  ?
  =/  w  (settle-why ~[[~sampel-palnet ~sampel-palnet 5]] ~)
  ?~(w | ?=(^ (find "cannot settle with itself" u.w)))
::
++  test-a-zero-amount-is-refused-in-a-line-and-a-fee-is-refused-whole
  %+  expect-eq  !>(`(list ?)`~[%.y %.y])
  !>  ^-  (list ?)
  :~  =(`"zero amount" (settle-why ~[[~sampel-palnet ~nec 0]] ~))
      =(settle-fee-why (settle-why ~ ~[[~sampel-palnet 0]]))
  ==
::
::  A MOON MAY WIN.  ++payee-why forbids a moon from being PAID, because a
::  moon may never sell (rule 15).  A moon may play (rule 12 as amended),
::  and winning a hand is not selling, so the same ship that ++payee-why
::  turns away is welcome here.  This test is the difference, side by side.
::
++  test-a-moon-may-win-a-settlement-though-it-may-never-sell
  %+  expect-eq  !>(`(list ?)`~[%.y %.n %.y])
  !>  ^-  (list ?)
  :~  =(~ (settle-why ~[[~sampel-palnet ~doznec-sampel-palnet 5]] ~))
      =(~ (payee-why ~doznec-sampel-palnet))
      =(~ (payer-why ~doznec-sampel-palnet))
  ==
::
++  test-a-comet-settles-nothing-in-either-direction
  %+  expect-eq  !>(`(list ?)`~[%.n %.n %.n])
  !>  ^-  (list ?)
  =/  com  ~dozryp-dozzod-dozzod--dozzod-dozzod-dozzod-dozzod
  :~  =(~ (settle-why ~[[com ~sampel-palnet 5]] ~))
      =(~ (settle-why ~[[~sampel-palnet com 5]] ~))
      =(~ (settle-why ~ ~[[com 5]]))
  ==
::
++  settle-fee-why
  `(unit tape)`[~ "escrow takes no cover charge: it goes to the licensee's own wallet"]
::
++  test-a-settlement-of-many-lines-is-allowed-and-one-with-a-fee-is-not
  =/  l  `(list [ship ship @ud])`~[[~sampel-palnet ~nec 30] [~marzod ~nec 20] [~nec ~marzod 5]]
  %+  expect-eq  !>(`(list ?)`~[%.y %.y])
  !>  ^-  (list ?)
  ~[=(~ (settle-why l ~)) =(settle-fee-why (settle-why l ~[[~nec 2]]))]
::  §28 the only ship-to-ship transfer is a planet's to its own moon
::
++  test-no-ship-pays-another-ship
  %+  expect-eq  !>(`(list ?)`~[%.n %.y %.y %.y])
  !>  ^-  (list ?)
  =/  set=action  [%app-settle %demo 's' ~[[~sampel-palnet ~nec 1]] ~]
  :~  =(~ (ship-move-why | set))
      =(~ (ship-move-why & set))
      =(~ (ship-move-why | [%grant 'g' ~sampel-palnet ~doznec-sampel-palnet 1]))
      =(~ (ship-move-why | [%withdraw-cancel 'w']))
  ==
::  §27 a ship may ask for its own withdrawal, and for no other's
::
++  test-a-ship-asks-for-its-own-withdrawal
  %+  expect-eq  !>(`(list ?)`~[%.y %.n %.n])
  !>  ^-  (list ?)
  :~  (own-act ~sampel-palnet [%withdraw-request 'w' ~sampel-palnet 1 ~ 0])
      (own-act ~sampel-palnet [%withdraw-request 'w' ~nec 1 ~ 0])
      (own-act ~sampel-palnet [%withdraw-halt ~ 'x'])
  ==
::
::  §17 THE ALLOW-LIST'S RECEIPT.  The key is what the receipt says, so
::  it must name the ship, the roles IN FULL, and the sequence number.
::
++  test-an-allow-key-names-the-ship-the-roles-and-the-sequence
  %+  expect-eq
    !>(`@t`'~sampel-palnet|airdrop,app-agent/demo,top-up|7')
  !>  (allow-key p1 (silt `(list role)`~[%top-up %airdrop [%app-agent %demo]]) 7)
::
++  test-the-roles-are-rendered-in-one-order-whatever-order-they-came-in
  =/  a  (silt `(list role)`~[%airdrop %top-up %withdrawal])
  =/  b  (silt `(list role)`~[%withdrawal %airdrop %top-up])
  %+  expect-eq
    !>((allow-key p1 a 1))
  !>  (allow-key p1 b 1)
::
++  test-a-ship-with-no-roles-says-so
  %+  expect-eq
    !>(`@t`'~sampel-palnet|none|3')
  !>  (allow-key p1 ~ 3)
::
::  §17 THE STALE RECONCILE.  A ledger that has not agreed with the chain
::  about custody lately signs no permit, because I2 is only as fresh as
::  the last reconcile.
::
++  test-a-test-ledger-is-never-asked-to-have-reconciled
  %+  expect-eq  !>(non)
  !>  (stale-why & ~h6 ~ t0)
::
++  test-with-no-maximum-set-nothing-is-stale
  %+  expect-eq  !>(non)
  !>  (stale-why | `@dr`0 ~ t0)
::
++  test-a-live-ledger-that-has-never-reconciled-signs-nothing
  %-  expect
  !>  ?=(^ (stale-why | ~h6 ~ t0))
::
++  test-a-fresh-agreement-signs
  %+  expect-eq  !>(non)
  !>  (stale-why | ~h6 `(sub t0 ~h5) t0)
::
++  test-an-old-agreement-does-not
  %-  expect
  !>  ?=(^ (stale-why | ~h6 `(sub t0 ~h7) t0))
::
++  test-an-agreement-exactly-at-the-limit-still-signs
  %+  expect-eq  !>(non)
  !>  (stale-why | ~h6 `(sub t0 ~h6) t0)
::
::  §18 (Mike, 14 December 2026) THE REGISTRY LOOKUP.  The link is the
::  vendor's own, so it is held to the official registry of the state it
::  claims -- a link that merely wears the host's name is refused.
::
++  test-the-official-registry-is-accepted
  %+  expect-eq  !>(non)
  !>  (lookup-why %ca 'https://bizfileonline.sos.ca.gov/search/business')
::
++  test-the-bare-official-host-is-accepted
  %+  expect-eq  !>(non)
  !>  (lookup-why %ca 'https://bizfileonline.sos.ca.gov')
::
++  test-a-query-after-the-official-host-is-accepted
  %+  expect-eq  !>(non)
  !>  (lookup-why %ca 'https://bizfileonline.sos.ca.gov?q=1')
::
++  test-a-look-alike-domain-is-refused
  =/  cases=(list @t)
    :~  'https://bizfileonline.sos.ca.gov.evil.example/x'
        'https://bizfileonline.sos.ca.gov@evil.example/x'
        'https://bizfileonline.sos.ca.gov:8443/x'
        'https://evil.example/bizfileonline.sos.ca.gov'
        'http://bizfileonline.sos.ca.gov/x'
        'https://icis.corp.delaware.gov/x'
        ''
    ==
  %+  expect-eq
    !>(`(list ?)`(reap (lent cases) &))
  !>  ^-  (list ?)
  %+  turn  cases
  |=(u=@t ?=(^ (lookup-why %ca u)))
::
++  test-a-state-with-no-registry-on-file-is-refused-by-name
  %-  expect
  !>  ?=(^ (lookup-why %zz 'https://bizfileonline.sos.ca.gov/x'))
::
++  test-a-registration-with-a-look-alike-lookup-is-refused
  =/  reg=registration  good-reg
  =/  bad  reg(lookup 'https://bizfileonline.sos.ca.gov.evil.example/x')
  %-  expect
  !>  ?=(^ (registration-why bad ~))
::
++  test-a-registration-with-the-official-lookup-is-filed
  %+  expect-eq  !>(non)
  !>  (registration-why good-reg ~)
::
::  §19 (Mike, 14 December 2026) WHY A SHIP WAS NOT ADMITTED.  The same
::  answer serves a refusal and the /x/admit scries, so these are the
::  words a turned-away ship actually reads.
::
++  test-a-comet-is-told-it-is-not-an-azimuth-point
  =/  t  (admit-why %claim comet | 0)
  %-  expect
  !>  ?&  ?=(^ t)
          ?=(^ (find "is a comet" u.t))
          ?=(^ (find "not a registered Azimuth point" u.t))
      ==
::
++  test-a-comet-is-told-the-same-about-an-app
  %-  expect
  !>  ?=(^ (admit-why %app comet | 0))
::
++  test-a-moon-is-told-moons-get-no-airdrop-and-what-it-may-do
  =/  t  (admit-why %claim moon | 0)
  %-  expect
  !>  ?&  ?=(^ t)
          ?=(^ (find "is a moon" u.t))
          ?=(^ (find "no airdrop" u.t))
          ?=(^ (find "grant" u.t))
      ==
::
++  test-a-moon-may-still-enter-an-app
  ::  rule 12 as amended, 12 December 2026: a moon plays, it just cannot
  ::  claim, sell or bid
  %+  expect-eq  !>(non)
  !>  (admit-why %app moon | 0)
::
++  test-a-moon-with-no-wallet-plays-anyway
  ::  §20: the fifth reason a ship could be turned away -- no linked
  ::  wallet -- is gone, in every build.  A moon that has linked nothing
  ::  is admitted exactly like one that has.
  %+  expect-eq  !>(non)
  !>  (admit-why %app moon | 0)
::
++  test-an-l2-point-is-told-its-share-is-waiting
  =/  t  (admit-why %claim p1 & (mul 6.162 (pow 10 18)))
  %-  expect
  !>  ?&  ?=(^ t)
          ?=(^ (find "layer 2" u.t))
          ?=(^ (find "6162 FHLO are reserved" u.t))
          ?=(^ (find "layer 1" u.t))
      ==
::
++  test-a-point-that-has-claimed-is-told-so
  =/  t  (admit-why %claim p1 & 0)
  %-  expect
  !>  ?&  ?=(^ t)
          ?=(^ (find "already claimed" u.t))
          ?=(^ (find "one claim for each point" u.t))
      ==
::
++  test-a-planet-that-has-not-claimed-is-admitted
  %+  expect-eq  !>(non)
  !>  (admit-why %claim p1 | 0)
::
++  test-a-planet-with-no-wallet-enters-an-app
  ::  §20 (Mike, 14 December 2026) NO WALLET IS NEEDED TO PLAY.  This
  ::  arm is the reverse of the one it replaces, and deliberately so: the
  ::  wallet requirement on a move into an app was the price of the first
  ::  answer to the threat review, and the player's own poke is a better
  ::  answer that does not charge it.
  %+  expect-eq  !>(non)
  !>  (admit-why %app p1 | 0)
::
++  test-a-wallet-makes-no-difference-either-way
  %+  expect-eq  !>(`(list ?)`~[%.y %.y])
  !>  ^-  (list ?)
  :~  =(non (admit-why %app p1 | 0))
      =(non (admit-why %app moon | 0))
  ==
::
++  test-the-wallet-notice-is-about-withdrawing-and-says-what-is-free
  ::  a ship that reads "link a wallet" and gives up on a share it
  ::  already owns has been told the wrong thing, so the notice says
  ::  what a wallet is NOT needed for in the same breath
  =/  t  (no-wallet-text p1)
  %-  expect
  !>  ?&  ?=(^ (find "A withdrawal pays" t))
          ?=(^ (find "claim a share or to play" t))
          ?=(^ (find "%link" t))
      ==
::
::  §19 ONE CLAIM FOR EACH POINT, AND NO OTHER LIMIT.  The claim arm's
::  only refusal is `used`; ++caps-why, the only counter in the kernel, is
::  reached from %withdraw-request and from nowhere else.  What it limits
::  is the SIZE OF ONE WITHDRAWAL PERMIT, which is a different thing from
::  a claim: 6,162 FHLO is exactly one airdrop share, so a point that
::  claimed its share can take all of it out in one permit.
::
++  test-one-permit-may-pay-a-whole-airdrop-share
  =/  share  (mul 6.162 (pow 10 18))
  %+  expect-eq  !>(non)
  !>  (caps-why share 0 share 0)
::
++  test-a-permit-larger-than-a-share-is-the-only-thing-that-cap-refuses
  =/  share  (mul 6.162 (pow 10 18))
  %-  expect
  !>  ?=(^ (caps-why +(share) 0 share 0))
::
++  test-no-cap-at-zero-refuses-nothing-however-large
  %+  expect-eq  !>(non)
  !>  (caps-why (mul 6.162 (mul (bex 32) (pow 10 18))) 0 0 0)
::
::  §18 (Mike, 14 December 2026) THE TWO KEYS AND THE HOLD.
::
::  ++withdraw-why is the second key: the wallet the ship linked signs the
::  amount, the destination and an expiry.  The destination is IN the
::  signed text, so a ship that signs for one address and relinks to
::  another has signed for an address the permit will not pay.
::
::  RED-TEAM FINDING 1 (17 December 2026) changed what this arm is handed.
::  It took the whole `active` map and looked the destination up for
::  itself; it takes the ONE PINNED ADDRESS the caller resolved when the
::  request was taken.  Every case below is the same case, asked of the
::  pinned address instead of the map.
::
++  test-the-second-key-is-not-asked-for-while-it-is-off
  %+  expect-eq  !>(non)
  !>  (withdraw-why 'w1' p1 500 0x0 0 ~ | t0)
::
++  test-a-withdrawal-with-no-wallet-hears-about-the-wallet-first
  ::  no wallet linked means nothing to pin, and 0x0 is how that arrives
  =/  why  (withdraw-why 'w1' p1 500 0x0 1.800.000.000 ~ & t0)
  ?>  ?=(^ why)
  %+  expect-eq  !>((no-wallet-text p1))  !>(u.why)
::
++  test-a-withdrawal-from-a-linked-ship-with-no-signature-is-refused
  =/  why  (withdraw-why 'w1' p1 500 (key-address vkey) 1.800.000.000 ~ & t0)
  ?>  ?=(^ why)
  %-  expect
  !>  ?=(^ (find "two keys" u.why))
::
++  test-the-wallet-signature-is-accepted
  =/  adr  (key-address vkey)
  =/  sig  (sign-withdraw vkey 'w1' p1 500 adr 1.800.000.000)
  %+  expect-eq  !>(non)
  !>  (withdraw-why 'w1' p1 500 adr 1.800.000.000 `sig & t0)
::
++  test-a-signature-for-another-amount-does-not-fit
  =/  adr  (key-address vkey)
  =/  sig  (sign-withdraw vkey 'w1' p1 499 adr 1.800.000.000)
  %-  expect
  !>  ?=(^ (withdraw-why 'w1' p1 500 adr 1.800.000.000 `sig & t0))
::
++  test-a-signature-for-another-destination-does-not-fit
  ::  the ship signed for vkey's address; the withdrawal is pinned to
  ::  bkey's.  THIS IS RED-TEAM FINDING 1 ITSELF: the arm used to compare
  ::  the signature with whatever the active map said, so a destination
  ::  nobody had signed for went through.
  =/  sig  (sign-withdraw vkey 'w1' p1 500 (key-address vkey) 1.800.000.000)
  =/  why  (withdraw-why 'w1' p1 500 (key-address bkey) 1.800.000.000 `sig & t0)
  ?>  ?=(^ why)
  %-  expect
  !>  ?=(^ (find "no signature from that wallet" u.why))
::
++  test-another-wallet-cannot-sign-for-this-ship
  =/  adr  (key-address vkey)
  =/  sig  (sign-withdraw bkey 'w1' p1 500 adr 1.800.000.000)
  %-  expect
  !>  ?=(^ (withdraw-why 'w1' p1 500 adr 1.800.000.000 `sig & t0))
::
++  test-an-expired-authorization-is-refused
  =/  adr  (key-address vkey)
  =/  sig  (sign-withdraw vkey 'w1' p1 500 adr 1)
  =/  why  (withdraw-why 'w1' p1 500 adr 1 `sig & t0)
  ?>  ?=(^ why)
  %-  expect
  !>  ?=(^ (find "expired" u.why))
::
++  test-the-signed-text-is-this-text-and-not-another
  %+  expect-eq
    !>  'fhlo-withdraw/1|w1|~sampel-palnet|500|to:0x1|expires:1800000000'
  !>  (withdraw-text 'w1' p1 500 0x1 1.800.000.000)
::
::  THE HOLD.  ++hold-why guards the permit, ++cancel-why guards the
::  cancel, and they are mirrors: at no moment are both refused, and at
::  none are both allowed.
::
++  test-no-hold-holds-nothing
  %+  expect-eq  !>(non)
  !>  (hold-why "a permit" t0 `@dr`0 t0)
::
++  test-inside-the-hold-no-permit-is-signed
  =/  why  (hold-why "a permit" t0 ~d1 (add t0 ~h23))
  ?>  ?=(^ why)
  %-  expect
  !>  ?=(^ (find "waits out the hold" u.why))
::
++  test-at-the-very-end-of-the-hold-the-permit-is-signed
  %+  expect-eq  !>(non)
  !>  (hold-why "a permit" t0 ~d1 (add t0 ~d1))
::
++  test-inside-the-hold-a-cancel-is-taken
  %+  expect-eq  !>(non)
  !>  (cancel-why t0 ~d1 (add t0 ~h23))
::
++  test-the-moment-the-hold-runs-out-the-cancel-is-refused
  ::  the boundary instant belongs to the permit: the cancel closes as
  ::  the permit opens, so the two never both apply
  %-  expect
  !>  ?=(^ (cancel-why t0 ~d1 (add t0 ~d1)))
::
++  test-one-second-past-the-hold-a-cancel-is-refused
  =/  why  (cancel-why t0 ~d1 (add t0 (add ~d1 ~s1)))
  ?>  ?=(^ why)
  %-  expect
  !>  ?=(^ (find "no longer the ledger's to call off" u.why))
::
++  test-the-hold-and-the-cancel-partition-every-moment
  ::  at every moment EXACTLY ONE of the two says yes: a withdrawal is
  ::  always either cancellable or payable, never neither and never both.
  ::  Sampled, not exhaustive -- the boundary itself is pinned above.
  =/  offs=(list @dr)  ~[`@dr`0 ~s1 ~m1 ~h1 ~h12 ~h23 ~d1 (add ~d1 ~s1) ~d2]
  %-  expect
  !>  %+  levy  offs
      |=  d=@dr
      =/  at  (add t0 d)
      ?&  ?!(?&(?=(^ (hold-why "x" t0 ~d1 at)) ?=(^ (cancel-why t0 ~d1 at))))
          ?!(?&(?=(~ (hold-why "x" t0 ~d1 at)) ?=(~ (cancel-why t0 ~d1 at))))
      ==
::
::  THE NOTICE.  It is built from the withdrawal and the hold and from
::  nothing else, so what a ship is told and what the kernel will accept
::  cannot drift apart.
::
++  test-the-notice-names-the-id-the-cancel-takes
  =/  n  (notice-of 'w1' p1 (mul 500 (pow 10 18)) t0 ~d1)
  %-  expect
  !>  ?&  ?=(^ (find "%withdraw-cancel 'w1'" (trip text.n)))
          ?=(^ (find "500 FHLO" (trip text.n)))
          =('w1' id.n)
          =(p1 who.n)
          =((add t0 ~d1) until.n)
      ==
::
++  test-a-ledger-with-no-hold-promises-no-window
  =/  n  (notice-of 'w1' p1 (mul 500 (pow 10 18)) t0 `@dr`0)
  %-  expect
  !>  ?&  ?=(~ (find "%withdraw-cancel" (trip text.n)))
          ?=(^ (find "cannot be called off" (trip text.n)))
      ==
::
++  test-the-notice-says-when-the-hold-runs-out
  =/  n  (notice-of 'w1' p1 (mul 500 (pow 10 18)) t0 ~d1)
  %-  expect
  !>  ?=(^ (find (scow %da (add t0 ~d1)) (trip text.n)))
::
++  test-the-second-key-is-a-switch-like-the-others
  %-  expect
  !>  (~(has in switches) %withdraw-sig)
--
