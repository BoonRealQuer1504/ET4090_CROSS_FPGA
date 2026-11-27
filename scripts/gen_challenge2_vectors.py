import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "tb/sampling/vectors"

MAX_T = 832
MAX_MSG = 64

records = json.loads(
    (OUT / "cross_reference_vectors.json").read_text()
)["records"]

assert len(records) == 36

cases = []


def shuffle(mode, msg, t, w, budget):
    dsc = 3 * t

    shake = hashlib.shake_256 if mode else hashlib.shake_128

    stream = shake(
        msg + dsc.to_bytes(2, "little")
    ).digest(budget)

    word = int.from_bytes(stream, "little")
    remaining = len(stream) * 8

    result = [1] * w + [0] * (t - w)

    rejects = 0

    for curr in range(t - 1):
        limit = t - curr
        width = (limit - 1).bit_length()

        while True:
            if remaining < width:
                return [], 1, rejects

            candidate = word & ((1 << width) - 1)

            word >>= width
            remaining -= width

            if candidate < limit:
                break

            rejects += 1

        dest = curr + candidate

        result[curr], result[dest] = (
            result[dest], result[curr]
        )

    return result, 0, rejects


def add_case(mode, msg, t, w, budget,
             expected, error, rejects):

    assert 1 <= t <= MAX_T
    assert 0 <= w <= t
    assert len(msg) <= MAX_MSG
    assert 0 <= budget <= 65535
    assert 0 <= rejects <= 65535

    if not error:
        assert len(expected) == t
        assert sum(expected) == w
        assert all(x in (0, 1) for x in expected)

    words = [
        mode | (error << 1),
        len(msg),
        t,
        w,
        budget,
        rejects
    ]

    cases.append((words, list(msg), list(expected)))


# Official C-reference vectors.
for r in records:
    mode = int(r["hash_bytes"] != 32)

    digest = bytes.fromhex(r["digest"])

    t = r["t"]
    w = r["w"]

    budget = (r["chall2_bits"] + 7) // 8
    expected = r["chall2"]

    result, error, rejects = shuffle(
        mode, digest, t, w, budget
    )

    assert error == 0
    assert result == expected, f"C mismatch t={t}"

    add_case(
        mode, digest, t, w, budget,
        expected, error, rejects
    )

print("PASS: 36 Python/C-reference Challenge 2 comparisons")


# Directed edge cases.
directed = [
    (1,  0,  0),
    (1,  1,  0),
    (8,  0, 32),
    (8,  8, 32),
    (9,  4, 32),
    (16, 7, 32),
    (16, 7,  0),
    (17, 8,  1),
]

for t, w, budget in directed:
    msg = b"directed"

    expected, error, rejects = shuffle(
        0, msg, t, w, budget
    )

    add_case(
        0, msg, t, w, budget,
        expected, error, rejects
    )

assert len(cases) == 44

with (OUT / "chall2_cases.hex").open("w") as f:
    for words, _, _ in cases:
        f.write(
            "".join(f"{x:04x}" for x in words) + "\n"
        )

with (OUT / "chall2_messages.hex").open("w") as f:
    for _, msg, _ in cases:
        msg = msg + [0] * (MAX_MSG - len(msg))

        for byte in msg:
            f.write(f"{byte:02x}\n")

with (OUT / "chall2_expected.hex").open("w") as f:
    for _, _, bits in cases:
        bits = bits + [0] * (MAX_T - len(bits))

        for bit in bits:
            f.write(f"{bit:x}\n")

print("PASS: 8 directed tests generated")
print("PASS: 44 Challenge 2 vectors generated")

print("Expected bit comparisons:",
      sum(len(c[2]) for c in cases))

print("Expected randomness bytes:",
      sum(c[0][4] for c in cases))

print("Expected rejected candidates:",
      sum(c[0][5] for c in cases))
