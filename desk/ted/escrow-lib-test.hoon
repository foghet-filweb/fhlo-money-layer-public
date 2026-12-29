::  ted/escrow-lib-test: unit checks for lib/fhlo-escrow (no state, no pokes)
::
::    At genesis reserve the %lot-pending reserve refusal needs ~317,000
::    pending lots, so no poke reaches it; these call the gate the agent
::    uses, with small reserves.
::
/-  spider
/+  *strandio, *fhlo-escrow
=,  strand=strand:spider
|%
++  lot   ^~((mul 6.162 (pow 10 18)))       ::  = lot-amt in app/fhlo-escrow
++  low   "reserve below the pending lots plus one"
++  t
  |=  [name=tape ok=?]
  ^-  tape
  ?:(ok "PASS  {name}" "FAIL  {name}")
--
^-  thread:spider
|=  arg=vase
=/  m  (strand ,vase)
^-  form:m
=/  none=(map @ud ship)  ~
=/  nec2=(map @ud ship)  (my ~[[2 ~nec]])
=/  out=wall
  :~  (t "one lot of reserve, none pending: ok" =(~ (lot-pending-why lot none ~zod lot)))
      (t "one base unit short of one lot: refused" =(`low (lot-pending-why (dec lot) none ~zod lot)))
      (t "zero reserve: refused" =(`low (lot-pending-why 0 none ~zod lot)))
      (t "one pending, 2 lots minus 1: refused" =(`low (lot-pending-why (dec (mul 2 lot)) nec2 ~zod lot)))
      (t "one pending, exactly 2 lots, another ship: ok" =(~ (lot-pending-why (mul 2 lot) nec2 ~zod lot)))
      (t "same ship already pending: refused" =(`"~nec already has an unpaid lot" (lot-pending-why (mul 2 lot) nec2 ~nec lot)))
      (t "reserve is checked before the ship" =(`low (lot-pending-why lot nec2 ~nec lot)))
  ==
=/  bad  (lien out |=(l=tape =("FAIL" (scag 4 l))))
=.  out  (snoc out ?:(bad "FAIL" "ALL PASS"))
%-  (slog (turn out |=(l=tape leaf+l)))
(pure:m !>(out))
