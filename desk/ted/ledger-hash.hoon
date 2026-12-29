::  ted/ledger-hash: one short line per ledger read, as a hash of the raw
::  noun, for comparing a ledger before and after an upgrade
::  (tools/old-state-rig.sh).  Read-only; molds nothing of ours, so the
::  same file runs against an old agent and a new one.
::
::    -fhlo!ledger-hash
::
/-  spider
/+  *strandio
=,  strand=strand:spider
^-  thread:spider
|=  arg=vase
=/  m  (strand ,vase)
^-  form:m
=/  paths=(list path)
  :~  /totals  /accounts  /allow  /links  /active  /vault/count  /badges
  ==
=|  out=wall
|-  ^-  form:m
?~  paths
  =/  w  (flop out)
  %-  (slog (turn (snoc w "LEDGER-HASH END") |=(l=tape leaf+l)))
  (pure:m !>(w))
;<  n=*  bind:m  (scry * (weld /gx/fhlo-escrow (snoc i.paths %noun)))
=/  l  "LH {(spud i.paths)} {(scow %uv (sham n))}"
$(paths t.paths, out [l out])
