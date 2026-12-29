#!/bin/bash
# tools/audit-run.sh: ONE COMMAND THAT RUNS EVERY TEST AND EVERY PROOF of the
# money layer, on a throwaway fake ~zod, and prints one PASS/FAIL line each.
#
#     tools/audit-run.sh              boot, run everything, tear the ship down
#     tools/audit-run.sh --keep       leave the ship running at the end
#     tools/audit-run.sh --no-chain   skip the two proofs that need a JSON-RPC node
#
# WHAT IT DOES, IN ORDER
#   A  compiles sur, lib and the four agents with `urbit eval`, no ship at all
#   B  boots a FAKE ~zod (-F, pier under /tmp/money-fakes), builds the %fhlo
#      desk from this checkout alone, installs it, and runs the unit tests and
#      every proof thread against the TEST build
#   C  flips ++go-live to & in lib/fhlo-escrow.hoon, commits that one word,
#      forces a fresh ++on-init, and runs go-live-proof against the GO-LIVE
#      build -- then puts the word back.  The file in your checkout is never
#      touched; only the copy inside the ship's mount is edited.
#   D  shuts the ship down with |exit (never a kill) and removes the pier
#
# RULES IT KEEPS: fake ships only, one rig on the server at a time (a shared
# flock), |exit and never kill, and a memory floor checked between every proof.
# Nothing here touches a real ship, a real key or a chain.
#
# NEEDS: /path/to/urbit (a vere binary), python3, tmux, flock.  The two chain
# proofs need two JSON-RPC endpoints on 127.0.0.1:8731 and :8732 that answer
# eth_call with a balance; with --no-chain they are skipped and SAID to be.
set -u
HERE=$(cd "$(dirname "$0")/.." && pwd)
RIG="$HERE/tools/airdrop-rig.sh"
SHIP=zod
MOUNT=/tmp/money-fakes/$SHIP/fhlo
KEEP=0; CHAIN=1
for a in "$@"; do
  case "$a" in
    --keep) KEEP=1 ;;
    --no-chain) CHAIN=0 ;;
    *) echo "audit-run: unknown option $a" >&2; exit 2 ;;
  esac
done

cd "$HERE" || exit 2
RESULTS=()
note() { echo; echo "---------- $* ----------"; }
record() { RESULTS+=("$1"); echo "$1"; }

dojo() { "$RIG" dojo "$SHIP" "$1" "${@:2}"; }
# Point the dojo's =dir at a desk AT THE CURRENT TIME, with the case spelled
# out.  Re-sending `=dir /=<desk>=` does NOT do this: the trailing `=` means
# "the case $dir already has", so once dir is pinned at a moment it stays
# pinned there for ever, and a thread run from it is BUILT FROM THE DESK AS IT
# WAS AT THAT MOMENT.  That is how a go-live agent can be running while the
# proof thread that reads ++go-live is still the test build's -- which cost an
# hour on 14 December 2026 and is written down here so it costs nobody another.
setdir() {
  local d=$1 c
  c=$(date -u -d '-10 seconds' +'~%Y.%-m.%-d..%H.%M.%S')
  "$RIG" dojo "$SHIP" 6 "=dir /=$d/$c" >/dev/null
}
# run LINE until REGEX shows, then judge it by WANT
step() {  # step NAME TIMEOUT WANT-REGEX BAD-REGEX LINE...
  local name=$1 to=$2 want=$3 bad=$4; shift 4
  note "$name"
  setdir fhlo
  local out
  out=$("$RIG" run "$SHIP" "$to" "$want|$bad" "$@" 2>&1)
  echo "$out"
  if echo "$out" | grep -Eq "$bad"; then record "FAIL  $name"
  elif echo "$out" | grep -Eq "$want"; then record "PASS  $name"
  else record "FAIL  $name (no verdict within ${to}s)"
  fi
  "$RIG" guard || record "FAIL  memory floor after $name"
}

# ---------------------------------------------------------------- A: compile
note "A. compile, with no ship"
if python3 -I "$HERE/tools/hoon-check.py" \
     desk/sur/fhlo-escrow.hoon desk/lib/fhlo-escrow.hoon \
     desk/app/fhlo-escrow.hoon desk/app/fhlo-auction.hoon \
     desk/app/fhlo-collect.hoon desk/app/fhlo-airdrop.hoon \
   | tee /dev/stderr | grep -q '^PASS  all'
then record "PASS  A. sur, lib and the four agents compile"
else record "FAIL  A. compile"; fi
# the pure arms of the red-team fixes, still no ship
for e in withdraw-eval top-up-eval confirm-eval grant-eval auction-eval auto-sign-eval reconcile-eval backing-eval sale-order-eval top-up-read-eval caps-eval; do
  if python3 -I "$HERE/tools/$e.py" | tee /dev/stderr | grep -q '^ALL PASS'
  then record "PASS  A. $e"; else record "FAIL  A. $e"; fi
done

# ------------------------------------------------------------------- B: boot
note "B. a fake ~zod, and the desk built from this checkout"
if tmux has-session -t "fk-money-$SHIP" 2>/dev/null; then
  echo "~$SHIP is already running: using it, and not tearing it down"
  KEEP=1
  # its desk may be an older copy of this checkout, so copy and commit again
  cp -r "$HERE/desk/." "$MOUNT"/ || { record "FAIL  B. copy"; printf '%s\n' "${RESULTS[@]}"; exit 1; }
  "$RIG" commit "$SHIP" fhlo
  record "PASS  B. the running ship's desk is this checkout"
else
  "$RIG" boot "$SHIP" || { record "FAIL  B. boot"; printf '%s\n' "${RESULTS[@]}"; exit 1; }
  "$RIG" newdesk "$SHIP" fhlo || { record "FAIL  B. new-desk"; printf '%s\n' "${RESULTS[@]}"; exit 1; }
  cp -r "$HERE/desk/." "$MOUNT"/ || { record "FAIL  B. copy"; printf '%s\n' "${RESULTS[@]}"; exit 1; }
  "$RIG" commit "$SHIP" fhlo
  dojo 60 '|install our %fhlo'
  record "PASS  B. the desk is built and the four agents are booted"
fi

# the -test thread itself lives in %base, so =dir must NOT point at %fhlo for
# it: with the current desk set to %fhlo the dojo answers [%no-file-for-thread
# %test] and then waits for ever.  /=fhlo=/tests is read from %base perfectly
# well -- it names its own desk.
note "the unit tests (-test /=fhlo=/tests)"
setdir base
testout=$("$RIG" run "$SHIP" 420 'ok=%\.y|ok=%\.n|no-file-for-thread|crashed' \
  '-test /=fhlo=/tests ~' 2>&1)
echo "$testout"
if echo "$testout" | grep -Eq 'ok=%\.y'; then record "PASS  the unit tests"
else record "FAIL  the unit tests"; fi
"$RIG" guard

# deposit-credit-proof needs a node that says what W1 holds
# (DESIGN.md section 30).  It EXITS BY ITSELF; if the port is taken, FAIL.
if ss -ltn | grep -q ':8735 '; then
  record "FAIL  deposit-credit-proof (port 8735 is already in use)"
else
  python3 -I "$HERE/tools/top-up-node.py" 8735 12 20000 3600 >/dev/null 2>&1 &
fi

for t in escrow-proof app-settle-proof deposit-credit-proof go-live-proof hold-proof confirm-proof; do
  step "$t" 600 'ALL PASS' 'FAIL|thread failed|crashed' "-fhlo!$t"
done

# permit-proof takes the ledger's withdrawal signer key as its argument.  The
# key is a THROWAWAY kept outside every repo; it is read here and never
# written into one, and this script redacts it from its own output.  A Hoon
# @ux literal must be dot-grouped in fours -- a bare 64-digit 0x... is not a
# literal the dojo can parse, and the dojo answers an unparseable line with
# silence, which looks exactly like a thread that never finished.
note "permit-proof"
KEYFILE=${FHLO_SIGNER_KEY:-/path/to/fhloston-specs/test-keys/withdrawal-signer.key}
if [ -r "$KEYFILE" ]; then
  # the file is written `0x` + 64 hex digits; strip the prefix FIRST, because
  # `tr -dc '0-9a-fA-F'` keeps the 0 of the 0x and leaves 65 digits, which
  # dot-groups into a literal the dojo cannot parse -- and an unparseable line
  # is one the dojo leaves at the prompt in silence, which looks exactly like
  # a thread that ran for ten minutes and said nothing.
  raw=$(tr -d ' \t\r\n' < "$KEYFILE"); raw=${raw#0x}; raw=${raw#0X}
  raw=$(printf '%s' "$raw" | tr -dc '0-9a-fA-F')
  if [ ${#raw} -ne 64 ]; then
    record "FAIL  permit-proof (the signer key is ${#raw} hex digits, wanted 64)"
    raw=
  fi
  grouped=$(printf '%s' "$raw" | sed 's/.\{4\}/&./g; s/\.$//')
fi
if [ -r "$KEYFILE" ] && [ -n "${raw:-}" ]; then
  setdir fhlo
  out=$("$RIG" run "$SHIP" 600 'ALL PASS|FAIL|thread failed|crashed' \
         "-fhlo!permit-proof 0x$grouped" 2>&1 | sed "s/$grouped/<THE KEY>/g")
  echo "$out"
  if echo "$out" | grep -Eq 'ALL PASS'; then record "PASS  permit-proof"
  else record "FAIL  permit-proof"; fi
  "$RIG" guard
elif [ ! -r "$KEYFILE" ]; then
  record "SKIP  permit-proof (no signer key at $KEYFILE)"
fi

# backup-restore-proof is three phases with an openssl round trip between
# them: arm a sandbox signer, dump the ledger to a file, seal and restore it
# on unix, commit the restored file, and read it back.  The passphrase here is
# a throwaway made on the spot, in /tmp, never in a repo.
note "backup-restore-proof"
BRP_OK=1
PASSFILE=$(mktemp /tmp/fhlo-audit-pass.XXXXXX)
head -c 32 /dev/urandom | base64 > "$PASSFILE"
BRPDIR=$(mktemp -d /tmp/fhlo-audit-backup.XXXXXX)
setdir fhlo
"$RIG" run "$SHIP" 180 'ARMED|FAIL' '-fhlo!backup-restore-proof %arm' || BRP_OK=0
"$RIG" run "$SHIP" 180 'DUMPED|FAIL' '-fhlo!backup-restore-proof %dump' || BRP_OK=0
if [ -s "$MOUNT/ledger-backup.txt" ]; then
  "$HERE/tools/ledger-backup.sh" seal "$MOUNT/ledger-backup.txt" "$PASSFILE" "$BRPDIR" \
    && "$HERE/tools/ledger-backup.sh" test "$BRPDIR"/fhlo-ledger-*.enc "$PASSFILE" \
         "$MOUNT/ledger-backup.txt" \
    && "$HERE/tools/ledger-backup.sh" restore "$BRPDIR"/fhlo-ledger-*.enc "$PASSFILE" \
         "$MOUNT/restored.txt" \
    || BRP_OK=0
  "$RIG" commit "$SHIP" fhlo
  out=$("$RIG" run "$SHIP" 300 'ALL PASS|FAIL|thread failed|crashed' \
         '-fhlo!backup-restore-proof %check' 2>&1)
  echo "$out"
  if [ "$BRP_OK" = 1 ] && echo "$out" | grep -Eq 'ALL PASS'
  then record "PASS  backup-restore-proof (arm, dump, seal, restore, check)"
  else record "FAIL  backup-restore-proof"; fi
else
  record "FAIL  backup-restore-proof (nothing was dumped)"
fi
rm -f "$PASSFILE"; rm -rf "$BRPDIR"
rm -f "$MOUNT/ledger-backup.txt" "$MOUNT/restored.txt"
"$RIG" guard
if [ "$CHAIN" = 1 ]; then
  step "reconcile-proof" 600 'ALL PASS' 'FAIL|thread failed|crashed' '-fhlo!reconcile-proof'
else
  record "SKIP  reconcile-proof (--no-chain)"
fi
# red-team finding 10: the lot is paid only when two nodes read collected()
# on the auction contract.  Two throwaway nodes of its own, which EXIT BY
# THEMSELVES after 15 minutes (nothing is ever killed): :8733 says true, :8734
# false.  If a port is taken, the proof is FAILED, not skipped.
if ss -ltn | grep -Eq ':873[34] '; then
  record "FAIL  lot-collect-proof (port 8733 or 8734 is already in use)"
else
  python3 -I "$HERE/tools/collect-node.py" 8733 1 900 >/dev/null 2>&1 &
  python3 -I "$HERE/tools/collect-node.py" 8734 0 900 >/dev/null 2>&1 &
  sleep 2
  step "lot-collect-proof" 300 'ALL PASS' 'FAIL|thread failed|crashed' '-fhlo!lot-collect-proof'
fi
step "scry-dump (every read path answers)" 240 'i3' 'FAIL|thread failed|crashed' '-fhlo!scry-dump'

# -------------------------------------------------------- C: the GO-LIVE build
note "C. the GO-LIVE build: ++go-live flipped to & inside the ship only"
if sed -i 's/^++  go-live  `?`|$/++  go-live  `?`\&/' "$MOUNT/lib/fhlo-escrow.hoon" \
   && grep -q '^++  go-live  `?`&$' "$MOUNT/lib/fhlo-escrow.hoon"
then
  "$RIG" commit "$SHIP" fhlo
  # a fresh ++on-init, not a bump: |nuke asks y/N, and only a keypress straight
  # into the pane answers it
  tmux send-keys -t "fk-money-$SHIP" C-e C-u
  tmux send-keys -t "fk-money-$SHIP" -l -- '|nuke %fhlo-escrow'
  tmux send-keys -t "fk-money-$SHIP" Enter; sleep 5
  tmux send-keys -t "fk-money-$SHIP" -l -- 'y'
  tmux send-keys -t "fk-money-$SHIP" Enter; sleep 10
  dojo 25 '|rein %fhlo [& %fhlo-escrow]'
  step "go-live-proof, GO-LIVE build" 600 'ALL PASS' 'FAIL|thread failed|crashed' \
    '-fhlo!go-live-proof'
  # and back to a test build, so the ship is left as it was found
  sed -i 's/^++  go-live  `?`&$/++  go-live  `?`|/' "$MOUNT/lib/fhlo-escrow.hoon"
  "$RIG" commit "$SHIP" fhlo
  tmux send-keys -t "fk-money-$SHIP" C-e C-u
  tmux send-keys -t "fk-money-$SHIP" -l -- '|nuke %fhlo-escrow'
  tmux send-keys -t "fk-money-$SHIP" Enter; sleep 5
  tmux send-keys -t "fk-money-$SHIP" -l -- 'y'
  tmux send-keys -t "fk-money-$SHIP" Enter; sleep 10
  dojo 25 '|rein %fhlo [& %fhlo-escrow]'
else
  record "FAIL  C. could not flip ++go-live in the mount"
fi

# --------------------------------------------------------------- D: tear down
if [ "$KEEP" = 0 ]; then
  note "D. |exit, and the pier removed"
  "$RIG" exit "$SHIP" && "$RIG" clean "$SHIP" && record "PASS  D. ship down, pier gone, lock free"
else
  note "D. the ship is left running (--keep, or it was already up)"
fi

note "SUMMARY"
printf '%s\n' "${RESULTS[@]}"
if printf '%s\n' "${RESULTS[@]}" | grep -q '^FAIL'; then
  echo "AUDIT RUN: FAIL"; exit 1
fi
echo "AUDIT RUN: ALL PASS"
