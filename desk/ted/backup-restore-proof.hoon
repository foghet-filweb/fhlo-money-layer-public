::  ted/backup-restore-proof: §16 item 5 -- the off-site backup, and a
::  restore that is PROVED rather than hoped for.
::
::    Mike, 13 December 2026: "encrypted off-site ledger backup with a
::    tested restore".  A backup nobody has restored is a rumour, so this
::    thread is the test, and it runs in two phases with the encryption
::    in between, on unix, by tools/ledger-backup.sh.
::
::      -fhlo!backup-restore-proof %arm
::
::    arms the proof: it gives the ledger a THROWAWAY sandbox signer key,
::    derived here from the time and held nowhere, so that the next dump
::    is taken from a ledger that HAS a key -- which is the only way to
::    prove the dump leaves it behind.  (The real key is not in this repo
::    and never will be; see §16 point 9.)
::
::    then
::
::      -fhlo!backup-restore-proof %dump
::
::    which writes the ledger, jammed and in base64 text, to the desk as
::    /ledger-backup/txt -- the desk is mounted, so the file lands next to
::    the pier, where openssl can reach it:
::
::      tools/ledger-backup.sh seal <pier>/fhlo/ledger-backup.txt KEY OUT
::      tools/ledger-backup.sh test OUT/fhlo-ledger-*.enc KEY <pier>/fhlo/ledger-backup.txt
::      tools/ledger-backup.sh restore OUT/fhlo-ledger-*.enc KEY restored.txt
::      cp restored.txt <pier>/fhlo/restored.txt   &&   |commit %fhlo
::
::    and then
::
::      -fhlo!backup-restore-proof %check
::
::    which proves four things about the file that came back through
::    openssl: that the ledger's own dump carries no signer key while the
::    ledger has one; that it carries the ledger (the sequence, the
::    genesis, the flags and the notices all agree with the live scries);
::    that the restored TEXT is the dump, character for character; and
::    that it cues back to the very noun the ledger would hand out now.
::
::    What this thread does NOT do, on purpose: push the restored state
::    back into a running agent.  A poke that overwrites balances is a
::    back door into every one of them, so it stays PARKED until Mike
::    says who holds the passphrase and who may fire it.
::
/-  spider, *fhlo-escrow
/+  *strandio, *fhlo-escrow
=,  strand=strand:spider
|%
+$  res  [ok=? why=tape]
++  rm   (strand ,res)
++  pass  `res`[& ~]
++  fail  |=(why=tape `res`[| why])
::
++  try
  |=  =cage
  =/  m  (strand ,(unit tang))
  ^-  form:m
  ;<  our=@p  bind:m  get-our
  ;<  ~  bind:m
    (send-raw-card %pass /proof %agent [our %fhlo-escrow] %poke cage)
  ^-  form:m
  |=  tin=strand-input:strand
  ?+  in.tin  `[%skip ~]
      ~  `[%wait ~]
      [~ %agent * %poke-ack *]
    ?.  =(/proof wire.u.in.tin)  `[%skip ~]
    `[%done p.sign.u.in.tin]
  ==
::
++  say  |=(t=tang ?~(t "no reason" ~(ram re i.t)))
::
++  aok
  |=  a=admin
  =/  m  (strand ,res)
  ^-  form:m
  ;<  r=(unit tang)  bind:m  (try %fhlo-escrow-admin !>(a))
  ?~  r  (pure:m pass)
  (pure:m (fail "unexpected refusal: {(say u.r)}"))
::
::  the backup, as the ledger hands it out
++  dump
  =/  m  (strand ,state-11)
  ^-  form:m
  (scry state-11 /gx/fhlo-escrow/backup/noun)
::
::  the restored file, as clay holds it after the openssl round trip
++  file
  =/  m  (strand ,wain)
  ^-  form:m
  (scry wain /cx/fhlo/restored/txt)
::
++  text  |=(w=wain `@t`(crip (zing (turn w trip))))
--
::
^-  thread:spider
|=  arg=vase
=/  m  (strand ,vase)
^-  form:m
=+  !<([~ phase=@tas] arg)
?:  =(%arm phase)
  ::  a key made from the clock, kept nowhere, refused outside a sandbox
  ;<  now=@da  bind:m  get-time
  =/  key  `@ux`(shax (jam ['fhlo backup restore proof' now]))
  ;<  r=res  bind:m  (aok [%set-withdrawal-signer `key])
  =/  out=wall
    ?.  ok.r  ~["FAIL  {why.r}"]
    :~  "ARMED: the ledger now has a sandbox signer at {<(key-address key)>}"
        "the key itself is in no file; now run %dump"
    ==
  %-  (slog (turn out |=(l=tape leaf+l)))
  (pure:m !>(out))
?:  =(%dump phase)
  ::  the ledger, jammed into base64 text, written to the desk by a clay
  ::  card -- a thread may write a file, and the dojo's own scries cannot
  ::  be trusted here: its path carries a fixed case, and a gall scry at
  ::  any case but now does not answer.
  ;<  b=state-11  bind:m  dump
  =/  text  (scot %uw (jam b))
  =/  =cage  txt+!>(`wain`~[text])
  ;<  ~  bind:m
    %-  send-raw-card
    :*  %pass  /dump  %arvo  %c  %info
        %fhlo  %&  ~[[/ledger-backup/txt %ins cage]]
    ==
  =/  out=wall
    :~  "DUMPED {(a-co:co (met 3 text))} bytes to /fhlo/ledger-backup.txt"
        "seal it with tools/ledger-backup.sh, restore it, commit it, then %check"
    ==
  %-  (slog (turn out |=(l=tape leaf+l)))
  (pure:m !>(out))
?.  =(%check phase)
  =/  out=wall  ~["FAIL  the argument is %arm, %dump or %check, not {<phase>}"]
  %-  (slog (turn out |=(l=tape leaf+l)))
  (pure:m !>(out))
;<  b=state-11  bind:m  dump
;<  pv=permit-view  bind:m  (scry permit-view /gx/fhlo-escrow/permit/settings/noun)
;<  st=status  bind:m  (scry status /gx/fhlo-escrow/status/noun)
;<  tt=totals  bind:m  (scry totals /gx/fhlo-escrow/totals/noun)
;<  fl=(list flag)  bind:m  (scry (list flag) /gx/fhlo-escrow/deposit/flags/noun)
;<  nt=(list notice)  bind:m  (scry (list notice) /gx/fhlo-escrow/notices/noun)
;<  w=wain  bind:m  file
=/  got=@t  (text w)
::  1. the ledger has a key; the backup has none
=/  c1=res
  ?~  signer.pv
    (fail "the ledger has no signer: run -fhlo!backup-restore-proof %arm first")
  ?~  signer-key.b  pass
  (fail "THE BACKUP CARRIES THE SIGNER KEY; it must leave the pier by no path")
::  2. the backup is the ledger, not a fragment of it
=/  c2=res
  ?.  =(next-seq.st next-seq.b)
    (fail "sequence {(a-co:co next-seq.b)} in the dump, {(a-co:co next-seq.st)} live")
  ?.  =(base.genesis.tt genesis.b)
    (fail "genesis {(a-co:co genesis.b)} in the dump, {(a-co:co base.genesis.tt)} live")
  ?.  =((lent fl) (lent flags.b))
    (fail "{(a-co:co (lent flags.b))} flags in the dump, {(a-co:co (lent fl))} live")
  ?.  =((lent nt) (lent notices.b))
    (fail "{(a-co:co (lent notices.b))} notices in the dump, {(a-co:co (lent nt))} live")
  pass
::  3. the text came back through openssl unchanged
=/  c3=res
  ?:  =((scot %uw (jam b)) got)  pass
  (fail "the restored text is not the dump: {(a-co:co (met 3 got))} bytes back")
::  4. and it is still the ledger's own noun
=/  c4=res
  ?:  .=(b (cue (slav %uw got)))  pass
  (fail "the restored text cues to something that is not the ledger")
;<  d=res  bind:m  (aok [%set-withdrawal-signer ~])
=/  out=wall
  :~  ?:(ok.c1 "PASS  the dump has no signer key, and the ledger has one" "FAIL  {why.c1}")
      ?:(ok.c2 "PASS  the dump is the whole ledger: seq, genesis, flags, notices" "FAIL  {why.c2}")
      ?:(ok.c3 "PASS  encrypt, decrypt, commit: the text is unchanged" "FAIL  {why.c3}")
      ?:(ok.c4 "PASS  and it cues back to the ledger the agent holds now" "FAIL  {why.c4}")
      ?:(ok.d "cleanup: the sandbox signer is unset" "FAIL  {why.d}")
      ?:(&(ok.c1 ok.c2 ok.c3 ok.c4 ok.d) "ALL PASS" "FAIL")
  ==
%-  (slog (turn out |=(l=tape leaf+l)))
(pure:m !>(out))
