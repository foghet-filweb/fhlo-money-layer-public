# Provenance note: is any tocwex code in the FHLO contracts?

Written 26 December 2026 (UTC) for Neal's audit, by a Claude Code session. This is evidence, not legal advice.

## Result

**No copied tocwex code was found.** Between every version of our Solidity and every version of the Solidity tocwex
wrote, the longest identical stretch is **10 tokens**, and it is Solidity's own wording:
`() external view returns (address);`. No comment shares even four words in a row with theirs.

**But this was not a clean-room build, and the scan cannot make it one.** The session that wrote the first
`FhloToken.sol` had read tocwex's token contract, in full, about an hour and a half earlier. See "The caveat" below.

## What was compared

| | Source | Amount |
| --- | --- | --- |
| Ours | `contracts/` on `fhlo-mint-contract` (370497d) and `reserve-auction` (917ca72), every version in their history, tests included | 17 file versions, 7,258 tokens |
| Theirs | `tocwex/syndicate-contracts` (master 4af2219), all branches and tags, every version of every `.sol` file outside `lib/` | 209 file versions, 267,096 tokens |
| Theirs | `tocwex/slab` (develop 53d4186), all branches | holds no Solidity |

Both tocwex repos are GPLv3. They were cloned fresh, outside every repo of ours, and nothing in them was run.

## Method and tools

1. **`tools/provenance-scan.py`**, written for this check. It splits code into tokens, drops comments, and lists the
   stretches two sets of files share. It runs three ways: tokens as written; tokens with every name, number and
   string blanked, so that renaming does not hide a copy; and the words of the comments.
   `tools/provenance-extract.py` pulls the file versions out of git.
2. **jscpd 4.0.5**, a public copy detector. That version has no Solidity mode, so it read the files as JavaScript.
3. **Git object hashes**, to find whole files shared byte for byte.
4. **Session transcripts** on the build machine, to see who had read what.

**Do the tools work?** As a test, tocwex's own mint function was placed in a scratch copy of our token. jscpd and
the as-written scan both found it. With its names changed, the as-written scan missed it, and the blanked scan still
found all 88 tokens.

## Findings

| Check | Result |
| --- | --- |
| jscpd, 50, 25 and 15 tokens (current files); 25 and 15 (all versions) | 0 matches |
| Tokens as written | longest 10; 7 different stretches of 7 or more |
| Names blanked, import lines left out | longest 23 |
| Names blanked, import lines included | longest 39: a list of import lines |
| Comments, 4 or more words in a row | 0 |
| `FhloToken.sol` alone, as written | longest 10: the interface wording above |
| `FhloToken.sol` alone, names blanked | longest 19: two one-line view functions in an interface |
| Whole Solidity files shared | none |

**The 23-token stretch** is a constructor storing its arguments one after another (`FhloReserve.sol` against an old
version of tocwex's token). The others over 20 are also lists of assignments or declarations, or one-line view
functions. By the same measure our code shares longer stretches, up to 36 tokens, with a project it has
nothing to do with (tokenbound), so 23 is ordinary background. The full list is in
`proof/provenance-scan-20261226.txt`.

**Two likenesses a reader may notice:**
- Both projects have an interface named `IAzimuth`. That is the name of the Urbit contract on Ethereum. Ours
  declares `getOwner(uint32)`; tocwex's declares `owner()`. They share no function.
- Both have a setting that changes only after a wait: tocwex's fee, our reserve price and payment token. The idea
  is common and the code differs. Theirs waits a number of blocks and then needs a second call. Ours waits 30 days,
  to a day boundary, and takes effect by itself.

## Standard library code, kept apart

- **We import** OpenZeppelin 5.6.1 (MIT) and copy none of it into `contracts/`. The copy we compile with matches the
  published npm package byte for byte.
- **tocwex's `lib/`** was left out of "theirs" because tocwex did not write it. Its OpenZeppelin contracts are
  identical to OpenZeppelin's own commit 76eee35 (25 March 2022), and its forge-std sources to forge-std's own
  commit b5a8691. tocwex did not alter either one. Its third library, tokenbound, is only a link; we fetched the linked commit
  to compare against.
- **Our closest match to any library** is `contracts/test/MockFHLO.sol`, a test stand-in that is never deployed. Its
  body is the usual "anyone may mint" mock, and 23 tokens are identical to tokenbound's `MockERC20.sol` (marked
  MIT). It was written on 13 December, ten days before the first reading of the tocwex repos on
  record here.
- **Outside the contracts,** seven small Urbit files in `desk/` are byte-identical to files in Slab: `txt-diff`,
  `bill`, `kelvin`, `mime` and `noun` in `mar/`, and `default-agent` and `skeleton` in `lib/`. All seven are in
  Urbit's own public repo (MIT), so they are Urbit's files, not tocwex's.
- **Our scripts and the pause page** were also compared with Slab's web code. As written, four stretches of 14 or
  more tokens match, the longest 17: the common pattern for putting commas in a number (matched twice), the pattern for an
  Ethereum address, and the opening tags of a web page.

## History of the mint contract

Every commit is from one GitHub account, `foghet-filweb`, and was written by Claude Code sessions, as the commit
messages say. So "who" below means which session. Times are UTC.

| When | Commit | What |
| --- | --- | --- |
| 24 Dec 00:01-00:03 | none | A session clones and reads both tocwex repos, for a study of whether to use Slab |
| 24 Dec 01:36 | none | Mike's decision reaches the same session: "Let's make our own code." |
| 24 Dec 01:39 | ded1bb2 | That session adds `FhloToken.sol`: one import and a constructor that mints everything to one address |
| 24 Dec 01:41 | 370497d | Proof of the Sepolia test mint. The branch `fhlo-mint-contract` ends here |
| 24 Dec 21:57 | 1196580 | A different session, on `reserve-auction`, splits the mint in two and adds `FhloReserve.sol` and `FhloAuction.sol` |

`reserve-auction` contains all of `fhlo-mint-contract`. Git's copy detection marks every contract as newly
added, none as copied from another file in the repo. `FhloWithdrawal.sol` came from an earlier branch of our own
(d7b11bb, 9 December). It, `FhloDeposit.sol`, `FhloTopUp.sol` and `TestFHLO.sol` were first committed before the
tocwex repos were opened; the deposit and top-up contracts were edited after.

## The caveat

- On 23 December, Pacific time (24 December, 00:01 UTC), a worker session (b53abffc) read tocwex's code. That
  included the whole of `SyndicateTokenV1.sol` and the deployer. **The same session wrote `FhloToken.sol` at 01:38
  UTC, with that reading still in its working memory.** Its proof file said at the time that the writer had read
  the contracts the same day (`proof/mint-contract-20261224.txt`).
- What it wrote does the opposite of what it had read. tocwex's token has an owner, a fee, later minting and a
  supply cap that can be set. Ours has none of these: it is OpenZeppelin's ERC-20 and one constructor.
- The session that wrote the reserve and auction contracts and the present form of the mint (c096a0ae) ran no command
  that opened tocwex's source, and tocwex's token source is not in its transcript. It did work from our notes, which
  describe tocwex's design in our own words.
- The session that ran this check has read tocwex's code too, and should not write FHLO contract code.

## Limits

- The scan finds copied text and copied structure. It cannot find a borrowed idea, or prove what a writer had in mind.
- Transcripts cover only sessions kept on this one machine. An AI model may also have met public code in training,
  and no scan of ours can rule that out.
- Only public branches and tags of the tocwex repos were seen. Our Hoon was checked only for whole identical files.
- If proof of independence is ever needed, the stronger course is for someone who has not read tocwex's code to
  rewrite `FhloToken.sol` from the spec. It has about ten lines of logic.

## To repeat it

Clone the two tocwex repos into an empty folder outside our repos. Run `tools/provenance-extract.py` on each
repo, then `tools/provenance-scan.py <exact|norm|comments> <shortest run> <ours> <theirs> [libraries]`. Set
`NOIMPORT=1` to leave out import lines, and `OURSONLY=1` before saving any output in this repo.
