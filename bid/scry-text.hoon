::  bid/scry-text.hoon: runs on the AUCTION ship through click -k; prints
::  one of %fhlo-auctions /x/text scries.  The scripts fill in @@PATH@@.
::  (scripts/fhlo-click.sh drops these comment lines: click -i joins lines)
::
=/  m  (strand ,vase)
;<  =bowl:rand  bind:m  get-bowl
=/  t=@t  .^(@t %gx (weld /(scot %p our.bowl)/fhlo-auction/(scot %da now.bowl) (snoc `path`@@PATH@@ %noun)))
(pure:m !>(`wall`~[(trip t)]))
