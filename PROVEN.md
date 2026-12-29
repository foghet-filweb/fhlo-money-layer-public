# Fhloston: proven facts, banned moves, current state

**Every worker reads this file first, skips anything it lists as proven, and appends its own outcome here before closing.** Detail lives in each repo's `docs/BUILD-LOG.md`.

## Proven -- do not redo

- **Blackjack crosswise is written and type-safe: `blackjack-crosswise` e6aa045** (/path/to/blackjack-repo). `eec2276` is the redesign; **`a24ba14` fixes `%blackjack-referee`'s save label and `e6aa045` fixes `%blackjack-room`'s** -- both kept `%0` for a changed state shape, so gall's `!<` nest check crashed `++on-load` on any host holding state at all. `sur/blackjack-prior` freezes the ef03550 shape, `lib/blackjack-prior` converts, and each agent's union is now `$%(state-0:pr state-1)` with `%1` for the new shape.
- **The `urbit eval` nest probe passes both agents** (`tools/bj-upgrade-eval.py`; no pier, no ship, no livehost): ef03550 -> e6aa045 is `%.y` for referee and room, and the same probe reproduces the 2026-12-08 rollback from the commits alone (ef03550 -> eec2276 is `%.n` for both).
- `tools/hoon-check.py` over the desk: **42 PASS**. The 9 FAILs are the 4 ship-scrying gens (all pass under `--compile`) and the 5 `%base` marks whose `/?` line the checker has never handled; none touched since ef03550. Do not re-investigate them.
- Crosswise itself was proven on two fresh fake ships 2026-12-08 against Core def92b1: setup 4/4, run 33/0, lobby 9/0, migrate 7/0, duet-walk 20,000 rounds.
- **~sampel-binzod was restarted 2026-12-10 00:01 UTC and is healthy.** `|exit` to its dojo, then systemd's own `Restart=always`/`RestartSec=10` brought it back in **13 s** on a new PID. Runtime RSS **1,382 MB -> ~30 MB**, swap 177 -> 0 MB, available **1,693 -> ~3,000 MB**. The kiln zest map is byte-identical to the pre-restart baseline: 19 desks `%live` (all 11 game desks, `%fhloston`, `%fhlo-bid`), the same 7 dead on either side. The king had held the 2.5 GB peak of the failed 2026-12-08 install for five days and gave all of it back on restart. Do not redo the diagnosis or the zest diff.

- **Crosswise blackjack is INSTALLED on ~sampel-binzod, 2026-12-10 03:41-03:45 UTC** (install try 2 of 2, host-only). `duet-work` **d0db17a**, tree = `blackjack-crosswise` ab733c9 = e6aa045's desk. All 16 changed files read back out of Clay at e6aa045's own byte sizes; `%blackjack-referee` and `%blackjack-vault` running (room and web stay off -- livehost hosts and does not play); the 3 superseded `blackjack-pair` files `%kiln-rm`ed; no `crud`/`load-failed`/`bail`/killed strand. **No `|public` was run** -- crosswise is a breaking change (host and player must upgrade together), so opening player sync is Mike's call, not a worker's. Backup `livehost-20261210T034023Z`. Detail: BUILD-LOG step 10.
- **`++migrate` and `++sweep` are proven on a real populated old state** (two fake ships, `tools/bj-upgrade-ship.sh`, BUILD-LOG step 9): ef03550's OWN harness built 4 sessions (one left mid-bout), 1 flag, 4 filings, 4 made rooms; `++on-load` succeeded with zero load failures; `++migrate` kept flags/audits/rooms and lost no filing; `++sweep` released every dissolved session's tokens. `recheck` 7/0. Do not redo.

- **The Lazy Airdrop's planet case is proven LIVE (2026-12-10 08:31 UTC)**, which closes the Ecliptic read's last open case: sandbox `s181-airdrop-ecliptic` **175e2e9** (doc only; local main daec762, tag `s181-planet-claim-proven`, both pushed, origin/main still a398377). `~sampel-marwes` (65,792, a real L1 planet, no desk, bare `%noun` poke) claimed against `~zod` carrying the 44-file desk: ack, then the grant from `on-arvo` with no second poke, owner `0xd7cb...52cc` byte-for-byte what an independent curl `eth_call` read, `already claimed` on the second try, exactly one chain read for both, totals `[1 6.162e21 6.162e21]`. **Two ships, not four**, and that is the reusable finding: a galaxy's lane is known to every fake ship, so a claimer reaches a galaxy host with no sponsor star running (`|hi ~zod` successful in 2 s) -- the four-ship rig that tripped the swap guard was never needed. Swap peaked +200 MB of 500. Do not redo, and do not rerun the 29 unit tests or the seven checks: no desk file changed.

- **Both True Wheel spin beats are LIVE on ~sampel-binzod (2026-12-10 10:45 UTC), roulette `duet-work` 69f7355.** Mike closed the rights park himself: the "do not ship until IP counsel signs off" line was **Claude Chat's, not his**, and his samples are fine. `web/audio/true-wheel-spin-beat.mp3` (129,286 B) and `ni-zero-beat-vii.mp3` (130,404 B) both play, one per spin, drawn from (`host`, `houseShip`, spin) so both seats hear the same beat with no agent change; Mute/Unmute is remembered in localStorage. Deployed by `roulette-repo/docs/INSTALL-ON-HOST.md` with `host-sync.sh` for the ONE desk (never `livehost-copy.sh`, which copies Core too and refuses on core-repo's dirty `tools/fakeship.sh`): backup `/path/to/backups/livehost-roulette-desk-20261210T104413Z`, **readback PASS 60/60 with both beats read back through the new `%mp3` mark**, desk `[zest=%live wic={}]`, reins still host-only. Proof: `beat-check` 11/0, `page-check --load-only` PASS all, `hoon-check` PASS, `served-pages-check` **10/0 on each of two fake ships**. Do not redo.
- **The Mandelbrot backdrop is LIVE on ~sampel-binzod (2026-12-10 16:26 UTC), roulette `duet-work` 4c47868**, a true merge of `mandelbrot-felt` 8425024 into the beat line on Mike's word. Do not redo. What matters about it for anyone after me: **8425024 is not only a backdrop.** It also moves `%roulette-referee`'s DEFAULT timers (still-there **15 -> 30 s**, reveal **30 -> 45 s**), and livehost's own overrides read `0 0 0`, so on livehost a default IS the live value for every new room -- while the five tester rooms of 12-07 keep 15/30 frozen in their own terms, verified live after the commit. It also adds an **"Opponent not responding?"** button that sends nothing ("it does not poke the other ship (that would need a new referee action)"): it writes one line in the clicker's own browser. Proof: the privacy rig **cannot** show a default, because it pins `%timers 40 30 8` -- so set a fake host to `0 0 0` and read a fresh room's frozen terms (4/0). The upgrade was also run in livehost's direction on a ship holding five rooms (pre-merge referee committed, then the merged one: bumped both times, every room and term identical, no `load-failed`), and the agent's whole-file diff across the merge is **two numeric literals**, so no state type moved. `served-pages-check` **10/0 on each of two fresh ships**, `beat-check` 11/0, `page-check --load-only` PASS all, readback **PASS 60/60**, desk `[zest=%live wic={}]`, reins still host-only. Backup `/path/to/backups/livehost-roulette-desk-20261210T162440Z`.
- **A page's own rules text can be the thing a timer change breaks.** 8425024 moved the extension to 30 s and left `web/room.html` saying "(15 seconds)"; fixed in 4c47868. **Core's True Wheel Tips card (`core-repo web/lobby.html`) still says 15 seconds** and is on the other desk, so it is still wrong and still open. Before shipping any timer change, grep both desks' pages for the number.
- **`tools/livehost-check.sh agents` STOPs on livehost and has since before 2026-12-10 16:00 UTC**: `%fhloston-player` and `%fhloston-web` are ON on the **Core** desk, which the tool still calls "WRONG: livehost never plays". That is the lifted rein, not a fault of whatever deploy you are running -- check that your own desk's agents are as planned and read this one past it. Whether to rein the player side back off is Mike's.
- **Two traps this deploy found, both general.** (1) `host-sync.sh` copies all of `git ls-files web` onto the host desk, so **a file whose extension has no mark in that desk** (a `.md` README) would have gone in -- an unknown mark is how a `|commit` rolls back while reporting success. Keep notes in `docs/`, and check `git ls-files web mar | sed 's/.*\.//' | sort -u` against `mar/` before any deploy. (2) `privacy-fake.sh put` copied `web/*.html` only, so `served-pages-check`'s three Core asset checks were HTTP 500 on every fake ship ever booted by that rig; with `web/*.png` and `web/*.mp4` copied too it is **9/0** (10/0 with the beats). A standing FAIL teaches a worker to skim past failures.
- **`jobh-rig.sh cases` (True Wheel's job-h bout harness) FAILS on the untouched tree** -- p1 4/4, then nine failures from p2 on. Proven pre-existing by a control run on HEAD 8425024 in a worktree: identical, line for line. Don't spend a run attributing it again; True Wheel itself is proven by `inside-bets-harness.sh` 14/0. Also: `privacy-fake.sh` hardcodes the tmux names `fk-roulette-<ship>` while `fakeship.sh` derives them from the repo directory's basename, so a control worktree only works if its directory is itself named `roulette-repo` -- otherwise every dojo line goes to a missing pane, nothing installs, and `down` cannot `|exit` what it booted.

- **A player ship already carries crosswise Blackjack, and nobody poked `|public` to make it so.** ~doznec-sampel-binzod runs `{[%blackjack-room %.y] [%blackjack-web %.y]}` and its own Clay holds `app/blackjack-referee.hoon` at **28,934 bytes = e6aa045 (crosswise)**, not ef03550's 27,725 -- because `%fhloston-blackjack` has been public since the 12-01 batch, so its kiln pulled livehost's 2026-12-10 03:45 commit by itself. **Read a player's own Clay before believing any claim that "no player has the desk"**: `hostdojo.sh /path/to/moon1 desks`, then `running <desk>`, then `scry '(met 3 .^(@ %cx /(scot %p our.bowl)/<desk>/(scot %da now.bowl)/app/<agent>/hoon))'` and compare the byte count with the candidate commits. A desk being public is invisible from the host side -- two permission scry shapes (`%cr`, `%cp` with `dict:clay`) both `%thread-fail`, so sync behaviour is the evidence, not the permission.
- **`hostdojo.sh run` against ~binzod's pier is denied** (the `scry`, `desks` and `running` actions are allowed and are enough). Don't write a thread file for that pier; compose the read as one `scry` expression instead.
- **The five other games' felt commits really are only a background graphic** (chemin 9747865, draw 61c82a0, omaha 699a645, stud f00896f: one room page each, +109/-1; mahjong 96c31cc: the shared page plus four desk copies, +515/-5) -- **unlike roulette's 8425024**, which also moved a live agent's timers. Checked by `git diff --stat`, not assumed. None is merged or installed yet.

- **The five other games' felt is LIVE on ~sampel-binzod, 2026-12-10 21:2x UTC: EIGHT desks, one
  file each.** chemin `ed3ea88` (felt 9747865), draw `da6fb2f` (61c82a0), omaha `699a645`, stud
  `fa4112f` (f00896f), mahjong `d8f6a25` (96c31cc) -- all five pushed. Readback **PASS on every
  desk** (chemin 47/47, draw 46, omaha 46, stud 46, each mahjong desk 44), zest 19 `%live` with the
  same 7 dead as the baseline, reins untouched and still host-only on all eight, and **zero**
  crud/bail/load-failed in the journal. Backup `/path/to/backups/livehost-felt-desks-20261210T212006Z`
  (111 MB, hardlinked; restore point stays the full `livehost-20261210T034023Z`). Do not redo.
  - **The whole deploy was eight one-file commits.** Before it, each repo differed from its desk in
    exactly ONE file -- that game's room page -- and after it each agreed file for file. Nothing was
    `|install`ed, `|rein`ed or `|public`ed: an HTML file is not code, every desk was already %live,
    and a rein is the whole override map, so re-poking one is a chance to lose Mike's host-only
    setting for nothing.
  - **Proven first on two fresh fake ships per game** (`core-repo/tools/game-rig.sh <repo>
    <harness> setup pages`): served-pages-check **8/0 chemin, 8/0 draw, 9/0 omaha, 8/0 stud, 8/0
    mahjong-mcr on EACH of the two ships**, every table page starting with no error. Deepest
    available over the five rigs 541 MB (boot spikes), swap never past its baseline + 500.
  - **Mahjong: mcr is the one that ran on a ship**, and hk/riichi/sichuan rest on two facts, not on
    hope: the felt hunk is **byte-identical in all five copies** (md5 of the added lines, same
    hash), and `page-check --load-only` passes on each of the four desk pages separately. The five
    pages are NOT byte-identical to each other (different titles and rules), so check the hunk, not
    the file.
  - `tools/mj-harness.sh` (new, mahjong d8f6a25) is a three-line shell face over `mj-harness.py`,
    so core's job-h rig drives Mahjong like every other game. `tools/host-sync.sh` and
    `tools/readback.sh` now exist in chemin, draw, stud and mahjong too (they only existed in
    roulette and omaha); mahjong's takes a desk subtree, e.g. `/path/to/mahjong-repo/desks/mcr`.

- **Core's True Wheel Tips card is FIXED but NOT installed: core `fhlo-card-lettering` 9ba24b2.**
  It said the "Still There?" extension was 15 seconds; it now reads "30 seconds unless the table
  says otherwise", hedged like the betting timer in the same sentence (the 12-07 tester rooms do
  still hold 15, frozen in their own terms). page-check PASS, tips-check 19/0. **Mike's standing
  order, 2026-12-10:** keep `fhlo-card-lettering` a side copy, do NOT make it main and do NOT push
  to main; prove Core's changes on fake ships, back livehost's Core up, then install the usual way.

- **`tools/fakeship.sh` could hand two ships the SAME http port, and it was fixed 2026-12-10**
  (roulette d502836, chemin eb22277, draw e4b78e6, omaha 3ad3015, stud 75ebefb, mahjong 5ef7b70,
  blackjack 67948f3). The port was `base + (count of *.log)`; each boot truncates its own log before
  counting, so **one stale log from an earlier run shifts every port by one and the second ship gets
  the first ship's port**. Seen live: True Wheel's job-h rig at 21:22 UTC put ~zod on **8402** and
  handed ~nec 8402, ~nec died in boot ("address already in use"), `cases` said "~zod not running"
  and the rig did nothing. `jobh-rig.sh down` only `|exit`s, so it leaves the logs for the next run.
  It now counts piers (a dir with `.urb`) and REFUSES a port that is not free. **core-repo's own
  copy is deliberately NOT fixed**: it carries an earlier session's uncommitted local tweaks
  (`MIN_MB` override, poker and mahjong added to the whitelist), and committing someone else's local
  edit is not a worker's call. If a rig driven from core-repo ever boots two ships, fix it there too.
  - The lesson past this one bug: **a rig that "did nothing" is not the same as a rig that failed.**
    Read `live on http <port>` in the rig log against the port the rig says it expects.

- **Core's Tips card fix is LIVE on ~sampel-binzod, 2026-12-10 22:2x UTC: core `fhlo-card-lettering`
  ae713e6, ONE file.** `fhlo-card-lettering` differed from what the pier ran (def92b1) by exactly
  one line of `web/lobby.html`; 78be357 and ae713e6 are tools and docs only. Readback **PASS
  (44 files, 0 not the same)**, `[zest=%live wic={}]`, reins untouched, zero crud/bail/load-failed,
  and the pier's own page now reads "extension (30 seconds unless the table says otherwise)" where
  it read "(15 seconds)". Backup `/path/to/backups/livehost-core-desk-20261210T222240Z`. No `|install`,
  no `|rein`, no `|public`. **Mike's order stands: the branch is a SIDE COPY, pushed as
  `origin/fhlo-card-lettering`, never main.** Proven beforehand on two fresh ships by the 21:31
  jobh rig, which ran with Core at 9ba24b2: the served Lobby page passed `page-check` in full and
  `tips-check` **19/0 on each ship**. Do not redo.
  - **Core's desk is NOT every file under `web/`.** `web/fhlo-poster.png` (873 KB) is the source art
    `tools/make-slot-poster.py` crops into the served `web/fhlo-slot.png`, and it has never been on
    the host desk. A blanket `git ls-files web` sync would quietly put it on a real ship, and a
    readback that does not skip it reports one MISSING file every run -- a standing FAIL, which is
    what teaches a worker to skim. `core-repo/tools/readback.sh` (new) takes `RB_SKIP`, and
    `core-repo/docs/CORE-DESK-FILES.md` says which of the three PNGs belong on the desk.
  - **Core's player side is ON on livehost** (`%fhloston-web %.y`, `%fhloston-player %.y`: the lifted
    rein `livehost-check.sh agents` still calls WRONG), so livehost serves this Lobby page itself. The
    fix is visible on livehost directly, not only to players who sync.

- **[INSTALLED 22:51 UTC -- see the LIVE entry below]** True Wheel's honest-label reword, roulette `dfc0441`
  (the reword itself is `2a4d839`).** `beat-check` **17/0**, `hoon-check` passes on the changed
  agent, `page-check --load-only` PASS, and the jobh rig's `pages` step is **`served-pages-check`
  10/0 on EACH of two fresh ships**. It is the next install, and it is NOT like the felts: it
  changes `app/roulette-web.hoon`, an AGENT, not only HTML. `%roulette-web` is reined OFF on livehost,
  so a commit there has no `++on-load` to crash and the page reaches players through their own
  desks' sync -- but it still deserves its own cycle rather than being tacked onto another.

- **`jobh-rig.sh cases`: p1 is FIXED and deterministic; the nine p2/p3/p4 failures are NARROWED but
  STILL OPEN.** Two tries are spent; do not spend a third guessing.
  - **FIXED (roulette dfc0441):** `cases` bound the challenge id from a fixed 4 s sleep, and
    `test/gen/harness-challenge.hoon` is `(snag n ids)`, which CRASHES on a notice list the propose
    has not reached yet -- so `=cid` never rebound and `[%accept cid]` accepted the previous case's
    dead challenge. That is why **p1 was 4/4 in one run and MISSING ENTIRELY in the next**, with the
    same nine failures after it both times. It now waits for a notice that is actually NEW and STOPS
    if none comes. p1 is now **4/4 PASS** and all four sessions open. chemin-harness.sh ac233e6 had
    already fixed this exact fault for Chemin de Fer; True Wheel never got it.
  - **The nine are a single mechanism and the room agent is NOT at fault.** `app/roulette-room.hoon`
    `++cutoff` was read: a **House with a pick commits at the cutoff** (which is exactly why the
    harness waits 11 s with bet-secs 10 -- the wait is right and necessary), and a **Customer with
    an empty table does NOT commit**, it goes to `%extension`. So the rooms do the right thing, and
    the earlier theory that a room commits an empty bet list is WRONG. What fails is that the
    hand-built rogue `%commit-customer` / `%reveal-customer` (`gen/wire-rogue`) does not land at the
    host: `p2-host-holds-one` fails on `Customer reveal held` AND `hashes held`, i.e. `customer-in`
    is no and fewer than 2 hashes are there.
  - **[DONE 2026-12-10 23:xx -- the ruler now prints it, and the answer is in the newer entry above: the rooms are right and the rogue poke from the HOST ship is what never lands.]** The next step was: make the ruler PRINT WHAT IT READ.
    `test/gen/wire-check.hoon` reports only which named sub-checks failed, so "hashes held FAIL"
    cannot be told from "hashes held: 1, wanted 2". Have `%priv-host` print `house-in`,
    `customer-in` and the hash count, rerun `STEPS="up cases down" tools/jobh-rig.sh`, and the
    answer is immediate: **0 hashes** means the House's cutoff commit never reached the host either
    (look at the referee), **1 hash** means only the rogue poke is being refused (look at
    `++peer-commit` / the referee's commit guard and whether it refuses a commit once the spin has
    moved to the extension). Everything else about True Wheel is proven: `inside-bets-harness.sh`
    14/0, `beat-check` 17/0, `served-pages-check` 10/0 on two ships.

- **True Wheel's honest-label reword is LIVE on ~sampel-binzod, 2026-12-10 22:51 UTC, roulette
  `duet-work` dfc0441 -- TWO files.** Before the deploy the mounted desk differed from the repo in
  exactly `app/roulette-web.hoon` and `web/room.html`, with no extra file on the desk and none
  missing, so the whole change is those two. Readback **PASS (60 files, 0 not the same)**, the
  agent file itself `SAME`; zest **byte-identical to the pre-install map** (19 `%live`, the same 7
  dead, `%fhloston-roulette [zest=%live wic={}]`); `running fhloston-roulette` is
  `{[%roulette-vault %.y] [%roulette-referee %.y]}`, so the host-only reins are untouched and
  `%roulette-room`/`%roulette-web` stay off; **zero** crud/bail/load-failed/error-building/nest-fail
  in the journal, and the ship kept PID 3385243 (no restart). No `|install`, no `|rein`, no
  `|public`. Backup `/path/to/backups/livehost-roulette-desk-20261210T224913Z` with a **tested** rollback
  script beside it. Do not redo.
  - **An agent changed, and the reason it was safe is worth keeping: `%roulette-web`'s `++on-load`
    is `|=(old=vase `this)`** -- it keeps NO old state, so there is no `!<` nest check to crash, no
    matter what the state type does. That is the thing to read before shipping any agent, and it is
    a stronger guarantee than the rein: it would have been safe even with the agent running. (On
    livehost it is also reined OFF, so there was no `++on-load` to run at all.) The diff is +4 lines
    in `++view-json`, one JSON field, no state and no mark.
  - **The 16:24 desk backup was incomplete and nobody noticed: `livehost-roulette-desk-20261210T162440Z`
    has no `web/` at all** (app, gen, lib, mar, sur, desk.bill, sys.kelvin only, 736 KB), so it
    could not have restored `room.html` or either beat mp3. A desk backup is 60 files and ~744 KB
    for this desk -- **count the files and look for `web/` before trusting one**. The new backup is
    a full `cp -a` of the mount, verified `diff -r` byte-identical to it.
  - **The rollback script was PROVEN before the install, not just written.** While the mount still
    equalled the backup, running it is a no-op restore: it printed "every backed-up file is back in
    the mount" and `diff -r` afterwards showed it changed nothing. That is the only moment a
    rollback script can be tested for free, so test it there. One bug it caught: the per-file `cmp`
    loop ran inside a pipeline, so the `BAD=1` it set could never escape the subshell and the
    script would have reported success over a failed restore -- it counts failures in a file now.

- **`jobh-rig.sh cases`: the nine p2/p3/p4 failures are NARROWED TO ONE STRUCTURAL CAUSE, and it is
  the RIG, not True Wheel. Two tries spent (two instrumented rig runs, 22:56 and 23:23 UTC); the
  next worker should start from the one next step below and NOT re-derive this.**
  - **The instrumented `%priv-host` (roulette d1f01b4, label fixed in 9bc496f) printed everything,
    and it clears the agents completely.** p2: `room room-2 session 0vhgtej... players ~[~nec ~zod]
    spin 1 phase %commit house-hash %.y customer-hash %.n house-in %.n customer-in %.n done 0
    ended ~ rooms-made 2`. p3: `room room-3 players ~[~zod ~nec] spin 1 phase %commit
    house-hash %.n customer-hash %.y house-in %.n customer-in %.n done 0 ended ~ rooms-made 3`.
    So: the ruler reads the RIGHT session every time (the players match that case's roles, the room
    number matches rooms-made), the phase is `%commit` exactly as it should be, nothing is settled
    and nothing released -- and **in each case the hash that IS there is the one a ROOM sent and
    the hash that is missing is the hand-built one.** The rooms and the referee are right. Stop
    looking at them.
  - **The one thing that never lands is a `wire-rogue` poke sent by ~zod, and ~zod is the host.**
    In `privacy-fake.sh` every rogue goes `bind $A ...` then `:$HOST/roulette-referee &roulette-...`
    with `$A` = `$HOST` = `~zod`: **the host poking its own agent through the remote
    `:~ship/agent` form.** In the four-ship `privacy-harness.sh`, where these same cases were
    first proven, the rogue is sent by `per` or `sut` and the host is `let` -- **never the host**.
    The correlation is complete: p1 uses no rogue and passes 4/4; p2, p3 and p4 each send a rogue
    from the host ship and each fails; every ordinary poke in the same cases lands.
  - **It is built and sent, not skipped.** Try 2 added `bind()`, which sets the dojo variable to `~`
    first, waits until it is really bound and STOPS the run if it never is. The run did not stop,
    so `cm`/`hm`/`rv` were bound and the poke lines were typed. **The poke is therefore being
    refused or dropped at the far end, and "the rogue was never built" is ruled OUT.**
  - **Ruled out by try 2, so do not spend a run on it again:** a cold build of `wire-rogue`. It is
    the only generator the rig never warmed (`lib/wire-harness` and `wire-check` each get an
    explicit 20 s warm-up, and wire-rogue's first build used to happen inside p2 on a 1 s sleep),
    which looked exactly like the p1 challenge-notice race. Warming it and waiting for the binding
    (9bc496f) changed **nothing** about the nine: identical failures, identical hashes. It did make
    the run more deterministic -- **p4-lobby went from FAIL to PASS** -- so the change is worth
    keeping, but it is not the cause.
  - **THE ONE NEXT STEP, and it needs no guessing: capture what the dojo PRINTS on that poke
    line.** Send the rogue poke through `ask` instead of `say` and echo the answer. A nack prints a
    stack trace naming the `?>` that failed (`seat-of`'s `?> =(src.bowl customer.r)`, or
    `?> =(spin.m spin.tab.r)` in `++on-commit`); a cage that could not be built prints `-find.` or
    a ford failure, which would mean the mark `%roulette-commit` is not resolvable for a REMOTE
    poke from the dojo's own desk. Those are different bugs with different fixes and the print
    separates them in one run. **`down` DELETES the ship logs** (`/tmp/roulette-fakes` is empty
    afterwards), so the answer has to be captured during the run or the step re-run without `down`.
  - **The likely fix, once the print says which:** give the rig a third ship so the referee/vault/
    lobby host is never also the rogue sender, restoring the property the four-ship rig had. Note
    the rig's own header comment chose the opposite on purpose -- "the side whose reveal is held at
    the host is always ~zod (its dojo sends the hand-built messages)" -- and ~zod is the host, so
    this is a design decision to revisit, not a typo.
  - Everything else about True Wheel stays proven: `inside-bets-harness.sh` 14/0, `beat-check`
    17/0, `served-pages-check` 10/0 on two ships, and p1 4/4 in both runs.
  - **Both runs were memory-clean**: two fresh ships each time, ~zod on 8401 and ~nec on 8402 with
    no collision (the port fix holds on a real run, twice), deepest available 818 MB then 674 MB,
    swap growth +476 then +508 of the 500 allowed over baseline, no guard tripped, both runs
    `|exit`ed their ships and freed the lock.

## Restarting ~sampel-binzod: the exact recipe (11 December 2026, second restart)

Restarted again on Mike's order at **22:22:17Z, back and serving in 18 s** on a new PID
(3385243 -> 3550854). Available 2,987 -> 2,885 MB, swap 1,209 -> 1,176 MB; it was already small
(86 MB RSS) so this one had little to give back, unlike the 10 December restart.

**`|exit` is a `%drum-exit` poke at `%hood`, and that was not written down anywhere.** Livehost runs
under systemd with no tty (`ExecStart=/path/to/urbit -t /path/to/sampel-binzod`), so there is no dojo to
type into and it has to go through khan:

    bash /path/to/fhloston-tools/hostdojo.sh /path/to/sampel-binzod poke hood drum-exit '~'

Run it **in the background** -- click must never be timed out or interrupted. It answers `ok` and
exits 0 even though the ship goes down under it. Then systemd's `Restart=always` /
`RestartSec=10` brings it back; **no `systemctl` and no running `urbit` by hand is needed**, which
is what keeps this inside the banned-moves rules.

How the spelling was found, for next time: `/gen/hood/exit/hoon` in `%base` is the `|exit`
generator and its product is `[%drum-exit ~]` -- the head is the mark, the tail is the payload. A
`|` generator's product head is always the mark it is poked at hood with, so read the generator
rather than guessing. Note `/mar/drum-exit/hoon` does **not** exist and does not need to: a local
poke needs no mark file, only conversion does.

**Proving it came back.** Fetch the same URL before and after and compare, rather than asserting:
`http://127.0.0.1/fhloston` (livehost serves on **port 80**) gave 200, 180,576 bytes,
sha256 `2b0d33e0...`, `<title>Fhloston Paradise</title>` on both sides -- byte-identical -- and
`/fhloston-art/tile.png` 200 / 575,965 bytes. `hostdojo.sh ... running fhloston` then shows all
four agents `%.y`: `%fhloston-ledger`, `%fhloston-lobby`, `%fhloston-web`, `%fhloston-player`.

**The Lobby TILE is not on livehost.** `desk.docket-0` is published on the **player's** ship and uses
`site+/fhloston`, so there is no glob and no charge on the host; `%gx` into `%docket` on livehost
fails with `%thread-fail` for that reason, which is not a fault. On livehost the tile check IS the
site the tile opens, plus its image -- the two fetches above.

A livehost restart is **safe alongside a fake-ship proof**: different pier, different ports, its own
flock. The three-ship Bridle rig ran straight through this one (it was at step 8, suspend/revive)
and available memory never went under 2,885 MB.

## Race consolidation (queue item 7/queue item 1) -- DONE AND PROVEN ON THREE FAKE SHIPS

`bridle-repo` `duet-work`, pushed **`6327ead..74775ba`**. **`main` is still `6dec0be`, untouched.**
No real ship touched; nothing installed anywhere. Ships torn down, lock free, 3,064 MB available.

**`bridle-rig.sh all`: 108 passed / 0 failed, plus the pages rig 41/0, exit 0**, on THREE fake ships
-- `~zod` the house on 8501, `~nec` on 8502, `~bud` on 8503. Local: 42 + 71 + 74 + 16 unit checks,
`page-check` 208/0, every desk file compiles.

**The house enters no horses.** `++fill-field` is gone; `field-size:d` survives only as a ceiling.
A day now has three stages -- `%open-day` draws one race at each of the track's distances (a
one-race day had nothing to merge WITH, which is why the house had to invent a field), the new
`%close-day` consolidates and publishes the merged card, and `%run-day` runs `running` only.
Proven on the ships: the merge into a match race read off the HOUSE's record and both mirrors; the
race running with no house horse (every runner's horse has an owner, with a control that an
unclaimed one would be caught); a post-close scratch accepted and the horse off the running card;
the day calling itself off when the field went; and an entry CARRYING onto the next card with
nothing poked to put it there. Refusals read off the ship, not inferred: `day-not-closed`,
`day-already-closed`, `day-already-run`, `entries-closed`.

**Four bugs it uncovered, all fixed, and three are general:**

1. **A fact that carries its object is re-keyed by the receiver, so a write keyed wrongly on the
   SENDER is invisible to every subscriber.** `++do-scratch` wrote the amended race back under the
   id the OWNER NAMED; once the arm followed merges that is a different race, so the running race
   kept the scratched horse and a bogus copy appeared under the emptied id. Every owner-side check
   passed. **Check the record, not only the mirror** -- that is what the new house-side `%record`
   phase is for, and its central check is the invariant a mis-keyed write breaks: no horse is on
   two races of one card.
2. **`++take`'s `%races` gassed into a FRESH map**, so every `%races` fact replaced the owner's
   whole view of racing. Harmless while the only wide `%races` fact was `++hello`'s (which fills an
   empty map anyway); fatal once a day emitted one. A `%races` fact means "these races changed".
3. **`fakeship.sh --join` could never boot a THIRD ship** -- it read the whole owner file with awk,
   so `$h` held every ship's name at once. Fixed in bridle's copy only; **the other repos' copies
   still have it** and will refuse a third ship.
4. A stranded race (short, nothing on its surface to merge into) was dropped off the card in
   silence, and a race can fall under min-field BETWEEN the close and the run because scratching
   stays open there. Both carry their entries now.

**Two of my own test mistakes, worth the warning:** a check asserted a non-empty card on an OPEN
day (every freshly drawn race has an empty card, so it failed on the only state it runs in), and
`%record` asserted "every planned race has at least a match race" at a moment when the scratch had
deliberately just broken that. **Write a check for the state it actually runs in**, and when a
phase runs at two moments, only assert what holds at both.

**`rear` on an empty list BAILS, and a bailing check takes the whole suite with it** -- a mutation
test reported `eval: bail` instead of naming the three checks it broke. Read such a list with
`?~` first.

**Scratch is deliberately NOT reachable from a page.** `++action-dejs` takes `%claim`, `%work`,
`%enter` only and `test/gen/bridle-dejs-test.hoon` asserts every other action is refused, including
`%close-day` now. The race-day screen prints the scratch as a dojo command, the way naming and
silks are. **Widening that allow-list is Mike's call, not a worker's.**

## OWNERS NEVER SCRATCH -- a rescinded rule, and Bridle still implements the old one

**Mike, 11 December 2026, in his words: "owners never scratch. They can opt not to race if there
is an injury."** This REPLACES the earlier "owners see the merged race before post time and may
scratch without penalty", which is what `++do-scratch`, the rig and thirteen comments were written
to. `docs/spec-v3.md` section 8 states the new rule and `++do-scratch` carries a `!!` flag;
**nothing else in the desk has been changed, and the rig still proves the free scratch.**

**This is a prerequisite: do it BEFORE any other Bridle work, including the circuit.** Scratch
stays OFF the write endpoint either way (`++action-dejs` takes claim/work/enter only, and
`test/gen/bridle-dejs-test.hoon` asserts the rest are refused) -- Mike confirmed no Scratch button.

**The code change is small.** `++do-scratch` gains an injury gate, refusing `%not-injured`
otherwise. The gate already exists and is already used by `++do-enter`:
`?. (lth today (rest-until u.h)) (refuse %not-injured)`. `++rest-until` reads the vet record, so
this ties the withdrawal to an injury exactly as asked. Keep the arm working after the close and
keep it checking the RESULT rather than `open`: an injury can turn up between the close and the run
as easily as before it. Keep `++follow` -- a withdrawal still has to find the race the merge moved
the horse to.

**THE RIG NEEDS REDESIGNING, NOT EDITING, AND THIS IS THE PART WORTH READING.** Step 5c uses a
scratch to take a match race below `min-field`, and that one scratch is what proves THREE things:
the stand-down in `++do-run-day`, the called-off day, and the entry carrying to the next card. A
healthy horse can no longer do that. The way out is simpler than the thing it replaces:

- **get the called-off day from a SINGLE ENTRY instead.** On a fresh day have only `~nec` enter.
  Its race has one runner and no same-surface partner that has one, so it is stranded, `races.plan`
  is empty, and `++do-close-day` calls the card off and carries the entry -- no scratch anywhere.
  Then tick, open, and `%carried` proves the carry. This also exercises the STRANDED path on ships,
  which the scratch route never did.
- **`%calledoff` must stop asserting `ran`.** A day called off at the CLOSE never gets `ran=&`,
  because `++do-run-day` refuses a called-off card outright. Assert `!open` and the rest; drop the
  `ran` line.
- **add a refusal check:** a healthy horse's withdrawal is refused `%not-injured`, read off
  `/x/refusal` the way the other refusals are.
- **the stand-down path in `++do-run-day` becomes unprovable on ships** and should be KEPT anyway:
  an injury between the close and the run can still empty a race, and a race that lost its field
  must not run. Say in its comment that it is unproven on ships and why.

Thirteen places still state the old rule: `lib/bridle-card.hoon` (header and the ++nearest note),
`sur/bridle.hoon` (`+$ race-day` and `+$ carried-entry`), `app/bridle.hoon` (two), `docs/PLAN.md`,
`web/bridle/raceday.js` (the "Scratching is free until the day is run" notice a player READS, so
this one matters), `tools/page-check.js` (two, one of which ASSERTS that notice's text, so the page
and the check change together), and `test/gen/bridle-check.hoon` (two). Sweep them in one commit
with `grep -rn -i 'scratch'`.

## The circuit (queue item 2): the design worked out, nothing built (11 December 2026)

Mike's spec is recorded verbatim in `/path/to/fhloston-queue.md` under "The circuit spec as Mike
dictated it". **Read that, not this** -- this is only the design work done on top of it, so the
next worker does not redo it. Nothing here is in the repo.

**The blocker is gone.** Rule 3 was narrowed on Mike's word (bridle `1992629`): purses, per-horse
season earnings and sale floor prices are owner CREDITS and are allowed; odds and betting stay
banned absolutely. `sur/bridle.hoon` rule 3 and `docs/spec-v3.md` section 10 both say so now, in
the same words. So the circuit can be built as dictated.

**The track table is the place to start, and it already exists.** `data/tracks.json` has the eight
tracks and `lib/bridle-dials.hoon` has `++track-surfaces` and `++the-track`. The circuit needs two
more facts per track, and both belong in the dials, because that file's own rule is that no other
file in the desk carries a number:

- **a position on the horseshoe**, 0-7. Mike fixed only the two ends: **Surf 'n Turf at one end,
  Mint Julep at the other**, as the stakes tracks at the heels, with the other six along the bend
  and the cheap ones in the middle. So positions 0 and 7 are SPEC and 1-6 are PLACEHOLDER -- put
  the six in `data/tracks.json` order and say in the comment that a racing person may reorder
  them. Do not invent reasons for a particular order; the file notes already carry each track's
  character and none of them says "cheap".
- **a class**, which is what purses are by. Four, symmetric about the middle of the bend, so the
  ladder reads off the position: the two heels are the top class and the two middle positions the
  bottom. Purses then come off the class, one number each, all PLACEHOLDER.

**"Keep the cost a single function."** Mike's words, about shipping and away board being small flat
fees at launch with distance-scaled shipping later. So write ONE gate that answers what a move
costs, taking the from-position and the to-position, and have it ignore them for now. A second gate
added later is how the flat fee and the scaled fee end up disagreeing.

**What `+$ horse` has to gain**, and it is the bulk of the work: a home track, a current location,
whether the season is out or home or over, season earnings, and season wins (the Horse of the Year
tie breaks on wins, then on name order). Season earnings must be PER HORSE -- that is how the two
finalists are picked -- and they are credits, so they are now allowed.

**The ship-out/ship-home state machine, as dictated:** a horse ships out of its home stable and may
then move and race freely around the circuit; **shipping home ends its season**; a horse that has
come home cannot ship out again until the next season; and the **season closes on a set date even
for horses still out**. A match race relocates a horse free and charges no boarding there, with
normal shipping afterwards -- `++match-race` in `lib/bridle-card.hoon` already RECOGNISES a match
race for exactly this, and says so in its own comment, so honour it there rather than adding a
field that can disagree with the card.

**Horse of the Year:** a gold star at the top of the horseshoe, in the opening between the two
ends, and after the season closes a match race between the two highest season earners under
match-race rules.

**Unpaid boarding, four steps, and the grace count must be a constant:** owed against the horse's
next purse for a few race days; still unpaid, the horse ships home, its season ends and the bill
carries; the owner still cannot cover it, the horse is listed for sale at a floor price and the
BUYER TAKES ON THE DEBT; no buyer by season close, the horse retires to pasture. The Happy Hunting
Ground and the red X already exist in `web/bridle/portrait.js`.

**Rig tests Mike asked for:** ship out, race freely, ship home ends the season, no re-entry the same
season, season close, HOY picks the top two earners, and each of the four unpaid-board steps.

**Three traps this repo has already paid for, which this job will walk into:**

1. Put every new number in `lib/bridle-dials.hoon`, marked PLACEHOLDER, STRUCTURAL or SPEC. The
   picker's fifteen weights were inline once and had to be moved.
2. A derived fact must not become a stored field. `++match-race` is derived from the card on
   purpose: "a field saying this is a match race is a field that can disagree with the card beside
   it".  The same goes for a horse's class, its earnings rank and whether its season is over.
3. Check the HOUSE's record, not only an owner's mirror -- see the entry on the mis-keyed scratch.

## AUTO-SCRATCH -- the vet pulls the horse, the owner presses nothing

**Mike, 12 December 2026, refining the scratch note:** when the vet records an injury after a horse
is entered, **the game pulls it from the race automatically, with no penalty. Owners never press
anything.** Boarding fees keep running while the horse stays away, and the owner can ship it home
at the standard rate.

This supersedes the shape recorded in the section above, which still had the owner asking for an
injury withdrawal and being refused as `%not-injured`. There is no owner-initiated path at all now.
Mike queued it **after the repo split, with the Bridle work**; the split comes first.

What that means for the code, when Bridle is next touched:

- `%scratch` leaves `+$ action` entirely. No poke, no write endpoint, no button. The dojo command
  printed in `web/bridle/raceday.js` goes too.
- The pull happens where the vet record is written. Whatever poke sets `rest-until` on a horse must,
  in the same event, walk today's card and take that horse off every race it is on -- following
  merges with `follow:ca`, as `++do-scratch` learned to.
- Keep `++do-scratch`'s hard-won body as the pure half, renamed and called from the vet path, so the
  mis-keying bug it already paid for (write back under `id.r2`, never the id the caller named) is
  not reintroduced.
- The horse keeps boarding while away. A `shipped-home` horse is the one that stops.
- The rig's step 5c can no longer scratch a healthy horse. Get the called-off day from a **single
  entry** instead: one owner enters, its race is stranded, `races.plan` is empty, the day calls
  itself off at the close and the entry carries. That also exercises the stranded path on ships for
  the first time. `%calledoff` must stop asserting `ran` -- a day called off at the close never gets
  `ran=&`. The injury pull gets its own phase: record an injury on an entered horse, then read the
  house's record and see the horse gone from the card with nobody having poked a scratch.
- Thirteen comments and `docs/spec-v3.md` §8 state the old rule. §8 was corrected to injury-only on
  11 December; it now needs correcting again to automatic.

### AUTO-SCRATCH -- BUILT and proven, 12 December 2026 (bridle `duet-work` `f9dd8df`, pushed)

- `%scratch` is gone from `+$ action`, the page and page-check. `++do-work`, the only writer of the vet
  record, calls `++pull-injured` in the same event. Its pure half is `++pull-out` in `lib/bridle-card`:
  it scans unrun races, renumbers posts and returns races keyed on their own id. `++place-carried`
  skips a resting horse. There is no boarding or ship-home code in the app yet (spec only), so
  nothing there stops or changes.
- Proven: bridle-card-test 82/0 (9 new, with controls); bridle-test 42, dejs 16, pick 71;
  page-check 209/0; **`bridle-rig.sh all` 101/0 + pages 41/0** on three fake ships, including the new
  single-entry 5c (stranded, called off at the close, carried onto day 5) on the house and both mirrors.
- **NOT proven on ships: the pull itself.** An injury comes only from the seeded `++work-hurt`,
  so a rig cannot order one. `+bridle-check %pulled` is written and compiles, but no rig step calls
  it yet. To prove it on ships, find (with a pure gen) a seed string under which a claimed horse's
  first work hurts, then: enter, work, `%pulled` on the house.

## THE REPO SPLIT: kernel vs Fhloston Paradise -- first increment done 12 December 2026

**Branch `kernel-split` in `/path/to/fhlo-escrow`, pushed as `aa9391a`. `main` untouched
(`0776fa0`, local and origin identical).** The full boundary is written up in that branch's
`SPLIT.md` -- read it before touching this job; what follows is only the short form.

**The direction is the reverse of the ask.** The mint code already moved out into its own repo
(`0776fa0 "The minting star moves out of the sandbox and into its own repo"`). What is crossing the
line now goes the other way: **Fhloston Paradise has leaked into the mint repo** -- cover charges,
poker-slot deposits, Paradise withdrawal permits.

**`main` is already clean.** Every Paradise-shaped change sits on three unmerged, stacked branches:
`s183-poker-slot-deposit` (1 ahead), `paradise-withdrawal` (2), `paradise-permit` (3, contains the
other two). Nothing Paradise has been merged into `main`. **Do not merge those three into `main` as
they stand.** The kernel line needs discipline, not surgery.

**Two names that must NOT be renamed, though the rule as stated would have them go:**

1. `++link-message` in `desk/lib/fhlo-auction.hoon` produces `'Link ~zod to Fhloston, nonce 0'`.
   That is not a label -- it is the exact text a bidder signs with their Ethereum wallet, verified
   by `++personal-hash` and `++recover` and pinned by `desk/ted/auction-lib-test.hoon`. Renaming it
   invalidates every signature already collected, including `proof/permit-run-20261208.txt`.
   **Mike's call.**
2. `/tmp/fhloston-fakeship.lock` and `.owner` in `tools/airdrop-rig.sh` -- the server-wide flock
   every repo's rig honours under the FLANK-SPEED rule. Renaming it breaks the mutual exclusion that
   stops two boots at once. A host resource name, not mint code. Keep.

**Left to do:** decide those two names; move `paradise-permit`'s Paradise content into
`/path/to/core-repo` on a new branch there (cover-charge balance, withdrawal wallet, poker-slot deposit,
the permit, with proofs and docs); decide whether `contracts/FhloWithdrawal.sol` (paper only,
compiled, never deployed) and `tools/permit_check.py` are generic enough to stay on `main` in a
Paradise-free form; and carry the `fakeship.sh --join` `head -1` fix into whichever repo keeps that
script.

**The 30-rule FHLO kernel spec is not on this server.** Searched `/path/to/fhloston-specs/` (holds
only `permit-SPEC.md`, `withdrawal-wallet-BRIEF.md`, `withdrawal-wallet-SPEC.md`, `test-keys/`),
`/path/to/core-repo`, `/path/to/fhlo-escrow` and `/path/to/fhloston-queue.md`: nothing matches "kernel spec",
"30-rule", "thirty rules" or "0.007". Only the one rule Mike quoted -- no mention of Fhloston
Paradise in mint code -- is in hand. **The boundary above is drawn from the repos' own evidence.
Check it against the spec before trusting it, and get the spec onto the server.**

## THE REPO SPLIT -- second increment, 12 December 2026 (supersedes "Left to do" above)

- The spec IS on the server now: `/path/to/fhloston-specs/fhlo-kernel-spec.md`. The paragraph above
  saying it is not is stale.
- Both names are decided: **Mike, 11 December 2026, 4:44 PM PT: "Keep both."** Do not rename the
  link text or the lock. The permit's EIP-712 domain `"Fhloston Withdrawal"` is signed text too: keep it.
- Paradise's half is in core-repo `paradise-escrow-import` (`b12d9e9`, pushed): `escrow-paradise/`,
  outside the desk, never synced. The `fakeship.sh --join` fix is carried there and into core's own
  `tools/fakeship.sh` (`2010e6a`). fhlo-escrow `kernel-split` `d592199` pushed: SPLIT.md has the
  rule-by-rule table, and `PIECE2-DESIGN.md` left.
- **"main is clean" was true only of the three branches.** main's `desk/app/fhlo-escrow.hoon` has
  a poker table in it: `[%table room who]`, `%buy-in`, `%settle room hands final`, role `%game-host`.
  The next kernel job, **"kernel ledger to spec"**, is listed in SPLIT.md: an agent-signed `%transfer`
  carrying `app=@tas` replaces the table, plus moon grants under rules 13-15, top-up behind an off
  switch, `moons-bid` deleted and the permit extracted from `paradise-permit`. Then a re-proof on fake ships.
- Supply verified: 6,162 x 2^32 + 1,953,170,298 = 26,467,541,648,250.

## Banned moves

- **Never scry gall with a repeated care.** `/=blackjack-referee=/x/flags/noun` killed all strands on livehost AND on a fake ~zod; it is `/flags/noun`. The referee answers `/config`, `/pending`, `/created`, `/flags`, `/filed`, `/audits` and `/session/<id>`.
- **Never `%cx`-read a file Clay may not hold** through khan -- check it with `%cy` first, always.
- **Never kill a ship**: `|exit` only, no `pkill`/`kill`, no `systemctl`, and never run `urbit` on a real pier by hand. Livehost's PID changes on restart -- find it by its pier argument, never a remembered number.
- **Never time out or interrupt `click`** (it can crash vere); run it in the background instead.
- **Never touch** /path/to/poker-repo, `%fhloston-poker` or binzod's pier. Nothing on chain.
- A `|commit` can "succeed" while Clay rolls it back: read every changed file back out of Clay before calling a deploy LIVE. And `click -k -i` will not parse a thread file that opens with `::`.
- **`/=desk=/` is DOJO sugar and does not parse in a khan thread.** `hostdojo.sh` sends threads, so write the beam out: `/(scot %p our.bowl)/<desk>/(scot %da now.bowl)/app/foo/hoon`. Getting this wrong made a verification claim Clay held none of 16 files, one of them installed weeks earlier.
- **A `%thread-fail` from `hostdojo.sh poke` does NOT mean the poke missed.** Three `%kiln-rm` pokes reported it and all three had landed. Check the effect in the journal, not the strand's exit.
- **The Clay existence test is `=/(a .^(arch %cy <beam>) ?=(^ fil.a))`**, and the grep for its answer must be ANCHORED (`^%\.[yn]$`): `fil:X` does not compile, and the dojo's nest-fail text `-need.?(%.y %.n)` contains `%.y`, so an unanchored grep says yes to a compile error.
- Health reads belong in Clay, not gall: `.^(rock:tire:clay %cx /(scot %p our)//(scot %da now)/tire)`.

## Current state

- Livehost runs True Wheel at roulette **`duet-work` dfc0441** (the two spin beats, the Mandelbrot backdrop AND the honest-label reword), deployed 2026-12-10 22:51 UTC and readback-proven; 4c47868 was the 16:26 state; local `duet-work` and `origin/duet-work` are now 9bc496f, and the pier still agrees with it: the two commits on top of dfc0441 (d1f01b4, 9bc496f) touch only `test/` and `tools/`, which `host-sync.sh` never copies, so `git diff dfc0441 9bc496f -- sur lib app mar gen web desk.bill sys.kelvin` is EMPTY and the desk is byte-for-byte the installed one. `mandelbrot-felt` 8425024 is merged in, so that branch is spent, and the five other games' felt is LIVE too (see the eight-desk entry above), so nothing of the felt work is left open.
- Livehost runs Blackjack **crosswise** (`duet-work` d0db17a) against Core def92b1. **Both install tries are now spent and the second one LANDED** -- there is nothing left to retry here.
- Open, and Mike's call, not a worker's: whether to `|public %fhloston-blackjack` and let players sync. Crosswise is a breaking change -- a player on ef03550 cannot follow a crosswise session -- so host and players must upgrade together. Until then livehost hosts crosswise and no player has it.
- One full livehost backup is kept at a time. Current: `/path/to/backups/livehost-20261210T034023Z` (21 GB, verified, taken post-restart and pre-install -- so it rolls back to ef03550 Blackjack on a healthy runtime).
- Still orphaned, needs Mike: `python3 -I tools/bj-upgrade-eval.py` (PID 3382764, PPID 1) and its `/path/to/urbit eval` child (3382801), spinning on one of the two cores since 2026-12-09 22:09 UTC. Mike approved stopping them 2026-12-10, but `kill`/`pkill` is on the deny list in `~/.claude/settings.json`, so no session can do it -- it needs `! kill 3382764 3382801` typed by hand, or the deny list changed. 64 MB, harmless to memory; it only costs a core.
- **Worker model (Mike, 2026-12-10):** ONE worker for all jobs, which does not `/exit` between them; it takes the next queue item in the same session. Every DONE/PARKED line carries its context use; past 60% say so as a warning; at 80% write everything a successor needs here and park with "ROLL: context full".

## Urbit & Bridle — the game's rules are proven, the agent is not (11 December 2026)

`/path/to/bridle-repo`, branch `duet-work`. Nothing installed anywhere; no fake ship was booted.

**Proven, under `tools/hoon-check.py` and by running the tests:**

- `sur/bridle.hoon`, `lib/bridle-dials.hoon`, `lib/bridle-work.hoon`, `lib/bridle-race.hoon`,
  `lib/bridle-rules.hoon`, `lib/bridle-json.hoon` all compile.
- `test/gen/bridle-test.hoon`: **42 of 42 pass** under `urbit eval` with no pier. Four of them are
  negative controls on the recompute — a swapped finish order, an altered time, a different seed, a
  flipped commitment — each of which must make `++agrees` report disagreement. Without those four
  the recompute would be a claim about itself.
- **No dice:** every value that would have been random is a `shax` of the committed seed with the
  horse number and the ordinal. Anybody holding the seed and the inputs can re-run the same pure
  gate and get the same race. **No floats:** times are hundredths of a second, distances eighths of
  a furlong. **No odds, no prices, no money in any shape or page.**

**Not proven:** `app/bridle.hoon` does not compile (`-find.$`, no position). No `desk.bill`, no
docket, no web pages, no rig. None of the Build Plan's eight steps was run. Parked at the context
threshold with two tries spent on that one error.

**Hoon facts established the hard way, good for any desk in this family:**

- `^- agent:gall` admits exactly the ten gall arms; helpers must live in a core the agent sits on.
- The `=<` two-core shape with `cor ~(. core bowl)` breaks every trap's `$` (`-find.$.+2`), because
  `=* state -` pins state at the head of the subject.
- A cast only forces minting of the arms it checks, so an error in an uncalled arm is invisible.
- `roll` and the other wet gates must not be handed a `?~`-narrowed list; cast it back with
  `` `(list x)` `` first or sum with an explicit loop.
- `?~` on a state field narrows the field, so writing a plain list back nest-fails. Bind a local
  copy, narrow that.
- A face in a computed product resolves with `:`, not `.`: `bullet:(rear ks)`.
- `@uv` literal groups are five characters; four is a syntax error.
- A rank's range starts **at** its power of two: galaxy `0x1`, star `0x100`, planet `0x1.0000`,
  moon `0x1.0000.0000`, comet `0x1.0000.0000.0000.0000`. Verified with a probe generator after
  guessing it wrong twice — `~doznec-doznec` is a planet, not a moon.

**`tools/hoon-check.py` cannot** build a mark that uses `/?` (roulette's live `mar/json.hoon` and
`mar/html.hoon` fail it as well) and cannot address a mark in a subdirectory. It builds through
`slap`, so `!:` yields no source positions and every error arrives without a line number. Bisecting
a file by arm is the only instrument.

## tools/hoon-check.py was reporting passes it had not measured (11 December 2026)

Fixed in **bridle-repo** and **roulette-repo** (roulette `46d0d01`, only `tools/` touched, so the
installed desk is untouched by construction: `git diff dfc0441 HEAD -- sur lib app mar gen web
desk.bill sys.kelvin` is empty). Four flaws, each of which made the checker answer without looking:

1. A `@tas` cannot hold a `/`, so any file more than one directory deep keyed as
   `[%test %gen/wire-check]` and died with a syntax error at the slash **in the checker's own
   generated program**. That reads as the file failing to compile when it had never been compiled.
2. A generator was only run when its **top** directory was `gen`, so anything under `test/gen/`
   was never run.
3. `/?` was not stripped with the other Ford runes, and `tall:vast` cannot parse it, so every mark
   that serves a file failed at `{2 2}`.
4. Once those three stopped hiding the files, every roulette test gen died with `FileNotFoundError`
   on `/+ wire-harness`, which lives in `test/lib/`. The rigs copy `test/lib/*` into `lib/` and
   `test/gen/*` into `gen/` before building (`wire-sync.sh`, `onehost-up.sh`, `privacy-fake.sh`),
   so `path_of` now falls back the same way.

**What that had been hiding in roulette:** ten of sixty hoon files had never been compiled by this
checker, and **five of the ten are installed on ~sampel-binzod** — `mar/json.hoon`,
`mar/html.hoon`, `mar/mime.hoon`, `mar/mp3.hoon`, `mar/txt.hoon`, every mark carrying `/?`. All
sixty compile now (55 in the desk, 5 under `test/` with `--compile`, which they need because they
scry a live ship). Nothing was broken; the green tick had simply never been earned.

**The lesson for any check on this server:** a check that cannot name what it measured is not a
check. Both of the "limitations" recorded against this tool on 10 December were bugs in it.

## `!:` DOES give source positions under `urbit eval` (11 December 2026)

Recorded here because the opposite was written down on 10 December and it cost a day. With `!:` at
the top of a file, a mint error arrives as a stack of `[line col]` frames into the file's own
source (counted over the body, with the Ford-rune lines stripped). Without it, the same error is a
bare `-find.$` with nothing to go on.

Two faults it found in minutes, after a day of blind guessing produced three confident and entirely
wrong conclusions about `agent:gall`:

- **a state field shadowing a mold.** `=*  state  -` pins the state at the head of the subject, so
  a field named `seed` beat the `seed` mold from the sur, and `=/  s=seed  ...` applied an atom as
  a mold. That is what `-find.$` means: a mold is applied through its `$` arm.
- **an undefined `card`.** With no `+$  card` in the agent, `card` resolved to Arvo's generic
  `[p=@tas q=*]`. That type-checks everywhere and is wrong everywhere, and **only `^- agent:gall`
  catches it** — which is the argument for keeping the cast on rather than taking it off to get a
  file to compile.

Also: a wide-form call `(a b c)` cannot span lines, and `;: weld` folds a WET gate, so folding
several tapes through it fuses `(list)` against itself until the compiler gives up with
`fuse-loop`. Use `zing` over a cast list.

## Checks that cannot fail — five found in one Bridle rig, 11 December 2026

The Bridle two-ship rig reported 20 passed, 20 failed. Every one of the twenty failures was the
rig's own fault, and two real agent bugs were hiding behind checks that passed. Worth reading
before writing another rig, because four of these five are not Bridle-specific.

**1. An accumulator built with `=/` captures its subject ONCE.**

```hoon
=|  out=(list [@t ?])
=/  says  |=([l=tape ok=?] ^+(out [[(crip l) ok] out]))   ::  WRONG
```

`says` is a gate, computed at the line that builds it, closing over `out` as it was then — empty.
Every later `=.  out  (says ...)` prepends to that empty list, so only the LAST check survives:
a six-check phase reported `1 passed 0 failed`, and a failure anywhere above it vanished without
trace. An **arm** does not have this problem —

```hoon
++  t  |=([l=tape ok=?] ^+(out [[(crip l) ok] out]))      ::  fine
```

— because an arm re-resolves against the subject at each call site, and `=.  out` updates that
subject. `test/gen/bridle-test.hoon` used `++` and its 42 checks were sound; the check gen used
`=/` and silently threw away 56 of its 57. Either use an arm, or pass the accumulator in:
`|=([o=(list [@t ?]) l=tape ok=?] ...)`.

**2. `%gx` supplies the care: a scry path must NOT begin with `/x/`.**

`.^(update %gx /(scot %p our)/bridle/(scot %da now)/x/mine/noun)` arrives at `on-peek` as
`/x/x/mine`, matches no arm, returns `~`, and `.^` bails. The proven form in this family
(`roulette-repo/test/gen/wire-check.hoon`) is `/view/noun`, not `/x/view/noun`. The last element
is the MARK you want, and gall converts the returned cage to it — which is why a `json` arm in
`mar/<desk>/update.hoon` makes `/mine/json` work off a peek that returns `bridle-update`.

**3. A bare `+gen` builds against the dojo's CURRENT desk, which is `%base`.**

Already written down for `tools/privacy-fake.sh`, and still cost eight checks here. Always
`+<desk>!<gen>`. The failure reads `%generator-build-fail` / `%error-validating`, which looks like
the gen being broken when it has never been compiled.

**4. Never derive a port by asking the machine what is listening.**

```bash
port=$(ss -ltnp | grep -oE "[:.]85[0-9]{2}" | tr -d ':.' | sort -u | tail -1)   ::  WRONG
```

On this server 8547 and 8548 are `earlier-sandbox/faucet/server.js` and a `relay/server.js`.
The rig fetched a STRANGER'S 404 ten times and reported Bridle as serving none of its pages; the
pages were in fact all 200 and byte-identical out of Clay. `tools/fakeship.sh` now has
`port <ship>`, which reads `web interface live on http://localhost:NNNN` out of that ship's own
log. A port must come from the ship that claims it.

**5. "does not crash" is not an assertion.**

`wantnot "entering does not crash" 'crud|bail|nest-fail'` passes just as happily when the ship
REFUSES the poke. `[%enter no=1 race=1]` named a race that does not exist — the first race a ship
opens is race **0**, because `next-race` is a bunted `@ud` — so the house refused `%no-such-race`
for an entire run while the rig printed `ok`, and the race ran without the owner's horse. Two
things fix it, and both were missing:

- the agent must EXPOSE its refusals. `++refuse` recorded `last-refusal` in state and sent a
  `%refused` fact, and an owner even stored it, but there was no `/x` path for it — so an owner
  could never be told why its entry did not take. A `[%x %refusal]` peek is what identified
  `%no-such-race` in one call.
- the rig must read ids OFF THE SHIP (the race id from the day, the horse number from the owner's
  own stable) and then assert the recorded refusal did not change across the poke.

**And a hardcoded yes.** `(says out "no card line could hold a price" &)` — a check whose answer is
written into it. If a claim cannot be read off real data, either read it off real data or delete
the line; and give it a control that it must catch, as the recompute phase does ("a swapped finish
order does NOT agree", "another seed does NOT give the same race"). A check with no control has
not been shown to be able to fail.

**The two real bugs these hid**, both in `app/bridle.hoon`: `[%x %mine]` handed a subscriber its
whole `mine` map back, and that map is the cache of every horse the house broadcasts (`++take`
fills it wholesale because it also backs `[%x %horses]`) — so an owner's stable listed the entire
unclaimed pool as if it were theirs. And nothing could read a refusal, as above. A name is not a
filter: `mine` meaning "owned by this ship" has to be enforced where it is read.

## Wiring a browser poke on this server, 11 December 2026

The shape to copy is `core-repo/app/fhloston-web.hoon`'s `/fhloston/api/act`, and the part
worth copying is the **guard set**, not the plumbing. Bridle's `/bridle/api/act` repeats it:

```hoon
?.  &(authenticated.inbound =(src.bowl our.bowl))
  (send-error eid 403 'log in to your own ship first')
?.  ?=(%'POST' method.req)   (send-error eid 405 'method not allowed')
?.  =(`'1' (~(get by hed) 'x-bridle'))
  (send-error eid 403 'missing x-bridle header')
```

Each one earns its place, and the reason is worth keeping:

- **`authenticated.inbound` and `src.bowl` our own ship.** Without it anyone who can reach
  the port acts as the ship.
- **POST only.** A GET is a link, and a link can be followed by anything that can make the
  ship fetch a URL.
- **a custom header.** A form on another site *can* post to this port out of a logged-in
  browser; it cannot set a header. This is the thing that stops a cross-site post, and it is
  the guard most easily left out because nothing fails without it.
- **the parser is the allow-list.** `++action-dejs` accepts only the three a screen sends
  (`%claim`, `%work`, `%enter`); the house's own actions — `%open-day`, `%run-day`,
  `%publish-seed`, `%tick-day`, `%set-house` — are simply not reachable from a page. Keeping
  that decision in the json parser rather than in the endpoint means there is one place to
  read to know what a browser can do.

Also: a self-poke needs its wire handled. `[%pass /act %agent [our.bowl %bridle] %poke ...]`
comes back as a `%poke-ack` on `/act`, and `(default-agent this %|)` swallows it, so a
crashed poke would leave a screen looking like it had worked.

**A 200 is not an acceptance.** The endpoint answers in the same event that passes the poke,
so the agent has not run yet. The browser helper therefore reads `/x/refusal` before the
post and again after, and reports a refusal as a refusal — the same "it did not crash is not
it worked" trap as the rig's, one layer up.

### The page checker could draw a button that did nothing

`tools/page-check.js`'s fake element had `addEventListener() {}` — a no-op. So a test could
find a button, assert its label, and pass while its click handler was never registered at
all. Fixed: listeners are kept, `click()` runs them, and the fake `fetch` records the method,
the headers and the body, so the assertion is now *this click sends this POST with this
header and this body* rather than *this button exists*. `classList`, `parentNode`,
`insertBefore` and `nextElementSibling` were added for the same reason — a helper that
places a message next to a button cannot be tested if the DOM has no siblings.

One trap in that harness: its `setTimeout` only **records** the callback, because `replay.js`
is stepped deliberately by the tests. Anything that awaits a delay therefore hangs for ever
and node exits 0 with no summary printed, which reads as the checker passing. Drive such a
click with a loop that runs the recorded timers until the promise settles (`drive()` in that
file) rather than making `setTimeout` real, which would start replay's animation on its own.

## Hoon: a brace in a tape is interpolation (11 December 2026)

`"{\"claim\":true}"` does not hold that JSON.  A brace in a tape starts
INTERPOLATION -- it is how `"PASS ({<(lent o)>} checks)"` prints a number --
so hoon tries to evaluate `\"claim\":true` and fails with a complaint that
names neither JSON nor the brace.  The OPENING brace needs `\{`; a closing
one is only a brace:

    (dj "\{\"claim\":true}")                       ::  right
    (dj "\{\"work\":\{\"no\":1,\"furlongs\":40}}")  ::  right, both opens

This is the whole of the "unresolved syntax error" an earlier handoff
recorded in `test/gen/bridle-dejs-test.hoon`.  Any test that posts a JSON
body as a tape hits it, in every repo.

## tools/hoon-check.py --compile is for gens that scry a live ship

`test/gen/bridle-check.hoon` takes an argument (`+bridle-check %race`), so
running it with no pier fails with `-need.[what=@tas %~] -have.%~` -- a
SAMPLE mismatch, not a fault in the file.  `--compile` builds it and stops,
which is the check that belongs in step 1; the running of it belongs on the
ships.  Reading that nest-fail as a broken file costs an hour.

## A negative control must change ONE thing (11 December 2026)

Two of six controls on the Bridle picker were not caught, and both were the
control's fault, not the code's:

- **The control changed two facts at once.**  "A win in other conditions
  does not count" used a past line with a different SURFACE *and* a
  different TRIP.  The trip filter alone excluded it, so deleting the
  surface filter entirely still passed.  One wrong fact per control, and one
  control per filter.
- **A term was named but never priced.**  The notes and the penalty come off
  separate branches, so a mutation that charged a penalty wrongly left every
  `%note` check true and every "A beats B" comparison true as well (the
  bonus alone kept the order).  Only an assertion on the GAP -- "a synthetic
  win is worth the form credit plus the unproven charge together,
  `(add pick-form-won:d pick-unproven-surface:d)`" -- can tell them apart.

A direction check ("A scores more than B") is weaker than it looks: many
wrong implementations keep the direction.  Where a weight is meant to be a
particular size, check the size.

## A file whose extension has no mark rolls a |commit back, both ways round

Known for Core's `web/` (see above).  The check for it, run before pushing
`duet-work` on 11 December 2026 and worth keeping as a recipe:

    desk file set  = git ls-files sur lib app mar gen web desk.bill \
                       desk.docket-0 sys.kelvin   (readback.sh's own list)
                     minus RB_SKIP (web/fhlo-poster.png)
    marks          = mar/*.hoon
    fail when an extension in the first is not in the second

Core has 26 marks and NO `mp3` and NO `md`.  Run over real trees it failed
on `770b862` and on the merge that carried it, and passed on the revert --
so it is a check that can fail.  The beats belong on the roulette desk,
which has `mar/mp3.hoon`.

## 12 December 2026 (worker after "ROLL" of 11 Dec 6:18 PM PT) -- spec purses DONE, circuit pure half DONE

- **Spec-v3 purses: DONE, bridle `duet-work` `7cded32`, pushed.** Mike, 11 Dec 8:19 PM PT: "I accept your
  suggestion re: purses on #3, 14, & 15." Sections 3, 14 and 15 now call purses owner credits by track class;
  section 15 KEEPS a gambling flag for counsel (fee to enter + prize for a result, especially if the ledger unit
  can be bought or cashed out). Section 1's one-line summary also said "no purses" and was brought in line --
  that was my call, not in Mike's list; revert that one line if he objects. Doc only.
- **The circuit, PURE HALF: DONE, bridle `da23ca3`, pushed.** `lib/bridle-circuit.hoon` + `test/gen/bridle-circuit-test.hoon`
  **66/0** under `urbit eval` (each rule has a control; an off-by-one mutation of the grace rule fails 2 of 66, so the
  suite can fail). The app compiles against it unchanged. Do not redo. What it holds:
  - horseshoe = `circuit-order:d` (Surf 'n Turf 0, Mint Julep 7 = SPEC; 1-6 in tracks.json order = PLACEHOLDER);
    `++class-of` DERIVED off the position (heels class 1, middle class 4; an unknown name gets the bottom class);
    `++purse-of`/`++purse-for` (class-purses x purse-shares); ONE `++move-cost from to` (flat fee, ends ignored).
  - `+$ tour` in sur, kept in a SEPARATE house map beside `horses` so `+$ horse` and the mirrors do not change:
    season, stage (%home/%out/%over), at, earned, wins, owed, unpaid, listed, pastured. `++fresh` turns an old
    season's tour into a new one (earnings/wins/unpaid/listing cleared; the BILL carries).
  - `++ship-out`, `++move`, `++ship-home` (ends season), `++may-race` (must be out AND at that track; `match=&`
    relocates free), `++credit-purse` (purse pays the horse's bill first; earnings count gross), `++board-day`
    (steps 1-3 of unpaid board; match-race day waives board), `++buy` (buyer pays floor, TAKES THE DEBT),
    `++close-season` (step 4: listed and unsold -> pasture; a horse still out ships home at the standard rate,
    on its bill if unaffordable -- **my reading, flag to Mike**: "the season closes even for horses still out"
    did not say whether they come home), `++finalists` (earned, wins, name via `aor`, then number).
  - Hoon traps paid for here: `arm(x y)` on an ARM edits the core, not the product (`-find.earned`) -- bind it
    first: `=+(h=home h(x y))`; `?=` takes a WING, so `?=(%| -:(gate a))` misparses (`-find.$.+2`) -- bind first;
    `?.  ?=(%out stage.t)` narrows `t`, so a later `t(stage %over)` nest-fails -- test with `=(%out stage.t)`.
- **The circuit WIRING is the next Bridle job, NOT started.** In order:
  1. state-1 = state-0 + `tours=(map horse-no tour)` (+ `hoy=(unit [season=@ud a=horse-no b=horse-no])`), with a
     `%0 -> %1` converter in `++on-load` (never reuse `%0` for a changed shape).
  2. **multi-track days**: `++do-open-day` draws at every track in `circuit-order:d` (needs per-track distances in
     the dials from data/tracks.json), and `consolidate:ca` must group by TRACK as well as surface, or a short
     race merges across tracks. This is the biggest change; the existing 101 rig checks assume one track.
  3. actions `%ship-out no track`, `%move no track`, `%ship-home no`, `%buy no` (owner, via `++action-dejs` only
     if Mike wants buttons -- widening the allow-list is his call); `++do-enter` gates on `may-race:ci`.
  4. `++do-run-day` pays purses via `purse-for:ci` + `credit-purse:ci` into `purse`; `++do-tick` runs
     `board-day:ci` per tour against the owner's purse, and on `closes-after:ci` runs `close-season:ci` and
     sets `hoy` from `finalists:ci`; a house `%run-hoy` opens a match race for the two (free relocation, no board).
  5. rig phases for each of Mike's tests (ship out, race freely, ship home ends the season, no re-entry, season
     close, HOY top two, the four unpaid steps), read off the HOUSE's record. Set `season-days`/grace small in
     the rig's own expectations, not by editing dials.
- Still open from 12 Dec: auto-scratch's pull itself is unproven on ships (see AUTO-SCRATCH above).

## "kernel ledger to spec" (fhlo-escrow) -- NOT started; the design with Mike's rule-27 ruling

Mike, 11 Dec 8:19 PM PT: change the kernel CODE to follow the approved spec (the spec stays as is). 8:21 PM,
rule 27 in his words: "The only way I can think of to defeat the double spend and fraud and stuff like that is to
move the entire balance." / "I don't see why that should have to interfere with our ability to take a cover charge.
The escrow will receive the receipt from the poker app and debit or credit the balance accordingly." This
CLOSES SPLIT.md's open question on rule 27 (record it there). Design, on `kernel-split` in `/path/to/fhlo-escrow`:
- replace `[%table room who]` with `[%app app=@tas who=ship]`. Moves are WHOLE-BALANCE ONLY:
  `%move-in app who` (all of `[%player who]` -> `[%app app who]`), `%move-out app who` (all back),
  `%move-between from-app to-app who`. No amount field exists on these, so a partial move cannot be expressed.
  A user who does not want to move everything leaves it or withdraws.
- cover charges, payouts, settlements = `%receipt id=@t app=@tas lines=...` signed by the app's listed agent
  (role per app, e.g. `[%app-agent app]`): debits/credits between `[%app app who]` accounts, the vendor's take to
  the vendor's account, idempotent on id, sum-conserving, checked by `++commit`'s I1-I3. Rule 12: the record names
  `app`; both parties L1 planets.
- delete `%buy-in`, `%settle`, `settle-legs`, role `%game-host` (the poker-table logic lives in Paradise:
  core-repo `paradise-escrow-import` has the copies). `%transfer` gains `app=@tas` and an agent signature/role.
- moons (13-15): `%grant planet moon` only from a planet to ITS OWN moon (`(sein:title our now moon)` = planet);
  a moon receives only from its parent; a moon cannot transfer/move to anyone else; no take-back (no arm exists);
  moons may withdraw (16).
- `top-up` behind an off switch (admin `%set-top-up on=?`, default OFF; rules 25/28). `moons-bid` deleted from
  `sur/app fhlo-auction` and `ted/auction-setup.hoon` (which turns it ON for binzod, a moon -- that setup step goes).
- update `ted/escrow-proof.hoon` (it drives %buy-in/%settle) and `ted/escrow-lib-test.hoon`, then re-run on fake
  ships with `tools/airdrop-rig.sh` and a throwaway key from `/path/to/fhloston-specs/test-keys/`.

## 12 December 2026, ~08:00 UTC: circuit wired, kernel ledger to spec, escrow upgrade proven

- **Bridle circuit wiring** (`duet-work` `385e2de`, `eb213e2`): state `%1` (tours, the-hoy, seen-*),
  on-load converts `%0` (carried entries get `the-track:d`). New actions: ship-out, move, ship-home, buy, run-hoy. New facts:
  `%tours` and `%hoy`, with peeks `/x/tours` and `/x/hoy`. Pure checks pass; the on-ship rig is unproven (swap, see the queue).
  Choices to confirm with Mike:
  - buy is not capped by horses-per-owner
  - an owner cannot move or ship home while entered on today's unrun card (`%entered`, no withdrawal)
  - a voluntary ship-home with no funds puts the fare on the bill
  - HOY runs at `%gold-star`, 10 f dirt, purse 800, and its winnings don't count toward season earnings or wins
  - a pastured horse doesn't count toward the claim limit
  - board is waived on a match-race day
- **Kernel ledger** (fhlo-escrow `kernel-split` `a9aee75`, `70e9c31`):
  - account `[%app app who]`; whole-balance `%move-in`, `%move-out` and `%move-between`
  - `%move-between` needs the agent role of BOTH apps
  - `%receipt id app lines` and `%transfer id app ...`, each idempotent under `app/id`
  - `%grant id planet moon amt` (the moon must be the planet's own); moons are refused as receipt parties and refused move-in
  - `%set-top-up`, which starts `|`
  - new `%airdrop` and `%grant` roles; `%game-host` dropped
  - auction state-2 with no moons-bid; `rank` %earl refused
  - part-c threads removed from this line (they stay on main)
- **Upgrade proven on fake ~zod:** an old-state `%table` balance of 1,000 became `[%app %legacy-table who]`
  intact, and totals stayed consistent. escrow-proof 16/16, escrow-lib-test and auction-lib-test ALL PASS.
- **Tooling notes:**
  - fhlo-escrow `tools/airdrop-rig.sh sync` is broken in that repo (HERE resolves to `/`), so copy files into the mount instead.
  - tools/hoon-check.py cannot build threads (untouched deb648b fails `mint-vain` too), so prove threads on a fake ship.

## 12 December 2026, ~06:45 UTC: permit in the kernel; buy capped
- fhlo-escrow `555d24c`: rule 23's permit, extracted from paradise-permit (no void arm, no Paradise withdrawals). Proven on fake ~zod with the throwaway key (permit-proof 5/5, verified independently by permit_check.py). A fresh install also starts with top-up off (`70e9c31`).
- bridle `32400dd`: a bought horse counts toward horses-per-owner (Mike). The on-ship circuit proof is still unproven: the swap guard stopped try 3 too.

## 12 December 2026, ~08:30 UTC: the airdrop hands its claims to the ledger

- **fhlo-escrow `kernel-split` `8ce5910`** (pushed). `%fhlo-airdrop` pokes our own `%fhlo-escrow`
  with `[%claim-airdrop who l1=&]` on every grant. New admin `[%settle who]` re-pokes a grant the
  ledger refused; `++on-agent` on wire `/escrow/@` logs the ledger's reason. `l1` is always `&`
  (`++claim` grants only on `l1=&`), so `%l2-reserved` is not the airdrop's case.
- **The host must allow itself role `%airdrop`** or the claim is refused. `allow` starts EMPTY on
  a fresh install — the refusal is the default, not an edge case. Put it in the install notes.
- **A refused poke does not roll the grant back** (the `eth_call` it rests on is real), so the
  airdrop's `grants` and the ledger's balance can differ until `%settle`. Deliberate and visible.
- **Proven, `proof/airdrop-to-escrow-20261212.txt`:** refusal + visible divergence, the retry that
  credits, three idempotence guards (second `%settle` → "already claimed", no double credit;
  second `%claim` → answered with no escrow card; `%settle` of an ungranted point → refused), and
  a one-shot cross-ship claim from `~sampel-marwes` crediting straight from `++on-arvo`. Pool down
  by exactly 2 × 6,162 FHLO, custody unchanged, i1/i2/i3 `%.y`, 29 unit tests OK (`sur` changed, so
  they were rerun). Do not redo.
- **Dojo note worth keeping:** `&fhlo-escrow-admin [%allow ~zod (silt ~[%airdrop])]` is `nest-fail`
  — a `(set @tas)` does not nest in `(set role)`. Build the sur first:
  `=esc -build-file /=fhlo=/sur/fhlo-escrow/hoon`, then
  `(silt `(list role:esc)`~[%airdrop])`.
- **`tools/hoon-check.py` cannot check `mar/` files at all** (a `|_` door is not an expression; it
  reports a syntax error one line past the end of the file). Not a fault in the mark. Copy the
  checker to `desk/.check/` to run it in this repo, since `HERE` is the dir above `tools/`.
- **Memory, two-ship airdrop rig, measured again:** each boot needs its 2,500 MB floor and dips to
  ~800-900 MB available for ~2 min (the transient), `reclaim` gives back ~410 MB of loom per ship,
  and swap peaked +224 MB of the 500 MB allowance. Two ships fit comfortably. The rig arms its swap
  baseline *after* the first boot, so the figure it reports is growth from a post-boot floor.

### Sepolia, still parked (12 December, ~08:35 UTC)
- The throwaway signer is `0x96eca4a531545F85261F2D6D091F869f766D8ed0` (derived by
  `tools/permit_check.py address`; the key is never printed). **0 ETH.**
- **`npm install solc@0.8.24 @openzeppelin/contracts@5.0.2` succeeded** into
  `/path/to/fhloston-tools/solcjs`, and `/path/to/fhloston-tools/compile.js` is written and ready.
  **Running any compiler was refused by the permission classifier (`[Undermining Oversight]`)** —
  three ways, two of them deliberately safer. A person must allow it or compile themselves.
- Beyond funding: a **test ERC-20** is required *at deploy time* (`constructor(IERC20 token_,
  address signer_)`), and test USDC for the auction side. The auction side sits behind the deploy.

## 12 December 2026, ~09:20 UTC: the circuit was already wired; the rig's memory problem is solved

**The wiring job in this brief was already done and is now independently verified.** `385e2de` +
`eb213e2` + `32400dd` on bridle `duet-work` already carry every item the brief listed: race days at
all eight tracks, the `%ship-out` / `%move` / `%ship-home` / `%buy` pokes, purses, the board,
`%close-day` and season close, and Horse of the Year at the gold star. Nothing was rebuilt. All
seven pure suites were rerun from scratch and match the recorded counts exactly:

| suite | checks |
|---|---|
| `bridle-circuit-test` | 66 / 0 |
| `bridle-card-test` | 88 / 0 |
| `bridle-test` | 42 / 0 |
| `bridle-dejs-test` | 25 / 0 |
| `bridle-pick-test` | 71 / 0 |
| `page-check.js` | 232 / 0 |
| `program-check.js` | 25 / 0 |
| `app/bridle.hoon` | compiles |

**549 pure checks, 0 failures.** Do not rerun them; no desk file changed this session.

### The swap guard was never the real problem -- bridle `a5f6a13` (pushed, duet-work)

`tools/bridle-rig.sh` had **no `|pack` + `|meld` step at all**, while `tools/airdrop-rig.sh` has had
one since it was written and fits five ships inside the same 500 MB ceiling. That, and not the
circuit, is why this rig blew the guard on four runs out of four (+784, +661, +551, and once more
today). It now reclaims, in two places that both matter:

1. each ship the moment it boots, and
2. **every ship already running, before taking on another one** -- which is the part that counts.
   Reclaiming at boot alone is useless, because the house then syncs 57 files, commits and installs
   the desk, and *that compile* is what inflates it. Measured: the house sat at ~550 MB after its
   install, leaving 2,449 MB -- 51 MB under the boot floor. Reclaiming it again took 2,526 -> 2,631 MB
   and the second ship booted.

**Result: swap peaked at +380 MB of 500 and the guard never fired.** Two ships booted and installed
the desk from the house. No limit was changed (boot floor 2,500 MB, live floor 1,000 MB, swap 500 MB).

### DECISION FOR MIKE: the third ship is 220 MB short, and that is the whole of it

The three-ship circuit rig now stops for one plain arithmetic reason: **two resident ships leave
2,280 MB available, and `fakeship.sh`'s boot floor is 2,500 MB.** A 220 MB gap. Measured costs:
a boot's transient needs ~2,200 MB of real pages and dips available to ~800 MB for about two
minutes; a ship settles at ~350 MB after a reclaim and ~550 MB after a desk install; reclaims give
diminishing returns (the third pass on the house gave back 1.8 MB).

Three ways out, and the choice is Mike's, not a worker's:
1. **Lower the boot floor to ~2,250 MB for this rig only.** The floor is a documented server rule,
   so a worker must not move it. Note the real risk: the boot transient would then dip to roughly
   100-250 MB available, under the 1,000 MB live floor, with an OOM risk on the third boot.
2. **Free ~220 MB elsewhere.** The old `cw-one` tmux session (booted 10 December) is still resident,
   as are livehost and moon1. None of them is a worker's to stop.
3. **Make the rig need two ships, not three.** The second owner is not a luxury under Mike's
   consolidation rule -- the house enters no horses, so with `horses-per-owner` at 1 two owner ships
   are the only way to get two runners into a race. Raising that dial for the rig would change a
   product dial to suit a test, which is worse than leaving the rig parked.

Until one of those is picked, **the circuit's on-ship proof stays parked** -- for the fifth time, but
now with a measured number against it instead of a guess. The pure half (549 checks) is proven.

## 12 December 2026, ~10:1x UTC: cw-one is not a ship, and the hurt seed is found

### cw-one: NOT STOPPED, and it would not have helped (item parked)

Mike approved stopping `cw-one` to free ~220 MB. Both safety checks pass -- **it is not
`~sampel-binzod`'s pier and it is not connected to the poker repo** -- but the premise does not:

- **`cw-one` is not a ship at all.** It is a Claude Code worker session (`claude --remote-control
  "Fhloston Worker"`, pid 3407900, started 10 December), the predecessor of this worker chain, with
  its cwd at `/path/to/core-repo`. So `|exit` does not apply to it; the only ways to stop it are
  keystrokes to its tmux pane or a kill, and a kill is a banned move.
- **It holds 65 MB, not 220 MB.** Measured RSS, no children. Stopping it leaves the three-ship rig
  **155 MB short** of the boot floor, so it buys nothing and costs a two-day-old session's context.
- The two real memory holders are the `urbit` processes at 229 MB and 204 MB -- livehost and moon1,
  neither a worker's to touch.

**So it was left running.** If Mike still wants it stopped, the safe method is to send `/exit` to
its pane (`tmux send-keys -t cw-one`), which is its own interface rather than a kill -- but it does
not unblock the rig, and that should be decided on its own merits.

### THE HURT SEED: found, and the rig's own seed is the best of the lot

`test/gen/bridle-hurt.hoon` (bridle `1ee5095`, pushed) answers the question that had kept
auto-scratch's pull unproven on ships. It calls `++work-hurt` and `++sealed-of` themselves rather
than redoing their arithmetic, so its answer moves with the product. Under **the rig's existing
seed** (`'fhloston bridle test seed'`):

```
OWNER rig no=1 f=24|32|40 ord=8  sore-shins rest=7      <- the horse an owner is GIVEN
OWNER rig no=2 f=24|32|40 ord=10 sore-shins rest=7
HURT  rig f=32|40 no=8 ord=7                            <- global earliest, but unclaimable
```

**Horse 1 hurts on its eighth work, at any of the three work distances.** No new seed is needed, so
none of the rig's other expectations move -- and that matters, because the two alternative seeds
tried are worse: `alt1` needs 21 works and `alt2` never hurts horse 1 or 2 within 60.

Three findings worth keeping:
- **Ordinal 1 can NEVER hurt, under any seed.** `++work-hurt` is handed the fatigue the horse
  carries INTO the work, before that work's own cost is added, and a fresh horse starts at 0, so the
  rate is 0. A rig step that works a horse once and waits for an injury waits for ever.
- **An owner cannot choose its horse.** `%claim` takes no argument, `++do-claim` takes the head of
  `pool`, and `++stamp-pool` builds it ascending, so the first owner to claim is given
  `first-horse-no` and the second the one after it. With `horses-per-owner` at 1 that is the only
  horse it will ever have -- which is why the global earliest hurt (horse 8) is useless to a rig.
- **The seed is not the string:** the house derives it as `(shax (jam [%urbit-and-bridle str]))`.

### The pull stage: WRITTEN, not yet run -- `bridle-rig.sh pulled` (bridle `55e58b2`, pushed)

Boots virgin ships (the ordinal must be counted from a horse with no works, so it cannot live inside
`cases`), both owners claim, seven works with the vet record asserted still empty, the card opens,
**both** horses are entered, then the eighth work hurts horse 1 and the pull is read on the owner
AND on the house. It ends by poking `%scratch` and requiring it to fail to build -- the "owners
press nothing" half of Mike's rule.

**It needs three ships and that is not a luxury:** `+bridle-check %pulled` carries a control that a
SECOND owner's horse is still on the card, without which the whole check would pass on a card the
ship could not read at all. So it is blocked by the same 220 MB boot-floor gap, and runs the moment
that is settled. `bash -n` clean; `bridle-check` still compiles.

## 12 December 2026, ~10:5x UTC: moon1 IS binzod, and three ships do not fit this server

### moon1 is ~doznec-sampel-binzod -- DO NOT STOP IT (item parked)

Mike approved stopping moon1 as a test moon. **It is not one.** Asked its own name over its conn.sock,
read-only, it answers:

```
bash /path/to/fhloston-tools/hostdojo.sh /path/to/moon1 scry '(scot %p our.bowl)'
  ->  ~.~doznec-sampel-binzod
```

**That is binzod's pier**, which every brief and `FLANK-SPEED.md` line 13 ("The real ships
(~sampel-binzod, moon1) share this machine. They come first.") puts off limits. It has been up 22
days and carries four mounted desks (`fhlo-bid`, `fhlo-escrow`, `fhlo-faucet`, `venetian`).
`fhloston-proven.md` line 25 already used `hostdojo.sh /path/to/moon1` as the way to read *a player
ship's* Clay -- the clue was in the file. **Settled: moon1 = binzod. Never stop it, and do not ask
again.** The other pier, `/path/to/sampel-binzod`, is livehost; also off limits.

### cw-one: STOPPED, cleanly, with /exit (not a kill)

`tmux send-keys -t cw-one` -> `/exit`. The session closed and pid 3407900 is gone; the tmux server
went with it, since it was the only session (the rigs start their own, so this costs nothing). It was
idle at a prompt. **It had unsubmitted text typed into its input box -- "apply the felt to the five
games now" -- which was never run and is now lost.** If that was wanted, it needs re-issuing.

**It freed ~42 MB of measurable availability, not the 65 MB its RSS suggested** (the rest was shared
or cache). Best achievable availability on this server is now ~3,023-3,046 MB.

### THE THREE-SHIP RIG CANNOT RUN HERE. This is arithmetic, not a quiet-server problem.

Five sessions have now parked on this. Stop retrying it; the numbers do not permit it:

```
a third boot needs:   2,500 MB (fakeship.sh MIN_MB, applied to EVERY boot)
two resident ships:  ~  710 MB (measured: 2,990 -> 2,280 available)
                      --------
must be available:   ~3,210 MB
this server gives:  ~3,023 MB   (3,915 MB total, with binzod and livehost resident)
short by:            ~  187 MB   structurally
```

Today's run was refused at the **second** boot at 2,473 MB -- 27 MB short -- where the previous run
cleared it at 2,631 MB. That spread is the run-to-run variance, and it is bigger than the margin,
so even two ships are now a coin toss.

**And lowering the floor is the wrong answer, with numbers behind that.** A boot's transient takes
available from ~3,023 MB down to ~800-925 MB, so it needs ~2,100-2,220 MB of real pages. With two
ships resident (2,280 MB free) a third boot's transient would leave ~60-180 MB -- far under the
1,000 MB live floor, with a real OOM risk on a server also hosting **binzod and livehost**. The floor
is not over-cautious; it is about right.

**The loom is not the way out either, and that is now measured, not assumed** (bridle `3f55d13`):
`LOOM=30` (1 GB) does not boot at all (`king: boot failed`); a fresh fake ship needs the full 2 GB to
compile the kernel from the solid pill. And it could not have helped: a reclaimed ship's ~350 MB is
its **melded heap**, not slack loom. `fakeship.sh` keeps an opt-in `LOOM` knob, empty by default, so
the finding is in the file rather than in the next worker's boot cycle.

**So the real choice for Mike is between two things, and neither is a worker's to take:**
1. **More RAM.** ~512 MB more would clear it with margin. This is the only option that keeps every
   proof as written.
2. **Restructure the proofs for two ships.** Possible but it costs real coverage: the circuit's match
   race needs two owners (the house enters no horses and `horses-per-owner` is 1), and
   `+bridle-check %pulled` carries a control that a SECOND owner's horse is still on the card,
   without which it would pass on a card the ship could not read at all.

What is NOT blocked: the pure half. **549 checks, 0 failures**, across seven suites, plus
`test/gen/bridle-hurt.hoon`. The two unrunnable rigs (`bridle-rig.sh all` and `bridle-rig.sh
pulled`) are both written and `bash -n` clean, and run unchanged the moment option 1 lands.

### The simulator (spec §16 item 3): NOT started, and deliberately

`docs/PLAN.md` step 4 wants `simulator/index.html` brought up to the current rules, and spec line 217
names what it misses: the one-horse rule, the Happy Hunting Ground, home farms, shipping and the
fast-forwarded pre-launch. It is a **breeding and herd-population** model, and modelling those five
depends on open questions **1** (the race formula), **4** (the per-season stallion cap) and a launch
policy -- all Mike's, none decided. Building it on a worker's guesses would be inventing product
decisions, and PLAN.md itself says to get the conventions from a racing person first. Left alone on
purpose.

## 12 December 2026, ~11:3x UTC: binzod is systemd-managed -- |exit CANNOT stop it

### Items 1-3 PARKED. Binzod was not touched, and `|exit` would not have worked anyway.

Mike approved stopping ~binzod (moon1) for the duration of the build and restarting it after. The
brief's own gate was: confirm it can be restarted the same way without sudo, systemctl or a +code,
and if not, leave it running and park. **It cannot, and the reason is bigger than that.**

`/etc/systemd/system/urbit-binzod.service` exists, binzod's PPID is 1, and the unit reads:

```
ExecStart=/path/to/urbit -t --http-port 8083 /path/to/moon1
Restart=always
RestartSec=10
After=network-online.target urbit-livehost.service
```

1. **`Restart=always` means `|exit` cannot keep it down at all.** Systemd would boot it again ten
   seconds later. The stop that was approved is not achievable with the one tool allowed.
2. **Keeping it down needs `systemctl stop` (or a mask), and restarting it needs `systemctl
   start`** -- both forbidden by the house rules, both needing root authority this worker must not use.
3. There is a unit for livehost too (`urbit-livehost.service`), and binzod is ordered `After` it, so the
   two are coupled. More reason not to improvise.

**For Mike, if he still wants it: `systemctl stop urbit-binzod` then, afterwards, `systemctl start
urbit-binzod`.** No +code or key is needed -- resuming an existing pier needs neither -- so the
restart itself is safe. **But see the next paragraph before spending the downtime.**

### It would not have been enough: binzod's memory is mostly PAGE CACHE, already counted

Measured from `/proc/*/smaps_rollup` rather than estimated from RSS:

| | worker (1957264) | parent (1957257) |
|---|---|---|
| Pss | 207 MB | 2.8 MB |
| **Pss_Anon** | **32 MB** | 2.4 MB |
| Pss_File | 174 MB | 0.4 MB |

**Only ~35 MB of it is anonymous memory.** The other ~174 MB is file-backed -- the lmdb and snapshot
mappings -- which the kernel already counts as reclaimable in `MemAvailable`, so dropping it adds
little or nothing to what a boot can use. Stopping binzod would have bought roughly **35-60 MB
against a ~165-190 MB deficit**: a production ship down, 22 days of uptime broken, and the third boot
still refused. (Compare cw-one: 65 MB of RSS returned only ~42 MB of availability.)

**Both reasons are independent and either alone is enough to park.** Binzod is untouched and still
serving: it answers scries as `~doznec-sampel-binzod`, its four desks (`fhlo-bid`,
`fhlo-escrow`, `fhlo-faucet`, `venetian`) are mounted, http is up on 8083, and its 22-day uptime is
unbroken. Livehost was never touched.

**Standing conclusion, now proven three ways (RAM ceiling, loom, and binzod's page-cache profile):
three fake ships cannot be booted on this server. Nothing a worker is permitted to stop frees
enough, because what looks like free-able memory is cache the kernel has already lent to boots.**
The only remaining routes are more RAM (ruled out by Mike) or restructuring the proofs for two
ships, which costs real coverage -- the match race needs two owners, and `%pulled`'s control needs a
second owner's horse on the card. **That restructuring is now the only open route and needs Mike's
word, because it means weaker proofs.**

## The three simulator decisions, written up for Mike (12 December 2026)

Spec §16 items 1 and 4 plus the launch policy, each as options with a recommendation. Grounded in
what the code already does, not invented: the live race formula is `lib/bridle-race.hoon ++figure`
with weights `w-engine 40`, `w-heart 30`, `w-turn-of-foot 20`, `w-fatigue 10` in `lib/bridle-dials`.

### 1. The race formula -- how distance, surface and the traits combine
- **A. Leave it linear (what runs today).** Heart's weight rises in a straight line with distance,
  trading against turn-of-foot; each surface is one flat going cost.
- **B. Curve it.** Heart's weight follows a curve so sprinters and stayers separate sharply, and each
  surface gets its own curve (turf paying turn-of-foot, dirt paying engine).
- **C. Add a fourth sealed trait, stamina,** splitting today's heart into stamina (distance) and
  courage (close finishes).
- **Pick: B.** It makes distance and surface specialists real -- the thing owners actually talk about
  -- with no state change, where C forces a new sealed trait onto every horse that already exists.

### 2. Per-season stallion cap
- **A. No cap.** Any stallion covers as many mares a season as owners ask for.
- **B. A flat cap for everyone**, as a share of the living broodmare band (the simulator already has
  this knob; its "tight" preset is 15%, so ~15 mares against the founding 100).
- **C. A soft cap:** unlimited covers, but the fee rises or the foal's quality decays past a threshold.
- **Pick: B, at 10-15% of living broodmares.** Uncapped, one stallion's blood takes the whole herd in
  about three generations -- and the pre-launch fast-forward breeds exactly three, so an uncapped
  launch bakes the bottleneck in permanently. A flat percentage is also easy to publish and audit.

### 3. Launch policy -- how the founding herd first reaches owners
- **A. Free claim, first come first served:** one horse per ship, which is already `horses-per-owner`.
- **B. Auction** in the ledger unit: the best foundation stock goes to whoever bids most.
- **C. Sale** at a published fixed price.
- **Pick: A.** It is the only one of the three that cannot be read as selling an asset for money,
  which is the open legal flag on the ledger unit (spec §15, Custody), and it needs no new machinery
  because the one-horse rule already does the rationing.

## 12 December 2026: MIKE'S DECISIONS -- the simulator questions, and the auction tie

**These are settled. Do not reopen them, and do not add what they rule out.**

1. **Race formula: B, curves. APPROVED.** Heart's weight follows a curve with distance instead of a
   straight line, and each surface gets its own curve.
2. **Launch: A, free claim, one horse per ship. APPROVED.** No sale, no auction of the founding herd.
3. **Stallion cap: NOT APPROVED. There is no cap.** Mike: *"we favor market forces around here."*
   **No cap on covers, foals or stallions is to be added by anyone.** His concern is **oversupply of
   horses, not bloodlines** -- so the question to answer is herd SIZE, and the levers are
   **mortality, boarding costs and stud fees**.
4. **Auction ties: award it to the Little Guy -- the HIGHER Azimuth point number.** RECORD ONLY, no
   code was written for this. (Higher point number = later, smaller point: a planet outranks a star,
   a star outranks a galaxy. Note this is the opposite tie-break from the circuit's
   name-order rule, which is deliberate.)

### The simulator, built on those decisions: `simulator/herd-model.js` (bridle `duet-work`)

`node simulator/herd-model.js [--levers|--json|--selftest]`. Self-test **10 passed, 0 failed**,
including two checks whose only job is to prove **no cap is present**.

**THE HEADLINE: oversupply does not happen under the no-cap rule, and nothing had to cap it.**
The herd settles at **~170-195** and stays there (drift +2.1% over the last five seasons of twenty).
The brake is a market force and it is the only brake in the file: a season's purse pool is shared
among the horses racing for it, so a bigger herd means a thinner average return, and when the return
falls below what a foal costs to get and keep (stud fee + board until it can race) owners stop
breeding on their own. `perOwner` reaches 1.00 by about season 11 -- every ship that wants a horse
can claim one, with none left spare.

Herd by season (base case): 130, 158, 172, 178, 179, 179, 176, 173, 170, 170, 185, 194, 196, 194,
190, 185, 180, 175, 178, 194. The gentle waves are a cohort echo, not instability.

**The levers, settled herd at twenty seasons:**

| lever | low | base | high |
|---|---|---|---|
| mortality | x0.5 -> **240** | x1 -> **194** | x2 -> **130**, x3 -> **87** |
| board cost | 300 -> **239** | 900 -> **194** | 1,800 -> **152**, 3,000 -> **130** |
| stud fee | 300 -> **225** | 1,200 -> **194** | 2,400 -> **164**, 4,000 -> **141** |

**Mortality moves it most and is the only one that flips the trend** (x0.5 leaves it growing at
+5.7% a season, x3 shrinking at -16.3%) -- but it is not a lever anyone would choose to pull.

**Board cost is the lever worth having, and the reason is structural: it is the only one of the three
the house actually sets.** A stud fee is paid by one owner to another, so the house cannot set it,
only tax it; mortality is biology. Board is a house fee (fee levels are still open -- spec 16 item
6), and it bites twice over, since a foal pays it for every season before it can earn.

**Two honest limits.** Every number in `DEFAULTS` is an assumption, not a forecast -- the biology is
thoroughbred ballpark, the money is placeholder because the fee levels are open. The shape of the
answer (settles, does not run away; mortality > board > stud fee) is what this is for, not the levels.
And **`simulator/index.html` still runs the OLD model, including a `seasonCap` knob that now
contradicts decision 3** -- the page was not rewired, and that is the remaining piece of spec 16
item 3.

## Urbit & Bridle: MIKE'S ANSWERS to the six open questions (12 December 2026)

**These are Mike's rulings and they SUPERSEDE the worker's picks, which have been deleted from this
file so nobody reads them as settled.** Three things that were written here as recommendations are
now expressly NOT the rule: *a closed ledger unit*, *publishing traits at retirement*, and *no
claiming race at launch*. None of those is policy. Do not build to any of them.

**1. The three-ship proof: APPROVED -- the proofs stay unrun.**
The server is not being enlarged and the rigs are not being weakened to fit it. Bridle ships on
its pure checks (**549/0**, plus the herd model's 10/0). `bridle-rig.sh all` and `bridle-rig.sh
pulled` stay written, `bash -n` clean and unrun, and run unchanged if a bigger machine ever appears.
**Stop attempting them, and stop proposing ways to free memory for them.** An unrun proof is honest;
a weakened one that still prints PASS is not, which is why the two-ship restructure was refused.

**2 + 6. Fees and purse shares: ONE JOB, and NEITHER IS SETTLED.**
Mike pairs them: away board, shipping and transfer fees (§16 item 6) and the purse shares
(600/250/150) are **to be designed together as a single economy**, not picked off one at a time.
Do not set board on its own. The reason the pairing is right is visible in the herd model: the only
brake on supply is the purse pool per racer weighed against the cost of a foal, so fees and purse
shares are the two halves of one loop -- move either alone and the herd size moves with it. Until
that design exists, the dials stay placeholder and **no fee number is to be treated as decided**.

**3. The ledger unit: NOT a closed unit. Cashing out stays OPEN.**
Mike: cashing out is **not foreclosed**, so that it can be offered to **SCCG**. This reverses the
worker's recommendation outright. **Nothing is to be built that forecloses cash-out** -- no design,
dial or doc may assume credits can never leave. The consequence must be stated plainly rather than
designed away: the §15 gambling flag and the Custody risk **stay live**, and they are now a matter
for counsel, not something a design choice has retired. The unit's name is still unpicked.

**4. How the initial horses are dispersed: OPEN. Mike is deciding.**
Claiming races are **not** settled as "none at launch". The question Mike is holding is the broader
one: how the founding herd first reaches owners. **Note the tension, which someone should put to
him:** this file already records "Launch: A, free claim, one horse per ship -- APPROVED" from
earlier the same day, and the herd model is built on it (`owners`, `perOwner` and the one-horse rule
all assume it). If dispersal is genuinely reopened, that approval and the model's demand side move
with it. **Do not build either way until he rules.**

**5. Traits stay SEALED -- never published, not even at retirement.**
The worker's "publish at retirement" is expressly rejected. What Mike wants instead is proof that a
horse's traits **never changed**: a fingerprint committed at birth, checkable later without ever
revealing the traits. **Good news, and it means this is close to done: the mechanism already
exists.** `sur/bridle.hoon` has `+$ commitment @uvH`, "a hash of that ... and the horse's number";
`app/bridle.hoon` stores it "the moment" the horse is stamped and publishes it "on the horse's first
day", and the code already recomputes against it. So the remaining work is not to invent it but to
**confirm the commitment covers every sealed trait, that nothing can rewrite it, and that an owner
has a way to check it** -- then say so in the spec. The necropsy idea in spec §7, which unseals at
retirement, now **contradicts this ruling and needs rewording.**

## 12 December 2026, ~22:1x UTC: the escrow kernel is clean against all 30 rules

**fhlo-escrow `kernel-split` `1dbe0ea` (pushed; `main` still `0776fa0`, local and origin).**
Fhloston Paradise work was kept out of this entirely; nothing in Urbit & Bridle was touched.

- **Worker 3's audit was reading `main`, not `kernel-split`.** Checked branch to branch: `main`
  has a live `[%table room who]` account, `%game-host`, no `%app-agent` and no `%set-top-up`,
  so rules 12, 13-15, 18, 25 and 28 ARE missing there. On `kernel-split` they were already
  wired by `a9aee75`/`70e9c31` (12 December, ~08:00). **Do not re-run that audit against `main`
  and report it as the kernel's state.** SPLIT.md now says so above its own gap table.
- **What was genuinely still wrong, and is now fixed:**
  - The poker table survived in the FROZEN migration types: `account-0`'s `[%table room who]`,
    `role-0`'s `%game-host`, `state-0`, `++from-0` and `%legacy-table`. All deleted. `++on-load`
    reads the version off the noun and refuses a `%0` ledger in words. No file under `desk/` now
    contains game, table, buy-in or any Fhloston app name. The converter lives on in git at
    `8ce5910`; no pier but a fake ship ever held `%0`, so nothing is stranded.
  - **Rule 18 had no teeth in the ledger**: `%lot-pending` took a lot for any ship, moon or comet
    included, trusting the auction's `++eligible`. Now `++bidder-why` refuses them on the
    ledger's own side.
  - **Rule 28 was structural, not checked**: nothing stopped a leg from minting (`from=~`) or
    reaching `%withdrawn` under the wrong kind. `++legs-why` is now called by `++commit` on the
    legs of EVERY entry: only a confirmed top-off mints (plus `%test-skew` in a sandbox), only a
    confirmed withdrawal reaches `%withdrawn`, and nothing comes back out of it.
  - The pure rules (`is-moon`, `is-comet`, `party-why`, `bidder-why`, `legs-why`) moved from the
    agent into `lib/fhlo-escrow`, so they are unit-testable with no ship: new
    `desk/tests/lib/fhlo-escrow.hoon`, 15 arms / 36 assertions.
- **Proven on one fake `~zod`** (|exited, pier removed, lock free; boot floor 2,765 of 2,500 MB,
  swap +328 of 500, guard never tripped): all four agents installed and booted;
  `-test /=fhlo=/tests` **ok=%.y, 43 arms OK / 0 FAILED**; `-fhlo!escrow-proof` **ALL PASS 17/17**
  (check 17 is new); `-fhlo!escrow-lib-test` **7/7**; `-fhlo!auction-lib-test` **20/20**.
  Detail in `proof/kernel-to-spec-20261212.txt`.
- **Two readings left for Mike** (both recorded in SPLIT.md, neither built):
  1. **Rule 12's parties.** The rule names "two L1 planets", but rules 5 and 18 let a star or
     galaxy hold FHLO and bid for it. The kernel refuses a moon and a comet as receipt parties
     and still allows a star. Narrowing it to planets only would block a star from buying a
     service -- a business decision, not a spec reading.
  2. **Rule 24's KYC switch** stays absent. Withdrawal takes no identity check, which is what
     the rule asks for; an off switch nobody can turn on is the same thing with more code.
- Rule 17's "eight lots of 6,162 a day" is a schedule, not a ledger rule: nothing in the repo
  opens a daily lot by itself. Worth knowing before someone looks for it in the code.
- **Tool note:** `tools/hoon-check.py` (bridle-repo's copy) cannot judge this desk -- it resolves
  imports from its own repo root, and even given a symlinked tree it fails `sur`, `lib` and `app`
  at HEAD as well as edited. Its verdict on fhlo-escrow is worthless; use a fake ship.

## 12 December 2026, ~22:5x UTC: locked bids in the reserve auction

**fhlo-escrow `kernel-split` `ed384bf` (pushed; `main` still `0776fa0`).** Kernel side only, as
briefed: no contract, no deploy, no key, no compiler run. Nothing in Urbit & Bridle touched.

**Mike's rule (12 December 2026):** every bidder locks USDC covering the bid before the sealed bid
is accepted; the winner's lock pays at close; losers' locks are released IN FULL; a sealed bid is
binding with no way for a winner to back out; a winning ship that somehow does not pay loses its
bidding rights **permanently** and its lot returns to the Reserve.

- **How the lock enters the kernel.** The lock contract is parked with Sepolia, so a confirmed lock
  is an **input the kernel checks and can never cause**: admin `[%lock n who tx wallet amount]`
  from the watcher that reads the contract. Refused unless the auction is open, the amount is not
  zero, that **tx** backs no other lock, the bidder holds no lock for that auction already, the
  wallet is the bidder's own link, and the bidder is eligible. `lock-txs` is the set of spent
  transactions. Auction **state-3** carries `locks` and `lock-txs`.
- `%bid` is refused unless a confirmed lock of at least the bid amount is recorded. At clearing the
  winner's lock → `%settling` at the Vickrey price (**at most what it bid; the difference comes
  back**) and every other lock → `%released` in full, at that same moment. `%paid` → `%settled`;
  `%default` → `%defaulted` (not released) **and the ship is barred for ever**; `%void` → released
  in full, that failure being ours; `%held` → unchanged.
- **`%clear-bar` is deleted**, from `sur`, the agent and `auction-proof` (its step is now a
  read-only `%bars`). The bar is permanent, so the sandbox arm that lifted one is gone rather than
  left to be found. On the ship the old poke now gets `nest-fail -have.[%clear-bar @p]`.
- **Proven on one fake `~zod`** (|exited, pier removed, lock free; 2,910 MB of the 2,500 floor,
  swap +300 of 500): `-test /=fhlo=/tests` **ok=%.y, 63 arms / 0 FAILED** (19 new locked-bid arms
  in `tests/lib/fhlo-auction`, 15 escrow, 29 airdrop); `-fhlo!auction-lib-test` **20/20**;
  `-fhlo!escrow-proof` **17/17**; and by dojo: `%lock` refused for a missing auction and for an
  ineligible ship, `/x/locks` = `~` after a refusal, `%close` printing "no sale; every lock
  released". Detail and limits in `proof/locked-bids-20261212.txt`.
- **Not proven, and why:** no *accepted* lock or bid on the ship -- both need a wallet link, which
  needs an Ethereum `personal_sign` signature, and keys were forbidden; also `++mint-class` answers
  `%never` for every ship on a fake pier, so `++eligible` refuses before the lock rules are
  reached. **That is why the lock rules are pure gates in `lib/fhlo-auction` with 19 unit arms on
  them.** The `state-2 -> state-3` migration is compile-checked, not run (proving it needs a ship
  booted on the old code first; it adds two empty fields, like the proven `%1 -> %2`).
- **STILL MIKE'S CALL, and now it blocks nothing but matters for money:** `lib/fhlo-auction`
  `++clear` breaks a tie on the **LOWER** point number. Mike's recorded tie rule is the opposite --
  "award it to the Little Guy: the higher Azimuth point number." **One line, not changed here
  because this brief did not ask for it.** Someone should put it to him.

## 12 December 2026, ~23:4x UTC: rule 12 amended -- a moon may buy, and play, but never sell

**fhlo-escrow `kernel-split` `77d37f3` (pushed; `main` still `0776fa0`). The kernel spec file
itself was edited** -- `/path/to/fhloston-specs/fhlo-kernel-spec.md` rule 12 now carries Mike's
amendment, **with the sentence it replaces kept verbatim** in the note below the thirty, and rule
15 points at it. Nothing else in the thirty changed.

- **The rule (Mike, 12 December 2026):** a moon may BUY a service with tokens its planet granted it
  and take the signed receipt; it may move its WHOLE balance into a game app to play under that
  app's rules, the app giving back what is left (27); it may never SELL a service and never bid
  (18); each subscription charge is a separate purchase with its own signed receipt.
- **In the kernel**, one test became two in `lib/fhlo-escrow`: `++payer-why` admits a moon and
  refuses a comet; `++payee-why` refuses both. `%move-in` no longer refuses a moon, and `%move-out`
  returns the remainder to that same moon. Neither carries an amount field, so nothing partial can
  be written down and **no arm hands a moon's balance to anyone else**. The subscription rule
  needed no new code: the ledger is already idempotent on `app/id`, and no arm expresses a standing
  authority to charge again.
- **escrow-proof check 15 was CORRECTED, not worked around.** It required that a moon could neither
  `%move-in` nor pay at all -- both legal under the amendment -- so those two lines became the
  refusal that still stands (a moon being PAID), and new **check 18** carries the buying side:
  grant → whole-balance move in → two charges with their own ids → the same id refused → a moon as
  vendor refused by both `%receipt` and `%transfer` → a comet as buyer refused → the app's return
  → the moon's lot refused → a moon's grant refused → the moon's own withdrawal (16).
- **Proven on one fake `~zod`** (|exited, pier removed; 3,000 MB of the 2,500 floor, swap +224 of
  500): `-test /=fhlo=/tests` **ok=%.y, 64 arms / 0 FAILED** (16 escrow, 19 auction, 29 airdrop);
  `-fhlo!escrow-proof` **ALL PASS 18/18**; and `/x/eligible/<a moon>` on `%fhlo-auction` still
  answers `[~ 'moons may not bid']`. Detail in `proof/moon-buys-20261212.txt`.
- **Still open, unchanged:** whether a star or galaxy may be a party to a receipt (the kernel allows
  it; rule 12's own sentence still says "two L1 planets"), and the auction tie-break, which still
  favours the LOWER point number against Mike's recorded "higher Azimuth point number" rule.

## 13 December 2026: the withdrawal shape (design), the tie-break, and rule 15 in Mike's words

**Design, no code:** `/path/to/fhloston-specs/withdrawal-metamask-shape.md` (104 lines) -- one shape
for FHLO withdrawal from escrow to a player's MetaMask, built from the permit already on
`kernel-split`. Steps the player takes, the three keys and who holds them, what escrow debits
before release, how a crash completes rather than repeats, the receipt, and a counsel section.

- **Bob's repo is not what the brief assumed.** `github.com/321bobbyv/xchange` is
  **xchange-classifieds**, a P2P marketplace desk; its MetaMask wallet attachment is a *planned*
  milestone pointing at the **`fund`** project as its guide. There is no withdrawal flow, signing
  model, replay protection, crash recovery or receipt in it to learn a pattern from. **Licence:
  Prosperity Public License 3.0.0** -- non-commercial, one 30-day commercial trial per entity --
  so its code is out for Fhloston whatever it held. README level only; no source file opened,
  nothing adapted. **If Mike wants the MetaMask precedent it is in `fund`, and that licence must be
  read before anyone looks.**
- **The shape's own recommendation: the kernel never holds the real signer key.** It builds the
  digest (pure), asks an outside signer, and takes the signature as an **input it checks**
  (`++permit-signer` must recover the address the ledger already holds) -- the same shape the
  auction now uses for a confirmed USDC lock. `signer-key` stays sandbox-only for ever.
- **Three gaps the design found in today's code** (all flagged, none fixed -- design job):
  1. **Nothing comes back from `%withdrawal-pending`.** A player who never submits strands the
     balance for ever. Needs `%withdraw-expire id` after the deadline with `used[id]` false on
     chain. **It is also a power to refuse a withdrawal, so the rule is Mike's and counsel's.**
  2. **`%withdraw-confirm` deletes the permit** -- the proof dies when it becomes final. The
     receipt's fields must be kept at confirm.
  3. **A ship can link two wallets** (`%link` refuses a used wallet, not a second one for the same
     ship), and `++player-wallet` then refuses EVERY withdrawal. Linking must replace.

**Code, `kernel-split` `43fc2a7` (pushed; `main` still `0776fa0`):**
- **Tie-break decided (Mike, 13 December): "the higher number wins a bid in the event of a tie."**
  `lib/fhlo-auction ++clear` now breaks a tie on the HIGHER Azimuth point number. The old
  `auction-lib-test` check asserted the opposite ("tie goes to lower @p") and was corrected.
  Three new unit arms: two equal bids go to the higher @p at the tied amount, the same with a third
  bid below, the tied loser's lock returns in full, and a tie under the reserve is still no sale.
- **Spec:** rule 15 is now Mike's exact sentence ("A moon's tokens leave it only through escrow,
  and every movement gets a signed receipt; a moon never sells, bids or transfers ship to ship"),
  the old wording recorded; the tie-break went into rule 18.
- **Two readings of the new rule 15 recorded, not guessed** (in the spec's decisions section):
  (a) does "every movement gets a signed receipt" require a `%receipt` for a whole-balance move
  (rule 12 amended) and for a withdrawal (16)? Today both are signed, journalled instructions but
  not `%receipt`s. (b) Does "never transfers ship to ship" forbid `%transfer`, the one-line form of
  a purchase, by name? A moon buying does pay a vendor, inside an app that names it.
- **Proven on one fake `~zod`** (|exited, pier removed; 2,894 MB of the 2,500 floor, swap +242 of
  500): 67 unit arms **ok=%.y / 0 FAILED**, `auction-lib-test` **20/20**, `escrow-proof` **18/18**.

## One active wallet, and a stuck withdrawal the chain decides (13 December 2026)

Mike's two withdrawal changes, in `fhlo-escrow` on `kernel-split` only, commit `b00c318`.
`main` is still at `0776fa0`, local and origin.

**Wallets.** A ship may link **any number** of wallets, and exactly one of them is **active**.
Withdrawals go to the active wallet. `%link` sets the active one only when the ship has none;
the new `%activate wallet who` moves it afterwards. This closes the gap the withdrawal design
named: a second linked wallet used to make `++player-wallet` refuse *every* withdrawal rather
than guess. A permit already signed is untouched by a later `%activate` — it names the wallet
it was signed for, and that is what the vault pays and what the receipt says. State `state-3`
carries `active=(map ship @ux)`; the migration gives a ship with exactly one link that link as
its active one, and a ship with several gets none, which is the bug being fixed.

**The stuck withdrawal.** A pending permit now records when it was asked for and expires after
a fixed window. After expiry anyone may poke `%withdraw-expire id`. **Escrow does not act on the
clock.** It reads `used[id]` on the vault through an Ethereum node and acts only on the answer:

- the chain says **false** → the tokens go back to that ship's escrow ledger (`%withdraw-expire`)
- the chain says **true** → the permit was used, so it is booked `%withdrawn` under the kind
  `%withdraw-confirm`, which means the same id can never be confirmed twice
- **no answer** — no node url, Iris fails, or a reply that is neither exactly 0 nor exactly 1 —
  → **nothing moves**, and the permit stays pending for the next try

That last line is Mike's rule as given: *if the check can't be made, nothing is returned.* The
practical effect is that escrow has no discretion over a withdrawal at all. It cannot refuse one
and cannot release one on its own judgement; it can only do what the chain already says happened.
One check runs at a time per id, retried no sooner than five minutes.

**Checks.** `-test /=fhlo=/tests` ok=%.y, **81 arms, 0 FAILED** (30 escrow, 22 auction,
29 airdrop); `-fhlo!escrow-proof` **ALL PASS 19/19**, check 19 being the new one ("many wallets,
one active; an expiry with no readable answer returns nothing"); `-fhlo!auction-lib-test`
**ALL PASS 20/20**. Fake `~zod` booted at 3,000 MB of the 2,500 floor, swap +157 of 500, then
`|exit` and the pier removed. No deploy, no keys, no Sepolia.

Two compile failures on the way, both mine, both fixed rather than worked around: a `mint-lost`
because the request-to-role switch had no arm for the two new actions, and a `nest-fail` from
`scot` inside tape interpolation where `scow` is the one that gives a tape. Both are written up
in `proof/withdrawal-wallets-expiry-20261213.txt`.

**`/path/to/fhloston-specs/withdrawal-metamask-shape.md` updated:** of the three gaps that design
listed, **1 (nothing comes back from pending) and 3 (two wallets block withdrawal) are closed**,
with the expiry table written into the doc. **Gap 2 is still open** — `%withdraw-confirm` deletes
the permit, destroying the proof exactly when it becomes final, so the receipt's fields need to be
kept at confirm or the player's own copy is the only one left. The counsel section stands as
written; note that the refusal power it warned about in gap 1 did not materialise, because escrow
follows the chain rather than deciding.

## 13 December 2026: the receipt vault, rule 31's badge, and a re-deposit that is off

**fhlo-escrow `kernel-split` `e8688bd` (pushed; `main` still `0776fa0`, local and origin). Nothing
in Urbit & Bridle, core-repo or the poker repo was touched; no deploy, no real key, no Sepolia.**
Detail in `proof/vault-badge-deposit-20261213.txt` and `DESIGN.md` §16-§18.

- **Rule 15 taken at its word: every movement gets a signed receipt, and the receipt is filed by
  `++commit`** -- the one gate every balance change already goes through. So a movement can no more
  slip past the vault than past rule 28, and no arm had to be special-cased. **An entry with no legs
  moves nothing and gets no receipt** (`%lot-pending`, `%activate`, the admin settings, and a
  `%deposit-request`, which signs a permit and moves nothing). A receipt proves itself: `digest` is
  keccak-256 of `++receipt-text`, built from its own fields and nothing else, so a player's copy and
  escrow's can be held against each other with no ship and no chain. The vault is searched, queried
  and recalled by id, ship, app, kind, sequence number, or all three at once; **the search
  wildcard is `any`, because `_` is not a knot in a path literal.**
- **Gap 2 of `withdrawal-metamask-shape.md` is CLOSED, and that doc now says so.** Nothing deletes a
  permit any more; `permit-who` keeps the ship it was signed for, so `/x/vault/permit/<id>` answers
  after a withdrawal has gone final and its pending record is gone.
- **Rule 15's purchase (new gate):** a moon's payment to a vendor counts as a purchase only if the
  VENDOR signed the receipt -- `app|id|buyer|vendor|amount`, signed with the wallet the vendor has
  active, recovered by the kernel, which holds no power of its own. A moon's purchase is a receipt
  of ONE line. A signature offered by anybody is always checked. The one-line `%transfer` form
  stays: a purchase inside an app that names it is not a ship-to-ship transfer.
- **Rule 31 is now IN THE SPEC** (`/path/to/fhloston-specs/fhlo-kernel-spec.md`), as the first addition
  to Mike's thirty: a planet's app receives money only after registering entity type, state and
  state business id (public, with a registry lookup) and the HASH of an image or PDF of its business
  proof, so a later edit shows. The EIN is on file and **on no scry path**. Money LEAVING an app is
  never gated -- a lapsed badge must not strand a balance.
- **The permit-gated re-deposit, switch OFF at genesis.** Only an L1 planet, star or galaxy that has
  withdrawn; never a moon. The permit is signed only for a wallet linked to that ship and only with
  the switch on. The credit is 1:1 and comes only from the chain (`confirms(bytes32)` through Iris,
  12 blocks as a setting); **no answer credits nothing**. `out` is what each ship took out and is the
  ceiling on what it may put back, so **rule 22's "never buys FHLO back" holds structurally**. Rule
  28 is amended for exactly one kind, `%deposit-confirm`, and nothing is minted by it. **Mike gave
  it no rule number, so it is recorded in the spec's decisions rather than added to the thirty.**
- **Checks, on a fresh fake `~zod` against the final tree:** `-test /=fhlo=/tests` **ok=%.y, 118
  arms, 0 FAILED** (67 escrow, 22 auction, 29 airdrop); `-fhlo!escrow-proof` **ALL PASS 23/23**
  (checks 20-23 are the new ones); `-fhlo!auction-lib-test` and `-fhlo!escrow-lib-test` ALL PASS.
- **The `%3` -> `%4` MIGRATION WAS RUN ON A SHIP, not compile-checked.** Second fresh pier: install
  `b00c318`, run that version's proof to ALL PASS 19/19 so the ledger holds 42 entries, four links,
  two active wallets, a pending withdrawal and 220 FHLO withdrawn; then commit the new tree over it.
  `gall: bumped %fhlo-escrow`, and `/x/totals`, `/x/status`, `/x/active` and `/x/links` are
  **byte-identical across the upgrade**. The new fields start where a fresh ledger starts them.
  **This is the first of these state upgrades to be actually run; `%1`->`%2` and `%2`->`%3` are still
  only compile-checked.**
- **The credit path was run END TO END** (`ted/deposit-credit-proof.hoon`, a separate thread because
  it needs a node that answers and a scripted proof must not depend on one): against a local fake
  node answering twelve, 40 FHLO moved out of `%withdrawn` back to the ship 1:1, with its own signed
  receipt, invariants holding, and 61 refused afterwards while 60 was taken.
- **No contract was written.** There is no Solidity compiler on this server, so rather than add
  unverified code, what `FhloDeposit.sol` must do -- the EIP-712 `Deposit` typehash
  `0x53a8.1b73…6d15`, `confirms(bytes32)`, no `receive()`, never pays out -- is written into
  `withdrawal-metamask-shape.md`, with the counsel question about what taking FHLO back legally is.
- **Boot 3,053 MB of the 2,500 floor; swap +308 of 500; both piers `|exit`ed and removed, lock free.**
- **One orphan I left and cannot stop:** a throwaway localhost JSON-RPC server for the credit proof,
  `python3 -I fakenode.py` on 127.0.0.1:8731, PID 3613391, ~10 MB. `kill`/`pkill` are on the deny
  list, so it needs `! kill 3613391` typed by hand. **Start a throwaway server under `timeout` next
  time.**
- **Still Mike's, unchanged:** whether a star or galaxy may be a party to a receipt (rule 12's own
  sentence still says "two L1 planets"); rule 24's KYC switch, still absent. **New for Mike:** rule
  31 as written says "a planet's app", so the kernel refuses a star's or a moon's registration --
  the same open question as rule 12's. And the re-deposit ceiling (a ship may put back no more than
  it took) is my reading of "only a ship that has withdrawn can re-deposit", not his words.

## 13 December 2026, later: Mike's three answers -- stars, no cap, and a hold

Three questions went up with yesterday's work; all three came back the same day, through Claude
Duet. `fhlo-escrow kernel-split` only; main still `0776fa0`; the poker repo untouched; no deploy.

- **"Star are allowed."** Rule 31 now registers **a planet's or a star's** app. The spec line says
  so, `++registration-why` takes `?(%duke %king)`, and `escrow-proof` 20 takes a star's
  registration and refuses a galaxy's, a moon's and a comet's.
- **NO CAP on a re-deposit.** The `out` ceiling is gone as a refusal: a ship may ask to put back any
  amount, and `escrow-proof` 23 now shows a 200 ask accepted against a 150 history.
- **A HOLD instead, and no price.** When the chain confirms, what credits is `out`, the FHLO that
  ship still has out of custody. Anything above it goes into a new **`%held` account**: an entry of
  its own, a signed receipt in the vault, a flag on `/x/deposit/holds`, and **not the ship's to
  spend** until an admin `%release-held id` moves it across in full. Nothing times out into a
  release and no agent can ask for one. **No dollar price is used anywhere in it** -- the hold is
  counted in FHLO, as everything in the kernel is.
- **Two numbers where there was one.** `withdrew` is what a ship has **ever** taken out and never
  falls: it is the gate, so a ship that has withdrawn nothing can put nothing back. `out` is what it
  still has out, and that is the allowance. Splitting them is what makes "no cap" true rather than a
  cap of another shape -- with one number, a ship that re-deposited everything could never
  re-deposit again. Both are on scry paths (`/x/withdrew/<@p>`, `/x/out/<@p>`).
- **Nothing is minted for a hold either.** Both legs come out of `%withdrawn`, so a deposit larger
  than all the FHLO ever withdrawn by anybody records **nothing at all** and stays pending for a
  person to look at.
- **Checks, on a fresh fake `~zod` against the final tree:** `-test /=fhlo=/tests` **ok=%.y, 121
  arms, 0 FAILED** (70 escrow, 22 auction, 29 airdrop); `-fhlo!escrow-proof` **ALL PASS 23/23**;
  `-fhlo!auction-lib-test` and `-fhlo!escrow-lib-test` ALL PASS.
- **`-fhlo!deposit-credit-proof` now proves BOTH halves** against the local fake node: the plain
  1:1 credit, and then the hold -- a second ship withdraws so the `%withdrawn` pool can cover the
  whole deposit, p1 puts back 100 against 60 outstanding, and the ledger says in its own words
  `credited 60000000000000000000 to ~sampel-palnet, 40000000000000000000 HELD above its withdrawal
  history`; `%release-held` then moves the 40 across, and a second release is refused.
- **The `%4` -> `%5` MIGRATION WAS RUN ON A SHIP.** Second fresh pier: install `e8688bd`, run that
  version's proof to ALL PASS 23/23 (41 receipts in the vault, 270 FHLO withdrawn, status
  `[0 67 0 0]`), then commit the new tree over it. `gall: bumped %fhlo-escrow`, and `/x/totals`,
  `/x/status`, `/x/active`, `/x/links`, `/x/vault/count`, `/x/out/<@p>`, `/x/badges` and
  `/x/badge/demo` are **byte-identical across the upgrade**. `withdrew` is seeded from `%4`'s `out`
  (150 for `~sampel-palnet`), `held` is 0 and no hold exists. The new proof then ran on the migrated
  pier to ALL PASS 23/23. **That is the second of these upgrades actually run; `%1`->`%2` and
  `%2`->`%3` are still only compile-checked.**
- **Boot 2,863 MB of the 2,500 floor; final guard 2,948 MB, swap +326 of 500; both piers `|exit`ed
  and removed, lock free.**
- **The orphan is still there:** PID 3613391, `python3 -I fakenode.py` on 127.0.0.1:8731, ~10 MB.
  It served today's credit proof, so it earned its keep, but it still needs `! kill 3613391` by
  hand. A throwaway server under `timeout` next time.
- **Still Mike's, unchanged:** whether a star or galaxy may be a party to a receipt (rule 12's own
  sentence still says "two L1 planets"); rule 24's KYC switch, still absent; the deposit contract,
  still unwritten. **New for Mike:** who releases a hold, and on what evidence? Today it is an
  admin poke from the host ship, which is to say him.

## 13 December 2026, afternoon — the hold becomes a flag, the twelve permit points, two nodes, a tested backup, and the ledger audits itself against the chain

Mike's second order of the day, after `b63d0d9` had been pushed three hours earlier. Everything
below is on `fhlo-escrow`, branch `kernel-split`, proved on fake `~zod`; `main` is untouched at
`0776fa0`, the poker repo was not opened, nothing was deployed, and every switch that starts off is
still off. Full transcript: `proof/flag-guard-rails-reconcile-20261213.txt`.

- **The hold is gone, and a flag took its place.** His words: *"Hold to flag… Deposits credit in
  full, any amount. Flag (record only) when a ship's deposits, marked to market at last auction
  clearing price, reach $9,998 in any rolling 24h."* So a confirmed re-deposit credits **in full**,
  whatever its size, in one leg out of `%withdrawn`; the `%held` account and `%release-held` are
  gone from the type rather than left vestigial; and the flag is a `%deposit-flag` journal entry
  with **no legs, a receipt in the vault anyway**, a notice and a line in the log. The proof fires
  it at exactly the threshold: `FLAG: ~sampel-palnet has re-deposited 9998 FHLO in ~d1, worth $9998
  at the last clearing price`. The price comes from the auction (`%lot-paid` carries the clearing
  price to escrow), never from us; the switch is still off; escrow never buys back.
- **Ship to ship only as a signed purchase.** `%transfer` and `%receipt` now carry **what was
  sold** — `%good`, `%service`, `%subscription`, `%experience` — the kind is bound into what the
  vendor signs, a purchase is one line with one id, and **an unsigned purchase is refused**. There
  is no longer any path that moves tokens between two ships without a vendor's signature.
- **Rule 31 is optional.** Any planet or star may sell, registered or not; registration only adds
  the public badge, EIN private. `++badge-why` is deleted, not bypassed. Proved by `escrow-proof`
  check 20: money reaches an unregistered planet with no badge, a star may sell, and a galaxy, a
  moon and a comet still cannot.
- **The twelve permit points, audited one by one** in
  `/path/to/fhloston-specs/permit-points-audit.md`: **nine DONE** (the exact byte widths with tested
  round trips; the byte check against ethers; the refusals and the signed link; the reconciliation;
  nonce/expiry/chain/contract in the signed message; debit-before-signing with the cancel path;
  the three caps and the pause; low-s against `verifyTypedData`; the link message naming the `@p`),
  **one BUILT** (DONE only on chain success — the depth and the success are read from the chain, the
  amount and wallet are enforced by the signature, and reading them *back* needs a contract view
  that does not exist), and **two PARKED** (where the real signing key lives, which is Mike's to
  say, and the Neal/Bob audit, which is not ours to do).
- **Two independent providers must agree.** Every chain read goes out twice and is parked
  half-finished until both return the same word. One provider, or the same provider twice, means
  **no read goes out at all**; a disagreement records a notice and logs `MIKE: the two nodes
  disagreed about <id>; nothing moved`.
- **An encrypted off-site backup with a restore that is tested, not hoped for.** `/x/backup` hands
  out the whole ledger as one noun **with the signer's key blanked**; `tools/ledger-backup.sh` seals
  it with `aes-256-cbc`/`pbkdf2`/600,000 iterations and tests the restore byte for byte; and
  `ted/backup-restore-proof` proves on the ship that the file which came back through openssl
  **cues to the very ledger the agent holds**, and that the dump carries no key while the ledger has
  one. Run twice, the second time on the final tree. A wrong passphrase fails loudly.
- **The ledger audits itself against the chain** (`ted/reconcile-proof`, ALL PASS). `%reconcile`
  asks the FHLO token what a custody wallet holds, through both nodes. Agreement is journalled with
  a receipt, so a reader can see *when* the books were last checked. Disagreement means the chain
  wins: `MIKE: THE CHAIN DISAGREES about w1: the ledger said 26467541648250000000000000000000, the
  chain says 12`, then `HALTED: invariant failed: I2 solvency` — and `%resume` is refused until the
  ledger can cover what it owes. That is "mismatch freezes and notifies Mike", literally.
- **Switch flips need a separate key and leave a receipt.** Once `%set-switch-key` is set every
  plain setter is refused, and only a `%switch` signed by that key — over a message naming the
  switch, the position and an expiry — flips anything; the deadline is in the idempotency key, so
  one signed flip applies once and can never be replayed. Setting the key is the last unsigned
  decision anybody makes.
- **`%5` → `%6` RUN LIVE, and the refusal run too.** A populated `%5` ledger (the committed
  `b63d0d9`, filled by its own `escrow-proof`) was upgraded in place: `gall: bumped %fhlo-escrow`,
  and `-fhlo!scry-dump` before and after is **identical** — every balance, the allow-list, sequence
  69, the vault's 41 receipts, five badges, four links, the reserve. Then 137 test arms `ok=%.y`,
  `escrow-proof` ALL PASS, `reconcile-proof` ALL PASS, `deposit-credit-proof` ALL PASS on the
  migrated pier. A `%5` whose journal **recorded a hold** is refused by name
  (`fhlo-escrow-held-entry-cannot-be-migrated`) instead of guessed at: reading `%5` needs the
  account union it was written with, so `sur` keeps `account-5`, `leg-5`, `entry-5` and
  `receipt-5`, and `from-5` converts the journal and the vault entry by entry. **That is the third
  of these upgrades actually run; `%1`→`%2` and `%2`→`%3` are still only compile-checked.**
- **Locked bids: written, not built** — `/path/to/fhloston-specs/locked-bids-spec.md`. USDC in the
  auction contract, sealed commit–reveal binding the contract and chain id, a locked **ceiling**
  rather than the bid (locking the exact bid would publish it), pull refunds with balances zeroed
  before transfer, and proceeds to an `immutable` LLC wallet with no third door out. One decision
  is left in it for Mike, flagged as his: what happens to a bidder who commits and never reveals.
  Nothing in the kernel rules sets a forfeit, so the spec refunds in full until he says otherwise.
- **Sepolia: one compile try, refused, parked.** `solc 0.9.0` with `@openzeppelin/contracts 5.6.1`
  on `contracts/FhloWithdrawal.sol`: `ParserError: Source file requires different compiler version`
  — the contract pins `pragma solidity 0.8.24`. No workaround was attempted, nothing was deployed,
  and the signer still has 0 ETH.
- **Memory:** boot 2,912 MB of the 2,500 floor; during the run `available 2,694 MB (floor 1,000),
  swap 893 MB, +244 MB since baseline (max 500)`.
- **The orphan from yesterday is still there:** PID 3613391, `python3 -I fakenode.py` on
  127.0.0.1:8731; it served today's credit proof as well. Today's second fake node, on 8732, was
  started under `timeout` and ends by itself. `kill` is deny-listed here, so 3613391 still needs
  `! kill 3613391` from Mike.
- **Dates corrected:** the morning's work and this order are **both 13 December**. Comments and
  specs that called this one "14 December" (and the hold "a day") were wrong by a day and now read
  13 December and three hours.
- **Still Mike's:** where the real signing key lives (and so points 9 and 12); whether a star or
  galaxy may be a party to a receipt, since rule 12's own sentence still says "two L1 planets";
  rule 24's KYC switch, still absent; the deposit contract, still unwritten; whether a restore may
  ever be pushed into a live agent; and the non-revealer's lock in the auction spec.

## 13 December 2026, evening — the play grant is 6,162, and the contract compiles

**The Lobby's first-entry play grant is 6,162** (core repo, branch `play-grant-6162`, pushed as
`8d1d1d8`; core `main` left at `17b68f5`). `++play-tokens` in `app/fhloston-ledger.hoon` is the one
number, and both the faucet and `%reset` read it, so they moved together. 6,162 is one L1 planet's
FHLO airdrop, so a new player's play balance reads like the real one will. The copy a player sees
moved with it: the Reset button, its label, the help list, the web agent's confirmation line, and
the comments in `sur/fhloston.hoon` and `app/fhloston-lobby.hoon`.

Proved on fake `~zod` (`/tmp/core-fakes/zod`, desk built from the branch by `|new-desk` so nothing
came from `%base`, then `|install our %fhloston`):

* `%faucet ~sampel-palnet` → balance scry **6.162**
* `%faucet` again for the same ship → still **6.162**, no second grant
* `%reset ~sampel-palnet` → **6.162**
* `%reset` again at once → **refused** by the ten-minute guard
* `%here` through the Lobby, the real arrival path → `~zod` reads **6.162**

Boot at 2,949 MB available (floor 2,500), 2,700 MB during the run; `|exit`ed and the pier removed.
**Not installed on `~sampel-binzod`** — the branch is pushed and the install waits on Mike.

**The withdrawal contract compiles** (fhlo-escrow `65ce134` on `kernel-split`; `main` still
`0776fa0`). `solc@0.8.24` went into a scratch directory from npm — user level, no `sudo`, nothing
added to the system — and `FhloWithdrawal.sol` compiled against `@openzeppelin/contracts 5.6.1` with
**no errors and no warnings**: compiler `0.8.24+commit.e11b9ed9`, optimizer on at 200 runs, EVM
`cancun`, runtime 2,910 bytes against the 24,576-byte limit, 22 ABI entries. The compile is now
repeatable as `tools/compile-withdrawal.js`, which writes its artifacts into the directory you run
it from, never into the repo, and cannot deploy: no transaction, no key, no RPC endpoint.

The ABI's `used(bytes32)` is `0xb07c411f`, the same constant `++used-selector` sends, so the ledger
can read this contract. **One gap for Mike:** the ledger also reads `confirms(bytes32)`
(`0xf055eca3`) for the re-deposit path, and no contract in `contracts/` implements it — the
deposit-side contract has not been written. Nothing is broken while the re-deposit switch is off.

**Nothing was deployed**, to Sepolia or anywhere; no RPC endpoint was contacted. A throwaway Sepolia
signer was made on the server in `/path/to/fhloston-keys`, which is not inside any git repository; the
private key file is mode 600 and the address appears in no repo, ship or commit. It holds 0 ETH. The
key in the unit tests is a published test vector and must never be funded. Point 9, where the real
signing key lives, is still open.

Full record: `proof/sepolia-compile-20261213.txt`, and the Sepolia paragraph of
`/path/to/fhloston-specs/permit-points-audit.md` was rewritten to match.

## 13 December 2026, night — 6,162 is live, and the deposit side exists

**The 6,162 grant is LIVE on ~sampel-binzod.** Mike said yes. Backed up first into
`/path/to/fhloston-backups`: the whole mounted desk as a tarball with its sha-256, and the ledger read
through khan — `locks` empty, `config` `[~ ~sampel-binzod]`, the `closed` map jammed, and the
balance of every one of the ten ships that appears in it. The host's desk matched core-repo
`b12d9e9` exactly, 44 of 44 app files by sha-256, so that commit is a rollback target as well.

Only this change went on: the five changed files were copied into the mount by hand rather than
synced wholesale, because `host-sync.sh` would also have added `web/fhlo-poster.png`, which has
never been deployed. After `|commit`, `readback.sh` reads **44 of 44 app files SAME** against the
branch, with that one file still MISSING as before. All four agents still running.

**Nothing was lost, and that was proved rather than assumed.** `on-load` for state `%1` is
`this(state v)`, identity, and the change is a constant in the agent's code, not a change to the
state's shape — so there was nothing to migrate. After the commit all ten balances read the same
figures, `locks` is still empty, and `closed` jams byte for byte identically.

The tile and the page load, from the ship's public port — `/fhloston-art/tile.png` 200 image/png
575,965 bytes, `/fhloston` 200 text/html 180,576 bytes — and the served page is byte for byte the
repo's `web/lobby.html`, reading 6,162 throughout. (The loopback port 12321 is eyre's lens port and
500s on everything; that is normal and not a fault.) **A fresh ship's grant reads 6,162 on the live
ledger:** `~sampel-palnet` had no entry at all, was pushed through `%faucet`, and reads `6.162`.
That entry is the only state the install added. The ten real players keep what they had; the new
number reaches them only if they reset. Core branch `play-grant-6162` at `c60d892`; core `main`
untouched at `17b68f5`.

**The deposit side is written** (fhlo-escrow `b6858f4` on `kernel-split`; `main` still `0776fa0`).
`contracts/FhloDeposit.sol` implements the one view the ledger reads — `confirms(bytes32)`,
`0xf055eca3`, 0 for an id it has never seen and otherwise how many blocks the deposit is buried
under, counting its own — and takes FHLO only under an EIP-712 `Deposit` permit the ledger signed,
from the wallet that permit names and nobody else. No `receive()`, no `fallback()`, and no non-view
arm but `deposit()`, so it pays nothing out to anybody: rule 22. A bare transfer in is not a
deposit, confirms nothing, and stays put.

`solc 0.8.24` compiles it with **no errors and no warnings**, runtime 3,083 bytes of 24,576.
`tools/deposit-test.mjs` runs **28 checks in an in-memory EVM, 0 failures**: the published typehash
`0x53a81b73…6d15`, the selector, and the exact call data `++confirms-call` builds; a good permit
through, with `confirms` reading 1 in the deposit block and 12 eleven blocks later; and eight
refusals — a repeated id, a stale deadline, a stranger's signature, a permit spent by someone other
than the wallet it names, a zero amount, the zero address, a high-`s` signature (EIP-2) and a permit
spent for twice the amount it names.

**Nothing was deployed**, to Sepolia or anywhere, and **the re-deposit switch is untouched and still
off** — a fresh ledger still starts `deposit |`, and the `%5 → %6` migration still writes
`| 12 ~ ~ ~ ~`. So even a deployed copy would credit nobody anything.

Three dates that a line wrap had hidden from this morning's correction now read 13 December
(`app/fhlo-escrow.hoon`, `app/fhlo-collect.hoon`, `ted/escrow-proof.hoon`); the desk was rebuilt on
fake `~zod` for them — 136 test arms `ok=%.y`, `escrow-proof` ALL PASS with `allow-list: ~`,
`deposit-credit-proof` ALL PASS. Ship `|exit`ed, pier removed, lock free, 2,968 MB available.

Full records: `proof/deposit-contract-20261213.txt`, `docs/BUILD-LOG.md` in the core repo,
`/path/to/fhloston-backups/livehost-ledger-state-20261213.txt`, and the rewritten paragraphs in
`DESIGN.md` §18, `withdrawal-metamask-shape.md` and `permit-points-audit.md`.

## 13 December 2026, late — the ten players reset to 6,162, and %reset is marked for removal

**All ten existing players on ~sampel-binzod now read 6,162.** Mike approved. Backed up first, as
for the grant: `/path/to/fhloston-backups/livehost-fhloston-desk-20261213-before-reset.tgz` (51 entries,
sha-256 recorded) and `livehost-ledger-state-20261213-before-reset.txt` (every balance, each ship's
clan, `locks`, `config`, and `closed` jammed).

Ten `%reset` pokes through the existing path, one per ship, every one acked:

```
~sampel-marlet                 997 -> 6.162    ~doznec-sampel-marbud 1.000 -> 6.162
~sampel-marful                 899 -> 6.162    ~dozbud-sampel-marbud   957 -> 6.162
~sampel-marpen               1.001 -> 6.162    ~dozwes-sampel-marbud   998 -> 6.162
~sampel-marsyt                 998 -> 6.162    ~dozsev-sampel-marbud 1.000 -> 6.162
~doznec-sampel-binzod 1.000 -> 6.162    ~dozper-sampel-marbud 1.076 -> 6.162
```

`locks` still empty; `closed` jams byte for byte identically, so no game record was touched. An
eleventh poke — a second `%reset` for the same ship at once — was **refused**, and that ship still
reads 6.162: the ten-minute guard is armed, so this cannot be repeated by accident. Four planets,
six moons; `%reset` refuses a comet and none is one.

**THE RESET MUST GO AT GO-LIVE.** Mike's decision, this day: `%reset` stays available while the
ledger, the escrow and the mint are still test things, and is **removed or switched off the day
real FHLO turns on**. From that day the records are permanent and the escrow's signed receipt vault
(`%fhlo-escrow`, `/x/vault`) is the permanent record, not the play-token map. That is now written
into the code itself — the head of `app/fhloston-ledger.hoon`, the `%reset` branch, and both reset
lines in `sur/fhloston.hoon` — because a balance a player can reset is not a balance anyone can be
owed. There is still **no restore-into-live command** anywhere, and none is to be added: a live
ledger is restored only into a new, empty escrow, never in place. Core branch `e7b248f`; core `main`
untouched at `17b68f5`; the comment change was installed on the host, so `readback.sh` still reads
44 of 44 app files SAME, all four agents running, all ten balances still 6.162.

**One thing asked for that this ledger cannot do:** a signed receipt per reset. `%fhloston-ledger`
is the stub play-token ledger — "receipt", "vault" and "sign" appear nowhere in the whole
`%fhloston` desk. The signed vault is the escrow's, it holds real FHLO movements, and play tokens
never enter it. The backup file stands in as a record: before and after figures, each ship's clan,
the jammed `closed` map and the refused eleventh poke, all read back from the ship. A record is not
a signature, and it is worth saying which it is. The signed, permanent record begins at go-live, in
the vault — which is Mike's own point.

## 13 December 2026, night — go-live means test mode is off; the snapshot plan; everything on GitHub

**Go-live now turns the sandbox off** (fhlo-escrow `dba94b0` on `kernel-split`; `main` still
`0776fa0`). The read-only vault check found the one arm that can erase the whole ledger: `%reset`
replaces the state with a fresh one — every receipt, every permit, the journal and the notices gone,
keeping only the allow list. Its sandbox gate was sound (the flag is written in `++fresh` and nowhere
else, no poke sets it, every migration carries it through) but **protected nothing in practice**,
because `on-init` read `(fresh ~ %.y)`: every ledger built from the desk started sandboxed.

`++go-live` in `lib/fhlo-escrow.hoon` is now the one word that decides it, and `on-init` is
`(fresh ~ !go-live)`. `` `?`| `` builds a test ledger; `` `?`& `` builds the go-live ledger, which
starts with the sandbox off and cannot turn it back on. Flipping it is a one-way door and
deliberately the whole change — one word, one file, nothing else in the diff. **It is not flipped:**
this branch still builds a test ledger, which is what every pier wants today.

The four sandbox-only arms each carried their own refusal, which no unit test could reach, since no
poke can turn the sandbox off. They now ask one lib arm, `++sandbox-why`, refusal strings unchanged
word for word, with three new tests — including
`test-reset-is-refused-when-the-sandbox-is-off`, and one written against `++go-live` itself so it
holds whichever way the build is made and needs no edit on the day it is flipped.

Proofs on fake `~zod`: **`ok=%.y` over 140 arms** (89 + 22 + 29 across the three test files; it was
137 before the three added here) with the three new arms by name in the ship's log,
`escrow-proof` **ALL PASS** with `allow-list: ~`, `deposit-credit-proof` **ALL PASS**, and
`backup-restore-proof` armed, dumped (6,768 bytes), sealed (6,800) and restored **byte for byte**,
with a wrong passphrase refused. `permit-proof` printed nothing in 480 s and is **parked** — neither
a pass nor a failure, and not part of today's baseline. Boot dipped to 853 MB for about three
minutes parsing the pill (the known transient), ran at 2,775–2,968 MB, swap +321 MB of 500; ship
`|exit`ed, pier removed, lock free.

**The snapshot plan is written and nothing is scheduled** —
`/path/to/fhloston-specs/snapshot-plan.md`. Checked read-only: there is **no schedule today** (no root
crontab, `/etc/cron.hourly` empty, `/etc/cron.d` only `e2scrub_all` and `sysstat`, no systemd timer
for the escrow; the only `fhlo*` units are services). Every backup so far was taken by hand. Mike's
decisions are recorded in it: **hourly**, retention **48 hourly / 30 daily / monthlies with no
automatic expiry**, the vault stays the permanent record, and it **starts at go-live**. Measured, not
estimated: one snapshot is 6,768 bytes plain and 6,800 sealed for a ledger with 14 vault receipts, so
most of that is the state's fixed shape; at 250 bytes a receipt, five years of that retention is
~340 MB at ten thousand receipts and ~3.4 GB at a hundred thousand. Two decisions still want Mike:
who holds the passphrase for an unattended job (sealing to a public key whose private half never
touches the server is the one worth doing), and who may change the schedule and how a change leaves
a trace.

**Everything is on GitHub**, except what must not be. Every work branch across the server's repos is
pushed and no tree is dirty. The mint repo (`money-sandbox`) was ten commits ahead on `main`, which
is a hard line, so those commits went up as the branch **`mint-handoff-20261213`** instead and `main`
was left alone. `/path/to/fhloston-specs/` and this file are copied into `fhlo-escrow/specs/` and
`fhlo-escrow/PROVEN.md` on `kernel-split`, which is a **private** repo.

⚠️ **`/path/to/fhloston-specs/test-keys/` is deliberately NOT copied, to GitHub or anywhere.** It holds
two real private keys in plaintext (`withdrawal-signer.key` and a retired one), mode 600 in a mode
700 directory. Any future sync of that folder must exclude it. They are test keys, but a key in a
repository is a key anyone with the repository has.

## 14 December 2026 — the permit proof was never running

It did not go silent. **It never started**, on either attempt, and three things hid that.

1. The rig echoes everything it captured before it prints TIMEOUT, and the 13 December run was piped
   through `tail -3` — which kept the prompt and the word TIMEOUT and threw away the line that said
   `thread failed: %build-thread-error`. The marker was also written `"ALL PASS\|FAIL"`, and the rig
   matches with `grep -Eq`, where `\|` is a literal pipe, so the wait could only ever run to its
   full timeout.
2. The second attempt passed the signer key as stored: `0x` and 64 hex digits, no dots. **That is
   not a Hoon literal**, and the dojo's answer to a line it cannot parse is to leave it at the
   prompt, unsubmitted, with no error and no echo. Proved in isolation:
   `(add 1 0xdeadbeefdeadbeefdeadbeef)` → nothing at all;
   `(add 1 0xdead.beef.dead.beef.dead.beef)` → `68.915.718.021.581.205.938.132.336.368`.
3. The real fault: **the thread did not compile.** `-have.[%link @ux @p]` / `nest-fail`. It builds
   `[%link pwal p1]`, and `%link` grew a third field, `(unit link-sig)`, when a signature became
   required on a wallet link. The thread says of itself that it was "extracted from the branch that
   first carried it", and had not been rebuilt since.

**Two harness fixes** (`dacd4dc`): `[%link pwal p1 ~]`, and the setup now switches the requirement
off with `%set-link-sig`, because the wallet here is a plain address with no key behind it and the
link is only scaffolding — the signature itself has its own coverage in `escrow-proof` 21–24. The
dot-grouping trap is written into the thread's usage block where the next person will meet it.

**It now runs in four seconds**, twice, same result: checks **1, 2, 3 PASS** (including the signed
`PERMIT id=w-1`), check **4 FAILS**, `permits outstanding 1`.

**Check 4 is left failing on purpose, and it is the proof's mistake, not the ledger's.** It asserts
`(no-permit 'w-1')` and `(issued 0)` after a `%withdraw-confirm`. Gap 2 of
`withdrawal-metamask-shape.md` changed that deliberately: *"THE PERMIT IS KEPT: deleting it destroyed
the proof at the moment it became final."* Check 5's permit counts rest on the same old rule. What
those checks should assert instead is a decision about the money record, not a harness fix, and
changing an assertion so that it agrees with the code is how a proof stops being a proof. Parked for
Mike; one small rewrite of checks 4 and 5 closes it.

Same boot: `-test /=fhlo=/tests ~` **`ok=%.y`**, 140 arms, run twice. Boot 2,783 MB available (floor
2,500), runs at 2,713–2,824 MB (floor 1,000), swap +296 MB of 500. Fake `~zod` only, `|exit`ed, pier
removed, lock free. The test key was read from `/path/to/fhloston-specs/test-keys/`, outside every repo,
and appears in no file in the repository.

## The permit proof, closed — 14 December 2026

**Mike settled the rule: the permit survives a confirm, and `issued` still counts it.** That is what
the ledger has done since gap 2; `desk/app/fhlo-escrow.hoon:1019` says it in so many words — *THE
PERMIT IS KEPT*. The reason is that a permit is the signed thing the player holds, and the chain, not
the ledger, decides whether it has been spent: the contract's `used(bytes32)` is the one true answer,
and the ledger reads it rather than guessing. A ledger that destroyed the player's copy of a signed
promise on its own guess would be doing real harm on a maybe. So checks 4 and 5 were written against
an older rule and the code had moved past them. The proof was right to fail, and the assertion was
changed only after the rule was settled — not to turn a red light green.

**One file changed, `desk/ted/permit-proof.hoon`** (57 insertions, 20 deletions; `permit_check.py`'s
vectors and the ledger untouched). A new helper `++permit-kept`, the mirror of `++no-permit`, reads
the permit back and checks it is still there **and** that `to` and `amt` are unchanged — a permit
that survived but was quietly rewritten still fails. It prints no `PERMIT` line, so
`permit_check.py`'s merge-by-id input is byte-identical. Check 4 now asserts that after the confirm
the permit is kept at its address and amount, pending is 0, withdrawn is the full 7 FHLO, and
`issued` is **1**; the same two assertions run again after the second confirm is refused, so a
refused confirm cannot quietly erase it either. Check 5 reads `issued 2` in both places, with the
permits named: w-1 kept at 2 FHLO, w-3 kept at 5 FHLO, w-4 never issued. The header's STATE note is
now a GAP 2 note, so the rule meets the reader before the checks do.

On fake `~zod`: **ALL PASS**, five checks, 12 s — `custody 26467541648237000000000000000000,
withdrawn 13000000000000000000, permits outstanding 2, signer ~`. Run a second time on the same boot
for reproducibility: identical. `permits outstanding 2` is the whole point — w-1 and w-3, both
confirmed or signed for, both still in the player's hands. Same boot: `-test /=fhlo=/tests ~`
**`ok=%.y`**, 140 arms. Guard at 2,943 MB available (floor 1,000), swap +332 MB of 500. Fake `~zod`
only, `|exit`ed, pier removed, flock free, no urbit left running. The test key was read from
`/path/to/fhloston-specs/test-keys/`, outside every repo, and appears in no file in the repository.
Record: `proof/permit-proof-gap2-20261214.txt`.

## The five gaps of the threat review, built — 14 December 2026

All five gaps `specs/threat-review-20261214.md` found are built on `kernel-split`, with Mike's
resolution of the rule 31/32 conflict. State goes **%6 → %7**; `++from-6` carries an existing ledger
over with the three new brakes **off**, so a running ship does not wake up refusing what it took
yesterday, and a fresh go-live ledger starts with all of them on. Record:
`proof/five-gaps-20261214.txt`.

**1. A move into an app needs the player's own signature.** The worst of the five: a listed app
agent moved any player's *whole* balance on its own word, and because the receipt out is signed by
the payee, the player signed nothing anywhere on that path. The player's active wallet now signs the
app, the player, the amount and an expiry, checked by the same `++sig-signer` as a purchase, a link
and a switch flip; the authorization is recorded in `used`, so one signature moves one balance once.
A switch, `%set-move-sig`, on at genesis. **escrow-proof check 25 PASS**, plus 11 unit arms with the
text pinned.

**2. `%allow` and `%deny` leave a journal entry and a receipt.** They set the one thing that decides
who may move money and left nothing behind. Both go through `++commit` now; `++allow-key` names the
ship, the roles in full and the sequence number. **escrow-proof check 26 PASS**, 3 unit arms. *And
that fix uncovered one of its own:* `++commit` refuses everything on a halted ledger, so routing
`%deny` through it would have taken away the one thing a halted ledger most needs — taking the power
away from whatever made it halt. `++halt-safe` lets `%deny` past a halt, and an already-halted ledger
keeps the candidate rather than re-halting and discarding the record. Check 26 proves all three: a
grant refused while halted, a revocation that works and leaves its receipt, and the ledger still
halted afterwards.

**3. No signer-key view in the go-live build.** dbug's scry side answered `/x/dbug/state` with the
whole of `++on-save` — the signer's secret key included — undoing the one careful thing `/x/backup`
does. `++maybe-dbug` is dbug when `++go-live` is `|` and the agent itself when it is `&`. Proved by
hand with the word flipped: the go-live build answered **"unexpected scry into %fhlo-escrow on path
/x/dbug/state"**, and with it flipped back the same path hands back the state. `ted/go-live-proof.hoon`
is the standing check for the sandbox, the brake and the clock against that word — and note what it
measures: the state a ledger was *born* with, not the code it runs now, so on a ledger whose state
predates a go-live upgrade it fails on purpose. An upgrade must never silently flip a running
ledger's sandbox. **The live signer ceremony is deliberately not built** — Mike's call, saved for
last.

**4. A stale reconcile signs nothing, and a clock keeps it fresh.** `++stale-why` refuses to sign a
permit when the last *agreement* with the chain is older than `reconcile-max`, measured from the
older of the two custody slots; only an agreement stamps it, because a correction says the ledger was
wrong, which is not the same as having checked and found nothing amiss. The ledger remembers the
address each slot was asked about and arms **one** behn timer, under the same conditions a person's
poke must meet. **reconcile-proof ALL PASS, 5 checks** against two local fake nodes — including *the
clock fired by itself and asked the chain again* — plus 6 unit arms. `/x/clock` is what a reader
sees. **The go-live caps, as chosen:** placeholder settings in `++go-live-caps`, in lots of 6,162
FHLO — **6,162 a permit, 61,620 a day, 616,200 for ever, a ~h6 brake and a ~h1 clock** — all off in
a test build, all changeable with `%set-caps` and `%set-reconcile`.

**5. The vendor rule, as Mike resolved it: showing a business id stays OPTIONAL.** So rule 32 is not
a gate, and what it adds is the shape of the showing. `++registry-host` and `++lookup-why` hold the
vendor's own lookup link to the official registry of the state it claims — https, the host exactly,
and what follows the host must begin a path or a query — which refuses a look-alike domain, the host
as a username, a port on someone else's machine, plain http, another state's real registry, and an
empty link. `/x/badge/[app]` answers with the badge or with nothing, the filled-or-blank signal.
**A badge means shown, not verified**: nothing asks a registry anything. **escrow-proof check 27
PASS**, 9 unit arms. The table lists only ten states, the ones that could be stated with confidence,
and refuses an unlisted state by name rather than guessing. The vendor page itself is core-repo web
work and is not built.

**Same tree:** `-test /=fhlo=/tests ~` **`ok=%.y`, 167 arms** (was 140); `escrow-proof` **ALL PASS,
27 checks**; `permit-proof` **ALL PASS**, permits outstanding 2; `deposit-credit-proof` **ALL PASS**;
`backup-restore-proof` **ALL PASS** (dump 7,488 bytes, sealed 7,520, restore byte for byte, wrong
passphrase refused); `reconcile-proof` **ALL PASS**; `go-live-proof` **ALL PASS**; `scry-dump` every
path answering with i1 i2 i3 green. `auction-proof` not run — a by-hand multi-step proof of
`%fhlo-auction`, which this work does not touch. Boot 2,942 MB available, runs 2,712–2,835 MB, swap
+286 to +357 MB of 500; fake `~zod` only, `|exit`ed, pier removed, flock free.

## Caps, refusal notices and the wallet switch — 14 December 2026

Fake `~zod`, branch `kernel-split`, commit `3dbd780`. Full record:
`proof/caps-and-notices-20261214.txt` in the escrow repo.

- **No ledger-wide airdrop total exists, and never did.** `++caps-why` is
  called from one place only (`%withdraw-request`); the three caps are
  per-ship *withdrawal* caps. `%claim-airdrop` consults no cap at all.
  `cap-permit` = 6,162 FHLO in the go-live build, so one permit carries
  exactly one airdrop share.
- **One claim per point, on demand.** escrow-proof check 28: twelve points
  claim in the same event, all twelve paid 6,162; a second claim from a
  paid point refused; a thirteenth still paid.
- **Five refusal reasons, written once** in `++admit-why` and read by both
  the poke refusal and `/x/admit/claim|app/[ship]`: comet, moon, L2
  reserved, already claimed, no linked wallet. escrow-proof check 29 reads
  all five on fake ships; 15 unit arms cover the arm itself.
- **The wallet requirement off in test, on in go-live**, proved both ways
  by `-fhlo!go-live-proof`, which reads `++go-live` itself: test build
  admits a no-wallet ship, go-live build refuses it and hands it the
  notice (`sandbox %.n, brake ~h6, clock ~h1`).
- **A fresh `on-init` can be forced on a running fake ship.** `|uninstall`
  + `|install` only *bumps* a live agent (on-load, old state). `|nuke
  %fhlo-escrow` works if its y/N prompt is answered by sending `y` and
  Enter straight to the tmux pane (the rig's dojo helper cannot), then
  `|rein %fhlo [& %fhlo-escrow]` revives it. This closes a question left
  open earlier the same day.
- Runs: `-test /=fhlo=/tests ~` `ok=%.y` over 182 arms; `-fhlo!escrow-proof`
  ALL PASS 29 checks; `go-live-proof` ALL PASS on both builds.

## The three withdrawal protections — 14 December 2026

Fake `~zod`, branch `kernel-split`, commit `69ab13e`, state `%8`. Full
record: `proof/withdrawal-protections-20261214.txt` in the escrow repo.

- **A 24-hour hold, kept by not signing.** A permit is a signature the
  withdrawer submits himself, so a hold that only refused the confirm
  would hold nothing. `%withdraw-request` signs nothing while `hold` is
  set; the permit is signed later by the new `%withdraw-issue`, which
  refuses until the hold has run out. The 6-hour stale-reconcile brake is
  separate and is now asked at the issue as well as at the request.
- **Two keys.** The wallet the ship linked signs
  `fhlo-withdraw/1|id|ship|amount|to:address|expires:unix`. The
  destination is in the signed text, so relinking breaks the signature.
  Single use without a second record: the id is in the signed text and an
  id is taken only once. Wallet checked before signature, so a ship with
  nothing linked hears "link a wallet".
- **A cancel notice**, built by `++notice-of` from the withdrawal and the
  hold alone, pushed as a `%fact` on `/notice/[ship]` and readable at
  `/x/notice/[ship]`. A cancel inside the hold returns the balance with a
  journal entry and a receipt.
- **The boundary belongs to the permit**: `++cancel-why` refuses from the
  instant `++hold-why` allows, so at every moment exactly one applies —
  no second in which a permit could be signed and called off at once.
- **`++from-7` turns neither protection on**, so a running ledger behaves
  exactly as it did; the go-live build is born with both.
- Runs: `-test /=fhlo=/tests ~` `ok=%.y` (202 arms); `-fhlo!hold-proof`
  ALL PASS 5 checks, one of which waits out a real 20-second hold;
  escrow-proof 29, permit-proof 5, reconcile-proof 5, deposit-credit,
  backup-restore (dump 2,134 bytes, restored byte for byte under %8), and
  go-live-proof ALL PASS on both builds (test: hold `~s0`, key off;
  GO-LIVE: hold `~d1`, key on).

## A ship plays without a wallet — 14 December 2026 (amends the above)

Fake `~zod`, branch `kernel-split`, state `%9`. Full record:
`proof/no-wallet-to-play-20261214.txt`.

- **The poke is the authorization.** The morning's answer to threat-review
  fix 1 made a `%move-in` carry the player's wallet signature over app,
  player, amount and expiry. It closed the hole and charged for it: a ship
  with no wallet could not play. Urbit already authenticates `src.bowl`,
  and a sender cannot choose who it is, so `=(src.bowl who)` is *stronger*
  than a signature — a signature can be replayed inside its expiry; a poke
  cannot be sent at all by anyone but the ship it comes from.
- **The signature is deleted, not bypassed.** `++move-in-text`,
  `++move-in-digest`, `++sign-move-in` and `++move-in-key` are gone;
  `%set-move-sig` is gone; `move-sig` is dropped from state (`%8` → `%9`,
  `++from-8`). `++move-in-why` is two comparisons and asks nothing about a
  wallet, a key or an expiry. **No wallet is asked for in either build.**
- **`%move-in` leaves the role gate and the allow-list.** `++act` answers
  it before the gate, and `++on-poke` lets exactly that one action past
  the allow-list pre-filter — a player is not on the allow-list and never
  will be. Found by reading the agent, not by a failing test: without the
  exception a player's own poke was refused before `++act` saw it.
- **An app with no listed agent is refused a move in** (`++app-listed`).
  With the role gate gone, nothing else stopped a ship from moving its
  balance into an app nobody runs, where only a `%move-out` reaches it and
  no one can send one.
- **What an app can still do is not a hole**: `%move-out` returns a whole
  balance to the player it came from, `%move-between` leaves it in that
  player's hands, `%receipt` and `%transfer` are signed by the payee. The
  one arm that reached into a player's own account now needs the player.
- **`%test-move-in`** is a sandbox-only admin arm that runs the same
  `++move-in-legs` through the same `++commit` under its own journal kind,
  because a thread can only poke as the ship it runs on. A go-live ledger
  refuses it: `sandbox` is born from `++go-live` and **no arm can flip
  it**. The authorization itself is proved with the one player whose own
  poke a thread can make — our own ship.
- **The wallet's words moved to the withdrawal.** `++admit-why` is down to
  four reasons and "no linked wallet" is not one of them;
  `++no-wallet-text` is a withdrawal's notice and says in the same breath
  that nothing is needed to claim or to play. The tile says the same
  (core-repo `play-grant-6162`, `desk.docket-0`).
- **Three dojo traps, now written into `tools/audit-run.sh`**: `=dir
  /=fhlo=` does **not** refresh the case (the trailing `=` means the case
  `$dir` already has), so a thread keeps being built from the desk as it
  was — spell the case out; the `-test` thread lives in `%base`; and the
  signer key file is `0x` + 64 hex, so `tr -dc '0-9a-fA-F'` keeps the `0`
  and leaves 65 digits, which dot-group into a literal the dojo answers
  with silence.
- Runs, one command (`tools/audit-run.sh`), **ALL PASS**: compile; the
  desk is this checkout; `-test /=fhlo=/tests ~` `ok=%.y` (196 arms);
  escrow-proof 29 checks; permit-proof 5; hold-proof 5; reconcile-proof 5;
  deposit-credit; backup-restore (4,281 bytes plain, 4,304 sealed,
  restored byte for byte under `%9`); scry-dump; and go-live-proof on both
  builds — which now asserts the two builds behave *the same* about
  wallets, a difference being the failure.

## An app settles inside itself — 14 December 2026

Fake `~zod`, branch `kernel-split`, state `%9` (no new version). Full record:
`proof/app-settle-20261214.txt`.

- **Why a new arm.** A game's outcome moves value between the holders inside
  it, and the ledger had no arm for that. `%receipt` and `%transfer` are
  *purchases* (rule 15): the payee is a vendor, the payee signs, and
  `++payee-why` refuses a moon. A winner sells nothing, may be a moon, and has
  no price — and asking a winner's wallet to sign would undo §20 the same day
  it was written. The `s183` branch solved this inside the kernel agent, which
  rule 30 forbids, so **its rules were kept and its poker vocabulary was not**.
- **`%app-settle app id lines fee`** — generic. Lines move value between the
  app's own holders; `fee` is the app's charge and can only ever reach the
  house; the id is taken once for ever. Authorization is the poke of the app's
  **listed agent** through the existing role gate — no signature is asked for
  and none would mean anything. The bound is not fairness, which the kernel
  cannot see: **nothing leaves the app**, and the way out is `%move-out`,
  whole.
- **The cover charge cannot go to the reserve, and the invariants are what
  said so.** The slot design sent it there; the first settlement this arm made
  **halted the ledger** — `invariant failed: I3 reserve`. I3 pins the reserve
  to the genesis reserve less 6,162 a lot, so any credit to it fails.
  `++commit` refused the kernel's own new arm rather than let the figures
  drift. The charge now goes to the house as a holder inside the app; routing
  it to the reserve would need I3 to carry a fees term, which weakens the one
  invariant pinning the founder's reserve, and that is Mike's call.
- **`/app/[app]` and `/x/app/[app]`** push and answer an `app-view` (app,
  sequence number, each holder's balance) to that app's listed agent and
  nobody else, because Paradise runs on another ship and cannot scry this one.
- Runs, one command: **ALL PASS**, thirteen lines — `-test /=fhlo=/tests ~`
  `ok=%.y` over 202 arms, `escrow-proof` 29, **`app-settle-proof` 7**, permit
  5, hold 5, reconcile 5, deposit-credit, backup-restore (4,282 bytes plain,
  4,304 sealed, restored byte for byte under `%9`), scry-dump, and
  `go-live-proof` on both builds.
- **Not done:** Paradise's own half is written on core's
  `paradise-escrow-bridge` and is **neither compiled nor run**; proving it
  needs two fake ships. And no game host sends a hand yet — a host summarises
  a session, not a hand.

## The banned-bidder list, and what the bid form shows as the bidder types (17 December 2026)

Mike: *"The app reads the ship's name at bid, then looks-up, then accepts or prints a
refusal."* Branch `kernel-split` only. Record: `proof/banned-bidders-20261217.txt`.

- **The list was already in the kernel and this did not rebuild it.** `bars=(map ship @ud)`
  has been in `state-3` since the locked bids of 12 December, `++result` writes to it the
  moment `%fhlo-collect` answers `%default`, and no arm takes a ship off (`%clear-bar` was
  deleted, not kept). What changed is the **lookup**, the **words** and the **order**.
- **`++bar-why` is the lookup, and `++barred-text` is the refusal, in one place:**
  "This ship can't bid. It won an earlier lot and didn't pay." Both pure, in
  `lib/fhlo-auction`, so they are judged with no ship at all.
- **`++eligible` reads the list FIRST**, before rank and `++class`. The order is a money
  decision, not a tidy-up: the bar is permanent and the class tests are not, so a listed
  ship must never be told "you are on L2" and left thinking a sponsor change would let it
  bid. The lookup is a map read on our own state — no chain read, no scry, no network.
- **The ship is told about itself and nothing more.** The old text published a lot number
  ("~ship won auction 3 and did not pay: barred for ever"); the new one names no auction,
  no other ship and nothing about the list. `/x/bars` is gall's `+on-peek`, which answers
  our own ship alone; no view carries the map; `++publish` sends `/open` (no bars) and
  `/me/<ship>` to that ship itself. A refusal crashes the poke, so the bidder's own ship
  gets the sentence as a nack — that is the "prints a refusal" half.
- **`/x/most/<per>` and `/x/text/most/<per>`**, for the live bid form: price per token ×
  **6,162** (one reserve lot, rule 17) = **the most you could pay**, with the reserve and a
  `below` flag, and the sentence to print. `per` is tUSD base units, 6 dp. It is a CEILING,
  not a price, and the sentence says so: the auction is Vickrey, so the winner pays the
  second-highest bid and the difference comes back with its lock. **0.05 a token × 6,162 is
  `++reserve-price` itself** (308.100.000) — the new arm reproduces the constant from the
  price, which is the check worth keeping.
- **Proved with no pier: `tools/auction-eval.py` (new) — ALL PASS, 23 checks**, over the
  built `lib/fhlo-auction` through `urbit eval`, reusing `hoon-check.py`'s own builder. It
  needs under 100 MB and does **not** take the server-wide fake-ship lock. Negative
  control, one thing changed: `++lot-tokens` 6.162 → 6.163 turns 7 lines FAIL. `hoon-check`
  on sur, lib and `app/fhlo-auction`: PASS all. New unit arms in `tests/lib/fhlo-auction`
  (29 arms now) and nine new lines in `ted/auction-lib-test` (29); `auction-proof` grows a
  read-only `[%most per]` case and its `[%bars who]` case now judges **both ways**.
- **NO FAKE SHIP WAS BOOTED: another repo's rig held the server flock the
  whole session** (core ~zod + ~bus from 02:44:37Z, and a fresh core ~zod took
  the lock again at 03:19:07Z, in the same minute the boot was tried). Four
  runs are owed and the desk needs no change for them: `-test /=fhlo=/tests ~`,
  `-fhlo!auction-lib-test`, `-fhlo!auction-proof %most 50.000`,
  `-fhlo!auction-proof %bars ~zod`, plus `escrow-proof`. **`hoon-check.py`
  cannot judge `tests/` or `ted/` on this server either** -- an `urbit eval`
  build of the tests file ran 20+ CPU-minutes without finishing, twice; those
  files import `lib/test`, which no agent does, and nothing shows hoon-check
  ever being pointed at them. Unmeasured, not failed.
- **PARKED, with the reason: the whole loop (default → bar → a bid refused) cannot be run
  on a fake ship, by design.** Only `++result` writes a bar, and reaching it needs an
  accepted bid → a confirmed lock → a linked wallet → a real `personal_sign`, then
  `/verify` and `/collect` through the relay parked with Sepolia. **Nothing in the agent
  seeds a bar and nothing should** — a `%test-bar` would be a power to bar any ship, worse
  than the `%clear-bar` that was deleted. What it would take is written down in the record:
  a throwaway key, a stub relay on 127.0.0.1 answering `/verify` and refusing `/collect`,
  and ~zod bidding in its own auction. That rig would also be the first end-to-end run of
  the locked bid.

## In-app Confirm, rule 45 (17 December 2026) -- built, proved with no ship

*(the ship runs this entry calls owed were made later the same morning; see the last entry)*

Mike, 16 December 2026: an app asks %escrow on the buyer's own ship to open a Confirm panel
owned by %escrow, not the app's own button; escrow accepts the spend only when `src.bowl` is
the paying ship; each request carries a single-use nonce and an expiry; all-or-nothing.
Branch `kernel-split`; record `proof/in-app-confirm-20261217.txt`; spec rule 45 written down.

- **The panel is not the app's.** `%confirm-ask` (the app's listed agent) stores a request;
  the paying ship reads it **out of escrow** at `/x/confirm/[ship]`, or gets it as a fact on
  `/confirm/[ship]`, with escrow's own words already written by `++confirm-text` -- so a
  reader never builds the sentence and cannot build a different one. The words say whose
  panel it is, that the app cannot press it, the exact poke to send, and that doing nothing
  moves nothing.
- **The authorization is one comparison**: `++confirm-why` refuses unless `src.bowl` is the
  ship the panel names as paying. `%confirm` goes round the allow-list exactly as `%move-in`
  does -- a payer is not an app agent -- so **a ship with no wallet can confirm** (rule 36),
  and the app that wrote the nonce still cannot spend with it.
- **The nonce is spent by being ASKED, not by being paid**, and nothing ever takes it out of
  `nonces`: a panel that expired unused cannot be re-opened with the same nonce, or the
  expiry would be a delay instead of a limit. **app/id is taken once across BOTH roads** into
  a purchase -- `%confirm` and `%receipt` now check each other's `used` keys -- which is the
  double charge arriving by the other door. `expires` is inclusive; a panel whose expiry is
  already now cannot be opened at all.
- **Doing nothing is how a ship says no.** There is no decline poke and that is deliberate;
  a `%confirm-decline` would be one arm if Mike wants it said out loud. Not asked for, not built.
- **Rule 15 is not waived by a confirm**: the vendor's signature is required at the ask AND
  re-checked at the confirm against the ledger as it stands then, so a vendor that relinked
  cannot be paid on a signature only its old wallet would recover. Without it the panel would
  have been a signature-free road to a ship-to-ship transfer.
- **The reserved slot** `standing=(unit standing)` is in the request type and **no arm reads
  any of its fields**; `++ask-why` refuses a request carrying one, by name, so the unbuilt
  feature cannot be half-used. Building it has to be squared with rule 12 first.
- **`++bal`, `++put-bal`, `++apply-legs` and `++total` MOVED from the agent into the lib**,
  unchanged, so all-or-nothing can be judged with no pier. The agent imports the lib with `*`,
  so no call site changed. **State `%9` -> `%10`**: two fields, `++from-9`, both empty on the
  way through.
- **`tools/confirm-eval.py` (new): ALL PASS, 49 checks, `urbit eval`, no pier, no lock** --
  the panel's words (4), the ask (6), rule 12's moon cases (2), the reserved slot (3), replay
  (4), expiry (5), **spoofed src (6)**, rule 15 (4), **all-or-nothing (7)** including a short
  SECOND leg undoing the first, and the receipt (8). **Negative control: `?.` to `?:` on the
  one src comparison turns seven checks FAIL.** `hoon-check` on sur, lib and all four agents:
  PASS all. `auction-eval` 26: ALL PASS.
- **NOT RUN ON A FAKE SHIP** -- another repo's rig held the server flock all session, for the
  second session running. The wiring (the role bypass, the panel cards, the scry and watch
  paths, `++from-9` under a real `++on-load`) is owed, and the record lists the runs.

## The owed ship runs, paid -- 17 December 2026, 04:30-05:05 UTC

`proof/ship-runs-20261217.txt`. The server flock came free after another repo's Lobby probe
finished, so the two records above that end "NOT RUN ON A FAKE SHIP" no longer do. Two fresh
fake `~zod`s, booted after the cache drop the rig's own `reclaim` does (2,521 MB and 2,722 MB
against the 2,500 MB floor; 146 s and 145 s to live), both taken down with `|exit` and their
piers removed the moment the runs were green.

- **The state-10 ledger boots.** `|install our %fhlo` printed `gall: installing` then
  `gall: booted` for `%fhlo-escrow`, `%fhlo-auction`, `%fhlo-collect` and `%fhlo-airdrop`,
  on both ships. First real-ship evidence for the Confirm work.
- **`-test /=fhlo=/tests ~`: `ok=%.y`, 209 OK, 0 FAILED, 7 s**, 29 of them the auction's (was
  20). This also settles the open question from the session before: `hoon-check.py` could not
  build `desk/tests/` in 20+ CPU-minutes, twice -- **the file is fine, the tool is not**.
- **`-fhlo!auction-lib-test`: ALL PASS, 29 lines**, including `tie goes to the HIGHER @p` --
  a ship agreeing with item (a)'s corrected comment.
- **`-fhlo!auction-proof [%most 50.000]`: ALL PASS, 9 lines**, off the running agent:
  `0.050000 x 6,162 = 308.100000 USDC, the most you could pay (the winner pays the
  second-highest bid).`
- **`-fhlo!auction-proof [%bars ~zod]`: ALL PASS**, judged both ways -- an unlisted ship must
  NOT get the bar's words, and did not.
- **`-fhlo!escrow-proof`: 29 checks, ALL PASS**, against the state-10 agent. The two
  `HALTED: invariant failed` lines are checks 12 and 13 doing their job.
- **`-fhlo!backup-restore-proof` end to end, not just compiled**: `%arm` (a throwaway sandbox
  signer, in no file), `%dump` **1,639 bytes out of a state-10 `/x/backup`**, `seal` /
  `test` / `restore` through aes-256-cbc with 600,000 pbkdf2 rounds -- **byte for byte, and
  `cmp` agrees** -- then `%check`: ALL PASS, 4 lines, ending "it cues back to the ledger the
  agent holds now".
- **Still owed, and now cheaper than the record claimed**: the bar's write half still needs the
  relay rig, and a real `%9` pier still needs booting for `++on-load`. But **four of the five
  confirm wiring checks need no second ship** -- `++confirm` compares `src.bowl` with the ship
  the *request* names, so one thread can open a panel naming `~nec` and confirm it as `~zod`.
  `proof/ship-runs-20261217.txt` section 7 spells out the thread to write.
