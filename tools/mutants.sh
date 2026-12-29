#!/bin/bash
# mutants.sh -- break one line of a contract at a time and see that the tests notice.
#   NODE_MODULES=/tmp/fhlo-evm/node_modules tools/mutants.sh
# Works in a temporary copy; the repo is not changed.  A mutant the tests pass is a hole in the tests.
set -u
REPO=$(cd "$(dirname "$0")/.." && pwd); T=$(mktemp -d); trap 'rm -r "$T"' EXIT; MISSED=0; N=0
try() { # file, test, what, from, to
  rm -rf "$T/w"; mkdir "$T/w"; cp -r "$REPO/contracts" "$REPO/tools" "$T/w/"
  python3 - "$T/w/contracts/$1" "$4" "$5" <<'PY' || { echo "  BAD MUTANT  $3"; MISSED=1; return; }
import sys
p,a,b=sys.argv[1:]; s=open(p).read()
if s.count(a)!=1: sys.exit(f"found {s.count(a)} times: {a}")
open(p,'w').write(s.replace(a,b))
PY
  N=$((N+1))
  if node "$T/w/tools/$2" >"$T/out" 2>&1; then echo "  MISSED  $3"; MISSED=1
  else echo "  caught  $3  ($(grep -c '  FAIL  ' "$T/out") checks)"; fi
}
A=FhloAuction.sol R=FhloReserve.sol K=FhloToken.sol
try $K mint-test.mjs    "the mint not asking W1 which token it pays" "IFhloHolder(w1).token() != address(this)" "false"
try $K mint-test.mjs    "one FHLO too few in the reserve" "1_953_170_298;" "1_953_170_297;"
try $R reserve-test.mjs "anyone can release a lot" "msg.sender != auction" "false"
try $R reserve-test.mjs "nine lots a day" ">= LOTS_A_DAY" "> LOTS_A_DAY"
try $R reserve-test.mjs "a lot released twice" "if (released[lot])" "if (false)"
try $R reserve-test.mjs "the Windfall a second early" "if (block.timestamp < end) revert TermNotOver" "if (block.timestamp + 1 < end) revert TermNotOver"
try $R reserve-test.mjs "the Windfall to whoever calls" "safeTransfer(llc, amount)" "safeTransfer(msg.sender, amount)"
try $R reserve-test.mjs "a lot after the term" "if (block.timestamp >= end) revert TermOver();" ""
try $A auction-test.mjs "the winner pays their own bid" "l.second > l.floor ? l.second : l.floor" "l.best"
try $A auction-test.mjs "a tie to the lower point" "point > l.bestPoint" "point < l.bestPoint"
try $A auction-test.mjs "anyone bids with any point" "azimuth.getOwner(point) != msg.sender" "false"
try $A auction-test.mjs "a refund that does not clear the lock" "k.amount = 0;" ""
try $A auction-test.mjs "a refund to whoever asks" "safeTransfer(k.bidder, amount)" "safeTransfer(msg.sender, amount)"
try $A auction-test.mjs "the winner takes the lock back before settling" "if (winning && !l.settled && !_lapsed(opens)) revert NotYet();" ""
try $A auction-test.mjs "a pause that leaves open lots alive" "return !l.settled && lastPause >= opens;" "return false;"
try $A auction-test.mjs "a pause that voids settled lots" "return !l.settled && lastPause >= opens;" "return lastPause >= opens;"
try $A auction-test.mjs "29 days of notice" "NOTICE = 30 days" "NOTICE = 29 days"
try $A auction-test.mjs "a notice that starts mid-day" "((t - start + 1 days - 1) / 1 days) * 1 days" "(t - start)"
try $A auction-test.mjs "a new price at once" "nextPriceAt = noticeEnds();" "nextPriceAt = block.timestamp;"
try $A auction-test.mjs "settling without releasing the lot" "reserve.release(lot);" ""
try $A auction-test.mjs "an extraction wallet sharing W1's key" "extraction_ == IW1(w1).signer()" "false"
try $A auction-test.mjs "bids above the lock count" "if (amount > k.amount) revert AboveTheLock(k.amount);" ""
echo "$N mutants; $([ $MISSED = 0 ] && echo 'every one was caught' || echo 'SOME WERE MISSED')"; exit $MISSED
