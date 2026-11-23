"""Generate SHAKE128/SHAKE256 byte-stream test vectors."""

from pathlib import Path
import hashlib

MAX_IN = 192
MAX_OUT = 200

# Each case: mode, message bytes, requested output bytes.
# mode 0 = SHAKE128, mode 1 = SHAKE256.
cases = [
    (0, b"", 32),
    (1, b"", 32),
    (0, b"abc", 32),
    (1, b"abc", 32),
    (0, bytes(range(167)), 180),
    (0, bytes(range(168)), 180),
    (0, bytes(range(169)), 8),
    (1, bytes(range(135)), 150),
    (1, bytes(range(136)), 150),
    (1, bytes(range(137)), 8),
    (0, b"", 0),
]

# Independently documented 32-byte known-answer vectors.
known = {
    0: "7f9c2ba4e88f827d616045507605853e"
       "d73b8093f6efbc88eb1a6eacfa66ef26",
    1: "46b9dd2b0ba88d13233b3feb743eeb2"
       "43fcd52ea62b81b82b50c27646ed5762f",
    2: "5881092dd818bf5cf8a3ddb793fbcba7"
       "4097d5c526a6d35f97b83351940f2cc8",
    3: "483366601360a8771c6863080cc4114d"
       "8db44530f8f1e1ee4f94ea37e78b5739",
}

input_rows = []
output_rows = []
meta_rows = []

for index, (mode, message, output_len) in enumerate(cases):
    assert len(message) <= MAX_IN
    assert output_len <= MAX_OUT

    function_name = "shake_256" if mode else "shake_128"

    digest = getattr(hashlib, function_name)(
        message
    ).digest(output_len)

    if index in known:
        assert digest.hex() == known[index]

    # A slot of MAX_IN bytes is reserved for each case.
    padded_input = message + bytes(MAX_IN - len(message))
    padded_output = digest + bytes(MAX_OUT - len(digest))

    input_rows.extend(f"{byte:02x}" for byte in padded_input)
    output_rows.extend(f"{byte:02x}" for byte in padded_output)

    # Bit 31: SHAKE mode.
    # Bits 30:16: input length.
    # Bits 15:0: output length.
    meta = (mode << 31) | (len(message) << 16) | output_len
    meta_rows.append(f"{meta:08x}")

    print(
        f"CASE {index:02d}: {function_name}, "
        f"in={len(message)}, out={output_len}"
    )

folder = Path("tb/keccak/vectors")
folder.mkdir(parents=True, exist_ok=True)

for filename, lines in [
    ("shake_input_bytes.hex", input_rows),
    ("shake_expected_bytes.hex", output_rows),
    ("shake_cases.hex", meta_rows),
]:
    (folder / filename).write_text(
        "\n".join(lines) + "\n",
        encoding="ascii"
    )

print("PASS: 4 SHAKE known-answer vectors matched.")
print(f"PASS: {len(cases)} SHAKE test cases generated.")
