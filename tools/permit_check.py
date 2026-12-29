#!/usr/bin/env python3
"""tools/permit_check.py: an independent ruler for the Withdraw permit.

    The product does not use this.  app/fhlo-escrow builds and signs the
    EIP-712 digest with urbit's own keccak-256 and secp256k1 (zuse), and
    FhloWithdrawal.sol checks it with OpenZeppelin's EIP712 and ECDSA.  This
    file is a third implementation, in pure Python with nothing imported but
    the standard library and tools/keccak.py beside it, so a human -- or a
    shell check with no ship and no chain -- can rebuild the same digest,
    recover the same address, and say OK or BAD.

    It only ever VERIFIES.  It holds no key and signs nothing.

    What it checks, per permit (permit-SPEC.md 2026-12-08 §2):

      1. keccak-256 of the ledger id is the contract's bytes32 id
      2. the EIP-712 domain separator of ("Fhloston Withdrawal","1",chainId,
         verifyingContract)
      3. the Withdraw struct hash, and the 0x1901 digest over the two
      4. ecrecover(digest, v, r, s) -- v as 27/28 or as 0/1 -- is the signer
      5. s is in the lower half of the curve order (EIP-2 / ECDSA.sol);
         a high s is BAD even though it recovers the same address

    Usage:
      permit_check.py selftest                   known vectors, no input
      permit_check.py verify FILE [--signer A]   OK/BAD per PERMIT line
      permit_check.py address KEYFILE            the address of a secret key

    `verify` reads PERMIT lines and ignores every other line, so the raw
    output of ted/permit-proof can be piped straight into it:

      PERMIT id=pw-1 to=0x.. amount=15..0 deadline=1765.. chain=11155111
             contract=0x.. digest=0x.. v=27 r=0x.. s=0x.. signer=0x..

    (one permit per line; `digest` and `signer` are what the ledger claims,
    and both are rebuilt here rather than trusted).  Exit status is 0 only if
    every permit read was OK, so a tamper case is expected to exit 1.
"""
import argparse
import os
import sys

#  tools/keccak.py sits beside this file.  Named explicitly so that
#  `python3 -I` (which drops the script's own directory from the path) still
#  finds it, and so that nothing else on the path can answer for it.
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from keccak import keccak256

#  the EIP-712 domain of the withdrawal vault, fixed by the spec
#
DOMAIN_NAME = "Fhloston Withdrawal"
DOMAIN_VERSION = "1"

WITHDRAW_TYPE = "Withdraw(address to,uint256 amount,bytes32 id,uint256 deadline)"
DOMAIN_TYPE = (
    "EIP712Domain(string name,string version,uint256 chainId,"
    "address verifyingContract)"
)

#  secp256k1
#
P = 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFEFFFFFC2F
N = 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFEBAAEDCE6AF48A03BBFD25E8CD0364141
A = 0
B = 7
GX = 0x79BE667EF9DCBBAC55A06295CE870B07029BFCDB2DCE28D959F2815B16F81798
GY = 0x483ADA7726A3C4655DA4FBFC0E1108A8FD17B448A68554199C47D08FFB10D4B8


def inv(x: int, m: int) -> int:
    return pow(x % m, m - 2, m)


def add_points(p, q):
    """affine addition on y^2 = x^3 + 7 over F_p; None is the point at infinity"""
    if p is None:
        return q
    if q is None:
        return p
    (x1, y1), (x2, y2) = p, q
    if x1 == x2:
        if (y1 + y2) % P == 0:
            return None
        lam = (3 * x1 * x1 + A) * inv(2 * y1, P) % P
    else:
        lam = (y2 - y1) * inv(x2 - x1, P) % P
    x3 = (lam * lam - x1 - x2) % P
    return (x3, (lam * (x1 - x3) - y1) % P)


def mul_point(p, k: int):
    k %= N
    out, cur = None, p
    while k:
        if k & 1:
            out = add_points(out, cur)
        cur = add_points(cur, cur)
        k >>= 1
    return out


def on_curve(p) -> bool:
    if p is None:
        return False
    x, y = p
    return (y * y - x * x * x - A * x - B) % P == 0


def address_of(point) -> str:
    """the ethereum address of an uncompressed public key: last 20 bytes of
    keccak-256 over x||y, big-endian, 32 bytes each"""
    x, y = point
    raw = x.to_bytes(32, "big") + y.to_bytes(32, "big")
    return "0x" + keccak256(raw)[-20:].hex()


def priv_to_address(priv: int) -> str:
    if not 0 < priv < N:
        raise ValueError("secret key out of curve order")
    return address_of(mul_point((GX, GY), priv))


def recover(digest: bytes, v: int, r: int, s: int):
    """ecrecover.  v is the recovery id 0..3 here; 27/28 is normalised by the
    caller.  Returns the address, or None if no point answers."""
    if v > 3 or not 0 < r < N or not 0 < s < N:
        return None
    x = r + N if v >= 2 else r
    if x >= P:
        return None
    ysq = (pow(x, 3, P) + B) % P
    beta = pow(ysq, (P + 1) // 4, P)
    if beta * beta % P != ysq:
        return None                     # r is not the x of any curve point
    y = beta if (beta & 1) == (v & 1) else P - beta
    big_r = (x, y)
    if not on_curve(big_r):
        return None
    z = int.from_bytes(digest, "big")
    #  Q = r^-1 (s*R - z*G)
    q = mul_point(add_points(mul_point(big_r, s), mul_point((GX, GY), N - z % N)), inv(r, N))
    if q is None:
        return None
    return address_of(q)


#  EIP-712
#
def hash_type(text: str) -> bytes:
    return keccak256(text.encode())


def word(n: int) -> bytes:
    return n.to_bytes(32, "big")


def domain_separator(chain_id: int, verifying_contract: int) -> bytes:
    return keccak256(
        hash_type(DOMAIN_TYPE)
        + keccak256(DOMAIN_NAME.encode())
        + keccak256(DOMAIN_VERSION.encode())
        + word(chain_id)
        + word(verifying_contract)
    )


def id_hash(ledger_id: str) -> bytes:
    """the contract's bytes32 id: keccak-256 of the ledger's own id text.
    The ledger id is a @t cord of any length; keccak gives the contract a
    fixed 32 bytes and keeps `used[id]` one-to-one with the ledger."""
    return keccak256(ledger_id.encode())


def struct_hash(to: int, amount: int, ident: bytes, deadline: int) -> bytes:
    return keccak256(
        hash_type(WITHDRAW_TYPE) + word(to) + word(amount) + ident + word(deadline)
    )


def permit_digest(chain_id, verifying_contract, to, amount, ident, deadline) -> bytes:
    return keccak256(
        b"\x19\x01"
        + domain_separator(chain_id, verifying_contract)
        + struct_hash(to, amount, ident, deadline)
    )


#  one permit, as a PERMIT line gives it
#
FIELDS = ("id", "to", "amount", "deadline", "chain", "contract", "digest", "v", "r", "s")


def parse_line(line: str) -> dict:
    """the key=value fields of one PERMIT line (the word PERMIT itself aside)"""
    out = {}
    for part in line.split()[1:]:
        if "=" not in part:
            raise ValueError(f"not a key=value field: {part!r}")
        k, val = part.split("=", 1)
        out[k] = val
    return out


def read_permits(text: str):
    """every PERMIT line, gathered into one record per `id`.

    A ship's console wraps a long line, so ted/permit-proof prints each
    permit over several short PERMIT lines that all carry the same `id=`.
    Lines are merged in the order they are read, each line is read from the
    word PERMIT onward (the console prefixes its prompt and its echo of the
    dojo line), and anything with no PERMIT in it is ignored -- so the raw
    output of a proof run can be piped in whole."""
    recs, order = {}, []
    for num, line in enumerate(text.splitlines(), 1):
        #  from the word PERMIT onward: a ship's console puts its own prompt
        #  and the line it is echoing in front of what a thread prints
        at = line.find("PERMIT ")
        if at < 0:
            continue
        fields = parse_line(line[at:])
        key = fields.get("id")
        if key is None:
            raise ValueError(f"line {num}: a PERMIT line with no id=")
        if key not in recs:
            recs[key], _ = {"_line": num}, order.append(key)
        recs[key].update(fields)
    return [(k, recs[k]) for k in order]


def as_int(text: str) -> int:
    t = text.replace(".", "").replace("_", "")       # urbit prints 1.000, C prints 1_000
    return int(t, 16) if t.lower().startswith("0x") else int(t, 10)


def check_permit(f: dict, signer: str = None):
    """returns (ok, reason).  Everything the line claims is rebuilt, not
    trusted: the id hash, the digest, and the address behind v/r/s."""
    missing = [k for k in FIELDS if k not in f]
    if missing:
        return False, f"missing field(s): {', '.join(missing)}"
    want = signer or f.get("signer")
    if not want:
        return False, "no signer to check against"
    want_signer = as_int(want)
    to, amount = as_int(f["to"]), as_int(f["amount"])
    deadline, chain = as_int(f["deadline"]), as_int(f["chain"])
    contract = as_int(f["contract"])
    v, r, s = as_int(f["v"]), as_int(f["r"]), as_int(f["s"])
    #  nothing in a permit is negative or wider than its ABI slot, so a line
    #  that says otherwise is BAD rather than an error
    for name, val, bits in (("to", to, 160), ("amount", amount, 256),
                            ("id", 0, 256), ("deadline", deadline, 256),
                            ("chain", chain, 256), ("contract", contract, 160),
                            ("v", v, 8), ("r", r, 256), ("s", s, 256)):
        if not 0 <= val < (1 << bits):
            return False, f"{name} is not a {bits}-bit unsigned value: {val}"
    ident = id_hash(f["id"])
    if "id-hash" in f and as_int(f["id-hash"]) != int.from_bytes(ident, "big"):
        return False, f"id hash is not keccak-256 of {f['id']!r}"
    digest = permit_digest(chain, contract, to, amount, ident, deadline)
    claimed = as_int(f["digest"])
    if claimed != int.from_bytes(digest, "big"):
        return False, f"digest is not the EIP-712 digest of these fields (rebuilt 0x{digest.hex()})"
    #  v: 27/28 as the contract takes it, or 0/1 as a raw recovery id
    if v in (27, 28):
        rec = v - 27
    elif v in (0, 1):
        rec = v
    else:
        return False, f"v is {v}, not 27/28 or 0/1"
    if not 0 < r < N:
        return False, "r is not in the curve order"
    if not 0 < s < N:
        return False, "s is not in the curve order"
    #  EIP-2: only the lower half of the order, so a signature is unique
    if s > N // 2:
        return False, "s is in the upper half of the curve order (high s)"
    got = recover(digest, rec, r, s)
    if got is None:
        return False, "no address recovers from this signature"
    if as_int(got) != want_signer:
        return False, f"recovered {got}, not the signer 0x{want_signer:040x}"
    return True, f"{got} signed {f['id']} -> {f['to']} {f['amount']} by {deadline}"


def verify(path: str, signer: str = None) -> int:
    text = sys.stdin.read() if path == "-" else open(path).read()
    try:
        permits = read_permits(text)
    except ValueError as err:
        print(f"BAD  unreadable: {err}")
        return 1
    bad = 0
    for key, f in permits:
        try:
            ok, why = check_permit(f, signer)
        except (ValueError, KeyError) as err:
            ok, why = False, f"unreadable: {err}"
        print(f"{'OK  ' if ok else 'BAD '} {key}: {why}")
        bad += 0 if ok else 1
    if not permits:
        print("BAD  no PERMIT lines found")
        return 1
    print(f"{len(permits)} permit(s), {len(permits) - bad} OK, {bad} BAD")
    return 1 if bad else 0


#  known vectors.
#
#    1-3   keccak-256: the two NIST test strings and a selector everybody
#          knows, which pin tools/keccak.py (keccak, not SHA3 -- different
#          padding) and the byte order it reads a string in
#    4     the published EIP712Domain typehash, which pins the domain type
#          string character for character
#    5     the published Withdraw typehash of this spec
#    6     the worked example from EIP-712 itself: its signature over its
#          published digest must recover its published address.  Nothing but
#          the right digest and the right recovery lands on that address, so
#          this one vector pins ++recover whole
#    7     the same example's secret key, keccak-256('cow'), must multiply up
#          to the same address -- the curve, not the recovery
#    8-10  a signature that is sound but not canonical: s flipped into the
#          upper half recovers the same address, and is refused anyway
#          (EIP-2), as is a v that is neither 27/28 nor 0/1
#    11    one whole permit this ledger really signed, on the fake ship ~nec
#          on 2026-12-08, with the throwaway test key of permit-SPEC.md §4.
#          Hoon built and signed it, Solidity's rules accept it, and this
#          file rebuilds every field of it from the ledger id up
#
DOMAIN_TYPEHASH = 0x8B73C3C69BB8FE3D512ECC4CF759CC79239F7B179B0FFACAA9A75D522B39400F
WITHDRAW_TYPEHASH = 0xFCB8C467D33CD0AB1ADB038FC9EC16C15B0D0FCD1F7130E14C8D9D0AA03E6AF8

#  EIP-712's own example (the "Cow" Mail message): digest, signature, signer
#
MAIL_DIGEST = bytes.fromhex("be609aee343fb3c4b28e1df9e632fca64fcfaede20f02e86244efddf30957bd2")
MAIL_V = 28
MAIL_R = 0x4355C47D63924E8A72E509B65029052EB6C299D53A04E167C5775FD466751C9D
MAIL_S = 0x07299936D304C153F6443DFA05F40FF007D72911B6F72307F996231605B91562
COW_ADDRESS = "0xcd2a3d9f938e13cd947ec05abc7fe734df8dd826"

#  a real permit, as ted/permit-proof printed it on the fake ship ~nec on
#  2026-12-08: a withdrawal of 15 FHLO to a test wallet (on a game-side branch), signed
#  by the throwaway test key of permit-SPEC.md §4 (whose address is in the
#  record and whose secret is in no repo).  The chain is 31.337 and the vault
#  address is made up, so this permit could never be paid on a real network.
#
LEDGER_PERMIT = (
    "PERMIT id=pw-1 to=0xc0ff.ee00.0000.0000.0000.0000.0000.0000.0000.0001 amount=15000000000000000000\n"
    "PERMIT id=pw-1 deadline=1797365753 chain=31337 v=27\n"
    "PERMIT id=pw-1 contract=0xfade.0000.0000.0000.0000.0000.0000.0000.0000.0001 signer=0x96ec.a4a5.3154.5f85.261f.2d6d.091f.869f.766d.8ed0\n"
    "PERMIT id=pw-1 id-hash=0x42a4.8fdb.d248.577c.9c8c.18ff.83b1.fabf.4ead.613b.a88f.4292.1835.f7f0.936b.66e5\n"
    "PERMIT id=pw-1 digest=0x903a.d51a.3e9a.4806.2646.1ac2.afb0.cfb6.af45.c591.b27c.3027.b687.f2fa.e706.67e0\n"
    "PERMIT id=pw-1 r=0xa454.debd.b419.7caa.2131.a8de.3dfd.dbb8.17be.9497.6665.c6de.7313.4736.69c7.520b\n"
    "PERMIT id=pw-1 s=0x74b7.caae.8ee1.5044.a0fd.29a9.2761.8aef.79a1.2f74.e31e.b198.9e2b.f04f.ebda.49e8\n")


def synthetic(**over):
    """a permit line whose digest is right, so the checks past the digest can
    be reached one at a time"""
    f = {"id": "pw-1", "to": "0xc0ffee0000000000000000000000000000000001",
         "amount": "15000000000000000000", "deadline": "1765324800",
         "chain": "11155111", "contract": "0x00000000000000000000000000000000000000aa",
         "v": "27", "r": hex(MAIL_R), "s": hex(MAIL_S), "signer": COW_ADDRESS}
    f.update(over)
    f["digest"] = "0x" + permit_digest(
        as_int(f["chain"]), as_int(f["contract"]), as_int(f["to"]),
        as_int(f["amount"]), id_hash(f["id"]), as_int(f["deadline"])).hex()
    return f


def selftest() -> int:
    cases = []

    def case(name, got, want):
        cases.append((name, got == want, got, want))

    case("keccak-256 of the empty string", keccak256(b"").hex(),
         "c5d2460186f7233c927e7db2dcc703c0e500b653ca82273b7bfad8045d85a470")
    case("keccak-256 of 'abc'", keccak256(b"abc").hex(),
         "4e03657aea45a94fc7d47ba826c8d667c0d1e6e33a64a036ec44f58fa12d6c45")
    case("selector of transfer(address,uint256)",
         "0x" + keccak256(b"transfer(address,uint256)").hex()[:8], "0xa9059cbb")
    case("EIP712Domain typehash", int.from_bytes(hash_type(DOMAIN_TYPE), "big"),
         DOMAIN_TYPEHASH)
    case("Withdraw typehash", int.from_bytes(hash_type(WITHDRAW_TYPE), "big"),
         WITHDRAW_TYPEHASH)
    case("the EIP-712 example signature recovers its published signer",
         recover(MAIL_DIGEST, MAIL_V - 27, MAIL_R, MAIL_S), COW_ADDRESS)
    case("that example's secret key multiplies up to the same address",
         priv_to_address(int.from_bytes(keccak256(b"cow"), "big")), COW_ADDRESS)
    high_s = N - MAIL_S
    case("s flipped into the upper half recovers the same address",
         recover(MAIL_DIGEST, (MAIL_V - 27) ^ 1, MAIL_R, high_s), COW_ADDRESS)
    case("a high s is BAD", check_permit(synthetic(s=hex(high_s)))[1],
         "s is in the upper half of the curve order (high s)")
    case("a v of 29 is BAD", check_permit(synthetic(v="29"))[1],
         "v is 29, not 27/28 or 0/1")
    if LEDGER_PERMIT is None:
        cases.append(("one permit this ledger signed (not recorded yet)", False,
                      "no vector", "a PERMIT record from ted/permit-proof"))
    else:
        f = read_permits(LEDGER_PERMIT)[0][1]
        case("one permit this ledger signed", check_permit(f)[0], True)
        case("the same permit with one chip more is BAD",
             check_permit(dict(f, amount=str(as_int(f["amount"]) + 1)))[0], False)
        case("the same permit held to another signer is BAD",
             check_permit(f, signer=COW_ADDRESS)[0], False)

    bad = 0
    for name, ok, got, want in cases:
        print(f"{'PASS' if ok else 'FAIL'}  {name}")
        if not ok:
            print(f"      got  {got}\n      want {want}")
            bad += 1
    print(f"{len(cases)} vectors, {len(cases) - bad} pass, {bad} fail")
    print("ALL PASS" if not bad else "FAIL")
    return 1 if bad else 0


def main() -> int:
    ap = argparse.ArgumentParser(description="check a Withdraw permit without a ship or a chain")
    sub = ap.add_subparsers(dest="cmd", required=True)
    sub.add_parser("selftest", help="known vectors only")
    v = sub.add_parser("verify", help="OK/BAD for every PERMIT line in FILE ('-' for stdin)")
    v.add_argument("file")
    v.add_argument("--signer", help="the address to hold every permit to, instead of the line's own")
    a = sub.add_parser("address", help="the address of a secret key held in a file")
    a.add_argument("keyfile")
    args = ap.parse_args()
    if args.cmd == "selftest":
        return selftest()
    if args.cmd == "verify":
        return verify(args.file, args.signer)
    with open(args.keyfile) as fd:
        print(priv_to_address(as_int(fd.read().strip())))
    return 0


if __name__ == "__main__":
    sys.exit(main())
