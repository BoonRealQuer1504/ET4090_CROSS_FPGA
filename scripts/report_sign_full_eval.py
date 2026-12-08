import json,re,shutil,subprocess,sys
from pathlib import Path

R=Path(__file__).resolve().parents[1]
V=R/"results/verification"
S=R/"results/simulation"

name="cross_sign_full_eval"
out=R/"quartus/system"/name/"output_files"
dest=R/"results/evidence/sign_full_eval"
dest.mkdir(parents=True,exist_ok=True)

# Revalidate existing simulation log only.
subprocess.run(
    [
        sys.executable,
        str(R/"scripts/report_sign_full.py"),
        "full"
    ],
    cwd=R,
    check=True
)

meta=json.loads(
    (V/"sign_full_summary.json").read_text()
)

log=(S/"sign_full_full.log").read_text(
    errors="replace"
)

log=log.rsplit(
    "=== P5.4.8 SIGN FULL START ===",1
)[1]

pat=(
    r"(?m)^#?\s*PASS case=(\d+) profile=(\d+)"
    r" in=(\d+) out=(\d+) cycles=(\d+)"
    r" reads=(\d+) writes=(\d+) stalls=(\d+)"
    r" mem_stalls=(\d+)\s*$"
)

rows=[
    list(map(int,m))
    for m in re.findall(pat,log)
]

assert [r[0] for r in rows]==list(range(36))
assert sum(r[3] for r in rows)==1094010

def read_report(ext):
    p=out/f"{name}.{ext}.rpt"

    if not p.is_file():
        raise SystemExit(
            f"Missing Quartus report: {p}"
        )

    shutil.copy2(p,dest/p.name)

    return p.read_text(errors="replace")

flow,fit,sta=map(
    read_report,("flow","fit","sta")
)

issues=[]

if not re.search(
    r"Flow Status\s*;\s*Successful",flow
):
    issues.append("Quartus flow not successful")

if not re.search(
    r"Device\s*;\s*EP4CE115F29C7\b",flow
):
    issues.append("Unexpected FPGA device")

if not re.search(
    r"Top-level Entity Name\s*;\s*cross_sign_full\b",
    flow
):
    issues.append("Unexpected top-level entity")

if not re.search(
    r";\s*clk\s*;\s*Base\s*;\s*20\.000\s*;\s*50\.0 MHz",
    sta
):
    issues.append("Missing 20 ns clock constraint")

critical=sorted(set(
    m.strip()
    for p in out.glob("*.rpt")
    for m in re.findall(
        r"(?m)^\s*(?:Critical Warning|Error)\s*\([^\r\n]+",
        p.read_text(errors="replace")
    )
))

if critical:
    issues.append(
        "Quartus critical warnings/errors present"
    )

usage={}

for label in (
    "Total logic elements",
    "Total registers",
    "Total memory bits",
    "M9Ks",
    "Embedded Multiplier 9-bit elements"
):
    m=re.search(
        r";\s*"+re.escape(label)+r"\s*;\s*([^;]+);",
        fit
    )

    if m:
        usage[label]=m[1].strip()
    else:
        issues.append(
            "Missing resource field: "+label
        )

fmax=[
    float(x)
    for x in re.findall(
        r";\s*([\d.]+) MHz\s*;\s*[\d.]+ MHz\s*;\s*clk\s*;",
        sta
    )
]

if not fmax or min(fmax)<50:
    issues.append(
        "Fmax missing or below 50 MHz"
    )

slack={}

for k in (
    "setup","hold","recovery",
    "removal","minimum pulse width"
):
    vals=[
        float(x)
        for x in re.findall(
            rf"Worst-case {k} slack is\s+(-?[\d.]+)",
            sta
        )
    ]

    if k in ("setup","hold") and len(vals)<3:
        issues.append(
            "Missing "+k+" timing corners"
        )

    if vals:
        slack[k]=min(vals)

        if min(vals)<0:
            issues.append("Negative "+k+" slack")

flags={
    "virtual_pin_evaluation":True,
    "physical_board_signoff":False,
    "unconstrained_notice":
        "not fully constrained" in sta,
    "critical_messages":critical,
    "issues":issues
}

metrics=dict(
    cases=len(rows),
    profiles=len({r[1] for r in rows}),
    input_bytes=sum(r[2] for r in rows),
    signature_bytes=sum(r[3] for r in rows),
    cycles=sum(r[4] for r in rows),
    scratch_reads=sum(r[5] for r in rows),
    scratch_writes=sum(r[6] for r in rows),
    output_stalls=sum(r[7] for r in rows),
    memory_stalls=sum(r[8] for r in rows),
    target_mhz=50.0,
    fmax_mhz=min(fmax) if fmax else None,
    slack_ns=slack,
    resources=usage
)

data=dict(
    reference_revision=meta["reference_revision"],
    status="FAIL" if issues else "PASS",
    metrics=metrics,
    checks=flags
)

(V/"sign_full_eval_summary.json").write_text(
    json.dumps(data,indent=2)+"\n",
    encoding="utf-8"
)

lines=[
    "# P5.4.9 CROSS Full Sign integrated evaluation",
    "",
    f"Status: {data['status']}",
    f"C reference revision: {meta['reference_revision']}",
    "18 profiles, 36 byte-exact Sign transactions.",
    "Device: EP4CE115F29C7; target clock: 50 MHz.",
    "Virtual-pin evaluation; physical SRAM, board I/O "
    "and secure RNG are outside this checkpoint.",
    "",
    "## Resource utilization",
    ""
]

lines += [
    f"- {k}: {v}"
    for k,v in usage.items()
]

lines += [
    "",
    "## Timing",
    "",
    f"- Minimum Fmax: {metrics['fmax_mhz']} MHz",
    f"- Unconstrained paths notice: "
    f"{flags['unconstrained_notice']}"
]

lines += [
    f"- Worst {k} slack: {v:.3f} ns"
    for k,v in slack.items()
]

lines += [
    "",
    "## Regression totals",
    ""
]

lines += [
    f"- {k}: {v}"
    for k,v in metrics.items()
    if k not in (
        "resources","slack_ns",
        "fmax_mhz","target_mhz"
    )
]

lines += [
    "",
    "## Per-profile latency at target 50 MHz "
    "(logical scratch model)",
    "",
    "| Profile | Case 0 cycles | Case 1 cycles "
    "| Average latency (ms) |",
    "|---:|---:|---:|---:|"
]

for pid in range(18):
    a,b=rows[2*pid:2*pid+2]

    lines.append(
        f"| {pid} | {a[4]} | {b[4]} | "
        f"{(a[4]+b[4])/100000:.3f} |"
    )

lines += [
    "",
    "Latency is estimated from RTL cycle counts, "
    "not measured on the physical FPGA.",
    "",
    "## Review",
    ""
]

lines += [
    f"- {x}"
    for x in (
        issues or [
            "All checked internal timing and "
            "resource gates passed."
        ]
    )
]

lines += [
    f"- {x}"
    for x in critical
]

(V/"sign_full_eval_validation.md").write_text(
    "\n".join(lines)+"\n",
    encoding="utf-8"
)

print("=== P5.4.9 Full Sign evaluation ===")

for k,v in usage.items():
    print(f"{k}: {v}")

print(
    "Minimum Fmax:",
    metrics["fmax_mhz"],
    "MHz"
)

for k,v in slack.items():
    print(f"Worst {k} slack: {v:.3f} ns")

print(
    "Unconstrained paths notice:",
    flags["unconstrained_notice"]
)

if issues:
    for x in issues:
        print("FAIL:",x)

    raise SystemExit(1)

print(
    "PASS: P5.4.9 integrated Sign resource "
    "and constrained timing evaluation"
)
