::  tests/lib/fhlo-airdrop: unit tests for the Lazy Airdrop rules
::
::    Run on the ship that carries the desk:
::
::      -test /=fhlo-escrow=/tests ~
::
::    Every rule lives in lib/fhlo-airdrop, so these are pure: no agent,
::    no ship, and no network -- the chain answers below are real
::    mainnet responses, captured with curl while this was built, so the
::    decoding is tested against bytes Ethereum actually sent rather
::    than against bytes we invented.
::
::    There is no "claim for that point there" test because there is no
::    such call: %claim carries no payload and the agent passes
::    src.bowl, so only the claiming point can claim.
::
/-  *fhlo-airdrop
/+  *test, *fhlo-airdrop
::
|%
++  t0     ~2026.12.5..06.0.0
++  t1     ~2026.12.5..06.0.1
::  the points, by number, so no name has to be looked up
::
++  p-l1   `@p`65.792                      ::  ~sampel-marwes, owned on L1
++  p-non  `@p`131.328                     ::  never spawned
++  p-l2   `@p`1.829.241.088               ::  deposited to the rollup
++  star   `@p`256                         ::  ~marzod, owned on L1
++  gal    ~zod                            ::  owned on L1
++  moon   `@p`4.295.032.064               ::  a moon
++  comet  `@p`(bex 100)
::  real answers from mainnet, Azimuth.getOwner(uint32), captured
::  2026-12-05 from https://ethereum-rpc.publicnode.com
::
++  r-l1
  '{"jsonrpc":"2.0","id":1,"result":"0x000000000000000000000000d7cb19b5873568e3ee92051c764ee9e41f5b52cc"}'
++  r-non
  '{"jsonrpc":"2.0","id":1,"result":"0x0000000000000000000000000000000000000000000000000000000000000000"}'
++  r-l2
  '{"jsonrpc":"2.0","id":1,"result":"0x0000000000000000000000001111111111111111111111111111111111111111"}'
++  r-err
  '{"jsonrpc":"2.0","id":1,"error":{"code":-32000,"message":"execution reverted"}}'
++  r-short
  '{"jsonrpc":"2.0","id":1,"result":"0x00000000"}'
::
++  own-l1  ^~(`@ux`0xd7cb.19b5.8735.68e3.ee92.051c.764e.e9e4.1f5b.52cc)
::  states
::
++  s0
  ^-  state-2
  (migrate [%0 ~])
++  with
  |=  [who=ship a=chain-answer]
  ^-  state-2
  ::  bound first: a wing straight through an arm (chain.s0) does not
  ::  resolve here
  ::
  =/  s=state-2  s0
  s(chain (~(put by chain.s) who a))
++  ans-l1   (judge own-l1 t0)
++  ans-l2   (judge deposit-address t0)
++  ans-non  (judge 0x0 t0)
--
::
|%
::  §1 the amount
::
++  test-claim-amount
  (expect-eq !>(`@ud`6.162.000.000.000.000.000.000) !>(`@ud`claim-amt))
::
++  test-one-fhlo-is-ten-to-the-eighteen
  (expect-eq !>(`@ud`1.000.000.000.000.000.000) !>(`@ud`one))
::
::  §2 the call we send
::
::    The selector is a constant in the lib; this holds it against
::    zuse's own keccak-256, so a byte-order slip in either fails here
::    rather than by calling some other function on mainnet.
::
++  test-selector-matches-keccak
  (expect-eq !>(`@ux`owner-selector) !>(`@ux`(derive-selector 'getOwner(uint32)')))
::
++  test-selector-is-the-published-value
  (expect-eq !>(`@ux`0x621b.23e2) !>(`@ux`owner-selector))
::
++  test-hex-nibbles-pads-and-orders
  %+  weld
    (expect-eq !>("0001") !>((hex-nibbles 4 1)))
  (expect-eq !>("10100") !>((hex-nibbles 5 65.792)))
::
::  the exact call data curl sent for ~sampel-marwes while this was built
::
++  test-call-data-is-what-mainnet-answered
  =/  want=tape
    %-  zing
    :~  "0x621b23e2"
        "0000000000000000000000000000000000000000000000000000000000010100"
    ==
  (expect-eq !>(want) !>((call-data p-l1)))
::
++  test-rpc-body-carries-the-call
  =/  body=tape  (trip (rpc-body p-l1))
  ;:  weld
    (expect !>(?=(^ (find "eth_call" body))))
    (expect !>(?=(^ (find (call-data p-l1) body))))
    (expect !>(?=(^ (find (trip azimuth) body))))
    (expect !>(?=(^ (find "\"latest\"" body))))
  ::  it must open with a brace: ++ob builds one from its byte rather
  ::  than leaning on a string escape
  ::
    (expect-eq !>(`@ud`123) !>(`@ud`(snag 0 body)))
  ==
::
::  §3 reading the answer
::
++  test-read-owner-of-an-l1-point
  (expect-eq !>(`(unit @ux)`[~ own-l1]) !>((read-owner r-l1)))
::
++  test-read-owner-of-an-unspawned-point
  (expect-eq !>(`(unit @ux)`[~ 0x0]) !>((read-owner r-non)))
::
++  test-read-owner-of-an-l2-point
  (expect-eq !>(`(unit @ux)`[~ deposit-address]) !>((read-owner r-l2)))
::
++  test-read-owner-refuses-an-rpc-error
  (expect-eq !>(`(unit @ux)`~) !>((read-owner r-err)))
::
++  test-read-owner-refuses-a-short-result
  (expect-eq !>(`(unit @ux)`~) !>((read-owner r-short)))
::
++  test-read-owner-refuses-rubbish
  %+  weld
    (expect-eq !>(`(unit @ux)`~) !>((read-owner '')))
  (expect-eq !>(`(unit @ux)`~) !>((read-owner 'not json at all')))
::
++  test-parse-hex
  ;:  weld
    (expect-eq !>(`(unit @ux)`[~ 0xff]) !>((parse-hex "ff")))
    (expect-eq !>(`(unit @ux)`[~ 0xab.cdef]) !>((parse-hex "AbCdEf")))
    (expect-eq !>(`(unit @ux)`~) !>((parse-hex "00g0")))
    (expect-eq !>(`(unit @ux)`~) !>((parse-hex "")))
  ==
::
::  §4 judging an owner
::
++  test-judge-an-l1-owner
  %+  weld
    (expect !>(l1:(judge own-l1 t0)))
  (expect-eq !>(`@ux`own-l1) !>(owner:(judge own-l1 t0)))
::
++  test-judge-an-unspawned-point
  %+  weld
    (expect-eq !>(`?`%.n) !>(l1:(judge 0x0 t0)))
  (expect-eq !>('the point is not spawned on Azimuth') !>(why:(judge 0x0 t0)))
::
++  test-judge-an-l2-point
  %+  weld
    (expect-eq !>(`?`%.n) !>(l1:(judge deposit-address t0)))
  (expect-eq !>('the point is on L2, not L1') !>(why:(judge deposit-address t0)))
::
::  §5 the state versions
::
++  test-migrate-0-to-2-is-empty
  =/  s=state-2  s0
  %+  weld
    (expect-eq !>(`totals`[0 0 0]) !>(`totals`(totals-of s)))
  (expect-eq !>(`@t`default-rpc) !>(`@t`rpc.s))
::
++  test-migrate-1-carries-the-ledger-forward
  =/  s1=state-1  [%1 (~(put by *(map ship grant)) p-l1 [claim-amt claim-amt t0]) 1 claim-amt]
  =/  s2=state-2  (migrate s1)
  ;:  weld
    (expect-eq !>(`totals`[1 claim-amt claim-amt]) !>(`totals`(totals-of s2)))
    (expect-eq !>(`grant`[claim-amt claim-amt t0]) !>(`grant`(grant-of s2 p-l1)))
  ::  the test list is gone: the cache comes up empty, so the carried
  ::  grant stands but no unread point is eligible
  ::
    (expect-eq !>(`?`%.n) !>(`?`(eligible s2 star)))
  ==
::
++  test-migrate-2-keeps-the-ledger
  =/  s=state-2  (with p-l1 ans-l1)
  (expect-eq !>(`state-2`s) !>(`state-2`(migrate s)))
::
::  §6 the gate
::
++  test-the-clan-gate-needs-no-chain
  ;:  weld
    (expect-eq !>(`?`%.n) !>(`?`(right-clan moon)))
    (expect-eq !>(`?`%.n) !>(`?`(right-clan comet)))
    (expect-eq !>(`?`%.y) !>(`?`(right-clan p-l1)))
    (expect-eq !>(`?`%.y) !>(`?`(right-clan star)))
    (expect-eq !>(`?`%.y) !>(`?`(right-clan gal)))
  ==
::
++  test-a-moon-is-refused-even-when-the-chain-says-l1
  =/  s=state-2  (with moon ans-l1)
  %+  weld
    (expect-eq !>(`?`%.n) !>(`?`(eligible s moon)))
  (expect-eq !>(`claim-result`[%answer "refused"]) !>((claim s moon t0)))
::
++  test-a-comet-is-refused
  (expect-eq !>(`claim-result`[%answer "refused"]) !>((claim s0 comet t0)))
::
++  test-an-unread-point-is-not-eligible-and-is-asked-about
  ::  -.(claim …) is not a wing: bind the result, then take its head
  ::
  =/  r  (claim s0 p-l1 t0)
  %+  weld
    (expect-eq !>(`?`%.n) !>(`?`(eligible s0 p-l1)))
  (expect !>(?=(%ask -.r)))
::
++  test-an-l2-point-is-refused-with-the-reason
  =/  s=state-2  (with p-l2 ans-l2)
  %+  weld
    (expect-eq !>(`?`%.n) !>(`?`(eligible s p-l2)))
  %-  expect-eq
  :_  !>((claim s p-l2 t0))
  !>(`claim-result`[%answer "refused: the point is on L2, not L1"])
::
++  test-an-unspawned-point-is-refused-with-the-reason
  =/  s=state-2  (with p-non ans-non)
  %-  expect-eq
  :_  !>((claim s p-non t0))
  !>(`claim-result`[%answer "refused: the point is not spawned on Azimuth"])
::
::  §7 a claim the chain allows, exactly once
::
++  test-an-l1-point-is-granted-once
  =/  s=state-2  (with p-l1 ans-l1)
  =/  r  (claim s p-l1 t0)
  ?>  ?=(%grant -.r)
  =/  s1  s.r
  ;:  weld
    (expect !>(`?`(eligible s p-l1)))
    (expect-eq !>(`grant`[claim-amt claim-amt t0]) !>(`grant`(grant-of s1 p-l1)))
    (expect-eq !>(`totals`[1 claim-amt claim-amt]) !>(`totals`(totals-of s1)))
    (expect-eq !>(`claim-result`[%answer "already claimed"]) !>((claim s1 p-l1 t1)))
  ==
::
++  test-a-granted-point-is-answered-without-the-chain
  =/  s=state-2  (with p-l1 ans-l1)
  =/  r  (claim s p-l1 t0)
  ?>  ?=(%grant -.r)
  ::  forget what the chain said: the grant still answers "already
  ::  claimed" rather than asking again
  ::
  =/  s1=state-2  s.r(chain ~)
  (expect-eq !>(`claim-result`[%answer "already claimed"]) !>((claim s1 p-l1 t1)))
::
++  test-two-claims-sum-in-totals
  =/  s=state-2  (with p-l1 ans-l1)
  =.  chain.s  (~(put by chain.s) star ans-l1)
  =/  r1  (claim s p-l1 t0)
  ?>  ?=(%grant -.r1)
  =/  r2  (claim s.r1 star t1)
  ?>  ?=(%grant -.r2)
  %-  expect-eq
  :_  !>(`totals`(totals-of s.r2))
  !>(`totals`[2 (mul 2 claim-amt) (mul 2 claim-amt)])
--
