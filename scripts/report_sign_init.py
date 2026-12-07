import json
import re
from pathlib import Path

root = Path(__file__).resolve().parents[1]

meta = json.loads(
    (root/"results/verification/sign_init_summary.json").read_text()
)

log = (
    root/"results/simulation/sign_init_simulation.log"
).read_text(errors="replace")

marker = "=== P5.4.2 SIGN INIT REGRESSION START ==="

assert marker in log

log = log.rsplit(marker,1)[-1]

assert "FAIL job=" not in log

for s in (
    "PASS invalid profile rejected",
    "PASS reset during seed generation",
    "PASS 18/18 profiles, 36/36 C-reference Sign initialization cases",
    "PASS P5.4.2 Sign initialization regression"
):
    assert s in log,s

pattern = (
    r"PASS job=(\d+) profile=(\d+) "
    r"input=(\d+) output=(\d+) "
    r"SHAKE_clients=(\d+) vec=(\d+) "
    r"cycles=(\d+) stalls=(\d+)"
)

jobs = [
    list(map(int,x))
    for x in re.findall(pattern,log)
]

assert len(jobs)==36

for i,(j,pid,nin,nout,x,v,cycles,stalls) in enumerate(jobs):

    ref = meta["jobs"][i]

    assert j==i
    assert pid==i//2
    assert pid==ref["profile"]
    assert nin==ref["input_bytes"]
    assert nout==ref["output_words"]

    assert x==4
    assert v==(3 if pid>=9 else 1)

    assert cycles>0
    assert stalls>0

assert sum(j[2] for j in jobs)==4320
assert sum(j[3] for j in jobs)==321326

print("PASS: 36 ModelSim Sign Init jobs validated")

name = "cross_sign_init_eval"

out = root/f"quartus/system/{name}/output_files"

def read(s):
    return (
        out/f"{name}.{s}.rpt"
    ).read_text(errors="replace")

flow,fit,sta = map(read,("flow","fit","sta"))

assert re.search(
    r"Flow Status\s*;\s*Successful",flow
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

assert fmax and min(fmax)>=50

slack = {}

for k in (
    "setup",
    "hold",
    "recovery",
    "removal",
    "minimum pulse width"
):

    a = [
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

    m = re.search(
        r";\s*"+re.escape(label)+r"\s*;\s*([^;]+);",
        fit
    )

    assert m,label

    usage[label]=m[1].strip()

print("PASS: Quartus flow and constrained timing validated")

report = [
    "# P5.4.2 Sign initialization evaluation",
    "",
    f"Reference revision: {meta['reference_revision']}",
    "",
    "- Profiles: 18/18",
    "- Cases: 36/36",
    "- Input bytes: 4320",
    "- Output comparisons: 321326",
    f"- Output stall cycles: {sum(j[-1] for j in jobs)}",
    "",
    "## Quartus resources",
    ""
]

report.extend(
    f"- {k}: {v}"
    for k,v in usage.items()
)

report.extend([
    "",
    f"- Minimum Fmax: {min(fmax):.2f} MHz",
    *[
        f"- Worst {k} slack: {v:.3f} ns"
        for k,v in slack.items()
    ],
    "",
    "Virtual-pin subsystem evaluation.",
    "Inactive downstream functions may be pruned.",
    "Not full Sign or physical-board timing sign-off.",
    f"Unconstrained path notices: {'yes' if 'not fully constrained' in sta else 'no'}",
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

dest = root/"results/verification/sign_init_validation.md"

dest.write_text(
    "\n".join(report)+"\n",
    encoding="utf-8"
)

print("PASS: P5.4.2 validation report generated")
