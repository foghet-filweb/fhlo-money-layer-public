#!/usr/bin/env python3
"""keccak-256 and ABI helpers: an independent ruler for the chain read.

The product does not use this.  app/fhlo-airdrop builds its call data with
urbit's own ++encode-call (keccak-256 in zuse), and this file exists only so a
human, or a shell check, can work out the same selectors and call data without
a ship and compare.  Node's "sha3-256" is NOT keccak-256 -- different padding --
so there is nothing on this server to borrow.
"""
import sys

RC = [0x0000000000000001, 0x0000000000008082, 0x800000000000808A, 0x8000000080008000,
      0x000000000000808B, 0x0000000080000001, 0x8000000080008081, 0x8000000000008009,
      0x000000000000008A, 0x0000000000000088, 0x0000000080008009, 0x000000008000000A,
      0x000000008000808B, 0x800000000000008B, 0x8000000000008089, 0x8000000000008003,
      0x8000000000008002, 0x8000000000000080, 0x000000000000800A, 0x800000008000000A,
      0x8000000080008081, 0x8000000000008080, 0x0000000080000001, 0x8000000080008008]
ROT = [[0, 36, 3, 41, 18], [1, 44, 10, 45, 2], [62, 6, 43, 15, 61],
       [28, 55, 25, 21, 56], [27, 20, 39, 8, 14]]
M = (1 << 64) - 1


def rol(x, n):
    n %= 64
    return ((x << n) | (x >> (64 - n))) & M


def keccak_f(a):
    for rnd in range(24):
        c = [a[x][0] ^ a[x][1] ^ a[x][2] ^ a[x][3] ^ a[x][4] for x in range(5)]
        d = [c[(x - 1) % 5] ^ rol(c[(x + 1) % 5], 1) for x in range(5)]
        for x in range(5):
            for y in range(5):
                a[x][y] ^= d[x]
        b = [[0] * 5 for _ in range(5)]
        for x in range(5):
            for y in range(5):
                b[y][(2 * x + 3 * y) % 5] = rol(a[x][y], ROT[x][y])
        for x in range(5):
            for y in range(5):
                a[x][y] = b[x][y] ^ ((~b[(x + 1) % 5][y]) & b[(x + 2) % 5][y] & M)
        a[0][0] ^= RC[rnd]
    return a


def keccak256(data: bytes) -> bytes:
    rate = 136                                  # 1088 bits, for a 256-bit digest
    pad = bytearray(data)
    pad.append(0x01)                            # keccak padding, not SHA3's 0x06
    while len(pad) % rate != 0:
        pad.append(0x00)
    pad[-1] |= 0x80
    a = [[0] * 5 for _ in range(5)]
    for off in range(0, len(pad), rate):
        blk = pad[off:off + rate]
        for i in range(rate // 8):
            w = int.from_bytes(blk[i * 8:(i + 1) * 8], "little")
            a[i % 5][i // 5] ^= w
        a = keccak_f(a)
    out = b""
    for i in range(4):
        out += a[i % 5][i // 5].to_bytes(8, "little")
    return out[:32]


def selector(sig: str) -> str:
    return "0x" + keccak256(sig.encode()).hex()[:8]


def call_uint32(sig: str, n: int) -> str:
    return selector(sig) + "%064x" % n


if __name__ == "__main__":
    if len(sys.argv) == 2:
        print(selector(sys.argv[1]))
    elif len(sys.argv) == 3:
        print(call_uint32(sys.argv[1], int(sys.argv[2])))
    else:
        print("usage: keccak.py '<signature>' [uint32 argument]", file=sys.stderr)
        sys.exit(1)
