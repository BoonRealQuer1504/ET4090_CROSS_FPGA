import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

R = Path(__file__).resolve().parents[1]

NAME = "cross_verify_full_eval"

P = R / "quartus/system" / NAME
OUT = P / "output_files"

V = R / "results/verification"
E = R / "results/evidence/verify_full_eval"

V.mkdir(parents=True, exist_ok=True)
E.mkdir(parents=True, exist_ok=True)

# --------------------------------------------------
# 1. Validate existing ModelSim regression
# --------------------------------------------------

subprocess.run(
    [
        sys.executable,
        str(R / "scripts/report_verify_full.py"),
        "full"
    ],
    check=True,
    cwd=R
)

sim = json.loads(
    (V / "verify_full_validation.json").read_text()
)

assert sim["cases"] == 56
assert sim["accepted"] == 36
assert sim["rejected"] == 20

rows = sim["rows"]

positive = [
    row for row in rows
    if row["expected"] == 1
]

negative = [
    row for row in rows
    if row["expected"] == 0
]

assert len(positive) == 36
assert len(negative) == 20

assert {
    row["profile"] for row in positive
} == set(range(18))

assert all(
    row["verified"] == 1
    and row["error"] == 0
    for row in positive
)

assert all(
    row["verified"] == 0
    for row in negative
)

# --------------------------------------------------
# 2. Load and archive Quartus reports
# --------------------------------------------------

def read_report(ext):

    path = OUT / f"{NAME}.{ext}.rpt"

    assert path.is_file(), (
        "Missing Quartus report: " + str(path)
    )

    shutil.copy2(path, E / path.name)

    return path.read_text(
        encoding="utf-8",
        errors="replace"
    )

flow = read_report("flow")
fit = read_report("fit")
sta = read_report("sta")

diagnostics = [
    "timing_diagnostics.rpt",
    "unconstrained_paths.rpt"
]

for name in diagnostics:

    path = P / name

    assert path.is_file(), (
        "Run timing_diagnostics.tcl first: "
        + name
    )

    shutil.copy2(path, E / name)

assert re.search(
    r"Flow Status\s*;\s*Successful",
    flow
), "Quartus compilation was not successful"

assert "EP4CE115F29C7" in flow + fit

print("PASS: Quartus flow and FPGA device")

# --------------------------------------------------
# 3. Extract resource utilization
# --------------------------------------------------

def resource(label):

    pattern = (
        r"^\s*;\s*"
        + re.escape(label)
        + r"\s*;\s*([^;\r\n]+)"
    )

    match = re.search(
        pattern,
        fit,
        re.M
    )

    assert match, "Missing resource: " + label

    return match.group(1).strip()


labels = [
    "Total logic elements",
    "Total registers",
    "Total memory bits",
    "M9Ks",
    "Embedded Multiplier 9-bit elements"
]

resources = {
    label: resource(label)
    for label in labels
}

limits = {
    "Total logic elements": 114480,
    "Total memory bits": 3981312,
    "M9Ks": 432,
    "Embedded Multiplier 9-bit elements": 532
}

resource_numbers = {}

for label, limit in limits.items():

    match = re.search(
        r"([\d,]+)\s*/\s*([\d,]+)",
        resources[label]
    )

    assert match, resources[label]

    used = int(
        match.group(1).replace(",", "")
    )

    capacity = int(
        match.group(2).replace(",", "")
    )

    assert capacity == limit, (
        label, capacity, limit
    )

    assert used <= capacity, (
        "Resource overflow", label, used
    )

    resource_numbers[label] = {
        "used": used,
        "capacity": capacity,
        "percent": 100 * used / capacity
    }

print("PASS: all FPGA resource capacity gates")

# --------------------------------------------------
# 4. Timing analysis
# --------------------------------------------------

fmax_rows = re.findall(
    r";\s*([\d.]+)\s*MHz\s*;"
    r"\s*([\d.]+)\s*MHz\s*;"
    r"\s*clk\s*;",
    sta
)

assert fmax_rows, "Fmax summary not found"

fmax = min(
    min(float(a), float(b))
    for a, b in fmax_rows
)

assert re.search(
    r";\s*clk\s*;\s*Base\s*;"
    r"\s*20(?:\.0+)?\s*;"
    r"\s*50(?:\.0+)?\s*MHz",
    sta
), "Expected 50 MHz clock not found"

slacks = {}

for kind in (
    "setup",
    "hold",
    "recovery",
    "removal",
    "minimum pulse width"
):

    values = re.findall(
        r"Worst-case\s+"
        + re.escape(kind)
        + r"\s+slack is\s+"
        + r"([-+]?\d+(?:\.\d+)?)",
        sta,
        re.I
    )

    if values:
        slacks[kind] = min(map(float, values))
    else:
        slacks[kind] = None

for kind in (
    "setup",
    "hold",
    "minimum pulse width"
):
    assert slacks[kind] is not None, (
        "Missing timing check", kind
    )

unconstrained = (
    "not fully constrained"
    in sta.lower()
)

critical = set()

for path in OUT.glob("*.rpt"):

    content = path.read_text(
        encoding="utf-8",
        errors="replace"
    )

    critical.update(
        re.findall(
            r"^\s*((?:Critical Warning|Error)"
            r"\s*\(\d+\):[^\r\n]*)",
            content,
            re.M
        )
    )

print()
print("=== P5.5.8 Full Verify evaluation ===")

for label, value in resources.items():
    print(f"{label}: {value}")

print(f"Minimum Fmax: {fmax:.2f} MHz")

for kind, value in slacks.items():

    if value is None:
        print(f"Worst {kind} slack: N/A")
    else:
        print(f"Worst {kind} slack: {value:.3f} ns")

print("Unconstrained paths notice:", unconstrained)

print("Critical warnings/errors:", len(critical))

for warning in sorted(critical):
    print(warning)

# --------------------------------------------------
# 5. Evaluation gates
# --------------------------------------------------

problems = []

if fmax < 50:
    problems.append("Fmax below target 50 MHz")

for kind, value in slacks.items():

    if value is not None and value < 0:

        problems.append(
            f"Negative {kind} slack: {value}"
        )

if critical:
    problems.append(
        "Critical warnings/errors require review"
    )

status = "PASS" if not problems else "REVIEW"

# --------------------------------------------------
# 6. Per-profile latency
# --------------------------------------------------

profiles = []

for pid in range(18):

    selected = [
        x for x in positive
        if x["profile"] == pid
    ]

    assert len(selected) == 2

    cycles = [
        x["cycles"] for x in selected
    ]

    latency = (
        sum(cycles) / len(cycles) / 50000
    )

    profiles.append({
        "profile": pid,
        "case0_cycles": cycles[0],
        "case1_cycles": cycles[1],
        "average_latency_ms": latency
    })

# --------------------------------------------------
# 7. Create Markdown validation report
# --------------------------------------------------

report = [
    "# P5.5.8 CROSS Full Verify integrated evaluation",
    "",
    f"Status: {status}",
    "",
    "Device: EP4CE115F29C7",
    "Target clock: 50 MHz",
    f"C reference revision: {sim['reference_revision']}",
    "18 profiles; 56 RTL transactions.",
    "36 valid signatures accepted.",
    "20 altered transactions rejected.",
    "396 transactions verified in the C reference only.",
    "Virtual-pin evaluation; physical scratch memory",
    "and physical board timing are outside this checkpoint.",
    "",
    "## Resource utilization",
    ""
]

for label, value in resources.items():

    report.append(
        f"- {label}: {value}"
    )

report += [
    "",
    "## Timing",
    "",
    f"- Minimum Fmax: {fmax:.2f} MHz",
    f"- Unconstrained paths notice: {unconstrained}",
    f"- Critical warnings/errors: {len(critical)}"
]

for kind, value in slacks.items():

    formatted = (
        "N/A"
        if value is None
        else f"{value:.3f} ns"
    )

    report.append(
        f"- Worst {kind} slack: {formatted}"
    )

report += [
    "",
    "## Regression totals",
    "",
    f"- Transactions: {len(rows)}",
    f"- Accepted: {len(positive)}",
    f"- Rejected: {len(negative)}",
    f"- RTL cycles: {sum(x['cycles'] for x in rows)}",
    f"- Scratch reads: {sum(x['reads'] for x in rows)}",
    f"- Scratch writes: {sum(x['writes'] for x in rows)}",
    f"- Memory stalls: {sum(x['stalls'] for x in rows)}",
    "",
    "## Per-profile latency at target 50 MHz",
    "",
    "| Profile | Case 0 cycles | Case 1 cycles | Average latency (ms) |",
    "|---:|---:|---:|---:|"
]

for item in profiles:

    report.append(
        f"| {item['profile']} "
        f"| {item['case0_cycles']} "
        f"| {item['case1_cycles']} "
        f"| {item['average_latency_ms']:.3f} |"
    )

report += [
    "",
    "Latency is estimated from RTL cycle counts.",
    "It is not measured physical FPGA execution time.",
    "",
    "## Review",
    "",
    "Timing diagnostics are archived in the evidence directory.",
    "Unconstrained paths must be reviewed separately.",
    "PASS applies to reported constrained timing checks only."
]

if problems:

    for problem in problems:
        report.append("- " + problem)

else:

    report.append(
        "- All reported resource and constrained timing gates passed."
    )

(V / "verify_full_eval_validation.md").write_text(
    "\n".join(report) + "\n",
    encoding="utf-8"
)

# --------------------------------------------------
# 8. Create JSON summary
# --------------------------------------------------

summary = {
    "status": status,
    "device": "EP4CE115F29C7",
    "target_clock_mhz": 50,
    "reference_revision": sim["reference_revision"],
    "transactions": 56,
    "accepted": 36,
    "rejected": 20,
    "resources": resources,
    "resource_numbers": resource_numbers,
    "minimum_fmax_mhz": fmax,
    "worst_slack_ns": slacks,
    "unconstrained_paths_notice": unconstrained,
    "critical_warnings": sorted(critical),
    "profiles": profiles,
    "board_validated": False
}

(V / "verify_full_eval_summary.json").write_text(
    json.dumps(summary, indent=2) + "\n",
    encoding="utf-8"
)

if problems:

    raise RuntimeError(
        "; ".join(problems)
    )

print()
print(
    "PASS: P5.5.8 integrated Verify resource "
    "and constrained timing evaluation"
)

print("PASS: automatic report evidence archived")
