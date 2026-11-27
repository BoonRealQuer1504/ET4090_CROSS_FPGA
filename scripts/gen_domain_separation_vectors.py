import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

VEC = ROOT / "tb/sampling/vectors"
REF = VEC / "cross_reference_vectors.json"

MAX_MSG = 168
MAX_OUT = 180

data = json.loads(REF.read_text(encoding="utf-8"))

assert data["reference_revision"] == \
    "7e9a4d93ab072b7c59f89589d0eb2d90751330fb"

assert len(data["records"]) == 36

cases = []


def shake(mode, msg, dsc, out_len):
    x = msg + dsc.to_bytes(2, "little")

    fn = hashlib.shake_256 if mode else hashlib.shake_128

    return fn(x).digest(out_len)


# Official C reference outputs
for r in data["records"]:
    mode = int(r["hash_bytes"] != 32)
    msg = bytes.fromhex(r["seed"])

    for dsc, key in [(0x1234, "raw_a"), (0x1235, "raw_b")]:
        expected = bytes.fromhex(r[key])

        assert shake(mode, msg, dsc, len(expected)) == expected

        cases.append((mode, dsc, msg, expected))

print("PASS: 72 C-derived DSC transactions")


# Empty message and SHAKE rate boundaries
for mode, rate, long_out in [(0, 168, 180), (1, 136, 150)]:

    for dsc in (0x0000, 0x8000):
        msg = b""
        cases.append((
            mode, dsc, msg, shake(mode, msg, dsc, 32)
        ))

    for length in (rate - 3, rate - 2, rate - 1):
        msg = bytes((i * 17 + 3) & 255 for i in range(length))
        dsc = 0x8123

        cases.append((
            mode, dsc, msg, shake(mode, msg, dsc, long_out)
        ))

    cases.append((mode, 0xFFFF, b"\xAA\x55", b""))

assert len(cases) == 84

meta = []
messages = []
expected = []

total_out = 0
total_absorb = 0

for mode, dsc, msg, result in cases:
    assert len(msg) <= MAX_MSG
    assert len(result) <= MAX_OUT

    word = (
        (mode << 48)
        | (dsc << 32)
        | (len(msg) << 16)
        | len(result)
    )

    meta.append(f"{word:016x}")

    messages.extend(msg.ljust(MAX_MSG, b"\x00"))
    expected.extend(result.ljust(MAX_OUT, b"\x00"))

    total_out += len(result)
    total_absorb += len(msg) + 2


def write_hex(path, values):
    path.write_text("\n".join(values) + "\n", encoding="ascii")


write_hex(VEC / "dsc_cases.hex", meta)
write_hex(VEC / "dsc_messages.hex", [f"{b:02x}" for b in messages])
write_hex(VEC / "dsc_expected.hex", [f"{b:02x}" for b in expected])

assert total_out == 3422
assert total_absorb == 3376

print("PASS: 84 DSC test cases generated")
print("Expected output bytes:", total_out)
print("Expected absorbed bytes:", total_absorb)
