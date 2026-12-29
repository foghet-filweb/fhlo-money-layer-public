#!/bin/bash
# tools/airdrop-rig.sh: FAKE test ships for the Lazy Airdrop (money layer step 1).
#
# Fake ships only, and never a galaxy-only rig: this step needs a star, a moon of that star,
# a planet under it and a moon of that planet, so unlike core-repo/tools/fakeship.sh it takes
# a full @p (without the leading ~) rather than a three-letter galaxy name.
#
#   airdrop-rig.sh boot SHIP [--join]     boot a fresh -F ship at /tmp/money-fakes/SHIP
#   airdrop-rig.sh dojo SHIP SECS LINE…   one dojo line, then print what it printed
#   airdrop-rig.sh run SHIP TO RE LINE…   one dojo line; wait for RE; print it and the time
#   airdrop-rig.sh newdesk SHIP DESK      |new-desk DESK and mount it
#   airdrop-rig.sh sync SHIP DESK FILE…   copy sandbox files (paths under the sandbox) into DESK
#   airdrop-rig.sh commit SHIP DESK       |commit DESK
#   airdrop-rig.sh exit SHIP              |exit (never a kill), and wait for it to stop
#   airdrop-rig.sh clean SHIP             delete a stopped ship's pier
#   airdrop-rig.sh points SHIP N...       the @p of each Azimuth point number
#   airdrop-rig.sh reclaim SHIP           |pack + |meld a booted ship, then drop page cache
#   airdrop-rig.sh status                 the ships, the shared lock, the memory
#   airdrop-rig.sh guard                  one memory/swap reading against the floors
#
# Rules it keeps: fake ships only (-F), piers only under /tmp/money-fakes, a fresh pier for
# every boot, shutdown only with |exit, and ONE fake-ship rig on the server at a time -- the
# first urbit holds the shared flock /tmp/fhloston-fakeship.lock for its whole life, and a
# boot refuses while another rig holds it.  Memory floors: BOOT_MIN_MB before the first boot,
# JOIN_MIN_MB before each later one, and BAIL_MB ("the 1,000 MB floor") is the live floor the
# guard checks; the swap guard reports growth over SWAP_MAX_MB since the baseline.  The
# baseline is taken AFTER each boot (first ship and every --join), so a ship's own boot
# transient is not counted, only the test's growth (Mike, 17 December 2026, 1:50 PM).
set -u
HERE=$(cd "$(dirname "$0")/../../.." && pwd)        # the sandbox root
ROOT=/tmp/money-fakes
URBIT=/path/to/urbit
LOCK=/tmp/fhloston-fakeship.lock
OWNER=/tmp/fhloston-fakeship.owner
BASELINE=$ROOT/swap-baseline-after-boot   # the old swap-baseline file is no longer read
BOOT_MIN_MB=${BOOT_MIN_MB:-2500}
JOIN_MIN_MB=${JOIN_MIN_MB:-2500}
BAIL_MB=${BAIL_MB:-1000}
SWAP_MAX_MB=${SWAP_MAX_MB:-500}

die() { echo "airdrop-rig: $*" >&2; exit 1; }
ship_ok() { [[ "$1" =~ ^[a-z]{3}([a-z]{3})?(-[a-z]{6})*$ ]] || die "SHIP must be a @p without the ~, like marzod or dov-mul-marzod"; }
desk_ok() { [[ "$1" =~ ^[a-z][a-z0-9-]*$ ]] || die "bad desk name"; }
sess() { echo "fk-money-$1"; }
lock_free() { flock -n "$LOCK" true 2>/dev/null; }
holder() { cat "$OWNER" 2>/dev/null || echo "unknown"; }
running() { tmux has-session -t "$(sess "$1")" 2>/dev/null; }
avail_mb() { free -m | awk '/^Mem:/ {print $7}'; }
swap_mb()  { free -m | awk '/^Swap:/ {print $3}'; }

send() {  # one dojo line to ship $1
  local s; s=$(sess "$1"); shift
  tmux send-keys -t "$s" C-e C-u
  tmux send-keys -t "$s" -l -- "$*"
  tmux send-keys -t "$s" Enter
}

clean_log() {  # strip terminal codes and dojo prompts from stdin
  tr -d '\033' | sed 's/\[[0-9;]*[A-Za-z]//g; s/\[s//g; s/\[u//g' | tr '\r' '\n' \
    | grep -av '^~[a-z-]*:dojo> *$' | grep -av '^> ' | sed '/^\s*$/d'
}

cmd=${1:-}; shift || true
case "$cmd" in
  boot)
    n=${1:?SHIP}; ship_ok "$n"; join=${2:-}
    running "$n" && die "$n is already running"
    [ -e "$ROOT/$n" ] && die "$ROOT/$n exists: boot only fresh piers (clean it first)"
    touch "$LOCK"
    if [ "$join" = --join ]; then
      lock_free && die "--join needs the lock held by this rig's first ship; boot one first"
      [ "$(head -1 "$OWNER" 2>/dev/null | awk '{print $1}')" = money ] \
        || die "the lock is held by $(holder), not by this rig"
    else
      lock_free || die "another fake ship is running ($(holder)): one at a time on the server"
    fi
    a=$(avail_mb); floor=$BOOT_MIN_MB; [ "$join" = --join ] && floor=$JOIN_MIN_MB
    echo "available: $a MB (floor $floor MB)"
    [ "$a" -ge "$floor" ] || die "only $a MB available, need $floor: not booting"
    mkdir -p "$ROOT"
    L="$ROOT/$n.log"; : > "$L"
    port=$((8500 + $(ls -1 "$ROOT" | grep -c '\.log$')))
    t0=$(date +%s)
    if [ "$join" = --join ]; then
      echo "  + joined: money ~$n ($ROOT/$n), booted $(date -u +%FT%TZ)" >> "$OWNER"
      tmux new -d -s "$(sess "$n")" -x 200 -y 50 \
        "bash -c \"echo 1000 > /proc/self/oom_score_adj; exec $URBIT -F $n -c $ROOT/$n --http-port $port\""
    else
      echo "money ~$n ($ROOT/$n), booted $(date -u +%FT%TZ)" > "$OWNER"
      tmux new -d -s "$(sess "$n")" -x 200 -y 50 \
        "bash -c \"echo 1000 > /proc/self/oom_score_adj; exec flock -n $LOCK $URBIT -F $n -c $ROOT/$n --http-port $port\""
    fi
    tmux pipe-pane -t "$(sess "$n")" -o "cat >> $L"
    until grep -aq 'pier (.*): live' "$L" 2>/dev/null; do
      running "$n" || { tail -20 "$L" | clean_log; die "$n stopped during boot"; }
      sleep 5
    done
    echo "$n live on http $port after $(( $(date +%s) - t0 )) s"
    swap_mb > "$BASELINE"; echo "swap baseline armed after boot: $(cat "$BASELINE") MB"
    "$0" guard
    ;;
  dojo)
    n=${1:?SHIP}; w=${2:?SECS}; shift 2; ship_ok "$n"; running "$n" || die "$n is not running"
    L="$ROOT/$n.log"; N=$(stat -c %s "$L")
    send "$n" "$*"; sleep "$w"
    tail -c +$((N+1)) "$L" | clean_log
    ;;
  run)
    n=${1:?SHIP}; to=${2:?TIMEOUT}; re=${3:?REGEX}; shift 3; ship_ok "$n"; running "$n" || die "$n is not running"
    L="$ROOT/$n.log"; N=$(stat -c %s "$L"); t0=$(date +%s)
    send "$n" "$*"
    while :; do
      out=$(tail -c +$((N+1)) "$L" | clean_log)
      if echo "$out" | grep -Eq "$re"; then break; fi
      [ $(( $(date +%s) - t0 )) -ge "$to" ] && { echo "$out"; echo "TIMEOUT after $to s"; exit 2; }
      sleep 2
    done
    echo "$out"; echo "elapsed: $(( $(date +%s) - t0 )) s"
    ;;
  newdesk)
    n=${1:?SHIP}; d=${2:?DESK}; ship_ok "$n"; desk_ok "$d"; running "$n" || die "$n is not running"
    L="$ROOT/$n.log"; N=$(stat -c %s "$L")
    send "$n" "|new-desk %$d"; sleep 15
    send "$n" "|mount %$d"; sleep 5
    tail -c +$((N+1)) "$L" | clean_log
    [ -d "$ROOT/$n/$d" ] || die "mount $ROOT/$n/$d not there"
    echo "mounted (new desk) at $ROOT/$n/$d"
    ;;
  mount)
    n=${1:?SHIP}; d=${2:?DESK}; ship_ok "$n"; desk_ok "$d"; running "$n" || die "$n is not running"
    L="$ROOT/$n.log"; N=$(stat -c %s "$L")
    send "$n" "|mount %$d"; sleep 8
    tail -c +$((N+1)) "$L" | clean_log
    [ -d "$ROOT/$n/$d" ] || die "mount $ROOT/$n/$d not there"
    echo "mounted at $ROOT/$n/$d"
    ;;
  sync)
    n=${1:?SHIP}; d=${2:?DESK}; shift 2; ship_ok "$n"; desk_ok "$d"
    M="$ROOT/$n/$d"; [ -d "$M" ] || die "no mount at $M"
    for f in "$@"; do
      r=$(realpath -e "$f") || die "no file $f"
      case "$r" in "$HERE"/*) ;; *) die "$f is not inside the sandbox $HERE";; esac
      rel=${r#"$HERE"/urbit/fhlo-escrow/desk/}
      case "$rel" in "$HERE"*|..*|/*) die "only desk files are synced: $f";; esac
      mkdir -p "$M/$(dirname "$rel")"
      cp "$r" "$M/$rel" && echo "synced $rel"
    done
    ;;
  commit)
    n=${1:?SHIP}; d=${2:?DESK}; ship_ok "$n"; desk_ok "$d"; running "$n" || die "$n is not running"
    L="$ROOT/$n.log"; N=$(stat -c %s "$L")
    send "$n" "|commit %$d"; sleep 20
    tail -c +$((N+1)) "$L" | clean_log
    ;;
  exit)
    n=${1:?SHIP}; ship_ok "$n"; running "$n" || die "$n is not running"
    h=$(head -1 "$OWNER" 2>/dev/null | awk '{print $2}'); h=${h#\~}
    if [ "$h" = "$n" ]; then
      others=$(tmux ls 2>/dev/null | grep "^fk-money-" | cut -d: -f1 | grep -v "^$(sess "$n")$")
      [ -n "$others" ] && die "$n holds the lock: |exit the joined ships first ($others)"
    fi
    send "$n" "|exit"
    for _ in $(seq 1 60); do running "$n" || { echo "$n stopped"; exit 0; }; sleep 2; done
    die "$n still running 120 s after |exit"
    ;;
  clean)
    n=${1:?SHIP}; ship_ok "$n"; running "$n" && die "$n is running: |exit it first"
    [ -d "$ROOT/$n" ] || die "no pier $ROOT/$n"
    rm -rf -- "${ROOT:?}/$n" "${ROOT:?}/$n.log" && echo "removed $ROOT/$n"
    ;;
  points)
    # points SHIP N...: the @p of each Azimuth point number, asked of a running ship.
    # Planet names are obfuscated, so a point number cannot be turned into a name
    # without urbit; the chain read works in numbers and the rig needs the names.
    n=${1:?SHIP}; ship_ok "$n"; shift; running "$n" || die "$n is not running"
    [ $# -gt 0 ] || die "give at least one point number"
    line=":~"
    for p in "$@"; do
      [[ "$p" =~ ^[0-9]+$ ]] || die "not a point number: $p"
      # hoon wants a number grouped in threes: 131328 is a syntax error, 131.328 is not
      d=$(echo "$p" | rev | sed 's/[0-9]\{3\}/&./g' | rev | sed 's/^\.//')
      line="$line  \`@p\`$d"
    done
    "$0" dojo "$n" 8 "$line  =="
    ;;
  reclaim)
    # |pack + |meld on a just-booted fake ship, then drop reclaimable page cache.
    # A fresh pier holds ~500 MB of loom it never needs again; this gives it back,
    # which is how a five-ship rig fits without lowering the 2,500 MB boot floor.
    n=${1:?SHIP}; ship_ok "$n"; running "$n" || die "$n is not running"
    L="$ROOT/$n.log"; N=$(stat -c %s "$L")
    send "$n" "|pack"; sleep 20
    send "$n" "|meld"
    for _ in $(seq 1 120); do
      grep -aq 'meld: gained' <(tail -c +$((N+1)) "$L") && break
      sleep 5
    done
    tail -c +$((N+1)) "$L" | clean_log | grep -a 'gained' || true
    sync; echo 1 > /proc/sys/vm/drop_caches 2>/dev/null || true
    sleep 2
    echo "after reclaim: $(avail_mb) MB available"
    ;;
  guard)
    a=$(avail_mb); s=$(swap_mb); b=$(cat "$BASELINE" 2>/dev/null || echo "$s")
    g=$(( s - b )); [ "$g" -lt 0 ] && g=0
    echo "guard: available ${a} MB (floor ${BAIL_MB}), swap ${s} MB, +${g} MB since baseline (max ${SWAP_MAX_MB})"
    [ "$a" -ge "$BAIL_MB" ] || { echo "GUARD TRIPPED: available under the floor"; exit 3; }
    [ "$g" -le "$SWAP_MAX_MB" ] || { echo "GUARD TRIPPED: swap grew more than ${SWAP_MAX_MB} MB"; exit 3; }
    ;;
  status)
    echo "available: $(avail_mb) MB, swap $(swap_mb) MB"
    if lock_free; then echo "lock: free"; else echo "lock: held by $(holder)"; fi
    tmux ls 2>/dev/null | grep '^fk-money-' || echo "no fake ships running"
    ls -1 "$ROOT" 2>/dev/null || true
    ;;
  *) sed -n '2,24p' "$0"; exit 1;;
esac
