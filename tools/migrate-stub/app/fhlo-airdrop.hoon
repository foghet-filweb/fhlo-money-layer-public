::  tools/migrate-stub/app/fhlo-airdrop.hoon: version 0 of the agent
::
::    NOT part of the desk.  The fake-ship run commits this first, so
::    that committing the real app/fhlo-airdrop over it makes Gall call
::    on-load with a live state-0 vase.  That is the migration the job
::    asks for, proven on a running ship rather than only in a test.
::
::    It holds the empty pre-airdrop state and does nothing else.
::
/-  *fhlo-airdrop
/+  default-agent, dbug
::
%-  agent:dbug
=|  state-0
=*  state  -
^-  agent:gall
|_  =bowl:gall
+*  this  .
    def   ~(. (default-agent this %|) bowl)
::
++  on-init  `this(state [%0 ~])
++  on-save  !>(`versioned-state`state)
++  on-load  |=(old=vase `this(state !<(state-0 old)))
++  on-poke   on-poke:def
++  on-peek   on-peek:def
++  on-watch  on-watch:def
++  on-leave  on-leave:def
++  on-agent  on-agent:def
++  on-arvo   on-arvo:def
++  on-fail   on-fail:def
--
