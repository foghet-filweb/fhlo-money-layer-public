#!/bin/bash
# tools/bar-rig.sh: the banned-bidder list's WRITE half, end to end, on one
# fake ~zod with a stub relay (proof/banned-bidders-20261217.txt section 5).
#
#   1 boot a fake ~zod, build %fhlo from this checkout, |install
#   2 a THROWAWAY wallet key, made now in a 0600 file under /tmp, never in a
#     repo, removed at the end, and redacted from this script's output
#   3 tools/stub-relay.py on 127.0.0.1:8735 (/verify ok, /collect 400 always;
#     it exits by itself)
#   4 -fhlo!bar-proof [%start ...]: link, open (closes in a minute), lock, bid
#   5 wait for %fhlo-collect's default: the /collect refusals run past the bid
#     deadline (close + 10 minutes), which is the only road to %default
#   6 -fhlo!bar-proof [%after n]: the phase, the bar, the next bid refused
#   7 |exit, remove the pier
# Fake ships only, the rig's flock, |exit never kill.  Run from a worktree.
set -u
HERE=$(cd "$(dirname "$0")/.." && pwd)
RIG="$HERE/tools/airdrop-rig.sh"
S=zod; PORT=8735
RESULTS=()
record() { RESULTS+=("$1"); echo "$1"; }
note() { echo; echo "---------- $* ----------"; }
setdir() {
  local c; c=$(date -u -d '-10 seconds' +'~%Y.%-m.%-d..%H.%M.%S')
  "$RIG" dojo $S 6 "=dir /=fhlo/$c" >/dev/null
}
KEYFILE=$(mktemp /tmp/fhlo-bar-key.XXXXXX); chmod 600 "$KEYFILE"
finish() {
  note "teardown"
  rm -f "$KEYFILE"
  "$RIG" exit $S && "$RIG" clean $S
  note "RESULTS"; printf '%s\n' "${RESULTS[@]}"
  if printf '%s\n' "${RESULTS[@]}" | grep -q '^FAIL'; then echo "BAR RIG: FAIL"; exit 1; fi
  echo "BAR RIG: ALL PASS"; exit 0
}
cd "$HERE" || exit 2
if ss -ltn | grep -q ":$PORT "; then echo "port $PORT is in use"; exit 2; fi

# a fresh secp256k1 scalar below the group order: a first hex digit of 1-e
# keeps it under the order, and a Hoon @ux literal may not start with a 0
until raw=$(head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n'); [[ "${raw:0:1}" =~ [1-9a-e] ]]; do :; done
printf '%s' "$raw" > "$KEYFILE"; unset raw
grouped=$(sed 's/.\{4\}/&./g; s/\.$//' "$KEYFILE")
# tmux wraps the long dojo line, so a key can show cut short: redact from
# its first three groups onward, whatever follows
head3=$(printf '%s' "$grouped" | cut -c1-14)
redact() { sed -E "s/${head3//./\\.}[0-9a-f.]*/<THE KEY>/g"; }

note "1. a fake ~zod with the desk from this checkout"
"$RIG" boot $S || { record "FAIL  boot"; finish; }
"$RIG" newdesk $S fhlo || { record "FAIL  new-desk"; finish; }
cp -r "$HERE/desk/." /tmp/money-fakes/$S/fhlo/
"$RIG" commit $S fhlo
"$RIG" dojo $S 60 '|install our %fhlo' | grep -a 'booted' | head

note "3. the stub relay"
timeout 1800 python3 -I "$HERE/tools/stub-relay.py" $PORT 1790 > /tmp/money-fakes/stub-relay.log 2>&1 &
sleep 2; cat /tmp/money-fakes/stub-relay.log

note "4. link, open, lock, bid"
setdir
out=$("$RIG" run $S 300 'ALL PASS|SOME FAILED|thread failed|crashed' \
      "-fhlo!bar-proof [%start 'http://127.0.0.1:$PORT' 0x$grouped]" 2>&1 | redact)
echo "$out"
n=$(echo "$out" | grep -ao 'AUCTION [0-9]*' | tail -1 | awk '{print $2}')
if echo "$out" | grep -q 'ALL PASS' && [ -n "$n" ]; then record "PASS  4. link, open, lock and bid (auction $n)"
else record "FAIL  4. link, open, lock and bid"; finish; fi

note "5. wait for the default (the bid deadline is close + 10 minutes)"
out=$("$RIG" run $S 1200 "auction $n: default|auction $n: no sale|auction $n: void" '(add 1 1)' 2>&1)
echo "$out" | grep -a "fhlo-\|auction $n" | tail -20
echo "$out" | grep -q "auction $n: default" && record "PASS  5. %fhlo-collect defaulted auction $n" \
  || record "FAIL  5. no default for auction $n"
echo "stub relay saw:"; sort /tmp/money-fakes/stub-relay.log | uniq -c

note "6. the bar, and the next bid"
sleep 5; setdir
out=$("$RIG" run $S 300 'ALL PASS|SOME FAILED|thread failed|crashed' "-fhlo!bar-proof [%after $n]" 2>&1)
echo "$out"
echo "$out" | grep -q 'ALL PASS' && record "PASS  6. listed after the default, next bid refused in Mike's words" \
  || record "FAIL  6. the bar"
"$RIG" guard || record "FAIL  memory floor"
finish
