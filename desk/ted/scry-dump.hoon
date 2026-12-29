::  ted/scry-dump: print the ledger's figures as text, for comparing one
::  version of the kernel with the next across a live upgrade.
::
::    -fhlo!scry-dump
::
::    Read-only: it pokes nothing.  Every line is a scry the dojo could
::    make by hand; they are printed together so a migration can be
::    proved by diffing two runs instead of by trusting a reading.  The
::    accounts and the allow-list are printed as one jam each (@uw), so
::    the comparison is exact and not a summary.
::
/-  spider, *fhlo-escrow
/+  *strandio
=,  strand=strand:spider
::
^-  thread:spider
|=  arg=vase
=/  m  (strand ,vase)
^-  form:m
;<  st=status   bind:m  (scry status /gx/fhlo-escrow/status/noun)
;<  tt=totals   bind:m  (scry totals /gx/fhlo-escrow/totals/noun)
::  as a bare noun and jammed: the exact balances, with no mold of ours
::  in the way (the account union does not compose into a cell mold here)
;<  ac=*  bind:m  (scry * /gx/fhlo-escrow/accounts/noun)
;<  vc=@ud      bind:m  (scry @ud /gx/fhlo-escrow/vault/count/noun)
;<  al=*  bind:m  (scry * /gx/fhlo-escrow/allow/noun)
;<  lk=(map @ux ship)  bind:m  (scry (map @ux ship) /gx/fhlo-escrow/links/noun)
;<  av=(map ship @ux)  bind:m  (scry (map ship @ux) /gx/fhlo-escrow/active/noun)
;<  bg=(list badge-view)  bind:m
  (scry (list badge-view) /gx/fhlo-escrow/badges/noun)
;<  pv=permit-view  bind:m  (scry permit-view /gx/fhlo-escrow/permit/settings/noun)
;<  rc=reserve-check  bind:m  (scry reserve-check /gx/fhlo-escrow/reserve-check/noun)
=/  out=wall
  :~  "status      {<halted.st>} seq={(a-co:co next-seq.st)} sandbox={<sandbox.st>} top-up={<top-up.st>}"
      "genesis     {(a-co:co base.genesis.tt)}"
      "total-in    {(a-co:co base.total-in.tt)}"
      "custody     {(a-co:co base.custody.tt)}"
      "withdrawn   {(a-co:co base.withdrawn.tt)}"
      "wallets     {(a-co:co base.w1.wallets.tt)} / {(a-co:co base.w2.wallets.tt)}"
      "invariants  i1={<i1.tt>} i2={<i2.tt>} i3={<i3.tt>}"
      "vault       {(a-co:co vc)} receipts"
      "badges      {(a-co:co (lent bg))}"
      "links       {(a-co:co ~(wyt by lk))} linked, {(a-co:co ~(wyt by av))} active"
      "signer      {<signer.pv>} chain={(a-co:co chain.pv)} issued={(a-co:co issued.pv)}"
      "reserve     {(a-co:co base.reserve.rc)} ok={<ok.rc>} sold={(a-co:co lots-sold.rc)}"
      "accounts    {(trip (scot %uw (jam ac)))}"
      "allow       {(trip (scot %uw (jam al)))}"
  ==
%-  (slog (turn out |=(l=tape leaf+l)))
(pure:m !>(out))
