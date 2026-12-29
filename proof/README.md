# Escrow ledger piece 1: proof (DESIGN.md §13)

Run as root on the server. Decode pipe (turns click's char-code output into lines):
`DECODE='import re,sys;[print("".join(map(chr,map(int,g.split()[:-1])))) for g in re.findall(r"\[([0-9 ]+ 0)\]",sys.stdin.read())]'`

- **Part A** (binzod, `ted/escrow-proof.hoon`):
  `click -c -p /path/to/moon1 "[0 %fyrd [%fhlo-escrow %escrow-proof %noun %noun ~]]" | python3 -c "$DECODE"`
- **Part B** (livehost, unlisted, pokes binzod; `escrow-part-b.hoon` here = `/path/to/escrow-part-b.hoon`):
  `click -k -p -i /path/to/escrow-part-b.hoon /path/to/sampel-binzod | python3 -c "$DECODE"`

**Results, 2026-11-16:** Part A ALL PASS (14/14) on binzod. Part B PASS: livehost refused,
"~sampel-binzod is not on the allow-list", shown on both ships.
