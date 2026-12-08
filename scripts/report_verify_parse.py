import json
import re
from pathlib import Path

R = Path(__file__).resolve().parents[1]
V = R / "results/verification"

ref = json.loads(
    (V / "verify_reference_summary.json").read_text()
)

s = (
    R / "results/simulation/verify_parse_simulation.log"
).read_text(errors="replace")

assert len(ref["jobs"]) == 36

assert not re.search(
    r"^# (?:FAIL|\*\* (?:Fatal|Error):|Errors:\s*[1-9]\d*)",
    s, re.M
), "Simulation failure"

all_rows = re.findall(
    r"^# PASS case=(\d+) profile=(\d+) bytes=(\d+) stalls=(\d+)\s*$",
    s, re.M
)

assert all_rows and len(all_rows) % 36 == 0, (
    f"Incomplete regression: {len(all_rows)} case rows"
)

copies = len(all_rows) // 36
rows = all_rows[:36]

# Accept repeated complete, identical transcripts only.
for i in range(1, copies):
    assert all_rows[36*i:36*(i+1)] == rows, (
        f"Transcript copy {i+1} differs from first run"
    )

for marker in (
    "PASS invalid profile and 90 invalid length headers",
    "PASS early last rejected",
    "PASS reset during output stall",
    "PASS missing final last rejected",
    "PASS empty message framing",
    "PASS altered bytes parsed structurally (not Verify)",
    "PASS busy start ignored; all output fields and backpressure checked",
    "PASS P5.5.2a CROSS Verify parser regression"
):
    count = len(re.findall(
        r"^# " + re.escape(marker) + r"\s*$",
        s, re.M
    ))

    assert count == copies, (
        f"Missing or repeated marker: {marker} "
        f"({count}/{copies})"
    )

total = 0
stalls = 0

report = [
    "# P5.5.2a CROSS Verify parser",
    "",
    "Status: PASS",
    "Scope: structural parsing only; no cryptographic acceptance decision.",
    "No synthesis or board evaluation in this checkpoint.",
    f"Identical transcript copies: {copies}; counted once.",
    "",
    "| Profile | Case | Bytes | Stalls |",
    "|---:|---:|---:|---:|"
]

for i, (row, j) in enumerate(zip(rows, ref["jobs"])):

    cid, p, b, n = map(int, row)

    assert (cid, p, j["case"]) == (
        i, j["profile"], i % 2
    )

    assert b == (
        j["pk_bytes"]
        + j["message_bytes"]
        + j["signature_bytes"]
    )

    total += b
    stalls += n

    report.append(
        f"| {p} | {j['case']} | {b} | {n} |"
    )

m = re.findall(
    r"^# PASS cases=36 bytes=(\d+) stalls=(\d+)\s*$",
    s, re.M
)

assert len(m) == copies and all(
    tuple(map(int, x)) == (total, stalls)
    for x in m
), "Regression totals mismatch"

report.extend([
    "",
    f"Total parsed bytes: {total}",
    f"Output stalls: {stalls}",
    "Malformed header tests: 91.",
    "Early/missing last, reset, empty message and busy-start checks passed."
])

(V / "verify_parse_validation.md").write_text(
    "\n".join(report) + "\n"
)

print(f"PASS: {copies} identical complete transcript copies counted once")

print(
    f"PASS: 36 parser transactions, "
    f"{total} bytes, {stalls} stalls"
)

print("PASS: P5.5.2a validation report generated")
