#!/bin/bash
# urbit/fhlo-escrow/proof/timer-proof.sh: S178 FAKEZOD-ONLY proof of the overdue-close fix
# in app/fhlo-auction.hoon (the /sweep timer, on-load re-arming, the close note).
# Runs on the server rig as root: ~zod (/path/to/s3zod) is the auction ship, ~nec
# (/path/to/s3nec) bids; the local hardhat chain (8545) and the scratch relay (8557,
# /path/to/s2/restart-relay.sh) must be up, ~zod's relay set to 8557, ~nec linked.
# Never used on binzod or livehost: it refuses any other pier.
#
# Every wait is computed here from the ship's own close-at; nothing to time by hand.
#   S1  commit a VARIANT whose open sets no /close timer (a lost wake, made certain)
#   T1  open X (no bid, closes in 150 s) and Y (closes in 1 h); stop ~zod; restart
#       30 s after X's close-at: only the sweep can close X, and Y must stay open
#   S2  commit the branch file: on-load re-arms Y's /close; one sweep timer
#   S3  two more on-loads (a top-comment copy, then the branch file again): still
#       exactly one sweep and one /close timer (the %rest before each %wait)
#   T2  the S177 case: open Z, ~nec bids 400 tUSD, stop ~zod past close-at, restart:
#       Z closes once, its bid verifies, the win is collected (%paid)
#   T3  relay down at close: open W, ~nec bids, stop the scratch relay; past close-at
#       W is %verifying with the close note in the log; relay back: W goes on to %paid
#   T4  admin-close Y; Clay's app file is the branch's; no %fhlo-auction crash in the log
# Pokes are sent once and never retried; clicks are never killed (fhlo-click.sh).
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
SRCREPO=$(cd "$HERE/../../.." && pwd)
ZOD=/path/to/s3zod NEC=/path/to/s3nec LOG=/path/to/s3zod-boot.log
. "$SRCREPO/scripts/fhlo-click.sh"
APP=$SRCREPO/urbit/fhlo-escrow/desk/app/fhlo-auction.hoon
MNT=$ZOD/fhlo-escrow
RIG=/path/to/s2
[ -d "$MNT/app" ] && [ -x "$ZOD/.run" ] && [ -x "$NEC/.run" ] || die "the s3 rig piers are not here"
W=$(mktemp -d /path/to/s3/s178/run-XXXXXX)
RES=()
res() { RES+=("$1|$2|$3"); printf '%-4s  %s  %s\n' "$2" "$1" "$3"; }
ts() { date -u +%H:%M:%S; }

khan_text() { local f rc=0; f=$(mktemp --suffix=.hoon /tmp/fhlo-XXXXXX); printf '%s\n' "$1" > "$f"; run_khan "$ZOD" "$f" || rc=$?; rm -f "$f"; return "$rc"; }
st() { local f rc=0; f=$(fill "$HERE/timer-state.hoon"); run_khan "$ZOD" "$f" || rc=$?; rm -f "$f"; return "$rc"; }
tcount() { sed -n "s/^timers $1 \([0-9]*\).*/\1/p" <<<"$2"; }
# closefor <n> <state>: how many /close timers auction n has (stale ones of other auctions do not count)
closefor() { grep '^timers close-ids' <<<"$2" | tr ' ' '\n' | grep -cx "$1"; }
phase() { khan_text "=/  m  (strand ,vase)  ;<  =bowl:rand  bind:m  get-bowl  (pure:m !>(\`wall\`~[(trip .^(@t %gx /(scot %p our.bowl)/fhlo-auction/(scot %da now.bowl)/text/phase/(scot %ud $1)/noun))]))"; }
since() { tail -n +$(( $1 + 1 )) "$LOG" | sed 's/\x1b\[[0-9;]*m//g'; }
lines() { wc -l < "$LOG"; }
wait_until() { local now; now=$(date +%s); [ "$1" -gt "$now" ] && sleep $(( $1 - now )); return 0; }
# poll_phase <n> <max seconds> <phase regex the wait ends on>; read-only, so it may repeat
poll_phase() {
  local n=$1 max=$2 re=$3 start=$SECONDS p=""
  while [ $((SECONDS - start)) -le "$max" ]; do
    p=$(phase "$n"); [[ "$p" =~ ^($re)$ ]] && break; sleep 5
  done
  echo "$p"
}
# open_auction <seconds>: one admin poke; prints "<n> <close-at unix>"
open_auction() {
  khan_text "=/  m  (strand ,vase)  ;<  =bowl:rand  bind:m  get-bowl  =/  n  .^(@ud %gx /(scot %p our.bowl)/fhlo-auction/(scot %da now.bowl)/next-id/noun)  =/  c  (add now.bowl ~s$1)  ;<  ~  bind:m  (poke-our %fhlo-auction %fhlo-auction-admin !>([%open n c]))  (pure:m !>(\`wall\`~[\"{(a-co:co n)} {(a-co:co (div (sub c ~1970.1.1) ~s1))}\"]))" | tr '\n' ' '
}
admin_close() {
  khan_text "=/  m  (strand ,vase)  ;<  ~  bind:m  (poke-our %fhlo-auction %fhlo-auction-admin !>([%close $1]))  (pure:m !>(\`wall\`~[\"closed\"]))"
}
bid() {  # bid <n> <whole tUSD>: ~nec's sealed bid through scripts/bid.sh (rig signer)
  REPO=$RIG/repo RUN_AS=root WALLETS_FILE=$RIG/secrets/wallets.json URL_FILE=$RIG/secrets/url \
  SIGN_NETWORK=localhost DEPLOYMENTS=$RIG/repo/deployments/sepolia.json AUCTION_PIER=$ZOD AUCTION_SHIP=~zod \
  BIDDER_PIER=$NEC BIDDER_SHIP=~nec KEYNAME=BIDDER_TEST bash "$RIG/repo/scripts/bid.sh" custom "$1" "$2" 2>&1
}
commit_app() {  # commit_app <file>: copy into the mount, one %kiln-commit, read Clay back
  local off out rb
  off=$(lines)
  cp "$1" "$MNT/app/fhlo-auction.hoon"
  out=$(khan_text '=/  m  (strand ,vase)  ;<  ~  bind:m  (poke-our %hood %kiln-commit !>([%fhlo-escrow %.n]))  (pure:m !>(`wall`~["poked"]))')
  [ "$out" = poked ] || die "the commit poke gave no clean answer ($out); not retried"
  sleep 20
  mkdir -p "$W/src/app"; cp "$1" "$W/src/app/fhlo-auction.hoon"
  rb=$(CLICK_SH="$SRCREPO/scripts/fhlo-click.sh" bash "$SRCREPO/urbit/fhlo-bid/test/readback.sh" "$ZOD" fhlo-escrow "$W/src" app/fhlo-auction.hoon)
  echo "  $rb"
  RELOADS=$(since "$off" | grep -c "gall: reloading %fhlo-auction")
  echo "  gall reloads of %fhlo-auction: $RELOADS"
  grep -q '^MATCH' <<<"$rb"
}
no_click_on() { local i; for i in $(seq 1 60); do pgrep -f "click .*$1( |\$)" > /dev/null || return 0; sleep 1; done; return 1; }
stop_zod() {
  local pid i
  no_click_on "$ZOD" || die "a click on $ZOD is still running; not stopping the ship"
  pid=$(pgrep -xf "$ZOD/.run -t $ZOD") || die "no $ZOD runtime"
  kill -TERM "$pid"
  for i in $(seq 1 120); do pgrep -f "^$ZOD/.run" > /dev/null || break; sleep 1; done
  pgrep -f "^$ZOD/.run" > /dev/null && die "$ZOD did not stop within 120 s (left as it is)"
  echo "  $(ts) ~zod stopped (SIGTERM to $pid)"
}
start_zod() {
  local i
  tmux has-session -t s3zod 2> /dev/null && die "tmux session s3zod still exists"
  tmux new -d -s s3zod "$ZOD/.run -t $ZOD >> $LOG 2>&1"
  for i in $(seq 1 180); do [ -S "$ZOD/.urb/conn.sock" ] && pgrep -xf "$ZOD/.run -t $ZOD" > /dev/null && break; sleep 1; done
  READY_TIMEOUT=180 wait_ready "$ZOD"
  echo "  $(ts) ~zod up"
}
relay_pid() { ss -ltnp 2> /dev/null | sed -n 's/.*127\.0\.0\.1:8557 .*pid=\([0-9]*\).*/\1/p' | head -1; }

echo "== preflight $(ts)"
S=$(st) || die "no answer from ~zod"
echo "$S"
grep -E '^auction [0-9]+ (open|verifying)' <<<"$S" && die "an auction is open or verifying; the proof needs none"
[ -n "$(relay_pid)" ] || die "the scratch relay (8557) is not up"
grep -E '^auction [0-9]+ (pending|collecting)' <<<"$S" && die "a win is still being collected; the proof needs none"
BARS=$(khan_text "=/  m  (strand ,vase)  ;<  =bowl:rand  bind:m  get-bowl  (pure:m !>(\`wall\`~[?:((~(has by .^((map @p @ud) %gx /(scot %p our.bowl)/fhlo-auction/(scot %da now.bowl)/bars/noun)) ~nec) \"barred\" \"clear\")]))")
[ "$BARS" = clear ] || die "~nec is barred (or no answer: $BARS)"
# two wins at the 308.10 tUSD reserve: make sure ~nec's wallet holds 1,000 (hardhat impersonation; no key)
FUND=$(cd "$RIG" && /path/to/home/.nvm/versions/node/v20.20.2/bin/node -e '
const {ethers}=require("/path/to/s2/repo/node_modules/ethers"); const d=require("/path/to/s2/repo/deployments/sepolia.json");
const p=new ethers.JsonRpcProvider("http://127.0.0.1:8545"); const A="0x3C44CdDdB6a900fa2b585dd299e03d12FA4293BC";
(async()=>{ const u=new ethers.Contract(d.TestUSD,["function faucet()","function balanceOf(address) view returns (uint256)"],p);
  if ((await u.balanceOf(A)) < 1000000000n) { await p.send("hardhat_impersonateAccount",[A]);
    await (await u.connect(await p.getSigner(A)).faucet()).wait(); await p.send("hardhat_stopImpersonatingAccount",[A]); }
  console.log(ethers.formatUnits(await u.balanceOf(A),6)); })().catch(e=>{console.log("ERR");});')
echo "~nec's wallet: $FUND tUSD"
[[ "$FUND" =~ ^[0-9.]+$ ]] || die "could not read or fund ~nec's wallet"
LIVE_RELAY=$(systemctl show -p MainPID --value fhlo-relay)
START=$(lines)

echo "== S1 commit the variant (open sets no /close timer) $(ts)"
python3 - "$APP" "$W/variant.hoon" "::  S178 proof variant, run $(basename "$W")" <<'PY'
import sys
s = open(sys.argv[1]).read()
old = "    :~  (timer /close/(ta n) close-at)\n        (note"
assert s.count(old) == 1, "open's timer line not found"
open(sys.argv[2], "w").write(sys.argv[3] + "\n" + s.replace(old, "    :~  (note"))
PY
commit_app "$W/variant.hoon" && [ "$RELOADS" -ge 1 ] && R=PASS || R=FAIL
S=$(st); res "S1 variant committed, Clay read back" "$R" "reloads $RELOADS"
[ "$(tcount sweep "$S")" = 1 ] && res "S1 on-load armed one /sweep timer" PASS "" || { res "S1 on-load armed one /sweep timer" FAIL "$(grep '^timers' <<<"$S" | tr '\n' ';')"; die "the new code is not running; stopping"; }

echo "== T1 lost /close wake + restart: only the sweep can close X $(ts)"
read -r X CX <<<"$(open_auction 150)"; [[ "$X" =~ ^[0-9]+$ ]] || die "open X failed"
read -r Y CY <<<"$(open_auction 3600)"; [[ "$Y" =~ ^[0-9]+$ ]] || die "open Y failed"
echo "  X=$X closes $(date -u -d @"$CX" +%H:%M:%S); Y=$Y closes $(date -u -d @"$CY" +%H:%M:%S)"
S=$(st)
C="$(closefor "$X" "$S")/$(closefor "$Y" "$S")"
res "T1 variant: X and Y have no /close timer" "$([ "$C" = 0/0 ] && echo PASS || echo FAIL)" "X/Y close timers $C"
stop_zod
wait_until $((CX + 30))
OFF=$(lines)
start_zod
PX=$(poll_phase "$X" 150 'no-sale|pending|collecting|paid|default|held|verifying')
NS=$(since "$OFF" | grep -c "sweep: auction $X is past its close time")
NC=$(since "$OFF" | grep -c "auction $X: closed; 0 bid(s) to verify")
[ "$PX" = no-sale ] && [ "$NS" = 1 ] && [ "$NC" = 1 ] && R=PASS || R=FAIL
res "T1 X closed by the sweep after restart" "$R" "phase $PX, sweep note x$NS, close note x$NC"
PY_=$(phase "$Y"); [ "$PY_" = open ] && R=PASS || R=FAIL
res "T1 Y (close-at ahead) still open" "$R" "phase $PY_"

echo "== S2 commit the branch file: on-load re-arms Y's /close $(ts)"
commit_app "$APP" && R=PASS || R=FAIL
res "S2 branch file committed, Clay read back" "$R" "reloads $RELOADS"
S=$(st)
[ "$(tcount sweep "$S")" = 1 ] && [ "$(closefor "$Y" "$S")" = 1 ] && R=PASS || R=FAIL
res "S2 on-load: one /sweep, Y's /close re-armed" "$R" "sweep $(tcount sweep "$S"), Y close $(closefor "$Y" "$S")"

echo "== S3 two more on-loads: no duplicate timers $(ts)"
# a comment at the TOP shifts every source position, so the build differs and gall
# really reloads (a comment at the end compiles to the same agent: no on-load)
{ echo "::  S178 proof: a reload, run $(basename "$W")"; cat "$APP"; } > "$W/comment.hoon"
commit_app "$W/comment.hoon" > /dev/null; R1=$RELOADS; S=$(st); A1="$(tcount sweep "$S")/$(closefor "$Y" "$S")"
commit_app "$APP" && RB=PASS || RB=FAIL; R2=$RELOADS; S=$(st); A2="$(tcount sweep "$S")/$(closefor "$Y" "$S")"
[ "$A1" = 1/1 ] && [ "$A2" = 1/1 ] && [ "$R1" -ge 1 ] && [ "$R2" -ge 1 ] && [ "$RB" = PASS ] && R=PASS || R=FAIL
res "S3 after 2 more reloads: sweep / Y close timers" "$R" "$A1 then $A2 (reloads $R1, $R2)"

echo "== T2 the S177 case: bid, stop past close-at, restart $(ts)"
OFF=$(lines)
read -r Z CZ <<<"$(open_auction 150)"; [[ "$Z" =~ ^[0-9]+$ ]] || die "open Z failed"
echo "  Z=$Z closes $(date -u -d @"$CZ" +%H:%M:%S)"
B=$(bid "$Z" 400); echo "$B" | sed 's/^/  /'
grep -q '^ACCEPTED' <<<"$B" && grep -q 'fingerprint matches' <<<"$B" && R=PASS || R=FAIL
res "T2 ~nec's bid on Z accepted" "$R" ""
S=$(st); C="$(closefor "$Y" "$S")/$(closefor "$Z" "$S")"; res "T2 one /close timer each for Y and Z" "$([ "$C" = 1/1 ] && echo PASS || echo FAIL)" "Y/Z $C"
stop_zod
wait_until $((CZ + 30))
start_zod
PZ=$(poll_phase "$Z" 180 'pending|collecting|paid|default|held|no-sale')
NC=$(since "$OFF" | grep -c "auction $Z: closed; 1 bid(s) to verify")
[[ "$PZ" =~ ^(pending|collecting|paid)$ ]] && [ "$NC" = 1 ] && R=PASS || R=FAIL
res "T2 Z closed once after restart, bid verified" "$R" "phase $PZ, close note x$NC"
PZ=$(poll_phase "$Z" 420 'paid|default|held|no-sale')
[ "$PZ" = paid ] && R=PASS || R=FAIL
res "T2 Z's win collected" "$R" "phase $PZ"

echo "== T3 relay down at close $(ts)"
OFF=$(lines)
read -r V CV <<<"$(open_auction 150)"; [[ "$V" =~ ^[0-9]+$ ]] || die "open W failed"
echo "  W=$V closes $(date -u -d @"$CV" +%H:%M:%S)"
B=$(bid "$V" 400); echo "$B" | sed 's/^/  /'
grep -q '^ACCEPTED' <<<"$B" && R=PASS || R=FAIL
res "T3 ~nec's bid on W accepted" "$R" ""
RP=$(relay_pid)
[ -n "$RP" ] && [ "$RP" != "$LIVE_RELAY" ] || die "scratch relay pid unclear ($RP vs live $LIVE_RELAY)"
kill -TERM "$RP"; for i in $(seq 1 20); do [ -z "$(relay_pid)" ] && break; sleep 1; done
echo "  $(ts) scratch relay stopped (pid $RP)"
wait_until $((CV + 45))
PV=$(phase "$V")
NC=$(since "$OFF" | grep -c "auction $V: closed; 1 bid(s) to verify")
[ "$PV" = verifying ] && [ "$NC" = 1 ] && R=PASS || R=FAIL
res "T3 W closed, waits in verifying, note logged" "$R" "phase $PV, close note x$NC"
"$RIG/restart-relay.sh"
for i in $(seq 1 20); do [ -n "$(relay_pid)" ] && break; sleep 1; done
echo "  $(ts) scratch relay back (pid $(relay_pid))"
PV=$(poll_phase "$V" 150 'pending|collecting|paid|default|held|no-sale')
[[ "$PV" =~ ^(pending|collecting|paid)$ ]] && R=PASS || R=FAIL
res "T3 relay back: W's bid verified" "$R" "phase $PV"
PV=$(poll_phase "$V" 420 'paid|default|held|no-sale')
[ "$PV" = paid ] && R=PASS || R=FAIL
res "T3 W's win collected" "$R" "phase $PV"

echo "== T4 tidy and final checks $(ts)"
[ "$(admin_close "$Y")" = closed ] || echo "  admin close of Y gave no clean answer"
PY_=$(poll_phase "$Y" 30 'no-sale'); res "T4 Y closed by admin" "$([ "$PY_" = no-sale ] && echo PASS || echo FAIL)" "phase $PY_"
mkdir -p "$W/final/app"; cp "$APP" "$W/final/app/fhlo-auction.hoon"
RB=$(CLICK_SH="$SRCREPO/scripts/fhlo-click.sh" bash "$SRCREPO/urbit/fhlo-bid/test/readback.sh" "$ZOD" fhlo-escrow "$W/final" app/fhlo-auction.hoon)
res "T4 Clay's app = the branch file" "$(grep -q '^MATCH' <<<"$RB" && echo PASS || echo FAIL)" "$(cut -c10- <<<"$RB")"
BAD=$(since "$START" | grep -E "fhlo-auction" | grep -viE "refused|closed; |sweep: |reloading|installing" | grep -iE "crash|fail|error|nest|mint|bail" | head -5)
res "T4 no %fhlo-auction crash in ~zod's log" "$([ -z "$BAD" ] && echo PASS || echo FAIL)" "${BAD:-none}"
S=$(st); echo "$S" | sed 's/^/  /'

echo
echo "| # | check | result | detail |"
echo "|---|---|---|---|"
i=0; for r in "${RES[@]}"; do i=$((i+1)); IFS='|' read -r a b c <<<"$r"; echo "| $i | $a | $b | $c |"; done
NF=$(printf '%s\n' "${RES[@]}" | grep -c '|FAIL|')
echo; [ "$NF" = 0 ] && echo "ALL PASS (${#RES[@]} checks)" || echo "$NF FAILED of ${#RES[@]}"
echo "END $(ts)"
