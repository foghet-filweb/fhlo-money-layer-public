# The snapshot plan: hourly encrypted off-site backups of the escrow ledger

Written 13 December 2026, to Mike's decisions of the same day. **Nothing here is switched on.** No
timer, no cron entry and no systemd unit was created, and none is to be created until go-live. This
is the plan, written down so that turning it on is a short, reviewable act rather than an invention.

## What exists today, and what does not

`fhlo-escrow/tools/ledger-backup.sh` exists and works. It has four verbs — `dump`, `seal`, `test`,
`restore` — and the restore has been proved byte for byte (`RESTORE OK: byte for byte, 6771 bytes`;
`proof/` and `/path/to/fhloston-proven.md`). Encryption is `aes-256-cbc` with a `pbkdf2` key at 600,000
rounds of sha-256 and a salt; the passphrase is read from a file and never from a command line.
`/x/backup` blanks the signer's secret key on the way out, so a backup travels and the key that
signs money out does not.

**It does not run on a schedule, and there is no schedule anywhere today.** Checked, read-only, on
13 December 2026: `crontab -l` for root says "no crontab for root"; `/etc/cron.hourly` is empty;
`/etc/cron.d` holds only `e2scrub_all` and `sysstat`; `/etc/cron.daily` holds only the distribution's
own jobs; no systemd timer mentions the escrow or the backup (the only `fhlo*` units are services —
`fhlo-faucet`, `fhlo-relay`, `fhloston-server`, `fhloston-omaha`, `fhloston-truewheel` — and none is
a timer); and `ledger-backup.sh` itself says nothing about scheduling. **Every backup taken so far
was taken by hand.**

## Mike's decisions

- **Hourly snapshots.**
- **Retention:** hourly kept **2 days**, daily kept **30 days**, monthly kept **several years with no
  automatic expiry**. A monthly is deleted only by a person deciding to delete it.
- **The vault itself stays the permanent record.** Snapshots are for recovery, not for truth. If a
  snapshot and the vault ever disagree, the vault is right.
- **It starts at go-live**, not before.

## How often, and what that costs

At steady state the store holds **48 hourly + 30 daily + 12 per year of monthlies**. After five
years that is **138 files**; after ten, 198. Each is a whole snapshot, not an increment, so the
arithmetic is simply (number of files) × (size of one).

**Measured, 13 December 2026, not estimated:** one snapshot of the proof ledger is **6,768 bytes
plain and 6,800 bytes sealed** — the whole state as one jammed noun in base64 text. AES-CBC adds a
16-byte header and up to 16 bytes of padding, so sealed is plain plus about 32 bytes; the base64 is
already in the plain figure.

That ledger held **14 vault receipts**, so almost all of those 6.8 KB are the state's fixed shape
— balances, wallets, caps, switches, the allow list, the indices — and not the receipts. The
marginal cost of a receipt is what matters at scale, and a receipt is a sequence number, a date, a
ship, a kind, a key, an id, its legs and a 65-byte signature: call it **200-300 bytes jammed**, with
its entry and index rows. The table below uses 250 bytes a receipt on top of a 7 KB floor. These are
**orders of magnitude, not a forecast** — nobody has run this ledger at scale yet.

| vault | one snapshot | 138 files (5 yr) | 198 files (10 yr) |
|---|---|---|---|
| today's proof ledger (14 receipts) | 6.8 KB | 0.9 MB | 1.3 MB |
| 10,000 receipts | ~2.5 MB | ~340 MB | ~490 MB |
| 100,000 receipts | ~25 MB | ~3.4 GB | ~4.9 GB |
| 1,000,000 receipts | ~250 MB | ~34 GB | ~49 GB |

So for any ledger Fhloston is likely to have in its first years this is **well under a gigabyte**, and
the plan does not need to become clever — no incrementals, no deduplication, no compression — until
the vault is into the tens of thousands of receipts. Keeping whole copies is the point: a whole copy
can be restored by a person with `openssl` and nothing else, years later, with no tooling from us.
The server's own writable disk is a fixed allowance, so **the store is Mike's, not the server's**:
only the newest snapshot or two should ever sit on the box.

**It is worth saying what the hourly figure does NOT buy.** An hourly snapshot means up to an hour of
movements can be lost in a restore. The ledger's own journal and vault are the record of those
movements and they live in the ship's event log, which is itself replayable; the snapshot is the
answer to "the server is gone", not to "an hour went wrong".

## Where it would run

On the server, beside the pier, because the dump has to come **out of the running ship**: it is a
scry of `/x/backup` through khan and a read back out of Clay. Nothing off-box can take it.

- The job is the existing `tools/ledger-backup.sh`, called by a one-line wrapper: dump, seal, write
  the sealed file under a dated name, and then **stop**.
- **Copying it off-site is a separate step on Mike's own machine** (`scp`/`rclone` to his own store).
  The script deliberately does not reach the network, and that should not change: a backup job with
  credentials to a remote store is a backup job that can be made to write to somebody else's store.
  Pulling is safer than pushing — Mike's machine fetches, the server never sends.
- The passphrase file stays **off the server**. For an unattended hourly job something has to hold a
  key, and that is the one real decision this plan needs from Mike (see below).
- It should run as the user that owns the pier, not as root, and it should refuse to overwrite an
  existing dated file.

## How a restore stays "into a new, empty escrow only"

This is a property of what does *not* exist, and it has to be kept that way:

- There is **no poke that pushes state into a live agent**, and none is to be added. `ledger-backup.sh
  restore` decrypts to a file and stops; it talks to no ship. A poke that overwrites the ledger is a
  back door into every balance.
- A restored ledger is adopted by a **new, empty escrow at its first boot** — read once, at install
  time, and only if its own journal is empty and its `next-seq` is 1. Not a poke, not an admin arm, and
  nothing a running ledger will answer. If that read is ever built, it should refuse outright on a
  ledger that has written anything, and the refusal should be a crash, not a log line.
- The target escrow must be a go-live build in its own right (`++go-live` in `lib/fhlo-escrow.hoon`),
  so restoring into a sandbox ledger — where `%reset` would then wipe the restored vault — is not a
  thing anyone can do by accident.
- The restored ledger carries **no signer key**, because `/x/backup` blanked it. That is deliberate:
  a restored ledger can read and prove its own history before it can sign anything out, and giving it
  a key again is a separate, deliberate act.

## The two decisions this still needs from Mike

1. **Who holds the passphrase for an unattended job.** Hourly and unattended means the server must
   reach a key by itself. The options, cheapest first: a file readable only by the pier's user (a
   server compromise reads it); a key held in the environment of a systemd unit (the same, plus it
   shows up in more places); or hourly sealing to a **public key** whose private half never touches
   the server at all, which is the only one of the three where losing the server does not lose the
   backups' secrecy. The third needs the script to learn `openssl pkeyutl` or `age`, which is a small
   change, and it is the one worth doing.
2. **Who may change the schedule, and how a change leaves a trace.** The ledger already has the shape
   for this: switch flips need a separate key and write a receipt (`%switch`, `%set-switch-key`). A
   change to the snapshot schedule should want the same, or it is simply whoever can log into the
   server. Until that is settled, nobody but Mike should be able to edit the unit, and the unit file
   should be in the repo so a change shows up in a diff.

Neither is urgent, because nothing runs yet. Both have to be answered before the first hourly run.
