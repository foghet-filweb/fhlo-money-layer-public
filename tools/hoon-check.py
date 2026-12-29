#!/usr/bin/env python3
"""tools/hoon-check.py: compile this desk's Hoon and run its test gens with `urbit eval`, no pier.

A fake ship needs 2,500 MB available to boot; `urbit eval` needs under 100 MB. This builds each
file the way Clay's builder does (the /- and /+ imports become faces, or are exposed with *, and
the file's top-level hoons are composed with =>), slaps it against zuse, and for a %say gen slams
it with a fixed sample and prints what it returns. Nothing runs on a ship and nothing is poked.

    python3 -I tools/hoon-check.py FILE...        e.g. desk/app/fhlo-escrow.hoon (paths from the repo root)

Each FILE is compiled with everything it imports (from this repo; sur/fhloston.hoon and the base
libs are this desk's copies). A gen is run; an app, lib, sur or mar is only compiled. One urbit
eval per FILE. Exit 1 if any fails. --compile only compiles gens too (for the TEST ONLY gens that
scry a live ship's agents).
"""
import os
import re
import subprocess
import sys

# this repo keeps its desk under desk/, so HERE is the DESK root, not the repo root
HERE = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "desk")
URBIT = os.environ.get("URBIT", "/path/to/urbit")


def path_of(kind, name):
    return os.path.join(HERE, kind, name + ".hoon")


def imports(src):
    """[(kind, face or None for *, name)] from the /- and /+ lines"""
    out = []
    for line in src.splitlines():
        m = re.match(r"^/([-+])\s+(.*)$", line)
        if not m:
            continue
        kind = "sur" if m.group(1) == "-" else "lib"
        for item in m.group(2).split(","):
            item = item.strip()
            if not item:
                continue
            if item.startswith("*"):
                out.append((kind, None, item[1:]))
            elif "=" in item:
                f, n = item.split("=", 1)
                out.append((kind, f, n))
            else:
                out.append((kind, item, item))
    return out


def body(src):
    return "\n".join(l for l in src.splitlines() if not re.match(r"^/[-+=*~$%]", l))


def cord(s):
    """the source as a cord, sent as one line of hex and decoded in linear time (Hoon's hex
    rule is quadratic, and a multi-line cord literal doesn't parse)"""
    n = int.from_bytes(s.encode(), "little")
    return ("^-(@t (rep 2 (flop (turn (trip '" + format(n, "x") + "') "
            "|=(c=@t ?:((lte c '9') (sub c '0') (sub c 87)))))))")


def build(top):
    """Hoon that leaves the vase of top in fhlo-top, every import built once"""
    order, seen = [], set()

    def visit(kind, name):
        if (kind, name) in seen:
            return
        seen.add((kind, name))
        src = open(path_of(kind, name)).read()
        for k, _, n in imports(src):
            visit(k, n)
        order.append((kind, name, src))

    kind, name = top
    visit(kind, name)
    prog = [
        "=/  fhlo-zuse=vase  !>(..zuse)",
        "=/  fhlo-par",
        "  |=  t=@t",
        "  ^-  hoon",
        "  [%tssg (rash t (ifix [gay gay] (most gap tall:vast)))]",
        "=/  fhlo-face",
        "  |=  [f=(unit term) v=vase]",
        "  ^-  vase",
        "  ?~(f v [[%face u.f p.v] q.v])",
        "=/  fhlo-built=(map [@tas @tas] vase)  ~",
    ]
    for k, n, src in order:
        subj = "fhlo-zuse"
        for ik, f, iname in imports(src):
            face = "~" if f is None else "`%" + f
            subj = f"(slop ({'fhlo-face'} {face} (~(got by fhlo-built) [%{ik} %{iname}])) {subj})"
        prog.append(f"=.  fhlo-built")
        prog.append(f"  %+  ~(put by fhlo-built)  [%{k} %{n}]")
        prog.append(f"  (slap {subj} (fhlo-par {cord(body(src))}))")
    prog.append(f"=/  fhlo-top=vase  (~(got by fhlo-built) [%{kind} %{name}])")
    return "\n".join(prog)


def check(f, run=True):
    rel = os.path.relpath(os.path.abspath(f), HERE)
    kind, name = rel.split("/", 1)
    name = name[: -len(".hoon")]
    prog = build((kind, name))
    if kind == "gen" and run:
        prog += ("\n=/  fhlo-out  (slam (slot 3 fhlo-top) !>([[~2026.11.29 `@uvJ`(shaz 'fhloston-draw-check') *beak] ~ ~]))"
                 "\n(crip ~(ram re (sell (slot 3 fhlo-out))))\n")
    else:
        prog += "\n'compiled'\n"
    p = subprocess.run([URBIT, "eval"], input=prog.encode(), capture_output=True)
    clean = lambda b: re.sub(r"\x1b\[[0-9;]*m", "", b.decode(errors="replace"))
    out, err = clean(p.stdout), clean(p.stderr)
    keep = lambda t: "\n".join(l for l in t.splitlines()
                               if l.strip() and not re.match(r"^(lite:|loom:|eval \(run\):)", l))
    res = keep(out + "\n" + err)
    ok = p.returncode == 0 and "bail" not in out + err and bool(keep(out).strip())
    if kind == "gen" and run:
        ok = ok and "FAIL" not in res
    print(("PASS  " if ok else "FAIL  ") + rel)
    print("      " + res[-4000:].replace("\n", "\n      "))
    return ok


def main():
    files = [a for a in sys.argv[1:] if a != "--compile"]
    run = "--compile" not in sys.argv[1:]
    if not files:
        sys.exit(__doc__)
    bad = sum(0 if check(f, run) else 1 for f in files)
    print("PASS  all" if bad == 0 else f"FAIL  {bad} file(s)")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
