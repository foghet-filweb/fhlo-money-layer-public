::  tests/lib/fhlo-auction: unit tests for the LOCKED BID
::
::    Run on the ship that carries the desk:
::
::      -test /=fhlo-escrow=/tests ~
::
::    Mike, 12 December 2026: every bidder locks USDC covering the bid
::    before the sealed bid is accepted; the winner's lock pays at close;
::    losers' locks are released in full; a sealed bid is binding and a
::    winner cannot back out; a winning ship that does not pay loses its
::    bidding rights for ever and its lot goes back to the Reserve.
::
::    The lock contract is Ethereum work, parked.  So the rules live in
::    lib/fhlo-auction as pure gates over a confirmed-lock INPUT, and
::    each case Mike named is a test here -- no chain, no key, no ship.
::
/-  *fhlo-auction
/+  *test, *fhlo-auction
::
|%
++  t0     ~2026.12.12..22.0.0
++  p1     ~sampel-palnet
++  p2     ~sampel-marsev
++  wal    0xdead.beef                      ::  p1's linked wallet
++  other  0xfeed.face                      ::  somebody else's
++  usd    |=(n=@ud (mul n 1.000.000))      ::  tUSD base units, 6 dp
++  non    `(unit tape)`~
::  a confirmed lock of `n` tUSD in state `st`, placed by `w`
::
++  lk
  |=  [n=@ud st=lock-state w=@ux]
  ^-  lock
  [0xabc1 w (usd n) t0 ~ st]
++  held   |=(n=@ud (lk n %held wal))
::  ++lock-why's six arguments, with one lock already recorded or none
::
++  ask
  |=  [have=(unit lock) linked=(unit @ux) w=@ux n=@ud seen=? why=(unit tape)]
  (lock-why have linked w (usd n) seen why)
++  fresh  |=(n=@ud (ask ~ `wal wal n | ~))
--
::
::    Clay composes a file's top-level hoons with =>, so the constants
::    above are the subject of the tests below.
::
|%
::  THE BID NEEDS A CONFIRMED LOCK THAT COVERS IT
::
++  test-a-bid-with-no-lock-is-refused
  %+  expect-eq
    !>(`(unit tape)`[~ "no confirmed USDC lock covers this bid"])
  !>((bid-lock-why ~ wal (usd 100)))
::
++  test-a-lock-short-of-the-bid-is-refused
  ;:  weld
    %+  expect-eq
      ::  ++a-co:co writes a @ud without dots, which is what the refusal
    ::  a bidder reads says: 99000000 base units is 99 tUSD
    !>(`(unit tape)`[~ "the lock covers 99000000, the bid is 100000000"])
    !>((bid-lock-why `(held 99) wal (usd 100)))
    ::  one base unit short is still short
    (expect-eq !>(%.y) !>(?=(^ (bid-lock-why `[0xabc1 wal (dec (usd 100)) t0 ~ %held] wal (usd 100)))))
  ==
::
++  test-a-lock-that-covers-the-bid-is-taken
  ;:  weld
    (expect-eq !>(non) !>((bid-lock-why `(held 100) wal (usd 100))))
    (expect-eq !>(non) !>((bid-lock-why `(held 500) wal (usd 100))))
  ==
::
++  test-a-lock-from-another-wallet-is-refused
  %+  expect-eq
    !>(`(unit tape)`[~ "the lock was placed by another wallet"])
  !>((bid-lock-why `(lk 100 %held other) wal (usd 100)))
::
::  a bid cannot rest on a lock that is no longer held: once the auction
::  has cleared, the lock is settling, settled, released or forfeit
::
++  test-a-bid-cannot-rest-on-a-spent-lock
  ;:  weld
    %+  expect-eq
      !>(`(unit tape)`[~ "the lock is settling, not held"])
    !>((bid-lock-why `(lk 100 %settling wal) wal (usd 100)))
    (expect-eq !>(%.y) !>(?=(^ (bid-lock-why `(lk 100 %settled wal) wal (usd 100)))))
    (expect-eq !>(%.y) !>(?=(^ (bid-lock-why `(lk 100 %released wal) wal (usd 100)))))
    (expect-eq !>(%.y) !>(?=(^ (bid-lock-why `(lk 100 %defaulted wal) wal (usd 100)))))
  ==
::
::  WHICH CONFIRMED LOCKS THE KERNEL WILL RECORD
::
++  test-a-good-lock-is-recorded
  (expect-eq !>(non) !>((fresh 100)))
::
++  test-a-lock-of-nothing-is-refused
  (expect-eq !>(`(unit tape)`[~ "a lock of nothing"]) !>((fresh 0)))
::
++  test-one-transaction-backs-one-lock
  %+  expect-eq
    !>(`(unit tape)`[~ "that transaction already backs a lock"])
  !>((ask ~ `wal wal 100 & ~))
::
++  test-a-second-lock-for-the-same-auction-is-refused
  %+  expect-eq
    !>(`(unit tape)`[~ "a lock is already recorded for this auction"])
  !>((ask `(held 100) `wal wal 100 | ~))
::
++  test-a-lock-needs-a-linked-wallet-that-matches
  ;:  weld
    %+  expect-eq
      !>(`(unit tape)`[~ "no wallet is linked, so no lock can be matched to a bidder"])
    !>((ask ~ ~ wal 100 | ~))
    %+  expect-eq
      !>(`(unit tape)`[~ "the lock was placed by a wallet that is not the bidder's"])
    !>((ask ~ `other wal 100 | ~))
  ==
::
::  a ship that may not bid may not lock either, and the reason it is
::  given is ++eligible's own -- a permanent bar included
::
++  test-an-ineligible-ship-may-not-lock
  %+  expect-eq
    !>(`(unit tape)`[~ barred-text])
  !>((ask ~ `wal wal 100 | (bar-why `3)))
::
::  THE BANNED-BIDDER LIST (Mike, 12 December 2026; worded 17 December).
::  ++eligible reads the bidder's @p against the list before anything
::  else and hands ++bar-why what it found.  The list is private, so the
::  refusal says only this, and the same words whichever lot was not paid
::  for: no auction number, no other ship, no count of the list.
::
++  test-a-ship-not-on-the-list-may-bid
  (expect-eq !>(non) !>((bar-why ~)))
::
++  test-a-listed-ship-is-refused-in-mikes-words
  (expect-eq !>(`(unit tape)`[~ "This ship can't bid. It won an earlier lot and didn't pay."]) !>((bar-why `3)))
::
++  test-the-refusal-names-no-auction
  ;:  weld
    (expect-eq !>((bar-why `1)) !>((bar-why `99)))
    (expect-eq !>(%.n) !>(?=(^ (find "1" barred-text))))
    (expect-eq !>(%.n) !>(?=(^ (find "99" barred-text))))
    (expect-eq !>(%.n) !>(?=(^ (find "auction" barred-text))))
  ==
::
::  red-team finding 15: the bar holds the wallet too.  A listed ship may
::  not link again, and no ship may take a listed ship's wallet; the
::  words are the bar's own.
::
++  test-the-bar-holds-the-wallet
  ;:  weld
    (expect-eq !>(non) !>((link-bar-why ~ ~)))
    (expect-eq !>(non) !>((link-bar-why ~ `~)))
    (expect-eq !>(`(unit tape)`[~ barred-text]) !>((link-bar-why `3 ~)))
    (expect-eq !>(`(unit tape)`[~ barred-text]) !>((link-bar-why `3 `~)))
    (expect-eq !>(`(unit tape)`[~ barred-text]) !>((link-bar-why ~ ``7)))
  ==
::
::  WHAT THE BID FORM SHOWS AS THE BIDDER TYPES (Mike, 17 December 2026):
::  price per token x 6,162 = the most you could pay.
::
++  test-one-lot-is-6162-tokens
  (expect-eq !>(6.162) !>(lot-tokens))
::
++  test-the-most-you-could-pay-is-per-token-times-6162
  ;:  weld
    ::  0.05 a token is the reserve itself, which is how the reserve was
    ::  worked out in the first place (++reserve-price, A8)
    (expect-eq !>(reserve-price) !>((most-to-pay 50.000)))
    (expect-eq !>(`@ud`308.100.000) !>((most-to-pay 50.000)))
    ::  1 USDC a token
    (expect-eq !>(`@ud`6.162.000.000) !>((most-to-pay 1.000.000)))
    ::  a tenth of a cent a token, and nothing typed yet
    (expect-eq !>(`@ud`6.162.000) !>((most-to-pay 1.000)))
    (expect-eq !>(`@ud`0) !>((most-to-pay 0)))
  ==
::
++  test-base-units-print-as-usdc
  ;:  weld
    (expect-eq !>("308.100000") !>((usd-text 308.100.000)))
    (expect-eq !>("0.050000") !>((usd-text 50.000)))
    (expect-eq !>("0.000000") !>((usd-text 0)))
    (expect-eq !>("1.000000") !>((usd-text 1.000.000)))
    (expect-eq !>("0.000001") !>((usd-text 1)))
    (expect-eq !>("6162.000000") !>((usd-text 6.162.000.000)))
  ==
::
++  test-the-form-sentence-is-mikes
  %+  expect-eq
    !>('0.050000 x 6,162 = 308.100000 USDC, the most you could pay (the winner pays the second-highest bid).')
  !>((most-text 50.000))
::
::  AT CLOSE: THE WINNER SETTLES, EVERY LOSER IS RELEASED IN FULL
::
++  test-the-winner-settles-at-the-clearing-price
  =/  w  (at-close (held 500) & (usd 300))
  ;:  weld
    (expect-eq !>(%settling) !>(state.w))
    (expect-eq !>(`(usd 300)) !>(pays.w))
    ::  the lock itself is untouched: the contract still holds 500
    (expect-eq !>((usd 500)) !>(amount.w))
    ::  it pays 300 and 200 comes back (Vickrey, so pays <= the bid)
    (expect-eq !>([(usd 300) (usd 200)]) !>((owed w)))
  ==
::
++  test-a-loser-is-released-in-full
  =/  l  (at-close (held 500) | (usd 300))
  ;:  weld
    (expect-eq !>(%released) !>(state.l))
    (expect-eq !>(`(unit @ud)`~) !>(pays.l))
    (expect-eq !>((usd 500)) !>(amount.l))
    ::  owes nothing, and the whole 500 comes back
    (expect-eq !>([0 (usd 500)]) !>((owed l)))
  ==
::
++  test-a-winner-that-pays-its-whole-lock-gets-nothing-back
  (expect-eq !>([(usd 500) 0]) !>((owed (at-close (held 500) & (usd 500)))))
::
::  AFTER CLOSE: WHAT THE COLLECTOR'S ANSWER DOES
::
++  test-a-paid-lock-is-settled
  (expect-eq !>(%settled) !>(state:(at-result (at-close (held 500) & (usd 300)) %paid)))
::
::  the winner that somehow does not pay: the lock is NOT released back
::  to it, and the ship is barred for ever (++eligible, proven on a ship)
::
++  test-a-defaulting-winner-forfeits-its-lock
  =/  d  (at-result (at-close (held 500) & (usd 300)) %default)
  ;:  weld
    (expect-eq !>(%defaulted) !>(state.d))
    (expect-eq !>(%.n) !>(=(%released state.d)))
  ==
::
::  our own failure is not the bidder's: the lock goes back in full
::
++  test-a-void-auction-releases-the-winner-in-full
  =/  v  (at-result (at-close (held 500) & (usd 300)) %void)
  ;:  weld
    (expect-eq !>(%released) !>(state.v))
    (expect-eq !>([0 (usd 500)]) !>((owed v)))
  ==
::
++  test-a-held-collection-leaves-the-lock-settling
  =/  h  (at-close (held 500) & (usd 300))
  (expect-eq !>(h) !>((at-result h %held)))
::
::  THE LOCK AND THE CLEARING PRICE TOGETHER: the Vickrey price is never
::  more than the winner's own bid, so a lock that covers the bid always
::  covers what the winner is asked to pay
::
++  test-the-clearing-price-never-exceeds-the-winners-lock
  =/  bids=(list [who=ship amount=@ud])  ~[[p1 (usd 500)] [p2 (usd 300)]]
  =/  win  (clear bids (usd 100))
  ?~  win  (expect-eq !>('a winner') !>('no winner'))
  =/  w  (at-close (held 500) & price.u.win)
  ;:  weld
    (expect-eq !>(p1) !>(who.u.win))
    (expect-eq !>((usd 300)) !>(price.u.win))
    (expect-eq !>(%.y) !>((lte price.u.win amount.w)))
    (expect-eq !>([(usd 300) (usd 200)]) !>((owed w)))
  ==
::
::  THE TIE-BREAK (Mike, 13 December 2026): "the higher number wins a bid
::  in the event of a tie" -- the higher Azimuth point number, so a tie
::  goes to the Little Guy and not to the galaxy sitting at 0.
::
++  test-a-tie-goes-to-the-higher-point-number
  =/  two  (clear ~[[~zod (usd 500)] [p1 (usd 500)]] (usd 100))
  ?~  two  (expect-eq !>('a winner') !>('no winner'))
  ;:  weld
    ::  ~sampel-palnet is a far higher point number than ~zod
    (expect-eq !>(p1) !>(who.u.two))
    (expect-eq !>(%.y) !>((gth `@`p1 `@`~zod)))
    ::  Vickrey: the second price is the tied amount itself
    (expect-eq !>((usd 500)) !>(price.u.two))
    ::  and the galaxy that tied and lost gets its lock back in full
    (expect-eq !>([0 (usd 500)]) !>((owed (at-close (held 500) | price.u.two))))
  ==
::
++  test-a-tie-at-the-top-of-three-still-goes-to-the-higher
  =/  three  (clear ~[[~zod (usd 500)] [p1 (usd 500)]] (usd 100))
  =/  four   (clear ~[[p2 (usd 300)] [~zod (usd 500)] [p1 (usd 500)]] (usd 100))
  ;:  weld
    (expect-eq !>(three) !>(four))
    (expect-eq !>(`p1) !>(?~(four ~ `who.u.four)))
  ==
::
::  a tie below the reserve price is still no sale (rule 17)
::
++  test-a-tie-under-the-reserve-is-no-sale
  %+  expect-eq
    !>(`(unit [who=ship price=@ud])`~)
  !>((clear ~[[~zod (usd 50)] [p1 (usd 50)]] (usd 100)))
--
