"""P3.5 - Generate sequential rejection sampling vectors."""

from pathlib import Path
import hashlib

SAMPLE_COUNT = 12
STREAM_BYTES = 128

def sample_reference(data, q, bits, count):
    reservoir = 0
    buffered = 0
    accepted = []
    rejected = 0

    for byte in data:
        reservoir |= byte << buffered
        buffered += 8

        while buffered >= bits and len(accepted) < count:
            candidate = reservoir & ((1 << bits) - 1)
            reservoir >>= bits
            buffered -= bits

            if candidate < q:
                accepted.append(candidate)
            else:
                rejected += 1

        if len(accepted) == count:
            break

    assert len(accepted) == count
    return accepted, rejected


# Cases 0-2 force invalid candidates.
forced = bytes([0xFF, 0xFF]) + bytes(126)

streams = [
    forced,
    forced,
    forced,
    hashlib.shake_128(b"P3.5-GF7").digest(STREAM_BYTES),
    hashlib.shake_128(b"P3.5-GF127").digest(STREAM_BYTES),
    hashlib.shake_256(b"P3.5-GF509").digest(STREAM_BYTES),
]

fields = [
    (7, 3),
    (127, 7),
    (509, 9),
    (7, 3),
    (127, 7),
    (509, 9),
]

expected_data = []
expected_rejects = []

for index, (stream, (q, bits)) in enumerate(
    zip(streams, fields)
):
    samples, rejected = sample_reference(
        stream, q, bits, SAMPLE_COUNT
    )

    assert len(samples) == SAMPLE_COUNT
    assert all(0 <= x < q for x in samples)

    expected_data.extend(samples)
    expected_rejects.append(rejected)

    print(
        f"CASE {index}: GF({q}), "
        f"accepted={len(samples)}, rejected={rejected}"
    )

# Fixed sanity checks for deliberately rejected candidates.
assert expected_rejects[:3] == [5, 2, 1]
assert expected_data[:12] == [1] + [0]*11

folder = Path("tb/sampling/vectors")
folder.mkdir(parents=True, exist_ok=True)

files = {
    "sampling_input.hex": [
        f"{byte:02x}"
        for stream in streams for byte in stream
    ],
    "sampling_expected.hex": [
        f"{sample:03x}" for sample in expected_data
    ],
    "sampling_rejected.hex": [
        f"{count:04x}" for count in expected_rejects
    ],
}

for filename, rows in files.items():
    path = folder / filename
    path.write_text("\n".join(rows) + "\n", encoding="ascii")
    print("Created:", path)

print("PASS: 6 streams, 72 accepted samples generated.")
print("PASS: forced rejection checks verified.")
