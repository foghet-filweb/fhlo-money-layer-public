#!/bin/bash
#  ledger-backup.sh -- the off-site half of §16 item 5: an encrypted backup
#  of the whole ledger, and a restore that is TESTED before anyone trusts it.
#
#  The ship's half is three dojo lines (see `dump` below).  Everything after
#  that happens here, on unix, with openssl and nothing else.
#
#  What is in the file:  balances, the journal, the vault, permits, badges,
#  flags, caps, switches -- the entire agent state as one jammed noun in
#  base64 text (@uw), EXCEPT the signer's secret key, which /x/backup blanks
#  on the way out.  A backup travels; the key that signs money out must not.
#
#  What is NOT in this script, on purpose:
#    * sending the file anywhere.  Copying it off the box is Mike's command
#      on Mike's machine (scp/rclone to his own store); nothing here reaches
#      the network.
#    * pushing a backup back INTO a live agent.  A poke that overwrites the
#      ledger is a back door into every balance, so that stays PARKED until
#      Mike says who may hold the passphrase and who may fire it.  The
#      restore proved here is the one that matters first: that the bytes
#      come back whole and the ship can read them again.
#
#  The passphrase lives in a file Mike keeps OFF this server (a password
#  manager, a paper in a safe).  It is never typed on a command line -- the
#  shell's history and /proc/*/cmdline are not private.
set -euo pipefail
die(){ echo "ledger-backup: $*" >&2; exit 1; }
usage(){ cat <<'U'
usage:
  ledger-backup.sh dump                       print the dojo lines to run
  ledger-backup.sh seal PLAIN PASSFILE OUTDIR encrypt a dumped backup
  ledger-backup.sh test SEALED PASSFILE PLAIN decrypt and compare, no writes
  ledger-backup.sh restore SEALED PASSFILE OUT decrypt to OUT (for a ship)
U
exit 2; }
#  aes-256-cbc with a pbkdf2 key: 600,000 rounds, which is where OWASP had
#  sha256 in 2023.  -salt is the default and is spelled out so a reader of
#  the file knows there is one.
ENC=(enc -aes-256-cbc -md sha256 -pbkdf2 -iter 600000 -salt)
sum(){ sha256sum "$1" | cut -d' ' -f1; }

cmd=${1:-}; shift || usage
case "$cmd" in
  dump)
    cat <<'D'
On the ship (dojo), with the escrow agent running:

  =b .^(* %gx /=fhlo-escrow=/backup/noun)
  =dir /=fhlo=
  *%/ledger-backup/txt ~[(scot %uw (jam b))]

The desk is mounted, so the file lands next to the pier at
<pier>/fhlo/ledger-backup.txt.  Then seal it here and move the sealed
file -- never the plain one -- off the box.
D
    ;;
  seal)
    p=${1:?PLAIN}; k=${2:?PASSFILE}; d=${3:?OUTDIR}
    [ -r "$p" ] || die "no backup file at $p"
    [ -r "$k" ] || die "no passphrase file at $k"
    [ -s "$k" ] || die "the passphrase file is empty"
    mkdir -p "$d"
    stamp=$(date -u +%Y%m%dT%H%M%SZ)
    out="$d/fhlo-ledger-$stamp.enc"
    openssl "${ENC[@]}" -pass "file:$k" -in "$p" -out "$out"
    printf '%s  %s\n' "$(sum "$p")" "plain" >  "$out.sha256"
    printf '%s  %s\n' "$(sum "$out")" "sealed" >> "$out.sha256"
    echo "sealed    $out"
    echo "bytes     $(stat -c %s "$p") plain, $(stat -c %s "$out") sealed"
    echo "plain     $(sum "$p")"
    echo "sealed    $(sum "$out")"
    echo "NEXT      move $out and $out.sha256 off this box, then test them"
    ;;
  test)
    s=${1:?SEALED}; k=${2:?PASSFILE}; p=${3:?PLAIN}
    [ -r "$s" ] || die "no sealed file at $s"
    [ -r "$p" ] || die "no plain file at $p to compare against"
    t=$(mktemp); trap 'rm -f "$t"' EXIT
    openssl "${ENC[@]}" -d -pass "file:$k" -in "$s" -out "$t" \
      || die "the sealed file did not open: wrong passphrase, or it is damaged"
    a=$(sum "$p"); b=$(sum "$t")
    echo "plain     $a"
    echo "restored  $b"
    [ "$a" = "$b" ] || die "RESTORE FAILED: the bytes came back different"
    cmp -s "$p" "$t" || die "RESTORE FAILED: cmp says they differ"
    echo "RESTORE OK: byte for byte, $(stat -c %s "$t") bytes"
    ;;
  restore)
    s=${1:?SEALED}; k=${2:?PASSFILE}; o=${3:?OUT}
    [ -e "$o" ] && die "$o exists; pick a path that does not"
    openssl "${ENC[@]}" -d -pass "file:$k" -in "$s" -out "$o" \
      || die "the sealed file did not open"
    echo "restored  $o  ($(stat -c %s "$o") bytes, $(sum "$o"))"
    cat <<'R'
To prove the ship can still read it, put the file in a mounted desk as
restored.txt, |commit it, and in dojo:

  =r (cue (slav %uw (crip (zing (turn .^((list @t) %cx /=fhlo=/restored/txt) trip)))))
  =(r .^(* %gx /=fhlo-escrow=/backup/noun))

%.y means the restored noun IS the ledger.
R
    ;;
  *) usage;;
esac
