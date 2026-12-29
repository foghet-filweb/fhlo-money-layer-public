#!/bin/bash
# tools/old-state-rig.sh: a REAL state-%9 ledger brought forward through
# ++on-load to today's state, on one fake ~zod.
#
# A fresh |install takes ++on-init, so no proof run so far has shown the
# chain of converters (++from-9 .. ++from-14) on a pier that actually held
# the old state.  This does:
#   1 boot a fake ~zod; build %fhlo from the desk at OLD (default efce328,
#     the last commit before state %10) and |install it
#   2 run that desk's own escrow-proof (ALL PASS) so the %9 ledger holds
#     balances, receipts, withdrawals, links; then its scry-dump -> before
#   3 put THIS checkout's desk in the mount (rsync --delete) and |commit:
#     gall reloads each agent through ++on-load
#   4 judge: no on-load crash in the log; the agent answers; scry-dump ->
#     after, and every ledger figure in it equals before; today's
#     escrow-proof ALL PASS on the migrated agent
#   5 |exit and remove the pier
# Fake ships only, the rig's flock, |exit never kill.  Run from a worktree.
set -u
HERE=$(cd "$(dirname "$0")/.." && pwd)
RIG="$HERE/tools/airdrop-rig.sh"
OLD=${OLD:-efce328}
FROM=${FROM:-9}   # the state OLD's agent keeps; OLD=dae9b78 FROM=16 is the last before %17
S=zod; MOUNT=/tmp/money-fakes/$S/fhlo; LOG=/tmp/money-fakes/$S.log
WORK=$(mktemp -d /tmp/fhlo-oldstate.XXXXXX)
RESULTS=()
record() { RESULTS+=("$1"); echo "$1"; }
note() { echo; echo "---------- $* ----------"; }
setdir() {
  local c; c=$(date -u -d '-10 seconds' +'~%Y.%-m.%-d..%H.%M.%S')
  "$RIG" dojo $S 6 "=dir /=fhlo/$c" >/dev/null
}
finish() {
  note "teardown"
  "$RIG" exit $S && "$RIG" clean $S
  rm -rf "$WORK"
  note "RESULTS"; printf '%s\n' "${RESULTS[@]}"
  if printf '%s\n' "${RESULTS[@]}" | grep -q '^FAIL'; then echo "OLD-STATE RIG: FAIL"; exit 1; fi
  echo "OLD-STATE RIG: ALL PASS"; exit 0
}
# the ledger figures of a scry-dump run, without the dojo's noise
# ted/ledger-hash prints `LH <path> <hash>` per read; the dojo prefixes its
# prompt, and the same line may show twice, so take each path once
figures() { grep -aoE 'LH /[a-z/]+ 0v[0-9a-z.]+' | sort -u; }
cd "$HERE" || exit 2
git archive "$OLD" desk | tar -x -C "$WORK" || { echo "no commit $OLD"; exit 2; }
# the hash reader is new and molds nothing, so the old desk carries it too
cp "$HERE/desk/ted/ledger-hash.hoon" "$WORK/desk/ted/"

note "1. a fake ~zod with the %fhlo desk at $OLD (state %$FROM)"
grep -q "state-$FROM" "$WORK/desk/app/fhlo-escrow.hoon" && ! grep -q "state-$((FROM+1))" "$WORK/desk/app/fhlo-escrow.hoon" \
  && record "PASS  1. $OLD's agent is state %$FROM" || record "FAIL  1. $OLD's agent is not state %$FROM"
"$RIG" boot $S || { record "FAIL  boot"; finish; }
"$RIG" newdesk $S fhlo || { record "FAIL  new-desk"; finish; }
cp -r "$WORK/desk/." "$MOUNT"/
"$RIG" commit $S fhlo
"$RIG" dojo $S 60 '|install our %fhlo' | grep -a 'booted' | head

note "2. the old desk's own escrow-proof fills the %$FROM ledger"
setdir
out=$("$RIG" run $S 600 'ALL PASS|FAIL|thread failed|crashed' '-fhlo!escrow-proof' 2>&1); echo "$out" | tail -5
echo "$out" | grep -q 'ALL PASS' && record "PASS  2. old escrow-proof on the %$FROM agent" || record "FAIL  2. old escrow-proof"
setdir
"$RIG" run $S 120 'LEDGER-HASH END|thread failed|crashed' '-fhlo!ledger-hash' 2>&1 | figures > "$WORK/before.txt"
cat "$WORK/before.txt"
[ "$(wc -l < "$WORK/before.txt")" -eq 7 ] && record "PASS  2. ledger hashes before ($(wc -l < "$WORK/before.txt") lines)" \
  || record "FAIL  2. ledger hashes before"

note "3. this checkout's desk, |commit, ++on-load"
N=$(stat -c %s "$LOG")
rsync -a --delete "$HERE/desk/" "$MOUNT/"
"$RIG" commit $S fhlo
sleep 20
tail -c +$((N+1)) "$LOG" | tr -d '\033' | tr '\r' '\n' | grep -aiE 'fhlo|load|crash|error|bail|nest' | sed "s/\[[0-9;]*[A-Za-z]//g" | head -80 > "$WORK/load.txt"
cat "$WORK/load.txt"
if grep -aiqE 'on-load|crash|bail|mint|nest-fail|failed' "$WORK/load.txt"
then record "FAIL  3. the commit printed a load failure"; else record "PASS  3. on-load printed no failure"; fi
grep -aq 'reloading %fhlo-escrow' "$WORK/load.txt" && record "PASS  3. gall reloaded %fhlo-escrow (++on-load)" \
  || record "FAIL  3. no reload of %fhlo-escrow seen"

note "4. the migrated ledger"
setdir
"$RIG" run $S 120 'LEDGER-HASH END|thread failed|crashed' '-fhlo!ledger-hash' 2>&1 | figures > "$WORK/after.txt"
cat "$WORK/after.txt"
# today's scry-dump prints the same lines (with top-up in status); compare
# the figures a migration must carry, line for line
if [ "$(wc -l < "$WORK/after.txt")" -eq 7 ]; then
  bad=0
  for k in /totals /accounts /allow /links /active /vault/count /badges; do
    b=$(grep -a "^LH $k " "$WORK/before.txt"); a=$(grep -a "^LH $k " "$WORK/after.txt")
    if [ "$b" = "$a" ]; then echo "same   $k"; else echo "DIFFER $k"; echo "  before: $b"; echo "  after:  $a"; bad=1; fi
  done
  [ $bad = 0 ] && record "PASS  4. every ledger figure came forward unchanged" || record "FAIL  4. a figure changed in migration"
else
  record "FAIL  4. the migrated agent did not answer the ledger reads"
fi
setdir
out=$("$RIG" run $S 600 'ALL PASS|FAIL|thread failed|crashed' '-fhlo!escrow-proof' 2>&1); echo "$out" | tail -5
echo "$out" | grep -q 'ALL PASS' && record "PASS  4. today's escrow-proof on the migrated agent" || record "FAIL  4. today's escrow-proof after migration"
"$RIG" guard || record "FAIL  memory floor"
finish
