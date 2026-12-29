#!/usr/bin/env python3
"""tools/ledger-eval.py: run the REAL escrow agent in `urbit eval` -- no pier, no ship.

Reads a Hoon expression from stdin and evaluates it with these in its subject: `ag`, the compiled
app/fhlo-escrow agent core, plus sur/ and lib/fhlo-escrow and zuse.  The expression makes a wall
(a list of tapes), printed one per line.  tools/sepolia-proof.mjs is its caller.

The input may hold the Sepolia TEST signer's key, so it comes on stdin and never in argv, and
nothing that fails is printed before every long hex number in it is blanked.
"""
import importlib, os, re, subprocess, sys, tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
hc = importlib.import_module("hoon-check")
#  parsing is most of the time an eval takes, so the lines that are only a comment go in blank
_body = hc.body
hc.body = lambda src: re.sub(r"(?m)^[ \t]*::.*$", "", _body(src))


def main():
    prog = hc.build(("app", "fhlo-escrow"))
    prog += ("\n=/  fhlo-sub"
             "\n  %+  slop  (fhlo-face `%ag fhlo-top)"
             "\n  %+  slop  (~(got by fhlo-built) [%lib %fhlo-escrow])"
             "\n  (slop (~(got by fhlo-built) [%sur %fhlo-escrow]) fhlo-zuse)"
             "\n=/  fhlo-chk  (slap fhlo-sub (fhlo-par " + hc.cord(sys.stdin.read()) + "))"
             "\n=/  fhlo-out  ;;(wall q.fhlo-chk)"
             "\n(crip (zing (turn fhlo-out |=(l=tape (weld l \"@@@\")))))\n")
    #  a file, not a pipe: once a pipe is full (64 KB) `urbit eval` drops text from the middle of what
    #  it prints and still exits 0.  The file has no name, so nothing is left behind.
    with tempfile.TemporaryFile() as f:
        p = subprocess.run([hc.URBIT, "eval"], input=prog.encode(), stdout=f, stderr=subprocess.PIPE)
        f.seek(0)
        printed = f.read()
    clean = lambda b: re.sub(r"\x1b\[[0-9;]*m", "", b.decode(errors="replace"))
    out = clean(printed)
    m = re.search(r"'(.*@@@)'", out, re.S)
    if p.returncode != 0 or not m:
        text = re.sub(r"[0-9a-fA-F.\s]{40,}", " <hex blanked> ", out + clean(p.stderr))
        print(text[-3000:], file=sys.stderr)
        return 1
    for l in m.group(1).replace("\\'", "'").replace("\\\\", "\\").split("@@@"):
        if l:
            print(l)
    return 0


if __name__ == "__main__":
    sys.exit(main())
