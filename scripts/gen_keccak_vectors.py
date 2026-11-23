"""Generate independent Keccak-f[1600] test vectors."""
from pathlib import Path
import hashlib

MASK = (1 << 64) - 1

RHO = [
    0, 1, 62, 28, 27, 36, 44, 6, 55, 20,
    3, 10, 43, 25, 39, 41, 45, 15, 21, 8,
    18, 2, 61, 56, 14
]

RC = [
    0x0000000000000001, 0x0000000000008082,
    0x800000000000808A, 0x8000000080008000,
    0x000000000000808B, 0x0000000080000001,
    0x8000000080008081, 0x8000000000008009,
    0x000000000000008A, 0x0000000000000088,
    0x0000000080008009, 0x000000008000000A,
    0x000000008000808B, 0x800000000000008B,
    0x8000000000008089, 0x8000000000008003,
    0x8000000000008002, 0x8000000000000080,
    0x000000000000800A, 0x800000008000000A,
    0x8000000080008081, 0x8000000000008080,
    0x0000000080000001, 0x8000000080008008
]

def rotl(v, n):
    if n == 0:
        return v
    return ((v << n) | (v >> (64 - n))) & MASK

def keccak_round(a, r):
    c = [
        a[x] ^ a[x+5] ^ a[x+10] ^ a[x+15] ^ a[x+20]
        for x in range(5)
    ]

    d = [
        c[(x+4)%5] ^ rotl(c[(x+1)%5], 1)
        for x in range(5)
    ]

    t = [
        a[x+5*y] ^ d[x]
        for y in range(5)
        for x in range(5)
    ]

    b = [0] * 25
    for y in range(5):
        for x in range(5):
            b[y+5*((2*x+3*y)%5)] = rotl(
                t[x+5*y], RHO[x+5*y]
            )

    z = [
        b[x+5*y] ^
        ((~b[(x+1)%5+5*y]) & b[(x+2)%5+5*y])
        for y in range(5)
        for x in range(5)
    ]

    z = [v & MASK for v in z]
    z[0] ^= RC[r]
    return z

def keccak_f(a):
    for r in range(24):
        a = keccak_round(a, r)
    return a

def shake_one_block(message, rate, n=32):
    assert len(message) < rate and n <= rate

    buf = bytearray(rate)
    buf[:len(message)] = message
    buf[len(message)] ^= 0x1f
    buf[-1] ^= 0x80

    lanes = [
        int.from_bytes(buf[8*i:8*i+8], 'little')
        for i in range(rate//8)
    ]
    lanes += [0] * (25-len(lanes))

    return b''.join(
        v.to_bytes(8, 'little') for v in keccak_f(lanes)
    )[:n]

# Validate the reference against four SHAKE test vectors.
for name, rate in [
    ('shake_128', 168),
    ('shake_256', 136)
]:
    for msg in [b'', b'abc']:
        expected = getattr(hashlib, name)(msg).digest(32)
        assert shake_one_block(msg, rate) == expected, (
            name, msg
        )

print("PASS: Python reference matches 4 SHAKE KATs")

# Three input states: zero, one bit, byte pattern.
vectors = [
    [0] * 25,
    [1] + [0] * 24,
    [
        int.from_bytes(
            bytes(range(8*i, 8*i+8)), 'little'
        )
        for i in range(25)
    ]
]

def pack_lanes(lanes):
    # lane 0 is the least-significant 64 bits in Verilog.
    return ''.join(f'{v:016x}' for v in reversed(lanes))

out = Path("tb/keccak/vectors")
out.mkdir(parents=True, exist_ok=True)

data_files = [
    ("input.hex", [
        pack_lanes(v) for v in vectors
    ]),
    ("round0_expected.hex", [
        pack_lanes(keccak_round(v, 0))
        for v in vectors
    ]),
    ("f1600_expected.hex", [
        pack_lanes(keccak_f(v))
        for v in vectors
    ])
]

for name, rows in data_files:
    (out / name).write_text(
        '\n'.join(rows) + '\n',
        encoding='ascii'
    )
    print("Created:", out / name)

assert keccak_f([0]*25)[0] == 0xF1258F7940E1DDE7
print("PASS: zero-state first-lane check")
