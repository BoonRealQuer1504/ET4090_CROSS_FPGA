import hashlib
from pathlib import Path

OUT = Path("tb/sampling/vectors")
OUT.mkdir(parents=True, exist_ok=True)

N = 32
BUDGET = 200

MODULI = [7, 127, 509]
WIDTHS = [3, 7, 9]


def sample_reference(data, field, count):
    modulus = MODULI[field]
    width = WIDTHS[field]

    bits = int.from_bytes(data, "little")
    available = len(data) * 8

    samples = []
    rejected = 0

    while available >= width and len(samples) < count:
        candidate = bits & ((1 << width) - 1)

        bits >>= width
        available -= width

        if candidate < modulus:
            samples.append(candidate)
        else:
            rejected += 1

    return samples, rejected


def write_hex(name, values, digits):
    with (OUT / name).open("w") as f:
        for value in values:
            f.write(f"{value:0{digits}x}\n")


messages = []
expected = []
reject_counts = []

for mode in range(2):
    for field in range(3):
        case = mode * 3 + field

        counter = case * 1000

        while True:
            seed = counter.to_bytes(4, "little")

            shake = (
                hashlib.shake_256(seed)
                if mode else hashlib.shake_128(seed)
            )

            data = shake.digest(BUDGET)

            samples, rejects = sample_reference(
                data, field, N
            )

            if len(samples) == N and rejects > 0:
                break

            counter += 1

        messages.extend(seed)
        expected.extend(samples)
        reject_counts.append(rejects)

        print(
            f"CASE {case}: SHAKE{256 if mode else 128}, "
            f"GF({MODULI[field]}), "
            f"seed={seed.hex()}, "
            f"samples={len(samples)}, rejects={rejects}"
        )

write_hex("sample_unit_messages.hex", messages, 2)
write_hex("sample_unit_expected.hex", expected, 3)
write_hex("sample_unit_rejects.hex", reject_counts, 4)

assert len(messages) == 24
assert len(expected) == 192
assert len(reject_counts) == 6

print("PASS: 6 end-to-end test vectors generated.")
print("PASS: 192 expected samples generated.")
