#!/bin/bash
# tools/grant-two-ship.sh: red-team finding 17 on TWO fake ships.
#
#   HOST    ~zod            fake galaxy, %fhlo desk installed (the ledger)
#   PLANET  ~sampel-marwes  fake pier of a real L1 planet; %fhlo desk
#                           committed but NOT installed (marks + the thread)
#
# The planet pokes the host's %fhlo-escrow over the network.  It is not on
# the allow-list and holds no role, so only lib ++own-act can let a poke of
# its through: its own %grant to its own moon.  Judged here, in order:
#   1 the host, holding no %grant role, relays a grant      -> NACK
#   2 the planet's own grant to its own moon                -> ACK, balances move
#   3 the same id again                                     -> NACK
#   4 the planet grants FOR another planet (~sampel-palnet) -> NACK
#   5 the planet grants to a moon that is not its own       -> NACK
#   6 the planet pokes a non-own action (%claim-airdrop)    -> NACK
#   7 the planet grants zero                                -> NACK
#   8 the host takes %grant and relays a grant              -> ACK (a relay still works)
#   8c each planet its own grant-id space (19 Dec): the host relays
#      'g1' for ~sampel-palnet, the id the planet used in 2  -> ACK
#   8d and 'g1' for the planet itself again                 -> NACK
#   9 balances: exactly 2, 8b and 8c moved, nothing else
#
# Fake ships only, one rig at a time (the rig's flock), |exit, never kill.
# Run it from a git worktree, never from a checkout you are editing.
set -u
HERE=$(cd "$(dirname "$0")/.." && pwd)
RIG="$HERE/tools/airdrop-rig.sh"
H=zod; P=sampel-marwes
RESULTS=()
record() { RESULTS+=("$1"); echo "$1"; }
note() { echo; echo "---------- $* ----------"; }
setdir() {
  local c; c=$(date -u -d '-10 seconds' +'~%Y.%-m.%-d..%H.%M.%S')
  "$RIG" dojo "$1" 6 "=dir /=fhlo/$c" >/dev/null
}
# t SHIP NAME ARG: run the thread on SHIP and judge its one verdict line
t() {
  local s=$1 name=$2 arg=$3 out
  note "$name (on ~$s)"
  setdir "$s"
  out=$("$RIG" run "$s" 180 'OK: |BAD: |thread failed|crashed' "-fhlo!grant-two-ship $arg" 2>&1)
  echo "$out"
  if echo "$out" | grep -q 'OK: ' && ! echo "$out" | grep -Eq 'BAD: |thread failed|crashed'
  then record "PASS  $name"; else record "FAIL  $name"; fi
  "$RIG" guard || record "FAIL  memory floor after $name"
}
finish() {
  note "teardown"
  for s in $P $H; do
    "$RIG" exit "$s" 2>/dev/null && "$RIG" clean "$s"
  done
  note "RESULTS"; printf '%s\n' "${RESULTS[@]}"
  if printf '%s\n' "${RESULTS[@]}" | grep -q '^FAIL'; then echo "GRANT TWO-SHIP: FAIL"; exit 1; fi
  echo "GRANT TWO-SHIP: ALL PASS"
}
cd "$HERE" || exit 2

note "boot the host and build the desk from this checkout"
"$RIG" boot $H || { record "FAIL  host boot"; finish; }
"$RIG" newdesk $H fhlo || { record "FAIL  host new-desk"; finish; }
cp -r "$HERE/desk/." /tmp/money-fakes/$H/fhlo/
"$RIG" commit $H fhlo
"$RIG" dojo $H 60 '|install our %fhlo' | grep -a 'booted\|fhlo-escrow' | head
"$RIG" reclaim $H

note "boot the planet (joins the host's lock) with the desk, not installed"
"$RIG" boot $P --join || { record "FAIL  planet boot"; finish; }
"$RIG" newdesk $P fhlo || { record "FAIL  planet new-desk"; finish; }
cp -r "$HERE/desk/." /tmp/money-fakes/$P/fhlo/
"$RIG" commit $P fhlo
hi=$("$RIG" run $P 60 'hi ~zod successful|not responding' '|hi ~zod' 2>&1)
echo "$hi"; echo "$hi" | grep -q successful && record "PASS  the planet reaches the host" \
  || record "FAIL  the planet reaches the host"

# the moons, asked of a ship: moon names are scrambled like planets'
# (index 1 prints as three words, ~doznec-<planet>; take 3 or 4)
moon() {
  local o; o=$("$RIG" dojo $H 8 "\`@p\`(add \`@\`~$1 (bex 32))")
  echo "$o" >&2
  echo "$o" | grep -Eo '~[a-z]{6}(-[a-z]{6}){2,3}' | tail -1
}
M=$(moon $P); X=$(moon sampel-palnet)
echo "planet's own moon: $M; a moon of ~sampel-palnet: $X"
[ -n "$M" ] && [ -n "$X" ] || { record "FAIL  moon names"; finish; }

G=100.000.000.000.000.000.000          # 100 FHLO, 18 dp
t $H "setup: the planet holds its airdrop" "[%setup ~$P]"
t $H "setup: ~sampel-palnet holds its airdrop" "[%setup ~sampel-palnet]"
t $H "1 the host without %grant relays: refused" "[%grant ~zod 'r0' ~$P $M $G |]"
t $P "2 the planet's own grant to its own moon: taken" "[%grant ~zod 'g1' ~$P $M $G &]"
t $P "3 the same id again: refused" "[%grant ~zod 'g1' ~$P $M $G |]"
t $P "4 a grant FOR another planet: refused" "[%grant ~zod 'g2' ~sampel-palnet $X $G |]"
t $P "5 to a moon not its own: refused" "[%grant ~zod 'g3' ~$P $X $G |]"
t $P "6 a non-own action: refused" "[%claim ~zod ~$P |]"
t $P "7 a zero grant: refused" "[%grant ~zod 'g4' ~$P $M 0 |]"
t $H "8a the host takes %grant" "[%allow ~[%airdrop %grant]]"
t $H "8b the host relays a grant: taken" "[%grant ~zod 'r1' ~$P $M $G &]"
t $H "8c 'g1' for ANOTHER planet (its own id space): taken" "[%grant ~zod 'g1' ~sampel-palnet $X $G &]"
t $H "8d 'g1' for the planet again: refused" "[%grant ~zod 'g1' ~$P $M $G |]"
# 6,162 claimed each; the planet granted 100 twice (5,962 and 200),
# ~sampel-palnet once (6,062 and 100)
t $H "9 balances moved by exactly 2, 8b and 8c" \
  "[%expect ~[[~$P 5.962.000.000.000.000.000.000] [$M 200.000.000.000.000.000.000] [~sampel-palnet 6.062.000.000.000.000.000.000] [$X 100.000.000.000.000.000.000]]]"
finish
