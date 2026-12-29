::  sur/fhlo-auction: the reserve-lot auction (PIECE5-DESIGN-REV2.md)
::
::    %fhlo-auction takes wallet links and sealed bids, closes, checks
::    each bid through the relay's /verify, clears (Vickrey, reserve
::    price), records %lot-pending in escrow and hands the winner's bid
::    to %fhlo-collect, which collects through the relay and records
::    %lot-paid or %lot-default.  Amounts are tUSD base units (6 dp).
::
|%
++  window         ~m10                     ::  A7: bid deadline = close-at + window
++  reserve-price  308.100.000              ::  A8: 0.05 x 6,162 tUSD
++  confirmations  12                       ::  §4.4
++  margin         ~m5                      ::  a tx unmined this long after the
                                            ::  deadline can only revert
::
+$  phase
  $?  %open                                 ::  taking bids
      %verifying                            ::  closed; /verify per bid
      %pending                              ::  cleared; %lot-pending sent
      %collecting                           ::  with %fhlo-collect
      %paid  %default  %held  %no-sale
  ==
+$  status  ?(%sealed %invalid %won %lost %no-sale %paid %default %held)
+$  bid
  $:  fp=@uv                                ::  (sham n amount json)
      amount=@ud
      wallet=@ux
      json=@t                               ::  sign-bid output, compact
      valid=(unit ?)                        ::  /verify answer
  ==
::  a bidder's locked USDC: the money behind a sealed bid (Mike, 12
::  December 2026).  Every bidder locks USDC covering the bid BEFORE the
::  sealed bid is accepted; at close the winner's lock pays and every
::  loser's lock is released IN FULL.  A sealed bid is binding and a
::  winner cannot back out: no action releases a lock, and the only arm
::  that moves one is the clearing itself.
::
::    The lock contract is Ethereum work parked with the rest of Sepolia,
::    so the kernel takes a confirmed lock as an INPUT it checks and
::    never as something it can cause.  `tx` is the transaction a watcher
::    saw confirmed; no two locks may come from one tx.  Stablecoins
::    never enter escrow (rule 20), so no FHLO account ever holds one of
::    these amounts -- they are tUSD base units (6 dp), like a bid.
::
+$  lock-state
  $?  %held        ::  confirmed and binding: what a sealed bid rests on
      %settling    ::  the winner's, paying `pays` of `amount` at close
      %settled     ::  the settlement is confirmed
      %released    ::  a loser's, or a voided auction's: released IN FULL
      %defaulted   ::  a winner that did not pay.  It is barred for ever
                   ::  (rule 21 sends the lot back to Reserve); the
                   ::  kernel claims nothing about where the USDC went
  ==
+$  lock
  $:  tx=@ux                                ::  the confirmed lock tx
      wallet=@ux                            ::  must be the bidder's link
      amount=@ud                            ::  locked, and confirmed
      when=@da                              ::  when the kernel took it
      pays=(unit @ud)                       ::  the clearing price, at close
      state=lock-state
  ==
+$  auction
  $:  close-at=@da
      deadline=@ud                          ::  unix seconds, announced at open
      =phase
      bids=(map ship bid)                   ::  losers dropped at clearing
      published=(list [who=ship fp=@uv =status])
      winner=(unit ship)
      price=@ud                             ::  state only; never scried
  ==
+$  state-0
  $:  %0
      links=(map @ux ship)                  ::  A3: one-to-one
      wallets=(map ship @ux)
      nonces=(map ship @ud)                 ::  next link nonce per ship
      auctions=(map @ud auction)
      log=(list [n=@ud who=ship fp=@uv])    ::  A9: append-only, newest first
      bars=(map ship @ud)                   ::  A11: ship -> defaulted auction
      moons-bid=?                           ::  A5: sandbox only, off
      spacing=(unit @dr)                    ::  A6: recurring, off
      relay=@t                              ::  relay base URL
  ==
::  state-1 adds the relay token (never scried) and the auth probe's
::  last answers (HTTP codes: no token, with token; 0 = none yet)
::
+$  state-1
  $:  %1
      links=(map @ux ship)
      wallets=(map ship @ux)
      nonces=(map ship @ud)
      auctions=(map @ud auction)
      log=(list [n=@ud who=ship fp=@uv])
      bars=(map ship @ud)
      moons-bid=?
      spacing=(unit @dr)
      relay=@t
      token=@t                              ::  bearer token for POST /verify
      probe=[none=@ud with=@ud]
  ==
::  state-2 drops moons-bid.  Kernel spec rule 18: only L1 planets, stars
::  and galaxies may bid, so there is no switch that lets a moon in.
::
+$  state-2
  $:  %2
      links=(map @ux ship)
      wallets=(map ship @ux)
      nonces=(map ship @ud)
      auctions=(map @ud auction)
      log=(list [n=@ud who=ship fp=@uv])
      bars=(map ship @ud)
      spacing=(unit @dr)
      relay=@t
      token=@t
      probe=[none=@ud with=@ud]
  ==
::  state-3 adds the locks (Mike, 12 December 2026): one per auction per
::  bidder, keyed [auction who], and the set of lock transactions already
::  counted, so no tx backs two locks.
::
+$  state-3
  $:  %3
      links=(map @ux ship)
      wallets=(map ship @ux)
      nonces=(map ship @ud)
      auctions=(map @ud auction)
      log=(list [n=@ud who=ship fp=@uv])
      ::  A11: the banned-bidder list -- a ship that won a lot and did
      ::  not pay, and the auction it did not pay for.  The host's own
      ::  record: no view carries it and no ship can read it (gall
      ::  answers +on-peek to our ship alone).  Nothing takes a ship off.
      bars=(map ship @ud)
      spacing=(unit @dr)
      relay=@t
      token=@t
      probe=[none=@ud with=@ud]
      locks=(map [n=@ud who=ship] lock)
      lock-txs=(set @ux)
  ==
::  public views (S177), marked %noun, for a tester's %fhlo-bidder; a
::  copy is urbit/fhlo-bid/desk/sur/fhlo-bid.hoon: keep the two in step.
::  None of them holds a bid (A9).
::    /open        every open auction: number, close time, bid deadline
::    /me/<ship>   that ship's own view; only that ship may watch it
::    /most/<per>  what a bid of `per` a token would cost at most
::
+$  open-view  (list [n=@ud close-at=@da deadline=@ud])
+$  me-view
  $:  link-message=@t                       ::  what the wallet signs to link (A3)
      wallet=(unit @ux)                     ::  the linked wallet, if any
      not-eligible=(unit @t)                ::  why this ship may not bid, or ~
      open-bid=(unit @ud)                   ::  an auction holding its open bid (A13)
      logged=(list [n=@ud fp=@uv])          ::  its fingerprints in the log (A9)
  ==
::  the live bid form's own read: arithmetic over a price the bidder is
::  still typing, naming no bidder and holding no bid of anyone's
::
+$  most-view
  $:  per=@ud                               ::  price per token, 6 dp
      tokens=@ud                            ::  6.162, one reserve lot
      most=@ud                              ::  per x tokens: the ceiling
      reserve=@ud                           ::  the whole lot's reserve
      below=?                               ::  under it: a bid here sells
                                            ::  nothing, so no lock is worth
                                            ::  placing
      text=@t                               ::  the same, in words to print
  ==
::  mark %fhlo-auction-action: from any ship (src is the bidder)
::
+$  action
  $%  [%link wallet=@ux sig=@ux]
      [%bid auction=@ud amount=@ud bid=@t]
  ==
::  mark %fhlo-auction-admin: our only
::
+$  admin
  $%  [%open n=@ud close-at=@da]
      [%close n=@ud]
      [%spacing s=(unit @dr)]
      [%relay url=@t]
      [%relay-token t=@t]                   ::  scripts/relay-token.sh
      [%probe-auth ~]                       ::  /verify without, then with, the token
      ::  a lock the watcher saw confirmed on chain, for an open auction.
      ::  There is no arm that clears a bar: a non-paying winner loses its
      ::  bidding rights PERMANENTLY (Mike, 12 December 2026), so the
      ::  sandbox's old %clear-bar is gone rather than left to be found.
      [%lock n=@ud who=ship tx=@ux wallet=@ux amount=@ud]
  ==
::  mark %fhlo-auction-result: %fhlo-collect -> %fhlo-auction (our)
::
::    %default: the bidder's own failure (400 refused, or the tx reverted):
::              lot back to Reserve AND the winner is barred
::    %void:    our failure (401, no answer, busy or unmined past the
::              deadline): lot back to Reserve, no sale, NO bar
+$  result  [n=@ud what=?(%paid %default %held %void)]
::
::  %fhlo-collect
::
+$  job-phase  ?(%collect %poll %held %paid %default %void)
+$  job-0
  $:  bid=@t
      price=@ud
      deadline=@ud
      relay=@t
      tx=(unit @ux)
      phase=job-phase
      note=@t
      polls=@ud
  ==
+$  job
  $:  bid=@t
      price=@ud
      deadline=@ud
      relay=@t
      tx=(unit @ux)
      phase=job-phase
      note=@t
      polls=@ud
      token=@t                              ::  bearer token for POST /collect
  ==
::  mark %fhlo-collect-action: our only
::    %collect from %fhlo-auction; %relay-token and %rearm from
::    scripts/relay-token.sh: %relay-token replaces the token in every
::    job; %rearm (sent after the relay has restarted) resumes every job
::    held for a refused token
::
+$  collect-action
  $%  [%collect n=@ud bid=@t price=@ud deadline=@ud relay=@t token=@t]
      [%relay-token t=@t]
      [%rearm ~]
  ==
--
