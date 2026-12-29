#!/bin/bash
# tools/halt-dm-two-ship.sh: a halted ship gets a Tlon DM from the host (DESIGN.md section 31), on TWO fake ships.
#
#     tools/halt-dm-two-ship.sh
#
#   HOST    ~zod            %fhlo installed (the ledger)
#   PLAYER  ~sampel-marwes  %fhlo committed, NOT installed (only for the thread that reads)
#
# Both run the whole Tlon app, unchanged: a fresh fake ship boots with it as %groups.  In order:
# (RAW_LOGS=<dir> keeps both ships' raw logs.)
#   1 a halt while the host's Tlon is OFF    -> taken, dojo line, no DM, and none turns up later
#   2 a single halt                          -> one DM in the player's own Tlon, from the host
#   3 a batch halt, every one that waits (2) -> one more DM, naming both
#   4 a batch halt by a list of ids (2)      -> one more DM, naming both
# and the player's dojo got its line each time.
#
# Fake ships only, one rig at a time (the rig's flock), |exit, never kill.  Run it from a git worktree.
set -u
HERE=$(cd "$(dirname "$0")/.." && pwd)
RIG="$HERE/tools/airdrop-rig.sh"
H=zod; P=sampel-marwes; ROOT=/tmp/money-fakes
RESULTS=()
record() { RESULTS+=("$1"); echo "$1"; }
note() { echo; echo "---------- $* ----------"; }
setdir() { "$RIG" dojo "$1" 6 "=dir /=fhlo/$(date -u -d '-10 seconds' +'~%Y.%-m.%-d..%H.%M.%S')" >/dev/null; }
t() {  # t SHIP NAME ARG: run the thread on SHIP and judge its one verdict line
  local s=$1 name=$2 out
  note "$name (on ~$s)"; setdir "$s"
  out=$("$RIG" run "$s" 420 'OK: |BAD: |thread failed|crashed|no-file' "-fhlo!halt-dm-two-ship $3" 2>&1); echo "$out"
  if echo "$out" | grep -q 'OK: ' && ! echo "$out" | grep -Eq 'BAD: |thread failed|crashed|no-file'
  then record "PASS  $name"; else record "FAIL  $name"; fi
  "$RIG" guard || record "FAIL  memory floor after $name"
}
lines() {  # lines N NAME: the player's dojo has had N lines from the host's halts
  local n; n=$(tr -d '\033' < "$ROOT/$P.log" | grep -a -oE '< ~zod: FHLO escrow: a person halted (a withdrawal|2 withdrawals) of yours for review\. The balance is still yours\.' | wc -l)
  [ "$n" = "$1" ] && record "PASS  $2" || record "FAIL  $2 (saw $n, wanted $1)"
}
finish() {
  note "teardown"
  [ -n "${RAW_LOGS:-}" ] && mkdir -p "$RAW_LOGS" && cp "$ROOT/$P.log" "$ROOT/$H.log" "$RAW_LOGS/"
  for s in $P $H; do "$RIG" exit "$s" 2>/dev/null && "$RIG" clean "$s"; done
  note "RESULTS"; printf '%s\n' "${RESULTS[@]}"
  if printf '%s\n' "${RESULTS[@]}" | grep -q '^FAIL'; then echo "HALT DM TWO-SHIP: FAIL"; exit 1; fi
  echo "HALT DM TWO-SHIP: ALL PASS"
}
desk() {  # desk SHIP: the %fhlo desk of this checkout, committed
  "$RIG" newdesk "$1" fhlo || { record "FAIL  new-desk fhlo on ~$1"; finish; }
  cp -r "$HERE/desk/." "$ROOT/$1/fhlo/"; "$RIG" commit "$1" fhlo
}
tlon() {  # tlon SHIP WANT NAME: is Tlon's chat running there
  # asked at `now`, not through =dir: gall answers this for the present moment only
  "$RIG" run "$1" 60 '%\.[yn]' '.^(? %gu /(scot %p our)/chat/(scot %da now)/$)' | grep -q "%\.$2" && record "PASS  $3" || record "FAIL  $3"
}
cd "$HERE" || exit 2

note "boot both ships"
echo "escrow $(git rev-parse --short HEAD)"
"$RIG" boot $H || { record "FAIL  host boot"; finish; }
# no reclaim before the join: straight after a boot, |meld leaves LESS memory available, not more
"$RIG" boot $P --join || { record "FAIL  player boot"; finish; }
"$RIG" reclaim $H; "$RIG" reclaim $P
hi=$("$RIG" run $P 60 'hi ~zod successful|not responding' '|hi ~zod' 2>&1); echo "$hi"
echo "$hi" | grep -q successful && record "PASS  the player reaches the host" || record "FAIL  the player reaches the host"

note "the ledger on the host, the reading thread on the player"
desk $H; "$RIG" dojo $H 60 '|install our %fhlo'
desk $P

"$RIG" dojo $H 5 '+vats %groups' | head -8
tlon $H y "Tlon runs on the host"; tlon $P y "Tlon runs on the player"
note "1 Tlon off on the host"
"$RIG" dojo $H 20 '|suspend %groups' | tail -3; tlon $H n "1 the host's Tlon is off"

t $H "setup: the player holds a balance and may withdraw" "[%setup ~$P]"
t $H "1 ask for a withdrawal" "[%ask ~$P ~['z']]"
t $H "1 a halt is taken with no Tlon" "[%halt ~['z'] 'no Tlon yet']"
sleep 10
tr -d '\033' < "$ROOT/$H.log" | grep -aq 'fhlo-escrow: no Tlon on this ship' \
  && record "PASS  1 and the host's dojo says no DM went" || record "FAIL  1 and the host's dojo says no DM went"
lines 1 "1 the player's dojo has its line"

note "Tlon on again"
"$RIG" dojo $H 45 '|revive %groups' | tail -3; tlon $H y "2 the host's Tlon is back"

t $H "2 ask for a withdrawal" "[%ask ~$P ~['a']]"
t $H "2 a single halt" "[%halt ~['a'] 'single']"
t $P "2 exactly one DM, from the host: a withdrawal halted for review" "[%read ~zod 1 'halted a withdrawal of yours for review']"
lines 2 "2 the player's dojo has its line"
t $H "3 ask for two" "[%ask ~$P ~['b' 'c']]"
t $H "3 a batch halt of all that wait" "[%halt-all 'batch']"
t $P "3 one more DM, for both" "[%read ~zod 2 'halted 2 withdrawals of yours for review']"
lines 3 "3 the player's dojo has its line"
t $H "4 ask for two" "[%ask ~$P ~['d' 'e']]"
t $H "4 a batch halt by a list of ids" "[%halt ~['d' 'e'] 'by list']"
t $P "4 one more DM, for both" "[%read ~zod 3 'Reason: by list']"
lines 4 "4 the player's dojo has its line"
finish
