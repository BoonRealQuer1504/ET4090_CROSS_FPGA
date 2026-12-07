import json
import re
from pathlib import Path

R = Path(__file__).resolve().parents[1]

meta = json.loads(
    (R / "results/verification/sign_chall1_summary.json")
    .read_text()
)

log = (
    R / "results/simulation/sign_chall1_simulation.log"
).read_text(errors="replace")

log = log.rsplit(
    "=== P5.4.4 CHALLENGE1 REGRESSION START ===", 1
)[-1]

assert "FAIL case=" not in log

for marker in (
    "PASS invalid profile and oversized message rejected",
    "PASS reset during Merkle leaf load",
    "PASS busy start ignored",
    "PASS 18/18 profiles, 36/36 Challenge 1 transactions",
    "PASS P5.4.4 CROSS commitment digest and Challenge 1 regression"
):
    assert marker in log, marker

jobs = [
    list(map(int, x))
    for x in re.findall(
        r"PASS case=(\d+) profile=(\d+) rounds=(\d+)"
        r" in=(\d+) out=(\d+) merkle=1 raw=4 sample=1"
        r" cycles=(\d+) stalls=(\d+)",
        log
    )
]

assert len(jobs) == len(meta["jobs"]) == 36

for j, e in zip(jobs, meta["jobs"]):

    assert j[:5] == [
        2*e["profile"] + e["case"],
        e["profile"],
        e["rounds"],
        e["inputs"],
        e["outputs"]
    ]

    assert j[-2] > 0
    assert j[-1] > 0

a, b, c, d = [
    sum(j[i] for j in jobs)
    for i in (2, 3, 4, 6)
]

assert a == meta["commitment_pairs"] == 14036
assert b == meta["input_words"]
assert c == meta["output_words"] == 21380

assert (
    f"PASS commitment_pairs={a} input_words={b} "
    f"output_words={c} stalls={d}"
) in log

print("PASS: 36 ModelSim Challenge 1 transactions validated")


# Quartus reports.

name = "cross_sign_chall1_eval"

out = R / f"quartus/system/{name}/output_files"


def read(s):
    return (
        out / f"{name}.{s}.rpt"
    ).read_text(errors="replace")


flow, fit, sta = map(read, ("flow", "fit", "sta"))

assert re.search(
    r"Flow Status\s*;\s*Successful",
    flow
)

assert not any(
    re.search(
        r"(?m)^\s*(?:Critical Warning|Error)\s*\(",
        p.read_text(errors="replace")
    )
    for p in out.glob("*.rpt")
)

fmax = [
    float(x)
    for x in re.findall(
        r";\s*([\d.]+) MHz\s*;\s*[\d.]+ MHz\s*;\s*clk\s*;",
        sta
    )
]

assert fmax and min(fmax) >= 50

slack = {}

for k in (
    "setup", "hold",
    "recovery", "removal",
    "minimum pulse width"
):

    v = [
        float(x)
        for x in re.findall(
            rf"Worst-case {k} slack is\s+(-?[\d.]+)",
            sta
        )
    ]

    assert len(v) >= 3 and min(v) >= 0, (k, v)

    slack[k] = min(v)

usage = {}

for label in (
    "Total logic elements",
    "Total registers",
    "Total memory bits",
    "M9Ks",
    "Embedded Multiplier 9-bit elements"
):

    m = re.search(
        r";\s*" + re.escape(label) + r"\s*;\s*([^;]+);",
        fit
    )

    assert m, label

    usage[label] = m[1].strip()


# Generate validation report.

report = [
    "# P5.4.4 commitment digest and Challenge 1 evaluation",
    "",
    f"C reference revision: {meta['reference_revision']}",
    "",
    f"36 exact reference signatures; 18 profiles; {a} commitment pairs.",
    f"{b} input transfers; {c} output comparisons; {d} stall cycles.",
    "One accepted Merkle client, four raw hash clients, one sampling client per case.",
    "Inputs are full C-reference commitment arrays, not full RTL Sign.",
    "",
    "## Resources and constrained timing",
    ""
]

report += [
    f"- {k}: {v}"
    for k, v in usage.items()
]

report += [
    f"- Minimum Fmax: {min(fmax):.2f} MHz"
]

report += [
    f"- Worst {k} slack: {v:.3f} ns"
    for k, v in slack.items()
]

report += [
    "",
    "Virtual-pin evaluation; not physical-board timing sign-off.",
    f"Unconstrained paths notice: {'yes' if 'not fully constrained' in sta else 'no'}",
    "",
    "| Profile | Case | Rounds | Cycles | Stalls |",
    "|---:|---:|---:|---:|---:|"
]

report += [
    f"| {j[1]} | {j[0]%2} | {j[2]} | {j[5]} | {j[6]} |"
    for j in jobs
]

(
    R / "results/verification/sign_chall1_validation.md"
).write_text(
    "\n".join(report) + "\n",
    encoding="utf-8"
)

print("PASS: Quartus flow, resources and constrained timing validated")
print("PASS: P5.4.4 validation report generated")
