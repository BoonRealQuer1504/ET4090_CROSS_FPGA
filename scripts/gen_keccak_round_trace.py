"""Generate reproducible intermediate Keccak-f[1600] states."""

from pathlib import Path
import random

# Reuse the Python reference validated by SHAKE KATs in P3.2.
from gen_keccak_vectors import (
    keccak_round,
    pack_lanes,
    vectors as original_vectors,
)

# Fixed seed makes every regression run reproducible.
rng = random.Random(0xC0FFEE)

# Keep the 3 original vectors and add 3 more.
inputs = [list(v) for v in original_vectors]

for _ in range(3):
    inputs.append([rng.getrandbits(64) for _ in range(25)])

trace = []

for vector in inputs:
    state = list(vector)

    for round_index in range(24):
        state = keccak_round(state, round_index)
        trace.append(pack_lanes(state))

out_dir = Path("tb/keccak/vectors")
out_dir.mkdir(parents=True, exist_ok=True)

input_lines = [pack_lanes(v) for v in inputs]

(out_dir / "round_trace_inputs.hex").write_text(
    "\n".join(input_lines) + "\n",
    encoding="ascii",
)

(out_dir / "round_trace_expected.hex").write_text(
    "\n".join(trace) + "\n",
    encoding="ascii",
)

assert len(inputs) == 6
assert len(trace) == 144
assert all(len(s) == 400 for s in input_lines + trace)

print("PASS: 6 input vectors generated.")
print("PASS: 144 intermediate round states generated.")
print("PASS: 400 hex characters per state.")
