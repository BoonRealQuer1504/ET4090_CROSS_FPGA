import json
import hashlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "tb/sampling/vectors"

MAX_MSG = 64
MAX_SAMPLES = 1024
MAX_TAIL = 16

FIELD = {7: 0, 127: 1, 509: 2}

records = json.loads(
    (OUT / "cross_reference_vectors.json").read_text()
)["records"]

assert len(records) == 36

cases = []


def byte_budget(bits):
    return (int(bits) + 7) // 8


def xof(mode, msg, dsc, length):
    shake = hashlib.shake_256 if mode else hashlib.shake_128
    return shake(
        msg + dsc.to_bytes(2, "little")
    ).digest(length)


def sample(data, q, count, nonzero=False):
    width = (q - 1).bit_length()
    limit = q - int(nonzero)

    word = int.from_bytes(data, "little")
    remaining = len(data) * 8

    result = []

    while len(result) < count and remaining >= width:
        candidate = word & ((1 << width) - 1)

        word >>= width
        remaining -= width

        if candidate < limit:
            result.append(candidate + int(nonzero))

    return result


def add_case(mode, msg, dsc,
             q0, nz0, n0, b0,
             q1, nz1, n1, b1,
             expected0, expected1, tail,
             expected_error=0):

    expected = list(expected0) + list(expected1)

    assert len(msg) <= MAX_MSG
    assert len(expected) <= MAX_SAMPLES
    assert len(tail) <= MAX_TAIL
    assert b0 + b1 + len(tail) <= 65535

    words = [
        mode | (expected_error << 1),
        dsc,
        len(msg),
        len(tail),
        FIELD[q0] | (int(nz0) << 2),
        n0,
        b0,
        FIELD[q1] | (int(nz1) << 2),
        n1,
        b1,
        len(expected0),
        len(expected1),
    ]

    assert all(0 <= x <= 65535 for x in words)

    cases.append((
        words,
        list(msg),
        expected,
        list(tail)
    ))


# 36 pairs: Fz followed by Fp on the same stream.
for r in records:
    mode = int(r["hash_bytes"] != 32)

    p = r["p"]
    z = r["z"]

    seed = bytes.fromhex(r["seed"])
    bz = byte_budget(r["fz_bits"])
    bp = byte_budget(r["fp_bits"])

    assert len(r["fz"]) == r["zlen"]
    assert len(r["fp"]) == r["n"]

    add_case(
        mode, seed, 0x1234,
        z, 0, r["zlen"], bz,
        p, 0, r["n"], bp,
        r["fz"], r["fp"],
        bytes.fromhex(r["tail"])
    )


# 36 nonzero challenge vectors.
for r in records:
    mode = int(r["hash_bytes"] != 32)

    digest = bytes.fromhex(r["digest"])
    p = r["p"]
    t = r["t"]

    budget = byte_budget(r["chall1_bits"])

    assert len(r["chall1"]) == t
    assert all(1 <= a < p for a in r["chall1"])

    add_case(
        mode, digest, 3 * t - 1,
        p, 1, t, budget,
        p, 0, 0, 0,
        r["chall1"], [], b""
    )


# Directed test 72: zero samples but nonzero budget.
msg = b"drain"
stream = xof(0, msg, 0x1234, 5 + 10 + 16)

v1 = sample(stream[5:15], 7, 2)
assert len(v1) == 2

add_case(
    0, msg, 0x1234,
    7, 0, 0, 5,
    7, 0, 2, 10,
    [], v1, stream[15:]
)


# Directed test 73: guaranteed budget exhaustion.
# A GF509 candidate needs 9 bits, but only 8 exist.
msg = b"exhaustion"
stream = xof(1, msg, 0x1235, 1 + 16 + 16)

v1 = sample(stream[1:17], 7, 2)
assert len(v1) == 2

add_case(
    1, msg, 0x1235,
    509, 0, 10, 1,
    7, 0, 2, 16,
    [], v1, stream[17:],
    expected_error=1
)


# Directed test 74: empty request.
add_case(
    0, b"", 0,
    7, 0, 0, 0,
    127, 0, 0, 0,
    [], [], b""
)


def write_padded(file, values, stride, digits):
    with file.open("w", newline="\n") as f:
        for row in values:
            padded = row + [0] * (stride - len(row))

            for value in padded:
                f.write(f"{value:0{digits}x}\n")


assert len(cases) == 75

with (OUT / "compat_sample_cases.hex").open("w") as f:
    for words, _, _, _ in cases:
        f.write("".join(f"{w:04x}" for w in words) + "\n")

write_padded(
    OUT / "compat_sample_messages.hex",
    [c[1] for c in cases], MAX_MSG, 2
)

write_padded(
    OUT / "compat_sample_expected.hex",
    [c[2] for c in cases], MAX_SAMPLES, 3
)

write_padded(
    OUT / "compat_sample_tail.hex",
    [c[3] for c in cases], MAX_TAIL, 2
)

print("PASS: 36 C-reference Fz/Fp pairs")
print("PASS: 36 C-reference Challenge 1 vectors")
print("PASS: 3 directed tests generated")
print("PASS: 75 transaction vectors generated")

print("Expected sample comparisons:",
      sum(len(c[2]) for c in cases))

print("Expected sampler input bytes:",
      sum(c[0][6] + c[0][9] for c in cases))

print("Expected tail byte comparisons:",
      sum(len(c[3]) for c in cases))
