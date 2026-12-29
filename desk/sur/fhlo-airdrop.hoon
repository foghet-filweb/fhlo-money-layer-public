::  sur/fhlo-airdrop: Lazy Airdrop types (money layer step 1)
::
::    Every amount is @ud in base units; 1 FHLO = 10^18.
::    A point claims for itself: %claim carries no payload, and the
::    claimer is src.bowl.
::
::    Eligibility is read from Ethereum mainnet, not from a list: see
::    §2 of lib/fhlo-airdrop.  state-1 carried the test-list stub;
::    state-2 carries the cache of chain reads that replaced it.
::
::    This agent stands beside app/fhlo-escrow (escrow pieces 1 and 2)
::    on the same desk.  It shares no state with it, and it changes
::    nothing those pieces own.
::
|%
::  §1 per-ship record
::
::    airdropped  what the point was granted, once, for ever
::    balance     what it holds now (step 1 never spends, so the two
::                are equal; later steps move balance only)
::    claimed-at  when the claim landed
::
+$  grant
  $:  airdropped=@ud
      balance=@ud
      claimed-at=@da
  ==
::  §2 one answer from the chain about one point
::
::    owner  Azimuth's owner of the point, as read on L1
::    l1     is this an L1 point: spawned, and not deposited to the
::           naive rollup
::    why    why not, when l1 is %.n; '' when it is %.y
::    when   when the read landed
::
+$  chain-answer
  $:  l1=?
      owner=@ux
      why=@t
      when=@da
  ==
::  §3 requests, mark %noun or %fhlo-airdrop-action
::
::    %claim has no payload.  There is no "claim for that ship there".
::
+$  action  $%([%claim ~])
::  §4 admin, accepted from our only
::
::    %read     read one point now, without waiting for it to claim
::    %forget   drop a cached answer, so the next claim reads again
::    %set-rpc  the JSON-RPC endpoint the reads go to
::    %settle   re-poke %fhlo-escrow with the claim of a point this
::              agent has already granted.  The grant lives here; the
::              balance lives in the ledger, and the poke that carries
::              one to the other can be refused (no %airdrop role yet,
::              a halted ledger).  The grant is not rolled back when
::              that happens -- the chain read it rests on cost a real
::              eth_call -- so this is the retry.  It cannot
::              double-credit: the ledger's %claim-airdrop is
::              idempotent on the point.
::
+$  admin
  $%  [%read who=ship]
      [%forget who=ship]
      [%set-rpc url=@t]
      [%settle who=ship]
  ==
::  §5 state
::
::    state-0  the empty pre-airdrop state
::    state-1  the airdrop ledger, eligibility from a hard-coded list
::    state-2  the same ledger, eligibility read from the chain
::
::    ++migrate in lib/fhlo-airdrop brings any of them up to state-2.
::    Grants, claims and the total carry forward; the cache starts
::    empty, because an answer from the chain is only ever cached, never
::    authoritative, and a fresh read costs one eth_call.
::
+$  state-0  [%0 ~]
+$  state-1
  $:  %1
      grants=(map ship grant)
      claims=@ud
      airdropped-total=@ud
  ==
+$  state-2
  $:  %2
      grants=(map ship grant)
      claims=@ud
      airdropped-total=@ud
      chain=(map ship chain-answer)
      asking=(set ship)
      pending=(set ship)
      rpc=@t
  ==
+$  versioned-state
  $%  state-0
      state-1
      state-2
  ==
::  §6 scry results
::
::    /x/totals, in base units
::
+$  totals
  $:  claims=@ud
      airdropped-total=@ud
      balance-sum=@ud
  ==
--
