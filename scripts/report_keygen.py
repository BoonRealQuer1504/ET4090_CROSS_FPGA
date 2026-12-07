import json
import re
from pathlib import Path

root=Path(__file__).resolve().parents[1]

meta=json.loads(
    (root/"tb/system/vectors/keygen_summary.json")
    .read_text()
)

log=(
    root/"results/simulation/keygen_simulation.log"
).read_text(errors="replace")

log=log.rsplit(
    "=== P5.3 KEYGEN REGRESSION START ===",1
)[-1]

assert "FAIL job=" not in log

for s in (
    "PASS invalid profile rejected",
    "PASS reset during matrix generation",
    "PASS 18/18 profiles, 36/36 actual C-reference keypairs",
    "PASS P5.3 CROSS KeyGen end-to-end regression"
):
    assert s in log,s

jobs=[
    list(map(int,x))

    for x in re.findall(
        r"PASS job=(\d+) profile=(\d+) "
        r"SK=(\d+) PK=(\d+) "
        r"SHAKE=(\d+) vector_jobs=(\d+) "
        r"matrix=(\d+) e=(\d+) "
        r"cycles=(\d+) stalls=(\d+)",
        log
    )
]

assert len(jobs)==36

for i,(j,pid,sk,pk,x,v,mat,e,cycles,stalls) in enumerate(jobs):

    _,b,s,*_=meta["metadata"][pid]

    assert (j,pid,sk,pk,x,v)==(
        i,i//2,b,b+s,3,
        5 if pid>=9 else 3
    )

    assert cycles>0 and stalls>0

assert sum(
    j[2] for j in jobs
)==meta["input_bytes"]

assert sum(
    j[2]+j[3] for j in jobs
)==meta["output_bytes"]

assert sum(j[-1] for j in jobs)>0

print("PASS: 36 ModelSim KeyGen jobs validated")

name="cross_keygen_eval"

out=root/f"quartus/system/{name}/output_files"

def read(s):
    return (
        out/f"{name}.{s}.rpt"
    ).read_text(errors="replace")

flow,fit,sta=map(
    read,("flow","fit","sta")
)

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

fmax=[
    float(x)
    for x in re.findall(
        r";\s*([\d.]+) MHz\s*;"
        r"\s*[\d.]+ MHz\s*;"
        r"\s*clk\s*;",
        sta
    )
]

assert fmax and min(fmax)>=50

slack={}

for k in (
    "setup",
    "hold",
    "recovery",
    "removal",
    "minimum pulse width"
):

    a=[
        float(x)
        for x in re.findall(
            rf"Worst-case {k} slack is\s+(-?[\d.]+)",
            sta
        )
    ]

    assert len(a)>=3 and min(a)>=0,(k,a)

    slack[k]=min(a)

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

    assert m,label

    usage[label]=m[1].strip()

print(
    "PASS: Quartus flow, resource "
    "and constrained timing reports validated"
)

report=[
    "# P5.3 KeyGen evaluation",
    "",
    f"Reference revision: `{meta['reference_revision']}`",
    "",
    f"36/36 keypairs; {meta['input_bytes']} input bytes; "
    f"{meta['output_bytes']} compared output bytes.",
    f"Output stall cycles: {sum(j[-1] for j in jobs)}.",
    "",
    "## KeyGen-only resource evaluation",
    ""
]

report.extend(
    f"- {k}: {v}"
    for k,v in usage.items()
)

report.extend([
    "",
    f"- Minimum reported Fmax: {min(fmax):.2f} MHz",

    *[
        f"- Worst {k} slack: {v:.3f} ns"
        for k,v in slack.items()
    ],

    "",
    "Virtual-pin evaluation, not physical-board sign-off. "
    "Inactive tree/challenge blocks may be pruned.",

    f"Unconstrained setup/hold notices present: "
    f"{'yes' if 'not fully constrained' in sta else 'no'}",

    "",
    "## Simulation latency",
    "",
    "| Profile | Case 0 cycles | Case 1 cycles |",
    "|---:|---:|---:|"
])

for i in range(18):
    report.append(
        f"| {i} | {jobs[2*i][-2]} | {jobs[2*i+1][-2]} |"
    )

dest=root/"results/verification/keygen_validation.md"

dest.parent.mkdir(parents=True,exist_ok=True)

dest.write_text(
    "\n".join(report)+"\n",
    encoding="utf-8"
)

print("PASS: P5.3 validation report generated")
